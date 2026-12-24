-- Couriers see the customer's name, phone and address only while an order is theirs.

alter policy "parties to the order, admin, and couriers for the pool" on public.orders
  using (
    consumer_id = (select private.uid())
    or partner_id = (select private.my_partner_id())
    or driver_id = (select private.uid())
    or (select private.is_admin())
  );
alter policy "parties to the order, admin, and couriers for the pool" on public.orders
  rename to "parties to the order, and admin";

-- What the pool card shows, and no more. Empty for anyone but an approved courier.
create function public.courier_pool()
returns table (id uuid, partner_name text, delivery_fee numeric)
language sql stable security definer set search_path = ''
as $$
  select o.id, o.partner_name, o.delivery_fee
  from public.orders o
  where o.status = 'ACCEPTED' and o.fulfillment = 'NEEDS_DRIVER' and o.driver_id is null
    and (select private.is_approved_driver())
  order by o.created_at desc
$$;

-- As before, but returns nothing: the order is in the pool again.
drop function public.release_order(uuid);
create function public.release_order(p_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
begin
  update public.orders
  set status = 'ACCEPTED', driver_id = null, driver_name = '', driver_phone = '',
      claimed_at = null, last_update = now()
  where id = p_id and status = 'CLAIMED' and driver_id = v_uid;
  if not found then
    raise exception 'order_not_available';
  end if;
end
$$;

revoke execute on function public.courier_pool(), public.release_order(uuid) from public, anon, authenticated;
grant execute on function public.courier_pool(), public.release_order(uuid) to authenticated;
