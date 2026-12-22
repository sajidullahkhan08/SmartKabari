-- Profile pictures (UI redesign plan section 7):
--   * profiles.avatar_path / avatar_updated_at (NULL = render initials)
--   * private "avatars" Storage bucket with owner-folder write policies
--   * set_my_avatar / clear_my_avatar RPCs for the profile columns
--
-- Security model unchanged from earlier migrations:
--   * Writes to public.profiles still go through SECURITY DEFINER RPCs.
--   * Only the owner can upload/update/delete objects in their own folder
--     ({auth.uid()}/...); any signed-in user may read objects so avatars can
--     be rendered with short-lived signed URLs.
--   * The bucket is private (never public URLs); the client uploads the
--     object first, then records its key through set_my_avatar, and removes
--     the object again if that call fails.
--
-- Rollback (manual, not executed): drop the two RPCs and the storage
-- policies, delete the 'avatars' bucket, then drop the two columns.

-- 1. Columns ----------------------------------------------------------------

alter table public.profiles
  add column if not exists avatar_path text,
  add column if not exists avatar_updated_at timestamptz;

-- 2. Private bucket ---------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 2097152,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 3. Storage RLS on storage.objects for the avatars bucket ------------------

drop policy if exists "avatars owner insert" on storage.objects;
create policy "avatars owner insert"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars owner update" on storage.objects;
create policy "avatars owner update"
  on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars owner delete" on storage.objects;
create policy "avatars owner delete"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars signed-in read" on storage.objects;
create policy "avatars signed-in read"
  on storage.objects
  for select
  to authenticated
  using (bucket_id = 'avatars' and auth.role() = 'authenticated');

-- 4. Profile avatar RPCs ----------------------------------------------------

create or replace function public.set_my_avatar(p_path text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_path text := btrim(coalesce(p_path, ''));
begin
  if v_uid is null then
    raise exception 'FORBIDDEN' using errcode = 'P0001';
  end if;
  if v_path = ''
     or char_length(v_path) > 200
     or position('..' in v_path) > 0
     or left(v_path, char_length(v_uid::text) + 1) <> v_uid::text || '/' then
    raise exception 'INVALID_PATH' using errcode = 'P0001';
  end if;

  update public.profiles
  set avatar_path = v_path,
      avatar_updated_at = now(),
      updated_at = now()
  where id = v_uid;
  if not found then
    raise exception 'NOT_FOUND' using errcode = 'P0001';
  end if;
end;
$$;

create or replace function public.clear_my_avatar()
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
  set avatar_path = null,
      avatar_updated_at = null,
      updated_at = now()
  where id = v_uid;
  if not found then
    raise exception 'NOT_FOUND' using errcode = 'P0001';
  end if;
end;
$$;

-- 5. Grants: authenticated only, never anon/public --------------------------

revoke all on function public.set_my_avatar(text) from public, anon;
revoke all on function public.clear_my_avatar() from public, anon;
grant execute on function public.set_my_avatar(text) to authenticated;
grant execute on function public.clear_my_avatar() to authenticated;
