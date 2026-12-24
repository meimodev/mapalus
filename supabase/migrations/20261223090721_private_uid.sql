create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

-- The signed-in user's Firebase uid, or null for anyone else. Use this instead of auth.uid(),
-- which casts to uuid and also accepts Supabase's own accounts.
create function private.uid()
returns text
language sql
stable
set search_path = ''
as $$
  select case
    when (select auth.jwt()) ->> 'iss' = 'https://securetoken.google.com/mapalus-a26af'
     and (select auth.jwt()) ->> 'aud' = 'mapalus-a26af'
    then nullif((select auth.jwt()) ->> 'sub', '')
  end
$$;

revoke execute on function private.uid() from public;
grant execute on function private.uid() to authenticated;
