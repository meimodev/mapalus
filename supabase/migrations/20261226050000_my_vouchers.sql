-- The vouchers a customer can still use, so the app can offer them. Every code that works is shown to
-- everyone signed in: a code meant for a few people needs a rule of its own first.
create function public.my_vouchers()
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_uid text := private.require_uid();
begin
  return (
    select coalesce(jsonb_agg(to_jsonb(v) || jsonb_build_object('id', v.code) order by v.code), '[]')
    from public.vouchers v
    where (private.valid_voucher(v.code)).code is not null and not private.voucher_used(v.code, v_uid)
  );
end
$$;

revoke execute on function public.my_vouchers() from public, anon, authenticated;
grant execute on function public.my_vouchers() to authenticated;
