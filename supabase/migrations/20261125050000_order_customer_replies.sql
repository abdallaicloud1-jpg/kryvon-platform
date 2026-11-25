alter table public.orders
  add column if not exists customer_message text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname='orders_customer_message_length_check'
      and conrelid='public.orders'::regclass
  ) then
    alter table public.orders
      add constraint orders_customer_message_length_check
      check (customer_message is null or char_length(customer_message) <= 1000);
  end if;
end $$;

create or replace function public.admin_refund_service_order(
  p_order_id uuid,
  p_admin_note text default null,
  p_customer_message text default null
)
returns public.orders
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_order public.orders%rowtype;
  v_debit_count integer;
  v_balance numeric;
begin
  if auth.uid() is null or not private.is_admin() then
    raise exception 'Admin access required' using errcode='42501';
  end if;
  if char_length(coalesce(p_customer_message,'')) > 1000 then
    raise exception 'Customer message must be 1000 characters or less';
  end if;

  select * into v_order from public.orders where id=p_order_id for update;
  if not found then raise exception 'Order not found'; end if;
  if v_order.status in ('cancelled','rejected') then
    raise exception 'Order already cancelled or rejected';
  end if;
  if v_order.status='completed' then
    raise exception 'Completed orders cannot be refunded through this action';
  end if;

  if v_order.amount > 0 then
    select count(*) into v_debit_count
    from public.wallet_transactions
    where reference='order:'||v_order.id::text
      and user_id=v_order.user_id and type='debit'
      and status='posted' and amount=v_order.amount
      and currency=v_order.currency;
    if v_debit_count <> 1 then
      raise exception 'Matching original debit not found; manual review required';
    end if;
    insert into public.wallet_accounts(user_id,balance,currency,updated_at)
    values(v_order.user_id,0,v_order.currency,now())
    on conflict(user_id,currency) do nothing;
    update public.wallet_accounts
       set balance=balance+v_order.amount,updated_at=now()
     where user_id=v_order.user_id and currency=v_order.currency
     returning balance into v_balance;
    insert into public.wallet_transactions(user_id,type,amount,status,reference,description,currency,metadata)
    values(v_order.user_id,'credit',v_order.amount,'posted',
      'refund:order:'||v_order.id::text,
      'Refund for cancelled service order '||v_order.id::text,
      v_order.currency,
      jsonb_build_object('order_id',v_order.id,'admin_user_id',auth.uid(),'balance_after',v_balance));
  end if;

  update public.orders
     set status='cancelled',
         admin_note=case when coalesce(trim(p_admin_note),'')='' then 'Cancelled and refunded by owner' else p_admin_note end,
         customer_message=nullif(trim(coalesce(p_customer_message,'')),''),
         updated_at=now()
   where id=v_order.id returning * into v_order;

  insert into public.customer_activity_logs(customer_user_id,actor_user_id,actor_role,entity_type,entity_id,action,summary,details)
  values(v_order.user_id,auth.uid(),'admin','order',v_order.id::text,'refund',
    'Order cancelled and wallet refund issued',
    jsonb_build_object('amount',v_order.amount,'currency',v_order.currency,'order_id',v_order.id));
  return v_order;
end;
$function$;

revoke all on function public.admin_refund_service_order(uuid,text,text) from public, anon;
grant execute on function public.admin_refund_service_order(uuid,text,text) to authenticated;

create or replace function public.admin_refund_service_order(p_order_id uuid,p_admin_note text default null)
returns public.orders
language sql
security definer
set search_path = ''
as $function$
  select public.admin_refund_service_order(p_order_id,p_admin_note,null);
$function$;

revoke all on function public.admin_refund_service_order(uuid,text) from public, anon;
grant execute on function public.admin_refund_service_order(uuid,text) to authenticated;
