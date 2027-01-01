-- Changing a verified number: by the person, and by an admin for a courier or shop.
begin;
\ir setup.psql
select no_plan();

-- A login with a number, from so many seconds ago.
create function tests.login_with(p_uid text, p_phone text, p_age int default 0) returns void language sql as $$
  select tests.login(p_uid, jsonb_build_object('phone_number', p_phone, 'iat', floor(extract(epoch from now())) - p_age)) $$;

-- ── A customer, with an order in every state ──
select tests.order(status, fulfillment) from tests.states;
select tests.login_with('consumer', '+6281100000001', 600);
select is((select phone from public.claim_profile()), '+6281100000001', 'nothing changed yet');
reset role;
select is((select phone_at from public.profiles where id = 'consumer'), null, '… and nothing is written');
select tests.login_with('consumer', '+6281100000099');
select is((select phone from public.claim_profile()), '+6281100000099', 'the profile gets the new number');
reset role;
select results_eq($$ select order_by ->> 'phone', string_agg(distinct status, ' ' order by status) from public.orders group by 1 order by 1 $$,
  $$ values ('+6281100000001', 'CANCELED FINISHED REJECTED'), ('+6281100000099', 'ACCEPTED CLAIMED DELIVERED IN_TRANSIT PLACED') $$,
  'running orders get it, those that ended keep the old one');

-- ── The other app on the same phone still has the login from before ──
select tests.login_with('consumer', '+6281100000001', 600);
select is((select phone from public.claim_profile()), '+6281100000099', 'an older login does not put the old number back');
select is(private.login_phone(), '+6281100000099', '… and the new one counts for it');
select throws_ok($$ insert into public.drivers (id, name, phone) values ('consumer', 'X', '+6281100000001') $$, '42501', null,
  'nobody becomes a courier with a number they gave up');
select is((public.place_order(gen_random_uuid(), '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": 2}]',
  '{"latitude": 1.4748, "longitude": 124.8421}', 'noon', 'CASH', 31000)).order_by ->> 'phone', '+6281100000099', 'nor is it on a new order');
reset role;

-- ── A courier on the way ──
update public.profiles set phone = '+6281100000002' where id = 'courier';
update public.orders set driver_phone = '+6281100000002' where driver_id = 'courier';
select tests.login_with('courier', '+6281100000098');
select is((select phone from public.claim_profile()), '+6281100000098', 'a courier changes it the same way');
reset role;
select is((select phone from public.drivers where id = 'courier'), '+6281100000098', 'the courier record follows');
select results_eq($$ select driver_phone, string_agg(distinct status, ' ' order by status) from public.orders where driver_id = 'courier' group by 1 order by 1 $$,
  $$ values ('+6281100000002', 'FINISHED'), ('+6281100000098', 'CLAIMED DELIVERED IN_TRANSIT') $$, 'and so do the orders being delivered');

-- ── A shop ──
update public.profiles set phone = '+6281100000003' where id like 'merchant-%';
update public.partners set phone = '+6281100000003' where name = 'Shop A';
update public.partners set phone = '+6281100000077' where name = 'Shop B';
select tests.login_with('merchant-a', '+6281100000097');
select isnt((select partner_id from public.claim_profile()), null, 'the shop stays with its login');
select tests.login_with('merchant-b', '+6281100000096');
select public.claim_profile();
reset role;
select results_eq($$ select name, phone from public.partners where name <> 'Shop C' order by 1 $$,
  $$ values ('Shop A', '+6281100000097'), ('Shop B', '+6281100000077') $$, 'its contact follows only if it was the same number');

-- ── By an admin ──
select is(tests.attempt(actor, sql), 'denied', actor || ' cannot: ' || sql)
from tests.actors, unnest(array[$$select public.start_phone_change('courier', '+6281100000095')$$,
  $$select public.finish_phone_change(gen_random_uuid())$$]) sql
where actor <> 'admin';
insert into public.profiles (id, name) values ('admin', 'Admin');
insert into public.drivers (id, name) values ('admin', 'Admin');
select tests.login('admin', '{"email": "admin@example.com"}');
select throws_ok(format('select public.start_phone_change(%L, %L)', u, p), 'P0001', e, n) from (values
  ('courier', '0812', 'phone_invalid', 'the number must be +628…'), ('courier', null, 'phone_invalid', 'and there must be one'),
  ('consumer', '+6281100000095', 'phone_change_not_allowed', 'not for a customer'),
  ('nobody', '+6281100000095', 'phone_change_not_allowed', 'nor for nobody'),
  ('admin', '+6281100000095', 'phone_change_not_allowed', 'nor for an admin')) t (u, p, e, n);
create temp table change on commit drop as select public.start_phone_change('courier', '+6281100000095') as id;
reset role;
insert into public.device_tokens values ('old phone', 'courier', 'partner'), ('other', 'consumer', 'consumer');
select results_eq('select user_id, old_phone, new_phone, changed_by, done_at is null from public.phone_changes',
  $$ values ('courier', '+6281100000098', '+6281100000095', 'admin@example.com', true) $$, 'it is on record before Firebase is asked');
select is((select phone from public.drivers where id = 'courier'), '+6281100000098', 'and changes nothing yet');
select tests.login('admin');
select lives_ok('select public.finish_phone_change(id) from change', 'the admin finishes it');
select lives_ok('select public.finish_phone_change(id) from change', '… and again, after a lost answer');
reset role;
select results_eq($$ select p.phone, d.phone, c.done_at is not null from public.profiles p join public.drivers d using (id)
  join public.phone_changes c on c.user_id = p.id where p.id = 'courier' $$, $$ values ('+6281100000095', '+6281100000095', true) $$, 'the number is changed');
select results_eq('select token from public.device_tokens', $$ values ('other') $$, 'the old phone gets no more messages');
select tests.login_with('courier', '+6281100000098', 600);
select is((select phone from public.claim_profile()), '+6281100000095', 'and its login, good for an hour more, cannot undo it');
select tests.login('admin');
select lives_ok($$ select public.start_phone_change('merchant-b', '+6281100000094') $$, 'a shop too');
reset role;
delete from public.orders;
delete from public.profiles where id = 'courier';
select is_empty($$ select 1 from public.phone_changes where user_id = 'courier' $$, 'the record goes with the account');

select * from finish();
rollback;
