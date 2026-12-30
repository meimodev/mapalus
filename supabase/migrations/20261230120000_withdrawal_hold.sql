-- A withdrawal leaves the balance when it is asked for, not when an admin approves it (ADR-0019), so the same money
-- can neither pay for an order nor be asked for twice while it waits.

create or replace function public.request_withdrawal(
  p_id uuid, p_amount numeric, p_bank text, p_account_number text, p_account_owner text,
  p_partner_id uuid default null -- the caller's shop; without it the caller asks as a courier
)
returns public.withdrawals
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_driver_id text := case when p_partner_id is null then v_uid end;
  v_name text;
  v_phone text;
  v_row public.withdrawals;
  v_bank text := trim(coalesce(p_bank, ''));
  v_number text := regexp_replace(coalesce(p_account_number, ''), '[\s.-]', '', 'g');
  v_owner text := trim(coalesce(p_account_owner, ''));
  v_left numeric;
begin
  -- Two requests at once wait for each other here.
  if p_partner_id is null then
    select name, phone into v_name, v_phone from public.drivers where id = v_uid for no key update;
  else
    select name, phone into v_name, v_phone from public.partners
    where id = p_partner_id and id = private.my_partner_id() for no key update;
  end if;
  if not found then
    raise exception 'balance_owner_not_found';
  end if;

  -- A retry after a lost answer gets the request it already made.
  select * into v_row from public.withdrawals
  where id = p_id and (driver_id = v_driver_id or partner_id = p_partner_id);
  if found and (v_row.amount, v_row.bank, v_row.account_number, v_row.account_owner)
      = (p_amount, v_bank, v_number, v_owner) then
    return v_row;
  end if;
  if exists (select 1 from public.withdrawals
      where (driver_id = v_driver_id or partner_id = p_partner_id) and status in ('PENDING', 'APPROVED')) then
    raise exception 'withdrawal_pending';
  end if;

  if p_amount is null or p_amount <> trunc(p_amount) or p_amount <= 0 then
    raise exception 'withdrawal_amount_invalid';
  end if;
  if v_bank = '' or length(v_bank) > 40 or v_owner = '' or length(v_owner) > 100
     or v_number !~ '^[0-9]{6,20}$' then
    raise exception 'bank_account_invalid';
  end if;
  v_left := private.balance_of(v_driver_id, p_partner_id);
  if v_left < p_amount then
    raise exception 'balance_too_low' using detail = (p_amount - v_left)::text;
  end if;

  insert into public.withdrawals (id, driver_id, partner_id, name, phone, amount, bank, account_number, account_owner)
  values (p_id, v_driver_id, p_partner_id, v_name, coalesce(v_phone, ''), p_amount, v_bank, v_number, v_owner)
  returning * into v_row;
  insert into public.balance_entries (driver_id, partner_id, kind, amount, reference)
  values (v_row.driver_id, v_row.partner_id, 'WITHDRAWAL', -v_row.amount, p_id::text);
  return v_row;
end
$$;

-- The admin agrees to it, before the transfer. The money was taken when it was asked for.
create or replace function public.approve_withdrawal(p_id uuid)
returns public.withdrawals
language plpgsql security definer set search_path = ''
as $$
declare
  v_row public.withdrawals;
begin
  perform private.require_admin();
  v_row := private.lock_withdrawal(p_id);
  if v_row.status = 'APPROVED' then
    return v_row; -- a retry after a lost answer
  end if;
  if v_row.status <> 'PENDING' then
    raise exception 'withdrawal_settled';
  end if;
  update public.withdrawals set status = 'APPROVED' where id = p_id returning * into v_row;
  return v_row;
end
$$;

-- Gives the money back, also after the approval, when the bank refuses the transfer.
create or replace function public.reject_withdrawal(p_id uuid, p_reason text)
returns public.withdrawals
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_admin();
  v_row public.withdrawals;
  v_reason text := trim(coalesce(p_reason, ''));
begin
  if v_reason = '' then
    raise exception 'reason_required';
  end if;
  v_row := private.lock_withdrawal(p_id);
  if v_row.status = 'REJECTED' and v_row.reason = v_reason then
    return v_row; -- a retry after a lost answer
  end if;
  if v_row.status not in ('PENDING', 'APPROVED') then
    raise exception 'withdrawal_settled';
  end if;

  insert into public.balance_entries (driver_id, partner_id, kind, amount, reference)
  values (v_row.driver_id, v_row.partner_id, 'WITHDRAWAL_RETURN', v_row.amount, p_id::text);
  update public.withdrawals
  set status = 'REJECTED', reason = v_reason, settled_by = v_uid, settled_at = now()
  where id = p_id returning * into v_row;
  perform private.notify_withdrawal(v_row, 'Penarikan saldo ditolak', 'sudah kembali ke saldo kamu. Alasan: ' || v_reason);
  return v_row;
end
$$;

-- Runs inside delete_my_account(), for a courier and for the last account of a shop. Money that is held or on its way
-- is waited for. The amounts stay, without whose they were.
create or replace function private.leave_withdrawals()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_partner_id uuid := case when not exists (
    select 1 from public.profiles where partner_id = old.partner_id and id <> old.id) then old.partner_id end;
begin
  if exists (select 1 from public.withdrawals
      where (driver_id = old.id or partner_id = v_partner_id) and status in ('PENDING', 'APPROVED')) then
    raise exception 'balance_left';
  end if;
  update public.withdrawals set name = '', phone = '', bank = '', account_number = '', account_owner = ''
  where driver_id = old.id or partner_id = v_partner_id;
  return old;
end
$$;

-- As before, but `owed` counts every request that was not transferred yet.
create or replace function public.balance_accounts(p_shops boolean, p_search text, p_limit integer)
returns jsonb language sql stable security invoker set search_path = ''
as $$
  with sums as materialized (
    select * from public.balances()
  ), accounts as (
    select d.id as driver_id, null::uuid as partner_id, d.name, d.phone, coalesce(s.amount, 0) as amount
    from public.drivers d left join sums s on s.driver_id = d.id
    where not p_shops and (d.status <> 'PENDING' or s.amount is not null)
    union all
    select null, p.id, p.name, p.phone, coalesce(s.amount, 0)
    from public.partners p left join sums s on s.partner_id = p.id
    where p_shops
  ), page as (
    select *, row_number() over (order by amount desc, name, driver_id, partner_id) as place from accounts
    where strpos(lower(name), lower(p_search)) > 0 or strpos(phone, p_search) > 0
      -- From its start only: an ID is random letters, so a short name would be found inside many.
      or starts_with(lower(driver_id), lower(p_search))
    order by place limit p_limit
  )
  select jsonb_build_object(
    'owed', (select coalesce(sum(greatest(s.amount + coalesce(w.amount, 0), 0)), 0)
      from sums s left join public.withdrawals w
        on (w.driver_id = s.driver_id or w.partner_id = s.partner_id) and w.status in ('PENDING', 'APPROVED')),
    'accounts', (select coalesce(jsonb_agg(to_jsonb(page) - 'place' order by place), '[]') from page))
$$;

-- Asked under the old rule: taken now, or ended where it was spent since. There is one open request per balance.
update public.withdrawals w set status = 'REJECTED', reason = 'Saldo tidak cukup', settled_at = now()
where status = 'PENDING' and private.balance_of(driver_id, partner_id) < amount;
insert into public.balance_entries (driver_id, partner_id, kind, amount, reference)
select driver_id, partner_id, 'WITHDRAWAL', -amount, id::text from public.withdrawals where status = 'PENDING';
