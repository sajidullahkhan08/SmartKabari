-- Phase 0: in-app admin review for Kabariwala (collector) accounts.
--
-- Authorization model:
--   * Admin access is a separate allowlist (public.admin_users), not a
--     profile role. Rows are inserted manually via SQL; there is no
--     self-service or client-side promotion path.
--   * Every write is an admin-only SECURITY DEFINER RPC. Clients keep
--     SELECT-only table grants.
--   * Every review decision is appended to public.admin_audit_log.
--   * Email verification and collector approval stay separate gates.

-- 1. Review metadata on profiles (account_status enum is unchanged).
alter table public.profiles
  add column if not exists approved_at timestamptz,
  add column if not exists approved_by uuid references auth.users(id) on delete set null,
  add column if not exists status_reason text
    check (status_reason is null or char_length(status_reason) between 3 and 300),
  add column if not exists status_updated_at timestamptz;

create index if not exists profiles_collector_status_idx
  on public.profiles (account_status, created_at desc)
  where role = 'collector';

-- 2. Admin allowlist. Only the owner of the row can read it; mutation is
--    impossible for anon/authenticated because no write grants exist.
create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  note text check (note is null or char_length(note) <= 200),
  created_at timestamptz not null default now()
);

alter table public.admin_users enable row level security;

drop policy if exists "admin self read" on public.admin_users;
create policy "admin self read" on public.admin_users
  for select to authenticated
  using (user_id = (select auth.uid()));

revoke all on table public.admin_users from anon, authenticated;
grant select on table public.admin_users to authenticated;

-- 3. Append-only audit log for review decisions.
create table if not exists public.admin_audit_log (
  id bigint generated always as identity primary key,
  admin_id uuid not null references auth.users(id) on delete restrict,
  target_user_id uuid not null references auth.users(id) on delete cascade,
  action text not null check (action in ('approve', 'reject', 'suspend', 'reactivate')),
  old_status public.account_status not null,
  new_status public.account_status not null,
  reason text not null check (char_length(btrim(reason)) between 3 and 300),
  created_at timestamptz not null default now()
);

create index if not exists admin_audit_log_created_idx
  on public.admin_audit_log (created_at desc, id desc);
create index if not exists admin_audit_log_target_idx
  on public.admin_audit_log (target_user_id, created_at desc);

alter table public.admin_audit_log enable row level security;

-- 4. Caller-scoped admin check used by RLS and the admin RPCs.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.admin_users a
    where a.user_id = auth.uid()
  );
$$;

drop policy if exists "admins read audit log" on public.admin_audit_log;
create policy "admins read audit log" on public.admin_audit_log
  for select to authenticated
  using (public.is_admin());

revoke all on table public.admin_audit_log from anon, authenticated;
grant select on table public.admin_audit_log to authenticated;

-- 5. Admin read: collector queue with email verification state.
create or replace function public.admin_list_collectors(p_status text default null)
returns table (
  id uuid,
  full_name text,
  email text,
  phone text,
  city text,
  area text,
  account_status public.account_status,
  email_verified boolean,
  created_at timestamptz,
  approved_at timestamptz,
  approved_by uuid,
  status_reason text,
  status_updated_at timestamptz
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
     and p_status not in ('pending', 'active', 'suspended') then
    raise exception 'INVALID_STATE' using errcode = 'P0001';
  end if;

  return query
  select p.id,
         p.full_name,
         u.email::text,
         p.phone,
         p.city,
         p.area,
         p.account_status,
         (u.email_confirmed_at is not null) as email_verified,
         p.created_at,
         p.approved_at,
         p.approved_by,
         p.status_reason,
         p.status_updated_at
  from public.profiles p
  join auth.users u on u.id = p.id
  where p.role = 'collector'
    and (p_status is null
         or p.account_status = p_status::public.account_status)
  order by
    case p.account_status
      when 'pending' then 0
      when 'suspended' then 1
      else 2
    end,
    p.created_at desc;
end;
$$;

-- 6. Admin write: approve / reject / suspend / reactivate with reason and
--    an audit row in the same transaction.
create or replace function public.admin_review_collector(
  p_collector_id uuid,
  p_action text,
  p_reason text
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_admin uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_reason text := btrim(coalesce(p_reason, ''));
  v_new_status public.account_status;
  v_approved_at timestamptz;
  v_approved_by uuid;
begin
  if v_admin is null or not public.is_admin() then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if p_collector_id is null then
    raise exception 'NOT_FOUND' using errcode = 'P0001';
  end if;
  if p_collector_id = v_admin then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if p_action is null
     or p_action not in ('approve', 'reject', 'suspend', 'reactivate') then
    raise exception 'INVALID_ACTION' using errcode = 'P0001';
  end if;
  if char_length(v_reason) not between 3 and 300 then
    raise exception 'INVALID_REASON' using errcode = 'P0001';
  end if;

  select * into v_profile
  from public.profiles
  where id = p_collector_id
    and role = 'collector'
  for update;
  if not found then
    raise exception 'NOT_FOUND' using errcode = 'P0001';
  end if;

  v_approved_at := v_profile.approved_at;
  v_approved_by := v_profile.approved_by;

  if p_action = 'approve' then
    if v_profile.account_status <> 'pending' then
      raise exception 'INVALID_STATE' using errcode = 'P0001';
    end if;
    v_new_status := 'active';
    v_approved_at := now();
    v_approved_by := v_admin;
  elsif p_action = 'reject' then
    if v_profile.account_status <> 'pending' then
      raise exception 'INVALID_STATE' using errcode = 'P0001';
    end if;
    v_new_status := 'suspended';
  elsif p_action = 'suspend' then
    if v_profile.account_status <> 'active' then
      raise exception 'INVALID_STATE' using errcode = 'P0001';
    end if;
    v_new_status := 'suspended';
  else
    if v_profile.account_status <> 'suspended' then
      raise exception 'INVALID_STATE' using errcode = 'P0001';
    end if;
    v_new_status := 'active';
    v_approved_at := coalesce(v_profile.approved_at, now());
    v_approved_by := coalesce(v_profile.approved_by, v_admin);
  end if;

  update public.profiles
  set account_status = v_new_status,
      status_reason = v_reason,
      status_updated_at = now(),
      approved_at = v_approved_at,
      approved_by = v_approved_by,
      updated_at = now()
  where id = p_collector_id;

  insert into public.admin_audit_log
    (admin_id, target_user_id, action, old_status, new_status, reason)
  values
    (v_admin, p_collector_id, p_action, v_profile.account_status,
     v_new_status, v_reason);
end;
$$;

-- 7. Admin read: recent audit entries, joined with display names/emails.
create or replace function public.admin_list_audit(p_limit integer default 50)
returns table (
  id bigint,
  admin_id uuid,
  admin_name text,
  admin_email text,
  target_user_id uuid,
  target_name text,
  target_email text,
  action text,
  old_status public.account_status,
  new_status public.account_status,
  reason text,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_limit integer := greatest(1, least(coalesce(p_limit, 50), 200));
begin
  if auth.uid() is null or not public.is_admin() then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;

  return query
  select a.id,
         a.admin_id,
         ap.full_name,
         au.email::text,
         a.target_user_id,
         tp.full_name,
         tu.email::text,
         a.action,
         a.old_status,
         a.new_status,
         a.reason,
         a.created_at
  from public.admin_audit_log a
  left join public.profiles ap on ap.id = a.admin_id
  left join auth.users au on au.id = a.admin_id
  left join public.profiles tp on tp.id = a.target_user_id
  left join auth.users tu on tu.id = a.target_user_id
  order by a.created_at desc, a.id desc
  limit v_limit;
end;
$$;

-- 8. Function grants: authenticated only, never anon/public.
revoke all on function public.is_admin() from public, anon;
revoke all on function public.admin_list_collectors(text) from public, anon;
revoke all on function public.admin_review_collector(uuid, text, text) from public, anon;
revoke all on function public.admin_list_audit(integer) from public, anon;

grant execute on function public.is_admin() to authenticated;
grant execute on function public.admin_list_collectors(text) to authenticated;
grant execute on function public.admin_review_collector(uuid, text, text) to authenticated;
grant execute on function public.admin_list_audit(integer) to authenticated;

-- 9. Let the pending screen auto-detect approval through Realtime. Profiles
--    remain readable only for the owner (policy) plus booking counterparts.
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'profiles'
  ) then
    alter publication supabase_realtime add table public.profiles;
  end if;
end
$$;
