-- KRYVON platform foundation
create schema if not exists private;
create table if not exists public.site_settings(id boolean primary key default true check(id=true),default_currency text not null default 'USDT' check(default_currency in ('USDT','EGP')),usdt_to_egp numeric(18,6),site_name text not null default 'KRYVON',maintenance_mode boolean not null default false,updated_at timestamptz not null default now());
insert into public.site_settings(id) values(true) on conflict(id) do nothing;
alter table public.service_categories add column if not exists name_ar text not null default '',add column if not exists description_ar text not null default '',add column if not exists sort_order integer not null default 0,add column if not exists is_active boolean not null default true;
alter table public.services add column if not exists name_ar text not null default '',add column if not exists description_ar text not null default '',add column if not exists requirements text not null default '',add column if not exists requirements_ar text not null default '',add column if not exists status text not null default 'available' check(status in ('available','paused','maintenance')),add column if not exists show_status_badge boolean not null default true,add column if not exists sort_order integer not null default 0,add column if not exists image_url text,add column if not exists updated_at timestamptz not null default now();
alter table public.orders add column if not exists exchange_rate_snapshot numeric(18,6),add column if not exists amount_usdt numeric(18,6),add column if not exists amount_egp numeric(18,2),add column if not exists currency_snapshot text,add column if not exists assigned_to uuid references auth.users(id),add column if not exists admin_note text,add column if not exists customer_note_ar text;
alter table public.orders drop constraint if exists orders_status_check;alter table public.orders add constraint orders_status_check check(status in ('pending','confirmed','processing','completed','cancelled','rejected'));
alter table public.wallet_accounts alter column currency set default 'USDT';alter table public.wallet_transactions add column if not exists currency text not null default 'USDT',add column if not exists metadata jsonb not null default '{}'::jsonb;
create or replace function private.is_admin() returns boolean language sql stable security invoker set search_path='' as $$ select exists(select 1 from public.profiles p where p.id=(select auth.uid()) and p.role='admin'); $$;
revoke all on function private.is_admin() from public,anon;grant usage on schema private to authenticated;grant execute on function private.is_admin() to authenticated;
alter table public.site_settings enable row level security;
drop policy if exists site_settings_read_all on public.site_settings;create policy site_settings_read_all on public.site_settings for select to anon,authenticated using(true);
drop policy if exists site_settings_admin_all on public.site_settings;create policy site_settings_admin_all on public.site_settings for all to authenticated using((select private.is_admin())) with check((select private.is_admin()));
drop policy if exists categories_admin_manage on public.service_categories;create policy categories_admin_manage on public.service_categories for all to authenticated using((select private.is_admin())) with check((select private.is_admin()));
drop policy if exists services_admin_manage on public.services;create policy services_admin_manage on public.services for all to authenticated using((select private.is_admin())) with check((select private.is_admin()));
drop policy if exists orders_admin_read on public.orders;create policy orders_admin_read on public.orders for select to authenticated using((select private.is_admin()));
drop policy if exists orders_admin_update on public.orders;create policy orders_admin_update on public.orders for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
drop policy if exists profiles_admin_read on public.profiles;create policy profiles_admin_read on public.profiles for select to authenticated using((select private.is_admin()));
drop policy if exists profiles_admin_update on public.profiles;create policy profiles_admin_update on public.profiles for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
drop policy if exists wallet_admin_read on public.wallet_accounts;create policy wallet_admin_read on public.wallet_accounts for select to authenticated using((select private.is_admin()));
drop policy if exists wallet_tx_admin_read on public.wallet_transactions;create policy wallet_tx_admin_read on public.wallet_transactions for select to authenticated using((select private.is_admin()));
create or replace function public.create_service_order(p_service_id uuid,p_customer_note text default '') returns public.orders language plpgsql security definer set search_path='' as $$
declare v_service public.services%rowtype;v_settings public.site_settings%rowtype;v_order public.orders%rowtype;v_usdt numeric(18,6);v_egp numeric(18,2);
begin
if auth.uid() is null then raise exception 'Authentication required';end if;
select * into v_service from public.services where id=p_service_id and is_active=true and status='available';if not found then raise exception 'Service is unavailable';end if;
select * into v_settings from public.site_settings where id=true;
if v_service.currency='USDT' then v_usdt:=v_service.price;v_egp:=case when v_settings.usdt_to_egp is null then null else round(v_usdt*v_settings.usdt_to_egp,2) end;
else v_egp:=v_service.price;v_usdt:=case when v_settings.usdt_to_egp is null or v_settings.usdt_to_egp=0 then null else round(v_egp/v_settings.usdt_to_egp,6) end;end if;
insert into public.orders(user_id,service_id,service_name,status,amount,currency,customer_note,exchange_rate_snapshot,amount_usdt,amount_egp,currency_snapshot) values(auth.uid(),v_service.id,v_service.name,'pending',v_service.price,v_service.currency,coalesce(p_customer_note,''),v_settings.usdt_to_egp,v_usdt,v_egp,v_settings.default_currency) returning * into v_order;return v_order;end;$$;
revoke all on function public.create_service_order(uuid,text) from public,anon;grant execute on function public.create_service_order(uuid,text) to authenticated;
grant select on public.site_settings to anon,authenticated;grant insert,update,delete on public.site_settings to authenticated;grant select,insert,update,delete on public.service_categories,public.services to authenticated;grant select,update on public.orders to authenticated;grant select,update on public.profiles to authenticated;grant select on public.wallet_accounts,public.wallet_transactions to authenticated;
create or replace function private.validate_order_insert()
returns trigger language plpgsql security definer set search_path=''
as $
declare v_service public.services%rowtype; v_settings public.site_settings%rowtype; v_uid uuid;
begin
 v_uid:=auth.uid(); if v_uid is null then raise exception 'Authentication required'; end if;
 select * into v_service from public.services where id=new.service_id and is_active=true and status='available';
 if not found then raise exception 'Service is unavailable'; end if;
 select * into v_settings from public.site_settings where id=true;
 new.user_id:=v_uid; new.service_name:=v_service.name; new.status:='pending'; new.amount:=v_service.price; new.currency:=v_service.currency;
 new.exchange_rate_snapshot:=v_settings.usdt_to_egp; new.currency_snapshot:=v_settings.default_currency;
 if v_service.currency='USDT' then new.amount_usdt:=v_service.price; new.amount_egp:=case when v_settings.usdt_to_egp is null then null else round(v_service.price*v_settings.usdt_to_egp,2) end;
 else new.amount_egp:=v_service.price; new.amount_usdt:=case when v_settings.usdt_to_egp is null or v_settings.usdt_to_egp=0 then null else round(v_service.price/v_settings.usdt_to_egp,6) end; end if;
 new.updated_at:=now(); return new;
end;$;
revoke all on function private.validate_order_insert() from public,anon,authenticated;
drop trigger if exists validate_order_before_insert on public.orders;
create trigger validate_order_before_insert before insert on public.orders for each row execute function private.validate_order_insert();
create or replace function private.prevent_profile_role_escalation() returns trigger language plpgsql security definer set search_path='' as $ begin if new.role is distinct from old.role and not private.is_admin() then raise exception 'Only an administrator can change profile roles'; end if; return new; end; $;\nrevoke all on function private.prevent_profile_role_escalation() from public,anon,authenticated; drop trigger if exists protect_profile_role on public.profiles; create trigger protect_profile_role before update on public.profiles for each row execute function private.prevent_profile_role_escalation();\ncreate index if not exists services_category_sort_idx on public.services(category_id,sort_order);create index if not exists orders_user_created_idx on public.orders(user_id,created_at desc);create index if not exists orders_status_created_idx on public.orders(status,created_at desc);
