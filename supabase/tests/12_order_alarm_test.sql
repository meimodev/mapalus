-- "Antar sekarang": for whom it rings, and how often.
begin;
\ir setup.psql
select no_plan();

create function tests.rung() returns text language sql as $$
  select string_agg(user_id, ' ' order by user_id) from public.notifications where payload ->> 'type' = 'order_alarm'
$$;
create function tests.later(p_wait interval) returns void language sql as $$
  update public.notifications set created_at = created_at - p_wait
$$;
create function tests.on_demand(p_id uuid) returns void language plpgsql as $$
begin
  perform tests.order('PLACED', p_id => p_id);
  update public.orders set delivery = delivery || '{"selected_time": {"id": "now", "name": "NOW"}}' where id = p_id;
  update public.orders set status = 'ACCEPTED' where id = p_id;
end $$;
update public.app_config set value = jsonb_set(value, '{operating_hours}', '{"open": "00:00", "close": "23:59:59"}') where key = 'delivery_time';

-- ── The switch ──
select is((select bool_or(on_duty) from public.drivers), false, 'nobody is on duty until they say so');
select is((select string_agg(actor || '=' || tests.attempt(actor, 'select public.set_on_duty(true)'), ' ' order by actor collate "C") from tests.actors),
  'admin=driver_not_found consumer=driver_not_found courier=1 courier-2=1 courier-new=driver_not_found guest=denied merchant-a=driver_not_found merchant-b=driver_not_found stranger=driver_not_found',
  'only an approved courier goes on duty');
select is(tests.attempt('courier', 'update public.drivers set on_duty = true'), 'denied', 'and only through the function');
select is(tests.attempt('courier', 'select 1 from public.order_declines'), 'denied', 'who declined is not for the app');

-- ── Who hears it ──
select tests.on_demand('f1000000-0000-0000-0000-000000000000');
select is(tests.rung(), null, 'off duty: no alarm');
select is((select count(*) from public.notifications where user_id = 'courier'), 0::bigint, 'and no other notice');

update public.drivers set on_duty = true;
select private.ring_couriers();
select is(tests.rung(), 'courier courier-2', 'on duty: every approved courier, within a minute');
select is((select body from public.notifications where user_id = 'courier'), 'Shop A · Ongkir Rp 5.000', 'with the shop and the ongkir');

-- ── How often ──
create temp table first_ring as select id from public.notifications where payload ->> 'type' = 'order_alarm';
select tests.later('2 minutes');
select private.ring_couriers();
select is((select count(*) from public.notifications n join first_ring using (id)), 2::bigint, 'not again after 2 minutes');
select tests.later('1 minute');
select tests.login('courier'); select public.decline_order('f1000000-0000-0000-0000-000000000000'); reset role;
select private.ring_couriers();
select is(tests.rung(), 'courier-2', 'again after 3, but not for who declined');
select is((select count(*) from public.notifications n join first_ring using (id)), 0::bigint, 'as a new notice, which sends a new push');
select tests.login('courier');
select is((select count(*) from public.courier_pool() where selected_time ->> 'name' = 'NOW'), 1::bigint, 'who declined can still find it');
reset role;

-- One at a time
select tests.on_demand('f2000000-0000-0000-0000-000000000000');
select is((select string_agg(user_id, ' ') from public.notifications where payload ->> 'order_id' = 'f2000000-0000-0000-0000-000000000000'
  and payload ->> 'type' = 'order_alarm'), 'courier', 'a second order waits while the first still rings');
select tests.later('1 minute');
select private.ring_couriers();
select is((select count(*) from public.notifications where payload ->> 'order_id' = 'f2000000-0000-0000-0000-000000000000'
  and payload ->> 'type' = 'order_alarm'), 2::bigint, 'and rings after it');

-- ── Not on a trip, and not for what they just let go ──
delete from public.orders; delete from public.notifications;
select tests.order('IN_TRANSIT', p_id => 'f3000000-0000-0000-0000-000000000000'); -- by `courier`
select tests.on_demand('f4000000-0000-0000-0000-000000000000');
select is(tests.rung(), 'courier-2', 'not during a trip');
select tests.login('courier-2'); select public.claim_order('f4000000-0000-0000-0000-000000000000'); reset role;
delete from public.notifications;
update public.orders set status = 'DELIVERED' where id = 'f3000000-0000-0000-0000-000000000000';
select tests.login('courier-2'); select public.release_order('f4000000-0000-0000-0000-000000000000'); reset role;
select is(tests.rung(), 'courier', 'released: rings for the others');

-- ── Only who can pay for it ──
delete from public.orders; delete from public.notifications;
update public.app_config set value = jsonb_set(value, '{active}', 'true') where key = 'balance';
insert into public.balance_entries (driver_id, kind, amount, reference, recorded_by) values
  ('courier', 'TOP_UP', 20000, 'T1', 'admin'), ('courier-2', 'TOP_UP', 19999, 'T2', 'admin');
select tests.on_demand('f5000000-0000-0000-0000-000000000000');
select is(tests.rung(), 'courier', 'the balance must cover it, as at the claim');
update public.app_config set value = jsonb_set(value, '{active}', 'false') where key = 'balance';

-- ── Hours, and orders for later ──
delete from public.notifications;
update public.app_config set value = jsonb_set(value, '{operating_hours}', '{"open": "00:00", "close": "00:00"}') where key = 'delivery_time';
select private.ring_couriers();
select is(tests.rung(), null, 'nobody is woken outside operating hours');
delete from public.orders;
select tests.order('ACCEPTED');
select results_eq($$ select user_id, payload ->> 'type' from public.notifications where user_id like 'courier%' order by 1 $$,
  $$ values ('courier', 'order_pool'), ('courier-2', 'order_pool') $$, 'an order for later is a plain notice');

select * from finish();
rollback;
