-- KRYVON: independent USDT and EGP wallets per customer
-- Preserve each existing balance in its recorded currency; create the missing currency row at zero.

alter table public.wallet_accounts drop constraint if exists wallet_accounts_pkey;
alter table public.wallet_accounts alter column currency set default 'USDT';
alter table public.wallet_accounts add constraint wallet_accounts_currency_check check (currency in ('USDT','EGP'));
alter table public.wallet_accounts add constraint wallet_accounts_pkey primary key (user_id, currency);

insert into public.wallet_accounts(user_id,balance,currency,updated_at)
select u.id,0,'USDT',now() from auth.users u
where not exists (
  select 1 from public.wallet_accounts w where w.user_id=u.id and w.currency='USDT'
)
on conflict (user_id,currency) do nothing;

insert into public.wallet_accounts(user_id,balance,currency,updated_at)
select u.id,0,'EGP',now() from auth.users u
where not exists (
  select 1 from public.wallet_accounts w where w.user_id=u.id and w.currency='EGP'
)
on conflict (user_id,currency) do nothing;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
begin
  insert into public.profiles(id, full_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name',''));
  insert into public.wallet_accounts(user_id,balance,currency,updated_at)
  values
    (new.id,0,'USDT',now()),
    (new.id,0,'EGP',now())
  on conflict (user_id,currency) do nothing;
  return new;
end;
$function$;

create or replace function public.admin_adjust_customer_wallet(
  p_user_id uuid, p_amount numeric, p_currency text, p_reason text
)
returns numeric
language plpgsql
security definer
set search_path to ''
as $function$
declare v_balance numeric;
begin
  if not private.is_admin() then
    raise exception 'admin access required' using errcode='42501';
  end if;
  if p_user_id = auth.uid() then
    raise exception 'use normal wallet flow for own account';
  end if;
  if p_amount is null or p_amount=0 or abs(p_amount)>1000000 then
    raise exception 'invalid adjustment amount';
  end if;
  if p_currency not in ('USDT','EGP') then
    raise exception 'invalid currency';
  end if;
  if coalesce(length(trim(p_reason)),0)<3 then
    raise exception 'reason is required';
  end if;

  insert into public.wallet_accounts(user_id,balance,currency,updated_at)
  values(p_user_id,0,p_currency,now())
  on conflict(user_id,currency) do nothing;

  update public.wallet_accounts
     set balance=balance+p_amount,updated_at=now()
   where user_id=p_user_id and currency=p_currency and balance+p_amount>=0
   returning balance into v_balance;
  if not found then
    raise exception 'adjustment would make wallet balance negative';
  end if;

  insert into public.wallet_transactions(user_id,type,amount,status,reference,description,created_at,currency,metadata)
  values(
    p_user_id,
    case when p_amount>0 then 'credit' else 'debit' end,
    abs(p_amount),
    'posted',
    'owner-adjust:'||gen_random_uuid()::text,
    trim(p_reason),
    now(),
    p_currency,
    jsonb_build_object('admin_user_id',auth.uid(),'adjustment_type',case when p_amount>0 then 'credit' else 'debit' end)
  );
  return v_balance;
end;
$function$;

create or replace function public.review_wallet_deposit(
  p_request_id uuid, p_approve boolean, p_admin_note text default null
)
returns public.wallet_deposit_requests
language plpgsql
security definer
set search_path to ''
as $function$
declare v_req public.wallet_deposit_requests%rowtype;
begin
  if auth.uid() is null or not private.is_admin() then
    raise exception 'Admin access required' using errcode='42501';
  end if;

  select * into v_req
  from public.wallet_deposit_requests
  where id=p_request_id
  for update;

  if not found then raise exception 'Deposit request not found'; end if;
  if v_req.status <> 'pending' then raise exception 'Request already reviewed'; end if;

  if p_approve then
    insert into public.wallet_accounts(user_id,balance,currency,updated_at)
    values(v_req.user_id,v_req.amount,v_req.currency,now())
    on conflict(user_id,currency)
    do update set balance=public.wallet_accounts.balance+excluded.balance,updated_at=now();

    insert into public.wallet_transactions(
      user_id,type,amount,status,reference,description,currency,metadata,payment_method
    )
    values(
      v_req.user_id,'credit',v_req.amount,'posted',v_req.id::text,
      'Manual deposit approved by support',v_req.currency,
      jsonb_build_object('request_id',v_req.id,'method',v_req.payment_method),
      v_req.payment_method
    );

    update public.wallet_deposit_requests
       set status='approved',admin_note=p_admin_note,reviewed_by=auth.uid(),reviewed_at=now()
     where id=p_request_id returning * into v_req;
  else
    update public.wallet_deposit_requests
       set status='rejected',admin_note=p_admin_note,reviewed_by=auth.uid(),reviewed_at=now()
     where id=p_request_id returning * into v_req;
  end if;
  return v_req;
end;
$function$;

drop function if exists public.admin_customer_list();
create function public.admin_customer_list()
returns table(
  user_id uuid,
  email text,
  email_confirmed_at timestamptz,
  is_active boolean,
  auth_created_at timestamptz,
  last_sign_in_at timestamptz,
  full_name text,
  phone text,
  balance_usdt numeric,
  balance_egp numeric,
  order_count bigint,
  active_order_count bigint
)
language plpgsql
security definer
set search_path to ''
as $function$
begin
  if not private.is_admin() then
    raise exception 'admin access required' using errcode='42501';
  end if;
  return query
  select
    u.id,
    u.email::text,
    u.email_confirmed_at,
    (u.banned_until is null or u.banned_until<=now()),
    u.created_at,
    u.last_sign_in_at,
    p.full_name,
    p.phone,
    coalesce(max(w.balance) filter (where w.currency='USDT'),0),
    coalesce(max(w.balance) filter (where w.currency='EGP'),0),
    count(distinct o.id),
    count(distinct o.id) filter(where o.status in ('pending','processing'))
  from auth.users u
  left join public.profiles p on p.id=u.id
  left join public.wallet_accounts w on w.user_id=u.id
  left join public.orders o on o.user_id=u.id
  group by u.id,p.full_name,p.phone
  order by u.created_at desc;
end;
$function$;
revoke all on function public.admin_customer_list() from public;
revoke all on function public.admin_customer_list() from anon;
grant execute on function public.admin_customer_list() to authenticated;
