-- KRYVON follow-up: consolidate permissive RLS policies, seed safe bilingual categories and service labels.
drop policy if exists orders_admin_read on public.orders;
drop policy if exists orders_select_own on public.orders;
create policy orders_select_owner_or_admin on public.orders for select to authenticated using(user_id=(select auth.uid()) or (select private.is_admin()));

drop policy if exists profiles_admin_read on public.profiles;
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_owner_or_admin on public.profiles for select to authenticated using(id=(select auth.uid()) or (select private.is_admin()));
drop policy if exists profiles_admin_update on public.profiles;
drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_owner_or_admin on public.profiles for update to authenticated using(id=(select auth.uid()) or (select private.is_admin())) with check(id=(select auth.uid()) or (select private.is_admin()));

drop policy if exists categories_admin_manage on public.service_categories;
drop policy if exists categories_read_active on public.service_categories;
create policy categories_read_public on public.service_categories for select to anon,authenticated using(true);
create policy categories_admin_insert on public.service_categories for insert to authenticated with check((select private.is_admin()));
create policy categories_admin_update on public.service_categories for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
create policy categories_admin_delete on public.service_categories for delete to authenticated using((select private.is_admin()));

drop policy if exists services_admin_manage on public.services;
drop policy if exists services_read_active on public.services;
create policy services_read_public on public.services for select to anon using(is_active=true);
create policy services_read_authenticated on public.services for select to authenticated using(is_active=true or (select private.is_admin()));
create policy services_admin_insert on public.services for insert to authenticated with check((select private.is_admin()));
create policy services_admin_update on public.services for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
create policy services_admin_delete on public.services for delete to authenticated using((select private.is_admin()));

drop policy if exists site_settings_admin_all on public.site_settings;
drop policy if exists site_settings_read_all on public.site_settings;
create policy site_settings_read_public on public.site_settings for select to anon,authenticated using(true);
create policy site_settings_admin_insert on public.site_settings for insert to authenticated with check((select private.is_admin()));
create policy site_settings_admin_update on public.site_settings for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
create policy site_settings_admin_delete on public.site_settings for delete to authenticated using((select private.is_admin()));

drop policy if exists wallet_admin_read on public.wallet_accounts;
drop policy if exists wallet_select_own on public.wallet_accounts;
create policy wallet_select_owner_or_admin on public.wallet_accounts for select to authenticated using(user_id=(select auth.uid()) or (select private.is_admin()));
drop policy if exists wallet_tx_admin_read on public.wallet_transactions;
drop policy if exists wallet_transactions_select_own on public.wallet_transactions;
create policy wallet_tx_select_owner_or_admin on public.wallet_transactions for select to authenticated using(user_id=(select auth.uid()) or (select private.is_admin()));

create index if not exists orders_service_id_idx on public.orders(service_id);
create index if not exists orders_assigned_to_idx on public.orders(assigned_to);
create index if not exists wallet_transactions_user_id_idx on public.wallet_transactions(user_id);

update public.service_categories set name_ar='خدمات الأجهزة',description_ar='فحص الأجهزة والدعم الفني المصرح به' where slug='device-services';
update public.service_categories set name_ar='أدوات المحترفين',description_ar='موارد وأدوات عمل فنيي الصيانة' where slug='professional-tools';
update public.service_categories set name_ar='دعم البرمجيات',description_ar='مساعدة برمجية مرخصة واستكشاف الأعطال' where slug='software-support';
insert into public.service_categories(name,slug,description,name_ar,description_ar,sort_order,is_active) values
('Official Account Support','official-account-support','Official account access, recovery guidance and identity verification support','دعم الحسابات الرسمي','مساعدة استعادة الحسابات والتحقق من الهوية عبر القنوات الرسمية',4,true),
('Carrier & Warranty Checks','carrier-warranty-checks','Device status, carrier compatibility and warranty checks','فحص الشبكات والضمان','التحقق من حالة الجهاز وتوافق الشبكات والضمان',5,true),
('Digital Recharge & Game Top-up','digital-recharge-game-topup','Digital recharge and game credit services','الشحن الرقمي وشحن الألعاب','خدمات الشحن الرقمي ورصيد الألعاب',6,true),
('Licensed PC Software','licensed-pc-software','Legitimate PC software activation and licensing assistance','برامج الكمبيوتر المرخصة','مساعدة تفعيل وتراخيص برامج الكمبيوتر الأصلية',7,true)
on conflict(slug) do update set name=excluded.name,description=excluded.description,name_ar=excluded.name_ar,description_ar=excluded.description_ar,sort_order=excluded.sort_order,is_active=true;

update public.services set name_ar='فحص وتشخيص الجهاز',description_ar='خدمة فحص منظمة للأجهزة المملوكة للعميل وتحديد الأعطال الظاهرة.' where slug='device-diagnostic';
update public.services set name_ar='استشارة إصلاح',description_ar='استشارة فنية وتقييم أولي لحالة الجهاز وخيارات الإصلاح.' where slug='repair-consultation';
update public.services set name_ar='استكشاف أعطال البرمجيات',description_ar='دعم برمجي مصرح به والمساعدة في تشخيص المشكلات.' where slug='software-troubleshooting';
update public.services set name_ar='جلسة دعم فني',description_ar='إرشاد فني عن بُعد لفنيي الصيانة وأصحاب الأجهزة.' where slug='technician-support-session';
