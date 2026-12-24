-- Tables, grants and row access. Plan: docs/SUPABASE_MIGRATION_PLAN.md §5 and §6.
-- User keys are Firebase uids (text) and reference profiles, never auth.users.
-- Money is whole rupiah. Status strings match the @JsonValue strings in the Dart enums.

create table public.partners (
  id uuid primary key default gen_random_uuid(),
  name text not null check (name <> ''),
  image text not null default '',
  open_hour text not null default '',
  close_hour text not null default '',
  location jsonb,
  description text not null default '',
  phone text not null default '',
  category text not null default '',
  is_active boolean not null default true,
  rating numeric(3, 2) not null default 0,
  created_at timestamptz not null default now()
);

create table public.profiles (
  id text primary key,
  name text not null check (name <> ''),
  -- Contact details typed by the user. Never authorize on them.
  phone text not null default '',
  email text not null default '',
  partner_id uuid references public.partners on delete set null,
  profile_image text not null default '',
  date_of_birth date,
  gender text,
  notify_orders boolean not null default true,
  notify_promo boolean not null default true,
  preferred_payment_method text,
  created_at timestamptz not null default now()
);

-- Filled by hand. No link to profiles: an admin account never registers in an app.
create table public.admins (
  user_id text primary key
);

-- The verified login that may run a partner (ADR-0009). Redeemed by claim_profile().
create table public.partner_invites (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners on delete cascade,
  phone text unique check (phone ~ '^\+[1-9][0-9]{7,14}$'),
  email text unique check (email = lower(email) and email like '%_@_%'),
  claimed_by text references public.profiles on delete set null,
  created_at timestamptz not null default now(),
  check (phone is not null or email is not null)
);

create table public.products (
  id uuid primary key default gen_random_uuid(),
  partner_id uuid not null references public.partners on delete cascade,
  name text not null check (name <> ''),
  description text not null default '',
  image text not null default '',
  category text not null default '',
  price numeric(12, 0) not null default 0 check (price >= 0),
  minimum_price numeric(12, 0) not null default 0 check (minimum_price >= 0),
  custom_price boolean not null default false,
  weight numeric not null default 0 check (weight >= 0 and weight < 'Infinity'), -- grams
  status text not null default 'AVAILABLE' check (status in ('AVAILABLE', 'UNAVAILABLE')),
  type text check (type in ('FOOD', 'GROCERY', 'LAUNDRY')),
  unit text check (unit in ('SERVE', 'KILOGRAM')),
  stock_count integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.drivers (
  id text primary key references public.profiles on delete cascade,
  name text not null check (name <> ''),
  phone text not null default '',
  image text not null default '',
  vehicle text not null default '',
  plate text not null default '',
  status text not null default 'PENDING' check (status in ('PENDING', 'APPROVED', 'SUSPENDED')),
  rating numeric(3, 2) not null default 0,
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  decided_by text not null default ''
);

create table public.orders (
  id uuid primary key, -- made by the app and reused on retry, so a retry cannot order twice
  consumer_id text references public.profiles on delete set null,
  partner_id uuid not null references public.partners,
  driver_id text references public.drivers on delete set null,
  status text not null default 'PLACED' check (status in
    ('PLACED', 'ACCEPTED', 'CLAIMED', 'IN_TRANSIT', 'DELIVERED', 'FINISHED', 'REJECTED', 'CANCELED')),
  fulfillment text not null default 'SELF_DELIVER' check (fulfillment in ('SELF_DELIVER', 'NEEDS_DRIVER')),
  total_amount numeric(12, 0) not null,
  delivery_fee numeric(12, 0) not null,
  partner_name text not null,
  driver_name text not null default '',
  driver_phone text not null default '',
  note text not null default '',
  cancel_reason text not null default '',
  -- Snapshots, shaped like the Dart models.
  products jsonb not null,
  order_by jsonb not null, -- only id, name, phone: the merchant and courier can read it
  payment jsonb not null,
  delivery jsonb not null,
  voucher jsonb,
  rating jsonb,
  created_at timestamptz not null default now(),
  last_update timestamptz not null default now(),
  confirmed_at timestamptz,
  claimed_at timestamptz,
  picked_up_at timestamptz,
  delivered_at timestamptz,
  finished_at timestamptz,
  check (status not in ('CLAIMED', 'IN_TRANSIT') or driver_id is not null)
);

create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  user_id text not null default private.uid() references public.profiles on delete cascade,
  label text not null default '',
  address text not null default '',
  detail text not null default '',
  is_primary boolean not null default false,
  lat double precision not null default 0,
  lng double precision not null default 0,
  created_at timestamptz not null default now()
);

create table public.vouchers (
  code text primary key check (code = upper(trim(code)) and code <> ''),
  description text not null default '',
  discount numeric not null check (discount > 0 and discount <= 1), -- fraction of the subtotal
  minimum_order numeric(12, 0) not null default 0,
  maximum_discount numeric(12, 0) not null default 0, -- 0 = no cap
  is_active boolean not null default true,
  expires_at timestamptz
);

create table public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id text not null references public.profiles on delete cascade,
  app text not null check (app in ('consumer', 'partner')),
  type text not null default 'system' check (type in ('order_update', 'promo', 'system')),
  title text not null,
  body text not null,
  payload jsonb not null default '{}',
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.device_tokens (
  token text primary key check (token <> ''),
  user_id text not null references public.profiles on delete cascade,
  app text not null check (app in ('consumer', 'partner')),
  updated_at timestamptz not null default now()
);

create table public.app_config (
  key text primary key,
  value jsonb not null
);

-- ── Indexes ───────────────────────────────────────────────────────────────

create index on public.orders (partner_id, created_at);
create index on public.orders (consumer_id, created_at);
create index on public.orders (driver_id);
create index orders_pool_idx on public.orders (created_at)
  where status = 'ACCEPTED' and fulfillment = 'NEEDS_DRIVER' and driver_id is null;
create index on public.orders (status, delivered_at);
create index on public.orders (status, claimed_at);
create index on public.products (partner_id);
create index on public.notifications (user_id, created_at desc);
create index on public.profiles (partner_id);
create index on public.partner_invites (partner_id);
create index on public.partner_invites (claimed_by);
create index on public.device_tokens (user_id);
create index on public.addresses (user_id);
create unique index addresses_one_primary on public.addresses (user_id) where is_primary;

-- ── Who is asking ─────────────────────────────────────────────────────────
-- Security definer, because the tables they read are hidden from the caller. Policies call them
-- as (select …) so they run once per query, not once per row.

create function private.is_admin()
returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.admins where user_id = private.uid()) $$;

create function private.my_partner_id()
returns uuid language sql stable security definer set search_path = ''
as $$ select partner_id from public.profiles where id = private.uid() $$;

create function private.is_approved_driver()
returns boolean language sql stable security definer set search_path = ''
as $$ select exists (select 1 from public.drivers where id = private.uid() and status = 'APPROVED') $$;

revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function
  private.uid(), private.is_admin(), private.my_partner_id(), private.is_approved_driver()
  to authenticated;

-- ── Grants ────────────────────────────────────────────────────────────────
-- Local databases grant everything on new tables by default and hosted ones may not, so start from
-- nothing. bridge_check has its own grants and is dropped later.

revoke all on
  public.partners, public.profiles, public.admins, public.partner_invites, public.products,
  public.drivers, public.orders, public.addresses, public.vouchers, public.notifications,
  public.device_tokens, public.app_config
  from public, anon, authenticated;
grant all on all tables in schema public to service_role;

grant select on public.partners, public.products, public.app_config to anon, authenticated;
grant select on public.profiles, public.drivers, public.orders, public.notifications,
  public.device_tokens to authenticated;

grant update (name, image, open_hour, close_hour, location, description, phone, category)
  on public.partners to authenticated;
grant update (name, phone, email, profile_image, date_of_birth, gender, notify_orders, notify_promo,
  preferred_payment_method) on public.profiles to authenticated;
grant insert (id, partner_id, name, description, image, category, price, minimum_price, custom_price,
  weight, status, type, unit, stock_count) on public.products to authenticated;
grant update (name, description, image, category, price, minimum_price, custom_price, weight, status,
  type, unit, stock_count) on public.products to authenticated;
grant delete on public.products to authenticated;
grant insert (id, name, phone, image, vehicle, plate) on public.drivers to authenticated;
grant update (name, phone, image, vehicle, plate) on public.drivers to authenticated;
grant select, delete on public.addresses to authenticated;
grant insert (id, label, address, detail, is_primary, lat, lng),
  update (label, address, detail, is_primary, lat, lng) on public.addresses to authenticated;
grant update (is_read), delete on public.notifications to authenticated;
grant delete on public.device_tokens to authenticated;
grant insert, update on public.app_config to authenticated;

-- ── Row access ────────────────────────────────────────────────────────────
-- admins, partner_invites and vouchers have no policy and no grant: nobody reads them directly.

alter table public.partners enable row level security;
alter table public.profiles enable row level security;
alter table public.admins enable row level security;
alter table public.partner_invites enable row level security;
alter table public.products enable row level security;
alter table public.drivers enable row level security;
alter table public.orders enable row level security;
alter table public.addresses enable row level security;
alter table public.vouchers enable row level security;
alter table public.notifications enable row level security;
alter table public.device_tokens enable row level security;
alter table public.app_config enable row level security;

-- Guests have no access to the private schema, so their policy cannot share the signed-in one.
create policy "guests see active partners" on public.partners
  for select to anon using (is_active);
create policy "users see active partners, their own, or all as admin" on public.partners
  for select to authenticated
  using (is_active or id = (select private.my_partner_id()) or (select private.is_admin()));
create policy "owner or admin edits a partner" on public.partners
  for update to authenticated
  using (id = (select private.my_partner_id()) or (select private.is_admin()))
  with check (id = (select private.my_partner_id()) or (select private.is_admin()));

-- The subquery is filtered by the policies on partners.
create policy "products of visible partners" on public.products
  for select to anon, authenticated
  using (partner_id in (select id from public.partners));
create policy "owner adds products" on public.products
  for insert to authenticated with check (partner_id = (select private.my_partner_id()));
create policy "owner edits products" on public.products
  for update to authenticated
  using (partner_id = (select private.my_partner_id()))
  with check (partner_id = (select private.my_partner_id()));
create policy "owner deletes products" on public.products
  for delete to authenticated using (partner_id = (select private.my_partner_id()));

create policy "everyone reads config" on public.app_config
  for select to anon, authenticated using (true);
create policy "admin adds config" on public.app_config
  for insert to authenticated with check ((select private.is_admin()));
create policy "admin edits config" on public.app_config
  for update to authenticated
  using ((select private.is_admin())) with check ((select private.is_admin()));

create policy "own profile, or admin" on public.profiles
  for select to authenticated using (id = (select private.uid()) or (select private.is_admin()));
create policy "edit own profile" on public.profiles
  for update to authenticated
  using (id = (select private.uid())) with check (id = (select private.uid()));

create policy "own courier record, or admin" on public.drivers
  for select to authenticated using (id = (select private.uid()) or (select private.is_admin()));
create policy "register self as courier" on public.drivers
  for insert to authenticated with check (id = (select private.uid()));
create policy "edit own courier record" on public.drivers
  for update to authenticated
  using (id = (select private.uid())) with check (id = (select private.uid()));

create policy "parties to the order, admin, and couriers for the pool" on public.orders
  for select to authenticated
  using (
    consumer_id = (select private.uid())
    or partner_id = (select private.my_partner_id())
    or driver_id = (select private.uid())
    or (select private.is_admin())
    or (status = 'ACCEPTED' and fulfillment = 'NEEDS_DRIVER' and driver_id is null
        and (select private.is_approved_driver()))
  );

create policy "own addresses" on public.addresses
  for all to authenticated
  using (user_id = (select private.uid())) with check (user_id = (select private.uid()));

create policy "read own notifications" on public.notifications
  for select to authenticated using (user_id = (select private.uid()));
create policy "mark own notifications" on public.notifications
  for update to authenticated
  using (user_id = (select private.uid())) with check (user_id = (select private.uid()));
create policy "delete own notifications" on public.notifications
  for delete to authenticated using (user_id = (select private.uid()));

create policy "read own devices" on public.device_tokens
  for select to authenticated using (user_id = (select private.uid()));
create policy "remove own devices" on public.device_tokens
  for delete to authenticated using (user_id = (select private.uid()));

-- Marking one address as Utama unmarks the previous one.
create function private.single_primary_address()
returns trigger language plpgsql set search_path = ''
as $$
begin
  update public.addresses set is_primary = false
  where user_id = new.user_id and id <> new.id and is_primary;
  return new;
end
$$;
revoke execute on function private.single_primary_address() from public, anon, authenticated;

create trigger single_primary_address
  before insert or update of is_primary on public.addresses
  for each row when (new.is_primary) execute function private.single_primary_address();

-- ── Realtime and settings every environment needs ─────────────────────────

alter publication supabase_realtime
  add table public.orders, public.partners, public.products, public.drivers, public.notifications;

-- delivery_time has the same values as DeliveryTimeConfig.fallback(). The fee is the starting tariff:
-- Rp 2,000 per started km plus Rp 1,000 per started kg. Without that row place_order refuses.
insert into public.app_config (key, value) values ('delivery_time', '{
  "operating_hours": {"open": "08:00", "close": "19:00"},
  "slots": {
    "now": {"enabled": true, "discount": 0},
    "morning": {"enabled": true, "discount": 0.10, "start": "08:00", "end": "11:00"},
    "noon": {"enabled": true, "discount": 0, "start": "11:00", "end": "15:00"},
    "afternoon": {"enabled": true, "discount": 0.05, "start": "15:00", "end": "19:00"}
  }
}'),
('delivery_fee', '{"distance_price": 2000, "distance_unit": 1, "weight_price": 1000, "weight_unit": 1}');
