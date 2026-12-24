-- Every change the app may not make directly. Plan: docs/SUPABASE_MIGRATION_PLAN.md §4 and §6.
-- All are security definer, so each one checks who is asking. Errors are short codes the app
-- translates: not_signed_in, not_admin, order_not_available, price_changed, …

create function private.require_uid()
returns text language plpgsql stable set search_path = ''
as $$
declare
  v_uid text := private.uid();
begin
  if v_uid is null then
    raise exception 'not_signed_in' using errcode = '42501';
  end if;
  return v_uid;
end
$$;

create function private.require_admin()
returns text language plpgsql stable set search_path = ''
as $$
begin
  if not private.is_admin() then
    raise exception 'not_admin' using errcode = '42501';
  end if;
  return private.uid();
end
$$;

-- The email in the token, only if Firebase has verified it.
create function private.verified_email()
returns text language sql stable set search_path = ''
as $$
  select case when auth.jwt() ->> 'email_verified' = 'true'
    then nullif(lower(auth.jwt() ->> 'email'), '') end
$$;

-- ── Accounts ──────────────────────────────────────────────────────────────

-- Called after every sign-in. Redeems a waiting merchant invite, then returns the profile, or no
-- row for someone new. Matches only the verified phone or email inside the token: a value sent by
-- the app would let anyone take over a shop.
create function public.claim_profile()
returns setof public.profiles
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_phone text := nullif(auth.jwt() ->> 'phone_number', '');
  v_email text := private.verified_email();
  v_invite public.partner_invites;
begin
  if not exists (select 1 from public.profiles where id = v_uid and partner_id is not null) then
    select * into v_invite from public.partner_invites
    where claimed_by is null and (phone = v_phone or email = v_email)
    order by created_at limit 1
    for update;

    if found then
      insert into public.profiles (id, name, phone, email, partner_id)
      select v_uid, p.name, coalesce(v_phone, ''), coalesce(v_email, ''), p.id
      from public.partners p where p.id = v_invite.partner_id
      on conflict (id) do update set partner_id = excluded.partner_id;
      update public.partner_invites set claimed_by = v_uid where id = v_invite.id;
    end if;
  end if;

  return query select * from public.profiles where id = v_uid;
end
$$;

create function public.register_profile(p_name text, p_phone text default '')
returns public.profiles
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_token_phone text := nullif(auth.jwt() ->> 'phone_number', '');
  v_email text := private.verified_email();
  v_profile public.profiles;
begin
  if v_token_phone is null and v_email is null then
    raise exception 'contact_not_verified' using errcode = '42501';
  end if;
  if coalesce(trim(p_name), '') = '' then
    raise exception 'name_required';
  end if;

  insert into public.profiles (id, name, phone, email)
  values (v_uid, trim(p_name), coalesce(nullif(trim(p_phone), ''), v_token_phone, ''), coalesce(v_email, ''))
  on conflict (id) do update set name = excluded.name, phone = excluded.phone
  returning * into v_profile;
  return v_profile;
end
$$;

-- The app deletes the Firebase account after this succeeds. Merchants keep their order totals;
-- everything that identifies the person goes.
create function public.delete_my_account()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_partner_id uuid;
begin
  -- The lock makes an order being placed right now finish first, so the check below sees it.
  select partner_id into v_partner_id from public.profiles where id = v_uid for update;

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

-- An RPC because the row may still belong to the phone's previous user.
create function public.register_device(p_token text, p_app text)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
begin
  insert into public.device_tokens (token, user_id, app) values (p_token, v_uid, p_app)
  on conflict (token) do update
    set user_id = excluded.user_id, app = excluded.app, updated_at = now();
end
$$;

-- ── Admin ─────────────────────────────────────────────────────────────────

create function public.provision_partner(
  p_name text,
  p_phone text default null, -- E.164, +62…
  p_email text default null,
  p_category text default '',
  p_open_hour text default '',
  p_close_hour text default '',
  p_description text default ''
)
returns public.partners
language plpgsql security definer set search_path = ''
as $$
declare
  v_partner public.partners;
begin
  perform private.require_admin();

  insert into public.partners (name, phone, category, open_hour, close_hour, description)
  values (trim(p_name), coalesce(p_phone, ''), p_category, p_open_hour, p_close_hour, p_description)
  returning * into v_partner;

  insert into public.partner_invites (partner_id, phone, email)
  values (v_partner.id, nullif(trim(p_phone), ''), nullif(lower(trim(p_email)), ''));
  return v_partner;
exception when unique_violation then
  raise exception 'contact_already_linked';
end
$$;

create function public.set_partner_active(p_id uuid, p_active boolean)
returns public.partners
language plpgsql security definer set search_path = ''
as $$
declare
  v_partner public.partners;
begin
  perform private.require_admin();
  update public.partners set is_active = p_active where id = p_id returning * into v_partner;
  if not found then
    raise exception 'partner_not_found';
  end if;
  return v_partner;
end
$$;

create function public.set_driver_status(p_id text, p_status text)
returns public.drivers
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin text := private.require_admin();
  v_driver public.drivers;
begin
  if p_status is null or p_status not in ('APPROVED', 'SUSPENDED') then
    raise exception 'invalid_status';
  end if;
  update public.drivers
  set status = p_status, decided_at = now(),
      decided_by = coalesce(private.verified_email(), auth.jwt() ->> 'email', v_admin)
  where id = p_id returning * into v_driver;
  if not found then
    raise exception 'driver_not_found';
  end if;
  return v_driver;
end
$$;

-- ── Pricing ───────────────────────────────────────────────────────────────
-- Must match Dart to the rupiah, or place_order rejects the order. So this uses double precision
-- and Dart's order of operations, not numeric. Shared cases: supabase/tests/pricing_cases.json.

create function private.rupiah(p_amount double precision)
returns numeric language sql immutable set search_path = ''
as $$ select floor(p_amount + 0.5)::numeric $$;

-- Utils.calculateDistance, and 0 when the partner's point is unset (ADR-0010).
create function private.distance_km(
  p_from_lat double precision, p_from_lng double precision,
  p_to_lat double precision, p_to_lng double precision
)
returns double precision language sql immutable set search_path = ''
as $$
  select case
    when p_from_lat is null or p_from_lng is null or (p_from_lat = 0 and p_from_lng = 0) then 0
    else 6372.8::double precision * (2 * asin(sqrt(
      power(sin((p_to_lat - p_from_lat) * pi() / 180 / 2), 2)
      + power(sin((p_to_lng - p_from_lng) * pi() / 180 / 2), 2)
        * cos(p_from_lat * pi() / 180) * cos(p_to_lat * pi() / 180)
    )))
  end
$$;

-- num.toUnitMultiplicationOf
create function private.ceil_units(p_amount double precision, p_unit double precision)
returns double precision language sql immutable set search_path = ''
as $$
  select case when p_amount = 0 or p_unit = 0 then 0 else greatest(1, ceil(p_amount / p_unit)) end
$$;

-- Ongkir after the slot discount, in whole rupiah.
create function private.delivery_fee(
  p_modifiers jsonb, p_distance_km double precision, p_weight_gram double precision,
  p_discount double precision
)
returns numeric language sql immutable set search_path = ''
as $$
  select case when p_weight_gram = 0 then 0
    else private.rupiah(f.fee - f.fee * greatest(p_discount, 0)) end
  from (
    select private.ceil_units(p_distance_km, (p_modifiers ->> 'distance_unit')::double precision)
        * (p_modifiers ->> 'distance_price')::double precision
      + private.ceil_units(p_weight_gram / 1000, (p_modifiers ->> 'weight_unit')::double precision)
        * (p_modifiers ->> 'weight_price')::double precision as fee
  ) f
$$;

create function private.voucher_discount(
  p_subtotal numeric, p_discount numeric, p_minimum_order numeric, p_maximum_discount numeric
)
returns numeric language sql immutable set search_path = ''
as $$
  select case
    when p_subtotal < p_minimum_order then 0
    when p_maximum_discount > 0
      then least(private.rupiah(p_subtotal::double precision * p_discount::double precision), p_maximum_discount)
    else private.rupiah(p_subtotal::double precision * p_discount::double precision)
  end
$$;

-- The chosen slot, shaped like Dart's DeliveryTime plus `selected_date`. Hours are local to
-- Manado (WITA); the database clock is UTC.
create function private.resolve_slot(p_config jsonb, p_slot text, p_at timestamptz)
returns jsonb language plpgsql stable set search_path = ''
as $$
declare
  c_zone constant text := 'Asia/Makassar';
  v_key text := lower(p_slot);
  v_slot jsonb := p_config -> 'slots' -> lower(p_slot);
  v_local timestamp := p_at at time zone c_zone;
  v_start time;
  v_end time;
  v_open boolean;
  v_date timestamp;
begin
  if v_slot is null then
    return null;
  end if;
  v_open := coalesce((v_slot ->> 'enabled')::boolean, true);

  if v_key = 'now' then
    v_start := coalesce(p_config #>> '{operating_hours,open}', '08:00')::time;
    v_end := coalesce(p_config #>> '{operating_hours,close}', '19:00')::time;
    v_open := v_open and date_trunc('minute', v_local)::time between v_start and v_end;
    v_date := v_local;
  else
    v_start := coalesce(v_slot ->> 'start', '00:00')::time;
    v_end := coalesce(v_slot ->> 'end', '00:00')::time;
    v_date := v_local::date + v_start;
    if v_local > v_local::date + v_end then
      v_date := v_date + interval '1 day';
    end if;
  end if;

  return jsonb_build_object(
    'id', v_key,
    'name', upper(v_key),
    'available', v_open,
    'discount', coalesce((v_slot ->> 'discount')::double precision, 0),
    'start', to_char(v_start, 'HH24:MI'),
    'end', to_char(v_end, 'HH24:MI'),
    'selected_date', v_date at time zone c_zone
  );
end
$$;

create function private.valid_voucher(p_code text)
returns public.vouchers language sql stable set search_path = ''
as $$
  select * from public.vouchers
  where code = upper(trim(p_code)) and is_active and (expires_at is null or expires_at > now())
$$;

-- No limit on how often a person may use a code: that needs a rule nobody has set yet.
create function public.redeem_voucher(p_code text)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_voucher public.vouchers;
begin
  perform private.require_uid();
  v_voucher := private.valid_voucher(p_code);
  if v_voucher.code is null then
    raise exception 'voucher_invalid';
  end if;
  return to_jsonb(v_voucher) || jsonb_build_object('id', v_voucher.code);
end
$$;

-- ── Order steps ───────────────────────────────────────────────────────────

-- The app sends what was chosen and the total the user saw. Prices come from the database.
create function public.place_order(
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
  v_modifiers jsonb;
  v_fee numeric;
  v_voucher public.vouchers;
  v_total numeric;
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

  select value into v_modifiers from public.app_config where key = 'delivery_fee';
  v_distance := private.distance_km(
    (v_partner.location ->> 'latitude')::double precision,
    (v_partner.location ->> 'longitude')::double precision, v_lat, v_lng);
  v_fee := private.delivery_fee(v_modifiers, v_distance, v_weight, (v_slot ->> 'discount')::double precision);
  if v_modifiers is null or v_fee is null then
    raise exception 'delivery_fee_not_set';
  end if;

  v_total := v_subtotal + v_fee;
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
    id, consumer_id, partner_id, partner_name, total_amount, delivery_fee, note,
    products, order_by, payment, delivery, voucher
  ) values (
    p_id, v_uid, v_partner.id, v_partner.name, v_total, v_fee, coalesce(p_note, ''),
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

-- Each step below is one conditional update, so two people acting at once cannot both succeed.
-- No match means the wrong person, the wrong status or no such order; the caller is not told which.

create function private.order_or_raise(p_order public.orders)
returns public.orders language plpgsql immutable set search_path = ''
as $$
begin
  if p_order.id is null then
    raise exception 'order_not_available';
  end if;
  return p_order;
end
$$;

create function public.accept_order(p_id uuid, p_fulfillment text default 'SELF_DELIVER')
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

create function public.reject_order(p_id uuid, p_reason text)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_uid();
  update public.orders
  set status = 'REJECTED', cancel_reason = coalesce(p_reason, ''), last_update = now()
  where id = p_id and status = 'PLACED' and partner_id = private.my_partner_id()
  returning * into v_order;
  return private.order_or_raise(v_order);
end
$$;

-- The merchant's way out when no courier takes the order. Not once a courier has claimed it.
create function public.cancel_order(p_id uuid, p_reason text default '')
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_uid();
  update public.orders
  set status = 'CANCELED', cancel_reason = coalesce(p_reason, ''), last_update = now()
  where id = p_id and status = 'ACCEPTED' and fulfillment = 'NEEDS_DRIVER' and driver_id is null
    and partner_id = private.my_partner_id()
  returning * into v_order;
  return private.order_or_raise(v_order);
end
$$;

create function public.claim_order(p_id uuid)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
begin
  update public.orders o
  set status = 'CLAIMED', driver_id = d.id, driver_name = d.name, driver_phone = d.phone,
      claimed_at = now(), last_update = now()
  from public.drivers d
  where d.id = v_uid and d.status = 'APPROVED'
    and o.id = p_id and o.status = 'ACCEPTED' and o.fulfillment = 'NEEDS_DRIVER' and o.driver_id is null
  returning o.* into v_order;
  return private.order_or_raise(v_order);
end
$$;

create function public.release_order(p_id uuid)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
begin
  update public.orders
  set status = 'ACCEPTED', driver_id = null, driver_name = '', driver_phone = '',
      claimed_at = null, last_update = now()
  where id = p_id and status = 'CLAIMED' and driver_id = v_uid
  returning * into v_order;
  return private.order_or_raise(v_order);
end
$$;

-- A courier suspended after claiming cannot collect the goods; the timer returns the order.
create function public.mark_in_transit(p_id uuid)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
begin
  update public.orders
  set status = 'IN_TRANSIT', picked_up_at = now(), last_update = now()
  where id = p_id and status = 'CLAIMED' and driver_id = v_uid and private.is_approved_driver()
  returning * into v_order;
  return private.order_or_raise(v_order);
end
$$;

create function public.mark_delivered(p_id uuid)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_order public.orders;
begin
  update public.orders
  set status = 'DELIVERED', delivered_at = now(), last_update = now()
  where id = p_id and (
    (fulfillment = 'SELF_DELIVER' and status = 'ACCEPTED' and partner_id = private.my_partner_id())
    or (fulfillment = 'NEEDS_DRIVER' and status = 'IN_TRANSIT' and driver_id = v_uid))
  returning * into v_order;
  return private.order_or_raise(v_order);
end
$$;

-- Rating is the consumer's confirm-receipt (ADR-0005). Stays open after the 24-hour auto-finish.
create function public.rate_order(
  p_id uuid,
  p_rate numeric,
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
  if p_rate is null or p_rate not between 1 and 5
     or p_driver_rate is null or not (p_driver_rate = 0 or p_driver_rate between 1 and 5) then
    raise exception 'rate_invalid';
  end if;

  update public.orders
  set status = 'FINISHED', finished_at = coalesce(finished_at, now()), last_update = now(),
      rating = jsonb_build_object(
        'id', id, 'order_id', id, 'user_id', v_uid, 'partner_id', partner_id,
        'driver_id', coalesce(driver_id, ''),
        'rate', p_rate, 'driver_rate', case when driver_id is null then 0 else p_driver_rate end,
        'tags', to_jsonb(coalesce(p_tags, '{}')), 'message', coalesce(p_message, ''),
        'created_at', now())
  where id = p_id and consumer_id = v_uid and rating is null and status in ('DELIVERED', 'FINISHED')
  returning * into v_order;
  v_order := private.order_or_raise(v_order);

  -- ponytail: averages every rated order each time; keep a running sum if a shop reaches many thousands.
  -- Lock first, so two ratings at once are both counted.
  perform 1 from public.partners where id = v_order.partner_id for update;
  update public.partners set rating = (
    select round(avg((rating ->> 'rate')::numeric), 2) from public.orders
    where partner_id = v_order.partner_id and rating is not null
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

-- ── Who may call what ─────────────────────────────────────────────────────

revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function
  private.uid(), private.is_admin(), private.my_partner_id(), private.is_approved_driver()
  to authenticated;

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function
  public.claim_profile(), public.register_profile(text, text), public.delete_my_account(),
  public.register_device(text, text), public.redeem_voucher(text),
  public.provision_partner(text, text, text, text, text, text, text),
  public.set_partner_active(uuid, boolean), public.set_driver_status(text, text),
  public.place_order(uuid, jsonb, jsonb, text, text, numeric, text, text),
  public.accept_order(uuid, text), public.reject_order(uuid, text),
  public.cancel_order(uuid, text), public.claim_order(uuid),
  public.release_order(uuid), public.mark_in_transit(uuid), public.mark_delivered(uuid),
  public.rate_order(uuid, numeric, numeric, text[], text)
  to authenticated;
