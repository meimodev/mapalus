-- Shops top up as couriers do (ADR-0020), for example to pay back what they owe after a refund.

alter table public.balance_entries drop constraint balance_entries_kind_check;
alter table public.balance_entries add constraint balance_entries_kind_check check (case
  when kind in ('RELEASE', 'UNPAID_RETURN', 'UNPAID_DELIVERY') then driver_id is not null and amount > 0
  when kind = 'CLAIM' then driver_id is not null and amount < 0
  when kind = 'SALE' then partner_id is not null and amount > 0
  when kind = 'COMMISSION' then partner_id is not null and amount < 0
  when kind in ('PAYOUT', 'WITHDRAWAL') then amount < 0
  when kind in ('TOP_UP', 'WITHDRAWAL_RETURN') then amount > 0
  else kind = 'CORRECTION'
end);

-- As before, but a shop can have a top-up too.
create or replace function public.record_balance(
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
  elsif p_partner_id is not null and p_driver_id is null then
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

-- ── The requests ──────────────────────────────────────────────────────────

alter table public.top_ups alter column driver_id drop not null;
alter table public.top_ups add column partner_id uuid; -- no foreign key either
alter table public.top_ups add constraint top_ups_owner_check check (num_nonnulls(driver_id, partner_id) = 1);
drop index public.top_ups_driver_id_idx;
create unique index on public.top_ups (coalesce(driver_id, partner_id::text)) where status = 'PENDING'; -- one at a time
create index on public.top_ups (partner_id, created_at desc);

drop policy "own top-ups, and admin" on public.top_ups;
create policy "own top-ups, and admin" on public.top_ups for select to authenticated
  using (
    driver_id = (select private.uid())
    or partner_id = (select private.my_partner_id())
    or (select private.is_admin())
  );
drop policy "the courier has seen how it ended" on public.top_ups;
create policy "whoever asked has seen how it ended" on public.top_ups for update to authenticated
  using (
    status <> 'PENDING'
    and (driver_id = (select private.uid()) or partner_id = (select private.my_partner_id()))
  )
  with check (driver_id = (select private.uid()) or partner_id = (select private.my_partner_id()));

-- One proof for each courier and each shop, in a folder with their id. `objects.name` in full: a top-up has a name too.
drop policy "courier manages own transfer proof until asked" on storage.objects;
create policy "own transfer proof until asked" on storage.objects
  for all to authenticated
  using (bucket_id = 'transfer-proofs'
    and (objects.name = (select private.uid()) || '/proof.jpg'
      or objects.name = (select private.my_partner_id()) || '/proof.jpg')
    and not exists (select 1 from public.top_ups t
      where coalesce(t.driver_id, t.partner_id::text) = (storage.foldername(objects.name))[1] and t.status = 'PENDING'));
drop policy "admin deletes settled transfer proofs" on storage.objects;
create policy "admin deletes settled transfer proofs" on storage.objects
  for delete to authenticated using (bucket_id = 'transfer-proofs' and (select private.is_admin())
    and not exists (select 1 from public.top_ups t
      where coalesce(t.driver_id, t.partner_id::text) = (storage.foldername(objects.name))[1] and t.status = 'PENDING'));

-- Adds nothing yet. A suspended courier may ask too, to pay what they owe.
drop function public.request_top_up(uuid, numeric);
create function public.request_top_up(
  p_id uuid, p_amount numeric,
  p_partner_id uuid default null -- the caller's shop; without it the caller asks as a courier
)
returns public.top_ups
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_driver_id text := case when p_partner_id is null then v_uid end;
  v_name text;
  v_phone text;
  v_row public.top_ups;
begin
  -- Two requests at once wait for each other here.
  if p_partner_id is null then
    select name, phone into v_name, v_phone from public.drivers
    where id = v_uid and status <> 'PENDING' for no key update;
  else
    select name, phone into v_name, v_phone from public.partners
    where id = p_partner_id and id = private.my_partner_id() for no key update;
  end if;
  if not found then
    raise exception 'balance_owner_not_found';
  end if;

  -- A retry after a lost answer gets the request it already made.
  select * into v_row from public.top_ups
  where id = p_id and (driver_id = v_driver_id or partner_id = p_partner_id) and amount = p_amount;
  if found then
    return v_row;
  end if;
  if exists (select 1 from public.top_ups
      where (driver_id = v_driver_id or partner_id = p_partner_id) and status = 'PENDING') then
    raise exception 'top_up_pending';
  end if;
  if p_amount is null or p_amount <> trunc(p_amount) or p_amount not between 50000 and 1000000 then
    raise exception 'balance_amount_invalid';
  end if;
  if not exists (select 1 from storage.objects
      where bucket_id = 'transfer-proofs' and name = coalesce(v_driver_id, p_partner_id::text) || '/proof.jpg') then
    raise exception 'proof_required';
  end if;

  insert into public.top_ups (id, driver_id, partner_id, name, phone, amount)
  values (p_id, v_driver_id, p_partner_id, v_name, coalesce(v_phone, ''), p_amount) returning * into v_row;
  return v_row;
end
$$;

-- As before, for the shop too.
create or replace function private.lock_top_up(p_id uuid)
returns public.top_ups
language plpgsql security definer set search_path = ''
as $$
declare
  v_row public.top_ups;
begin
  select * into v_row from public.top_ups where id = p_id;
  if not found then
    raise exception 'top_up_not_found';
  end if;
  perform 1 from public.drivers where id = v_row.driver_id for no key update;
  perform 1 from public.partners where id = v_row.partner_id for no key update;
  select * into v_row from public.top_ups where id = p_id for update;
  return v_row;
end
$$;

-- Everyone of the shop hears of it.
create or replace function private.notify_top_up(p_row public.top_ups, p_title text, p_body text)
returns void language sql set search_path = ''
as $$
  insert into public.notifications (user_id, app, type, title, body, payload)
  select id, 'partner', 'system', p_title,
    'Rp ' || replace(to_char(p_row.amount, 'FM999,999,999,999'), ',', '.') || ' ' || p_body,
    jsonb_strip_nulls(jsonb_build_object('type', 'top_up', 'top_up_id', p_row.id, 'partner_id', p_row.partner_id))
  from public.profiles where id = p_row.driver_id or partner_id = p_row.partner_id
$$;

create or replace function public.confirm_top_up(p_id uuid, p_reference text)
returns public.top_ups
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_admin();
  v_row public.top_ups := private.lock_top_up(p_id);
begin
  if v_row.status = 'REJECTED' then
    raise exception 'top_up_settled';
  end if;
  perform public.record_balance(p_id, 'TOP_UP', v_row.amount, v_row.driver_id, v_row.partner_id, p_reference);
  if v_row.status = 'CONFIRMED' then
    return v_row; -- a retry after a lost answer
  end if;
  update public.top_ups set status = 'CONFIRMED', settled_by = v_uid, settled_at = now()
  where id = p_id returning * into v_row;
  perform private.notify_top_up(v_row, 'Isi saldo berhasil', 'sudah masuk ke saldo kamu.');
  return v_row;
end
$$;

-- The last one of a shop leaves it with nothing on its way in.
create or replace function private.leave_top_ups()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_partner_id uuid := case when not exists (
    select 1 from public.profiles where partner_id = old.partner_id and id <> old.id) then old.partner_id end;
begin
  if exists (select 1 from public.top_ups
      where (driver_id = old.id or partner_id = v_partner_id) and status = 'PENDING') then
    raise exception 'balance_left';
  end if;
  update public.top_ups set name = '', phone = '' where driver_id = old.id or partner_id = v_partner_id;
  return old;
end
$$;

revoke execute on function public.request_top_up(uuid, numeric, uuid) from public, anon, authenticated;
grant execute on function public.request_top_up(uuid, numeric, uuid) to authenticated;
