-- For whom an order that is due rings, in what order, and who may take it. ADR-0017 and ADR-0021.
begin;
\ir setup.psql
select no_plan();

create function tests.rung() returns text language sql as $$
  select string_agg(user_id, ' ' order by user_id) from public.notifications where payload ->> 'type' = 'order_alarm'
$$;
-- Whose phone rings now, and for which order (its first two characters).
create function tests.ringing() returns text language sql as $$
  select string_agg(driver_id || ':' || left(order_id::text, 2), ' ' order by order_id, driver_id) from public.order_offers
  where not closed and until > now()
$$;
-- Lets time go by, then runs the dispatcher.
create function tests.pass(p_wait interval default '0') returns text language plpgsql as $$
begin
  update public.order_offers set offered_at = offered_at - p_wait, until = until - p_wait;
  update public.order_dispatch set created_at = created_at - p_wait, requested_at = requested_at - p_wait,
    open_at = open_at - p_wait, backup_at = backup_at - p_wait;
  update public.orders set confirmed_at = confirmed_at - p_wait, ready_at = ready_at - p_wait, claimed_at = claimed_at - p_wait;
  perform private.dispatch_orders();
  return tests.ringing();
end $$;
create function tests.id(p_short text) returns uuid language sql as $$ select (p_short || '000000-0000-0000-0000-000000000000')::uuid $$;
-- An accepted order at Shop A. The customer is `p_north` km north of the shop.
create function tests.due(p_short text, p_ready int default 10, p_north double precision default 1, p_slot timestamptz default null)
returns void language plpgsql as $$
begin
  perform tests.order('PLACED', p_id => tests.id(p_short));
  update public.orders set delivery = jsonb_build_object(
    'destination', jsonb_build_object('latitude', 1.4748 + p_north / 111.2, 'longitude', 124.8421, 'place', 'Rumah'),
    'selected_time', jsonb_build_object('name', case when p_slot is null then 'NOW' else 'NOON' end),
    'selected_date', coalesce(p_slot, now())) where id = tests.id(p_short);
  perform tests.login('merchant-a');
  perform public.accept_order(tests.id(p_short), 'NEEDS_DRIVER', p_ready);
  perform set_config('role', 'postgres', true);
end $$;
create function tests.step(p_actor text, p_step text, p_short text) returns text language plpgsql as $$
begin
  perform tests.login(p_actor);
  execute format('select public.%I(%L)', p_step, tests.id(p_short));
  perform set_config('role', 'postgres', true);
  return 'ok';
exception when others then
  return sqlerrm;
end $$;
-- `p_north` km north of Shop A.
create function tests.at(p_driver text, p_north double precision) returns void language plpgsql as $$
begin
  perform tests.login(p_driver);
  perform public.set_position(1.4748 + p_north / 111.2, 124.8421);
  perform set_config('role', 'postgres', true);
end $$;
create function tests.clear() returns void language sql as $$
  delete from public.orders; delete from public.notifications;
  update public.drivers set missed_offers = 0
$$;

update public.app_config set value = jsonb_set(value, '{operating_hours}', '{"open": "00:00", "close": "23:59:59"}') where key = 'delivery_time';
insert into public.profiles (id, name) values ('courier-3', 'C3'), ('courier-4', 'C4'), ('house', 'House');
insert into public.drivers (id, name, status) values ('courier-3', 'C3', 'APPROVED'), ('courier-4', 'C4', 'APPROVED'), ('house', 'House', 'APPROVED');

-- ── The switch and the position ──
select is((select bool_or(on_duty) from public.drivers), false, 'nobody is on duty until they say so');
select is((select string_agg(actor || '=' || tests.attempt(actor, 'select public.set_on_duty(true)'), ' ' order by actor collate "C") from tests.actors),
  'admin=driver_not_found consumer=driver_not_found courier=1 courier-2=1 courier-new=driver_not_found guest=denied merchant-a=driver_not_found merchant-b=driver_not_found stranger=driver_not_found',
  'only an approved courier goes on duty');
select is(tests.attempt('courier', 'update public.drivers set on_duty = true'), 'denied', 'and only through the function');
select is((select string_agg(distinct tests.attempt('courier', 'select 1 from public.' || t), ' ')
  from unnest(array['order_declines', 'order_offers', 'order_dispatch', 'courier_positions']) t), 'denied', 'how an order is given out is not for the app');
select is(tests.attempt('courier', 'update public.drivers set is_backup = true'), '0', 'nobody makes themselves a Mapalus courier');
select is(tests.attempt('admin', $$ update public.drivers set is_backup = true where id = 'house' $$), '1', 'an admin does');
select tests.at('courier', 1);
select is((select count(*) from public.courier_positions), 0::bigint, 'off duty no position is kept');
update public.drivers set on_duty = true where id like 'courier%' and status = 'APPROVED';
update public.drivers set is_backup = true where id = 'house';
select tests.at('courier', 1);
select tests.at('courier', 2);
select is((select count(*) from public.courier_positions), 1::bigint, 'on duty only the last one');
select is(tests.attempt('courier', 'select public.set_position(91, 0)') like '%violates check%', true, 'not a place on earth');
update public.drivers set on_duty = false where id = 'courier';
select is((select count(*) from public.courier_positions), 0::bigint, 'going off duty forgets it');
update public.drivers set on_duty = true where id = 'courier';

-- ── The best first, one by one ──
-- Food in 10 minutes: whoever is there in time ties on that, so the shorter ride wins.
select tests.at('courier', 3), tests.at('courier-2', 0.5), tests.at('courier-3', 1.5), tests.at('courier-4', 4);
select tests.due('f1');
select is(tests.rung(), null, 'accepting itself rings for nobody');
select is(tests.pass(), 'courier-2:f1', 'the nearest first, alone');
select is((select payload ->> 'seconds' from public.notifications where user_id = 'courier-2'), '30', 'for 30 seconds');
select is((select body from public.notifications where user_id = 'courier-2'), 'Shop A · Ongkir Rp 5.000', 'with the shop and the ongkir');
select is((select ranked from public.order_dispatch), '{courier-2,courier-3,courier}', 'three are ranked');
select is(tests.step('courier-3', 'claim_order', 'f1'), 'order_not_available', 'nobody else can take it meanwhile');
select tests.login('courier-3'); select is((select count(*) from public.courier_pool()), 0::bigint, 'or see it'); reset role;
select tests.login('courier-2'); select results_eq('select due, ready_at = now() + interval ''10 minutes'', joins from public.courier_pool()',
  'values (true, true, null::int)', 'the one it is offered to sees it, and when the food is ready'); reset role;
select is(tests.pass('29 seconds'), 'courier-2:f1', 'still theirs after 29 seconds');
select is(tests.pass('1 second'), 'courier-3:f1', 'the next one after 30');
select is((select missed_offers from public.drivers where id = 'courier-2'), 1, 'no answer is counted');
select is(tests.step('courier-3', 'decline_order', 'f1'), 'ok', 'declined');
select is(tests.pass(), 'courier:f1', 'a no makes it the next one''s turn at once');
select is((select missed_offers from public.drivers where id = 'courier-3'), 0, 'and is not a miss');
select is(tests.attempt('courier-2', format('select public.claim_order(%L)', tests.id('f1'))), '1', 'an answer that comes late still counts');

-- ── Then everyone ──
select is(tests.pass('30 seconds'), 'courier-4:f1', 'after three, everyone who did not just hear it');
select is((select payload ->> 'seconds' from public.notifications where user_id = 'courier-4'), '45', 'for 45 seconds');
select is(tests.attempt('courier', format('select public.claim_order(%L)', tests.id('f1'))), '1', 'and anyone can take it');
select is(tests.attempt('courier-3', format('select public.claim_order(%L)', tests.id('f1'))), '1', 'also who declined');
select is(tests.attempt('house', format('select public.claim_order(%L)', tests.id('f1'))), 'order_not_available', 'but not yet Mapalus'' own');
select is(tests.pass('2 minutes'), 'courier-2:f1', 'each again after 3 minutes, but not who declined');
select is((select missed_offers from public.drivers where id = 'courier-4'), 0, 'no miss when it rang for all');

-- ── Then Mapalus' own ──
select is(tests.pass('2 minutes 50 seconds') like '%house%', false, 'not before 5 minutes');
select is(tests.pass('10 seconds') like '%house:f1%', true, 'after 5 minutes, with the switch off');
select is(tests.step('house', 'claim_order', 'f1'), 'ok', 'and they can take it');
select is((select count(*) from public.order_dispatch) + (select count(*) from public.order_offers), 0::bigint, 'nothing is left of the search');
select tests.due('f2'); select tests.pass();
select is(tests.attempt('house', format('select public.claim_order(%L)', tests.id('f2'))), 'order_not_available', 'the next order goes to the others first again');
select tests.clear();

-- Nobody else: at once, also during a trip
update public.drivers set on_duty = false;
select tests.due('f1');
select is(tests.pass(), 'house:f1', 'with nobody else on duty at once');
select is(tests.step('house', 'claim_order', 'f1'), 'ok', 'and can take it');
select tests.due('f2', p_north => 20);
select is(tests.pass(), 'house:f2', 'also during a trip');
select tests.clear();
update public.app_config set value = jsonb_set(value, '{active}', 'true') where key = 'balance';
select tests.due('f1');
select is(tests.pass(), null, 'but not without the balance for it');
update public.app_config set value = jsonb_set(value, '{active}', 'false') where key = 'balance';
select tests.clear();
update public.drivers set on_duty = true where id like 'courier%' and status = 'APPROVED';

-- ── The score ──
select tests.at('courier', 0.5), tests.at('courier-2', 1), tests.at('courier-3', 4.5);
select tests.order('DELIVERED', p_id => tests.id('e1')); -- by `courier`, just now
select tests.due('f1');
select tests.pass();
select is((select ranked from public.order_dispatch), '{courier-2,courier,courier-3}', 'who waited long goes before who is a little nearer');
select tests.clear();
select tests.at('courier', 0.5), tests.at('courier-2', 6);
delete from public.courier_positions where driver_id = 'courier-3';
select tests.due('f1');
select tests.pass();
select is((select ranked from public.order_dispatch), '{courier}', 'only who is within 5 km');
select tests.clear();
update public.courier_positions set updated_at = now() - interval '10 minutes' where driver_id = 'courier';
select tests.due('f1');
select is(tests.pass(), 'courier:f1 courier-2:f1 courier-3:f1 courier-4:f1', 'nobody known to be near: everyone at once');
select results_eq($$ select user_id, title from public.notifications where payload ->> 'type' = 'position_lost' $$,
  $$ values ('courier', 'Buka Mapalus Partner') $$, 'and a phone that went quiet is told');
select tests.pass('1 minute');
select is((select count(*) from public.notifications where payload ->> 'type' = 'position_lost'), 1::bigint, 'once');
select tests.clear();
select tests.at('courier', 0.1);
select tests.due('f1');
update public.orders set partner_id = 'b0000000-0000-0000-0000-000000000000'; -- not on the map
select is(tests.pass(), 'courier:f1 courier-2:f1 courier-3:f1 courier-4:f1', 'a shop without a point: everyone');
select tests.clear();

-- ── Same shop, one trip ──
select tests.at('courier', 1), tests.at('courier-2', 0.2), tests.at('courier-3', 0.3), tests.at('courier-4', 0.4);
select tests.due('f1', 10, 1), tests.due('f2', 20, 2);
select is(tests.pass(), 'courier-2:f1', 'the second order waits for the courier of the first');
select is(tests.step('courier-2', 'claim_order', 'f1'), 'ok', 'a courier takes the first');
select tests.at('courier-3', 0.01);
select is(tests.pass(), 'courier-2:f2', 'who gets it too, before someone nearer');
select tests.login('courier-2');
select is((select joins from public.courier_pool())::bigint, (select number::bigint from public.orders where id = tests.id('f1')), 'and sees which order it joins'); reset role;
select is(tests.step('courier-2', 'claim_order', 'f2'), 'ok', 'two in one trip');
select tests.due('f3', 10, 1);
select is(tests.pass(), 'courier-3:f3', 'not three');
select is(tests.step('courier-2', 'claim_order', 'f3'), 'order_not_available', 'not even when they try');
select is(tests.step('courier-3', 'claim_order', 'f3'), 'ok', 'who takes it');
select tests.due('f4', 30, 1), tests.due('f5', 10, 4.5);
select is(tests.pass(), 'courier-4:f4 courier:f5', 'not when the food is ready much later, or the customers live apart');
select tests.clear();
select tests.due('f1', 10, 1);
select tests.pass();
select is(tests.step('courier-3', 'claim_order', 'f1') || tests.step('courier-3', 'mark_in_transit', 'f1'), 'okok', 'claimed and picked up');
select is((select round(private.distance_km(latitude, longitude, 1.4748, 124.8421)::numeric, 1) from public.courier_positions where driver_id = 'courier-3'), 0.0, 'picked up: they are at the shop');
select tests.due('f2', 10, 1);
select is(tests.pass() like '%courier-3%', false, 'nor after the first was picked up');
select is(tests.step('courier-3', 'mark_delivered', 'f1'), 'ok', 'delivered');
select is((select round(private.distance_km(latitude, longitude, 1.4748, 124.8421)::numeric, 1) from public.courier_positions where driver_id = 'courier-3'), 1.0, 'delivered: they are at the customer');
select tests.clear();
-- The first order finds nobody: the second does not wait forever
select tests.due('f1', 10, 1), tests.due('f2', 10, 1);
select is(tests.pass(), 'courier-2:f1', 'one rings, one waits');
select is(tests.pass('60 seconds'), 'courier-4:f1 courier-2:f2', 'for a minute at most');
select tests.clear();

-- ── Three misses ──
select tests.at('courier', 1);
delete from public.courier_positions where driver_id <> 'courier';
update public.drivers set missed_offers = 2 where id = 'courier';
select tests.due('f1');
select tests.pass(), tests.pass('30 seconds');
select results_eq($$ select on_duty, missed_offers, (select count(*) from public.courier_positions) from public.drivers where id = 'courier' $$,
  'values (false, 0, 0::bigint)', 'the third miss in a row ends the duty');
select is((select title from public.notifications where payload ->> 'type' = 'duty_off'), 'Kamu tidak lagi menerima pesanan', 'and they are told');
update public.drivers set on_duty = true, missed_offers = 2 where id = 'courier';
select is(tests.step('courier', 'claim_order', 'f1'), 'ok', 'an offer is taken');
select is((select missed_offers from public.drivers where id = 'courier'), 0, 'taking an order starts the count again');
select tests.clear();

-- ── Letting go, declining, and paying ──
select tests.at('courier', 1), tests.at('courier-2', 2);
select tests.due('f1');
select tests.pass(), tests.step('courier', 'claim_order', 'f1'), tests.step('courier', 'release_order', 'f1');
select is(tests.pass(), 'courier-2:f1', 'let go: it starts over, without them');
select tests.clear();
update public.app_config set value = jsonb_set(value, '{active}', 'true') where key = 'balance';
insert into public.balance_entries (driver_id, kind, amount, reference, recorded_by) values
  ('courier', 'TOP_UP', 19999, 'T1', 'admin'), ('courier-2', 'TOP_UP', 20000, 'T2', 'admin');
select tests.due('f1');
select is(tests.pass(), 'courier-2:f1', 'the balance must cover it, as at the claim');
update public.app_config set value = jsonb_set(value, '{active}', 'false') where key = 'balance';
select tests.clear();

-- ── Orders for later ──
select tests.due('f1', p_slot => now() + interval '2 hours');
select is(tests.pass(), null, 'an order for later does not ring');
select results_eq($$ select user_id, payload ->> 'type' from public.notifications where app = 'partner' and user_id not like 'merchant%' order by 1 $$,
  $$ values ('courier', 'order_pool'), ('courier-2', 'order_pool'), ('courier-3', 'order_pool'), ('courier-4', 'order_pool') $$, 'it is a plain notice, but not for Mapalus'' own');
select is(tests.step('courier', 'claim_order', 'f1'), 'ok', 'anyone can claim it early');
select tests.due('f2');
select is(tests.pass(), 'courier:f2', 'and still hears what is for now');
select tests.clear();
select tests.due('f1', p_slot => now() + interval '30 minutes');
select is(tests.pass(), 'courier:f1', 'half an hour before its slot it goes out like the others');
select is((select ready_at = now() + interval '30 minutes' from public.orders), true, 'and is ready when the slot starts');
select tests.clear();

-- ── The ready time ──
select is((select ready_minutes from public.partners where id = 'a0000000-0000-0000-0000-000000000000'), 10, 'the shop''s last answer is kept');
select tests.due('f1', 30); select tests.due('f2', null);
select is((select count(*) from public.orders where ready_at = now() + interval '30 minutes'), 2::bigint, 'and is the answer when there is none');
select is(tests.attempt('merchant-a', $$ update public.partners set ready_minutes = 20 $$), 'denied', 'only by accepting');
select tests.pass(), tests.step('courier', 'claim_order', 'f1');
update public.orders set claimed_at = now() - interval '40 minutes', ready_at = now() - interval '19 minutes' where id = tests.id('f1');
select private.release_stale_claims();
select is((select status from public.orders where id = tests.id('f1')), 'CLAIMED', 'who waits for the food keeps the order');
select tests.clear();

-- ── Operating hours ──
update public.app_config set value = jsonb_set(value, '{operating_hours}', '{"open": "00:00", "close": "00:00"}') where key = 'delivery_time';
select tests.due('f1');
select is(tests.pass(), null, 'nobody is woken outside operating hours');
select is(tests.step('courier-4', 'claim_order', 'f1'), 'ok', 'but anyone can take it from the Dashboard');
update public.app_config set value = jsonb_set(value, '{operating_hours}', '{"open": "00:00", "close": "23:59:59"}') where key = 'delivery_time';
select tests.clear();

-- ── Google ──
select tests.at('courier', 1), tests.at('courier-2', 1.5), tests.at('courier-3', 4);
delete from vault.secrets where name = 'routes_key';
select vault.create_secret('test-key', 'routes_key');
delete from net.http_request_queue;
create function tests.answer(p_status int, p_content text) returns void language sql as $$
  insert into net._http_response (id, status_code, content) select request_id, p_status, p_content from public.order_dispatch
$$;
select tests.due('f1');
select is(tests.pass(), null, 'waits for the travel times');
select results_eq($$ select q.url, q.headers ->> 'X-Goog-Api-Key', jsonb_array_length(b -> 'origins'), jsonb_array_length(b -> 'destinations'),
    round((b #>> '{origins,1,waypoint,location,latLng,latitude}')::numeric, 3), b::text like '%courier%'
  from net.http_request_queue q, lateral (select convert_from(q.body, 'utf8')::jsonb b) x $$,
  $$ values ('https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix', 'test-key', 3, 1, 1.488, false) $$, 'of the three nearest, without saying who they are');
select tests.answer(200, '[{"originIndex": 1, "condition": "ROUTE_EXISTS", "duration": "120s"}, {"condition": "ROUTE_EXISTS", "duration": "1500s"}, {"originIndex": 2, "condition": "ROUTE_NOT_FOUND"}]');
select is(tests.pass(), 'courier-2:f1', 'by road the second is faster');
select is((select ranked from public.order_dispatch), '{courier-2,courier-3,courier}', 'and one without a road is estimated');
select tests.clear();
select tests.due('f1'); select tests.pass(); select tests.answer(200, '<html>');
select is(tests.pass(), 'courier:f1', 'an answer that makes no sense: the straight line');
select tests.clear();
select tests.due('f1'); select tests.pass();
select is(tests.pass('9 seconds'), null, 'no answer yet');
select is(tests.pass('1 second'), 'courier:f1', 'after 10 seconds the straight line');
select tests.clear();
select tests.at('courier-2', 3); delete from net.http_request_queue;
select tests.due('f1');
select is(tests.pass(), 'courier:f1', 'not asked when one is clearly nearest');
select is((select count(*) from net.http_request_queue where url like '%googleapis%'), 0::bigint, 'which costs nothing');
select tests.clear();

-- ── One order cannot stop the others ──
select tests.due('f1');
insert into public.order_dispatch (order_id, shortlist) values (tests.id('f1'), '{courier}');
alter table public.order_offers add constraint broken check (not ranked);
select tests.pass();
select is((select open_at is not null and backup_at is not null from public.order_dispatch), true, 'when its ranking fails it is for everyone');

select * from finish();
rollback;
