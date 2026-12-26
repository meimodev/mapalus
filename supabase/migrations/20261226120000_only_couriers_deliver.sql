-- Only couriers deliver (ADR-0013). A shop accepts an order and a courier takes it from there.

-- Orders still open now go by courier. Finished self-deliveries keep saying what they were.
update public.orders set fulfillment = 'NEEDS_DRIVER'
where fulfillment = 'SELF_DELIVER' and status in ('PLACED', 'ACCEPTED');

alter table public.orders alter column fulfillment set default 'NEEDS_DRIVER';
alter table public.orders add constraint only_couriers_deliver
  check (fulfillment = 'NEEDS_DRIVER' or status in ('DELIVERED', 'FINISHED', 'REJECTED', 'CANCELED'));

-- As before, but asks for a courier unless told otherwise, and the constraint refuses anything else.
create or replace function public.accept_order(p_id uuid, p_fulfillment text default 'NEEDS_DRIVER')
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_uid();
  update public.orders
  set status = 'ACCEPTED', fulfillment = p_fulfillment, confirmed_at = now(), last_update = now()
  where id = p_id and status = 'PLACED' and partner_id = private.my_partner_id()
  returning * into v_order;
  return private.order_or_raise(v_order);
end
$$;

-- As before, without the shop.
create or replace function public.mark_delivered(p_id uuid)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
begin
  update public.orders
  set status = 'DELIVERED', delivered_at = now(), last_update = now()
  where id = p_id and status = 'IN_TRANSIT' and driver_id = v_uid
  returning * into v_order;
  return private.order_or_raise(v_order);
end
$$;
