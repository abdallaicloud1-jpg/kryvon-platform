-- KRYVON: atomic service order creation and wallet debit.
-- Reject unpriced services in the database and prevent direct client inserts into orders.
-- A successful paid order and its wallet debit/ledger entry commit together or roll back together.

create or replace function private.validate_order_insert()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_service public.services%rowtype;
  v_settings public.site_settings%rowtype;
  v_uid uuid;
begin
  v_uid := auth.uid();
  if v_uid is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;

  select *
    into v_service
  from public.services
  where id = new.service_id
    and is_active = true
    and status = 'available';

  if not found then
    raise exception 'Service is unavailable' using errcode = 'P0001';
  end if;

  if v_service.price is null then
    raise exception 'Service price is not configured' using errcode = '23514';
  end if;

  if v_service.price < 0 then
    raise exception 'Service price is invalid' using errcode = '23514';
  end if;

  if v_service.currency not in ('EGP', 'USDT') then
    raise exception 'Service currency is invalid' using errcode = '23514';
  end if;

  select *
    into v_settings
  from public.site_settings
  where id = true;

  new.user_id := v_uid;
  new.service_name := v_service.name;
  new.status := 'pending';
  new.amount := v_service.price;
  new.currency := v_service.currency;
  new.cost_snapshot := v_service.cost_price;
  new.profit_snapshot := case
    when v_service.cost_price is null then null
    else v_service.price - v_service.cost_price
  end;
  new.exchange_rate_snapshot := v_settings.usdt_to_egp;
  new.currency_snapshot := v_settings.default_currency;

  if v_service.currency = 'USDT' then
    new.amount_usdt := v_service.price;
    new.amount_egp := case
      when v_settings.usdt_to_egp is null then null
      else round(v_service.price * v_settings.usdt_to_egp, 2)
    end;
  else
    new.amount_egp := v_service.price;
    new.amount_usdt := case
      when v_settings.usdt_to_egp is null or v_settings.usdt_to_egp = 0 then null
      else round(v_service.price / v_settings.usdt_to_egp, 6)
    end;
  end if;

  new.updated_at := now();
  return new;
end;
$function$;

create or replace function public.create_service_order(
  p_service_id uuid,
  p_customer_note text default ''
)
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
  if v_uid is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;

  select *
    into v_service
  from public.services
  where id = p_service_id
  for share;

  if not found or not v_service.is_active or v_service.status <> 'available' then
    raise exception 'Service is unavailable' using errcode = 'P0001';
  end if;

  if v_service.price is null then
    raise exception 'Service price is not configured' using errcode = '23514';
  end if;

  if v_service.price < 0 or v_service.currency not in ('EGP', 'USDT') then
    raise exception 'Service price or currency is invalid' using errcode = '23514';
  end if;

  insert into public.orders (
    user_id, service_id, service_name, status, amount, currency, customer_note
  )
  values (
    v_uid, p_service_id, v_service.name, 'pending',
    v_service.price, v_service.currency, coalesce(p_customer_note, '')
  )
  returning * into v_order;

  if v_service.price > 0 then
    update public.wallet_accounts
       set balance = balance - v_service.price,
           updated_at = now()
     where user_id = v_uid
       and currency = v_service.currency
       and balance >= v_service.price
    returning balance into v_new_balance;

    if not found then
      raise exception 'Insufficient wallet balance in %', v_service.currency
        using errcode = 'P0001';
    end if;

    insert into public.wallet_transactions (
      user_id, type, amount, status, reference, description,
      currency, metadata
    )
    values (
      v_uid, 'debit', v_service.price, 'posted',
      'order:' || v_order.id::text,
      'Service order payment: ' || v_service.name,
      v_service.currency,
      jsonb_build_object(
        'order_id', v_order.id,
        'service_id', v_service.id,
        'service_name', v_service.name,
        'balance_after', v_new_balance
      )
    );
  end if;

  return v_order;
end;
$function$;

revoke all on function public.create_service_order(uuid, text) from public;
revoke all on function public.create_service_order(uuid, text) from anon;
grant execute on function public.create_service_order(uuid, text) to authenticated;

revoke insert on table public.orders from anon, authenticated;
