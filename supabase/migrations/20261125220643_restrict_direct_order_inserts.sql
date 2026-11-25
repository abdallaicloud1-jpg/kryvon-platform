revoke insert on table public.orders from anon, authenticated;
drop policy if exists orders_insert_own on public.orders;
