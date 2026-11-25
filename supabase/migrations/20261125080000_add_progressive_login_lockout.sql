create table if not exists public.kryvon_login_throttles (email_hash text primary key, failures integer not null default 0 check (failures >= 0), locked_until timestamptz, updated_at timestamptz not null default now());
alter table public.kryvon_login_throttles enable row level security;
revoke all on table public.kryvon_login_throttles from public, anon, authenticated;
grant all on table public.kryvon_login_throttles to service_role;
create or replace function public.kryvon_login_throttle(p_email_hash text, p_action text) returns integer language plpgsql security definer set search_path = public, pg_temp as $$
declare v_row public.kryvon_login_throttles%rowtype; v_failures integer; v_wait integer := 0;
begin
 if p_email_hash is null or length(p_email_hash) <> 64 then raise exception 'Invalid login throttle key'; end if;
 if p_action = 'reset' then delete from public.kryvon_login_throttles where email_hash = p_email_hash; return 0;
 elsif p_action = 'check' then select * into v_row from public.kryvon_login_throttles where email_hash = p_email_hash; if not found or v_row.locked_until is null or v_row.locked_until <= now() then return 0; end if; return greatest(1,ceil(extract(epoch from (v_row.locked_until-now())))::integer);
 elsif p_action <> 'fail' then raise exception 'Invalid throttle action'; end if;
 insert into public.kryvon_login_throttles(email_hash,failures,updated_at) values(p_email_hash,1,now()) on conflict(email_hash) do nothing;
 select * into v_row from public.kryvon_login_throttles where email_hash=p_email_hash for update;
 if v_row.locked_until is not null and v_row.locked_until>now() then return greatest(1,ceil(extract(epoch from (v_row.locked_until-now())))::integer); end if;
 v_failures:=v_row.failures+1;
 if v_failures<=3 then update public.kryvon_login_throttles set failures=v_failures,locked_until=null,updated_at=now() where email_hash=p_email_hash; return 0; end if;
 v_wait:=case when v_failures=4 then 30 when v_failures=5 then 60 when v_failures=6 then 3600 when v_failures=7 then 86400 else 604800 end;
 update public.kryvon_login_throttles set failures=v_failures,locked_until=now()+make_interval(secs=>v_wait),updated_at=now() where email_hash=p_email_hash; return v_wait;
end; $$;
revoke all on function public.kryvon_login_throttle(text,text) from public,anon,authenticated;
grant execute on function public.kryvon_login_throttle(text,text) to service_role;