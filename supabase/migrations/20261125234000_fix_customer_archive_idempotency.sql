create or replace function public.admin_customer_list()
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
set search_path = ''
as $$
begin
  if not private.is_admin() then
    raise exception 'admin access required' using errcode='42501';
  end if;

  return query
  select
    u.id,
    u.email::text,
    u.email_confirmed_at,
    (u.banned_until is null or u.banned_until <= now()),
    u.created_at,
    u.last_sign_in_at,
    p.full_name,
    p.phone,
    coalesce(max(w.balance) filter (where w.currency='USDT'),0),
    coalesce(max(w.balance) filter (where w.currency='EGP'),0),
    count(distinct o.id),
    count(distinct o.id) filter (where o.status in ('pending','processing'))
  from auth.users u
  join public.profiles p on p.id=u.id
  left join public.wallet_accounts w on w.user_id=u.id
  left join public.orders o on o.user_id=u.id
  where p.role='customer'
    and coalesce(p.is_deleted,false)=false
  group by u.id,p.full_name,p.phone
  order by u.created_at desc;
end;
$$;

create or replace function public.admin_archive_customer(p_user_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_profile jsonb;
  v_email text;
  v_auth jsonb;
  v_report jsonb;
  v_archive_id uuid;
  v_existing_report jsonb;
begin
  if auth.uid() is null or not private.is_admin() then
    raise exception 'غير مصرح بهذا الإجراء.' using errcode='42501';
  end if;

  -- Lock the customer row so two clicks cannot race each other.
  select to_jsonb(p) into v_profile
  from public.profiles p
  where p.id=p_user_id and p.role='customer'
  for update;

  if v_profile is null then
    raise exception 'العميل غير موجود أو لا يملك ملف عميل صالحًا.';
  end if;

  -- Make retries safe: if the first request already archived the customer,
  -- return the saved archive instead of showing a misleading failure.
  if coalesce((v_profile->>'is_deleted')::boolean,false) then
    select d.id,d.report into v_archive_id,v_existing_report
    from public.deleted_customers d
    where d.user_id=p_user_id;
    if v_archive_id is not null and v_existing_report is not null then
      return jsonb_build_object(
        'ok',true,
        'already_archived',true,
        'archive_id',v_archive_id,
        'report',v_existing_report
      );
    end if;
    raise exception 'العميل مؤرشف بالفعل، لكن نسخة الأرشيف غير موجودة. لم يتم إجراء حذف إضافي.';
  end if;

  select jsonb_build_object(
    'id',u.id,
    'email',u.email,
    'created_at',u.created_at,
    'last_sign_in_at',u.last_sign_in_at,
    'email_confirmed_at',u.email_confirmed_at,
    'phone',u.phone,
    'user_metadata',u.raw_user_meta_data
  ),u.email
  into v_auth,v_email
  from auth.users u
  where u.id=p_user_id;

  if v_auth is null then
    raise exception 'تعذر العثور على حساب المصادقة المرتبط بالعميل.';
  end if;

  v_report := jsonb_build_object(
    'schema','kryvon.customer.archive.v1',
    'generated_at',now(),
    'customer',jsonb_build_object('profile',v_profile,'auth',coalesce(v_auth,'{}'::jsonb)),
    'orders',coalesce((select jsonb_agg(to_jsonb(x) order by x.created_at desc) from public.orders x where x.user_id=p_user_id),'[]'::jsonb),
    'wallet_accounts',coalesce((select jsonb_agg(to_jsonb(x)) from public.wallet_accounts x where x.user_id=p_user_id),'[]'::jsonb),
    'wallet_transactions',coalesce((select jsonb_agg(to_jsonb(x) order by x.created_at desc) from public.wallet_transactions x where x.user_id=p_user_id),'[]'::jsonb),
    'wallet_deposit_requests',coalesce((select jsonb_agg(to_jsonb(x) order by x.created_at desc) from public.wallet_deposit_requests x where x.user_id=p_user_id),'[]'::jsonb),
    'telegram_links',coalesce((select jsonb_agg(to_jsonb(x)) from public.telegram_links x where x.user_id=p_user_id),'[]'::jsonb),
    'activity_log',coalesce((select jsonb_agg(to_jsonb(x) order by x.created_at desc) from public.customer_activity_logs x where x.customer_user_id=p_user_id),'[]'::jsonb)
  );

  insert into public.deleted_customers(user_id,customer_name,email,deleted_by,report,status)
  values(p_user_id,coalesce(v_profile->>'full_name',v_email,'عميل'),v_email,auth.uid(),v_report,'deleted')
  on conflict(user_id) do update set
    customer_name=excluded.customer_name,
    email=excluded.email,
    deleted_by=excluded.deleted_by,
    deleted_at=now(),
    report=excluded.report,
    status='deleted'
  returning id into v_archive_id;

  update auth.users
    set banned_until=now()+interval '100 years',
        updated_at=now()
    where id=p_user_id;

  delete from auth.sessions where user_id=p_user_id;
  update public.profiles set is_deleted=true where id=p_user_id;

  insert into public.customer_activity_logs(
    customer_user_id,actor_user_id,actor_role,entity_type,entity_id,action,summary,details
  ) values (
    p_user_id,auth.uid(),'admin','customer',p_user_id::text,
    'customer_archived','تم نقل العميل إلى سلة المهملات وتعطيل دخوله وحفظ تقريره',
    jsonb_build_object('archive_id',v_archive_id)
  );

  return jsonb_build_object(
    'ok',true,
    'already_archived',false,
    'archive_id',v_archive_id,
    'report',v_report
  );
end;
$$;

revoke all on function public.admin_customer_list() from public,anon;
grant execute on function public.admin_customer_list() to authenticated;
revoke all on function public.admin_archive_customer(uuid) from public,anon;
grant execute on function public.admin_archive_customer(uuid) to authenticated;