-- A new order rings at the shop: when, how often, and on which phones.
begin;
\ir setup.psql
select no_plan();

create function tests.hours(p_open text, p_close text) returns void language sql as $$
  update public.app_config set value = jsonb_set(value, '{operating_hours}', jsonb_build_object('open', p_open, 'close', p_close))
  where key = 'delivery_time'
$$;
create function tests.later(p_wait interval) returns void language sql as $$
  update public.notifications set created_at = created_at - p_wait
$$;
-- "1=shop_alarm": the first character of the order, and how merchant-a was told.
create function tests.told() returns text language sql as $$
  select string_agg(substr(payload ->> 'order_id', 2, 1) || '=' || (payload ->> 'type'), ' ' order by payload ->> 'order_id')
  from public.notifications where user_id = 'merchant-a'
$$;
create function tests.place(p_n int) returns void language sql as $$
  select tests.order('PLACED', p_id => ('f' || p_n || '000000-0000-0000-0000-000000000000')::uuid)
$$;
select tests.hours('00:00', '23:59:59');

select tests.place(1);
select is(tests.told(), '1=shop_alarm', 'a new order rings at once');
select is((select count(*) from public.notifications where user_id = 'merchant-b'), 0::bigint, 'only at its own shop');
select is((select title || ': ' || body from public.notifications), 'Pesanan baru: Rp 20.000 - 1 produk', 'with the same text as before');

create temp table first_ring as select id from public.notifications;
select tests.later('2 minutes'); select private.ring_shops();
select is((select count(*) from public.notifications join first_ring using (id)), 1::bigint, 'not again after 2 minutes');
select tests.later('1 minute'); select private.ring_shops();
select is((select count(*) from public.notifications join first_ring using (id)), 0::bigint, 'but after 3, as a new notice');
select is(tests.told(), '1=shop_alarm', 'in place of the old one');

-- ── One at a time ──
select tests.place(2); select tests.place(3);
select is(tests.told(), '1=shop_alarm 2=new_order 3=new_order', 'others get a quiet notice while one rings');
select tests.login('merchant-a'); select public.accept_order('f1000000-0000-0000-0000-000000000000', 'NEEDS_DRIVER'); reset role;
select is(tests.told(), '1=shop_alarm 2=shop_alarm 3=new_order', 'answered: the next one rings at once');
select tests.later('1 minute'); select private.ring_shops();
select is(tests.told(), '1=shop_alarm 2=shop_alarm 3=shop_alarm', 'unanswered: the next one after a minute');
select tests.later('3 minutes');
select tests.login('consumer'); select public.cancel_my_order('f2000000-0000-0000-0000-000000000000'); reset role;
select tests.login('merchant-a'); select public.reject_order('f3000000-0000-0000-0000-000000000000', 'Stok habis'); reset role;
delete from public.notifications;
select private.ring_shops();
select is(tests.told(), null, 'nothing rings once all are answered');

-- ── Closed ──
select tests.login('merchant-a'); select public.set_shop_open(false); reset role;
select tests.place(4);
select is(tests.told(), '4=new_order', 'a closed shop gets the quiet notice');
select private.ring_shops();
select is(tests.told(), '4=new_order', 'and does not ring');
select tests.login('merchant-a'); select public.set_shop_open(true); reset role;
select private.ring_shops();
select is(tests.told(), '4=shop_alarm', 'it rings when the shop opens');
delete from public.notifications; delete from public.orders;
select tests.hours('00:00', '00:00');
select tests.place(5); select private.ring_shops();
select is(tests.told(), '5=new_order', 'a shop without hours is quiet outside operating hours');
update public.partners set open_hour = '00:00', close_hour = '00:00' where id = 'a0000000-0000-0000-0000-000000000000';
select private.ring_shops();
select is(tests.told(), '5=shop_alarm', 'one with hours rings as long as it is open');
delete from public.notifications;
select tests.hours('00:00', '23:59:59');
update public.orders set created_at = now() - interval '25 hours';
select private.ring_shops();
select is(tests.told(), null, 'an order nobody answered for a day stops ringing');

-- ── Which phones can ring ──
select tests.login('merchant-a');
select public.register_device('old', 'partner'); -- as an app from before the alarm calls it
select public.register_device('new', 'partner', true);
reset role;
select results_eq('select token, rings from public.device_tokens order by token', $$ values ('new', true), ('old', false) $$, 'the app says if it can ring');
delete from vault.secrets where name in ('push_url', 'push_secret');
select vault.create_secret('http://push.test', 'push_url'), vault.create_secret('s3cret', 'push_secret');
delete from public.orders; delete from public.notifications;
select tests.place(6);
select results_eq($$ select e ->> 'token', e ->> 'rings' from net.http_request_queue, jsonb_array_elements(convert_from(body, 'utf8')::jsonb) e
  where url like 'http://push.test%' order by 1 $$, $$ values ('new', 'true'), ('old', 'false') $$, 'and the push says it too');

select * from finish();
rollback;
