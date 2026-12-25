-- Kinds of food a shop can pick for a product; the customer app turns them into search chips.
-- Only adds what is missing, so a list an admin has edited keeps its own entries.
update public.app_config
set value = value || (
  select coalesce(jsonb_agg(name order by place), '[]')
  from unnest(array[
    'Khas Manado', 'Seafood', 'Bakso', 'Cepat saji', 'Kue & jajanan', 'Kopi', 'Minuman'
  ]) with ordinality as food(name, place)
  where not value ? name
)
where key = 'categories';
