-- A courier transfers money to Mapalus and asks in the app for it to be added to their balance, with a photo of the
-- proof. An admin checks the bank account and confirms it (ADR-0020). Only then does the balance go up.

create table public.top_ups (
  id uuid primary key, -- made by the app, so a retry cannot ask twice; also the id of the balance line it becomes
  -- No foreign key, as on balance_entries: the row stays when the courier deletes their account.
  driver_id text not null,
  name text not null, -- of the courier, as it was
  phone text not null,
  amount numeric(12, 0) not null check (amount between 50000 and 1000000), -- as in record_balance()
  status text not null default 'PENDING' check (status in ('PENDING', 'CONFIRMED', 'REJECTED')),
  reason text not null default '', -- once rejected
  seen boolean not null default false, -- the courier has read how it ended
  settled_by text,
  settled_at timestamptz,
  created_at timestamptz not null default now(),
  check ((status = 'PENDING') = (settled_at is null)),
  check (status <> 'REJECTED' or reason <> '')
);
create unique index on public.top_ups (driver_id) where status = 'PENDING'; -- one at a time
create index on public.top_ups (driver_id, created_at desc);
create index on public.top_ups (status, created_at desc);

alter table public.top_ups enable row level security;
revoke all on public.top_ups from anon, authenticated;
grant select, update (seen) on public.top_ups to authenticated;
grant all on public.top_ups to service_role;
create policy "own top-ups, and admin" on public.top_ups for select to authenticated
  using (driver_id = (select private.uid()) or (select private.is_admin()));
create policy "the courier has seen how it ended" on public.top_ups for update to authenticated
  using (status <> 'PENDING' and driver_id = (select private.uid()))
  with check (driver_id = (select private.uid()));
alter publication supabase_realtime add table public.top_ups;

-- The proof of the transfer. Private, and one file for each courier: sent before the request, fixed while it waits, and
-- deleted by the console at the decision. Not only for couriers, so that one who deleted their account can still
-- delete the file; without a courier record it leads to nothing.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('transfer-proofs', 'transfer-proofs', false, 5242880, '{image/jpeg}');
create policy "courier manages own transfer proof until asked" on storage.objects
  for all to authenticated
  using (bucket_id = 'transfer-proofs'
    and name = (select private.uid()) || '/proof.jpg'
    and not exists (select 1 from public.top_ups where driver_id = (select private.uid()) and status = 'PENDING'));
create policy "admin opens transfer proofs" on storage.objects
  for select to authenticated using (bucket_id = 'transfer-proofs' and (select private.is_admin()));
-- Not one that belongs to a new request already.
create policy "admin deletes settled transfer proofs" on storage.objects
  for delete to authenticated using (bucket_id = 'transfer-proofs' and (select private.is_admin())
    and not exists (select 1 from public.top_ups where driver_id = (storage.foldername(name))[1] and status = 'PENDING'));

-- Adds nothing yet. A suspended courier may ask too, to pay what they owe.
create function public.request_top_up(p_id uuid, p_amount numeric)
returns public.top_ups
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
  v_name text;
  v_phone text;
  v_row public.top_ups;
begin
  -- Two requests at once wait for each other here.
  select name, phone into v_name, v_phone from public.drivers
  where id = v_uid and status <> 'PENDING' for no key update;
  if not found then
    raise exception 'balance_owner_not_found';
  end if;

  -- A retry after a lost answer gets the request it already made.
  select * into v_row from public.top_ups where id = p_id and driver_id = v_uid and amount = p_amount;
  if found then
    return v_row;
  end if;
  if exists (select 1 from public.top_ups where driver_id = v_uid and status = 'PENDING') then
    raise exception 'top_up_pending';
  end if;
  if p_amount is null or p_amount <> trunc(p_amount) or p_amount not between 50000 and 1000000 then
    raise exception 'balance_amount_invalid';
  end if;
  if not exists (select 1 from storage.objects
      where bucket_id = 'transfer-proofs' and name = v_uid || '/proof.jpg') then
    raise exception 'proof_required';
  end if;

  insert into public.top_ups (id, driver_id, name, phone, amount)
  values (p_id, v_uid, v_name, v_phone, p_amount) returning * into v_row;
  return v_row;
end
$$;

-- For the admin's steps. The courier first, as delete_my_account() and record_balance() do.
create function private.lock_top_up(p_id uuid)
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
  select * into v_row from public.top_ups where id = p_id for update;
  return v_row;
end
$$;

-- As private.notify_withdrawal().
create function private.notify_top_up(p_row public.top_ups, p_title text, p_body text)
returns void language sql set search_path = ''
as $$
  insert into public.notifications (user_id, app, type, title, body, payload)
  select id, 'partner', 'system', p_title,
    'Rp ' || replace(to_char(p_row.amount, 'FM999,999,999,999'), ',', '.') || ' ' || p_body,
    jsonb_build_object('type', 'top_up', 'top_up_id', p_row.id)
  from public.profiles where id = p_row.driver_id
$$;

-- An admin has seen the money on the bank account. record_balance() adds it, so a transfer that was recorded by hand
-- does not count a second time, and after a lost answer it is added once.
create function public.confirm_top_up(p_id uuid, p_reference text)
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
  perform public.record_balance(p_id, 'TOP_UP', v_row.amount, v_row.driver_id, null, p_reference);
  if v_row.status = 'CONFIRMED' then
    return v_row; -- a retry after a lost answer
  end if;
  update public.top_ups set status = 'CONFIRMED', settled_by = v_uid, settled_at = now()
  where id = p_id returning * into v_row;
  perform private.notify_top_up(v_row, 'Isi saldo berhasil', 'sudah masuk ke saldo kamu.');
  return v_row;
end
$$;

create function public.reject_top_up(p_id uuid, p_reason text)
returns public.top_ups
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid text := private.require_admin();
  v_row public.top_ups;
  v_reason text := trim(coalesce(p_reason, ''));
begin
  if v_reason = '' then
    raise exception 'reason_required';
  end if;
  v_row := private.lock_top_up(p_id);
  if v_row.status = 'REJECTED' and v_row.reason = v_reason then
    return v_row; -- a retry after a lost answer
  end if;
  if v_row.status <> 'PENDING' then
    raise exception 'top_up_settled';
  end if;
  update public.top_ups set status = 'REJECTED', reason = v_reason, settled_by = v_uid, settled_at = now()
  where id = p_id returning * into v_row;
  perform private.notify_top_up(v_row, 'Isi saldo ditolak', 'tidak masuk ke saldo kamu. Alasan: ' || v_reason);
  return v_row;
end
$$;

-- Runs inside delete_my_account(), which has locked the courier. Money that may be on its way in is waited for.
create function private.leave_top_ups()
returns trigger language plpgsql security definer set search_path = ''
as $$
begin
  if exists (select 1 from public.top_ups where driver_id = old.id and status = 'PENDING') then
    raise exception 'balance_left';
  end if;
  update public.top_ups set name = '', phone = '' where driver_id = old.id;
  return old;
end
$$;
create trigger leave_top_ups before delete on public.profiles
  for each row execute function private.leave_top_ups();

revoke execute on function
  private.lock_top_up(uuid), private.notify_top_up(public.top_ups, text, text), private.leave_top_ups(),
  public.request_top_up(uuid, numeric), public.confirm_top_up(uuid, text), public.reject_top_up(uuid, text)
  from public, anon, authenticated;
grant execute on function
  public.request_top_up(uuid, numeric), public.confirm_top_up(uuid, text), public.reject_top_up(uuid, text)
  to authenticated;
