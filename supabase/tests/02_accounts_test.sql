-- Sign-in, registration, merchant invites, deletion, and the admin steps.
begin;
\ir setup.psql
select no_plan();

-- ── Registration ──
select tests.login('new', '{"phone_number": "+6281200000001"}');
select is_empty('select * from public.claim_profile()', 'a new person has no profile');
select is((public.register_profile(' Budi ')).name, 'Budi', 'a verified phone may register');
select results_eq('select id, phone from public.claim_profile()', $$ values ('new', '+6281200000001') $$, 'the phone comes from the token');
select throws_ok($$ select public.register_profile('  ') $$, 'P0001', 'name_required', 'a name is required');
select tests.login('mail', '{"email": "Mail@Example.com", "email_verified": false}');
select throws_ok($$ select public.register_profile('X') $$, '42501', 'contact_not_verified', 'an unverified email may not register');
select tests.login('mail', '{"email": "Mail@Example.com", "email_verified": true}');
select is((public.register_profile('X', '0812')).email, 'mail@example.com', 'a verified email may');
select tests.login('mail', '{"email": "Mail@Example.com", "email_verified": true, "phone_number": "+6281200000009"}');
select is((select phone from public.claim_profile()), '+6281200000009', 'a phone verified later replaces the typed one');
select tests.login('mail', '{"email": "Mail@Example.com", "email_verified": true}');
select is((select phone from public.claim_profile()), '+6281200000009', 'a login without one leaves it');

-- ── Merchant invites ──
select tests.login('admin', '{"email": "admin@example.com"}');
select lives_ok($$ select public.provision_partner('Toko Telepon', '+6281200000002') $$, 'admin invites by phone');
select lives_ok($$ select public.provision_partner('Toko Email', null, 'Toko@Example.com') $$, 'admin invites by email');
select throws_ok($$ select public.provision_partner('Lagi', '+6281200000002') $$, 'P0001', 'contact_already_linked', 'one phone runs one shop');
select throws_ok($$ select public.provision_partner('Tanpa') $$, '23514', null, 'an invite needs a phone or email');
select throws_ok($$ select public.provision_partner('Salah', '0812') $$, '23514', null, 'the phone must be +62…');
select is((select count(*)::int from public.partners where name in ('Lagi', 'Tanpa', 'Salah')), 0, 'a refused invite leaves no shop behind');

select tests.login('thief', '{"email": "toko@example.com", "email_verified": false}');
select is_empty('select * from public.claim_profile()', 'an unverified email cannot take a shop');
select tests.login('thief', '{"phone_number": "+6281299999999"}');
select lives_ok($$ select public.register_profile('Thief', '+6281200000002') $$, 'typing the merchant phone as contact…');
select is((select partner_id from public.claim_profile()), null, '… does not take the shop');

select tests.login('owner', '{"phone_number": "+6281200000002"}');
select results_eq($$ select p.name, s.name from public.claim_profile() p join public.partners s on s.id = p.partner_id $$,
  $$ values ('Toko Telepon', 'Toko Telepon') $$, 'the invited phone gets the shop, with no registration');
select is((select count(*)::int from public.claim_profile()), 1, 'signing in again changes nothing');
select tests.login('mail', '{"email": "toko@example.com", "email_verified": true}');
select isnt((select partner_id from public.claim_profile()), null, 'an existing account can be invited, by verified email');
select tests.login('owner-2', '{"phone_number": "+6281200000002"}');
select is_empty('select * from public.claim_profile()', 'a used invite cannot be used again');

-- ── Admin only ──
reset role;
select is(tests.attempt(actor, sql), 'denied', actor || ' cannot: ' || sql)
from tests.actors, unnest(array[
  $$select public.provision_partner('X', '+6281200000003')$$,
  $$select public.set_partner_active('a0000000-0000-0000-0000-000000000000', false)$$,
  $$select public.set_driver_status('courier-new', 'APPROVED')$$]) sql
where actor <> 'admin';
select tests.login('admin', '{"email": "admin@example.com"}');
select is((public.set_partner_active('a0000000-0000-0000-0000-000000000000', false)).is_active, false, 'admin switches a shop off');
select results_eq($$ select status, decided_by, decided_at is not null from public.set_driver_status('courier-new', 'APPROVED') $$,
  $$ values ('APPROVED', 'admin@example.com', true) $$, 'admin approves a courier, and the decision is recorded');
select throws_ok($$ select public.set_driver_status('courier-new', 'PENDING') $$, 'P0001', 'invalid_status', 'a decision cannot be undone to pending');
select throws_ok($$ select public.set_driver_status('nobody', 'APPROVED') $$, 'P0001', 'driver_not_found', 'unknown courier');

-- ── Devices ──
select tests.login('consumer');
select public.register_device('phone-1', 'consumer');
select tests.login('stranger');
select public.register_device('phone-1', 'consumer');
select is((select count(*)::int from public.device_tokens), 1, 'a phone that changes hands moves to the new user');
select tests.login('consumer');
select is_empty('select 1 from public.device_tokens', '… and leaves the old one');

-- ── Vouchers ──
select is(public.redeem_voucher(' ten ') ->> 'id', 'TEN', 'a valid code, any case');
select throws_ok(format('select public.redeem_voucher(%L)', c), 'P0001', 'voucher_invalid', 'refuses ' || coalesce(c, 'null'))
  from unnest(array['NOPE', 'OFF', 'OLD', '', null]) c;
select results_eq($$ select v ->> 'id', (v ->> 'minimum_order')::int from jsonb_array_elements(public.my_vouchers()) v $$,
  $$ values ('CAPPED', 20000), ('TEN', 0) $$, 'offers the working codes, not the expired or switched-off ones');

-- ── Deleting an account ──
reset role;
select tests.order('FINISHED', 'NEEDS_DRIVER', 'd1000000-0000-0000-0000-000000000000');
update public.orders set rating = '{"rate": 5, "user_id": "consumer", "driver_id": "courier"}', note = 'Pagar biru';

create function tests.can_delete(p_actor text, p_status text, p_fulfillment text) returns boolean language plpgsql as $$
declare v text;
begin
  begin
    perform tests.order(p_status, p_fulfillment);
    v := tests.attempt(p_actor, 'select public.delete_my_account()');
    raise exception using errcode = 'TE001', message = v;
  exception when sqlstate 'TE001' then v := sqlerrm; end;
  if v not in ('1', 'active_order') then raise exception 'unexpected: %', v; end if;
  return v = '1';
end $$;
select results_eq($$ select status, fulfillment, string_agg(a, ' ' order by a) from tests.states, unnest(array['consumer', 'courier', 'merchant-a']) a
  where tests.can_delete(a, status, fulfillment) group by 1, 2 order by 1, 2 $$,
  $$ values ('ACCEPTED', 'NEEDS_DRIVER', 'courier'),
    ('CANCELED', 'NEEDS_DRIVER', 'consumer courier merchant-a'), ('DELIVERED', 'SELF_DELIVER', 'courier'),
    ('FINISHED', 'NEEDS_DRIVER', 'consumer courier merchant-a'), ('FINISHED', 'SELF_DELIVER', 'consumer courier merchant-a'),
    ('PLACED', 'NEEDS_DRIVER', 'consumer courier'), ('REJECTED', 'NEEDS_DRIVER', 'consumer courier merchant-a') $$,
  'nobody involved in an active order can delete their account, except a consumer nobody has answered');

select tests.order('PLACED', p_id => 'd2000000-0000-0000-0000-000000000000');
delete from public.notifications;
update public.orders set consumer_id = 'stranger' where id = 'd2000000-0000-0000-0000-000000000000';
select tests.login('stranger');
select lives_ok('select public.delete_my_account()', 'an unanswered order does not keep someone from deleting');
reset role;
select results_eq($$ select status, cancel_reason from public.orders where id = 'd2000000-0000-0000-0000-000000000000' $$,
  $$ values ('CANCELED', 'Pemesan menghapus akunnya') $$, 'it is canceled');
select results_eq('select user_id, title from public.notifications', $$ values ('merchant-a', 'Pesanan dibatalkan') $$, 'and the merchant is told');
delete from public.orders where id = 'd2000000-0000-0000-0000-000000000000';

insert into public.addresses (user_id, label) values ('consumer', 'Rumah');
insert into public.drivers (id, name) values ('consumer', 'Also a courier');
select tests.login('consumer');
select lives_ok('select public.delete_my_account()', 'someone who is both consumer and courier can delete');
reset role;
select is_empty($$ select 1 from public.profiles where id = 'consumer' union all select 1 from public.addresses where user_id = 'consumer'
  union all select 1 from public.drivers where id = 'consumer' union all select 1 from public.device_tokens where user_id = 'consumer'
  union all select 1 from public.notifications where user_id = 'consumer' $$, 'their own data is gone');
select results_eq($$ select consumer_id, order_by, note, delivery #>> '{destination,place}', rating ->> 'user_id', total_amount::int from public.orders $$,
  $$ values (null::text, '{"id": "", "name": "", "phone": ""}'::jsonb, '', '', '', 25000) $$, 'the merchant keeps the total, without name, phone, note or address');
select is_empty($$ select 1 from public.orders where orders::text like '%0811%' or orders::text like '%Pagar%' or orders::text like '%Rumah%' $$, 'nothing personal is left anywhere in the order');
select tests.login('courier');
select lives_ok('select public.delete_my_account()', 'a courier can delete');
select tests.login('merchant-b');
select lives_ok('select public.delete_my_account()', 'a merchant can delete');
reset role;
select results_eq('select driver_id, driver_name, rating ->> ''driver_id'' from public.orders', $$ values (null::text, '', '') $$, 'the courier is gone from old orders');
select is((select is_active from public.partners where name = 'Shop B'), false, 'a shop with nobody left stops taking orders');

select * from finish();
rollback;
