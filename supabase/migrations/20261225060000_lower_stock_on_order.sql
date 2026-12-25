-- Placing an order lowers the stock of its products. Rejecting or cancelling it, by anyone, gives it back.

-- Orders from before this rule never took stock, so they must not give any back.
alter table public.orders add column stock_taken boolean not null default false;
alter table public.orders alter column stock_taken set default true;

-- What an order takes. Laundry is a service and has no stock. Stock is whole numbers, so 1.5 kg takes 2.
create function private.stock_lines(p_products jsonb)
returns table (product_id uuid, name text, quantity integer)
language sql immutable set search_path = ''
as $$
  select (line #>> '{product,id}')::uuid, min(line #>> '{product,name}'),
         ceil(sum((line ->> 'quantity')::numeric))::integer
  from jsonb_array_elements(p_products) as line
  where line #>> '{product,id}' is not null and line #>> '{product,type}' is distinct from 'LAUNDRY'
  group by 1
$$;

-- Always in id order, so two orders with the same products cannot block each other.
create function private.take_stock()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_line record;
begin
  for v_line in select * from private.stock_lines(new.products) order by product_id loop
    update public.products set stock_count = stock_count - v_line.quantity
    where id = v_line.product_id and stock_count >= v_line.quantity;
    if not found then
      raise exception 'out_of_stock' using detail = v_line.name || ', sisa ' || greatest(0, coalesce(
        (select stock_count from public.products where id = v_line.product_id), 0));
    end if;
  end loop;
  return null;
end
$$;

create function private.return_stock()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare
  v_line record;
begin
  for v_line in select * from private.stock_lines(new.products) order by product_id loop
    update public.products set stock_count = stock_count + v_line.quantity where id = v_line.product_id;
  end loop;
  return null;
end
$$;

-- After the insert, so the same order sent twice takes stock once.
create trigger take_stock after insert on public.orders
  for each row when (new.stock_taken) execute function private.take_stock();
create trigger return_stock after update of status on public.orders
  for each row when (new.stock_taken and new.status in ('REJECTED', 'CANCELED')
    and old.status not in ('REJECTED', 'CANCELED'))
  execute function private.return_stock();

revoke execute on function private.stock_lines(jsonb), private.take_stock(), private.return_stock()
  from public, anon, authenticated;
