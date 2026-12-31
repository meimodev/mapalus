-- Who is told what after each change, the courier pings, and the two timers.
begin;
\ir setup.psql
select no_plan();

create function tests.told() returns text language plpgsql as $$
declare v text;
begin
  select string_agg(app || ' ' || user_id || ': ' || title, ', ' order by app, user_id, title) into v from public.notifications;
  delete from public.notifications;
  return v;
end $$;
create function tests.pings() returns text language plpgsql as $$
declare v text;
begin
  select string_agg(distinct topic, ' ' order by topic) into v from realtime.messages where private and event = 'changed';
  delete from realtime.messages;
  return v;
end $$;
delete from realtime.messages;
-- No order here is due, whatever the time: any courier can take it. 12_order_alarm_test.sql is about the others.
update public.app_config set value = value || '{"due_before": -100000}' where key = 'dispatch';

select tests.order('PLACED', p_id => 'f1000000-0000-0000-0000-000000000000');
select is((select body from public.notifications), 'Rp 20.000 - 1 produk', 'the new-order text says the price of the food');
select is(tests.told(), 'partner merchant-a: Pesanan baru', 'placed: the merchant');
select is(tests.pings(), null, 'placed: no courier ping');

select tests.login('merchant-a'); select public.accept_order('f1000000-0000-0000-0000-000000000000', 'NEEDS_DRIVER'); reset role;
select is(tests.told(), 'consumer consumer: Pesanan diterima, partner courier: Pesanan baru, partner courier-2: Pesanan baru',
  'accepted for a courier: the consumer and every approved courier, not the pending one');
select is(tests.pings(), 'kurir-pool', 'the pool changed');

select tests.login('courier'); select public.claim_order('f1000000-0000-0000-0000-000000000000'); reset role;
select is(tests.told(), 'consumer consumer: Kurir ditugaskan, partner merchant-a: Kurir ditugaskan', 'claimed: both sides');
select is(tests.pings(), 'kurir-pool kurir:courier', 'the pool and that courier changed');

-- The 20-minute timer
select private.release_stale_claims();
select is((select status from public.orders), 'CLAIMED', 'a fresh claim is left alone');
update public.orders set claimed_at = now() - interval '21 minutes', ready_at = now() - interval '21 minutes';
update public.orders set delivery = delivery || jsonb_build_object('selected_date', now() - interval '19 minutes');
select private.release_stale_claims();
select is((select status from public.orders), 'CLAIMED', 'an order for later is held until 20 minutes into its slot');
update public.orders set delivery = delivery || jsonb_build_object('selected_date', now() - interval '21 minutes');
select private.release_stale_claims();
select results_eq('select status, driver_id, claimed_at from public.orders', $$ values ('ACCEPTED', null::text, null::timestamptz) $$, 'a stale claim returns to the pool');
select is(tests.told(), 'partner courier: Pesanan baru, partner courier-2: Pesanan baru', 'couriers are told again; the consumer is not');
select is(tests.pings(), 'kurir-pool kurir:courier', 'the courier who lost it is pinged too');

select tests.login('courier'); select public.claim_order('f1000000-0000-0000-0000-000000000000'); reset role;
select tests.told();
select tests.login('courier'); select public.mark_in_transit('f1000000-0000-0000-0000-000000000000'); reset role;
select is(tests.told(), 'consumer consumer: Kurir dalam perjalanan, partner merchant-a: Kurir dalam perjalanan', 'in transit: both sides');
update public.orders set claimed_at = now() - interval '1 day';
select private.release_stale_claims();
select is((select status from public.orders), 'IN_TRANSIT', 'goods in hand are never released');

select tests.login('courier'); select public.mark_delivered('f1000000-0000-0000-0000-000000000000'); reset role;
select is(tests.told(), 'consumer consumer: Pesanan diantar, partner merchant-a: Pesanan diantar', 'delivered by courier: both sides');

-- The 24-hour timer
select private.finish_delivered_orders();
select is((select status from public.orders), 'DELIVERED', 'not before 24 hours');
update public.orders set delivered_at = now() - interval '25 hours';
select private.finish_delivered_orders();
select results_eq('select status, finished_at is not null, rating from public.orders', $$ values ('FINISHED', true, null::jsonb) $$, 'finished after 24 hours, still unrated');
select is(tests.told(), 'consumer consumer: Pesanan selesai', 'and the consumer is asked to rate');
select tests.login('consumer'); select public.rate_order('f1000000-0000-0000-0000-000000000000', '{"a1000000-0000-0000-0000-000000000000": 5}'); reset role;
select is(tests.told(), null, 'rating tells nobody');

select tests.order('PLACED', p_id => 'f2000000-0000-0000-0000-000000000000');
select tests.told();
select tests.login('merchant-a'); select public.reject_order('f2000000-0000-0000-0000-000000000000', 'Stok habis'); reset role;
select is((select body from public.notifications), 'Alasan: Stok habis', 'rejected: the reason');
select is(tests.told(), 'consumer consumer: Pesanan ditolak', 'rejected: the consumer');

select tests.order('PLACED', p_id => 'f2100000-0000-0000-0000-000000000000');
select tests.told();
select tests.login('consumer'); select public.cancel_my_order('f2100000-0000-0000-0000-000000000000'); reset role;
select is((select cancel_reason from public.orders where id = 'f2100000-0000-0000-0000-000000000000'), 'Dibatalkan oleh pemesan', 'the order says who canceled');
select is(tests.told(), 'partner merchant-a: Pesanan dibatalkan', 'canceled by the customer: the merchant, not the customer');

-- ── Nobody takes the order ──
-- Hours are set around the current time, so the result does not depend on when the test runs.
create function tests.hours(p_open interval, p_close interval) returns void language sql as $$
  update public.app_config set value = jsonb_set(value, '{operating_hours}', jsonb_build_object(
    'open', greatest('00:00'::time, case when t + p_open < '1 day' and t + p_open > '0' then (t + p_open)::time else '00:00' end),
    'close', case when t + p_close < '1 day' then (t + p_close)::time else '23:59:59' end))
  from (select (now() at time zone 'Asia/Makassar')::time::interval t) c where key = 'delivery_time' $$;
select tests.hours('-1 hour', '1 hour');
delete from public.orders;
select tests.order('ACCEPTED', 'NEEDS_DRIVER', 'f3000000-0000-0000-0000-000000000000');
select is(tests.told(), 'partner courier: Pesanan baru, partner courier-2: Pesanan baru', 'couriers are asked at once');
select private.ask_couriers_again();
select is(tests.told(), null, 'and not again within 10 minutes');
update public.orders set last_update = now() - interval '11 minutes';
select private.ask_couriers_again();
select private.ask_couriers_again();
select is(tests.told(), 'partner courier: Pesanan baru, partner courier-2: Pesanan baru, partner merchant-a: Belum ada kurir',
  'then again and again, with one notice each in the list, and the merchant told once');
update public.app_config set value = jsonb_set(value, '{operating_hours}', '{"open": "00:00", "close": "00:00"}') where key = 'delivery_time';
select private.ask_couriers_again();
select is(tests.told(), null, 'nobody is woken outside operating hours');
select tests.hours('-1 hour', '1 hour');
select private.ask_couriers_again();
select is(tests.told(), 'partner courier: Pesanan baru, partner courier-2: Pesanan baru, partner merchant-a: Belum ada kurir', 'and it starts again when they open');
select tests.pings();
select tests.login('merchant-a'); select public.cancel_order('f3000000-0000-0000-0000-000000000000'); reset role;
select is((select body from public.notifications), 'Maaf, belum ada kurir yang tersedia.', 'canceled: the consumer learns why');
select is(tests.told(), 'consumer consumer: Pesanan dibatalkan', 'canceled: only the consumer');
select is(tests.pings(), 'kurir-pool', 'it leaves the courier pool');
select private.ask_couriers_again();
select is(tests.told(), null, 'and couriers are no longer asked');

-- The 3-hour limit
delete from public.orders;
select tests.order('ACCEPTED', 'NEEDS_DRIVER', 'f4000000-0000-0000-0000-000000000000'); -- too late
select tests.order('ACCEPTED', 'NEEDS_DRIVER', 'f5000000-0000-0000-0000-000000000000'); -- not yet
select tests.order('ACCEPTED', 'NEEDS_DRIVER', 'f6000000-0000-0000-0000-000000000000'); -- slot is later
select tests.order('CLAIMED', 'NEEDS_DRIVER', 'f8000000-0000-0000-0000-000000000000');
update public.orders set confirmed_at = now() - interval '181 minutes'; -- last_update is now, as after a release
update public.orders set confirmed_at = now() - interval '179 minutes' where id = 'f5000000-0000-0000-0000-000000000000';
update public.orders set delivery = jsonb_build_object('selected_date', now() - interval '1 hour') where id = 'f6000000-0000-0000-0000-000000000000';
select tests.told();
select private.cancel_unclaimed_orders();
select results_eq($$ select id::text, status, cancel_reason from public.orders where status = 'CANCELED' $$,
  $$ values ('f4000000-0000-0000-0000-000000000000', 'CANCELED', 'Belum ada kurir yang tersedia') $$,
  'only the unclaimed order past 3 hours is canceled: not an earlier one, a later slot or a claimed one');
select is(tests.told(), 'consumer consumer: Pesanan dibatalkan, partner merchant-a: Pesanan dibatalkan', 'both sides are told');

-- ── Who may listen to which channel ──
insert into realtime.messages (topic, extension, event, private) values ('x', 'broadcast', 'changed', true);
create table tests.hears as
select topic, actor, tests.attempt(actor, format($$ with t as (select set_config('realtime.topic', %L, true)) select 1 from t, realtime.messages $$, topic)) as rows
from tests.actors, unnest(array['kurir-pool', 'kurir:courier', 'kurir:']) topic;
select results_eq($$ select topic, string_agg(actor, ' ' order by actor) from tests.hears where rows not in ('0', 'denied') group by 1 order by 1 $$,
  $$ values ('kurir-pool', 'courier courier-2'), ('kurir:courier', 'courier') $$, 'couriers hear the pool and only their own channel');
select is(tests.attempt('courier', $$ insert into realtime.messages (topic, extension, event, private) values ('kurir-pool', 'broadcast', 'x', true) $$), 'denied', 'users cannot send pings');

select results_eq($$ select jobname::text collate "default", schedule::text collate "default" from cron.job order by 1 $$,
  $$ values ('dispatch-orders', '5 seconds'), ('finish-delivered-orders', '0 * * * *'), ('release-stale-claims', '*/15 * * * *'), ('ring-shops', '* * * * *'), ('trim-job-log', '30 3 * * *'), ('unclaimed-orders', '*/10 * * * *') $$, 'the timers are scheduled');
select results_eq($$ select tablename::text collate "default" from pg_publication_tables where pubname = 'supabase_realtime' order by 1 $$,
  $$ values ('balance_entries'), ('drivers'), ('notifications'), ('orders'), ('partners'), ('products'), ('top_ups'), ('withdrawals') $$, 'live updates cover exactly these tables');

select * from finish();
rollback;
