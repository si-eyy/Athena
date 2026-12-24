-- =====================================================================
-- Athena BT: profile pictures (Roadmap Phase 6)
--
-- The avatars bucket and its write rules come from the initial schema.
-- This file tightens two things:
--   * reading: before, any signed-in user could open any photo. Now you
--     can open only your own photo and your household partner's.
--   * uploads: photos only (JPEG, PNG, WebP), at most 2 MB each.
--
-- Run once in the SQL editor after 20261205000000_household_join_and_leave.sql.
-- Safe to run again.
-- =====================================================================

update storage.buckets
set public = false,
    file_size_limit = 2097152,
    allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']
where id = 'avatars';

drop policy if exists avatars_read on storage.objects;
create policy avatars_read on storage.objects for select to authenticated
  using (
    bucket_id = 'avatars'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1 from public.household_members m
        where m.user_id::text = (storage.foldername(name))[1]
          and m.household_id = public.my_household_id()
      )
    )
  );
