-- Courier and shop balances, the service fee and the commission (ADR-0014, docs/COURIER_BALANCE_PLAN.md).

-- Off until an admin turns it on in the console: until then nothing is charged, cut or credited, and
-- couriers without a balance keep claiming as before.
insert into public.app_config (key, value)
values ('balance', '{"active": false, "service_fee": 3000, "commission_rate": 0.15}');

create function private.balance_active()
returns boolean language sql stable set search_path = ''
as $$
  select coalesce((select (value ->> 'active')::boolean from public.app_config where key = 'balance'), false)
$$;

-- What was agreed when the order was placed, so a later change of the settings leaves it alone.
alter table public.orders
  add column service_fee numeric(12, 0) not null default 0 check (service_fee >= 0),
  add column commission_rate numeric not null default 0 check (commission_rate between 0 and 1),
  -- What the courier who has it paid for it. Null if nothing was cut, as on every order claimed before this.
  add column courier_cut numeric(12, 0);

-- ── The lines ─────────────────────────────────────────────────────────────

-- Only ever added to, and only by the functions below. A mistake is put right with a new line.
create table public.balance_entries (
  id uuid primary key default gen_random_uuid(), -- made by the console, so a retry cannot record twice
  -- No foreign key: the line stays when the courier deletes their account.
  driver_id text,
  partner_id uuid references public.partners,
  kind text not null,
  amount numeric(12, 0) not null check (amount <> 0),
  order_id uuid references public.orders,
  reference text not null default '', -- of the bank transfer
  note text not null default '',
  recorded_by text default private.uid(), -- null: a timer
  created_at timestamptz not null default now(),
  check (num_nonnulls(driver_id, partner_id) = 1),
  check (case
    when kind in ('TOP_UP', 'RELEASE', 'UNPAID_RETURN', 'UNPAID_DELIVERY') then driver_id is not null and amount > 0
    when kind = 'CLAIM' then driver_id is not null and amount < 0
    when kind = 'SALE' then partner_id is not null and amount > 0
    when kind = 'COMMISSION' then partner_id is not null and amount < 0
    when kind = 'PAYOUT' then amount < 0
    else kind = 'CORRECTION'
  end)
);
create index on public.balance_entries (driver_id, created_at desc);
create index on public.balance_entries (partner_id, created_at desc);
create unique index on public.balance_entries (kind, reference) where reference <> '';
-- An order can be claimed and released many times, but these happen once.
create unique index on public.balance_entries (order_id, kind)
  where kind in ('SALE', 'COMMISSION', 'UNPAID_RETURN', 'UNPAID_DELIVERY');

alter table public.balance_entries enable row level security;
revoke all on public.balance_entries from anon, authenticated;
grant select on public.balance_entries to authenticated;
grant all on public.balance_entries to service_role;
create policy "own lines, and admin" on public.balance_entries for select to authenticated
  using (
    driver_id = (select private.uid())
    or partner_id = (select private.my_partner_id())
    or (select private.is_admin())
  );
alter publication supabase_realtime add table public.balance_entries;

-- One row per courier or shop the caller may see. Someone who is both has two.
-- ponytail: adds up every line each time; keep a running sum if the table reaches many hundred thousand.
create function public.balances()
returns table (driver_id text, partner_id uuid, amount numeric)
language sql stable security invoker set search_path = ''
as $$
  select e.driver_id, e.partner_id, sum(e.amount) from public.balance_entries e group by 1, 2
$$;

-- ── What an order does to the balances ────────────────────────────────────

create function private.food_price(p_products jsonb)
returns numeric language sql immutable set search_path = ''
as $$
  select coalesce(sum((line ->> 'total_price')::numeric), 0) from jsonb_array_elements(p_products) as line
$$;

create function private.add_order_entry(
  p_order public.orders, p_kind text, p_amount numeric, p_driver_id text default null, p_partner_id uuid default null
)
returns void language sql set search_path = ''
as $$
  insert into public.balance_entries (order_id, kind, amount, driver_id, partner_id)
  select p_order.id, p_kind, p_amount, p_driver_id, p_partner_id where p_amount <> 0
$$;

-- On the order itself, so that no step or timer can change one without the other. An order that was not
-- cut at its claim gives nothing back and pays the shop nothing: it is settled by hand, as before.
create function private.move_balance()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_left numeric;
  v_food numeric;
begin
  if new.status = 'CLAIMED' and private.balance_active() then
    new.courier_cut := new.total_amount - new.delivery_fee;
    -- Two claims by one courier wait for each other here, so they cannot spend the same money.
    perform 1 from public.drivers where id = new.driver_id for no key update;
    select coalesce(sum(amount), 0) into v_left from public.balance_entries where driver_id = new.driver_id;
    if v_left < new.courier_cut then
      raise exception 'balance_too_low' using detail = (new.courier_cut - v_left)::text;
    end if;
    perform private.add_order_entry(new, 'CLAIM', -new.courier_cut, new.driver_id);

  elsif old.courier_cut is null then
    return new;

  elsif old.status = 'CLAIMED' and new.status = 'ACCEPTED' then
    perform private.add_order_entry(new, 'RELEASE', old.courier_cut, old.driver_id);
    new.courier_cut := null;

  elsif new.status = 'IN_TRANSIT' then
    v_food := private.food_price(new.products);
    perform private.add_order_entry(new, 'SALE', v_food, null, new.partner_id);
    perform private.add_order_entry(new, 'COMMISSION', -round(v_food * new.commission_rate), null, new.partner_id);

  elsif new.status = 'CANCELED' then -- the customer did not pay
    perform private.add_order_entry(new, 'UNPAID_RETURN', old.courier_cut, old.driver_id);
    perform private.add_order_entry(new, 'UNPAID_DELIVERY', new.delivery_fee, old.driver_id);
  end if;
  return new;
end
$$;
create trigger move_balance before update of status on public.orders
  for each row when (new.status is distinct from old.status) execute function private.move_balance();

-- As before, plus the service fee and the commission.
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

-- As before, plus the service fee.
create or replace function private.use_voucher_once()
returns trigger language plpgsql set search_path = ''
as $$
begin
  -- Below its minimum order a voucher takes nothing off, so it is not used up.
  if new.total_amount = new.delivery_fee + new.service_fee + private.food_price(new.products) then
    new.voucher := null;
    return new;
  end if;
  -- Two orders sent at once wait for each other here, so only one gets the discount.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(new.consumer_id || ' ' || (new.voucher ->> 'code'), 0));
  -- The same order sent twice is not a second use: place_order returns the first one.
  if private.voucher_used(new.voucher ->> 'code', new.consumer_id, new.id) then
    raise exception 'voucher_used';
  end if;
  return new;
end
$$;

-- As before, but an order canceled after pickup, because nobody paid, does not give the voucher back.
create or replace function private.voucher_used(p_code text, p_uid text, p_except uuid default null)
returns boolean language sql stable set search_path = ''
as $$
  select exists (
    select from public.orders
    where consumer_id = p_uid and voucher ->> 'code' = p_code
      and (status not in ('REJECTED', 'CANCELED') or picked_up_at is not null)
      and id is distinct from p_except)
$$;

-- As before, but goods that left the shop do not come back into stock.
drop trigger return_stock on public.orders;
create trigger return_stock after update of status on public.orders
  for each row when (new.stock_taken and new.status in ('REJECTED', 'CANCELED')
    and old.status not in ('REJECTED', 'CANCELED', 'IN_TRANSIT', 'DELIVERED'))
  execute function private.return_stock();

-- As before, but tells the shop the price of its food, not a total with fees that are not theirs.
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
      perform private.notify_partner(new, 'Pesanan baru',
        'Rp ' || replace(to_char(private.food_price(new.products), 'FM999,999,999,999'), ',', '.')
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

-- As before, plus what claiming the order takes from the balance.
drop function public.courier_pool();
create function public.courier_pool()
returns table (id uuid, partner_name text, delivery_fee numeric, amount numeric)
language sql stable security definer set search_path = ''
as $$
  select o.id, o.partner_name, o.delivery_fee,
    case when (select private.balance_active()) then o.total_amount - o.delivery_fee else 0 end
  from public.orders o
  where o.status = 'ACCEPTED' and o.fulfillment = 'NEEDS_DRIVER' and o.driver_id is null
    and (select private.is_approved_driver())
  order by o.created_at desc
$$;

-- As before, but not while Mapalus still owes them money, or they owe Mapalus.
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

  -- The locks make a top-up or payout being recorded right now finish first.
  perform 1 from public.drivers where id = v_uid for update;
  perform 1 from public.partners where id = v_partner_id for update;
  if exists (select 1 from public.balance_entries where driver_id = v_uid having sum(amount) <> 0)
     or (exists (select 1 from public.balance_entries where partner_id = v_partner_id having sum(amount) <> 0)
       and not exists (select 1 from public.profiles where partner_id = v_partner_id and id <> v_uid)) then
    raise exception 'balance_left';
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

-- ── What an admin records ─────────────────────────────────────────────────

-- For one courier or one shop. A payout is given as a positive amount.
create function public.record_balance(
  p_id uuid,
  p_kind text, -- TOP_UP | PAYOUT | CORRECTION
  p_amount numeric,
  p_driver_id text default null,
  p_partner_id uuid default null,
  p_reference text default '',
  p_note text default ''
)
returns public.balance_entries
language plpgsql security definer set search_path = ''
as $$
declare
  v_entry public.balance_entries;
  v_amount numeric := case when p_kind = 'PAYOUT' then -p_amount else p_amount end;
  v_reference text := upper(regexp_replace(coalesce(p_reference, ''), '\s', '', 'g'));
  v_left numeric;
begin
  perform private.require_admin();
  if p_id is null or p_kind is null or p_kind not in ('TOP_UP', 'PAYOUT', 'CORRECTION') then
    raise exception 'balance_entry_invalid';
  end if;

  -- One at a time for each owner, and not while they claim or delete their account.
  if p_driver_id is not null and p_partner_id is null then
    perform 1 from public.drivers where id = p_driver_id for no key update;
  elsif p_partner_id is not null and p_driver_id is null and p_kind <> 'TOP_UP' then
    perform 1 from public.partners where id = p_partner_id for no key update;
  else
    raise exception 'balance_entry_invalid';
  end if;
  if not found then
    raise exception 'balance_entry_invalid';
  end if;

  -- A retry after a lost response gets the line it already made.
  select * into v_entry from public.balance_entries where id = p_id;
  if found then
    if (v_entry.kind, v_entry.amount, v_entry.reference) is distinct from (p_kind, v_amount, v_reference)
       or v_entry.driver_id is distinct from p_driver_id or v_entry.partner_id is distinct from p_partner_id then
      raise exception 'already_recorded';
    end if;
    return v_entry;
  end if;

  if p_amount is null or p_amount <> trunc(p_amount) or p_amount = 0 or abs(p_amount) > 100000000
     or (p_kind = 'TOP_UP' and p_amount not between 50000 and 1000000)
     or (p_kind = 'PAYOUT' and p_amount < 0) then
    raise exception 'balance_amount_invalid';
  end if;
  if p_kind = 'CORRECTION' and coalesce(trim(p_note), '') = '' then
    raise exception 'reason_required';
  end if;
  if p_kind <> 'CORRECTION' and v_reference = '' then
    raise exception 'reference_required';
  end if;
  if exists (select 1 from public.balance_entries where kind = p_kind and reference = v_reference and reference <> '') then
    raise exception 'reference_used';
  end if;

  if p_kind = 'PAYOUT' then
    select coalesce(sum(amount), 0) into v_left from public.balance_entries
    where driver_id = p_driver_id or partner_id = p_partner_id;
    if v_left < p_amount then
      raise exception 'balance_too_low' using detail = (p_amount - v_left)::text;
    end if;
  end if;

  insert into public.balance_entries (id, driver_id, partner_id, kind, amount, reference, note)
  values (p_id, p_driver_id, p_partner_id, p_kind, v_amount, v_reference, coalesce(trim(p_note), ''))
  returning * into v_entry;
  return v_entry;
end
$$;

-- The customer did not pay. Mapalus bears it: the courier gets the cut and the ongkir, the shop keeps its money.
create function public.close_unpaid_order(p_id uuid, p_reason text)
returns public.orders
language plpgsql security definer set search_path = ''
as $$
declare
  v_order public.orders;
begin
  perform private.require_admin();
  if coalesce(trim(p_reason), '') = '' then
    raise exception 'reason_required';
  end if;
  update public.orders
  set status = 'CANCELED', cancel_reason = trim(p_reason), last_update = now()
  where id = p_id and status in ('IN_TRANSIT', 'DELIVERED') and driver_id is not null
  returning * into v_order;
  return private.order_or_raise(v_order);
end
$$;

revoke execute on function
  private.balance_active(), private.food_price(jsonb), private.move_balance(),
  private.add_order_entry(public.orders, text, numeric, text, uuid),
  public.balances(), public.courier_pool(), public.close_unpaid_order(uuid, text),
  public.record_balance(uuid, text, numeric, text, uuid, text, text)
  from public, anon, authenticated;
grant execute on function
  public.balances(), public.courier_pool(), public.close_unpaid_order(uuid, text),
  public.record_balance(uuid, text, numeric, text, uuid, text, text)
  to authenticated;
