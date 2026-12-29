-- The apps load long lists a part at a time too. They now ask for the newest rows in the order in which the indexes by
-- shop, customer and owner already are, so this one follows.
drop index public.orders_created_at_idx;
create index orders_created_at_idx on public.orders (created_at);

-- The courier's trips that are over, the last one first, with what all of them earned and what each day in this part did:
-- its other trips may not be loaded. [p_utc_offset], in minutes, tells where the phone's day begins.
-- ponytail: today's offset counts for every past day; pass a time zone name once Mapalus is where clocks change.
create function public.courier_history(p_limit integer, p_utc_offset integer)
returns jsonb language sql stable security invoker set search_path = ''
as $$
  with trips as materialized (
    select o.id, o.delivery_fee, o.status <> 'CANCELED' as delivered, coalesce(o.delivered_at, o.last_update) as over_at,
      ((coalesce(o.delivered_at, o.last_update) at time zone 'utc') + make_interval(mins => p_utc_offset))::date as day
    from public.orders o
    where o.driver_id = (select private.uid()) and o.status in ('DELIVERED', 'FINISHED', 'CANCELED')
  ), page as (
    select * from trips order by over_at desc, id limit p_limit
  ), days as (
    select day, coalesce(sum(delivery_fee) filter (where delivered), 0) as earned
    from trips where day in (select day from page) group by day
  )
  select jsonb_build_object(
    'earned', (select coalesce(sum(delivery_fee), 0) from trips where delivered),
    'delivered', (select count(*) from trips where delivered),
    'days', (select coalesce(jsonb_object_agg(day::text, earned), '{}') from days),
    'trips', (select coalesce(jsonb_agg(to_jsonb(o) order by page.over_at desc, page.id), '[]')
      from page join public.orders o on o.id = page.id))
$$;

revoke execute on function public.courier_history(integer, integer) from public, anon, authenticated;
grant execute on function public.courier_history(integer, integer) to authenticated;
