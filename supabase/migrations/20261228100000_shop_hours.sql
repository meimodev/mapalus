-- A shop takes orders during its own hours, unless it closes or opens by hand (ADR-0016).

alter table public.partners
  -- Days that differ from open_hour and close_hour, by ISO weekday (1 is Monday):
  -- {"6": {"open": "09:00", "close": "15:00"}, "7": null}. Null is closed that day.
  -- Every customer app reads this, so a shop cannot save anything of another shape.
  add column day_hours jsonb not null default '{}' check (
    jsonb_typeof(day_hours) = 'object'
    and jsonb_array_length(jsonb_path_query_array(day_hours, '$.keyvalue()')) = jsonb_array_length(
      jsonb_path_query_array(day_hours, 'strict $.keyvalue() ? (@.key like_regex "^[1-7]$" && (@.value == null
        || (@.value.open like_regex "^([01][0-9]|2[0-3]):[0-5][0-9]$"
          && @.value.close like_regex "^([01][0-9]|2[0-3]):[0-5][0-9]$")))', silent => true))
  ),
  -- What the shop chose by hand: true open, false closed, null as its hours say.
  add column open_override boolean,
  -- Until when. Null while a shop without hours is closed by hand: it has no next opening.
  add column override_until timestamptz;

grant update (day_hours) on public.partners to authenticated;

-- open_hour and close_hour are free text. Without two valid ones the shop has no hours and is always open.
create function private.is_hour(p_text text)
returns boolean language sql immutable set search_path = ''
as $$ select coalesce(p_text ~ '^([01]?\d|2[0-3]):[0-5]\d$', false) $$;

-- When the shop is open, from its opening on this day in Manado (WITA). Null when it is closed that day.
-- Closing at or before the opening hour is on the next day, so the same hour twice is 24 hours.
-- The same rule is in Dart: XPartner.isOpenAt.
create function private.shop_window(p_shop public.partners, p_date date)
returns tstzrange language plpgsql stable set search_path = ''
as $$
declare
  c_zone constant text := 'Asia/Makassar';
  v_day text := extract(isodow from p_date)::text;
  v_open text := p_shop.open_hour;
  v_close text := p_shop.close_hour;
begin
  if p_shop.day_hours ? v_day then
    if p_shop.day_hours -> v_day = 'null' then
      return null;
    end if;
    v_open := p_shop.day_hours -> v_day ->> 'open';
    v_close := p_shop.day_hours -> v_day ->> 'close';
  end if;
  if not private.is_hour(v_open) or not private.is_hour(v_close) then
    v_open := '00:00';
    v_close := '00:00';
  end if;
  return tstzrange((p_date + v_open::time) at time zone c_zone,
    (p_date + (v_close::time <= v_open::time)::int + v_close::time) at time zone c_zone);
end
$$;

-- Yesterday counts too: a shop may be open past midnight.
create function private.in_shop_hours(p_shop public.partners, p_at timestamptz)
returns boolean language sql stable set search_path = ''
as $$
  select coalesce(bool_or(private.shop_window(p_shop, (p_at at time zone 'Asia/Makassar')::date - d) @> p_at), false)
  from generate_series(0, 1) d
$$;

create function private.shop_is_open(p_shop public.partners, p_at timestamptz)
returns boolean language sql stable set search_path = ''
as $$
  select p_shop.is_active and case
    when p_shop.open_override is not null and (p_shop.override_until is null or p_shop.override_until > p_at)
      then p_shop.open_override
    else private.in_shop_hours(p_shop, p_at)
  end
$$;

-- Whether the shop can hand over an order delivered between these times: it is open for some of it.
-- The same rule is in Dart: XPartner.isOpenBetween.
create function private.shop_opens_between(p_shop public.partners, p_from timestamptz, p_to timestamptz)
returns boolean language plpgsql stable set search_path = ''
as $$
declare
  v_from timestamptz := p_from;
begin
  if not p_shop.is_active then
    return false;
  end if;
  if p_shop.open_override is not null and (p_shop.override_until is null or p_shop.override_until > p_from) then
    if p_shop.open_override then
      return true;
    end if;
    v_from := p_shop.override_until; -- null: closed until the shop itself opens
  end if;
  if v_from is null or v_from >= p_to then
    return false;
  end if;
  return exists (
    select from generate_series(-1, 1) d,
      private.shop_window(p_shop, (v_from at time zone 'Asia/Makassar')::date + d) w
    where w && tstzrange(v_from, p_to));
end
$$;

-- Null for a shop without hours, or closed all week.
create function private.next_shop_opening(p_shop public.partners, p_at timestamptz)
returns timestamptz language sql stable set search_path = ''
as $$
  select min(lower(w)) from generate_series(0, 7) d,
    private.shop_window(p_shop, (p_at at time zone 'Asia/Makassar')::date + d) w
  where lower(w) > p_at
    and (p_shop.day_hours <> '{}' or (private.is_hour(p_shop.open_hour) and private.is_hour(p_shop.close_hour)))
$$;

-- The shop closes or opens now, whatever its hours say. That ends by itself at its next opening, so a
-- forgotten one does not last. Back to what the hours say is no override at all.
create function public.set_shop_open(p_open boolean)
returns public.partners
language plpgsql security definer set search_path = ''
as $$
declare
  v_shop public.partners;
  v_override boolean;
begin
  select * into v_shop from public.partners where id = private.my_partner_id() for update;
  if not found then
    raise exception 'not_found';
  end if;
  if not v_shop.is_active then
    raise exception 'shop_switched_off';
  end if;
  if p_open <> private.in_shop_hours(v_shop, now()) then
    v_override := p_open;
  end if;
  update public.partners set open_override = v_override,
    override_until = case when v_override is not null then private.next_shop_opening(v_shop, now()) end
  where id = v_shop.id returning * into v_shop;
  return v_shop;
end
$$;

revoke execute on function
  private.is_hour(text), private.shop_window(public.partners, date),
  private.in_shop_hours(public.partners, timestamptz), private.shop_is_open(public.partners, timestamptz),
  private.shop_opens_between(public.partners, timestamptz, timestamptz),
  private.next_shop_opening(public.partners, timestamptz), public.set_shop_open(boolean)
  from public, anon, authenticated;
grant execute on function public.set_shop_open(boolean) to authenticated;

-- As in 20261226130000_balances.sql, but the shop must be open now, or in the slot chosen for later.
create or replace function public.place_order(
  p_id uuid,
  p_items jsonb,           -- [{"product_id": uuid, "quantity": number}]
  p_destination jsonb,     -- {"latitude", "longitude", "place", "detail"}
  p_slot text,             -- now | morning | noon | afternoon
  p_payment_method text,   -- CASH | TRANSFER
  p_total numeric,
  p_voucher_code text default null,
  p_note text default ''
)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
  v_profile public.profiles;
  v_partner public.partners;
  v_partner_ids uuid[];
  v_products jsonb;
  v_line_count integer;
  v_subtotal numeric;
  v_weight double precision;
  v_lat double precision;
  v_lng double precision;
  v_distance double precision;
  v_slot jsonb;
  v_slot_start timestamptz;
  v_modifiers jsonb;
  v_fee numeric;
  v_voucher public.vouchers;
  v_total numeric;
  v_settings jsonb;
  v_service_fee numeric;
begin
  -- A retry after a lost response gets the order it already made.
  select * into v_order from public.orders where id = p_id;
  if found then
    if v_order.consumer_id is distinct from v_uid then
      raise exception 'order_id_taken';
    end if;
    return v_order;
  end if;

  select * into v_profile from public.profiles where id = v_uid;
  if not found then
    raise exception 'profile_required';
  end if;

  if p_payment_method is null or p_payment_method not in ('CASH', 'TRANSFER') then
    raise exception 'payment_method_invalid';
  end if;

  if jsonb_typeof(p_items) is distinct from 'array' or jsonb_array_length(p_items) not between 1 and 100 then
    raise exception 'cart_invalid';
  end if;

  with items as (
    select i.n, (i.item ->> 'product_id')::uuid as product_id,
           (i.item ->> 'quantity')::double precision as quantity
    from jsonb_array_elements(p_items) with ordinality as i(item, n)
  ), lines as (
    select items.n, items.quantity, p.partner_id, p.weight, to_jsonb(p) as product,
           private.rupiah(items.quantity * p.price::double precision) as line_total
    from items join public.products p on p.id = items.product_id
    where p.status = 'AVAILABLE' and items.quantity > 0 and items.quantity <= 1000
  )
  select count(*), array_agg(distinct partner_id), sum(line_total),
         sum(quantity * weight::double precision order by n),
         jsonb_agg(jsonb_build_object('product', product, 'quantity', quantity, 'total_price', line_total) order by n)
  into v_line_count, v_partner_ids, v_subtotal, v_weight, v_products
  from lines;

  if v_line_count <> jsonb_array_length(p_items) then
    raise exception 'product_unavailable';
  end if;
  if cardinality(v_partner_ids) <> 1 then -- ADR-0002
    raise exception 'multiple_partners';
  end if;

  select * into v_partner from public.partners where id = v_partner_ids[1] and is_active;
  if not found then
    raise exception 'partner_unavailable';
  end if;

  v_lat := (p_destination ->> 'latitude')::double precision;
  v_lng := (p_destination ->> 'longitude')::double precision;
  if v_lat is null or v_lng is null or (v_lat = 0 and v_lng = 0)
     or v_lat not between -90 and 90 or v_lng not between -180 and 180 then
    raise exception 'destination_invalid';
  end if;

  v_slot := private.resolve_slot(
    (select value from public.app_config where key = 'delivery_time'), p_slot, now());
  if v_slot is null or not (v_slot ->> 'available')::boolean then
    raise exception 'slot_unavailable';
  end if;
  v_slot_start := (v_slot ->> 'selected_date')::timestamptz;
  if not (case v_slot ->> 'id'
    when 'now' then private.shop_is_open(v_partner, now())
    else private.shop_opens_between(v_partner, greatest(v_slot_start, now()),
      v_slot_start + ((v_slot ->> 'end')::time - (v_slot ->> 'start')::time))
  end) then
    raise exception 'slot_unavailable';
  end if;

  select value into v_modifiers from public.app_config where key = 'delivery_fee';
  v_distance := private.distance_km(
    (v_partner.location ->> 'latitude')::double precision,
    (v_partner.location ->> 'longitude')::double precision, v_lat, v_lng);
  v_fee := private.delivery_fee(v_modifiers, v_distance, v_weight, (v_slot ->> 'discount')::double precision);
  if v_modifiers is null or v_fee is null then
    raise exception 'delivery_fee_not_set';
  end if;

  select value into v_settings from public.app_config where key = 'balance' and (value ->> 'active')::boolean;
  v_service_fee := round(coalesce((v_settings ->> 'service_fee')::numeric, 0));

  v_total := v_subtotal + v_fee + v_service_fee;
  if nullif(trim(p_voucher_code), '') is not null then
    v_voucher := private.valid_voucher(p_voucher_code);
    if v_voucher.code is null then
      raise exception 'voucher_invalid';
    end if;
    v_total := v_total - private.voucher_discount(
      v_subtotal, v_voucher.discount, v_voucher.minimum_order, v_voucher.maximum_discount);
  end if;

  if p_total is null or round(p_total) <> v_total then
    raise exception 'price_changed' using detail = v_total::text;
  end if;

  insert into public.orders (
    id, consumer_id, partner_id, partner_name, total_amount, delivery_fee, service_fee, commission_rate, note,
    products, order_by, payment, delivery, voucher
  ) values (
    p_id, v_uid, v_partner.id, v_partner.name, v_total, v_fee, v_service_fee,
    coalesce((v_settings ->> 'commission_rate')::numeric, 0), coalesce(p_note, ''),
    (select jsonb_agg(jsonb_set(line, '{product,partner_name}', to_jsonb(v_partner.name)))
     from jsonb_array_elements(v_products) as line),
    jsonb_build_object('id', v_uid, 'name', v_profile.name, 'phone', v_profile.phone),
    jsonb_build_object(
      'id', p_id, 'order_id', p_id, 'method', p_payment_method, 'status', 'PLACED',
      'amount', v_total, 'created_at', now(), 'last_update', now()),
    jsonb_build_object(
      'id', p_id, 'order_id', p_id, 'status', 'PLACED',
      'weight', v_weight, 'price', v_fee, 'distance', v_distance,
      'selected_time', v_slot - 'selected_date', 'selected_date', v_slot -> 'selected_date',
      'last_update', now(),
      'destination', jsonb_build_object(
        'latitude', v_lat, 'longitude', v_lng,
        'place', coalesce(p_destination ->> 'place', ''),
        'detail', coalesce(p_destination ->> 'detail', ''))),
    case when v_voucher.code is not null
      then to_jsonb(v_voucher) || jsonb_build_object('id', v_voucher.code) end
  )
  on conflict (id) do nothing
  returning * into v_order;

  if v_order.id is null then -- the same order arrived twice at once
    select * into v_order from public.orders where id = p_id and consumer_id = v_uid;
    if not found then
      raise exception 'order_id_taken';
    end if;
  end if;
  return v_order;
end
$$;
