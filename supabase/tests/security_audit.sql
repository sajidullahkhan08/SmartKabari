-- SmartKabari security audit (master §6.13). Run after every migration.
-- Every query below has a stated expectation; save the output with the PR.

-- 1. Row level security must be enabled on every public table.
-- Expectation: all rows show rowsecurity = true.
select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
order by tablename;

-- 2. Clients may only read. Expectation: only SELECT grants for
-- anon/authenticated; this query must return no rows.
select grantee, table_name, privilege_type
from information_schema.role_table_grants
where table_schema = 'public'
  and grantee in ('anon', 'authenticated')
  and privilege_type <> 'SELECT'
order by grantee, table_name, privilege_type;

-- 3. No anon function execution. Expectation: no rows.
select routine_name, grantee, privilege_type
from information_schema.role_routine_grants
where routine_schema = 'public'
  and grantee = 'anon';

-- 4. Every public table has at least one policy. Expectation: no rows.
select t.tablename
from pg_tables t
left join pg_policies p
  on p.schemaname = 'public' and p.tablename = t.tablename
where t.schemaname = 'public'
  and t.rowsecurity
group by t.tablename
having count(p.policyname) = 0
order by t.tablename;

-- 5. Price view must keep the caller's RLS (security_invoker = true).
-- Expectation: reloptions contains security_invoker=true.
select c.relname, c.reloptions
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relname = 'material_current_prices';

-- 6. Seed sanity. Expectation: 78 active materials (10 categories after
--    migration 0015), each with a current price; priced_materials = 78.
select count(*) filter (where m.is_active) as active_materials,
       count(distinct p.id) as priced_materials
from public.materials m
left join public.material_current_prices p on p.id = m.id;

-- 7. Price range guard. Expectation: no rows outside the allowed range.
select id, price_per_kg_paisa
from public.material_current_prices
where price_per_kg_paisa not between 100 and 100000000;

-- 8. Phase 1-5 enablers: every new RPC is a SECURITY DEFINER function with a
--    fixed search_path and no anon execute. Expectation: no rows.
select p.proname
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in (
    'save_saved_address', 'delete_saved_address',
    'mark_notification_read', 'mark_all_notifications_read',
    'create_support_request', 'request_account_deletion',
    'cancel_account_deletion', 'admin_list_support_requests',
    'admin_update_support_request', 'notify_booking_events',
    'notify_account_status', 'set_my_avatar', 'clear_my_avatar'
  )
  and (
    not p.prosecdef
    or not coalesce(p.proconfig, array[]::text[])
      @> array['search_path=""']
    or has_function_privilege('anon', p.oid, 'EXECUTE')
  )
order by p.proname;

-- 9. Notifications: owner-only RLS enabled. Expectation: rowsecurity = true.
select tablename, rowsecurity
from pg_tables
where schemaname = 'public'
  and tablename in ('saved_addresses', 'notifications', 'support_requests');

-- 10. Profile avatars (migration 0014): the bucket is private and limited to
--     2 MB of jpeg/png/webp; owner-folder policies exist on storage.objects.
--     Expectation: one bucket row with public = false and file_size_limit =
--     2097152; policies "avatars owner insert", "avatars owner update",
--     "avatars owner delete" and "avatars signed-in read".
select id, public, file_size_limit, allowed_mime_types
from storage.buckets
where id = 'avatars';

select policyname
from pg_policies
where schemaname = 'storage'
  and tablename = 'objects'
  and policyname like 'avatars %'
order by policyname;

-- Manual cross-user matrix (master §11.4) still has to run outside SQL:
--   * customer A select own bookings -> 1 row
--   * customer B select A's booking -> []
--   * collector C select A's street address through `bookings` -> []
--   * direct PATCH of a booking -> permission denied
--   * second `accept_booking` -> BOOKING_ALREADY_TAKEN
