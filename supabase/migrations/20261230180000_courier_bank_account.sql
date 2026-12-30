-- Where a courier's money goes: asked for at sign-up, checked by the admin, and offered when they withdraw (ADR-0019).
-- Only the courier and admins can read the record. Empty for a courier from before this.
alter table public.drivers
  add column bank text not null default '',
  add column account_number text not null default '',
  add column account_owner text not null default '',
  add constraint drivers_bank_account_whole check (
    (bank = '' and account_number = '' and account_owner = '')
    or (trim(bank) <> '' and account_number ~ '^\d{6,20}$' and trim(account_owner) <> '')),
  add constraint drivers_bank_account_short check (length(bank) <= 40 and length(account_owner) <= 100);

-- As the other details: the courier gives it once, and after that only an admin changes it.
grant insert (bank, account_number, account_owner), update (bank, account_number, account_owner)
  on public.drivers to authenticated;
