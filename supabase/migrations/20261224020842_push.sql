-- Sends each new notification to its owner's phones, through the `push` Edge Function.
-- Plan: docs/SUPABASE_MIGRATION_PLAN.md §8.
--
-- Off until Vault holds both values. Set once per project, never in a migration:
--   select vault.create_secret('https://<ref>.supabase.co/functions/v1/push', 'push_url');
--   select vault.create_secret(encode(extensions.gen_random_bytes(32), 'hex'), 'push_secret');

create extension if not exists pg_net with schema extensions;

create function private.send_push()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
  v_pushes jsonb;
begin
  -- Not in `declare`: an error there would escape the handler below.
  v_url := (select decrypted_secret from vault.decrypted_secrets where name = 'push_url');
  v_secret := (select decrypted_secret from vault.decrypted_secrets where name = 'push_secret');
  if v_url is null or v_secret is null then
    return null;
  end if;
  -- The switches are in the consumer app, so they never silence a shop or a courier.
  select jsonb_agg(jsonb_build_object('token', d.token, 'title', n.title, 'body', n.body, 'data', n.payload))
  into v_pushes
  from inserted n
  join public.profiles p on p.id = n.user_id
  join public.device_tokens d on d.user_id = n.user_id and d.app = n.app
  where n.app = 'partner'
     or case n.type when 'order_update' then p.notify_orders when 'promo' then p.notify_promo else true end;
  if v_pushes is not null then
    -- Queued: goes out after commit, and not at all if the order step is rolled back.
    perform net.http_post(v_url, v_pushes, timeout_milliseconds => 30000,
      headers => jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', v_secret));
  end if;
  return null;
exception when others then
  raise warning 'push not queued: %', sqlerrm; -- an order must never fail because of its notification
  return null;
end
$$;

-- Per statement, so asking every courier is one call.
create trigger send_push
  after insert on public.notifications
  referencing new table as inserted
  for each statement execute function private.send_push();

-- Lets `push` check who is calling without a second copy of the secret.
create function public.push_secret_matches(p_secret text)
returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from vault.decrypted_secrets where name = 'push_secret' and decrypted_secret = p_secret) $$;

revoke execute on function private.send_push(), public.push_secret_matches(text) from public, anon, authenticated;
grant execute on function public.push_secret_matches(text) to service_role;
