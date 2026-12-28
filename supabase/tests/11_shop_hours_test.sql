-- When a shop takes orders. packages/mapalus_flutter_commons/test/shop_hours_test.dart runs the same cases.
begin;
\ir setup.psql
\set cases `cat shop_hours_cases.json`
select no_plan();

create table tests.cases as select :'cases'::jsonb as doc;
create table tests.hours as
select c, jsonb_populate_record(p, doc -> 'shops' -> (c ->> 'shop')) as shop, ((c ->> 'at') || '+08')::timestamptz as t
from tests.cases, jsonb_array_elements(doc -> 'cases') c, public.partners p where p.name = 'Shop A';

select is(private.shop_is_open(shop, t), (c ->> 'open')::boolean, (c ->> 'shop') || ' at ' || (c ->> 'at')) from tests.hours;
select is(private.next_shop_opening(shop, t), ((c ->> 'next') || '+08')::timestamptz, (c ->> 'shop') || ', next after ' || (c ->> 'at'))
from tests.hours;

select is(private.shop_is_open(jsonb_populate_record(p, o), '2026-12-28 12:00+08'), e, 'by hand: ' || o::text)
from public.partners p, (values
  ('{"open_override": false}'::jsonb, false),
  ('{"open_override": false, "override_until": "2026-12-28T12:01+08"}', false),
  ('{"open_override": false, "override_until": "2026-12-28T12:00+08"}', true),
  ('{"open_override": true, "day_hours": {"1": null}}', true),
  ('{"open_override": true, "is_active": false}', false)) v(o, e)
where p.name = 'Shop A';

select is(private.shop_opens_between(case when c ? 'closed_until' then jsonb_populate_record(shop,
      jsonb_build_object('open_override', false, 'override_until', (c ->> 'closed_until') || '+08')) else shop end,
    ((c ->> 'from') || '+08')::timestamptz, ((c ->> 'to') || '+08')::timestamptz),
  (c ->> 'open')::boolean, 'slot: ' || c::text)
from (select c, jsonb_populate_record(p, doc -> 'shops' -> (c ->> 'shop')) as shop
  from tests.cases, jsonb_array_elements(doc -> 'slots') c, public.partners p where p.name = 'Shop A') s;
select is(private.shop_opens_between(jsonb_populate_record(p, o), '2026-12-28 08:00+08', '2026-12-28 11:00+08'), e, 'slot, by hand: ' || o::text)
from public.partners p, (values
  ('{"open_override": false}'::jsonb, false), ('{"open_override": true, "day_hours": {"1": null}}', true),
  ('{"is_active": false}', false)) v(o, e)
where p.name = 'Shop A';

-- ── The shop's own switch ──
create function tests.buy() returns public.orders language sql as $$
  select public.place_order(gen_random_uuid(), '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": 2}]',
    '{"latitude": 1.4748, "longitude": 124.8421, "place": "Rumah", "detail": "Pagar biru"}', 'noon', 'CASH', 31000, null, '')
$$;
select tests.login('merchant-a');
select results_eq('select open_override, override_until from public.set_shop_open(false)', 'values (false, null::timestamptz)',
  'without hours it stays closed until it opens again');
select tests.login('consumer');
select throws_ok('select tests.buy()', 'P0001', 'slot_unavailable', 'a shop closed until it opens again takes no orders');
select tests.login('merchant-a');
select is((public.set_shop_open(true)).open_override, null, 'open again is what its hours say');
select tests.login('consumer');
select lives_ok('select tests.buy()', 'and it takes orders');

select tests.login('merchant-a');
-- Closed all week, so this does not depend on the time of the test.
select lives_ok($$ update public.partners set day_hours = '{"1": null, "2": null, "3": null, "4": null, "5": null, "6": null, "7": null}'
  where name = 'Shop A' $$, 'a shop sets its days');
select tests.login('consumer');
select throws_ok('select tests.buy()', 'P0001', 'slot_unavailable', 'closed all week, no slot is left');
select tests.login('merchant-a');
select is((public.set_shop_open(true)).open_override, true, 'opened by hand outside its hours');
select tests.login('consumer');
select lives_ok('select tests.buy()', 'and it takes orders');

-- The slot is from 11:00 to 15:00, today or tomorrow, so these too hold at any time.
select tests.login('merchant-a');
select is((public.set_shop_open(false)).open_override, null);
update public.partners set open_hour = '10:00', close_hour = '15:00', day_hours = '{}' where name = 'Shop A';
select tests.login('consumer');
select lives_ok('select tests.buy()', 'open or closed now, a slot within its hours is taken');
select tests.login('merchant-a');
update public.partners set open_hour = '15:00', close_hour = '10:00' where name = 'Shop A';
select tests.login('consumer');
select throws_ok('select tests.buy()', 'P0001', 'slot_unavailable', 'open or closed now, a slot outside its hours is not');

select tests.login('merchant-a');
select lives_ok($$ update public.partners set open_hour = '08:00', close_hour = '08:00', day_hours = '{}' where name = 'Shop A' $$);
select ok(override_until > now() and override_until <= now() + interval '1 day', 'closed by hand until the next opening')
from public.set_shop_open(false);

select throws_ok(format('update public.partners set day_hours = %L where name = ''Shop A''', d), '23514', null, 'refused: ' || d)
from (values ('[]'), ('null'), ('{"8": null}'), ('{"1": "tutup"}'), ('{"1": {}}'), ('{"1": {"open": 8, "close": 9}}'),
  ('{"1": {"open": "08:00"}}'), ('{"1": {"open": "8:00", "close": "24:00"}}'), ('{"1": [{"open": "08:00", "close": "09:00"}]}')) v(d);

select throws_ok('update public.partners set open_override = true', '42501', null, 'only through the function');
select tests.login('merchant-c');
select throws_ok('select public.set_shop_open(true)', 'P0001', 'shop_switched_off', 'not where the admin switched it off');
select tests.login('consumer');
select throws_ok('select public.set_shop_open(true)', 'P0001', 'not_found', 'nor without a shop');

select * from finish();
rollback;
