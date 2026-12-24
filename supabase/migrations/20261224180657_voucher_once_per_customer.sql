-- A customer may use a voucher code once. A rejected or cancelled order gives the use back.

create function private.voucher_used(p_code text, p_uid text, p_except uuid default null)
returns boolean language sql stable set search_path = ''
as $$
  select exists (
    select from public.orders
    where consumer_id = p_uid and voucher ->> 'code' = p_code
      and status not in ('REJECTED', 'CANCELED') and id is distinct from p_except)
$$;

create function private.use_voucher_once()
returns trigger language plpgsql set search_path = ''
as $$
begin
  -- Below its minimum order a voucher takes nothing off, so it is not used up.
  if new.total_amount = new.delivery_fee
     + (select sum((line ->> 'total_price')::numeric) from jsonb_array_elements(new.products) as line) then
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

create trigger use_voucher_once before insert on public.orders
  for each row when (new.voucher is not null) execute function private.use_voucher_once();

-- Same as before, plus the check, so the customer hears it when entering the code.
create or replace function public.redeem_voucher(p_code text)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_voucher public.vouchers;
begin
  v_voucher := private.valid_voucher(p_code);
  if v_voucher.code is null then
    raise exception 'voucher_invalid';
  end if;
  if private.voucher_used(v_voucher.code, v_uid) then
    raise exception 'voucher_used';
  end if;
  return to_jsonb(v_voucher) || jsonb_build_object('id', v_voucher.code);
end
$$;

revoke execute on function private.voucher_used(text, text, uuid), private.use_voucher_once()
  from public, anon, authenticated;
