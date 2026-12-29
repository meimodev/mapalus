-- The courier's trips that are over, a part at a time, with sums that count the rest too.
begin;
\ir setup.psql
select no_plan();

-- Two trips that ended on 9 December in Manado (UTC+8), one of them still the 8th in UTC, and one the day before.
create function tests.trip(p_id text, p_status text, p_over timestamptz, p_driver text default 'courier') returns void language sql as $$
  select tests.order('FINISHED', p_id => (p_id || '000000-0000-0000-0000-000000000000')::uuid);
  update public.orders set status = p_status, driver_id = p_driver, last_update = p_over,
    delivered_at = case when p_status <> 'CANCELED' then p_over end
  where id = (p_id || '000000-0000-0000-0000-000000000000')::uuid
$$;
select tests.trip('f1', 'FINISHED', '2026-12-09 03:00Z'), tests.trip('f2', 'DELIVERED', '2026-12-08 17:00Z'),
  tests.trip('f3', 'FINISHED', '2026-12-08 03:00Z'), tests.trip('f4', 'CANCELED', '2026-12-08 02:00Z'),
  tests.trip('f5', 'IN_TRANSIT', '2026-12-09 04:00Z'), tests.trip('f6', 'FINISHED', '2026-12-09 05:00Z', 'courier-2');

create function tests.history(p_actor text, p_limit int, p_offset int default 480) returns text language plpgsql as $$
declare v jsonb;
begin
  perform tests.login(p_actor);
  v := public.courier_history(p_limit, p_offset);
  perform set_config('role', 'postgres', true);
  return format('%s from %s, %s, %s', v ->> 'earned', v ->> 'delivered', v ->> 'days',
    (select string_agg(left(t ->> 'id', 2), ' ' order by place) from jsonb_array_elements(v -> 'trips') with ordinality as x(t, place)));
end $$;
select is(tests.history('courier', 9), '15000 from 3, {"2026-12-08": 5000, "2026-12-09": 10000}, f1 f2 f3 f4',
  'every trip that is over; a canceled one earns nothing, and one on its way or of someone else is not in it');
select is(tests.history('courier', 1), '15000 from 3, {"2026-12-09": 10000}, f1', 'a part of them, and still whole sums');
select is(tests.history('courier', 9, 0), '15000 from 3, {"2026-12-08": 10000, "2026-12-09": 5000}, f1 f2 f3 f4', 'the day begins where the phone is');
select is(tests.history('courier-new', 9), '0 from 0, {}, ', 'no trips yet');
select is(tests.history('consumer', 9), '0 from 0, {}, ', 'nothing for a customer, not even their own orders');
select is(tests.attempt('guest', 'select public.courier_history(9, 0)'), 'denied', 'nothing for a guest');

select * from finish();
rollback;
