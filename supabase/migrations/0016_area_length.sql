-- Widen the free-text area name from 40 to 64 characters (UI redesign plan
-- section 5.5). The searchable area picker supports manually typed
-- localities, and the longest legitimate Islamabad village / society names
-- can exceed the old 40-character limit.
--
-- No backfill is needed: every existing value of 2..40 characters already
-- satisfies the new 2..64 rule. Existing error codes are unchanged
-- (INVALID_QUANTITY) so the client error mapping keeps working.
--
-- Rollback (manual, not executed): restore the 2..40 checks in the two table
-- constraints and re-create the three functions from migrations 0009/0013.
-- Rollback fails if any stored area is longer than 40 characters.

-- 1. Table constraints -------------------------------------------------------

alter table public.profiles drop constraint if exists profiles_area_check;
alter table public.profiles
  add constraint profiles_area_check
  check (area is null or char_length(area) <= 64);

alter table public.bookings drop constraint if exists bookings_area_check;
alter table public.bookings
  add constraint bookings_area_check
  check (char_length(area) between 2 and 64);

alter table public.saved_addresses
  drop constraint if exists saved_addresses_area_check;
alter table public.saved_addresses
  add constraint saved_addresses_area_check
  check (char_length(btrim(area)) between 2 and 64);

-- 2. create_booking (current definition from 0009, area check 2..64) --------

create or replace function public.create_booking(
  p_address_line text,
  p_area text,
  p_city text,
  p_pickup_date date,
  p_slot text,
  p_notes text,
  p_items jsonb
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_id uuid;
  v_item jsonb;
  v_price integer;
  v_grams integer;
  v_total bigint := 0;
  v_count integer;
begin
  if v_uid is null then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if not exists (
    select 1 from public.profiles
    where id = v_uid and role = 'customer' and account_status = 'active'
  ) then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;

  if p_pickup_date is null
     or p_pickup_date not between current_date and current_date + 14 then
    raise exception 'INVALID_DATE' using errcode = 'P0001';
  end if;
  if p_slot is null or p_slot not in ('morning', 'afternoon', 'evening') then
    raise exception 'INVALID_SLOT' using errcode = 'P0001';
  end if;
  if char_length(btrim(coalesce(p_address_line, ''))) not between 10 and 160
     or char_length(btrim(coalesce(p_area, ''))) not between 2 and 64
     or char_length(btrim(coalesce(p_city, ''))) not between 2 and 40
     or (p_notes is not null and char_length(p_notes) > 300) then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;

  if p_items is null or jsonb_typeof(p_items) <> 'array' then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;

  select count(*) into v_count from jsonb_array_elements(p_items);
  if v_count not between 1 and 8 then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;
  if (
    select count(distinct item->>'material_id')
    from jsonb_array_elements(p_items) item
  ) <> v_count then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;

  insert into public.bookings
    (customer_id, address_line, area, city, pickup_date, slot, notes)
  values
    (v_uid, btrim(p_address_line), btrim(p_area), btrim(p_city),
     p_pickup_date, p_slot, nullif(btrim(coalesce(p_notes, '')), ''))
  returning id into v_id;

  for v_item in select * from jsonb_array_elements(p_items) loop
    if (v_item->>'material_id') is null
       or (v_item->>'material_id') !~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
       or (v_item->>'grams') is null
       or (v_item->>'grams') !~ '^[0-9]+$' then
      raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
    end if;
    v_grams := (v_item->>'grams')::integer;
    if v_grams not between 100 and 500000 then
      raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
    end if;

    select price_per_kg_paisa into v_price
    from public.material_current_prices
    where material_id = (v_item->>'material_id')::uuid
      and is_active;
    if v_price is null then
      raise exception 'PRICE_MISSING' using errcode = 'P0001';
    end if;

    insert into public.booking_items
      (booking_id, material_id, estimated_grams, price_per_kg_paisa)
    values
      (v_id, (v_item->>'material_id')::uuid, v_grams, v_price);
    v_total := v_total + ((v_grams::bigint * v_price + 500) / 1000);
  end loop;

  update public.bookings
  set estimated_total_paisa = v_total, updated_at = now()
  where id = v_id;

  return v_id;
end;
$$;

-- 3. update_my_profile (current definition from 0009, area check 2..64) -----
-- An empty p_area still clears the saved area (the client sends '' for
-- "no area chosen"); any non-empty area must be 2..64 characters.

create or replace function public.update_my_profile(
  p_full_name text,
  p_phone text,
  p_city text,
  p_area text
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_area text := btrim(coalesce(p_area, ''));
begin
  if char_length(btrim(coalesce(p_full_name, ''))) not between 2 and 80
     or char_length(btrim(coalesce(p_city, ''))) not between 2 and 40
     or (v_area <> '' and char_length(v_area) not between 2 and 64) then
    raise exception 'INVALID_QUANTITY' using errcode = 'P0001';
  end if;
  if btrim(coalesce(p_phone, '')) !~ '^(\+92|0)3[0-9]{9}$' then
    raise exception 'PHONE_INVALID' using errcode = 'P0001';
  end if;

  update public.profiles
  set full_name = btrim(p_full_name),
      phone = btrim(p_phone),
      city = btrim(p_city),
      area = nullif(v_area, ''),
      updated_at = now()
  where id = auth.uid();
end;
$$;

-- 4. save_saved_address (current definition from 0013, area check 2..64) ----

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
     or char_length(v_area) not between 2 and 64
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

-- 5. Grants: authenticated only, never anon/public ---------------------------
-- create or replace keeps existing grants, but restate them explicitly so the
-- recreated functions are covered even on a project where grants drifted.

revoke all on function public.create_booking(text, text, text, date, text,
  text, jsonb) from public, anon;
revoke all on function public.update_my_profile(text, text, text, text)
  from public, anon;
revoke all on function public.save_saved_address(text, text, text, text, uuid)
  from public, anon;
grant execute on function public.create_booking(text, text, text, date, text,
  text, jsonb) to authenticated;
grant execute on function public.update_my_profile(text, text, text, text)
  to authenticated;
grant execute on function public.save_saved_address(text, text, text, text,
  uuid) to authenticated;
