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

-- Enough invented shops and dishes to fill the Makanan screen; one is unrated, so it shows as new.
insert into public.partners (id, name, category, open_hour, close_hour, description, rating, location) values
  ('10000000-0000-0000-0000-000000000006', 'Dapur Oma Meity', 'Makanan', '09:00', '20:00', 'Resep keluarga Minahasa', 4.9, '{"latitude": 1.4769, "longitude": 124.8437, "place": "Wenang, Manado", "detail": ""}'),
  ('10000000-0000-0000-0000-000000000007', 'Ikan Bakar Om Jemmy', 'Makanan', '10:00', '22:00', 'Ikan segar, dabu-dabu setiap hari', 4.7, '{"latitude": 1.4617, "longitude": 124.8135, "place": "Malalayang, Manado", "detail": ""}'),
  ('10000000-0000-0000-0000-000000000008', 'Kedai Sore', 'Makanan', '12:00', '23:00', 'Camilan dan minuman dingin', 4.6, '{"latitude": 1.4712, "longitude": 124.8398, "place": "Sario, Manado", "detail": ""}'),
  ('10000000-0000-0000-0000-000000000009', 'Bakso Mas Rully', 'Makanan', '10:00', '21:00', 'Bakso sapi dan mie', 4.5, '{"latitude": 1.4865, "longitude": 124.8472, "place": "Singkil, Manado", "detail": ""}'),
  ('10000000-0000-0000-0000-000000000010', 'Kue Tante Femmy', 'Makanan', '07:00', '18:00', 'Kue basah dan jajanan pagi', 0, '{"latitude": 1.4688, "longitude": 124.8505, "place": "Wanea, Manado", "detail": ""}');

insert into public.products (partner_id, name, description, category, type, unit, price, weight, stock_count, rating) values
  ('10000000-0000-0000-0000-000000000006', 'Ayam Woku', 'Ayam kampung, kemangi dan daun pandan', 'Khas Manado', 'FOOD', 'SERVE', 38000, 450, 20, 4.9),
  ('10000000-0000-0000-0000-000000000006', 'Cakalang Fufu Rica', 'Cakalang asap suwir, pedas', 'Khas Manado', 'FOOD', 'SERVE', 35000, 400, 20, 4.8),
  ('10000000-0000-0000-0000-000000000006', 'Nasi Kuning', 'Dengan cakalang dan telur', 'Khas Manado', 'FOOD', 'SERVE', 25000, 400, 30, 4.7),
  ('10000000-0000-0000-0000-000000000007', 'Cumi Bakar', 'Bumbu kecap dan jeruk', 'Seafood', 'FOOD', 'SERVE', 48000, 450, 15, 4.6),
  ('10000000-0000-0000-0000-000000000007', 'Nila Bakar Dabu-Dabu', 'Satu ekor, dengan nasi', 'Seafood', 'FOOD', 'SERVE', 42000, 600, 15, 4.8),
  ('10000000-0000-0000-0000-000000000007', 'Udang Saus Padang', 'Sepuluh ekor', 'Seafood', 'FOOD', 'SERVE', 55000, 450, 10, 0),
  ('10000000-0000-0000-0000-000000000008', 'Es Kacang Merah', 'Susu cokelat dan es serut', 'Minuman', 'FOOD', 'SERVE', 20000, 450, 25, 4.8),
  ('10000000-0000-0000-0000-000000000008', 'Pisang Goroho Goreng', 'Dengan sambal roa', 'Kue & jajanan', 'FOOD', 'SERVE', 18000, 300, 25, 4.7),
  ('10000000-0000-0000-0000-000000000008', 'Ayam Geprek', 'Sambal bawang, dengan nasi', 'Cepat saji', 'FOOD', 'SERVE', 27000, 400, 25, 4.4),
  ('10000000-0000-0000-0000-000000000009', 'Bakso Urat', 'Lima butir, mie dan kuah', 'Bakso', 'FOOD', 'SERVE', 24000, 600, 30, 4.6),
  ('10000000-0000-0000-0000-000000000009', 'Mie Ayam Bakso', 'Mie kenyal, dua butir bakso', 'Bakso', 'FOOD', 'SERVE', 26000, 550, 30, 4.5),
  ('10000000-0000-0000-0000-000000000010', 'Lalampa', 'Ketan isi cakalang, tiga buah', 'Kue & jajanan', 'FOOD', 'SERVE', 15000, 200, 30, 0),
  ('10000000-0000-0000-0000-000000000010', 'Panada', 'Roti goreng isi cakalang, tiga buah', 'Kue & jajanan', 'FOOD', 'SERVE', 15000, 200, 30, 0);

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
