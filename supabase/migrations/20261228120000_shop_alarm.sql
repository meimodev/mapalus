-- A new order rings at the shop, like the alarm for couriers, until the shop answers it. ADR-0017.

-- Only the partner app that can ring itself says so. An older one cannot show a message without text, so
-- it keeps getting the usual notice.
alter table public.device_tokens add column rings boolean not null default false;

drop function public.register_device(text, text);
create function public.register_device(p_token text, p_app text, p_rings boolean default false)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
begin
  insert into public.device_tokens (token, user_id, app, rings) values (p_token, v_uid, p_app, p_rings)
  on conflict (token) do update
    set user_id = excluded.user_id, app = excluded.app, rings = excluded.rings, updated_at = now();
end
$$;

-- As before, plus `rings`.
create or replace function private.send_push()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_url text;
  v_secret text;
  v_pushes jsonb;
begin
  -- Not in `declare`: an error there would escape the handler below.
  v_url := (select decrypted_secret from vault.decrypted_secrets where name = 'push_url');
  v_secret := (select decrypted_secret from vault.decrypted_secrets where name = 'push_secret');
  if v_url is null or v_secret is null then
    return null;
  end if;
  -- The switches are in the consumer app, so they never silence a shop or a courier.
  select jsonb_agg(jsonb_build_object('token', d.token, 'title', n.title, 'body', n.body, 'data', n.payload,
    'rings', d.rings))
  into v_pushes
  from inserted n
  join public.profiles p on p.id = n.user_id
  join public.device_tokens d on d.user_id = n.user_id and d.app = n.app
  where n.app = 'partner'
     or case n.type when 'order_update' then p.notify_orders when 'promo' then p.notify_promo else true end;
  if v_pushes is not null then
    -- Queued: goes out after commit, and not at all if the order step is rolled back.
    perform net.http_post(v_url, v_pushes, timeout_milliseconds => 30000,
      headers => jsonb_build_object('Content-Type', 'application/json', 'x-push-secret', v_secret));
  end if;
  return null;
exception when others then
  raise warning 'push not queued: %', sqlerrm; -- an order must never fail because of its notification
  return null;
end
$$;

create function private.new_order_text(p_order public.orders)
returns text language sql stable set search_path = ''
as $$
  select 'Rp ' || replace(to_char(private.food_price(p_order.products), 'FM999,999,999,999'), ',', '.')
    || ' - ' || jsonb_array_length(p_order.products) || ' produk'
$$;

-- Rings for the order of this shop that waited longest for its turn: one at a time (it rings for 45
-- seconds), each at most every 3 minutes, and not for more than a day.
create function private.ring_shop(p_partner_id uuid)
returns void language plpgsql set search_path = ''
as $$
declare
  v_order public.orders;
begin
  -- A shop without hours is always open, and one opened by hand stays open: those do not ring at night.
  if not exists (
    select 1 from public.partners p
    where p.id = p_partner_id and private.shop_is_open(p, now())
      and (private.in_operating_hours()
        or (private.is_hour(p.open_hour) and private.is_hour(p.close_hour) and private.in_shop_hours(p, now())))
  ) then
    return;
  end if;

  with waiting as (
    select o as order_row, (
      select max(n.created_at) from public.notifications n join public.profiles p on p.id = n.user_id
      where p.partner_id = p_partner_id and n.payload = jsonb_build_object('order_id', o.id, 'type', 'shop_alarm')
    ) as rung
    from public.orders o
    where o.partner_id = p_partner_id and o.status = 'PLACED' and o.created_at > now() - interval '1 day'
  )
  select (order_row).* into v_order from waiting
  where (rung is null or rung <= now() - interval '170 seconds')
    and not exists (select 1 from waiting w where w.rung > now() - interval '50 seconds')
  order by rung nulls first, (order_row).created_at
  limit 1;
  if not found then
    return;
  end if;

  delete from public.notifications n using public.profiles p
  where p.partner_id = p_partner_id and n.user_id = p.id and n.payload ->> 'order_id' = v_order.id::text
    and n.payload ->> 'type' in ('new_order', 'shop_alarm');
  perform private.notify_partner(v_order, 'Pesanan baru', private.new_order_text(v_order), 'shop_alarm');
end
$$;

create function private.ring_shops()
returns void language sql set search_path = ''
as $$
  select private.ring_shop(partner_id)
  from (select distinct partner_id from public.orders
    where status = 'PLACED' and created_at > now() - interval '1 day') shops
$$;
select cron.schedule('ring-shops', '* * * * *', 'select private.ring_shops()');

-- As before, but a new order rings.
create or replace function private.after_order_change()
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
      perform private.ring_shop(new.partner_id);
      -- The shop is closed, or another order rings: a quiet notice until it is this one's turn.
      if not exists (
        select 1 from public.notifications n join public.profiles p on p.id = n.user_id
        where p.partner_id = new.partner_id
          and n.payload = jsonb_build_object('order_id', new.id, 'type', 'shop_alarm')
      ) then
        perform private.notify_partner(new, 'Pesanan baru', private.new_order_text(new), 'new_order');
      end if;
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

  if tg_op = 'UPDATE' and old.status = 'PLACED' then
    perform private.ring_shop(new.partner_id); -- answered, so the next one's turn
  end if;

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

revoke execute on function
  public.register_device(text, text, boolean), private.new_order_text(public.orders), private.ring_shop(uuid),
  private.ring_shops()
  from public, anon, authenticated;
grant execute on function public.register_device(text, text, boolean) to authenticated;
