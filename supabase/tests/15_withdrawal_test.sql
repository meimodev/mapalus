-- A courier or a shop asks for their balance, an admin approves it and transfers it by hand.
begin;
\ir setup.psql
select no_plan();

create function tests.left_of(p_owner text) returns int language sql security definer as $$
  select coalesce(sum(amount), 0)::int from public.balance_entries where driver_id = p_owner or partner_id::text = p_owner $$;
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
create function tests.ask(p_id text, p_amount numeric, p_actor text default 'courier', p_number text default '123-456 7890',
  p_bank text default 'BCA', p_owner text default 'Courier', p_shop uuid default null)
returns text language sql as $$
  select tests.as_user(p_actor, format('select public.request_withdrawal(%L, %L, %L, %L, %L, %L)', tests.id(p_id), p_amount, p_bank, p_number, p_owner, p_shop))
$$;
create function tests.approve(p_id text, p_actor text default 'admin') returns text language sql as $$
  select tests.as_user(p_actor, format('select public.approve_withdrawal(%L)', tests.id(p_id))) $$;
create function tests.pay(p_id text, p_reference text, p_actor text default 'admin') returns text language sql as $$
  select tests.as_user(p_actor, format('select public.complete_withdrawal(%L, %L)', tests.id(p_id), p_reference)) $$;
create function tests.reject(p_id text, p_reason text, p_actor text default 'admin') returns text language sql as $$
  select tests.as_user(p_actor, format('select public.reject_withdrawal(%L, %L)', tests.id(p_id), p_reason)) $$;
create function tests.owed() returns text language plpgsql as $$
declare v text;
begin
  perform tests.login('admin');
  v := public.balance_accounts(false, '', 9) ->> 'owed';
  perform set_config('role', 'postgres', true);
  return v;
end $$;

insert into public.balance_entries (driver_id, kind, amount, reference) values
  ('courier', 'TOP_UP', 100000, 'T1'), ('courier-2', 'TOP_UP', 50000, 'T2'), ('courier-2', 'PAYOUT', -10000, 'OLD');
delete from public.notifications;

-- ── Asking ──
select is(tests.ask('10', 1000, 'consumer'), 'balance_owner_not_found', 'only a courier or a shop');
select is(tests.ask('10', null), 'withdrawal_amount_invalid', 'no amount');
select is(tests.ask('10', 0), 'withdrawal_amount_invalid', 'nothing');
select is(tests.ask('10', -5000), 'withdrawal_amount_invalid', 'less than nothing');
select is(tests.ask('10', 1000.5), 'withdrawal_amount_invalid', 'part of a rupiah');
select is(tests.ask('10', 100001), 'balance_too_low 1', 'more than there is');
select is(tests.ask('10', 1000, p_number => '12a4567'), 'bank_account_invalid', 'no account number');
select is(tests.ask('10', 1000, p_bank => ' '), 'bank_account_invalid', 'no bank');
select is(tests.ask('10', 1000, p_owner => ''), 'bank_account_invalid', 'no owner');
select is(tests.left_of('courier'), 100000, 'a refused request takes nothing');
select is(tests.ask('10', 60000), 'ok', 'asked');
select is(tests.ask('10', 60000), 'ok', 'sent again after a lost answer');
select is(tests.left_of('courier'), 100000, 'asking takes nothing');
select is(tests.ask('10', 70000), 'withdrawal_pending', 'the same id does not change the amount');
select is(tests.ask('11', 1000), 'withdrawal_pending', 'one at a time');
select is(tests.ask('10', 1000, 'courier-2'),
  'duplicate key value violates unique constraint "withdrawals_pkey" Key (id)=(10000000-0000-0000-0000-000000000000) already exists.',
  'nobody gets at the request of another');
select results_eq($$ select status, account_number, name, phone from public.withdrawals $$,
  $$ values ('PENDING', '1234567890', 'Courier', '+6281100000002') $$, 'what the admin needs');
select is(tests.owed(), '140000', 'all of it is owed');

-- Until it is approved it can still be spent, and then it cannot be approved.
update public.app_config set value = '{"active": true, "service_fee": 0, "commission_rate": 0}' where key = 'balance';
select tests.order('ACCEPTED', p_id => tests.id('e1'));
update public.orders set total_amount = 55000 where id = tests.id('e1'); -- with 5000 ongkir
select is(tests.as_user('courier', $$ select public.claim_order(tests.id('e1')) $$), 'ok', 'spent on an order');
select is(tests.approve('10'), 'balance_too_low 10000', 'too little is left to approve it');
select is(tests.left_of('courier'), 50000, 'which takes nothing');
select is(tests.as_user('courier', $$ select public.release_order(tests.id('e1')) $$), 'ok', 'given back');

-- ── Approved ──
select is(tests.approve('10', 'courier'), 'not_admin', 'nobody approves their own');
select is(tests.approve('99'), 'withdrawal_not_found', 'an unknown one');
select is(tests.pay('10', 'B1'), 'withdrawal_not_approved', 'no transfer before the approval');
select is(tests.approve('10'), 'ok', 'approved');
select is(tests.approve('10'), 'ok', 'sent again after a lost answer');
select is(tests.left_of('courier'), 40000, 'now the money leaves the balance, once');
select is(tests.owed(), '140000', 'still owed until it is transferred');
select is(tests.ask('11', 1000), 'withdrawal_pending', 'still one at a time');
select is(tests.as_user('courier', $$ select public.claim_order(tests.id('e1')) $$), 'balance_too_low 10000', 'it cannot be spent any more');
select is((select count(*)::int from public.notifications where type = 'system'), 0, 'nobody is told before the transfer');

-- ── Transferred ──
select is(tests.pay('10', 'B1', 'courier'), 'not_admin', 'a courier does not settle their own');
select is(tests.reject('10', 'x', 'courier'), 'not_admin', '… either way');
select is(tests.pay('10', ' '), 'reference_required', 'no bank reference');
select is(tests.pay('10', 'old'), 'reference_used', 'a transfer recorded as a payout before');
select is(tests.pay('99', 'B1'), 'withdrawal_not_found', 'an unknown one');
select is(tests.pay('10', 'b 1'), 'ok', 'transferred');
select is(tests.pay('10', 'B1'), 'ok', 'sent again after a lost answer');
select is(tests.pay('10', 'B2'), 'withdrawal_settled', 'not with another reference');
select is(tests.reject('10', 'x'), 'withdrawal_settled', 'nor rejected afterwards');
select is(tests.approve('10'), 'withdrawal_settled', 'nor approved again');
select is(tests.left_of('courier'), 40000, 'no second cut');
select is(tests.owed(), '80000', 'no longer owed');
select results_eq($$ select user_id, app, title, body, payload from public.notifications where type = 'system' $$,
  $$ values ('courier', 'partner', 'Penarikan saldo berhasil', 'Rp 60.000 sudah ditransfer ke rekening BCA kamu.',
    '{"type": "withdrawal", "withdrawal_id": "10000000-0000-0000-0000-000000000000"}'::jsonb) $$, 'the courier hears of it, once');
select is(tests.as_user('admin', $$ select public.record_balance(tests.id('20'), 'PAYOUT', 1000, 'courier', null, 'B1') $$),
  'reference_used', 'and it is not recorded again as a payout');

-- ── Rejected ──
select is(tests.ask('11', 40000), 'ok', 'all that is left');
select is(tests.reject('11', ' '), 'reason_required', 'with a reason');
select is(tests.reject('11', 'Nama rekening berbeda'), 'ok', 'rejected before the approval');
select is(tests.left_of('courier'), 40000, 'gives nothing back, as nothing was taken');
select is(tests.approve('11'), 'withdrawal_settled', 'and not approved after all');
select is((select body from public.notifications where title = 'Penarikan saldo ditolak'),
  'Rp 40.000 tidak jadi ditarik dan ada di saldo kamu. Alasan: Nama rekening berbeda', 'the courier hears why');
select is(tests.ask('14', 40000), 'ok', 'asked again');
select is(tests.approve('14'), 'ok', 'approved');
select is(tests.left_of('courier'), 0, 'nothing left');
select is(tests.pay('14', 'B1'), 'reference_used', 'one transfer pays one request');
select is(tests.reject('14', 'Ditolak bank'), 'ok', 'the bank refused it');
select is(tests.reject('14', 'Ditolak bank'), 'ok', 'sent again after a lost answer');
select is(tests.pay('14', 'B3'), 'withdrawal_settled', 'and not paid after all');
select is(tests.left_of('courier'), 40000, 'the money is back, once');

-- ── A shop ──
insert into public.profiles (id, name, phone, partner_id) values ('merchant-a2', 'Merchant A2', '', 'a0000000-0000-0000-0000-000000000000');
insert into public.balance_entries (partner_id, kind, amount, reference) values
  ('a0000000-0000-0000-0000-000000000000', 'SALE', 80000, 'S1'), ('b0000000-0000-0000-0000-000000000000', 'SALE', 30000, 'S2');
delete from public.notifications;
select is(tests.ask('30', 1000, 'merchant-b', p_shop => 'a0000000-0000-0000-0000-000000000000'), 'balance_owner_not_found', 'not from the shop of another');
select is(tests.ask('30', 1000, 'courier', p_shop => 'a0000000-0000-0000-0000-000000000000'), 'balance_owner_not_found', '… nor a courier');
select is(tests.ask('30', 1000, 'merchant-a'), 'balance_owner_not_found', 'a shop is not a courier');
select is(tests.ask('30', 80001, 'merchant-a', p_shop => 'a0000000-0000-0000-0000-000000000000'), 'balance_too_low 1', 'more than the shop has');
select is(tests.ask('30', 70000, 'merchant-a', p_shop => 'a0000000-0000-0000-0000-000000000000'), 'ok', 'a shop asks');
select is(tests.ask('31', 1000, 'merchant-a2', p_shop => 'a0000000-0000-0000-0000-000000000000'), 'withdrawal_pending', 'one at a time for the whole shop');
select is((select name from public.withdrawals where id = tests.id('30')), 'Shop A', 'in the name of the shop');
select is(tests.approve('30'), 'ok', 'approved');
select is(tests.left_of('a0000000-0000-0000-0000-000000000000'), 10000, 'taken from the shop');
select is(tests.owed(), '190000', 'still owed');
select is(tests.pay('30', 'B9'), 'ok', 'transferred');
select is(tests.owed(), '120000', 'no longer owed');
select results_eq($$ select user_id, payload from public.notifications where type = 'system' order by 1 $$,
  $$ select u, '{"type": "withdrawal", "withdrawal_id": "30000000-0000-0000-0000-000000000000", "partner_id": "a0000000-0000-0000-0000-000000000000"}'::jsonb
     from unnest('{merchant-a,merchant-a2}'::text[]) u $$, 'everyone of the shop hears of it');
select is(tests.attempt('merchant-a2', $$ update public.withdrawals set seen = true $$), '1', 'one of them has seen it');
select is(tests.ask('32', 10000, 'merchant-a', p_shop => 'a0000000-0000-0000-0000-000000000000'), 'ok', 'the rest');
select is(tests.approve('32'), 'ok', 'approved');

-- ── Suspended, and leaving ──
update public.drivers set status = 'SUSPENDED' where id = 'courier-2';
select is(tests.ask('12', 40000, 'courier-2'), 'ok', 'a suspended courier gets their money too');
select is(tests.approve('12'), 'ok', 'approved');
select is(tests.left_of('courier-2'), 0, 'which leaves nothing');
select is(tests.as_user('courier-2', 'select public.delete_my_account()'), 'balance_left', 'but nobody leaves while it is on its way');
select is(tests.pay('12', 'B4'), 'ok', 'transferred');
insert into public.withdrawals (id, driver_id, name, phone, amount, bank, account_number, account_owner)
values (tests.id('16'), 'courier-2', 'Courier 2', '', 40000, 'BCA', '1234567890', 'Courier 2'); -- spent since
select is(tests.as_user('courier-2', 'select public.delete_my_account()'), 'ok', 'now they can');
select results_eq($$ select id, status, name || phone || bank || account_number || account_owner from public.withdrawals
    where id in (tests.id('12'), tests.id('16')) order by 1 $$,
  $$ values (tests.id('12'), 'PAID', ''), (tests.id('16'), 'REJECTED', '') $$,
  'the bank account is gone, and what nobody approved has ended');
update public.orders set status = 'CANCELED' where id = tests.id('e1');
select is(tests.as_user('merchant-a2', 'select public.delete_my_account()'), 'ok', 'one of two may leave a shop');
select is((select name from public.withdrawals where id = tests.id('32')), 'Shop A', 'which keeps its withdrawals');
select is(tests.as_user('merchant-a', 'select public.delete_my_account()'), 'balance_left', 'the last one not while money is on its way');
select is(tests.pay('32', 'B10'), 'ok', 'transferred');
select is(tests.as_user('merchant-a', 'select public.delete_my_account()'), 'ok', 'now they can');
select is((select count(*)::int from public.withdrawals where partner_id is not null and name || bank || account_number <> ''), 0, 'and its bank account is gone');

-- ── Who sees and writes what ──
select is(tests.ask('13', 5000), 'ok', 'one that waits');
select is(tests.ask('33', 5000, 'merchant-b', p_shop => 'b0000000-0000-0000-0000-000000000000'), 'ok', 'and one of a shop');
select is((select string_agg(actor || '=' || tests.attempt(actor, 'select 1 from public.withdrawals'), ' ' order by actor collate "C") from tests.actors),
  'admin=9 consumer=0 courier=4 courier-2=2 courier-new=0 guest=denied merchant-a=0 merchant-b=1 stranger=0', 'own requests only, and admin all');
select is(tests.attempt('courier', $$ update public.withdrawals set seen = true $$), '3', 'the courier marks how theirs ended as seen, not the one that waits');
select is(tests.attempt('courier', $$ update public.withdrawals set status = 'PAID' $$), 'denied', '… and nothing else');
select is(tests.attempt('courier', $$ update public.withdrawals set account_number = '1' $$), 'denied', '… nor the account');
select is(tests.attempt('admin', $$ update public.withdrawals set seen = true $$), '0', 'an admin does not see it for them');
select is(tests.attempt('courier', $$ delete from public.withdrawals $$), 'denied', 'nobody removes one');

select * from finish();
rollback;
