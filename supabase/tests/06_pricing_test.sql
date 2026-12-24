-- The same cases as packages/mapalus_flutter_commons/test/pricing_parity_test.dart.
begin;
\ir setup.psql
\set cases `cat pricing_cases.json`
select no_plan();

create table tests.cases as select :'cases'::jsonb as doc;

select is(private.delivery_fee(doc -> 'modifiers',
    private.distance_km((c #>> '{from,0}')::float8, (c #>> '{from,1}')::float8, (c #>> '{to,0}')::float8, (c #>> '{to,1}')::float8),
    (c ->> 'weight')::float8, (c ->> 'discount')::float8),
  (c ->> 'fee')::numeric, 'delivery: ' || (c ->> 'name'))
from tests.cases, jsonb_array_elements(doc -> 'delivery') c;

select is(private.voucher_discount((c ->> 'subtotal')::numeric, (c ->> 'discount')::numeric,
    (c ->> 'minimum_order')::numeric, (c ->> 'maximum_discount')::numeric),
  (c ->> 'off')::numeric, 'voucher: ' || (c ->> 'name'))
from tests.cases, jsonb_array_elements(doc -> 'vouchers') c;

select * from finish();
rollback;
