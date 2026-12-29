-- Which phones a new notification is sent to. Nothing leaves the database: the queue is rolled back.
begin;
\ir setup.psql
select no_plan();

create function tests.queued() returns table (tokens text, body jsonb, secret text) language sql as $$
  select (select string_agg(e ->> 'token', ' ' order by e ->> 'token') from jsonb_array_elements(b) e), b, headers ->> 'x-push-secret'
  from (select convert_from(body, 'utf8')::jsonb b, headers from net.http_request_queue where url like 'http://push.test%' order by id) q
$$;
insert into public.device_tokens (token, user_id, app) values
  ('consumer-1', 'consumer', 'consumer'), ('consumer-2', 'consumer', 'consumer'), ('consumer-shop', 'consumer', 'partner'),
  ('merchant-1', 'merchant-a', 'partner'), ('courier-1', 'courier', 'partner'), ('courier-2', 'courier-2', 'partner');

-- Without the alarm, whatever the time is now. 13_shop_alarm_test.sql is about that.
update public.app_config set value = jsonb_set(value, '{operating_hours}', '{"open": "00:00", "close": "00:00"}') where key = 'delivery_time';

delete from vault.secrets where name in ('push_url', 'push_secret');
select tests.order('PLACED');
select is((select count(*) from public.notifications), 1::bigint, 'not set up yet: the order still works');
select is_empty('select * from tests.queued()', 'not set up yet: nothing is sent');

select vault.create_secret('http://push.test', 'push_url'), vault.create_secret('s3cret', 'push_secret');
select tests.order('PLACED', p_id => 'f1000000-0000-0000-0000-000000000000');
select results_eq('select * from tests.queued()', $$ values ('merchant-1', jsonb_build_array(jsonb_build_object(
  'token', 'merchant-1', 'title', 'Pesanan baru', 'body', 'Rp 20.000 - 1 produk',
  'data', '{"type": "new_order", "order_id": "f1000000-0000-0000-0000-000000000000"}'::jsonb, 'rings', false)), 's3cret') $$,
  'a new order: the shop, with the text, the order and the secret');

delete from net.http_request_queue;
select tests.login('merchant-a'); select public.accept_order('f1000000-0000-0000-0000-000000000000', 'NEEDS_DRIVER'); reset role;
select results_eq('select tokens from tests.queued()', $$ values ('courier-1 courier-2'), ('consumer-1 consumer-2') $$,
  'accepted: one call for all couriers, one for both consumer phones, not their partner app');

delete from net.http_request_queue;
update public.profiles set notify_orders = false where id in ('consumer', 'merchant-a');
select tests.login('courier'); select public.claim_order('f1000000-0000-0000-0000-000000000000'); reset role;
select results_eq('select tokens from tests.queued()', $$ values ('merchant-1') $$, 'switched off: quiet for the consumer, not for a shop');

delete from net.http_request_queue;
insert into public.notifications (user_id, app, type, title, body) values ('consumer', 'consumer', 'promo', 'Promo', '');
select results_eq('select tokens from tests.queued()', $$ values ('consumer-1 consumer-2') $$, 'promos have their own switch');

-- A broken setup must not break ordering.
delete from net.http_request_queue;
select vault.update_secret(id, 'not an address') from vault.secrets where name = 'push_url';
select throws_ok($$ select net.http_post('not an address') $$, null, null, 'this address does fail');
select lives_ok($$ select tests.order('PLACED') $$, 'an order survives a failing push');
select is_empty('select * from tests.queued()', 'and nothing was queued');

set local role service_role;
select ok(public.push_secret_matches('s3cret'), 'the function recognises the secret');
select ok(not public.push_secret_matches('guess'), 'and nothing else');
reset role;
select tests.login('consumer');
select throws_ok($$ select public.push_secret_matches('s3cret') $$, '42501', null, 'users cannot probe it');
reset role;

select * from finish();
rollback;
