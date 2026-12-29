-- A courier's KTP and a selfie with it, for the admin who approves the sign-up (ADR-0018). Private: opened only
-- by that courier and by admins. The console deletes both files at the decision.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('courier-ids', 'courier-ids', false, 5242880, '{image/jpeg}');

-- Uploaded before the courier record exists. After a decision nothing can be added, because nobody would delete it.
create policy "courier manages own ID photos until decided" on storage.objects
  for all to authenticated
  using (bucket_id = 'courier-ids'
    and name in ((select private.uid()) || '/ktp.jpg', (select private.uid()) || '/selfie.jpg')
    and not exists (select 1 from public.drivers where id = (select private.uid()) and status <> 'PENDING'));

create policy "admin opens courier ID photos" on storage.objects
  for select to authenticated using (bucket_id = 'courier-ids' and (select private.is_admin()));
create policy "admin deletes courier ID photos" on storage.objects
  for delete to authenticated using (bucket_id = 'courier-ids' and (select private.is_admin()));
