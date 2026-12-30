-- A courier or a shop asks for their balance in the app. An admin approves it, which takes it from the balance,
-- then transfers it by hand and records that (ADR-0019).

create table public.withdrawals (
  id uuid primary key, -- made by the app, so a retry cannot ask twice
  -- No foreign key, as on balance_entries: the row stays when the courier deletes their account.
  driver_id text,
  partner_id uuid references public.partners,
  name text not null, -- of the courier or shop, as it was
  phone text not null,
  amount numeric(12, 0) not null check (amount > 0),
  bank text not null,
  account_number text not null,
  account_owner text not null,
  status text not null default 'PENDING' check (status in ('PENDING', 'APPROVED', 'PAID', 'REJECTED')),
  reference text not null default '', -- of the bank transfer, once paid
  reason text not null default '', -- once rejected
  seen boolean not null default false, -- whoever asked has read how it ended
  settled_by text,
  settled_at timestamptz,
  created_at timestamptz not null default now(),
  check (num_nonnulls(driver_id, partner_id) = 1),
  check (case status
    when 'PAID' then settled_at is not null and reference <> ''
    when 'REJECTED' then settled_at is not null and reason <> ''
    else settled_at is null
  end)
);
-- One at a time.
create unique index on public.withdrawals (coalesce(driver_id, partner_id::text)) where status in ('PENDING', 'APPROVED');
create unique index on public.withdrawals (reference) where reference <> '';
create index on public.withdrawals (driver_id, created_at desc);
create index on public.withdrawals (partner_id, created_at desc);
create index on public.withdrawals (status, created_at desc);

alter table public.withdrawals enable row level security;
revoke all on public.withdrawals from anon, authenticated;
grant select, update (seen) on public.withdrawals to authenticated;
grant all on public.withdrawals to service_role;
create policy "own withdrawals, and admin" on public.withdrawals for select to authenticated
  using (
    driver_id = (select private.uid())
    or partner_id = (select private.my_partner_id())
    or (select private.is_admin())
  );
create policy "whoever asked has seen how it ended" on public.withdrawals for update to authenticated
  using (
    status in ('PAID', 'REJECTED')
    and (driver_id = (select private.uid()) or partner_id = (select private.my_partner_id()))
  )
  with check (driver_id = (select private.uid()) or partner_id = (select private.my_partner_id()));
alter publication supabase_realtime add table public.withdrawals;

-- The approval takes the money, and a rejection after it gives it back. `reference` is the withdrawal, so
-- neither can happen twice.
alter table public.balance_entries drop constraint balance_entries_check1;
alter table public.balance_entries add constraint balance_entries_kind_check check (case
  when kind in ('TOP_UP', 'RELEASE', 'UNPAID_RETURN', 'UNPAID_DELIVERY') then driver_id is not null and amount > 0
  when kind = 'CLAIM' then driver_id is not null and amount < 0
  when kind = 'SALE' then partner_id is not null and amount > 0
  when kind = 'COMMISSION' then partner_id is not null and amount < 0
  when kind in ('PAYOUT', 'WITHDRAWAL') then amount < 0
  when kind = 'WITHDRAWAL_RETURN' then amount > 0
  else kind = 'CORRECTION'
end);

create function private.balance_of(p_driver_id text, p_partner_id uuid)
returns numeric language sql stable set search_path = ''
as $$
  select coalesce(sum(amount), 0) from public.balance_entries where driver_id = p_driver_id or partner_id = p_partner_id
$$;

-- Takes nothing yet, so the money can still be spent on an order until an admin approves. A suspended courier
-- and a shop that is switched off may ask too: the money is theirs.
create function public.request_withdrawal(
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
  return v_row;
end
$$;

-- For the admin's steps. The owner first, as delete_my_account() and a claim do, so none waits for another in a circle.
create function private.lock_withdrawal(p_id uuid)
returns public.withdrawals
language plpgsql security definer set search_path = ''
as $$
declare
  v_row public.withdrawals;
begin
  select * into v_row from public.withdrawals where id = p_id;
  if not found then
    raise exception 'withdrawal_not_found';
  end if;
  perform 1 from public.drivers where id = v_row.driver_id for no key update;
  perform 1 from public.partners where id = v_row.partner_id for no key update;
  select * into v_row from public.withdrawals where id = p_id for update;
  return v_row;
end
$$;

-- Before the transfer: from here on the money cannot be spent any more.
create function public.approve_withdrawal(p_id uuid)
returns public.withdrawals
language plpgsql security definer set search_path = ''
as $$
declare
  v_row public.withdrawals;
  v_left numeric;
begin
  perform private.require_admin();
  v_row := private.lock_withdrawal(p_id);
  if v_row.status = 'APPROVED' then
    return v_row; -- a retry after a lost answer
  end if;
  if v_row.status <> 'PENDING' then
    raise exception 'withdrawal_settled';
  end if;
  v_left := private.balance_of(v_row.driver_id, v_row.partner_id);
  if v_left < v_row.amount then
    raise exception 'balance_too_low' using detail = (v_row.amount - v_left)::text;
  end if;

  insert into public.balance_entries (driver_id, partner_id, kind, amount, reference)
  values (v_row.driver_id, v_row.partner_id, 'WITHDRAWAL', -v_row.amount, p_id::text);
  update public.withdrawals set status = 'APPROVED' where id = p_id returning * into v_row;
  return v_row;
end
$$;

-- To the courier, or to everyone of the shop. Goes out as a push too: the account number stays out of it, because
-- it shows on a locked phone, and a push takes no nulls.
create function private.notify_withdrawal(p_row public.withdrawals, p_title text, p_body text)
returns void language sql set search_path = ''
as $$
  insert into public.notifications (user_id, app, type, title, body, payload)
  select id, 'partner', 'system', p_title,
    'Rp ' || replace(to_char(p_row.amount, 'FM999,999,999,999'), ',', '.') || ' ' || p_body,
    jsonb_strip_nulls(jsonb_build_object('type', 'withdrawal', 'withdrawal_id', p_row.id, 'partner_id', p_row.partner_id))
  from public.profiles where id = p_row.driver_id or partner_id = p_row.partner_id
$$;

-- An admin has transferred the money.
create function public.complete_withdrawal(p_id uuid, p_reference text)
returns public.withdrawals
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_admin();
  v_row public.withdrawals;
  v_reference text := upper(regexp_replace(coalesce(p_reference, ''), '\s', '', 'g')); -- as in record_balance()
begin
  if v_reference = '' then
    raise exception 'reference_required';
  end if;
  v_row := private.lock_withdrawal(p_id);
  if v_row.status = 'PAID' and v_row.reference = v_reference then
    return v_row; -- a retry after a lost answer
  end if;
  if v_row.status = 'PENDING' then
    raise exception 'withdrawal_not_approved';
  elsif v_row.status <> 'APPROVED' then
    raise exception 'withdrawal_settled';
  end if;
  if exists (select 1 from public.withdrawals where reference = v_reference)
     or exists (select 1 from public.balance_entries where kind = 'PAYOUT' and reference = v_reference) then
    raise exception 'reference_used';
  end if;

  update public.withdrawals
  set status = 'PAID', reference = v_reference, settled_by = v_uid, settled_at = now()
  where id = p_id returning * into v_row;
  perform private.notify_withdrawal(v_row, 'Penarikan saldo berhasil', 'sudah ditransfer ke rekening ' || v_row.bank || ' kamu.');
  return v_row;
end
$$;

-- Also after the approval, when the bank refuses the transfer.
create function public.reject_withdrawal(p_id uuid, p_reason text)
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

  if v_row.status = 'APPROVED' then
    insert into public.balance_entries (driver_id, partner_id, kind, amount, reference)
    values (v_row.driver_id, v_row.partner_id, 'WITHDRAWAL_RETURN', v_row.amount, p_id::text);
  end if;
  update public.withdrawals
  set status = 'REJECTED', reason = v_reason, settled_by = v_uid, settled_at = now()
  where id = p_id returning * into v_row;
  perform private.notify_withdrawal(v_row, 'Penarikan saldo ditolak', 'tidak jadi ditarik dan ada di saldo kamu. Alasan: ' || v_reason);
  return v_row;
end
$$;

-- The other way round of the check in complete_withdrawal(): one transfer is not recorded a second time as a payout.
create function private.check_payout_reference()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select 1 from public.withdrawals where reference = new.reference) then
    raise exception 'reference_used';
  end if;
  return new;
end
$$;
create trigger check_payout_reference before insert on public.balance_entries
  for each row when (new.kind = 'PAYOUT' and new.reference <> '') execute function private.check_payout_reference();

-- Runs inside delete_my_account(), which has locked the courier and the shop, for a courier and for the last account
-- of a shop. Money on its way is waited for; a request nobody approved took nothing, so it just ends. The amounts
-- stay, without whose they were.
create function private.leave_withdrawals()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_partner_id uuid := case when not exists (
    select 1 from public.profiles where partner_id = old.partner_id and id <> old.id) then old.partner_id end;
begin
  if exists (select 1 from public.withdrawals
      where (driver_id = old.id or partner_id = v_partner_id) and status = 'APPROVED') then
    raise exception 'balance_left';
  end if;
  update public.withdrawals set status = 'REJECTED', reason = 'Akun dihapus', settled_at = now()
  where (driver_id = old.id or partner_id = v_partner_id) and status = 'PENDING';
  update public.withdrawals set name = '', phone = '', bank = '', account_number = '', account_owner = ''
  where driver_id = old.id or partner_id = v_partner_id;
  return old;
end
$$;
create trigger leave_withdrawals before delete on public.profiles
  for each row execute function private.leave_withdrawals();

-- As before, but `owed` still counts money that was approved and not transferred yet.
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
    order by place limit p_limit
  )
  select jsonb_build_object(
    'owed', (select coalesce(sum(greatest(s.amount + coalesce(w.amount, 0), 0)), 0)
      from sums s left join public.withdrawals w
        on (w.driver_id = s.driver_id or w.partner_id = s.partner_id) and w.status = 'APPROVED'),
    'accounts', (select coalesce(jsonb_agg(to_jsonb(page) - 'place' order by place), '[]') from page))
$$;

revoke execute on function
  private.balance_of(text, uuid), private.lock_withdrawal(uuid), private.notify_withdrawal(public.withdrawals, text, text),
  private.check_payout_reference(), private.leave_withdrawals(),
  public.request_withdrawal(uuid, numeric, text, text, text, uuid), public.approve_withdrawal(uuid),
  public.complete_withdrawal(uuid, text), public.reject_withdrawal(uuid, text)
  from public, anon, authenticated;
grant execute on function
  public.request_withdrawal(uuid, numeric, text, text, text, uuid), public.approve_withdrawal(uuid),
  public.complete_withdrawal(uuid, text), public.reject_withdrawal(uuid, text)
  to authenticated;
