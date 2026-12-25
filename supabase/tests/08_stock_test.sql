-- An order lowers the stock once, never below zero, and gives it back once when it is called off.
begin;
\ir setup.psql
select no_plan();

insert into public.products (id, partner_id, name, price, weight, type, stock_count) values
  ('a3000000-0000-0000-0000-000000000000', 'a0000000-0000-0000-0000-000000000000', 'Teh', 5000, 0, 'FOOD', 3);

create function tests.stock() returns text language sql security definer as $$
  select string_agg(name || ' ' || stock_count, ', ' order by name) from public.products
  where name in ('Nasi', 'Teh', 'Cuci')
$$;
-- Orders as `consumer`, with whatever total is right. Lines are (product, quantity).
create function tests.buy(p_id text, p_lines text) returns text language plpgsql as $$
declare
  v_items jsonb;
  v_total text := '0';
begin
  perform tests.login('consumer');
  select jsonb_agg(jsonb_build_object('product_id', split_part(l, ' ', 1) || '000000-0000-0000-0000-000000000000',
    'quantity', split_part(l, ' ', 2)::numeric)) into v_items from unnest(string_to_array(p_lines, ', ')) l;
  for i in 1..2 loop
    begin
      return (public.place_order((p_id || '000000-0000-0000-0000-000000000000')::uuid, v_items,
        '{"latitude": 1.4748, "longitude": 124.8421}', 'noon', 'CASH', v_total::numeric)).status;
    exception when raise_exception then
      get stacked diagnostics v_total = pg_exception_detail;
      if sqlerrm <> 'price_changed' then return sqlerrm || ': ' || v_total; end if;
    end;
  end loop;
end $$;

-- ── Taking ──
select is(tests.buy('e1', 'a1 2'), 'PLACED', 'an order');
select is(tests.stock(), 'Cuci 0, Nasi 98, Teh 3', '… lowers the stock');
select is(tests.buy('e1', 'a1 2'), 'PLACED', 'the same order sent again');
select is(tests.stock(), 'Cuci 0, Nasi 98, Teh 3', '… takes nothing more');
select is(tests.buy('e2', 'a1 1, a3 4'), 'out_of_stock: Teh, sisa 3', 'more than is left is refused, and says what is left');
select is(tests.buy('e2', 'a3 2, a3 2'), 'out_of_stock: Teh, sisa 3', 'also when split over two lines');
select is(tests.stock(), 'Cuci 0, Nasi 98, Teh 3', '… and a refused order takes nothing');
select is(tests.buy('e2', 'a1 1.5, a3 3'), 'PLACED', 'the last ones can be sold');
select is(tests.stock(), 'Cuci 0, Nasi 96, Teh 0', '… down to zero, and 1.5 takes 2');
select is(tests.buy('e3', 'a3 1'), 'out_of_stock: Teh, sisa 0', 'then it is sold out');
select is(tests.buy('e4', 'b1 2.5'), 'PLACED', 'laundry has no stock to run out of');
select is(tests.stock(), 'Cuci 0, Nasi 96, Teh 0', '… and takes none');

-- ── Giving back ──
select tests.login('merchant-a');
select is((public.reject_order('e2000000-0000-0000-0000-000000000000', 'Tutup')).status, 'REJECTED', 'the shop rejects');
select is(tests.stock(), 'Cuci 0, Nasi 98, Teh 3', '… and all of it comes back');
reset role;
update public.orders set status = 'CANCELED' where id = 'e2000000-0000-0000-0000-000000000000';
select is(tests.stock(), 'Cuci 0, Nasi 98, Teh 3', '… only once');
select tests.login('consumer');
select is((public.cancel_my_order('e1000000-0000-0000-0000-000000000000')).status, 'CANCELED', 'the customer cancels');
select is(tests.stock(), 'Cuci 0, Nasi 100, Teh 3', '… it comes back');

select is(tests.buy('e5', 'a1 1'), 'PLACED', 'an order for a courier');
select tests.login('merchant-a');
select is((public.accept_order('e5000000-0000-0000-0000-000000000000', 'NEEDS_DRIVER')).status, 'ACCEPTED', '… accepted');
select is(tests.stock(), 'Cuci 0, Nasi 99, Teh 3', '… keeps its stock');
select is((public.cancel_order('e5000000-0000-0000-0000-000000000000')).status, 'CANCELED', 'the shop calls it off');
select is(tests.stock(), 'Cuci 0, Nasi 100, Teh 3', '… it comes back');

select is(tests.buy('e6', 'a1 1'), 'PLACED', 'an order nobody picks up');
reset role;
update public.orders set status = 'ACCEPTED', fulfillment = 'NEEDS_DRIVER', confirmed_at = now() - interval '4 hours',
  delivery = jsonb_set(delivery, '{selected_date}', to_jsonb(now() - interval '4 hours'))
  where id = 'e6000000-0000-0000-0000-000000000000';
select private.cancel_unclaimed_orders();
select is((select status from public.orders where id = 'e6000000-0000-0000-0000-000000000000'), 'CANCELED', '… is cancelled by the timer');
select is(tests.stock(), 'Cuci 0, Nasi 100, Teh 3', '… it comes back');

select is(tests.buy('e7', 'a1 1'), 'PLACED', 'an order');
reset role;
update public.orders set status = 'FINISHED' where id = 'e7000000-0000-0000-0000-000000000000';
select is(tests.stock(), 'Cuci 0, Nasi 99, Teh 3', 'a finished order keeps its stock');

-- ── Orders from before this rule ──
select is(tests.buy('e8', 'a1 1'), 'PLACED', 'an order');
reset role;
update public.products set stock_count = 50 where name = 'Nasi';
update public.orders set stock_taken = false where id = 'e8000000-0000-0000-0000-000000000000';
update public.orders set status = 'CANCELED' where id = 'e8000000-0000-0000-0000-000000000000';
select is(tests.stock(), 'Cuci 0, Nasi 50, Teh 3', 'an order that took no stock gives none back');

select * from finish();
rollback;
