-- A short number for people to read out. The uuid stays the key, and stays what makes a retry safe.

create sequence private.order_numbers;

-- Six digits, never the same twice. The first 899,999 are spread over 100001 to 999999, so that two
-- orders do not show how many came between them; after that it counts on from 1000000.
-- ponytail: hides the count from a glance, not from someone who works it out. Nothing trusts it.
create function private.next_order_number()
returns bigint language sql volatile security definer set search_path = ''
as $$
  select case when n < 900000 then 100000 + n * 556231 % 900000 else n + 100000 end
  from (select pg_catalog.nextval('private.order_numbers') as n) as next
$$;
revoke execute on function private.next_order_number() from public, anon, authenticated;
grant execute on function private.next_order_number() to service_role;

-- Also numbers the orders that are already there.
alter table public.orders add column number bigint not null unique default private.next_order_number();

-- On the line itself: a courier cannot read an order any more after releasing it.
alter table public.balance_entries add column order_number bigint;
update public.balance_entries e set order_number = o.number from public.orders o where o.id = e.order_id;

-- As before, plus the number.
create or replace function private.add_order_entry(
  p_order public.orders, p_kind text, p_amount numeric, p_driver_id text default null, p_partner_id uuid default null
)
returns void language sql set search_path = ''
as $$
  insert into public.balance_entries (order_id, order_number, kind, amount, driver_id, partner_id)
  select p_order.id, p_order.number, p_kind, p_amount, p_driver_id, p_partner_id where p_amount <> 0
$$;
