-- A customer can take back their own order until the merchant accepts it.
create function public.cancel_my_order(p_id uuid)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
begin
  update public.orders
  set status = 'CANCELED', cancel_reason = 'Dibatalkan oleh pemesan', last_update = now()
  where id = p_id and status = 'PLACED' and consumer_id = v_uid
  returning * into v_order;
  perform private.order_or_raise(v_order);
  perform private.notify_partner(v_order, 'Pesanan dibatalkan', 'Dibatalkan oleh pemesan.', 'order_status');
  return v_order;
end
$$;

revoke execute on function public.cancel_my_order(uuid) from public, anon, authenticated;
grant execute on function public.cancel_my_order(uuid) to authenticated;

-- As before, but nobody is told about a step they took themselves. Timers have no uid, so they still tell.
create or replace function private.notify_consumer(p_order public.orders, p_title text, p_body text, p_kind text)
returns void language sql set search_path = ''
as $$
  insert into public.notifications (user_id, app, type, title, body, payload)
  select p_order.consumer_id, 'consumer', 'order_update', p_title, p_body,
         jsonb_build_object('order_id', p_order.id, 'type', p_kind)
  where p_order.consumer_id is not null and p_order.consumer_id is distinct from private.uid()
$$;
