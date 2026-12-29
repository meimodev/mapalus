-- An admin puts a courier's details right, such as a new phone or motorcycle. The courier still cannot: the admin
-- checked them. Status, rating and duty stay behind their functions.
grant update (name, phone, vehicle, plate) on public.drivers to authenticated;
create policy "admin edits a courier" on public.drivers
  for update to authenticated
  using ((select private.is_admin())) with check ((select private.is_admin()));
