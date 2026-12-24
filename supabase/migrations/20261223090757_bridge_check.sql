-- Phase 0 only: proves Firebase logins work with RLS and Realtime. Drop it when Phase 1 starts.
create table public.bridge_check (
  user_id text primary key default private.uid(),
  note text not null default '',
  updated_at timestamptz not null default now()
);

alter table public.bridge_check enable row level security;
revoke all on public.bridge_check from anon, authenticated;
grant select, insert, update, delete on public.bridge_check to authenticated;

create policy "own row" on public.bridge_check
  for all to authenticated
  using (user_id = (select private.uid()))
  with check (user_id = (select private.uid()));

alter publication supabase_realtime add table public.bridge_check;
