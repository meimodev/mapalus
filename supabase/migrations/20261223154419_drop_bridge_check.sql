-- Phase 0 is proven (ADR-0012), so its throwaway table goes. This also takes it out of the realtime publication.
drop table public.bridge_check;
