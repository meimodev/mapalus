-- A courier or a shop transfers money and asks for it to be added to their balance; an admin confirms it.
begin;
\ir setup.psql
select no_plan();

create function tests.left_of(p_owner text) returns int language sql security definer as $$
  select coalesce(sum(amount), 0)::int from public.balance_entries where coalesce(driver_id, partner_id::text) = p_owner $$;
create function tests.id(p text) returns uuid language sql as $$ select (p || '000000-0000-0000-0000-000000000000')::uuid $$;
-- Like attempt, but keeps what it did.
create function tests.as_user(p_actor text, p_sql text) returns text language plpgsql as $$
declare v text;
begin
  perform tests.login(p_actor);
  begin
    execute p_sql;
    v := 'ok';
  exception when others then
    v := sqlerrm;
  end;
  perform set_config('role', 'postgres', true);
  return v;
end $$;
create function tests.ask(p_id text, p_amount numeric, p_actor text default 'courier', p_shop text default null) returns text language sql as $$
  select tests.as_user(p_actor, format('select public.request_top_up(%L, %L, %L)', tests.id(p_id), p_amount, tests.id(p_shop))) $$;
create function tests.confirm(p_id text, p_reference text, p_actor text default 'admin') returns text language sql as $$
  select tests.as_user(p_actor, format('select public.confirm_top_up(%L, %L)', tests.id(p_id), p_reference)) $$;
create function tests.reject(p_id text, p_reason text, p_actor text default 'admin') returns text language sql as $$
  select tests.as_user(p_actor, format('select public.reject_top_up(%L, %L)', tests.id(p_id), p_reason)) $$;
-- Adds nothing, only tells whether it may.
create function tests.may_send(p_actor text, p_name text) returns text language sql as $$
  select tests.attempt(p_actor, format('insert into storage.objects (bucket_id, name) values (''transfer-proofs'', %L)', p_name)) $$;
delete from public.notifications;

-- ── The proof ──
select is(tests.may_send('courier', 'courier/proof.jpg'), '1', 'a courier sends their own proof');
select is(tests.may_send('courier', 'courier/other.jpg'), 'denied', 'one file, not as many as they like');
select is(tests.may_send('courier', 'courier-2/proof.jpg'), 'denied', 'not for another courier');
select is(tests.may_send('merchant-a', 'a0000000-0000-0000-0000-000000000000/proof.jpg'), '1', 'a shop sends its own');
select is(tests.may_send('merchant-b', 'a0000000-0000-0000-0000-000000000000/proof.jpg'), 'denied', '… and not for another shop');
select is((select public from storage.buckets where id = 'transfer-proofs'), false, 'nobody opens it by URL');

-- ── Asking ──
select is(tests.ask('10', 50000), 'proof_required', 'no request without a proof');
insert into storage.objects (bucket_id, name) select 'transfer-proofs', u || '/proof.jpg' from unnest('{courier,courier-2,courier-new,consumer}'::text[]) u;
select is(tests.ask('10', 50000, 'consumer'), 'balance_owner_not_found', 'only a courier');
select is(tests.ask('10', 50000, 'courier-new'), 'balance_owner_not_found', 'and not before they are approved');
select is(tests.ask('10', null), 'balance_amount_invalid', 'no amount');
select is(tests.ask('10', 49999), 'balance_amount_invalid', 'too little');
select is(tests.ask('10', 1000001), 'balance_amount_invalid', 'too much');
select is(tests.ask('10', 60000.5), 'balance_amount_invalid', 'part of a rupiah');
select is(tests.ask('10', 60000), 'ok', 'asked');
select is(tests.ask('10', 60000), 'ok', 'sent again after a lost answer');
select is(tests.ask('10', 70000), 'top_up_pending', 'the same id does not change the amount');
select is(tests.ask('11', 60000), 'top_up_pending', 'one at a time');
select is(tests.left_of('courier'), 0, 'asking adds nothing');
select results_eq($$ select driver_id, name, phone, status from public.top_ups $$,
  $$ values ('courier', 'Courier', '+6281100000002', 'PENDING') $$, 'what the admin needs, once');

-- ── Who sees and changes what ──
select is((select string_agg(actor || '=' || tests.attempt(actor, 'select 1 from public.top_ups'), ' ' order by actor collate "C") from tests.actors),
  'admin=1 consumer=0 courier=1 courier-2=0 courier-new=0 guest=denied merchant-a=0 merchant-b=0 stranger=0', 'their own, and admin all');
select is(tests.attempt('courier', $$ update public.top_ups set amount = 1000000 $$), 'denied', 'nobody edits the amount');
select is(tests.attempt('courier', $$ update public.top_ups set status = 'CONFIRMED' $$), 'denied', '… or the status');
select is(tests.attempt('courier', $$ insert into public.top_ups (id, driver_id, name, phone, amount) values (gen_random_uuid(), 'courier', '', '', 60000) $$),
  'denied', '… or adds one past the checks');
select is(tests.attempt('courier', $$ update public.top_ups set seen = true $$), '0', 'there is no end to read yet');
select is(tests.attempt('courier', $$ update storage.objects set metadata = '{}' where bucket_id = 'transfer-proofs' $$), '0', 'the proof stays as it was while it waits');
select is(tests.attempt('admin', $$ select 1 from storage.objects where name in ('courier/proof.jpg', 'courier-2/proof.jpg') $$), '2', 'an admin opens the proofs');
select is(tests.attempt('courier-2', $$ select 1 from storage.objects where bucket_id = 'transfer-proofs' $$), '1', 'a courier no one else''s');
-- Storage deletes only through its API; the setting stands in for that.
select set_config('storage.allow_delete_query', 'true', true);
select is(tests.attempt('admin', $$ delete from storage.objects where name = 'courier/proof.jpg' $$), '0', 'an admin does not lose the proof of one that waits');
select is(tests.attempt('admin', $$ delete from storage.objects where name = 'courier-2/proof.jpg' $$), '1', '… but clears one that belongs to nothing');

-- ── Confirmed ──
select is(tests.confirm('10', 'T1', 'courier'), 'not_admin', 'nobody confirms their own');
select is(tests.reject('10', 'x', 'courier'), 'not_admin', '… either way');
select is(tests.confirm('99', 'T1'), 'top_up_not_found', 'an unknown one');
select is(tests.confirm('10', ' '), 'reference_required', 'no bank reference');
insert into public.balance_entries (driver_id, kind, amount, reference) values ('courier-2', 'TOP_UP', 60000, 'HAND');
select is(tests.confirm('10', 'hand'), 'reference_used', 'a transfer that was recorded by hand before');
select is((select status from public.top_ups), 'PENDING', 'which leaves it waiting');
select is(tests.confirm('10', 't 1'), 'ok', 'the money is there');
select is(tests.confirm('10', 'T1'), 'ok', 'sent again after a lost answer');
select is(tests.left_of('courier'), 60000, 'it is added, once');
select is(tests.confirm('10', 'T2'), 'already_recorded', 'not with another reference');
select is(tests.reject('10', 'x'), 'top_up_settled', 'nor rejected afterwards');
select results_eq($$ select user_id, app, title, body, payload from public.notifications where type = 'system' $$,
  $$ values ('courier', 'partner', 'Isi saldo berhasil', 'Rp 60.000 sudah masuk ke saldo kamu.',
    '{"type": "top_up", "top_up_id": "10000000-0000-0000-0000-000000000000"}'::jsonb) $$, 'the courier hears of it, once');
select is(tests.as_user('admin', $$ select public.record_balance(tests.id('20'), 'TOP_UP', 60000, 'courier', null, 'T1') $$),
  'reference_used', 'and it is not recorded again by hand');
select is(tests.attempt('courier-2', $$ update public.top_ups set seen = true $$), '0', 'not for another');
select is(tests.as_user('courier', $$ update public.top_ups set seen = true $$), 'ok', 'the courier has read it');
select is((select seen from public.top_ups), true, '… and it stays read');

-- ── Rejected ──
select is(tests.ask('11', 100000), 'ok', 'a next one');
select is(tests.reject('11', ' '), 'reason_required', 'with a reason');
select is(tests.reject('11', 'Uang belum masuk'), 'ok', 'rejected');
select is(tests.reject('11', 'Uang belum masuk'), 'ok', 'sent again after a lost answer');
select is(tests.confirm('11', 'T3'), 'top_up_settled', 'not confirmed afterwards');
select is(tests.left_of('courier'), 60000, 'nothing is added');
select is((select body from public.notifications where title = 'Isi saldo ditolak'),
  'Rp 100.000 tidak masuk ke saldo kamu. Alasan: Uang belum masuk', 'the courier reads why, once');

-- ── Deleting the account ──
update public.drivers set status = 'SUSPENDED' where id = 'courier-2';
select is(tests.ask('12', 50000, 'courier-2'), 'ok', 'a suspended courier can pay what they owe');
select is(tests.as_user('admin', $$ select public.record_balance(tests.id('21'), 'PAYOUT', 60000, 'courier-2', null, 'P1') $$), 'ok', 'nothing left on the balance');
select is(tests.as_user('courier-2', 'select public.delete_my_account()'), 'balance_left', 'nobody leaves while money may be on its way in');
select is(tests.reject('12', 'Uang belum masuk'), 'ok', 'settled');
select is(tests.as_user('courier-2', 'select public.delete_my_account()'), 'ok', 'now they can');
select is((select name || phone from public.top_ups where id = tests.id('12')), '', 'and it no longer says who it was');

-- ── A shop ──
insert into public.profiles (id, name, phone, partner_id) values ('merchant-a2', 'Merchant A2', '', 'a0000000-0000-0000-0000-000000000000');
insert into public.balance_entries (partner_id, kind, amount, note) values ('a0000000-0000-0000-0000-000000000000', 'CORRECTION', -60000, 'Refund');
delete from public.notifications;
select is(tests.ask('30', 60000, 'merchant-a', 'a0'), 'proof_required', 'a shop needs a proof too');
insert into storage.objects (bucket_id, name) values ('transfer-proofs', 'a0000000-0000-0000-0000-000000000000/proof.jpg');
select is(tests.ask('30', 60000, 'merchant-b', 'a0'), 'balance_owner_not_found', 'not for the shop of another');
select is(tests.ask('30', 60000, 'courier', 'a0'), 'balance_owner_not_found', '… nor a courier');
select is(tests.ask('30', 60000, 'merchant-a'), 'balance_owner_not_found', 'a shop is not a courier');
select is(tests.ask('30', 60000, 'merchant-a', 'a0'), 'ok', 'a shop asks');
select is(tests.ask('30', 60000, 'merchant-a', 'a0'), 'ok', 'sent again after a lost answer');
select is(tests.ask('31', 60000, 'merchant-a2', 'a0'), 'top_up_pending', 'one at a time for the whole shop');
select is((select driver_id is null and partner_id = tests.id('a0') and name = 'Shop A' from public.top_ups where id = tests.id('30')), true, 'in the name of the shop');
select is(tests.attempt('merchant-a2', $$ update storage.objects set metadata = '{}' where bucket_id = 'transfer-proofs' $$), '0', 'nobody of the shop replaces the proof while it waits');
select is(tests.attempt('admin', $$ delete from storage.objects where name = 'a0000000-0000-0000-0000-000000000000/proof.jpg' $$), '0', '… nor does an admin lose it');
select is(tests.attempt('merchant-a2', 'select 1 from public.top_ups'), '1', 'both of the shop see it');
select is(tests.attempt('merchant-b', 'select 1 from public.top_ups'), '0', 'another shop does not');
select is(tests.confirm('30', 'T1'), 'reference_used', 'the transfer of a courier does not count for a shop');
select is(tests.confirm('30', 'T30'), 'ok', 'the money is there');
select is(tests.confirm('30', 'T30'), 'ok', 'sent again after a lost answer');
select is(tests.left_of('a0000000-0000-0000-0000-000000000000'), 0, 'the debt is paid, once');
select results_eq($$ select user_id, payload from public.notifications where type = 'system' order by 1 $$,
  $$ select u, '{"type": "top_up", "top_up_id": "30000000-0000-0000-0000-000000000000", "partner_id": "a0000000-0000-0000-0000-000000000000"}'::jsonb
     from unnest('{merchant-a,merchant-a2}'::text[]) u $$, 'everyone of the shop hears of it');
select is(tests.attempt('merchant-b', $$ update public.top_ups set seen = true $$), '0', 'not for another');
select is(tests.attempt('merchant-a2', $$ update public.top_ups set seen = true $$), '1', 'one of them has read it');
select is(tests.attempt('admin', $$ delete from storage.objects where name = 'a0000000-0000-0000-0000-000000000000/proof.jpg' $$), '1', 'and the console clears the proof');
select is(tests.as_user('admin', $$ select public.record_balance(tests.id('22'), 'TOP_UP', 50000, null, tests.id('a0'), 'T31') $$), 'ok', 'an admin can record one by hand');
select is(tests.as_user('admin', $$ select public.record_balance(tests.id('23'), 'PAYOUT', 50000, null, tests.id('a0'), 'P2') $$), 'ok', 'and nothing is left');
select is(tests.ask('32', 50000, 'merchant-a', 'a0'), 'ok', 'a next one');
select is(tests.as_user('merchant-a2', 'select public.delete_my_account()'), 'ok', 'one of two may leave a shop');
select is((select name from public.top_ups where id = tests.id('30')), 'Shop A', 'which keeps its top-ups');
select is(tests.as_user('merchant-a', 'select public.delete_my_account()'), 'balance_left', 'the last one not while money may be on its way in');
select is(tests.reject('32', 'Uang belum masuk'), 'ok', 'settled');
select is(tests.as_user('merchant-a', 'select public.delete_my_account()'), 'ok', 'now they can');
select is((select string_agg(name || phone, '') from public.top_ups where partner_id is not null), '', 'and it no longer says which shop it was');

select * from finish();
rollback;
