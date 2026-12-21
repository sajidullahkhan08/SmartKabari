-- Phases 1-5 platform enablers:
--   * saved pickup addresses (customer-owned, RPC-only writes)
--   * in-app notification feed with database triggers and Realtime
--   * support requests and an account-deletion request workflow
--
-- Security model unchanged from earlier migrations:
--   * RLS enabled on every new table, clients keep SELECT-only grants.
--   * Every write is an authenticated SECURITY DEFINER RPC with
--     search_path = '' and explicit ownership checks.
--   * Notifications are always written by triggers as the definer; clients
--     can only read their own and flip read_at through an RPC.

-- 1. Saved addresses ---------------------------------------------------------

create table if not exists public.saved_addresses (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references public.profiles(id) on delete cascade,
  label text not null check (char_length(btrim(label)) between 1 and 40),
  address_line text not null
    check (char_length(btrim(address_line)) between 10 and 160),
  area text not null check (char_length(btrim(area)) between 2 and 40),
  city text not null default 'Islamabad'
    check (char_length(btrim(city)) between 2 and 40),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (customer_id, label)
);

create index if not exists saved_addresses_customer_idx
  on public.saved_addresses (customer_id, created_at desc);

alter table public.saved_addresses enable row level security;

drop policy if exists "saved addresses owner read" on public.saved_addresses;
create policy "saved addresses owner read"
  on public.saved_addresses
  for select
  to authenticated
  using (customer_id = (select auth.uid()));

revoke all on table public.saved_addresses from anon, authenticated;
grant select on table public.saved_addresses to authenticated;

create or replace function public.save_saved_address(
  p_label text,
  p_address_line text,
  p_area text,
  p_city text,
  p_address_id uuid default null
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_label text := btrim(coalesce(p_label, ''));
  v_line text := btrim(coalesce(p_address_line, ''));
  v_area text := btrim(coalesce(p_area, ''));
  v_city text := btrim(coalesce(p_city, 'Islamabad'));
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if not exists (
    select 1 from public.profiles p
    where p.id = v_uid and p.role = 'customer'
  ) then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if char_length(v_label) not between 1 and 40
     or char_length(v_line) not between 10 and 160
     or char_length(v_area) not between 2 and 40
     or char_length(v_city) not between 2 and 40 then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;

  if exists (
    select 1 from public.saved_addresses s
    where s.customer_id = v_uid
      and s.label = v_label
      and (p_address_id is null or s.id <> p_address_id)
  ) then
    raise exception 'DUPLICATE_LABEL' using errcode = 'P0001';
  end if;

  if p_address_id is null then
    if (select count(*) from public.saved_addresses s
        where s.customer_id = v_uid) >= 10 then
      raise exception 'ADDRESS_LIMIT' using errcode = 'P0001';
    end if;
    insert into public.saved_addresses
      (customer_id, label, address_line, area, city)
    values (v_uid, v_label, v_line, v_area, v_city)
    returning id into v_id;
  else
    update public.saved_addresses s
    set label = v_label,
        address_line = v_line,
        area = v_area,
        city = v_city,
        updated_at = now()
    where s.id = p_address_id and s.customer_id = v_uid;
    if not found then
      raise exception 'NOT_FOUND' using errcode = 'P0001';
    end if;
    v_id := p_address_id;
  end if;

  return v_id;
end;
$$;

create or replace function public.delete_saved_address(p_address_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  delete from public.saved_addresses s
  where s.id = p_address_id and s.customer_id = v_uid;
  if not found then
    raise exception 'NOT_FOUND' using errcode = 'P0001';
  end if;
end;
$$;

-- 2. In-app notifications ----------------------------------------------------

alter table public.profiles
  add column if not exists deletion_requested_at timestamptz;

create table if not exists public.notifications (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  kind text not null check (kind in (
    'booking_requested', 'booking_accepted', 'booking_started',
    'booking_weighed', 'booking_completed', 'booking_cancelled',
    'account_approved', 'account_rejected', 'account_suspended',
    'account_reactivated', 'support_update', 'system'
  )),
  title text not null check (char_length(btrim(title)) between 2 and 120),
  body text not null check (char_length(btrim(body)) between 2 and 500),
  booking_id uuid references public.bookings(id) on delete set null,
  read_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists notifications_user_created_idx
  on public.notifications (user_id, created_at desc, id desc);
create index if not exists notifications_unread_idx
  on public.notifications (user_id)
  where read_at is null;

alter table public.notifications enable row level security;

drop policy if exists "notifications owner read" on public.notifications;
create policy "notifications owner read"
  on public.notifications
  for select
  to authenticated
  using (user_id = (select auth.uid()));

revoke all on table public.notifications from anon, authenticated;
grant select on table public.notifications to authenticated;

create or replace function public.notify_booking_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    insert into public.notifications (user_id, kind, title, body, booking_id)
    values (
      new.customer_id,
      'booking_requested',
      'Pickup requested',
      'We received your pickup ' || new.slip_no ||
        '. We will let you know when a kabariwala accepts it.',
      new.id
    );
    return new;
  end if;

  if new.status is not distinct from old.status then
    return new;
  end if;

  if new.status = 'accepted' then
    insert into public.notifications (user_id, kind, title, body, booking_id)
    values (
      new.customer_id,
      'booking_accepted',
      'Kabariwala assigned',
      'A kabariwala accepted your pickup ' || new.slip_no || '.',
      new.id
    );
    if new.collector_id is not null then
      insert into public.notifications (user_id, kind, title, body, booking_id)
      values (
        new.collector_id,
        'booking_accepted',
        'Pickup accepted',
        'Pickup ' || new.slip_no || ' is now assigned to you.',
        new.id
      );
    end if;
  elsif new.status = 'in_progress' then
    insert into public.notifications (user_id, kind, title, body, booking_id)
    values (
      new.customer_id,
      'booking_started',
      'Trip started',
      'Your kabariwala started the trip for pickup ' || new.slip_no || '.',
      new.id
    );
  elsif new.status = 'weighed' then
    insert into public.notifications (user_id, kind, title, body, booking_id)
    values (
      new.customer_id,
      'booking_weighed',
      'Weights recorded',
      'Weights for ' || new.slip_no ||
        ' are recorded. Review and confirm the cash payment.',
      new.id
    );
  elsif new.status = 'completed' then
    insert into public.notifications (user_id, kind, title, body, booking_id)
    values (
      new.customer_id,
      'booking_completed',
      'Pickup completed',
      'Pickup ' || new.slip_no || ' is complete. Your receipt is ready.',
      new.id
    );
    if new.collector_id is not null then
      insert into public.notifications (user_id, kind, title, body, booking_id)
      values (
        new.collector_id,
        'booking_completed',
        'Payment recorded',
        'The customer confirmed pickup ' || new.slip_no || '.',
        new.id
      );
    end if;
  elsif new.status = 'cancelled' then
    insert into public.notifications (user_id, kind, title, body, booking_id)
    values (
      new.customer_id,
      'booking_cancelled',
      'Pickup cancelled',
      'Pickup ' || new.slip_no || ' was cancelled.',
      new.id
    );
    if new.collector_id is not null then
      insert into public.notifications (user_id, kind, title, body, booking_id)
      values (
        new.collector_id,
        'booking_cancelled',
        'Pickup cancelled',
        'Pickup ' || new.slip_no || ' was cancelled by the customer.',
        new.id
      );
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists bookings_notify on public.bookings;
create trigger bookings_notify
  after insert on public.bookings
  for each row execute function public.notify_booking_events();

drop trigger if exists bookings_notify_status on public.bookings;
create trigger bookings_notify_status
  after update of status on public.bookings
  for each row execute function public.notify_booking_events();

create or replace function public.notify_account_status()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_kind text;
  v_title text;
  v_body text;
begin
  if new.account_status is not distinct from old.account_status then
    return new;
  end if;
  if new.role <> 'collector' then
    return new;
  end if;

  if new.account_status = 'active' then
    if old.account_status = 'pending' then
      v_kind := 'account_approved';
      v_title := 'Kabariwala account approved';
      v_body := 'Your account is approved. You can now accept pickups.';
    else
      v_kind := 'account_reactivated';
      v_title := 'Kabariwala account reactivated';
      v_body := 'Your account is active again. You can accept pickups.';
    end if;
  elsif new.account_status = 'suspended' then
    if old.account_status = 'pending' then
      v_kind := 'account_rejected';
      v_title := 'Kabariwala application not approved';
      v_body := coalesce(nullif(btrim(new.status_reason), ''),
        'Your application was not approved.');
    else
      v_kind := 'account_suspended';
      v_title := 'Kabariwala account suspended';
      v_body := coalesce(nullif(btrim(new.status_reason), ''),
        'Your account has been suspended.');
    end if;
  else
    return new;
  end if;

  insert into public.notifications (user_id, kind, title, body)
  values (new.id, v_kind, v_title, v_body);
  return new;
end;
$$;

drop trigger if exists profiles_notify_account_status on public.profiles;
create trigger profiles_notify_account_status
  after update of account_status on public.profiles
  for each row execute function public.notify_account_status();

create or replace function public.mark_notification_read(p_notification_id bigint)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.notifications n
  set read_at = coalesce(n.read_at, now())
  where n.id = p_notification_id and n.user_id = auth.uid();
  if not found then
    raise exception 'NOT_FOUND' using errcode = 'P0001';
  end if;
end;
$$;

create or replace function public.mark_all_notifications_read()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.notifications n
  set read_at = now()
  where n.user_id = auth.uid() and n.read_at is null;
end;
$$;

-- 3. Support requests and account deletion workflow --------------------------

create table if not exists public.support_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  category text not null
    check (category in ('account', 'pickup', 'payment', 'bug', 'other')),
  subject text not null check (char_length(btrim(subject)) between 3 and 120),
  message text not null check (char_length(btrim(message)) between 10 and 1000),
  status text not null default 'open'
    check (status in ('open', 'in_review', 'resolved')),
  admin_note text check (admin_note is null or char_length(admin_note) <= 1000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists support_requests_user_idx
  on public.support_requests (user_id, created_at desc);
create index if not exists support_requests_status_idx
  on public.support_requests (status, created_at desc);

alter table public.support_requests enable row level security;

drop policy if exists "support requests owner read" on public.support_requests;
create policy "support requests owner read"
  on public.support_requests
  for select
  to authenticated
  using (user_id = (select auth.uid()) or public.is_admin());

revoke all on table public.support_requests from anon, authenticated;
grant select on table public.support_requests to authenticated;

create or replace function public.create_support_request(
  p_category text,
  p_subject text,
  p_message text
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_category text := btrim(coalesce(p_category, ''));
  v_subject text := btrim(coalesce(p_subject, ''));
  v_message text := btrim(coalesce(p_message, ''));
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.profiles p where p.id = v_uid) then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if v_category not in ('account', 'pickup', 'payment', 'bug', 'other') then
    raise exception 'INVALID_CATEGORY' using errcode = 'P0001';
  end if;
  if char_length(v_subject) not between 3 and 120
     or char_length(v_message) not between 10 and 1000 then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;
  if (
    select count(*) from public.support_requests s
    where s.user_id = v_uid and s.status <> 'resolved'
  ) >= 10 then
    raise exception 'TOO_MANY_REQUESTS' using errcode = 'P0001';
  end if;

  insert into public.support_requests (user_id, category, subject, message)
  values (v_uid, v_category, v_subject, v_message)
  returning id into v_id;
  return v_id;
end;
$$;

create or replace function public.request_account_deletion(p_reason text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_reason text := btrim(coalesce(p_reason, ''));
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if not exists (select 1 from public.profiles p where p.id = v_uid) then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if char_length(v_reason) not between 10 and 1000 then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;
  if exists (
    select 1 from public.profiles p
    where p.id = v_uid and p.deletion_requested_at is not null
  ) then
    raise exception 'ALREADY_REQUESTED' using errcode = 'P0001';
  end if;

  update public.profiles
  set deletion_requested_at = now(), updated_at = now()
  where id = v_uid;

  insert into public.support_requests (user_id, category, subject, message)
  values (v_uid, 'account', 'Account deletion request', v_reason)
  returning id into v_id;

  insert into public.notifications (user_id, kind, title, body)
  values (
    v_uid,
    'support_update',
    'Deletion request received',
    'Our team will contact you before your account is deleted.'
  );
  return v_id;
end;
$$;

create or replace function public.cancel_account_deletion()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  update public.profiles
  set deletion_requested_at = null, updated_at = now()
  where id = v_uid;
  if not found then
    raise exception 'NOT_FOUND' using errcode = 'P0001';
  end if;
end;
$$;

create or replace function public.admin_list_support_requests(
  p_status text default null
) returns table (
  id uuid,
  user_id uuid,
  user_name text,
  user_email text,
  category text,
  subject text,
  message text,
  status text,
  admin_note text,
  created_at timestamptz,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if p_status is not null
     and p_status not in ('open', 'in_review', 'resolved') then
    raise exception 'INVALID_STATE' using errcode = 'P0001';
  end if;

  return query
  select s.id, s.user_id, p.full_name, u.email::text, s.category,
         s.subject, s.message, s.status, s.admin_note, s.created_at,
         s.updated_at
  from public.support_requests s
  join public.profiles p on p.id = s.user_id
  left join auth.users u on u.id = s.user_id
  where p_status is null or s.status = p_status
  order by
    case s.status when 'open' then 0 when 'in_review' then 1 else 2 end,
    s.created_at desc;
end;
$$;

create or replace function public.admin_update_support_request(
  p_request_id uuid,
  p_status text,
  p_admin_note text
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_request public.support_requests%rowtype;
  v_note text := nullif(btrim(coalesce(p_admin_note, '')), '');
begin
  if v_uid is null or not public.is_admin() then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if p_status is null or p_status not in ('open', 'in_review', 'resolved') then
    raise exception 'INVALID_STATE' using errcode = 'P0001';
  end if;
  if v_note is not null and char_length(v_note) > 1000 then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;

  select * into v_request
  from public.support_requests s
  where s.id = p_request_id
  for update;
  if not found then
    raise exception 'NOT_FOUND' using errcode = 'P0001';
  end if;

  update public.support_requests s
  set status = p_status, admin_note = v_note, updated_at = now()
  where s.id = p_request_id;

  if v_request.status is distinct from p_status and p_status = 'resolved' then
    insert into public.notifications (user_id, kind, title, body)
    values (
      v_request.user_id,
      'support_update',
      'Support request resolved',
      'Your request "' || v_request.subject || '" has been resolved.' ||
        coalesce(' Note: ' || v_note, '')
    );
  end if;
end;
$$;

-- 4. Grants: authenticated only, never anon/public ---------------------------

revoke all on function public.save_saved_address(text, text, text, text, uuid)
  from public, anon;
revoke all on function public.delete_saved_address(uuid) from public, anon;
revoke all on function public.mark_notification_read(bigint) from public, anon;
revoke all on function public.mark_all_notifications_read() from public, anon;
revoke all on function public.create_support_request(text, text, text)
  from public, anon;
revoke all on function public.request_account_deletion(text) from public, anon;
revoke all on function public.cancel_account_deletion() from public, anon;
revoke all on function public.admin_list_support_requests(text)
  from public, anon;
revoke all on function public.admin_update_support_request(uuid, text, text)
  from public, anon;
revoke all on function public.notify_booking_events() from public, anon;
revoke all on function public.notify_account_status() from public, anon;

grant execute on function public.save_saved_address(text, text, text, text, uuid)
  to authenticated;
grant execute on function public.delete_saved_address(uuid) to authenticated;
grant execute on function public.mark_notification_read(bigint)
  to authenticated;
grant execute on function public.mark_all_notifications_read() to authenticated;
grant execute on function public.create_support_request(text, text, text)
  to authenticated;
grant execute on function public.request_account_deletion(text)
  to authenticated;
grant execute on function public.cancel_account_deletion() to authenticated;
grant execute on function public.admin_list_support_requests(text)
  to authenticated;
grant execute on function public.admin_update_support_request(uuid, text, text)
  to authenticated;

-- 5. Realtime for the notification feed -------------------------------------

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'notifications'
  ) then
    alter publication supabase_realtime add table public.notifications;
  end if;
end
$$;
