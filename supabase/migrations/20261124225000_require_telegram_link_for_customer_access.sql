-- Require a confirmed Telegram link before customers can access private account data or place orders.
create or replace function private.is_telegram_linked()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.telegram_links tl
    where tl.user_id = (select auth.uid())
  );
$$;

revoke all on function private.is_telegram_linked() from public, anon;
grant execute on function private.is_telegram_linked() to authenticated;

drop policy if exists profiles_select_owner_or_admin on public.profiles;
create policy profiles_select_owner_or_admin on public.profiles
for select to authenticated
using (
  (select private.is_admin())
  or (id = (select auth.uid()) and (select private.is_telegram_linked()))
);

drop policy if exists profiles_update_owner_or_admin on public.profiles;
create policy profiles_update_owner_or_admin on public.profiles
for update to authenticated
using (
  (select private.is_admin())
  or (id = (select auth.uid()) and (select private.is_telegram_linked()))
)
with check (
  (select private.is_admin())
  or (id = (select auth.uid()) and (select private.is_telegram_linked()))
);

drop policy if exists orders_select_owner_or_admin on public.orders;
create policy orders_select_owner_or_admin on public.orders
for select to authenticated
using (
  (select private.is_admin())
  or (user_id = (select auth.uid()) and (select private.is_telegram_linked()))
);

drop policy if exists orders_insert_own on public.orders;
create policy orders_insert_own on public.orders
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and (select private.is_telegram_linked())
);

drop policy if exists wallet_select_owner_or_admin on public.wallet_accounts;
create policy wallet_select_owner_or_admin on public.wallet_accounts
for select to authenticated
using (
  (select private.is_admin())
  or (user_id = (select auth.uid()) and (select private.is_telegram_linked()))
);

drop policy if exists wallet_tx_select_owner_or_admin on public.wallet_transactions;
create policy wallet_tx_select_owner_or_admin on public.wallet_transactions
for select to authenticated
using (
  (select private.is_admin())
  or (user_id = (select auth.uid()) and (select private.is_telegram_linked()))
);

drop policy if exists deposit_requests_insert_owner on public.wallet_deposit_requests;
create policy deposit_requests_insert_owner on public.wallet_deposit_requests
for insert to authenticated
with check (
  user_id = (select auth.uid())
  and (select private.is_telegram_linked())
  and status = 'pending'
  and reviewed_by is null
  and reviewed_at is null
);

drop policy if exists deposit_requests_select_owner_admin on public.wallet_deposit_requests;
create policy deposit_requests_select_owner_admin on public.wallet_deposit_requests
for select to authenticated
using (
  (select private.is_admin())
  or (user_id = (select auth.uid()) and (select private.is_telegram_linked()))
);

create or replace function public.create_service_order(p_service_id uuid, p_customer_note text default '')
returns public.orders
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_uid uuid;
  v_service public.services%rowtype;
  v_order public.orders%rowtype;
  v_new_balance numeric;
begin
  v_uid := auth.uid();
  if v_uid is null then raise exception 'Authentication required' using errcode = '28000'; end if;
  if not private.is_telegram_linked() then raise exception 'Telegram verification required' using errcode = '42501'; end if;
  select * into v_service from public.services where id = p_service_id for share;
  if not found or not v_service.is_active or v_service.status <> 'available' then raise exception 'Service is unavailable' using errcode = 'P0001'; end if;
  if v_service.price is null then raise exception 'Service price is not configured' using errcode = '23514'; end if;
  if v_service.price < 0 or v_service.currency not in ('EGP', 'USDT') then raise exception 'Service price or currency is invalid' using errcode = '23514'; end if;
  insert into public.orders(user_id, service_id, service_name, status, amount, currency, customer_note)
  values(v_uid, p_service_id, v_service.name, 'pending', v_service.price, v_service.currency, coalesce(p_customer_note, ''))
  returning * into v_order;
  if v_service.price > 0 then
    update public.wallet_accounts
       set balance = balance - v_service.price, updated_at = now()
     where user_id = v_uid and currency = v_service.currency and balance >= v_service.price
    returning balance into v_new_balance;
    if not found then raise exception 'Insufficient wallet balance in %', v_service.currency using errcode = 'P0001'; end if;
    insert into public.wallet_transactions(user_id, type, amount, status, reference, description, currency, metadata)
    values(v_uid, 'debit', v_service.price, 'posted', 'order:' || v_order.id::text,
      'Service order payment: ' || v_service.name, v_service.currency,
      jsonb_build_object('order_id',v_order.id,'service_id',v_service.id,'service_name',v_service.name,'balance_after',v_new_balance));
  end if;
  return v_order;
end;
$function$;

revoke all on function public.create_service_order(uuid,text) from public, anon;
grant execute on function public.create_service_order(uuid,text) to authenticated;
