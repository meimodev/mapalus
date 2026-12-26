-- Local sample data only: `supabase db reset` loads it, the hosted project never gets it.
-- Users come from Firebase, so none are here. To get in after signing in locally:
--   merchant: insert a partner_invites row with your verified phone or email, then sign in again
--   admin:    insert into public.admins values ('<your Firebase uid>');

insert into public.partners (id, name, category, open_hour, close_hour, description, location) values
  ('10000000-0000-0000-0000-000000000001', 'Warung Cakalang', 'Makanan', '08:00', '21:00', 'Masakan Manado rumahan', '{"latitude": 1.4748, "longitude": 124.8421, "place": "Jl. Sam Ratulangi, Manado", "detail": ""}'),
  ('10000000-0000-0000-0000-000000000005', 'Rumah Kopi Tikala', 'Kopi', '07:00', '22:00', 'Kopi dan kue', '{"latitude": 1.4801, "longitude": 124.8489, "place": "Tikala, Manado", "detail": ""}'),
  ('10000000-0000-0000-0000-000000000002', 'Toko Sayur Bersehati', 'Sembako', '06:00', '17:00', 'Sayur dan bumbu segar', '{"latitude": 1.4951, "longitude": 124.8412, "place": "Pasar Bersehati, Manado", "detail": ""}'),
  ('10000000-0000-0000-0000-000000000003', 'Laundry Bersih', 'Laundry', '08:00', '20:00', 'Cuci dan setrika', '{"latitude": 1.4590, "longitude": 124.8266, "place": "Bahu, Manado", "detail": ""}'),
  ('10000000-0000-0000-0000-000000000004', 'Laundry Kilat', 'Laundry', '08:00', '22:00', 'Selesai di hari yang sama', '{"latitude": 1.4822, "longitude": 124.8560, "place": "Paal Dua, Manado", "detail": ""}');

insert into public.products (partner_id, name, category, type, unit, price, weight, stock_count) values
  ('10000000-0000-0000-0000-000000000001', 'Nasi Cakalang', 'Khas Manado', 'FOOD', 'SERVE', 25000, 400, 20),
  ('10000000-0000-0000-0000-000000000001', 'Tinutuan', 'Khas Manado', 'FOOD', 'SERVE', 18000, 500, 20),
  ('10000000-0000-0000-0000-000000000001', 'Ikan Bakar Rica', 'Seafood', 'FOOD', 'SERVE', 45000, 600, 10),
  ('10000000-0000-0000-0000-000000000005', 'Kopi Susu', 'Kopi', 'FOOD', 'SERVE', 15000, 300, 40),
  ('10000000-0000-0000-0000-000000000005', 'Klappertaart', 'Kue & jajanan', 'FOOD', 'SERVE', 22000, 200, 15),
  ('10000000-0000-0000-0000-000000000002', 'Kangkung', 'Sayur', 'GROCERY', 'KILOGRAM', 12000, 1000, 30),
  ('10000000-0000-0000-0000-000000000002', 'Rica', 'Bumbu', 'GROCERY', 'KILOGRAM', 60000, 1000, 10);

update public.products set rating = 4.9 where name = 'Kopi Susu';
update public.products set rating = 4.7 where name = 'Klappertaart';
update public.partners set rating = 4.8 where name = 'Rumah Kopi Tikala';

-- The four services that are hardcoded in the consumer app today, priced per kilogram.
insert into public.products (partner_id, name, category, type, unit, price, weight)
select p.id, s.name, 'Laundry', 'LAUNDRY', 'KILOGRAM', s.price, 1000
from public.partners p, (values
  ('Cuci kering + setrika', 12000), ('Cuci kering saja', 8000), ('Setrika saja', 6000), ('Express', 20000)
) s(name, price)
where p.category = 'Laundry';

insert into public.vouchers (code, description, discount, minimum_order, maximum_discount, expires_at) values
  ('HEMAT10', 'Diskon 10%', 0.10, 0, 0, null), ('HEMAT20', 'Diskon 20%', 0.20, 0, 0, null),
  ('RAMAI50', 'Diskon 50%, maksimal Rp 25.000', 0.50, 50000, 25000, now() + interval '30 days');
