-- Preserve the live atomic order workflow and add a server-side maintenance gate.
-- Existing idempotent retries return their already-created order before this gate.
alter table public.site_settings
  add column if not exists maintenance_mode boolean not null default false;

create or replace function public.create_service_order(
  p_service_id uuid,
  p_customer_note text default '',
  p_idempotency_key uuid default null
)
returns public.orders
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_uid uuid;
  v_service public.services%rowtype;
  v_order public.orders%rowtype;
  v_new_balance numeric;
  v_key uuid;
begin
  v_uid := auth.uid();
  if v_uid is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if not private.is_telegram_linked() then
    raise exception 'Telegram verification required' using errcode = '42501';
  end if;

  v_key := coalesce(p_idempotency_key, gen_random_uuid());
  if p_idempotency_key is not null then
    select * into v_order
    from public.orders
    where user_id=v_uid and idempotency_key=v_key;
    if found then return v_order; end if;
  end if;

  if exists (
    select 1 from public.site_settings
    where id = true and maintenance_mode is true
  ) then
    raise exception 'KRYVON is under maintenance. New orders are temporarily disabled.'
      using errcode = 'P0001';
  end if;

  select * into v_service from public.services where id = p_service_id for share;
  if not found or not v_service.is_active or v_service.status <> 'available' then
    raise exception 'Service is unavailable' using errcode = 'P0001';
  end if;
  if v_service.price is null then
    raise exception 'Service price is not configured' using errcode = '23514';
  end if;
  if v_service.price < 0 or v_service.currency not in ('EGP', 'USDT') then
    raise exception 'Service price or currency is invalid' using errcode = '23514';
  end if;

  insert into public.orders(user_id, service_id, service_name, status, amount, currency, customer_note, idempotency_key)
  values(v_uid, p_service_id, v_service.name, 'pending', v_service.price, v_service.currency, coalesce(p_customer_note, ''), v_key)
  on conflict (user_id, idempotency_key) where idempotency_key is not null
  do nothing
  returning * into v_order;

  if not found then
    select * into v_order
    from public.orders
    where user_id=v_uid and idempotency_key=v_key;
    if not found then raise exception 'Unable to resolve idempotent order request'; end if;
    return v_order;
  end if;

  if v_service.price > 0 then
    update public.wallet_accounts
       set balance = balance - v_service.price, updated_at = now()
     where user_id = v_uid and currency = v_service.currency and balance >= v_service.price
    returning balance into v_new_balance;
    if not found then
      raise exception 'Insufficient wallet balance in %', v_service.currency using errcode = 'P0001';
    end if;
    insert into public.wallet_transactions(user_id, type, amount, status, reference, description, currency, metadata)
    values(v_uid, 'debit', v_service.price, 'posted', 'order:' || v_order.id::text,
      'Service order payment: ' || v_service.name, v_service.currency,
      jsonb_build_object('order_id',v_order.id,'service_id',v_service.id,'service_name',v_service.name,'balance_after',v_new_balance));
  end if;
  return v_order;
end;
$function$;
