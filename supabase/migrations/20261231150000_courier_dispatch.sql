-- The best courier first, instead of the fastest thumb. ADR-0021.
-- An order that is due goes to three ranked couriers one by one, then to everyone, then to Mapalus' own.

-- To tune without a migration. Minutes and kilometers, unless the name says otherwise.
insert into public.app_config (key, value) values ('dispatch', '{
  "due_before": 30,
  "tries": 3, "ring_seconds": 30, "radius_km": 5, "position_age": 10, "misses": 3,
  "backup_after": 5,
  "pair_km": 3, "pair_apart": 10, "pair_wait_seconds": 60, "pair_bonus": 5,
  "road_factor": 1.4, "km_per_hour": 20
}');
create function private.dispatch_setting(p_key text)
returns double precision language sql stable set search_path = ''
as $$ select (value ->> p_key)::double precision from public.app_config where key = 'dispatch' $$;

alter table public.orders add column ready_at timestamptz; -- when the shop says the food is ready
alter table public.partners
  add column ready_minutes int not null default 10 check (ready_minutes in (5, 10, 20, 30)); -- its last answer
alter table public.drivers
  add column is_backup boolean not null default false, -- Mapalus' own courier: rings last, whatever the switch says
  add column missed_offers int not null default 0;
grant update (is_backup) on public.drivers to authenticated; -- the policy lets only an admin

-- Where a courier on duty is now, and nothing older. Not on `drivers`: each change there goes out in realtime.
create table public.courier_positions (
  driver_id text primary key references public.drivers on delete cascade,
  latitude double precision not null check (latitude between -90 and 90),
  longitude double precision not null check (longitude between -180 and 180),
  updated_at timestamptz not null default now(),
  told_at timestamptz -- that the phone went quiet
);

-- An order that is looking for a courier. Gone once it has one, so a released order starts over.
create table public.order_dispatch (
  order_id uuid primary key references public.orders on delete cascade,
  created_at timestamptz not null default now(),
  shortlist text[], -- the nearest, while Google is asked for their travel times
  request_id bigint,
  requested_at timestamptz,
  ranked text[], -- the best first
  open_at timestamptz, -- from then on it is for everyone
  backup_at timestamptz -- and from then on for Mapalus' own too
);

-- For whom an order rang last, and until when.
create table public.order_offers (
  order_id uuid not null references public.orders on delete cascade,
  driver_id text not null references public.drivers on delete cascade,
  ranked boolean not null, -- to them alone
  offered_at timestamptz not null default now(),
  until timestamptz not null,
  closed boolean not null default false, -- declined, or counted as missed
  primary key (order_id, driver_id)
);
create index on public.order_offers (driver_id);
create index on public.order_declines (driver_id);

alter table public.courier_positions enable row level security;
alter table public.order_dispatch enable row level security;
alter table public.order_offers enable row level security;
revoke all on public.courier_positions, public.order_dispatch, public.order_offers from public, anon, authenticated;
grant all on public.courier_positions, public.order_dispatch, public.order_offers to service_role;

-- ── Rules ─────────────────────────────────────────────────────────────────

-- "Antar sekarang", or a slot that starts soon. Before that an order for later is in the queue, for anyone.
create function private.is_due(p_order public.orders)
returns boolean language sql stable set search_path = ''
as $$
  select private.is_on_demand(p_order) or coalesce((p_order.delivery ->> 'selected_date')::timestamptz
    <= now() + private.dispatch_setting('due_before') * interval '1 minute', false)
$$;

-- Whether one courier can bring both in one trip: the same shop, ready together, customers near each other.
create function private.is_pair(p_one public.orders, p_other public.orders)
returns boolean language sql stable set search_path = ''
as $$
  select p_one.id <> p_other.id and p_one.partner_id = p_other.partner_id
    and abs(extract(epoch from coalesce(p_one.ready_at, p_one.confirmed_at, p_one.created_at)
      - coalesce(p_other.ready_at, p_other.confirmed_at, p_other.created_at))) <= private.dispatch_setting('pair_apart') * 60
    and p_one.delivery #>> '{destination,latitude}' is not null
    and coalesce(private.distance_km(
      (p_one.delivery #>> '{destination,latitude}')::double precision, (p_one.delivery #>> '{destination,longitude}')::double precision,
      (p_other.delivery #>> '{destination,latitude}')::double precision, (p_other.delivery #>> '{destination,longitude}')::double precision
    ) <= private.dispatch_setting('pair_km'), false)
$$;

-- The order that this one would join: the courier's only trip, not picked up yet.
create function private.pair_of(p_driver_id text, p_order public.orders)
returns public.orders language sql stable set search_path = ''
as $$
  select o from public.orders o
  where o.driver_id = p_driver_id and o.status = 'CLAIMED' and private.is_due(o) and private.is_pair(o, p_order)
    and not exists (
      select 1 from public.orders x
      where x.driver_id = p_driver_id and x.id <> o.id and x.status in ('CLAIMED', 'IN_TRANSIT') and private.is_due(x))
$$;

-- Room for this order: no trip now, or one that it can join. A claim for later does not count.
create function private.can_carry(p_driver_id text, p_order public.orders)
returns boolean language sql stable set search_path = ''
as $$
  select not exists (
      select 1 from public.orders o
      where o.driver_id = p_driver_id and o.status in ('CLAIMED', 'IN_TRANSIT') and private.is_due(o))
    or (private.pair_of(p_driver_id, p_order)).id is not null
$$;

-- For whom an order may ring.
create function private.suits(p_driver public.drivers, p_order public.orders)
returns boolean language sql stable set search_path = ''
as $$
  select p_driver.status = 'APPROVED'
    and (p_driver.is_backup or (p_driver.on_duty and private.can_carry(p_driver.id, p_order)))
    and not exists (select 1 from public.order_declines x where x.order_id = p_order.id and x.driver_id = p_driver.id)
    and (private.claim_amount(p_order) <= 0 or private.claim_amount(p_order)
      <= (select coalesce(sum(b.amount), 0) from public.balance_entries b where b.driver_id = p_driver.id))
$$;

create function private.is_ringing(p_driver_id text)
returns boolean language sql stable set search_path = ''
as $$
  select exists (select 1 from public.order_offers where driver_id = p_driver_id and not closed and until > now())
$$;

-- Who sees an order and may claim it. While it is offered to one courier, nobody else; an answer that comes a
-- little late still counts. When nothing rings, outside operating hours, it is for everyone.
create function private.can_take(p_driver_id text, p_order public.orders)
returns boolean language sql stable set search_path = ''
as $$
  select p_order.status = 'ACCEPTED' and p_order.fulfillment = 'NEEDS_DRIVER' and p_order.driver_id is null
    and exists (
      select 1 from public.drivers d left join public.order_dispatch q on q.order_id = p_order.id
      where d.id = p_driver_id and d.status = 'APPROVED' and case
        when d.is_backup then coalesce(q.backup_at <= now(), false)
        when not private.is_due(p_order) then true
        else private.can_carry(d.id, p_order) and (q.open_at is not null or not private.in_operating_hours()
          or exists (select 1 from public.order_offers f where f.order_id = p_order.id and f.driver_id = d.id))
      end)
$$;

-- ── Where couriers are ────────────────────────────────────────────────────

create function private.put_position(p_driver_id text, p_latitude double precision, p_longitude double precision)
returns void language sql set search_path = ''
as $$
  insert into public.courier_positions (driver_id, latitude, longitude)
  select d.id, p_latitude, p_longitude from public.drivers d
  where d.id = p_driver_id and d.status = 'APPROVED' and d.on_duty and not d.is_backup
    and (p_latitude, p_longitude) <> (0, 0)
  on conflict (driver_id) do update
    set latitude = excluded.latitude, longitude = excluded.longitude, updated_at = now(), told_at = null
$$;

-- Does nothing off duty: a last position can cross with the switch.
create function public.set_position(p_latitude double precision, p_longitude double precision)
returns void language sql security definer set search_path = ''
as $$ select private.put_position(private.require_uid(), p_latitude, p_longitude) $$;

create function private.forget_position()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  delete from public.courier_positions where driver_id = new.id;
  return null;
end
$$;
create trigger forget_position after update of on_duty, status, is_backup on public.drivers
  for each row when (not new.on_duty or new.status <> 'APPROVED' or new.is_backup)
  execute function private.forget_position();

-- Picked up: at the shop. Delivered: at the customer.
create function private.position_of_step()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_place jsonb := case new.status
    when 'IN_TRANSIT' then (select location from public.partners where id = new.partner_id)
    else new.delivery -> 'destination' end;
begin
  perform private.put_position(new.driver_id, (v_place ->> 'latitude')::double precision, (v_place ->> 'longitude')::double precision);
  return null;
end
$$;
create trigger position_of_step after update of status on public.orders
  for each row when (new.driver_id is not null and new.status is distinct from old.status and new.status in ('IN_TRANSIT', 'DELIVERED'))
  execute function private.position_of_step();

-- ── The steps ─────────────────────────────────────────────────────────────

-- As before, plus when the food is ready. An order for later is ready when its slot starts.
drop function public.accept_order(uuid, text);
create function public.accept_order(p_id uuid, p_fulfillment text default 'NEEDS_DRIVER', p_ready_minutes int default null)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_partner_id uuid;
  v_minutes int;
  v_order public.orders;
begin
  perform private.require_uid();
  v_partner_id := private.my_partner_id();
  v_minutes := coalesce(p_ready_minutes, (select ready_minutes from public.partners where id = v_partner_id));
  update public.orders
  set status = 'ACCEPTED', fulfillment = p_fulfillment, confirmed_at = now(), last_update = now(),
      ready_at = greatest(now() + v_minutes * interval '1 minute', (delivery ->> 'selected_date')::timestamptz)
  where id = p_id and status = 'PLACED' and partner_id = v_partner_id
  returning * into v_order;
  v_order := private.order_or_raise(v_order);
  update public.partners set ready_minutes = v_minutes where id = v_partner_id and ready_minutes <> v_minutes;
  return v_order;
end
$$;

-- As before, but only for who may take it. The lock makes two claims by one courier wait for each other, so they
-- cannot both be the second order of a trip.
create or replace function public.claim_order(p_id uuid)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
begin
  perform 1 from public.drivers where id = v_uid for no key update;
  update public.orders o
  set status = 'CLAIMED', driver_id = d.id, driver_name = d.name, driver_phone = d.phone,
      claimed_at = now(), last_update = now()
  from public.drivers d
  where d.id = v_uid and d.status = 'APPROVED'
    and o.id = p_id and o.status = 'ACCEPTED' and o.fulfillment = 'NEEDS_DRIVER' and o.driver_id is null
    and private.can_take(v_uid, o)
  returning o.* into v_order;
  v_order := private.order_or_raise(v_order);
  update public.drivers set missed_offers = 0 where id = v_uid and missed_offers > 0;
  return v_order;
end
$$;

-- As before, and the next courier's turn comes at once.
create or replace function public.decline_order(p_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
begin
  update public.drivers set missed_offers = 0 where id = v_uid and missed_offers > 0;
  insert into public.order_declines (order_id, driver_id)
  select o.id, d.id from public.orders o, public.drivers d
  where o.id = p_id and o.status = 'ACCEPTED' and d.id = v_uid and d.status = 'APPROVED'
  on conflict do nothing;
  update public.order_offers set closed = true where order_id = p_id and driver_id = v_uid;
end
$$;

-- As before, and the count of missed offers starts again.
create or replace function public.set_on_duty(p_on boolean)
returns public.drivers
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_driver public.drivers;
begin
  update public.drivers set on_duty = p_on, missed_offers = 0
  where id = v_uid and (status = 'APPROVED' or not p_on) returning * into v_driver;
  if not found then
    raise exception 'driver_not_found';
  end if;
  return v_driver;
end
$$;

-- As before, but a courier who waits for the food keeps the order: the 20 minutes start when it is ready.
create or replace function private.release_stale_claims()
returns void language sql set search_path = ''
as $$
  update public.orders
  set status = 'ACCEPTED', driver_id = null, driver_name = '', driver_phone = '',
      claimed_at = null, last_update = now()
  where status = 'CLAIMED'
    and greatest(claimed_at, ready_at, (delivery ->> 'selected_date')::timestamptz) < now() - interval '20 minutes'
$$;

-- Only the notice for an order that is for later. private.dispatch_orders() rings for one that is due.
create or replace function private.ask_couriers(p_order public.orders)
returns void language plpgsql set search_path = ''
as $$
declare
  v_payload jsonb := jsonb_build_object('order_id', p_order.id, 'type', 'order_pool');
begin
  if private.is_due(p_order) then
    return;
  end if;
  delete from public.notifications n using public.drivers d where n.user_id = d.id and n.payload = v_payload;
  insert into public.notifications (user_id, app, type, title, body, payload)
  select id, 'partner', 'order_update', 'Pesanan baru', 'Ada pesanan terjadwal yang butuh kurir.', v_payload
  from public.drivers where status = 'APPROVED' and not is_backup;
end
$$;

-- As before, plus when the food is ready, whether it is due, and the order it would join.
drop function public.courier_pool();
create function public.courier_pool()
returns table (id uuid, number int, partner_name text, partner_location jsonb, distance double precision,
  products jsonb, weight double precision, total numeric, delivery_fee numeric, amount numeric,
  selected_time jsonb, selected_date timestamptz, ready_at timestamptz, due boolean, joins int)
language sql stable security definer set search_path = ''
as $$
  select o.id, o.number, o.partner_name, case when p.location ->> 'place' is not null then p.location end,
    (o.delivery ->> 'distance')::double precision,
    -- Only what there is to carry.
    (select jsonb_agg(jsonb_build_object('product', jsonb_build_object('name', line #>> '{product,name}'),
      'quantity', line -> 'quantity') order by n)
    from jsonb_array_elements(o.products) with ordinality lines (line, n)),
    (o.delivery ->> 'weight')::double precision, o.total_amount, o.delivery_fee, private.claim_amount(o),
    o.delivery -> 'selected_time', (o.delivery ->> 'selected_date')::timestamptz,
    o.ready_at, private.is_due(o), (private.pair_of(private.uid(), o)).number
  from public.orders o left join public.partners p on p.id = o.partner_id
  where o.status = 'ACCEPTED' and o.fulfillment = 'NEEDS_DRIVER' and o.driver_id is null
    and private.can_take(private.uid(), o)
  order by (o.delivery ->> 'selected_date')::timestamptz, o.created_at
$$;

-- ── The dispatcher ────────────────────────────────────────────────────────

create function private.end_dispatch()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  delete from public.order_dispatch where order_id = new.id;
  delete from public.order_offers where order_id = new.id;
  return null;
end
$$;
create trigger end_dispatch after update of status on public.orders
  for each row when (old.status = 'ACCEPTED' and new.status <> 'ACCEPTED')
  execute function private.end_dispatch();

create function private.offer_order(p_order public.orders, p_driver_id text, p_ranked boolean)
returns void language plpgsql set search_path = ''
as $$
declare
  -- For everyone it rings as long as at a shop.
  v_seconds int := case when p_ranked then private.dispatch_setting('ring_seconds') else 45 end;
begin
  insert into public.order_offers (order_id, driver_id, ranked, until)
  values (p_order.id, p_driver_id, p_ranked, now() + v_seconds * interval '1 second')
  on conflict (order_id, driver_id) do update
    set ranked = excluded.ranked, offered_at = now(), until = excluded.until, closed = false;
  delete from public.notifications
  where user_id = p_driver_id and payload ->> 'order_id' = p_order.id::text and payload ->> 'type' = 'order_alarm';
  insert into public.notifications (user_id, app, type, title, body, payload)
  values (p_driver_id, 'partner', 'order_update', 'Pesanan perlu kurir',
    p_order.partner_name || ' · Ongkir Rp ' || replace(to_char(p_order.delivery_fee, 'FM999,999,999,999'), ',', '.'),
    jsonb_build_object('order_id', p_order.id, 'type', 'order_alarm', 'seconds', v_seconds::text));
end
$$;

-- Asks Google how long each courier takes to the shop. The answer is there on the next run.
-- Null without a key: then the straight line has to do.
create function private.ask_travel_times(p_drivers text[], p_shop jsonb)
returns bigint language plpgsql set search_path = ''
as $$
declare
  v_key text := (select decrypted_secret from vault.decrypted_secrets where name = 'routes_key');
begin
  if v_key is null then
    return null;
  end if;
  return net.http_post('https://routes.googleapis.com/distanceMatrix/v2:computeRouteMatrix',
    jsonb_build_object(
      'origins', (
        select jsonb_agg(jsonb_build_object('waypoint', jsonb_build_object('location', jsonb_build_object('latLng',
          jsonb_build_object('latitude', c.latitude, 'longitude', c.longitude)))) order by n)
        from unnest(p_drivers) with ordinality s (id, n) join public.courier_positions c on c.driver_id = s.id),
      'destinations', jsonb_build_array(jsonb_build_object('waypoint', jsonb_build_object('location', jsonb_build_object('latLng',
        jsonb_build_object('latitude', p_shop -> 'latitude', 'longitude', p_shop -> 'longitude'))))),
      'travelMode', 'DRIVE', 'routingPreference', 'TRAFFIC_UNAWARE'),
    headers => jsonb_build_object('Content-Type', 'application/json', 'X-Goog-Api-Key', v_key,
      'X-Goog-FieldMask', 'originIndex,condition,duration'));
end
$$;

-- What Google answered: minutes by place in the shortlist, from 0. Nothing if it is not usable.
create function private.travel_times(p_request_id bigint)
returns table (place int, minutes double precision) language sql stable set search_path = ''
as $$
  select coalesce((e ->> 'originIndex')::int, 0), rtrim(e ->> 'duration', 's')::double precision / 60
  from net._http_response r,
    jsonb_array_elements(case when pg_input_is_valid(r.content, 'jsonb') and jsonb_typeof(r.content::jsonb) = 'array'
      then r.content::jsonb else '[]' end) e
  where r.id = p_request_id and r.status_code = 200
    and e ->> 'condition' = 'ROUTE_EXISTS' and e ->> 'duration' ~ '^\d+(\.\d+)?s$'
$$;

-- One order's next step.
create function private.dispatch_order(p_order public.orders)
returns void language plpgsql set search_path = ''
as $$
declare
  v_row public.order_dispatch;
  v_shop jsonb := (select location from public.partners where id = p_order.partner_id);
  v_lat double precision := (v_shop ->> 'latitude')::double precision;
  v_lng double precision := (v_shop ->> 'longitude')::double precision;
  v_near double precision[];
  v_driver_id text;
begin
  select * into v_row from public.order_dispatch where order_id = p_order.id;

  -- 1. Who is near. An order that could join the one before it waits a moment for that one's courier.
  if v_row.ranked is null and v_row.shortlist is null and v_row.open_at is null then
    if v_row.created_at > now() - private.dispatch_setting('pair_wait_seconds') * interval '1 second' and exists (
      select 1 from public.order_dispatch q join public.orders o on o.id = q.order_id
      where q.open_at is null and private.is_pair(o, p_order)
        and (q.created_at, o.confirmed_at, o.id) < (v_row.created_at, p_order.confirmed_at, p_order.id)
    ) then
      return;
    end if;
    select array_agg(id order by joins desc, km), array_agg(km order by joins desc, km) into v_row.shortlist, v_near
    from (
      select d.id, x.km, x.joins
      from public.drivers d join public.courier_positions c on c.driver_id = d.id
      cross join lateral (select private.distance_km(v_lat, v_lng, c.latitude, c.longitude) as km,
        (private.pair_of(d.id, p_order)).id is not null as joins) x
      where not d.is_backup and private.suits(d, p_order)
        and c.updated_at > now() - private.dispatch_setting('position_age') * interval '1 minute'
        and coalesce(v_lat, 0) <> 0 -- the shop is on the map (ADR-0010)
        and x.km <= private.dispatch_setting('radius_km')
      order by x.joins desc, x.km limit private.dispatch_setting('tries')::int
    ) nearest;
    v_row.shortlist := coalesce(v_row.shortlist, '{}');
    -- Not worth asking when there is no choice, or the nearest is clearly nearest.
    if cardinality(v_near) > 1 and v_near[1] * 2 > v_near[2] then
      v_row.request_id := private.ask_travel_times(v_row.shortlist, v_shop);
      v_row.requested_at := now();
    end if;
    update public.order_dispatch
    set shortlist = v_row.shortlist, request_id = v_row.request_id, requested_at = v_row.requested_at
    where order_id = p_order.id;
  end if;

  -- 2. In which order. The score is in minutes: until the pickup, plus half of the ride there, which nobody pays for.
  if v_row.ranked is null and v_row.open_at is null then
    if v_row.request_id is not null and v_row.requested_at > now() - interval '10 seconds'
       and not exists (select 1 from net._http_response where id = v_row.request_id) then
      return;
    end if;
    select coalesce(array_agg(id order by score, km), '{}') into v_row.ranked
    from (
      select s.id, x.km, greatest(t.ride, extract(epoch from p_order.ready_at - now()) / 60)
        + case when (private.pair_of(s.id, p_order)).id is not null then -private.dispatch_setting('pair_bonus')
          else t.ride / 2 - least(3, coalesce((
            select extract(epoch from now() - max(o.delivered_at)) / 600 from public.orders o where o.driver_id = s.id), 3))
          end as score
      from unnest(v_row.shortlist) with ordinality s (id, n)
      join public.courier_positions c on c.driver_id = s.id
      cross join lateral (select private.distance_km(v_lat, v_lng, c.latitude, c.longitude) as km) x
      left join private.travel_times(v_row.request_id) g on g.place = s.n - 1
      cross join lateral (select coalesce(g.minutes,
        x.km * private.dispatch_setting('road_factor') / private.dispatch_setting('km_per_hour') * 60) as ride) t
    ) scored;
    update public.order_dispatch set ranked = v_row.ranked where order_id = p_order.id;
  end if;

  -- 3. One by one.
  if v_row.open_at is null then
    if exists (select 1 from public.order_offers where order_id = p_order.id and not closed and until > now()) then
      return;
    end if;
    select d.id into v_driver_id
    from unnest(v_row.ranked) with ordinality r (id, n) join public.drivers d on d.id = r.id
    where private.suits(d, p_order)
      and not exists (select 1 from public.order_offers f where f.order_id = p_order.id and f.driver_id = d.id)
    order by private.is_ringing(d.id), r.n limit 1;
    if found then
      if not private.is_ringing(v_driver_id) then -- or wait for the one who is left
        perform private.offer_order(p_order, v_driver_id, true);
      end if;
      return;
    end if;
    v_row.open_at := now();
    v_row.backup_at := now() + private.dispatch_setting('backup_after') * interval '1 minute';
    update public.order_dispatch set open_at = v_row.open_at, backup_at = v_row.backup_at where order_id = p_order.id;
  end if;

  -- 4. Everyone, and Mapalus' own once it is their turn, or when there is nobody else.
  if v_row.backup_at > now()
     and not exists (select 1 from public.drivers d where not d.is_backup and private.suits(d, p_order)) then
    v_row.backup_at := now();
    update public.order_dispatch set backup_at = now() where order_id = p_order.id;
  end if;
  for v_driver_id in
    select d.id from public.drivers d
    where (not d.is_backup or v_row.backup_at <= now()) and private.suits(d, p_order) and not private.is_ringing(d.id)
      and not exists (
        select 1 from public.order_offers f
        where f.order_id = p_order.id and f.driver_id = d.id and f.offered_at > now() - interval '3 minutes')
  loop
    perform private.offer_order(p_order, v_driver_id, false);
  end loop;
end
$$;

-- Every few seconds, and the only place that offers an order, so that nothing has to wait for a lock.
create function private.dispatch_orders()
returns void language plpgsql set search_path = ''
as $$
declare
  v_order public.orders;
  v_misses int := private.dispatch_setting('misses');
begin
  -- Offers nobody answered. A courier who misses some in a row is not there: off duty, or each order loses time.
  with missed as (
    select f.driver_id from public.order_offers f where f.ranked and not f.closed and f.until <= now()
  ), counted as (
    update public.drivers d
    set on_duty = d.on_duty and d.missed_offers + 1 < v_misses,
        missed_offers = case when d.missed_offers + 1 < v_misses then d.missed_offers + 1 else 0 end
    where d.id in (select driver_id from missed)
    returning d.id, d.on_duty
  )
  insert into public.notifications (user_id, app, type, title, body, payload)
  select id, 'partner', 'order_update', 'Kamu tidak lagi menerima pesanan',
    v_misses || ' pesanan tidak dijawab. Aktifkan lagi saat kamu siap.', '{"type": "duty_off"}'
  from counted where not on_duty;
  update public.order_offers set closed = true where not closed and until <= now();

  if not private.in_operating_hours() then
    return;
  end if;

  -- Phones that went quiet: Android can stop the app.
  with quiet as (
    update public.courier_positions set told_at = now()
    where told_at is null and updated_at <= now() - private.dispatch_setting('position_age') * interval '1 minute'
    returning driver_id
  )
  insert into public.notifications (user_id, app, type, title, body, payload)
  select driver_id, 'partner', 'order_update', 'Buka Mapalus Partner',
    'Posisimu tidak terbaca, jadi pesanan terdekat tidak ditawarkan ke kamu dulu.', '{"type": "position_lost"}'
  from quiet;

  insert into public.order_dispatch (order_id)
  select o.id from public.orders o
  where o.status = 'ACCEPTED' and o.fulfillment = 'NEEDS_DRIVER' and o.driver_id is null and private.is_due(o)
  on conflict do nothing;

  for v_order in
    select o.* from public.order_dispatch q join public.orders o on o.id = q.order_id
    where o.status = 'ACCEPTED' order by q.created_at, o.confirmed_at, o.id
  loop
    begin
      perform private.dispatch_order(v_order);
    exception when others then
      raise warning 'order % is for everyone now: %', v_order.id, sqlerrm; -- better than for nobody
      update public.order_dispatch set open_at = coalesce(open_at, now()), backup_at = coalesce(backup_at, now())
      where order_id = v_order.id;
    end;
  end loop;

  -- What a courier may see has changed.
  if exists (select 1 from public.order_offers where offered_at = now())
     or exists (select 1 from public.order_dispatch where now() in (open_at, backup_at)) then
    perform realtime.send('{}'::jsonb, 'changed', 'kurir-pool', true);
  end if;
end
$$;

select cron.unschedule('ring-couriers');
drop function private.ring_couriers();
select cron.schedule('dispatch-orders', '5 seconds', 'select private.dispatch_orders()');
-- Every run leaves a line in the log.
select cron.schedule('trim-job-log', '30 3 * * *',
  $$delete from cron.job_run_details where start_time < now() - interval '3 days'$$);

revoke execute on function
  public.accept_order(uuid, text, int), public.courier_pool(), public.set_position(double precision, double precision),
  private.dispatch_setting(text), private.is_due(public.orders), private.is_pair(public.orders, public.orders),
  private.pair_of(text, public.orders), private.can_carry(text, public.orders), private.suits(public.drivers, public.orders),
  private.is_ringing(text), private.can_take(text, public.orders),
  private.put_position(text, double precision, double precision), private.forget_position(), private.position_of_step(),
  private.end_dispatch(), private.offer_order(public.orders, text, boolean), private.ask_travel_times(text[], jsonb),
  private.travel_times(bigint), private.dispatch_order(public.orders), private.dispatch_orders()
  from public, anon, authenticated;
grant execute on function
  public.accept_order(uuid, text, int), public.courier_pool(), public.set_position(double precision, double precision)
  to authenticated;
