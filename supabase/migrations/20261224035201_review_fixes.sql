-- Fixes from the review of the move to Supabase. Every function keeps its signature, so its grants stay.

-- An approved courier could change the details the admin had checked. No screen edits them.
revoke update (name, phone, image, vehicle, plate) on public.drivers from authenticated;
drop policy "edit own courier record" on public.drivers;

-- The 20 minutes start at the claim or at the delivery slot, whichever is later, so a courier can hold
-- tomorrow's order.
create or replace function private.release_stale_claims()
returns void language sql set search_path = ''
as $$
  update public.orders
  set status = 'ACCEPTED', driver_id = null, driver_name = '', driver_phone = '',
      claimed_at = null, last_update = now()
  where status = 'CLAIMED'
    and greatest(claimed_at, (delivery ->> 'selected_date')::timestamptz) < now() - interval '20 minutes'
$$;

-- An order no courier takes within 3 hours is canceled. The 3 hours start when the merchant accepted or
-- at the delivery slot, whichever is later. A courier who claims and releases does not restart them.
create or replace function private.cancel_unclaimed_orders()
returns void language plpgsql set search_path = ''
as $$
declare
  v_order public.orders;
begin
  for v_order in
    update public.orders
    set status = 'CANCELED', cancel_reason = 'Belum ada kurir yang tersedia', last_update = now()
    where status = 'ACCEPTED' and fulfillment = 'NEEDS_DRIVER' and driver_id is null
      and greatest(confirmed_at, (delivery ->> 'selected_date')::timestamptz) < now() - interval '3 hours'
    returning *
  loop
    perform private.notify_partner(v_order, 'Pesanan dibatalkan',
      'Dibatalkan otomatis karena belum ada kurir yang tersedia.', 'order_status');
  end loop;
end
$$;

-- As before, but first cancels the person's own orders that no merchant has answered. Nobody else can
-- end those, so a shop that never replies would keep the account from being deleted.
create or replace function public.delete_my_account()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_partner_id uuid;
  v_order public.orders;
begin
  -- The lock makes an order being placed right now finish first, so the steps below see it.
  select partner_id into v_partner_id from public.profiles where id = v_uid for update;

  for v_order in
    update public.orders
    set status = 'CANCELED', cancel_reason = 'Pemesan menghapus akunnya', last_update = now()
    where consumer_id = v_uid and status = 'PLACED'
    returning *
  loop
    perform private.notify_partner(v_order, 'Pesanan dibatalkan', 'Pemesan menghapus akunnya.', 'order_status');
  end loop;

  -- Raising also undoes the cancellations above.
  if exists (
    select 1 from public.orders
    where status in ('PLACED', 'ACCEPTED', 'CLAIMED', 'IN_TRANSIT', 'DELIVERED')
      and (consumer_id = v_uid or driver_id = v_uid or partner_id = v_partner_id)
  ) then
    raise exception 'active_order';
  end if;

  update public.orders set
    order_by = '{"id": "", "name": "", "phone": ""}',
    note = '',
    delivery = jsonb_set(delivery, '{destination}', '{"latitude": 0, "longitude": 0, "place": "", "detail": ""}'),
    rating = case when rating is not null then jsonb_set(rating, '{user_id}', '""') end
  where consumer_id = v_uid;

  update public.orders set
    driver_name = '', driver_phone = '',
    rating = case when rating is not null then jsonb_set(rating, '{driver_id}', '""') end
  where driver_id = v_uid;

  -- Cascades to the courier record, addresses, notifications and devices.
  delete from public.profiles where id = v_uid;

  -- A shop nobody can run must stop taking orders.
  update public.partners set is_active = false
  where id = v_partner_id
    and not exists (select 1 from public.profiles where partner_id = v_partner_id);
end
$$;
