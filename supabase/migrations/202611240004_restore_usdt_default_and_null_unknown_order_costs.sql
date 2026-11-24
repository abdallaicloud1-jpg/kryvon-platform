-- Restore the owner's requested default currency and prevent unverified provider costs
-- from being recorded as zero-profit certainty on new orders.
update public.site_settings
set default_currency = 'USDT'
where id = true
  and default_currency is distinct from 'USDT';

create or replace function private.validate_order_insert()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  v_service public.services%rowtype;
  v_settings public.site_settings%rowtype;
  v_uid uuid;
begin
  v_uid := auth.uid();
  if v_uid is null then
    raise exception 'Authentication required';
  end if;

  select * into v_service
  from public.services
  where id = new.service_id and is_active = true and status = 'available';

  if not found then raise exception 'Service is unavailable'; end if;

  select * into v_settings from public.site_settings where id = true;

  new.user_id := v_uid;
  new.service_name := v_service.name;
  new.status := 'pending';
  new.amount := v_service.price;
  new.currency := v_service.currency;
  new.cost_snapshot := v_service.cost_price;
  new.profit_snapshot := case
    when v_service.cost_price is null then null
    else coalesce(v_service.price, 0) - v_service.cost_price
  end;
  new.exchange_rate_snapshot := v_settings.usdt_to_egp;
  new.currency_snapshot := v_settings.default_currency;

  if v_service.currency = 'USDT' then
    new.amount_usdt := v_service.price;
    new.amount_egp := case when v_settings.usdt_to_egp is null then null
      else round(v_service.price * v_settings.usdt_to_egp, 2) end;
  else
    new.amount_egp := v_service.price;
    new.amount_usdt := case when v_settings.usdt_to_egp is null or v_settings.usdt_to_egp = 0 then null
      else round(v_service.price / v_settings.usdt_to_egp, 6) end;
  end if;

  new.updated_at := now();
  return new;
end;
$function$;
