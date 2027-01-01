-- Who can read and write each table directly.
begin;
\ir setup.psql
select no_plan();

-- ── Whole-database rules: these also catch tables and functions added later ──
select is_empty($$ select relname from pg_class where relnamespace = 'public'::regnamespace
  and relkind in ('r', 'p') and not relrowsecurity $$, 'every table has row security on');
select is_empty($$ select relname from pg_class where relnamespace = 'public'::regnamespace
  and relkind in ('v', 'm') $$, 'no views, which would skip row security');
select results_eq($$ select (table_name || ' ' || privilege_type)::text collate "default" from information_schema.role_table_grants
  where table_schema = 'public' and grantee in ('anon', 'PUBLIC') order by 1 $$,
  $$ values ('app_config SELECT'), ('partners SELECT'), ('products SELECT') $$, 'guests may only read the catalogue');
select is_empty($$ select p.proname from pg_proc p where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace)
  and has_function_privilege('anon', p.oid, 'execute') $$, 'guests may call no function');
select results_eq($$ select p.proname::text collate "default" from pg_proc p where p.pronamespace = 'private'::regnamespace
  and has_function_privilege('authenticated', p.oid, 'execute') order by 1 $$,
  $$ values ('is_admin'), ('is_approved_driver'), ('login_phone'), ('my_partner_id'), ('uid') $$, 'users may call only the five policy helpers');
select is_empty($$ select p.proname from pg_proc p where p.pronamespace in ('public'::regnamespace, 'private'::regnamespace)
  and not coalesce(p.proconfig::text like '%search_path=%', false) $$, 'every function pins its search path');
select is_empty($$ select table_name || ' ' || privilege_type from information_schema.role_table_grants
  where table_schema = 'public' and grantee = 'authenticated'
  and table_name in ('orders', 'balance_entries', 'withdrawals', 'top_ups', 'admins', 'vouchers', 'partner_invites', 'phone_changes') and (table_name not in ('orders', 'balance_entries', 'withdrawals', 'top_ups') or privilege_type <> 'SELECT') $$,
  'orders, balances, withdrawals and top-ups are read-only, and admins, vouchers and invites are out of reach');

-- ── Reading: rows each actor sees ──
insert into public.addresses (user_id, label) values ('consumer', 'Rumah');
insert into public.device_tokens values ('token', 'consumer', 'consumer');
insert into public.partner_invites (partner_id, phone) values ('a0000000-0000-0000-0000-000000000000', '+6281100000009');
delete from public.notifications;
insert into public.notifications (user_id, app, title, body) values ('consumer', 'consumer', 't', 'b');

create table tests.reads as
select t as tbl, actor, tests.attempt(actor, format('select 1 from public.%I', t)) as seen
from tests.actors, unnest(array['partners', 'products', 'profiles', 'drivers', 'addresses', 'device_tokens',
  'notifications', 'admins', 'vouchers', 'partner_invites']) t;

create function tests.seen(p_table text) returns text language sql as $$
  select string_agg(actor || '=' || seen, ' ' order by actor collate "C") from tests.reads where tbl = p_table $$;
select is(tests.seen('partners'), 'admin=3 consumer=2 courier=2 courier-2=2 courier-new=2 guest=2 merchant-a=2 merchant-b=2 stranger=2', 'partners');
select is(tests.seen('products'), 'admin=4 consumer=3 courier=3 courier-2=3 courier-new=3 guest=3 merchant-a=3 merchant-b=3 stranger=3', 'products');
select is(tests.seen('profiles'), 'admin=8 consumer=1 courier=1 courier-2=1 courier-new=1 guest=denied merchant-a=1 merchant-b=1 stranger=1', 'profiles');
select is(tests.seen('drivers'), 'admin=3 consumer=0 courier=1 courier-2=1 courier-new=1 guest=denied merchant-a=0 merchant-b=0 stranger=0', 'drivers');
select is(tests.seen(t), 'admin=0 consumer=1 courier=0 courier-2=0 courier-new=0 guest=denied merchant-a=0 merchant-b=0 stranger=0', t)
  from unnest(array['addresses', 'device_tokens', 'notifications']) t;
select is(tests.seen(t), 'admin=denied consumer=denied courier=denied courier-2=denied courier-new=denied guest=denied merchant-a=denied merchant-b=denied stranger=denied', t)
  from unnest(array['admins', 'vouchers', 'partner_invites']) t;
select is(tests.attempt('merchant-c', 'select 1 from public.partners where not is_active'), '1', 'a merchant sees their own switched-off shop');
select is(tests.attempt('merchant-c', $$ select 1 from public.products where name = 'Tutup' $$), '1', '… and its products');

-- ── Orders: who sees an order in each state ──
create table tests.order_reads as
select status, fulfillment, actor, '1' = tests.attempt(actor,
  format('select 1 from public.orders where id = %L', tests.order(status, fulfillment))) as sees
from tests.states, tests.actors;
select results_eq($$ select status, fulfillment, string_agg(actor, ' ' order by actor collate "C") from tests.order_reads
  where sees group by 1, 2 order by 1, 2 $$,
  $$ values ('ACCEPTED', 'NEEDS_DRIVER', 'admin consumer merchant-a'),
    ('CANCELED', 'NEEDS_DRIVER', 'admin consumer merchant-a'),
    ('CLAIMED', 'NEEDS_DRIVER', 'admin consumer courier merchant-a'),
    ('DELIVERED', 'NEEDS_DRIVER', 'admin consumer courier merchant-a'),
    ('DELIVERED', 'SELF_DELIVER', 'admin consumer merchant-a'),
    ('FINISHED', 'NEEDS_DRIVER', 'admin consumer courier merchant-a'),
    ('FINISHED', 'SELF_DELIVER', 'admin consumer merchant-a'),
    ('IN_TRANSIT', 'NEEDS_DRIVER', 'admin consumer courier merchant-a'),
    ('PLACED', 'NEEDS_DRIVER', 'admin consumer merchant-a'),
    ('REJECTED', 'NEEDS_DRIVER', 'admin consumer merchant-a') $$, 'only the parties and admin');

-- ── The courier pool: only what the card shows ──
delete from public.orders;
select tests.order(status, fulfillment, case when (status, fulfillment) = ('ACCEPTED', 'NEEDS_DRIVER')
  then 'f9000000-0000-0000-0000-000000000000'::uuid else gen_random_uuid() end) from tests.states;
select is((select string_agg(actor || '=' || tests.attempt(actor, 'select 1 from public.courier_pool()'), ' ' order by actor collate "C") from tests.actors),
  'admin=0 consumer=0 courier=1 courier-2=1 courier-new=0 guest=denied merchant-a=0 merchant-b=0 stranger=0', 'only approved couriers read the pool, and only the unclaimed order is in it');
select tests.login('courier');
select results_eq('select to_jsonb(p) - ''number'' from public.courier_pool() p',
  $$ values ('{"id": "f9000000-0000-0000-0000-000000000000", "partner_name": "Shop A",
    "partner_location": {"latitude": 1.4748, "longitude": 124.8421, "place": "Manado"}, "distance": null,
    "products": [{"product": {"name": "Nasi"}, "quantity": 0}], "weight": null, "total": 25000,
    "delivery_fee": 5000, "amount": 0, "selected_time": null, "selected_date": null, "ready_at": null, "due": false, "joins": null}'::jsonb) $$,
  'the pool has no name, phone, note or address of the customer');
select is_empty('select 1 from public.orders where id = ''f9000000-0000-0000-0000-000000000000''', 'and the order itself is hidden');
select public.claim_order('f9000000-0000-0000-0000-000000000000');
select results_eq($$ select order_by ->> 'phone', delivery #>> '{destination,detail}' from public.orders where id = 'f9000000-0000-0000-0000-000000000000' $$,
  $$ values ('+6281100000001', 'Pagar biru') $$, 'who claims it sees whom to call and where to go');
select is(public.release_order('f9000000-0000-0000-0000-000000000000')::text, '', 'releasing it returns nothing');
select is_empty('select 1 from public.orders where id = ''f9000000-0000-0000-0000-000000000000''', 'and hides it again');
reset role;

-- ── Writing: rows changed, or denied ──
create table tests.writes (who text, what text, expected text, sql text);
insert into tests.writes values
  ('merchant-a', 'edits own shop', '1', $$ update public.partners set name = 'X' where name = 'Shop A' $$),
  ('merchant-a', 'edits another shop', '0', $$ update public.partners set name = 'X' where name = 'Shop B' $$),
  ('admin', 'edits any shop', '1', $$ update public.partners set name = 'X' where name = 'Shop B' $$),
  ('consumer', 'edits a shop', '0', $$ update public.partners set name = 'X' $$),
  ('guest', 'edits a shop', 'denied', $$ update public.partners set name = 'X' $$),
  ('merchant-a', 'switches own shop on or off', 'denied', $$ update public.partners set is_active = true $$),
  ('merchant-a', 'sets own hours', '1', $$ update public.partners set day_hours = '{"7": null}' where name = 'Shop A' $$),
  ('merchant-a', 'sets hours of another shop', '0', $$ update public.partners set day_hours = '{"7": null}' where name = 'Shop B' $$),
  ('merchant-a', 'sets own rating', 'denied', $$ update public.partners set rating = 5 $$),
  ('merchant-a', 'sets own product rating', 'denied', $$ update public.products set rating = 5 $$),
  ('merchant-a', 'adds a product already rated', 'denied', $$ insert into public.products (partner_id, name, rating) values ('a0000000-0000-0000-0000-000000000000', 'X', 5) $$),
  ('merchant-a', 'creates a shop', 'denied', $$ insert into public.partners (name) values ('X') $$),
  ('admin', 'deletes a shop', 'denied', $$ delete from public.partners $$),
  ('merchant-a', 'adds a product', '1', $$ insert into public.products (partner_id, name) values ('a0000000-0000-0000-0000-000000000000', 'X') $$),
  ('merchant-a', 'adds a product to another shop', 'denied', $$ insert into public.products (partner_id, name) values ('b0000000-0000-0000-0000-000000000000', 'X') $$),
  ('consumer', 'adds a product', 'denied', $$ insert into public.products (partner_id, name) values ('a0000000-0000-0000-0000-000000000000', 'X') $$),
  ('merchant-a', 'edits own products only', '2', $$ update public.products set price = 1 $$),
  ('merchant-a', 'moves a product to another shop', 'denied', $$ update public.products set partner_id = 'b0000000-0000-0000-0000-000000000000' $$),
  ('merchant-a', 'deletes own products only', '2', $$ delete from public.products $$),
  ('admin', 'deletes products', '0', $$ delete from public.products $$),
  ('consumer', 'edits own profile only', '1', $$ update public.profiles set name = 'X' $$),
  ('consumer', 'takes over a shop', 'denied', $$ update public.profiles set partner_id = 'a0000000-0000-0000-0000-000000000000' $$),
  ('consumer', 'changes own id', 'denied', $$ update public.profiles set id = 'admin' $$),
  ('newcomer', 'creates a profile directly', 'denied', $$ insert into public.profiles (id, name) values ('newcomer', 'X') $$),
  ('consumer', 'makes self admin', 'denied', $$ insert into public.admins values ('consumer') $$),
  ('consumer', 'registers as courier', '1', $$ insert into public.drivers (id, name, phone) values ('consumer', 'X', '+6281100000001') $$),
  ('consumer', 'registers as courier with a phone that is not verified', 'denied', $$ insert into public.drivers (id, name, phone) values ('consumer', 'X', '+6281100000009') $$),
  ('consumer', 'registers someone else as courier', 'denied', $$ insert into public.drivers (id, name, phone) values ('stranger', 'X', '+6281100000001') $$),
  ('consumer', 'registers already approved', 'denied', $$ insert into public.drivers (id, name, phone, status) values ('consumer', 'X', '+6281100000001', 'APPROVED') $$),
  ('courier-new', 'approves self', 'denied', $$ update public.drivers set status = 'APPROVED' $$),
  ('courier-new', 'sets own rating', 'denied', $$ update public.drivers set rating = 5 $$),
  ('courier', 'edits the details the admin checked', '0', $$ update public.drivers set plate = 'DB 1' $$),
  ('admin', 'puts the details of a courier right', '1', $$ update public.drivers set name = 'X', vehicle = 'X', plate = 'DB 1' where id = 'courier' $$),
  ('admin', 'changes the phone of a courier without their login', 'denied', $$ update public.drivers set phone = '1' where id = 'courier' $$),
  ('consumer', 'registers as courier with a bank account', '1', $$ insert into public.drivers (id, name, phone, bank, account_number, account_owner) values ('consumer', 'X', '+6281100000001', 'BRI', '123456', 'X') $$),
  ('courier', 'edits the bank account the admin checked', '0', $$ update public.drivers set account_number = '999999' $$),
  ('admin', 'puts the bank account of a courier right', '1', $$ update public.drivers set bank = 'BCA', account_number = '1234567890', account_owner = 'X' where id = 'courier' $$),
  ('consumer', 'registers as a courier of Mapalus', 'denied', $$ insert into public.drivers (id, name, phone, is_backup) values ('consumer', 'X', '+6281100000001', true) $$),
  ('courier', 'makes themselves a courier of Mapalus', '0', $$ update public.drivers set is_backup = true $$),
  ('courier', 'forgets the offers they missed', 'denied', $$ update public.drivers set missed_offers = 0 $$),
  ('admin', 'marks a courier of Mapalus', '1', $$ update public.drivers set is_backup = true where id = 'courier' $$),
  ('admin', 'sets the rating of a courier', 'denied', $$ update public.drivers set rating = 5 $$),
  ('admin', 'approves without the RPC', 'denied', $$ update public.drivers set status = 'APPROVED' $$),
  ('consumer', 'places an order directly', 'denied', $$ insert into public.orders (id) values (gen_random_uuid()) $$),
  ('merchant-a', 'changes an order directly', 'denied', $$ update public.orders set status = 'FINISHED' $$),
  ('admin', 'changes an order directly', 'denied', $$ update public.orders set status = 'FINISHED' $$),
  ('consumer', 'deletes an order', 'denied', $$ delete from public.orders $$),
  ('consumer', 'adds an address', '1', $$ insert into public.addresses (label) values ('Kantor') $$),
  ('consumer', 'adds an address for someone else', 'denied', $$ insert into public.addresses (user_id, label) values ('stranger', 'X') $$),
  ('stranger', 'edits another address', '0', $$ update public.addresses set label = 'X' $$),
  ('stranger', 'deletes another address', '0', $$ delete from public.addresses $$),
  ('consumer', 'marks own notification read', '1', $$ update public.notifications set is_read = true where title = 't' $$),
  ('consumer', 'rewrites a notification', 'denied', $$ update public.notifications set title = 'X' $$),
  ('consumer', 'writes a notification', 'denied', $$ insert into public.notifications (user_id, app, title, body) values ('stranger', 'consumer', 'X', 'X') $$),
  ('stranger', 'deletes another notification', '0', $$ delete from public.notifications $$),
  ('consumer', 'removes own device', '1', $$ delete from public.device_tokens $$),
  ('stranger', 'removes another device', '0', $$ delete from public.device_tokens $$),
  ('admin', 'edits config', '1', $$ update public.app_config set value = '{}' where key = 'delivery_fee' $$),
  ('admin', 'adds config', '1', $$ insert into public.app_config values ('new_key', '[]') $$),
  ('merchant-a', 'edits config', '0', $$ update public.app_config set value = '{}' $$),
  ('merchant-a', 'adds config', 'denied', $$ insert into public.app_config values ('x', '{}') $$),
  ('guest', 'edits config', 'denied', $$ update public.app_config set value = '{}' $$);
select is(tests.attempt(who, sql), expected, who || ' ' || what) from tests.writes;

-- ── A token only counts if Firebase issued it for this project ──
select tests.login('consumer', '{"iss": "https://securetoken.google.com/other", "aud": "other"}');
select is_empty('select 1 from public.profiles', 'another Firebase project sees nothing');
select tests.login('consumer', '{"iss": "https://x.supabase.co/auth/v1", "aud": "authenticated"}');
select is_empty('select 1 from public.profiles', 'a Supabase account sees nothing');
select throws_ok($$ select public.claim_profile() $$, '42501', 'not_signed_in', '… and cannot call the RPCs');

-- ── One Utama per user ──
select tests.login('consumer');
insert into public.addresses (label, is_primary) values ('Satu', true);
insert into public.addresses (label, is_primary) values ('Dua', true);
select results_eq($$ select label from public.addresses where is_primary $$, $$ values ('Dua') $$, 'the newest Utama replaces the old one');

reset role;
select throws_ok($$ update public.drivers set bank = 'BCA', account_number = '1234567890' where id = 'courier' $$, '23514', null, 'a bank account is whole');
select throws_ok($$ update public.drivers set bank = 'BCA', account_number = '12-34567', account_owner = 'X' where id = 'courier' $$, '23514', null, '… with a number of digits');

-- ── Images: a partner may only touch its own folder ──
insert into storage.objects (bucket_id, name) values ('partners', 'b0000000-0000-0000-0000-000000000000/logo.jpg');
select is(tests.attempt('merchant-a', $$ insert into storage.objects (bucket_id, name) values ('products', 'a0000000-0000-0000-0000-000000000000/x.jpg') $$), '1', 'own folder');
select is(tests.attempt('merchant-a', $$ insert into storage.objects (bucket_id, name) values ('products', 'b0000000-0000-0000-0000-000000000000/x.jpg') $$), 'denied', 'not another partner''s folder');
select is(tests.attempt('merchant-a', $$ insert into storage.objects (bucket_id, name) values ('products', 'x.jpg') $$), 'denied', 'not outside a folder');
select tests.login('merchant-a');
select is((select count(*)::int from storage.objects), 0, 'another partner''s files are not listed');
select is(public.is_admin(), false, 'a merchant is not an admin');
reset role;
select is(tests.attempt('consumer', $$ insert into storage.objects (bucket_id, name) values ('partners', 'a0000000-0000-0000-0000-000000000000/x.jpg') $$), 'denied', 'a consumer adds no images');
select tests.login('admin'); select is(public.is_admin(), true, 'an admin is'); reset role;

-- ── Courier ID photos: the courier's own until a decision, and an admin's to open and delete ──
create table tests.id_photos as
select actor, folder, tests.attempt(actor, format(
  'insert into storage.objects (bucket_id, name) values (''courier-ids'', %L)', folder || '/ktp.jpg')) as added
from tests.actors, unnest(array['stranger', 'courier-new', 'courier']) folder;
select results_eq($$ select actor, folder from tests.id_photos where added = '1' order by actor collate "C" $$,
  $$ values ('courier-new', 'courier-new'), ('stranger', 'stranger') $$,
  'only your own folder, before registering or while waiting, never after the decision');
select is(tests.attempt('stranger', $$ insert into storage.objects (bucket_id, name) values ('courier-ids', 'stranger/x.jpg') $$),
  'denied', 'only the two photos the console deletes');
select is((select public from storage.buckets where id = 'courier-ids'), false, 'nobody opens them by URL');
insert into storage.objects (bucket_id, name) values ('courier-ids', 'courier-new/ktp.jpg'), ('courier-ids', 'courier/ktp.jpg');
select is((select string_agg(actor || '=' || tests.attempt(actor,
  $$ select 1 from storage.objects where bucket_id = 'courier-ids' and name in ('courier-new/ktp.jpg', 'courier/ktp.jpg') $$), ' ' order by actor collate "C") from tests.actors),
  'admin=2 consumer=0 courier=0 courier-2=0 courier-new=1 guest=0 merchant-a=0 merchant-b=0 stranger=0', 'who can open them');

select * from finish();
rollback;
