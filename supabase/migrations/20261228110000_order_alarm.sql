-- "Antar sekarang" orders ring like an alarm at couriers on duty; the others wait in the queue. ADR-0017.

alter table public.drivers add column on_duty boolean not null default false;

-- Who does not want an order. They can still take it from the pool, but it does not ring for them again.
create table public.order_declines (
  order_id uuid not null references public.orders on delete cascade,
  driver_id text not null references public.drivers on delete cascade,
  primary key (order_id, driver_id)
);
alter table public.order_declines enable row level security;
revoke all on public.order_declines from public, anon, authenticated;
grant all on public.order_declines to service_role;

create function public.set_on_duty(p_on boolean)
returns public.drivers
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_driver public.drivers;
begin
  update public.drivers set on_duty = p_on
  where id = v_uid and (status = 'APPROVED' or not p_on) returning * into v_driver;
  if not found then
    raise exception 'driver_not_found';
  end if;
  return v_driver;
end
$$;

create function public.decline_order(p_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
begin
  insert into public.order_declines (order_id, driver_id)
  select o.id, d.id from public.orders o, public.drivers d
  where o.id = p_id and o.status = 'ACCEPTED' and d.id = v_uid and d.status = 'APPROVED'
  on conflict do nothing;
end
$$;

-- Lepas, or left idle until the timer took it back: do not ring the same courier for it at once.
create function private.decline_released_order()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.order_declines (order_id, driver_id) values (old.id, old.driver_id) on conflict do nothing;
  return new;
end
$$;
create trigger decline_released_order before update of status on public.orders
  for each row when (old.status = 'CLAIMED' and new.status = 'ACCEPTED' and old.driver_id is not null)
  execute function private.decline_released_order();

create function private.is_on_demand(p_order public.orders)
returns boolean language sql immutable set search_path = ''
as $$ select coalesce(p_order.delivery #>> '{selected_time,name}', '') = 'NOW' $$;

-- What claiming an order takes from the balance. The rule itself is in private.move_balance().
create function private.claim_amount(p_order public.orders)
returns numeric language sql stable set search_path = ''
as $$ select case when private.balance_active() then p_order.total_amount - p_order.delivery_fee else 0 end $$;

-- As before for a later slot. "Antar sekarang" rings for a free courier on duty who can take it: one
-- order at a time (it rings for 45 seconds), and each order at most every 3 minutes.
create or replace function private.ask_couriers(p_order public.orders)
returns void language plpgsql set search_path = ''
as $$
declare
  v_type text := case when private.is_on_demand(p_order) then 'order_alarm' else 'order_pool' end;
  v_payload jsonb := jsonb_build_object('order_id', p_order.id, 'type', v_type);
  v_amount numeric := private.claim_amount(p_order);
begin
  if v_type = 'order_pool' then
    delete from public.notifications n using public.drivers d where n.user_id = d.id and n.payload = v_payload;
    insert into public.notifications (user_id, app, type, title, body, payload)
    select id, 'partner', 'order_update', 'Pesanan baru', 'Ada pesanan terjadwal yang butuh kurir.', v_payload
    from public.drivers where status = 'APPROVED';
    return;
  end if;

  -- What is left was rung just now. The seconds leave room for a timer that starts a little early.
  delete from public.notifications n using public.drivers d
  where n.user_id = d.id and n.payload = v_payload and n.created_at <= now() - interval '170 seconds';
  insert into public.notifications (user_id, app, type, title, body, payload)
  select d.id, 'partner', 'order_update', 'Pesanan antar sekarang',
         p_order.partner_name || ' · Ongkir Rp '
           || replace(to_char(p_order.delivery_fee, 'FM999,999,999,999'), ',', '.'),
         v_payload
  from public.drivers d
  where d.status = 'APPROVED' and d.on_duty
    and not exists (select 1 from public.orders o where o.driver_id = d.id and o.status in ('CLAIMED', 'IN_TRANSIT'))
    and not exists (select 1 from public.order_declines x where x.order_id = p_order.id and x.driver_id = d.id)
    and not exists (
      select 1 from public.notifications n
      where n.user_id = d.id and n.payload ->> 'type' = 'order_alarm'
        and (n.payload = v_payload or n.created_at > now() - interval '50 seconds'))
    and (v_amount <= 0
      or v_amount <= (select coalesce(sum(b.amount), 0) from public.balance_entries b where b.driver_id = d.id));
end
$$;

create function private.in_operating_hours()
returns boolean language sql stable set search_path = ''
as $$
  select (now() at time zone 'Asia/Makassar')::time
    between coalesce(h ->> 'open', '08:00')::time and coalesce(h ->> 'close', '19:00')::time
  from (select (select value -> 'operating_hours' from public.app_config where key = 'delivery_time') h) config
$$;

-- Every minute, so a courier who comes on duty or finishes a trip hears of a waiting order soon.
-- private.ask_couriers() decides whose turn it is. private.ask_couriers_again() still tells the merchant.
create function private.ring_couriers()
returns void language plpgsql set search_path = ''
as $$
declare
  v_order public.orders;
begin
  if not private.in_operating_hours() then
    return;
  end if;
  for v_order in
    select * from public.orders o
    where o.status = 'ACCEPTED' and o.fulfillment = 'NEEDS_DRIVER' and o.driver_id is null and private.is_on_demand(o)
    order by o.created_at
  loop
    perform private.ask_couriers(v_order);
  end loop;
end
$$;
select cron.schedule('ring-couriers', '* * * * *', 'select private.ring_couriers()');

-- As before, plus what a courier needs to decide: where the shop is, how far to bring it and when, what
-- there is to carry, and what to collect.
-- Still nothing about the customer. The soonest first.
drop function public.courier_pool();
create function public.courier_pool()
returns table (id uuid, number int, partner_name text, partner_location jsonb, distance double precision,
  products jsonb, weight double precision, total numeric, delivery_fee numeric, amount numeric,
  selected_time jsonb, selected_date timestamptz)
language sql stable security definer set search_path = ''
as $$
  select o.id, o.number, o.partner_name, case when p.location ->> 'place' is not null then p.location end,
    (o.delivery ->> 'distance')::double precision,
    -- Only what there is to carry.
    (select jsonb_agg(jsonb_build_object('product', jsonb_build_object('name', line #>> '{product,name}'),
      'quantity', line -> 'quantity') order by n)
    from jsonb_array_elements(o.products) with ordinality lines (line, n)),
    (o.delivery ->> 'weight')::double precision, o.total_amount, o.delivery_fee, private.claim_amount(o),
    o.delivery -> 'selected_time', (o.delivery ->> 'selected_date')::timestamptz
  from public.orders o left join public.partners p on p.id = o.partner_id
  where o.status = 'ACCEPTED' and o.fulfillment = 'NEEDS_DRIVER' and o.driver_id is null
    and (select private.is_approved_driver())
  order by (o.delivery ->> 'selected_date')::timestamptz, o.created_at
$$;

revoke execute on function
  public.courier_pool(), public.set_on_duty(boolean), public.decline_order(uuid),
  private.decline_released_order(), private.is_on_demand(public.orders), private.claim_amount(public.orders),
  private.in_operating_hours(), private.ring_couriers()
  from public, anon, authenticated;
grant execute on function public.courier_pool(), public.set_on_duty(boolean), public.decline_order(uuid) to authenticated;
