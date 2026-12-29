-- The console loads its lists a part at a time. Orders, newest first, for every shop at once. The app always asks for
-- "nulls last", and only an index in that order serves it.
create index orders_created_at_idx on public.orders (created_at desc nulls last);

-- Balances come from two tables, so the database joins, sorts and searches them. `owed` counts everyone, not only
-- the part that is returned; a debt does not lower what the others are owed. The caller's own access applies.
create function public.balance_accounts(p_shops boolean, p_search text, p_limit integer)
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
    'owed', (select coalesce(sum(amount), 0) from sums where amount > 0),
    'accounts', (select coalesce(jsonb_agg(to_jsonb(page) - 'place' order by place), '[]') from page))
$$;

revoke execute on function public.balance_accounts(boolean, text, integer) from public, anon, authenticated;
grant execute on function public.balance_accounts(boolean, text, integer) to authenticated;
