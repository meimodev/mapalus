-- Local sample data for looking at the partner app and the admin console: every state of their screens.
-- Touches only its own `demo-` rows and starts them fresh, so load it again whenever they went stale:
--   supabase/demo.sh
-- Then open an app with integration_test/local_app.dart in apps/mapalus_partner or apps/super_admin.
begin;

-- Orders are put straight into their final state: no notices to couriers, no stock taken.
set local session_replication_role = replica;

create temp table shop on commit drop as
select ('20000000-0000-0000-0000-00000000000' || n)::uuid as id, n from generate_series(1, 5) n;

delete from public.balance_entries where driver_id like 'demo-%' or partner_id in (select id from shop);
delete from public.withdrawals where driver_id like 'demo-%' or partner_id in (select id from shop);
delete from public.top_ups where driver_id like 'demo-%' or partner_id in (select id from shop);
delete from public.order_declines where driver_id like 'demo-%';
delete from public.orders where partner_id in (select id from shop);
delete from public.products where partner_id in (select id from shop);
delete from public.notifications where user_id like 'demo-%';
delete from public.drivers where id like 'demo-%';
delete from public.profiles where id like 'demo-%';
delete from public.partner_invites where partner_id in (select id from shop);
delete from public.partners where id in (select id from shop);

insert into public.partners (id, name, category, open_hour, close_hour, description, phone, rating, is_active, location) values
  ('20000000-0000-0000-0000-000000000001', 'Dapur Tante Mia', 'Makanan', '08:00', '21:00', 'Masakan Manado rumahan', '+628120000001', 4.7, true, '{"latitude": 1.4748, "longitude": 124.8421, "place": "Jl. Sam Ratulangi 12, Manado", "detail": "Sebelah apotek"}'),
  ('20000000-0000-0000-0000-000000000002', 'Warung Baru', 'Makanan', '', '', '', '', 0, false, null),
  ('20000000-0000-0000-0000-000000000003', 'Laundry Wangi', 'Laundry', '08:00', '20:00', 'Cuci, setrika, antar', '+628120000003', 4.4, true, '{"latitude": 1.4590, "longitude": 124.8266, "place": "Bahu, Manado", "detail": ""}'),
  -- For the console: a shop nobody can call, and one that owes Mapalus.
  ('20000000-0000-0000-0000-000000000004', 'Kedai Tanpa Telepon', 'Makanan', '08:00', '21:00', '', '', 4.1, true, '{"latitude": 1.4712, "longitude": 124.8398, "place": "Sario, Manado", "detail": ""}'),
  ('20000000-0000-0000-0000-000000000005', 'Rumah Makan dan Katering Keluarga Besar Opa Karel Tuwaidan', 'Makanan', '07:00', '22:00', 'Katering untuk acara keluarga, kantor dan gereja, minimal sepuluh porsi', '+628120000005', 4.9, true, '{"latitude": 1.4769, "longitude": 124.8437, "place": "Wenang, Manado", "detail": ""}');

update public.partners set day_hours = '{"6": {"open": "09:00", "close": "15:00"}, "7": null}'
where id = '20000000-0000-0000-0000-000000000001';

insert into public.profiles (id, name, phone, partner_id) values
  ('demo-toko', 'Tante Mia', '+628120000001', '20000000-0000-0000-0000-000000000001'),
  ('demo-toko-baru', 'Warung Baru', '+628120000002', '20000000-0000-0000-0000-000000000002'),
  ('demo-laundry', 'Laundry Wangi', '+628120000003', '20000000-0000-0000-0000-000000000003'),
  ('demo-kurir', 'Kiki Rumondor', '+628130000001', null),
  ('demo-kurir-minus', 'Jefri Lasut', '+628130000002', null),
  ('demo-kurir-menunggu', 'Stenly Wowor', '+628130000003', null),
  ('demo-kurir-stop', 'Rio Mandagi', '+628130000004', null),
  ('demo-kurir-belum', 'Vivi Tumbel', '+628130000005', null),
  ('demo-kurir-siap', 'Meidy Pangkey', '+628130000007', null),
  ('demo-kurir-lama', 'Ferry Kalalo', '', null),
  ('demo-antre-1', 'Fransiska Wilhelmina Mangindaan-Rumengan', '+628130000011', null),
  ('demo-antre-2', 'Hendrik Pontoh', '+628130000012', null),
  ('demo-antre-3', 'Yolanda Sumual', '+628130000013', null),
  ('demo-antre-4', 'Novi Karundeng', '', null),
  ('demo-antre-5', 'Deddy Tular', '+628130000015', null),
  ('demo-pelanggan', 'Budi Santoso', '+628110000001', null);
-- `demo-baru` has no profile on purpose: that account still has to register.

insert into public.drivers (id, name, phone, vehicle, plate, status, rating) values
  ('demo-kurir', 'Kiki Rumondor', '+628130000001', 'Honda Beat', 'DB 1234 AB', 'APPROVED', 4.8),
  ('demo-kurir-minus', 'Jefri Lasut', '+628130000002', 'Yamaha Mio', 'DB 5678 CD', 'APPROVED', 0),
  ('demo-kurir-menunggu', 'Stenly Wowor', '+628130000003', 'Honda Vario', 'DB 9012 EF', 'PENDING', 0),
  ('demo-kurir-stop', 'Rio Mandagi', '+628130000004', 'Honda Supra', 'DB 3456 GH', 'SUSPENDED', 3.1);

-- The console's queue: more than its dashboard lists. demo.sh adds the ID photos: both for the first and for
-- demo-kurir-menunggu, only the KTP for the second. The third has files that fail to load, the others none.
insert into public.drivers (id, name, phone, vehicle, plate) values
  ('demo-antre-1', 'Fransiska Wilhelmina Mangindaan-Rumengan', '+628130000011', 'Honda Scoopy', 'DB 1122 KL'),
  ('demo-antre-2', 'Hendrik Pontoh', '+628130000012', 'Yamaha NMAX', 'DB 3344 MN'),
  ('demo-antre-3', 'Yolanda Sumual', '+628130000013', 'Suzuki Nex', 'DB 5566 OP'),
  ('demo-antre-4', 'Novi Karundeng', '', '', ''),
  ('demo-antre-5', 'Deddy Tular', '+628130000015', 'Honda Beat', 'DB 7788 QR');
insert into storage.objects (bucket_id, name)
select 'courier-ids', 'demo-antre-3/' || file from unnest('{ktp.jpg,selfie.jpg}'::text[]) file on conflict do nothing;

-- Approved before decisions were stamped, and never used the balance.
insert into public.drivers (id, name, status) values ('demo-kurir-lama', 'Ferry Kalalo', 'APPROVED');
update public.drivers set decided_by = 'admin@example.com',
  decided_at = now() - case id when 'demo-kurir' then interval '9 days' when 'demo-kurir-minus' then interval '3 days' else interval '2 hours' end
where id in ('demo-kurir', 'demo-kurir-minus', 'demo-kurir-stop');

-- The bank account of the sign-up; the others signed up before it was asked for. One is in another name.
update public.drivers d set bank = a.bank, account_number = a.number, account_owner = a.owner
from (values
  ('demo-kurir', 'BRI', '512301004567890', 'Kiki Rumondor'), ('demo-kurir-minus', 'BNI', '0287712345', 'Jefri Lasut'),
  ('demo-kurir-menunggu', 'Bank SulutGo', '01102030409999', 'Stenly Wowor'), ('demo-antre-1', 'BCA', '7890001112', 'Fransiska Wilhelmina Mangindaan-Rumengan'),
  ('demo-antre-2', 'BRI', '512301009876543', 'Ivonne Pontoh')
) a(id, bank, number, owner) where d.id = a.id;

-- Who the console opens as, and a login that a new shop cannot take: 0812 0000 001.
insert into public.admins values ('demo-admin') on conflict do nothing;
insert into public.partner_invites (partner_id, phone, claimed_by)
values ('20000000-0000-0000-0000-000000000001', '+628120000001', 'demo-toko');

-- The alarm rings for this one, for order 14, within a minute and then every 3 minutes until 19:00.
insert into public.drivers (id, name, phone, vehicle, plate, status, on_duty) values
  ('demo-kurir-siap', 'Meidy Pangkey', '+628130000007', 'Honda Revo', 'DB 7788 IJ', 'APPROVED', true);

insert into public.products (partner_id, name, description, category, type, unit, price, weight, stock_count, status, rating, image) values
  ('20000000-0000-0000-0000-000000000001', 'Nasi Cakalang', 'Cakalang suwir, sambal roa', 'Khas Manado', 'FOOD', 'SERVE', 25000, 400, 20, 'AVAILABLE', 4.8, 'https://picsum.photos/id/292/400'),
  ('20000000-0000-0000-0000-000000000001', 'Tinutuan', 'Bubur Manado dengan sayur', 'Khas Manado', 'FOOD', 'SERVE', 18000, 500, 3, 'AVAILABLE', 4.6, ''),
  ('20000000-0000-0000-0000-000000000001', 'Ikan Bakar Rica', 'Satu ekor, pedas', 'Seafood', 'FOOD', 'SERVE', 65000, 600, 0, 'AVAILABLE', 4.9, ''),
  ('20000000-0000-0000-0000-000000000001', 'Klappertaart', '', 'Kue & jajanan', 'FOOD', 'SERVE', 22000, 200, 15, 'UNAVAILABLE', 0, ''),
  ('20000000-0000-0000-0000-000000000001', 'Paket Nasi Kuning Komplit dengan Cakalang, Telur dan Sambal', 'Untuk acara', 'Khas Manado', 'FOOD', 'SERVE', 45000, 700, 50, 'AVAILABLE', 0, ''),
  ('20000000-0000-0000-0000-000000000001', 'Rica Segar', 'Cabai lokal', 'Bumbu', 'GROCERY', 'KILOGRAM', 60000, 1000, 10, 'AVAILABLE', 4.2, ''),
  ('20000000-0000-0000-0000-000000000003', 'Cuci kering + setrika', '', 'Laundry', 'LAUNDRY', 'KILOGRAM', 12000, 1000, 0, 'AVAILABLE', 4.5, ''),
  ('20000000-0000-0000-0000-000000000003', 'Express', 'Selesai hari ini', 'Laundry', 'LAUNDRY', 'KILOGRAM', 20000, 1000, 0, 'AVAILABLE', 0, ''),
  ('20000000-0000-0000-0000-000000000003', 'Setrika saja', '', 'Laundry', 'LAUNDRY', 'KILOGRAM', 6000, 1000, 0, 'UNAVAILABLE', 0, ''),
  ('20000000-0000-0000-0000-000000000004', 'Nasi Kuning', '', 'Khas Manado', 'FOOD', 'SERVE', 25000, 400, 30, 'AVAILABLE', 0, ''),
  ('20000000-0000-0000-0000-000000000005', 'Paket Katering', 'Per porsi', 'Khas Manado', 'FOOD', 'SERVE', 35000, 500, 100, 'AVAILABLE', 0, '');

-- One order with everything derived from its lines, the way place_order does it.
-- p_items: {"product name": quantity}. p_ago: how long ago it was placed.
create function pg_temp.add_order(
  p_n int, p_shop int, p_status text, p_ago interval, p_items jsonb, p_fee numeric,
  p_driver text default null, p_note text default '', p_reason text default '', p_voucher text default null,
  p_rate numeric default null, p_message text default '', p_old boolean default false
) returns void language plpgsql as $$
declare
  v_id uuid := (lpad(p_n::text, 8, 'de300000') || '-0000-0000-0000-000000000000')::uuid;
  v_at timestamptz := now() - p_ago;
  v_shop public.partners;
  v_driver public.drivers;
  v_voucher public.vouchers;
  v_lines jsonb;
  v_food numeric;
  v_total numeric;
  v_service numeric := case when p_old then 0 else 3000 end;
  -- Before balances, orders had no fee, no commission, and could be paid to the shop.
  v_rate numeric := case when p_old then 0 else 0.15 end;
  v_picked boolean := p_driver is not null and p_status <> 'CLAIMED';
begin
  select * into v_shop from public.partners where id = ('20000000-0000-0000-0000-00000000000' || p_shop)::uuid;
  select * into v_driver from public.drivers where id = p_driver;
  select * into v_voucher from public.vouchers where code = p_voucher;
  select jsonb_agg(jsonb_build_object(
           'product', to_jsonb(p) || jsonb_build_object('partner_name', v_shop.name),
           'quantity', i.value::numeric, 'total_price', round(p.price * i.value::numeric)) order by p.name),
         sum(round(p.price * i.value::numeric))
  into strict v_lines, v_food
  from jsonb_each_text(p_items) i join public.products p on p.name = i.key and p.partner_id = v_shop.id;
  if jsonb_array_length(v_lines) <> (select count(*) from jsonb_object_keys(p_items)) then
    raise exception 'order %: unknown product in %', p_n, p_items;
  end if;
  v_total := v_food + p_fee + v_service - case when v_voucher.code is null then 0 else private.voucher_discount(
    v_food, v_voucher.discount, v_voucher.minimum_order, v_voucher.maximum_discount) end;

  insert into public.orders (
    id, consumer_id, partner_id, partner_name, driver_id, driver_name, driver_phone, status, fulfillment,
    total_amount, delivery_fee, service_fee, commission_rate, courier_cut, note, cancel_reason,
    products, order_by, payment, delivery, voucher, rating, stock_taken,
    created_at, last_update, confirmed_at, claimed_at, picked_up_at, delivered_at, finished_at
  ) values (
    v_id, 'demo-pelanggan', v_shop.id, v_shop.name, v_driver.id, coalesce(v_driver.name, ''), coalesce(v_driver.phone, ''),
    p_status, case when p_old then 'SELF_DELIVER' else 'NEEDS_DRIVER' end,
    v_total, p_fee, v_service, v_rate, case when p_driver is not null then v_total - p_fee end, p_note, p_reason,
    v_lines,
    jsonb_build_object('id', 'demo-pelanggan', 'name', 'Budi Santoso', 'phone', '+628110000001'),
    jsonb_build_object('id', v_id, 'order_id', v_id, 'amount', v_total, 'status', case when p_old then 'PAID' else 'PLACED' end,
      'method', case when p_old then 'TRANSFER' else 'CASH' end, 'transaction_ref', case when p_old then 'BCA-20261227-0091' else '' end,
      'created_at', v_at, 'last_update', v_at),
    jsonb_build_object('id', v_id, 'order_id', v_id, 'price', p_fee, 'status', 'PLACED', 'distance', 2.4,
      'weight', (select sum((l -> 'product' ->> 'weight')::numeric * (l ->> 'quantity')::numeric) from jsonb_array_elements(v_lines) l),
      'destination', jsonb_build_object('place', 'Jl. Piere Tendean 45, Manado', 'detail', 'Rumah pagar hijau, lantai 2',
        'latitude', 1.4822, 'longitude', 124.8360),
      -- Tomorrow while it runs, so the timers do not cancel or release it.
      'last_update', v_at, 'selected_date', case when p_status in ('PLACED', 'ACCEPTED', 'CLAIMED', 'IN_TRANSIT')
        then now() + interval '1 day' else v_at end,
      'selected_time', '{"id": "morning", "name": "MORNING", "start": "08:00", "end": "11:00", "discount": 0.1, "available": true}'::jsonb),
    case when v_voucher.code is not null then to_jsonb(v_voucher) || jsonb_build_object('id', v_voucher.code) end,
    case when p_rate is not null then jsonb_build_object('id', v_id, 'order_id', v_id, 'user_id', 'demo-pelanggan',
      'rate', p_rate, 'driver_rate', 5, 'message', p_message, 'tags', '["Enak", "Cepat"]'::jsonb, 'created_at', now(),
      'partner_id', v_shop.id, 'driver_id', coalesce(p_driver, '')) end,
    true,
    v_at, now(),
    case when p_status not in ('PLACED', 'REJECTED') then v_at + interval '2 min' end,
    case when p_driver is not null then v_at + interval '4 min' end,
    case when v_picked then v_at + interval '6 min' end,
    case when p_status in ('DELIVERED', 'FINISHED') then v_at + interval '8 min' end,
    case when p_status = 'FINISHED' then v_at + interval '9 min' end
  );

  if p_driver is not null then
    insert into public.balance_entries (order_id, kind, amount, driver_id, recorded_by, created_at)
    values (v_id, 'CLAIM', -(v_total - p_fee), p_driver, 'demo', v_at + interval '4 min');
  end if;
  if v_picked then
    insert into public.balance_entries (order_id, kind, amount, partner_id, recorded_by, created_at) values
      (v_id, 'SALE', v_food, v_shop.id, 'demo', v_at + interval '6 min'),
      (v_id, 'COMMISSION', -round(v_food * v_rate), v_shop.id, 'demo', v_at + interval '6 min');
  end if;
  if v_picked and p_status = 'CANCELED' then -- the customer did not pay
    insert into public.balance_entries (order_id, kind, amount, driver_id, recorded_by, created_at) values
      (v_id, 'UNPAID_RETURN', v_total - p_fee, p_driver, 'demo', v_at + interval '9 min'),
      (v_id, 'UNPAID_DELIVERY', p_fee, p_driver, 'demo', v_at + interval '9 min');
  end if;
end $$;

-- The busy shop: every status, all placed within the hour so "today" shows them.
select pg_temp.add_order(1, 1, 'PLACED', '3 min', '{"Nasi Cakalang": 2}', 6000);
select pg_temp.add_order(2, 1, 'PLACED', '8 min', '{"Nasi Cakalang": 3, "Tinutuan": 2, "Paket Nasi Kuning Komplit dengan Cakalang, Telur dan Sambal": 4, "Rica Segar": 0.5}', 14500,
  p_note => 'Tolong sambalnya dipisah, satu porsi tanpa kemangi. Kalau sudah dekat telepon dulu, bel rumah rusak.', p_voucher => 'RAMAI50');
select pg_temp.add_order(3, 1, 'ACCEPTED', '12 min', '{"Tinutuan": 2}', 7000);
select pg_temp.add_order(4, 1, 'ACCEPTED', '15 min', '{"Paket Nasi Kuning Komplit dengan Cakalang, Telur dan Sambal": 10}', 18000, p_note => 'Untuk acara kantor');
select pg_temp.add_order(5, 1, 'CLAIMED', '18 min', '{"Nasi Cakalang": 1, "Tinutuan": 1}', 6500, 'demo-kurir');
select pg_temp.add_order(6, 1, 'IN_TRANSIT', '22 min', '{"Ikan Bakar Rica": 1, "Nasi Cakalang": 1}', 9000, 'demo-kurir', 'Titip di satpam');
select pg_temp.add_order(7, 1, 'DELIVERED', '30 min', '{"Klappertaart": 3}', 5000, 'demo-kurir');
select pg_temp.add_order(8, 1, 'FINISHED', '35 min', '{"Nasi Cakalang": 2, "Klappertaart": 1}', 6000, 'demo-kurir',
  p_voucher => 'HEMAT10', p_rate => 5, p_message => 'Enak sekali, porsinya pas dan masih panas waktu tiba.');
select pg_temp.add_order(9, 1, 'FINISHED', '40 min', '{"Tinutuan": 1}', 5500, 'demo-kurir');
select pg_temp.add_order(10, 1, 'FINISHED', '42 min', '{"Tinutuan": 2}', 4000, p_old => true, p_rate => 3);
select pg_temp.add_order(11, 1, 'REJECTED', '45 min', '{"Ikan Bakar Rica": 2}', 8000, p_reason => 'Stok habis');
select pg_temp.add_order(12, 1, 'CANCELED', '48 min', '{"Nasi Cakalang": 1}', 6000, p_reason => 'Salah alamat');
select pg_temp.add_order(13, 1, 'CANCELED', '50 min', '{"Nasi Cakalang": 2}', 7500, 'demo-kurir', p_reason => 'Pelanggan tidak membayar');
select pg_temp.add_order(14, 1, 'ACCEPTED', '2 min', '{"Nasi Cakalang": 2, "Tinutuan": 1}', 9000);
update public.orders o set delivery = o.delivery || jsonb_build_object('selected_date', now(),
  'selected_time', '{"id": "now", "name": "NOW", "start": "08:00", "end": "19:00", "discount": 0, "available": true}'::jsonb)
from shop where o.partner_id = shop.id and shop.n = 1 and o.status = 'ACCEPTED' and o.delivery_fee = 9000;
-- The laundry, per kilogram.
select pg_temp.add_order(21, 3, 'PLACED', '5 min', '{"Cuci kering + setrika": 3.5}', 8000, p_note => 'Pisahkan baju putih');
select pg_temp.add_order(22, 3, 'ACCEPTED', '14 min', '{"Express": 2}', 7000);
select pg_temp.add_order(23, 3, 'FINISHED', '55 min', '{"Cuci kering + setrika": 5}', 8000, 'demo-kurir', p_rate => 4, p_message => 'Wangi dan rapi.');

-- For the console: two orders their shop left waiting, one without a phone to call; free delivery; a customer who
-- deleted their account; and one from before balances whose courier can still report that nobody paid.
select pg_temp.add_order(31, 4, 'PLACED', '47 min', '{"Nasi Kuning": 2}', 6000);
select pg_temp.add_order(32, 5, 'PLACED', '3 hours', '{"Paket Katering": 20}', 24000, p_note => 'Untuk ibadah keluarga');
select pg_temp.add_order(33, 4, 'DELIVERED', '70 min', '{"Nasi Kuning": 1}', 7000, 'demo-kurir-lama');
select pg_temp.add_order(34, 4, 'FINISHED', '5 days', '{"Nasi Kuning": 1}', 0, 'demo-kurir-siap');
select pg_temp.add_order(35, 5, 'FINISHED', '12 days', '{"Paket Katering": 1}', 19000, 'demo-kurir-siap');
update public.orders set service_fee = 0, commission_rate = 0, courier_cut = null, total_amount = total_amount - 3000,
  payment = jsonb_set(payment, '{amount}', to_jsonb(total_amount - 3000))
where id = 'de300033-0000-0000-0000-000000000000';
delete from public.balance_entries where order_id = 'de300033-0000-0000-0000-000000000000';
update public.orders set delivery = jsonb_set(delivery, '{selected_time}',
  '{"id": "noon", "name": "NOON", "start": "11:00", "end": "15:00", "discount": 0, "available": true}')
where id = 'de300034-0000-0000-0000-000000000000';
update public.orders set consumer_id = null, order_by = '{"id": "", "name": "", "phone": ""}',
  delivery = delivery || '{"destination": {"latitude": 0, "longitude": 0, "place": "", "detail": ""},
    "selected_time": {"id": "afternoon", "name": "AFTERNOON", "start": "15:00", "end": "19:00", "discount": 0.05, "available": true}}'
where id = 'de300035-0000-0000-0000-000000000000';

-- Order 14 was taken once and let go again.
insert into public.balance_entries (order_id, kind, amount, driver_id, recorded_by, created_at)
select o.id, k.kind, k.sign * (o.total_amount - o.delivery_fee), 'demo-kurir-siap', 'demo', o.created_at + k.after
from public.orders o, (values ('CLAIM', -1, interval '30 sec'), ('RELEASE', 1, interval '60 sec')) k(kind, sign, after)
where o.id = 'de300014-0000-0000-0000-000000000000';

insert into public.balance_entries (driver_id, partner_id, kind, amount, reference, note, recorded_by, created_at) values
  ('demo-kurir', null, 'TOP_UP', 640000, 'DEMO-1', '', 'demo', now() - interval '2 days'),
  ('demo-kurir', null, 'CORRECTION', -5000, 'DEMO-2', 'Salah catat isi saldo', 'demo', now() - interval '1 day'),
  ('demo-kurir', null, 'PAYOUT', -50000, 'DEMO-3', 'Saldo ditarik', 'demo', now() - interval '20 hours'),
  ('demo-kurir-siap', null, 'TOP_UP', 275000, 'DEMO-9', '', 'demo', now() - interval '1 day'),
  ('demo-kurir-minus', null, 'TOP_UP', 50000, 'DEMO-4', '', 'demo', now() - interval '3 days'),
  ('demo-kurir-minus', null, 'CORRECTION', -62500, 'DEMO-5', 'Transfer dibatalkan bank', 'demo', now() - interval '1 day'),
  (null, '20000000-0000-0000-0000-000000000001', 'SALE', 640000, 'DEMO-6', 'Pesanan minggu lalu', 'demo', now() - interval '6 days'),
  (null, '20000000-0000-0000-0000-000000000001', 'PAYOUT', -544000, 'DEMO-7', 'Transfer Senin', 'demo', now() - interval '3 days'),
  (null, '20000000-0000-0000-0000-000000000001', 'CORRECTION', 10000, 'DEMO-8', 'Komisi dikembalikan', 'demo', now() - interval '2 days'),
  (null, '20000000-0000-0000-0000-000000000005', 'CORRECTION', -100000, 'DEMO-10', 'Refund ke pelanggan, Order lama', 'demo', now() - interval '1 day');

-- Withdrawals, for the console's queue and for the app of each: three to approve, one of them of a courier whose balance fell below
-- zero since, one to transfer to an account in another name, and three that ended. Rio and the laundry have not read theirs yet.
insert into public.balance_entries (driver_id, partner_id, kind, amount, reference, recorded_by, created_at) values
  ('demo-kurir-stop', null, 'TOP_UP', 150000, 'DEMO-11', 'demo', now() - interval '8 days'),
  ('demo-kurir-minus', null, 'TOP_UP', 40000, 'DEMO-12', 'demo', now() - interval '8 days');
insert into public.withdrawals
  (id, driver_id, partner_id, name, phone, amount, bank, account_number, account_owner, status, reference, reason, seen, settled_by, settled_at, created_at)
select w.id::uuid, w.driver_id, w.partner_id::uuid, coalesce(d.name, p.name), coalesce(d.phone, p.phone), w.amount, w.bank, w.account_number,
  w.account_owner, w.status, w.reference, w.reason, w.seen, case when w.ended is not null then 'demo' end, now() - w.ended, now() - w.asked
from (values
  ('de3a0001-0000-0000-0000-000000000000', 'demo-kurir-minus', null, 40000, 'BNI', '0287712345', 'Jefri Lasut', 'PENDING', '', '', false, interval '26 hours', null::interval),
  ('de3a0002-0000-0000-0000-000000000000', 'demo-kurir-siap', null, 75000, 'BCA', '7890123456', 'Rina Pangkey', 'APPROVED', '', '', false, interval '20 hours', null),
  ('de3a0003-0000-0000-0000-000000000000', null, '20000000-0000-0000-0000-000000000001', 100000, 'Bank SulutGo', '01102030405060', 'Maria Rumengan', 'PENDING', '', '', false, interval '3 hours', null),
  ('de3a0004-0000-0000-0000-000000000000', 'demo-kurir', null, 80000, 'BRI', '512301004567890', 'Kiki Rumondor', 'PENDING', '', '', false, interval '25 minutes', null),
  ('de3a0005-0000-0000-0000-000000000000', 'demo-kurir', null, 60000, 'BRI', '512301004567890', 'Kiki Rumondor', 'PAID', 'DEMO-TF-1', '', true, interval '6 days', interval '5 days'),
  ('de3a0006-0000-0000-0000-000000000000', 'demo-kurir-stop', null, 150000, 'Mandiri', '1500012345678', 'Rio Mandagi', 'PAID', 'DEMO-TF-2', '', false, interval '2 days', interval '1 day'),
  ('de3a0007-0000-0000-0000-000000000000', null, '20000000-0000-0000-0000-000000000003', 25000, 'BRI', '51230100', 'Laundry Wangi', 'REJECTED', '', 'Nomor rekening tidak ditemukan', false, interval '30 hours', interval '28 hours')
) w(id, driver_id, partner_id, amount, bank, account_number, account_owner, status, reference, reason, seen, asked, ended)
left join public.drivers d on d.id = w.driver_id left join public.partners p on p.id = w.partner_id::uuid;
insert into public.balance_entries (driver_id, partner_id, kind, amount, reference, recorded_by, created_at)
select driver_id, partner_id, 'WITHDRAWAL', -amount, id::text, 'demo', created_at
from public.withdrawals where id::text like 'de3a%'
union all
select driver_id, partner_id, 'WITHDRAWAL_RETURN', amount, id::text, 'demo', settled_at
from public.withdrawals where id::text like 'de3a%' and status = 'REJECTED';

-- Top-ups, for the console's queue and for the app of each: three to check, one of them of a shop that pays back what it owes,
-- and two that ended. Rio has not read his yet. demo.sh adds the photo of the first two; the last has none.
insert into public.top_ups (id, driver_id, partner_id, name, phone, amount, status, reason, seen, settled_by, settled_at, created_at)
select t.id::uuid, t.driver_id, t.partner_id::uuid, coalesce(d.name, p.name), coalesce(d.phone, p.phone), t.amount, t.status, t.reason, t.seen, case when t.ended is not null then 'demo' end, now() - t.ended, now() - t.asked
from (values
  ('de3b0001-0000-0000-0000-000000000000', 'demo-kurir-siap', null, 200000, 'PENDING', '', false, interval '5 hours', null::interval),
  ('de3b0005-0000-0000-0000-000000000000', null, '20000000-0000-0000-0000-000000000005', 100000, 'PENDING', '', false, interval '2 hours', null),
  ('de3b0002-0000-0000-0000-000000000000', 'demo-kurir-minus', null, 100000, 'PENDING', '', false, interval '40 minutes', null),
  ('de3b0003-0000-0000-0000-000000000000', 'demo-kurir', null, 640000, 'CONFIRMED', '', true, interval '50 hours', interval '2 days'),
  ('de3b0004-0000-0000-0000-000000000000', 'demo-kurir-stop', null, 75000, 'REJECTED', 'Uang yang masuk Rp 50.000. Kirim ulang dengan jumlah itu', false, interval '7 hours', interval '6 hours')
) t(id, driver_id, partner_id, amount, status, reason, seen, asked, ended)
left join public.drivers d on d.id = t.driver_id left join public.partners p on p.id = t.partner_id::uuid;
update public.balance_entries set id = 'de3b0003-0000-0000-0000-000000000000' where reference = 'DEMO-1';

-- Where couriers and shops transfer to, unless someone has filled it in already.
update public.app_config set value = value || '{"bank": "Bank Contoh", "account_number": "0001112223334", "account_owner": "Mapalus Contoh"}'
where key = 'balance' and coalesce(value ->> 'account_number', '') = '';

update public.balance_entries e set order_number = o.number from public.orders o, shop where o.id = e.order_id and o.partner_id = shop.id;

commit;
