-- Every order step × every kind of user × every order state. Only the pairs listed may succeed.
begin;
\ir setup.psql
select no_plan();

create table tests.steps (step text, call text);
insert into tests.steps values
  ('accept', 'select public.accept_order(%L)'),
  ('reject', $$select public.reject_order(%L, 'Habis')$$), ('cancel', 'select public.cancel_order(%L)'),
  ('cancel own', 'select public.cancel_my_order(%L)'), ('claim', 'select public.claim_order(%L)'),
  ('release', 'select public.release_order(%L)'), ('pick up', 'select public.mark_in_transit(%L)'),
  ('deliver', 'select public.mark_delivered(%L)'),
  ('unpaid', $$select public.close_unpaid_order(%L, 'Tidak bayar')$$),
  ('rate', $$select public.rate_order(%L, '{"a1000000-0000-0000-0000-000000000000": 5}', 4)$$);

create table tests.outcomes as
select step, status, fulfillment, actor, tests.attempt(actor, format(call, tests.order(status, fulfillment))) as result
from tests.steps, tests.states, tests.actors;

select is((select count(*)::int from tests.outcomes), 10 * 10 * 9, 'every combination was tried');
select results_eq($$ select step || ': ' || status || '/' || fulfillment || ' by ' || string_agg(actor, ' ' order by actor collate "C")
    from tests.outcomes where result = '1' group by step, status, fulfillment order by 1 $$,
  $$ select * from unnest(array[
    'accept: PLACED/NEEDS_DRIVER by merchant-a',
    'reject: PLACED/NEEDS_DRIVER by merchant-a',
    'cancel: ACCEPTED/NEEDS_DRIVER by merchant-a',
    'cancel own: PLACED/NEEDS_DRIVER by consumer',
    'claim: ACCEPTED/NEEDS_DRIVER by courier courier-2',
    'release: CLAIMED/NEEDS_DRIVER by courier',
    'pick up: CLAIMED/NEEDS_DRIVER by courier',
    'deliver: IN_TRANSIT/NEEDS_DRIVER by courier',
    'unpaid: IN_TRANSIT/NEEDS_DRIVER by admin', 'unpaid: DELIVERED/NEEDS_DRIVER by admin',
    'rate: DELIVERED/SELF_DELIVER by consumer', 'rate: DELIVERED/NEEDS_DRIVER by consumer',
    'rate: FINISHED/SELF_DELIVER by consumer', 'rate: FINISHED/NEEDS_DRIVER by consumer']) s order by 1 $$,
  'exactly these succeed');
select is_empty($$ select distinct step, status, actor, result from tests.outcomes
  where result not in ('1', 'order_not_available') and not ((actor = 'guest' or step = 'unpaid' and actor <> 'admin') and result = 'denied') $$, 'everything else is refused, with one plain code');

-- ── A whole courier delivery, checking what each step records ──
select tests.order('PLACED', p_id => 'f1000000-0000-0000-0000-000000000000');
select tests.login('merchant-a');
select throws_ok($$ select public.accept_order('f1000000-0000-0000-0000-000000000000', 'SELF_DELIVER') $$, '23514', null, 'a shop cannot deliver itself');
select isnt((public.accept_order('f1000000-0000-0000-0000-000000000000', 'NEEDS_DRIVER')).confirmed_at, null, 'accept stamps the time');
select throws_ok($$ select public.accept_order('f1000000-0000-0000-0000-000000000000') $$, 'P0001', 'order_not_available', 'accepting twice is refused');
select tests.login('courier');
select results_eq($$ select driver_id, driver_name, driver_phone, claimed_at is not null from public.claim_order('f1000000-0000-0000-0000-000000000000') $$,
  $$ values ('courier', 'Courier', '+6281100000002', true) $$, 'claim records the courier');
select tests.login('courier-2');
select throws_ok($$ select public.claim_order('f1000000-0000-0000-0000-000000000000') $$, 'P0001', 'order_not_available', 'a second courier is too late');
select tests.login('courier');
select public.release_order('f1000000-0000-0000-0000-000000000000');
reset role;
select results_eq($$ select status, driver_id, driver_name, claimed_at from public.orders where id = 'f1000000-0000-0000-0000-000000000000' $$,
  $$ values ('ACCEPTED', null::text, '', null::timestamptz) $$, 'release clears the courier');
select tests.login('courier');
select public.claim_order('f1000000-0000-0000-0000-000000000000');
reset role;
update public.drivers set status = 'SUSPENDED' where id = 'courier';
select tests.login('courier');
select throws_ok($$ select public.mark_in_transit('f1000000-0000-0000-0000-000000000000') $$, 'P0001', 'order_not_available', 'a suspended courier cannot collect goods');
reset role;
update public.drivers set status = 'APPROVED' where id = 'courier';
select tests.login('courier');
select isnt((public.mark_in_transit('f1000000-0000-0000-0000-000000000000')).picked_up_at, null, 'pick up stamps the time');
select isnt((public.mark_delivered('f1000000-0000-0000-0000-000000000000')).delivered_at, null, 'deliver stamps the time');

-- ── Rating ──
reset role;
create function tests.stars(p_nasi int, p_soto int default null) returns jsonb language sql as $$
  select jsonb_strip_nulls(jsonb_build_object(
    'a1000000-0000-0000-0000-000000000000', p_nasi, 'a3000000-0000-0000-0000-000000000000', p_soto))
$$;
insert into public.products (id, partner_id, name) values
  ('a3000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000000', 'Soto');
update public.orders set products = products || '[{"product": {"id": "a3000000-0000-0000-0000-000000000000", "name": "Soto"}, "quantity": 0}]'
  where id = 'f1000000-0000-0000-0000-000000000000';

select tests.login('consumer');
select throws_ok(format($$ select public.rate_order('f1000000-0000-0000-0000-000000000000', %s) $$, r), 'P0001', 'rate_invalid', 'refuses rate ' || r)
  from unnest(array['null', $$'{}'$$, $$'[5]'$$, $$'5'$$, 'tests.stars(0)', 'tests.stars(6)', 'tests.stars(5, 6)',
    $$'{"a1000000-0000-0000-0000-000000000000": "5"}'$$, $$'{"a1000000-0000-0000-0000-000000000000": null}'$$,
    'tests.stars(5), 6', 'tests.stars(5), null',
    -- The same shop's, but not in this order; and another shop's.
    $$'{"a2000000-0000-0000-0000-000000000000": 5}'$$, $$'{"b1000000-0000-0000-0000-000000000000": 1}'$$]) r;
select results_eq($$ select status, finished_at is not null, rating ->> 'message', rating -> 'tags', rating ->> 'driver_id', (rating ->> 'rate')::numeric
    from public.rate_order('f1000000-0000-0000-0000-000000000000', tests.stars(4, 1), 3, '{Ramah}', 'Enak') $$,
  $$ values ('FINISHED', true, 'Enak', '["Ramah"]'::jsonb, 'courier', 2.5) $$, 'rating finishes the order');
select throws_ok($$ select public.rate_order('f1000000-0000-0000-0000-000000000000', tests.stars(5)) $$, 'P0001', 'order_not_available', 'only one rating per order');
reset role;
select tests.order('DELIVERED', 'SELF_DELIVER', 'f2000000-0000-0000-0000-000000000000');
select tests.login('consumer');
select is((public.rate_order('f2000000-0000-0000-0000-000000000000', tests.stars(5), 5)).rating ->> 'driver_rate', '0', 'an old order without a courier takes no courier rating');
reset role;
select is((select string_agg(name || ' ' || rating, ', ' order by name) from public.products),
  'Cuci 0.00, Habis 0.00, Nasi 4.50, Soto 1.00, Tutup 0.00', 'each product shows the average of its own stars');
select is((select rating from public.partners where name = 'Shop A'), 3.33, 'the shop shows the average of all of them');
select is((select rating from public.drivers where id = 'courier'), 3.00, 'the courier counts only their own');

delete from public.products where name = 'Soto';
select tests.order('DELIVERED', p_id => 'f3000000-0000-0000-0000-000000000000');
select tests.login('consumer');
select public.rate_order('f3000000-0000-0000-0000-000000000000', tests.stars(5));
reset role;
select is((select rating from public.partners where name = 'Shop A'), 3.75, 'deleting a badly rated product does not hide its stars');

select * from finish();
rollback;
