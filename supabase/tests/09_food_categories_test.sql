-- Shops can file food under kinds that customers search by; the first list stays as it was.
begin;
\ir setup.psql
select plan(2);

select ok(
  (select value from public.app_config where key = 'categories') @>
    '["Makanan", "Sayur", "Bumbu", "Laundry", "Khas Manado", "Seafood", "Bakso", "Cepat saji", "Kue & jajanan", "Kopi", "Minuman"]',
  'old and new categories are offered');
select is(
  (select count(*) - count(distinct c) from public.app_config, jsonb_array_elements_text(value) c where key = 'categories'),
  0::bigint, 'none twice');

select * from finish();
rollback;
