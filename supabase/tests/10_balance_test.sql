-- The courier's balance, the shop's balance, the service fee and the commission.
begin;
\ir setup.psql
select no_plan();

create function tests.switch(p_active boolean, p_fee int default 3000, p_rate numeric default 0.15) returns void language sql as $$
  update public.app_config set value = jsonb_build_object('active', p_active, 'service_fee', p_fee, 'commission_rate', p_rate) where key = 'balance'
$$;
create function tests.left_of(p_owner text) returns int language sql security definer as $$
  select coalesce(sum(amount), 0)::int from public.balance_entries
  where driver_id = p_owner or partner_id::text = p_owner
$$;
create function tests.shop() returns int language sql security definer as $$
  select tests.left_of('a0000000-0000-0000-0000-000000000000') $$;
create function tests.id(p text) returns uuid language sql as $$ select (p || '000000-0000-0000-0000-000000000000')::uuid $$;
-- Like attempt, but keeps what it did, and shows the detail of an error.
create function tests.as_user(p_actor text, p_sql text) returns text language plpgsql as $$
declare v text; v_detail text;
begin
  perform tests.login(p_actor);
  begin
    execute p_sql;
    v := 'ok';
  exception when others then
    get stacked diagnostics v_detail = pg_exception_detail;
    v := trim(sqlerrm || ' ' || coalesce(v_detail, ''));
  end;
  perform set_config('role', 'postgres', true);
  return v;
end $$;
create function tests.record(p_id text, p_kind text, p_amount numeric, p_owner text default 'courier', p_reference text default 'REF', p_note text default '')
returns text language sql as $$
  select tests.as_user('admin', format('select public.record_balance(%L, %L, %L, %L, %L, %L, %L)', tests.id(p_id), p_kind, p_amount,
    case when p_owner <> 'shop' then p_owner end, case when p_owner = 'shop' then tests.id('a0') end, p_reference, p_note))
$$;
-- 2 Nasi = 30000, 1 kg of ongkir = 1000, fee 3000.
create function tests.buy(p_id text, p_total int, p_voucher text default null) returns text language sql as $$
  select tests.as_user('consumer', format($q$ select public.place_order(%L, '[{"product_id": "a1000000-0000-0000-0000-000000000000", "quantity": 2}]',
    '{"latitude": 1.4748, "longitude": 124.8421}', 'noon', 'CASH', %s, %L) $q$, tests.id(p_id), p_total, p_voucher))
$$;
create function tests.step(p_actor text, p_step text, p_id text) returns text language sql as $$
  select tests.as_user(p_actor, format('select public.%I(%L)', p_step, tests.id(p_id)))
$$;

-- No order here is due, whatever the time: any courier can take it. 12_order_alarm_test.sql is about the others.
update public.app_config set value = value || '{"due_before": -100000}' where key = 'dispatch';

-- ── Off, as it arrives ──
select is((select value ->> 'active' from public.app_config where key = 'balance'), 'false', 'it starts switched off') where not exists
  (select 1 from public.app_config where key = 'balance' and value ->> 'active' = 'true'); -- the local seed turns it on
select tests.switch(false);
select is(tests.buy('e0', 31000), 'ok', 'off: no service fee');
select is(tests.step('merchant-a', 'accept_order', 'e0'), 'ok', 'off: accepted');
select is(tests.step('courier', 'claim_order', 'e0'), 'ok', 'off: a courier without a balance can claim');

-- ── Top-up ──
select tests.switch(true);
select is(tests.record('10', 'TOP_UP', 49999), 'balance_amount_invalid', 'under 50,000');
select is(tests.record('10', 'TOP_UP', 1000001), 'balance_amount_invalid', 'over 1,000,000');
select is(tests.record('10', 'TOP_UP', 50000.5), 'balance_amount_invalid', 'part of a rupiah');
select is(tests.record('10', 'TOP_UP', null), 'balance_amount_invalid', 'no amount');
select is(tests.record('10', 'TOP_UP', 50000, p_reference => ' '), 'reference_required', 'no bank reference');
select is(tests.record('10', 'TOP_UP', 50000, 'consumer'), 'balance_entry_invalid', 'someone who is no courier');
select is(tests.record('10', 'SALE', 50000), 'balance_entry_invalid', 'only an order makes a sale');
select is(tests.record('10', 'TOP_UP', 50000, p_reference => 'ab 1'), 'ok', 'a top-up');
select is(tests.record('10', 'TOP_UP', 50000, p_reference => 'AB1'), 'ok', 'sent again after a lost answer');
select is(tests.record('10', 'TOP_UP', 60000, p_reference => 'AB1'), 'already_recorded', '… but not with another amount');
select is(tests.record('11', 'TOP_UP', 50000, 'courier-2', 'aB1'), 'reference_used', 'one transfer cannot be recorded twice');
select is(tests.left_of('courier'), 50000, 'counted once');
select is((select recorded_by from public.balance_entries), 'admin', 'the line says who recorded it');

-- ── The example of the plan ──
select is(tests.buy('e1', 31000), 'price_changed 34000', 'an app without the service fee is refused');
select is(tests.buy('e1', 34000), 'ok', 'the service fee is part of the total');
select results_eq($$ select service_fee::int, commission_rate, total_amount::int from public.orders where id = tests.id('e1') $$,
  $$ values (3000, 0.15, 34000) $$, 'the order keeps what was agreed');
select tests.switch(true, 9000, 0.5);
select is(tests.step('merchant-a', 'accept_order', 'e1'), 'ok', 'accepted');
select is(tests.left_of('courier') + tests.shop(), 50000, 'nothing moves before a courier claims');
select is(tests.step('courier', 'claim_order', 'e1'), 'ok', 'claimed');
select is(tests.left_of('courier'), 17000, 'cut by food + service fee, not by the ongkir');
select is(tests.shop(), 0, 'the shop waits for the pickup');
select is(tests.step('courier', 'claim_order', 'e1'), 'order_not_available', 'a retry');
select is(tests.step('courier', 'release_order', 'e1'), 'ok', 'released');
select is(tests.left_of('courier'), 50000, 'gives all of it back');
select results_eq($$ select kind, order_number from public.balance_entries where order_id = tests.id('e1') order by amount $$,
  $$ select kind, number from public.orders, (values ('CLAIM'), ('RELEASE')) k(kind) where id = tests.id('e1') $$, 'both lines name the order');
select is(tests.step('courier', 'release_order', 'e1'), 'order_not_available', 'a retry');
select is(tests.step('courier', 'claim_order', 'e1'), 'ok', 'claimed again');
select is(tests.left_of('courier'), 17000, 'and cut again');
update public.orders set claimed_at = now() - interval '1 day', ready_at = now() - interval '1 day',
  delivery = delivery || jsonb_build_object('selected_date', now() - interval '1 day') where id = tests.id('e1');
select private.release_stale_claims();
select private.release_stale_claims();
select is(tests.left_of('courier'), 50000, 'the timer gives it back too, once');
select is(tests.step('courier', 'claim_order', 'e1'), 'ok', 'a third claim');
select is(tests.step('courier', 'mark_in_transit', 'e1'), 'ok', 'picked up');
select is(tests.shop(), 25500, 'the shop gets the food less the 15% agreed when it was ordered');
select results_eq($$ select kind, amount::int from public.balance_entries where partner_id is not null order by amount desc $$,
  $$ values ('SALE', 30000), ('COMMISSION', -4500) $$, 'as two lines');
select is(tests.step('courier', 'mark_in_transit', 'e1'), 'order_not_available', 'a retry');
select is(tests.step('courier', 'mark_delivered', 'e1'), 'ok', 'delivered');
select is(tests.left_of('courier') || ' ' || tests.shop(), '17000 25500', 'delivering moves nothing');

-- ── Too little ──
select tests.switch(true);
select is(tests.buy('e2', 34000) || tests.step('merchant-a', 'accept_order', 'e2'), 'okok', 'another order');
select is(tests.step('courier', 'claim_order', 'e2'), 'balance_too_low 16000', 'says how much is missing');
select is((select status || coalesce(driver_id, '') from public.orders where id = tests.id('e2')), 'ACCEPTED', 'and the order stays in the pool');
select is(tests.step('courier-2', 'claim_order', 'e2'), 'balance_too_low 33000', 'a courier who never topped up');
select tests.login('courier');
select results_eq('select amount::int from public.courier_pool()', 'values (33000)', 'the pool shows what an order takes');
reset role;
select tests.switch(false);
select tests.login('courier');
select results_eq('select amount::int from public.courier_pool()', 'values (0)', 'nothing while it is off');
reset role;
select tests.switch(true);

-- ── A voucher: Mapalus pays ──
select is(tests.record('12', 'TOP_UP', 100000, 'courier-2', 'R12'), 'ok', 'a top-up');
select is(tests.buy('e3', 31000, 'TEN'), 'ok', '10% off the food, not off the fee');
select is(tests.step('merchant-a', 'accept_order', 'e3') || tests.step('courier-2', 'claim_order', 'e3')
  || tests.step('courier-2', 'mark_in_transit', 'e3'), 'okokok', 'accepted, claimed and picked up');
select is(tests.left_of('courier-2'), 70000, 'the courier is cut by what they collect less the ongkir');
select is(tests.shop(), 51000, 'the shop gets the full price less 15%');
select is_empty($$ select o.id from public.orders o join public.balance_entries e on e.order_id = o.id where o.status in ('IN_TRANSIT', 'DELIVERED')
  group by o.id having -sum(e.amount) <> round(private.food_price(o.products) * o.commission_rate) + o.service_fee
    - (private.food_price(o.products) + o.delivery_fee + o.service_fee - o.total_amount) $$,
  'what is left of every order is the commission + the fee - the voucher');

-- ── Nobody pays ──
select is(tests.attempt('courier-2', $$ select public.close_unpaid_order(tests.id('e3'), 'x') $$), 'denied', 'only an admin closes it');
select is(tests.as_user('admin', $$ select public.close_unpaid_order(tests.id('e3'), ' ') $$), 'reason_required', 'with a reason');
create table tests.before as select stock_count from public.products where name = 'Nasi';
select is(tests.as_user('admin', $$ select public.close_unpaid_order(tests.id('e3'), 'Pemesan tidak membayar') $$), 'ok', 'closed');
select is(tests.as_user('admin', $$ select public.close_unpaid_order(tests.id('e3'), 'Pemesan tidak membayar') $$), 'order_not_available', 'once');
select is(tests.left_of('courier-2'), 101000, 'the courier has the cut back, and the ongkir');
select is(tests.shop(), 51000, 'the shop keeps its money');
select is((select stock_count from public.products where name = 'Nasi'), (select stock_count from tests.before), 'the food does not come back into stock');
select is(tests.buy('e4', 31000, 'TEN'), 'voucher_used', 'and the voucher stays used');

-- An order claimed before all this was never cut.
select is(tests.step('courier', 'mark_in_transit', 'e0'), 'ok', 'picked up');
select is(tests.shop(), 51000, '… the courier pays the shop by hand');
select is(tests.as_user('admin', $$ select public.close_unpaid_order(tests.id('e0'), 'Lama') $$), 'ok', 'closed');
select is(tests.left_of('courier'), 17000, '… nothing was cut, so nothing comes back');

-- ── Payout and correction ──
select is(tests.record('20', 'PAYOUT', 51001, 'shop'), 'balance_too_low 1', 'no more than there is');
select is(tests.record('20', 'PAYOUT', -1, 'shop'), 'balance_amount_invalid', 'nor less than nothing');
select is(tests.record('20', 'PAYOUT', 51000, 'shop'), 'ok', 'a payout');
select is(tests.shop(), 0, 'empties the balance');
select is(tests.record('21', 'CORRECTION', -5000, 'shop', ''), 'reason_required', 'a correction says why');
select is(tests.record('21', 'CORRECTION', -5000, 'shop', '', 'Refund'), 'ok', 'a refund');
select is(tests.shop(), -5000, 'may leave a debt');
select is(tests.record('22', 'CORRECTION', -20000, 'courier', '', 'Rusak'), 'ok', 'also for a courier');
select is(tests.left_of('courier'), -3000, 'who then owes');
select is(tests.step('courier', 'claim_order', 'e2'), 'balance_too_low 36000', 'and must pay that first');

-- ── Who sees and writes what ──
select is((select string_agg(actor || '=' || tests.attempt(actor, 'select 1 from public.balances()'), ' ' order by actor collate "C") from tests.actors),
  'admin=3 consumer=0 courier=1 courier-2=1 courier-new=0 guest=denied merchant-a=1 merchant-b=0 stranger=0', 'own balance only, and admin all');
create function tests.accounts(p_actor text, p_shops boolean, p_search text, p_limit int) returns text language plpgsql as $$
declare v jsonb;
begin
  perform tests.login(p_actor);
  v := public.balance_accounts(p_shops, p_search, p_limit);
  perform set_config('role', 'postgres', true);
  return (v ->> 'owed') || ': ' || coalesce((select string_agg(coalesce(a ->> 'driver_id', a ->> 'name') || '=' || (a ->> 'amount'), ' ' order by place)
    from jsonb_array_elements(v -> 'accounts') with ordinality as x(a, place)), '');
end $$;
select is(tests.attempt('guest', $$ select public.balance_accounts(true, '', 9) $$), 'denied', 'a guest sees no accounts');
select is(tests.accounts('admin', false, '', 9), '101000: courier-2=101000 courier=-3000', 'couriers, not one who still waits; a debt lowers nothing');
select is(tests.accounts('admin', true, '', 9), '101000: Shop B=0 Shop C=0 Shop A=-5000', 'every shop, also without a line');
select is(tests.accounts('admin', false, '', 1), '101000: courier-2=101000', 'the first one, and still the whole sum');
select is(tests.accounts('admin', true, 'shop c', 9), '101000: Shop C=0', 'by name');
select is(tests.accounts('admin', false, '100000002', 9), '101000: courier=-3000', 'by phone');
select is(tests.accounts('admin', false, 'COURIER-2', 9), '101000: courier-2=101000', 'by a courier''s ID, in any case');
select is(tests.accounts('admin', false, 'ourier-2', 9), '101000: ', 'from the start of the ID');
select is(tests.accounts('admin', true, '%', 9), '101000: ', 'the text as it is');
select is(tests.accounts('merchant-a', false, '', 9), '0: ', 'no courier for a shop');
select is(tests.accounts('courier', false, '', 9), '0: courier=-3000', 'only themself for a courier');
select is((select string_agg(distinct tests.attempt(actor, sql), ' ') from tests.actors, unnest(array[
  $$ insert into public.balance_entries (driver_id, kind, amount) values ('courier', 'TOP_UP', 50000) $$,
  'update public.balance_entries set amount = 1', 'delete from public.balance_entries',
  $$ select private.food_price('[]') $$]) sql), 'denied', 'nobody writes a line directly');
select is((select string_agg(distinct tests.attempt(actor, $$ select public.record_balance(tests.id('99'), 'TOP_UP', 50000, 'courier', null, 'X') $$), ' ')
  from tests.actors where actor <> 'admin'), 'denied', 'only an admin records');

-- ── Deleting an account ──
update public.orders set status = 'FINISHED' where status not in ('CANCELED');
select is(tests.attempt('courier', 'select public.delete_my_account()'), 'balance_left', 'not with a debt');
select is(tests.attempt('courier-2', 'select public.delete_my_account()'), 'balance_left', 'nor with money left');
select is(tests.attempt('merchant-a', 'select public.delete_my_account()'), 'balance_left', 'nor as the last one of a shop with a balance');
insert into public.profiles (id, name, partner_id) values ('merchant-a2', 'Dua', tests.id('a0'));
select is(tests.attempt('merchant-a', 'select public.delete_my_account()'), '1', 'a colleague can go');
select is(tests.record('23', 'PAYOUT', 101000, 'courier-2', 'OUT'), 'ok', 'the unused balance is transferred back');
select is(tests.as_user('courier-2', 'select public.delete_my_account()'), 'ok', 'then the courier can go');
select is((select count(*)::int from public.balance_entries where driver_id = 'courier-2'), 5, 'and the lines stay');

select * from finish();
rollback;
