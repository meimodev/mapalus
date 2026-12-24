-- Images. Public buckets: anyone may open an image by its URL. Only the partner may add, replace, list or
-- delete files, and only in the folder named after its own id: <partner_id>/<name>.jpg.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('partners', 'partners', true, 5242880, '{image/jpeg}'),
  ('products', 'products', true, 5242880, '{image/jpeg}');

-- Replacing a file needs select, insert and update together.
create policy "partner manages its own images" on storage.objects
  for all to authenticated
  using (bucket_id in ('partners', 'products')
    and (storage.foldername(name))[1] = (select private.my_partner_id())::text)
  with check (bucket_id in ('partners', 'products')
    and (storage.foldername(name))[1] = (select private.my_partner_id())::text);

-- Lets the console turn away an account that is not an admin. `admins` itself stays unreadable.
create function public.is_admin()
returns boolean language sql stable set search_path = ''
as $$ select private.is_admin() $$;
revoke execute on function public.is_admin() from public, anon, authenticated;
grant execute on function public.is_admin() to authenticated;

-- The product form offers these. An admin can change them.
insert into public.app_config (key, value)
values ('categories', '["Makanan", "Sayur", "Bumbu", "Laundry"]')
on conflict (key) do nothing;
