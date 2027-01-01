-- People change their verified number, and an admin does it for a courier or shop that lost the SIM. ADR-0022.

-- From when the login is that last set [phone]. An older one still carries the number from before.
alter table public.profiles add column phone_at timestamptz;

-- The verified number of the caller. Both mobile apps on one phone have their own login, which lasts an hour, so one
-- may not know yet that the number changed in the other.
create function private.login_phone()
returns text language sql stable security definer set search_path = ''
as $$
  select case when p.phone_at > to_timestamp((auth.jwt() ->> 'iat')::double precision) then p.phone
    else nullif(auth.jwt() ->> 'phone_number', '') end
  from (select private.uid() as id) me left join public.profiles p on p.id = me.id
$$;

-- Puts a new number everywhere someone is called on. Orders that ended keep the old one.
create function private.set_phone(p_uid text, p_phone text, p_at timestamptz)
returns void language plpgsql security definer set search_path = ''
as $$
declare
  v_old public.profiles;
begin
  select * into v_old from public.profiles where id = p_uid for update;
  update public.profiles set phone = p_phone, phone_at = p_at where id = p_uid;
  update public.drivers set phone = p_phone where id = p_uid;
  update public.partners set phone = p_phone
  where id = v_old.partner_id and phone = v_old.phone and phone <> '';
  update public.orders set order_by = jsonb_set(order_by, '{phone}', to_jsonb(p_phone))
  where consumer_id = p_uid and status in ('PLACED', 'ACCEPTED', 'CLAIMED', 'IN_TRANSIT', 'DELIVERED');
  update public.orders set driver_phone = p_phone
  where driver_id = p_uid and status in ('CLAIMED', 'IN_TRANSIT', 'DELIVERED');
end
$$;

-- As in 20261231090000_verified_phone.sql, but a new number also reaches the courier record, the shop and running orders.
create or replace function public.claim_profile()
returns setof public.profiles
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_phone text := private.login_phone();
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

  if exists (select 1 from public.profiles where id = v_uid and phone <> v_phone) then
    perform private.set_phone(v_uid, v_phone, to_timestamp((auth.jwt() ->> 'iat')::double precision));
  end if;

  return query select * from public.profiles where id = v_uid;
end
$$;

drop policy "register self as courier" on public.drivers;
create policy "register self as courier" on public.drivers
  for insert to authenticated with check (
    id = (select private.uid()) and phone = (select private.login_phone()));

-- A courier's number is the one they sign in with, so an admin changes both at once, below.
revoke update (phone) on public.drivers from authenticated;

-- ── By an admin ───────────────────────────────────────────────────────────

-- Who moved which login to another number. Gone with the account. Not for the apps: read it in the Supabase dashboard.
create table public.phone_changes (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.profiles (id) on delete cascade,
  old_phone text not null,
  new_phone text not null,
  changed_by text not null,
  created_at timestamptz not null default now(),
  done_at timestamptz -- empty if Firebase refused, or the answer was lost
);
create index on public.phone_changes (user_id);
alter table public.phone_changes enable row level security;
revoke all on public.phone_changes from public, anon, authenticated;
grant all on public.phone_changes to service_role;

-- Called by the `change-phone` function as the admin, before it asks Firebase. Customers are left out: nobody can check
-- who they are.
create function public.start_phone_change(p_user_id text, p_phone text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin text := private.require_admin();
  v_profile public.profiles;
  v_id uuid;
begin
  if p_phone is null or p_phone !~ '^\+628[0-9]{8,12}$' then
    raise exception 'phone_invalid';
  end if;
  select * into v_profile from public.profiles where id = p_user_id;
  if v_profile.partner_id is null and not exists (select 1 from public.drivers where id = p_user_id and id = v_profile.id) then
    raise exception 'phone_change_not_allowed';
  end if;
  -- Or one admin could sign in as another.
  if exists (select 1 from public.admins where user_id = p_user_id) then
    raise exception 'phone_change_not_allowed';
  end if;

  insert into public.phone_changes (user_id, old_phone, new_phone, changed_by)
  values (p_user_id, v_profile.phone, p_phone,
    coalesce(private.verified_email(), auth.jwt() ->> 'email', v_admin))
  returning id into v_id;
  return v_id;
end
$$;

-- Called once Firebase has the new number and has ended every session of this login.
create function public.finish_phone_change(p_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_change public.phone_changes;
begin
  perform private.require_admin();
  update public.phone_changes set done_at = now() where id = p_id and done_at is null returning * into v_change;
  if not found then
    return;
  end if;
  perform private.set_phone(v_change.user_id, v_change.new_phone, now());
  -- The old phone may be in someone else's hands.
  delete from public.device_tokens where user_id = v_change.user_id;
end
$$;

revoke execute on function
  private.login_phone(), private.set_phone(text, text, timestamptz),
  public.start_phone_change(text, text), public.finish_phone_change(uuid)
  from public, anon, authenticated;
grant execute on function
  private.login_phone(), public.start_phone_change(text, text), public.finish_phone_change(uuid)
  to authenticated;

-- As in 20261231120000_confirmed_phone.sql, but with the newest verified number.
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
  v_phone text := private.login_phone();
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
  v_phone := coalesce(v_phone, substring(v_profile.phone from '^\+628[0-9]{8,12}$'));
  if v_phone is null then
    raise exception 'phone_not_verified';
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
    jsonb_build_object('id', v_uid, 'name', v_profile.name, 'phone', v_phone),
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
