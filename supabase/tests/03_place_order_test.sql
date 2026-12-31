-- place_order: prices come from the database, and a retry never orders twice.
begin;
\ir setup.psql
select no_plan();

-- 'noon' has no discount and, unlike 'now', can be chosen at any hour. The destination equals Shop
-- A's point, so distance is 0 and 2 × Nasi = 30000 + 1 kg (1000) = 31000.
create function tests.place(
  p_total numeric, p_items text default '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": 2}]',
  p_slot text default 'noon', p_voucher text default null, p_id uuid default gen_random_uuid(),
  p_destination text default '{"latitude": 1.4748, "longitude": 124.8421, "place": "Rumah", "detail": "Pagar biru"}',
  p_payment text default 'CASH'
) returns public.orders language sql as $$
  select public.place_order(p_id, p_items::jsonb, p_destination::jsonb, p_slot, p_payment, p_total, p_voucher, 'Jangan pedas')
$$;

select tests.login('consumer');
select results_eq($$ select status, consumer_id, partner_name, total_amount::int, delivery_fee::int, note, driver_id
    from tests.place(31000, p_id => 'e1000000-0000-0000-0000-000000000000') $$,
  $$ values ('PLACED', 'consumer', 'Shop A', 31000, 1000, 'Jangan pedas', null::text) $$, 'places an order');

-- ── Retry ──
select is((tests.place(1, p_id => 'e1000000-0000-0000-0000-000000000000')).total_amount::int, 31000, 'the same id returns the same order');
select is((select count(*)::int from public.orders), 1, '… and makes no second one');
create temp table numbered as select number from public.orders;
select is((tests.place(1, p_id => 'e1000000-0000-0000-0000-000000000000')).number, (select number from numbered), '… with the same number');
select tests.login('stranger');
select throws_ok($$ select tests.place(31000, p_id => 'e1000000-0000-0000-0000-000000000000') $$, 'P0001', 'order_id_taken', 'someone else never gets that order back');

-- ── The JSON must load into the Dart models: every required key, no more personal data than needed ──
reset role;
select ok((select number from numbered) between 100001 and 999999, 'an order gets a number of six digits');
-- A restart is rolled back with the test, unlike setval and nextval on the real sequence.
alter sequence private.order_numbers restart;
select results_eq($$ select count(distinct n)::int, min(n) >= 100001, max(n) <= 999999
    from (select private.next_order_number() as n from generate_series(1, 5000)) numbers $$,
  $$ values (5000, true, true) $$, 'no two orders get the same one');
alter sequence private.order_numbers restart with 899999;
select results_eq($$ select private.next_order_number() from generate_series(1, 3) $$,
  $$ values (100000 + 899999 * 556231::bigint % 900000), (1000000), (1000001) $$, 'it counts on when six digits are used up');
create function tests.keys(p jsonb) returns text language sql as $$ select string_agg(k, ' ' order by k collate "C") from jsonb_object_keys(p) k $$;
select is(tests.keys(order_by), 'id name phone', 'order_by holds only id, name and phone') from public.orders;
select is(tests.keys(payment), 'amount created_at id last_update method order_id status', 'payment') from public.orders;
select is(tests.keys(delivery), 'destination distance id last_update order_id price selected_date selected_time status weight', 'delivery') from public.orders;
select is(tests.keys(delivery -> 'selected_time'), 'available discount end id name start', 'delivery slot') from public.orders;
select is(tests.keys(delivery -> 'destination'), 'detail latitude longitude place', 'destination') from public.orders;
select is(tests.keys(products -> 0), 'product quantity total_price', 'product line') from public.orders;
select results_eq($$ select products #>> '{0,product,partner_name}', (products #>> '{0,product,price}')::int, (products #>> '{0,total_price}')::int from public.orders $$,
  $$ values ('Shop A', 15000, 30000) $$, 'the product snapshot carries the shop name and price');

-- ── Totals ──
select tests.login('consumer');
select throws_ok($$ select tests.place(30999) $$, 'P0001', 'price_changed', 'a wrong total is refused');
select throws_ok($$ select tests.place(null) $$, 'P0001', 'price_changed', 'so is a missing one');
select throws_ok($$ select tests.place('NaN') $$, 'P0001', 'price_changed', 'and NaN');
select is((tests.place(30900, p_slot => 'morning')).delivery_fee::int, 900, 'the slot discount applies to the delivery fee');
select is((tests.place(28000, p_voucher => 'ten')).voucher ->> 'code', 'TEN', 'a voucher takes 10% off the products');
select results_eq($$ select total_amount::int, voucher from tests.place(16000, '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": 1}]', p_voucher => 'CAPPED') $$,
  $$ values (16000, null::jsonb) $$, 'below its minimum order a voucher gives nothing and is not used up');
select is((tests.place(26000, p_voucher => 'CAPPED', p_id => 'e2000000-0000-0000-0000-000000000000')).total_amount::int, 26000, 'a voucher stops at its maximum');

-- ── A voucher works once per customer ──
select throws_ok($$ select tests.place(26000, p_voucher => 'capped') $$, 'P0001', 'voucher_used', 'a second order cannot use it');
select throws_ok($$ select public.redeem_voucher('CAPPED') $$, 'P0001', 'voucher_used', 'nor can the code be entered again');
select is(public.my_vouchers(), '[]', 'nor is it offered, like TEN, used above');
select is((tests.place(26000, p_voucher => 'CAPPED', p_id => 'e2000000-0000-0000-0000-000000000000')).total_amount::int, 26000, 'a retry still gets its order');
select tests.login('stranger');
select is(jsonb_array_length(public.my_vouchers()), 2, 'another customer is offered both');
select is((tests.place(26000, p_voucher => 'CAPPED')).total_amount::int, 26000, 'another customer can use it');
reset role;
create function tests.reuse(p_status text) returns text language plpgsql as $$
begin
  update public.orders set status = p_status where id = 'e2000000-0000-0000-0000-000000000000';
  return tests.attempt('consumer', $q$ select public.redeem_voucher('CAPPED') $q$);
end $$;
select is(tests.reuse(s), r, 'after ' || s) from (values
  ('REJECTED', '1'), ('CANCELED', '1'), ('ACCEPTED', 'voucher_used'), ('FINISHED', 'voucher_used')) t(s, r);
update public.orders set status = 'REJECTED' where id = 'e2000000-0000-0000-0000-000000000000';
select tests.login('consumer');
select is(public.my_vouchers() -> 0 ->> 'code', 'CAPPED', 'a rejected order brings the offer back');
select results_eq($$ select total_amount::int, delivery_fee::int from tests.place(33863, '[{"product_id": "b1000000-0000-0000-0000-000000000000", "quantity": 2.5}]') $$,
  $$ values (33863, 3000) $$, '2.5 kg × 12345 = 30862.5 → 30863; no map point, so no distance fee');

-- ── Refusals ──
select throws_ok(format('select tests.place(31000, %s)', args), 'P0001', code, code || ': ' || args) from (values
  ('slot_unavailable', $$p_slot => 'midnight'$$), ('slot_unavailable', $$p_slot => null$$),
  ('voucher_invalid', $$p_voucher => 'NOPE'$$), ('voucher_invalid', $$p_voucher => 'OLD'$$),
  ('payment_method_invalid', $$p_payment => 'IOU'$$), ('payment_method_invalid', $$p_payment => null$$),
  ('destination_invalid', $$p_destination => '{}'$$), ('destination_invalid', $$p_destination => '{"latitude": 0, "longitude": 0}'$$),
  ('destination_invalid', $$p_destination => '{"latitude": "NaN", "longitude": 1}'$$), ('destination_invalid', $$p_destination => null$$),
  ('cart_invalid', $$p_items => '[]'$$), ('cart_invalid', $$p_items => '{}'$$), ('cart_invalid', $$p_items => null$$),
  ('product_unavailable', $$p_items => '[{"product_id": "a2000000-0000-0000-0000-000000000000", "quantity": 1}]'$$),
  ('product_unavailable', $$p_items => '[{"product_id": "ffffffff-0000-0000-0000-000000000000", "quantity": 1}]'$$),
  ('product_unavailable', $$p_items => '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": -1}]'$$),
  ('product_unavailable', $$p_items => '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": 0}]'$$),
  ('product_unavailable', $$p_items => '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": "NaN"}]'$$),
  ('product_unavailable', $$p_items => '[{"product_id": "a1000000-0000-0000-0000-000000000000"}]'$$),
  ('partner_unavailable', $$p_items => '[{"product_id": "c1000000-0000-0000-0000-000000000000", "quantity": 1}]'$$),
  ('multiple_partners', $$p_items => '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": 1}, {"product_id": "b1000000-0000-0000-0000-000000000000", "quantity": 1}]'$$)
) t(code, args);
select tests.login('nobody');
select throws_ok('select tests.place(31000)', 'P0001', 'profile_required', 'registration comes first');
reset role;
update public.profiles set phone = '' where id = 'consumer';
select tests.login('consumer', '{"email": "a@example.com", "email_verified": true}');
select throws_ok('select tests.place(31000)', 'P0001', 'phone_not_verified', 'a Google login without a phone cannot order');
select is((tests.place(1, p_id => 'e1000000-0000-0000-0000-000000000000')).total_amount::int, 31000, '… but a retry still gets its order');
select tests.login('consumer', '{"phone_number": "+6281100000007"}');
select is((tests.place(31000)).order_by ->> 'phone', '+6281100000007', 'the shop and courier get the verified phone, not the one in the profile');
reset role;
update public.profiles set phone = '+6281100000008' where id = 'consumer';
select tests.login('consumer', '{"email": "a@example.com", "email_verified": true}');
select is((tests.place(31000)).order_by ->> 'phone', '+6281100000008', 'a Google login orders with the phone it confirmed');
reset role;
update public.profiles set phone = '12345' where id = 'consumer';
select tests.login('consumer', '{"email": "a@example.com", "email_verified": true}');
select throws_ok('select tests.place(31000)', 'P0001', 'phone_not_verified', '… but not with something else');
select tests.guest();
select throws_ok('select tests.place(31000)', '42501', null, 'guests cannot order');
reset role;
update public.app_config set value = jsonb_set(value, '{slots,noon,enabled}', 'false') where key = 'delivery_time';
select tests.login('consumer');
select throws_ok('select tests.place(31000)', 'P0001', 'slot_unavailable', 'the admin can switch a slot off');
select lives_ok($$ select tests.place(30900, p_slot => 'morning') $$, 'other slots keep working');
reset role;
delete from public.app_config where key = 'delivery_fee';
select tests.login('consumer');
select throws_ok($$ select tests.place(30900, p_slot => 'morning') $$, 'P0001', 'delivery_fee_not_set', 'no delivery for free when the fee is missing');

-- ── Slots, in Manado time (UTC+8) ──
reset role;
create function tests.slot(p_slot text, p_local text) returns text language sql as $$
  select (s ->> 'available') || ' ' || to_char((s ->> 'selected_date')::timestamptz at time zone 'Asia/Makassar', 'DD HH24:MI')
  from private.resolve_slot('{"operating_hours": {"open": "08:00", "close": "19:00"}, "slots": {"now": {"discount": 0},
    "morning": {"discount": 0.1, "start": "08:00", "end": "11:00"}}}', p_slot, (p_local || '+08')::timestamptz) s
$$;
select is(tests.slot('now', '2026-06-09 07:59'), 'false 09 07:59', 'now: closed before opening');
select is(tests.slot('now', '2026-06-09 08:00'), 'true 09 08:00', 'now: open at opening');
select is(tests.slot('now', '2026-06-09 19:00:59'), 'true 09 19:00', 'now: open through the closing minute, as in Dart');
select is(tests.slot('now', '2026-06-09 19:01'), 'false 09 19:01', 'now: closed after');
select is(tests.slot('morning', '2026-06-09 00:30'), 'true 09 08:00', 'morning: later today, even before 08:00 UTC');
select is(tests.slot('morning', '2026-06-09 11:00'), 'true 09 08:00', 'morning: still today at its last minute');
select is(tests.slot('morning', '2026-06-09 11:01'), 'true 10 08:00', 'morning: tomorrow once it has passed');

select * from finish();
rollback;
