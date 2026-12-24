-- What happens after an order changes: saved notifications, courier pings, and the two timers.
-- Plan: docs/SUPABASE_MIGRATION_PLAN.md §7 and §8. Sending the push itself is Phase 4.

create function private.notify_partner(p_order public.orders, p_title text, p_body text, p_kind text)
returns void language sql set search_path = ''
as $$
  insert into public.notifications (user_id, app, type, title, body, payload)
  select id, 'partner', 'order_update', p_title, p_body,
         jsonb_build_object('order_id', p_order.id, 'type', p_kind)
  from public.profiles where partner_id = p_order.partner_id
$$;

create function private.notify_consumer(p_order public.orders, p_title text, p_body text, p_kind text)
returns void language sql set search_path = ''
as $$
  insert into public.notifications (user_id, app, type, title, body, payload)
  select p_order.consumer_id, 'consumer', 'order_update', p_title, p_body,
         jsonb_build_object('order_id', p_order.id, 'type', p_kind)
  where p_order.consumer_id is not null
$$;

-- One row per approved courier: fine into the low hundreds. Replaces the courier's earlier
-- notice for the same order, so asking again does not fill their list.
create function private.ask_couriers(p_order public.orders)
returns void language sql set search_path = ''
as $$
  delete from public.notifications n using public.drivers d
  where n.user_id = d.id and n.payload = jsonb_build_object('order_id', p_order.id, 'type', 'order_pool');
  insert into public.notifications (user_id, app, type, title, body, payload)
  select id, 'partner', 'order_update', 'Pesanan baru', 'Ada pesanan yang butuh kurir.',
         jsonb_build_object('order_id', p_order.id, 'type', 'order_pool')
  from public.drivers where status = 'APPROVED'
$$;

create function private.after_order_change()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_in_pool boolean := new.status = 'ACCEPTED' and new.fulfillment = 'NEEDS_DRIVER' and new.driver_id is null;
  v_driver_id text := new.driver_id;
begin
  if tg_op = 'UPDATE' then
    if new.status = old.status then
      return null;
    end if;
    v_driver_id := coalesce(new.driver_id, old.driver_id);
  end if;

  case new.status
    when 'PLACED' then
      perform private.notify_partner(new, 'Pesanan baru',
        'Rp ' || replace(to_char(new.total_amount, 'FM999,999,999,999'), ',', '.')
        || ' - ' || jsonb_array_length(new.products) || ' produk', 'new_order');
    when 'ACCEPTED' then
      if v_in_pool then
        perform private.ask_couriers(new);
      end if;
      if tg_op = 'UPDATE' and old.status = 'PLACED' then
        perform private.notify_consumer(new, 'Pesanan diterima',
          'Pesananmu sedang diproses ' || new.partner_name || '.', 'order_status');
      end if;
    when 'REJECTED' then
      perform private.notify_consumer(new, 'Pesanan ditolak',
        coalesce('Alasan: ' || nullif(new.cancel_reason, ''), 'Maaf, pesananmu tidak dapat diproses.'),
        'order_status');
    when 'CANCELED' then
      perform private.notify_consumer(new, 'Pesanan dibatalkan',
        coalesce('Alasan: ' || nullif(new.cancel_reason, ''), 'Maaf, belum ada kurir yang tersedia.'),
        'order_status');
    when 'CLAIMED' then
      perform private.notify_partner(new, 'Kurir ditugaskan', 'Seorang kurir akan menjemput pesanan.', 'order_status');
      perform private.notify_consumer(new, 'Kurir ditugaskan', 'Kurir akan menjemput pesananmu.', 'order_status');
    when 'IN_TRANSIT' then
      perform private.notify_partner(new, 'Kurir dalam perjalanan', 'Kurir sedang mengantar pesanan.', 'order_status');
      perform private.notify_consumer(new, 'Kurir dalam perjalanan', 'Kurir sedang mengantar pesananmu.', 'order_status');
    when 'DELIVERED' then
      if new.driver_id is not null then
        perform private.notify_partner(new, 'Pesanan diantar', 'Kurir telah mengantar pesanan.', 'order_status');
      end if;
      perform private.notify_consumer(new, 'Pesanan diantar',
        'Pesananmu telah diantar — beri penilaianmu.', 'order_status');
    when 'FINISHED' then
      if new.rating is null then -- finished by the timer, not by a rating
        perform private.notify_consumer(new, 'Pesanan selesai', 'Pesanan selesai — beri penilaianmu', 'order_finished');
      end if;
    else null;
  end case;

  -- Empty pings: the app refetches through its normal, access-checked query.
  if v_in_pool or (tg_op = 'UPDATE' and new.status in ('CLAIMED', 'CANCELED')) then
    perform realtime.send('{}'::jsonb, 'changed', 'kurir-pool', true);
  end if;
  if v_driver_id is not null then
    perform realtime.send('{}'::jsonb, 'changed', 'kurir:' || v_driver_id, true);
  end if;
  return null;
end
$$;

create trigger after_order_change
  after insert or update of status on public.orders
  for each row execute function private.after_order_change();

-- No insert policy: only the database sends on these channels.
create policy "couriers hear pool and own pings" on realtime.messages
  for select to authenticated
  using (
    extension = 'broadcast' and (
      ((select realtime.topic()) = 'kurir-pool' and (select private.is_approved_driver()))
      or (select realtime.topic()) = 'kurir:' || (select private.uid())
    )
  );

-- ── Timers ────────────────────────────────────────────────────────────────

-- ADR-0005: a consumer who never rates cannot leave an order open forever.
create function private.finish_delivered_orders()
returns void language sql set search_path = ''
as $$
  update public.orders set status = 'FINISHED', finished_at = now(), last_update = now()
  where status = 'DELIVERED' and delivered_at < now() - interval '24 hours'
$$;

-- ADR-0006: a claim nobody acts on returns to the pool. Never touches IN_TRANSIT.
create function private.release_stale_claims()
returns void language sql set search_path = ''
as $$
  update public.orders
  set status = 'ACCEPTED', driver_id = null, driver_name = '', driver_phone = '',
      claimed_at = null, last_update = now()
  where status = 'CLAIMED' and claimed_at < now() - interval '20 minutes'
$$;

-- An order no courier takes within 3 hours is canceled. The 3 hours start when it entered the pool or
-- at its delivery slot, whichever is later, so tomorrow's order is not canceled overnight.
create function private.cancel_unclaimed_orders()
returns void language plpgsql set search_path = ''
as $$
declare
  v_order public.orders;
begin
  for v_order in
    update public.orders
    set status = 'CANCELED', cancel_reason = 'Belum ada kurir yang tersedia', last_update = now()
    where status = 'ACCEPTED' and fulfillment = 'NEEDS_DRIVER' and driver_id is null
      and greatest(last_update, (delivery ->> 'selected_date')::timestamptz) < now() - interval '3 hours'
    returning *
  loop
    perform private.notify_partner(v_order, 'Pesanan dibatalkan',
      'Dibatalkan otomatis karena belum ada kurir yang tersedia.', 'order_status');
  end loop;
end
$$;

-- Until then it is offered again every 10 minutes during operating hours (WITA), unless someone claims
-- it or the merchant cancels. The merchant is told once, the first time.
create function private.ask_couriers_again()
returns void language plpgsql set search_path = ''
as $$
declare
  v_hours jsonb := (select value -> 'operating_hours' from public.app_config where key = 'delivery_time');
  v_order public.orders;
begin
  if (now() at time zone 'Asia/Makassar')::time
     not between coalesce(v_hours ->> 'open', '08:00')::time and coalesce(v_hours ->> 'close', '19:00')::time then
    return;
  end if;
  for v_order in
    select * from public.orders
    where status = 'ACCEPTED' and fulfillment = 'NEEDS_DRIVER' and driver_id is null
      and last_update < now() - interval '10 minutes'
  loop
    perform private.ask_couriers(v_order);
    if not exists (
      select 1 from public.notifications
      where payload = jsonb_build_object('order_id', v_order.id, 'type', 'order_no_courier')
    ) then
      perform private.notify_partner(v_order, 'Belum ada kurir',
        'Kami terus mencari kurir. Kamu bisa membatalkan pesanan ini.', 'order_no_courier');
    end if;
  end loop;
end
$$;

revoke execute on function
  private.notify_partner(public.orders, text, text, text),
  private.notify_consumer(public.orders, text, text, text),
  private.ask_couriers(public.orders), private.ask_couriers_again(), private.cancel_unclaimed_orders(),
  private.after_order_change(), private.finish_delivered_orders(), private.release_stale_claims()
  from public, anon, authenticated;

create extension if not exists pg_cron with schema pg_catalog;
select cron.schedule('finish-delivered-orders', '0 * * * *', 'select private.finish_delivered_orders()');
select cron.schedule('unclaimed-orders', '*/10 * * * *',
  'select private.cancel_unclaimed_orders(); select private.ask_couriers_again()');
select cron.schedule('release-stale-claims', '*/15 * * * *', 'select private.release_stale_claims()');
