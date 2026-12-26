-- The customer gives stars to what they ordered, not to the shop as a whole. A product shows the average
-- of its stars and a shop the average of all stars its products ever got, so deleting a badly rated
-- product does not lift the shop.

-- Not in the column grants, so a merchant cannot set it.
alter table public.products add column rating numeric(3, 2) not null default 0; -- 0 = not rated yet

drop function public.rate_order(uuid, numeric, numeric, text[], text);

-- Rating is the consumer's confirm-receipt (ADR-0005). Stays open after the 24-hour auto-finish.
create function public.rate_order(
  p_id uuid,
  p_product_rates jsonb, -- {"<product id>": 1 to 5}, at least one product of this order
  p_driver_rate numeric default 0, -- 0 = not rated
  p_tags text[] default '{}',
  p_message text default ''
)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
begin
  if jsonb_typeof(p_product_rates) is distinct from 'object' or p_product_rates = '{}'
     or p_driver_rate is null or not (p_driver_rate = 0 or p_driver_rate between 1 and 5) then
    raise exception 'rate_invalid';
  end if;
  if exists (
    select 1 from jsonb_each(p_product_rates)
    where case when jsonb_typeof(value) = 'number' then value::numeric not between 1 and 5 else true end
  ) then
    raise exception 'rate_invalid';
  end if;

  update public.orders
  set status = 'FINISHED', finished_at = coalesce(finished_at, now()), last_update = now(),
      rating = jsonb_build_object(
        'id', id, 'order_id', id, 'user_id', v_uid, 'partner_id', partner_id,
        'driver_id', coalesce(driver_id, ''),
        'rate', (select round(avg(value::numeric), 2) from jsonb_each_text(p_product_rates)),
        'product_rates', p_product_rates,
        'driver_rate', case when driver_id is null then 0 else p_driver_rate end,
        'tags', to_jsonb(coalesce(p_tags, '{}')), 'message', coalesce(p_message, ''),
        'created_at', now())
  where id = p_id and consumer_id = v_uid and rating is null and status in ('DELIVERED', 'FINISHED')
  returning * into v_order;
  v_order := private.order_or_raise(v_order);

  -- Only what was in this order, or one order could rate any product.
  if exists (
    select 1 from jsonb_object_keys(p_product_rates) as product_id
    where not jsonb_path_query_array(v_order.products, '$[*].product.id') ? product_id
  ) then
    raise exception 'rate_invalid';
  end if;

  -- ponytail: averages every rated order each time; keep a running sum if a shop reaches many thousands.
  -- Lock the shop first, so two ratings at once are both counted. Then its products in id order, like
  -- take_stock, so the two cannot block each other.
  perform 1 from public.partners where id = v_order.partner_id for update;
  perform 1 from public.products
  where partner_id = v_order.partner_id and p_product_rates ? id::text order by id for update;

  update public.products p set rating = given.average
  from (
    select stars.key, round(avg(stars.value::numeric), 2) as average
    from public.orders o, jsonb_each_text(o.rating -> 'product_rates') as stars
    where o.partner_id = v_order.partner_id and p_product_rates ? stars.key
    group by stars.key
  ) given
  where p.partner_id = v_order.partner_id and p.id::text = given.key;

  update public.partners set rating = (
    select round(avg(stars.value::numeric), 2)
    from public.orders o, jsonb_each_text(o.rating -> 'product_rates') as stars
    where o.partner_id = v_order.partner_id
  ) where id = v_order.partner_id;

  if v_order.driver_id is not null and p_driver_rate > 0 then
    perform 1 from public.drivers where id = v_order.driver_id for update;
    update public.drivers set rating = (
      select round(avg((rating ->> 'driver_rate')::numeric), 2) from public.orders
      where driver_id = v_order.driver_id and (rating ->> 'driver_rate')::numeric > 0
    ) where id = v_order.driver_id;
  end if;

  return v_order;
end
$$;

revoke execute on function public.rate_order(uuid, jsonb, numeric, text[], text) from public, anon, authenticated;
grant execute on function public.rate_order(uuid, jsonb, numeric, text[], text) to authenticated;
