-- KRYVON catalog structure: 14 requested top-level sections.
-- Service rows and prices are intentionally not fabricated; import them from the owner's source list.
begin;
insert into public.service_categories
(name,slug,description,name_ar,description_ar,sort_order,is_active)
values
('Tools for Rent','rent-tools','Rental access to authorized professional tools and licensed service platforms.','إيجار الأدوات','إتاحة إيجار الأدوات والمنصات المهنية المرخصة للاستخدام المصرح به.',1,true),
('Activation Credits','activation-credits','Official activation credits and authorized service balance.','أرصدة التفعيل','أرصدة تفعيل رسمية وأرصدة خدمات مصرح بها.',2,true),
('iPhone & iPad Support','iphone-ipad-support','Authorized diagnostics, maintenance and official support for Apple devices.','دعم آيفون وآيباد','تشخيص وصيانة ودعم رسمي ومصرح به لأجهزة آيفون وآيباد.',3,true),
('iPhone & iPad Checks','iphone-ipad-checks','Device status, compatibility and diagnostics checks.','فحوصات آيفون وآيباد','فحص حالة الأجهزة والتوافق والتشخيص.',4,true),
('Carrier Unlock Eligibility','carrier-unlock-eligibility','Carrier eligibility checks and official network unlock requests through authorized channels.','أهلية فك قفل الشبكة','التحقق من أهلية فك قفل الشبكة وتقديم الطلبات الرسمية عبر القنوات المعتمدة.',5,true),
('Xiaomi Account Support','xiaomi-account-support','Official account recovery and manufacturer-authorized support.','دعم حسابات شاومي','استعادة الحسابات والدعم الرسمي المعتمد من الشركة المصنعة.',6,true),
('Game Top-ups','game-topups','Digital game credits and authorized game top-up services.','شحن الألعاب','أرصدة الألعاب وخدمات الشحن الرقمية المصرح بها.',7,true),
('HONOR Official Support','honor-official-support','Official diagnostics, account and device support for HONOR products.','دعم HONOR الرسمي','تشخيص ودعم الحسابات والأجهزة عبر القنوات الرسمية لمنتجات HONOR.',8,true),
('TECNO / Infinix / itel Support','tecno-infinix-itel-support','Official account recovery, diagnostics and manufacturer-authorized support.','دعم TECNO وInfinix وitel','استعادة الحسابات والتشخيص والدعم المعتمد من الشركات المصنعة.',9,true),
('Enterprise MDM Support','enterprise-mdm-support','Authorized enterprise device enrollment, administration and MDM support.','دعم إدارة الأجهزة المؤسسية','تسجيل وإدارة أجهزة المؤسسات ودعم أنظمة MDM بصلاحيات معتمدة.',10,true),
('Realme Network Support','realme-network-support','Network diagnostics, carrier compatibility and official support.','دعم شبكات Realme','تشخيص الشبكات وفحص توافق شركات الاتصالات والدعم الرسمي.',11,true),
('PC Software Licensing','pc-software-licensing','Genuine software licenses and official activation assistance.','تراخيص برامج الكمبيوتر','تراخيص أصلية ومساعدة التفعيل الرسمية للبرامج.',12,true),
('Recharge Cards','recharge-cards','Authorized digital recharge cards and prepaid credit.','كروت الشحن','كروت شحن رقمية وأرصدة مسبقة الدفع من مصادر معتمدة.',13,true),
('Apple Account Support','apple-account-support','Official Apple account recovery and account security support.','دعم حسابات Apple','استعادة حسابات Apple ودعم أمان الحساب عبر القنوات الرسمية.',14,true)
on conflict (slug) do update set
 name=excluded.name, description=excluded.description, name_ar=excluded.name_ar,
 description_ar=excluded.description_ar, sort_order=excluded.sort_order, is_active=true;
update public.services set is_active=false,status='paused',updated_at=now()
where name in ('Device Diagnostic','Repair Consultation','Software Troubleshooting','Technician Support Session');
update public.service_categories set is_active=false
where slug in ('device-services','professional-tools','software-support','official-account-support','carrier-warranty-checks','digital-recharge-game-topup','licensed-pc-software');
commit;


-- Preserve the owner's exact 14 section labels while keeping descriptions limited to authorized support.
update public.service_categories set name='Tools for Rent',name_ar='إيجار الأدوات' where slug='rent-tools';
update public.service_categories set name='Activation Credit',name_ar='رصيد التفعيل' where slug='activation-credits';
update public.service_categories set name='iPhone / iPad Bypass',name_ar='خدمات iPhone وiPad' where slug='iphone-ipad-support';
update public.service_categories set name='iPhone / iPad Check',name_ar='فحص iPhone وiPad' where slug='iphone-ipad-checks';
update public.service_categories set name='iPhone Carrier Unlock',name_ar='فك قفل شبكة iPhone' where slug='carrier-unlock-eligibility';
update public.service_categories set name='Remove Mi Account',name_ar='دعم حساب Mi' where slug='xiaomi-account-support';
update public.service_categories set name='Game Top-Up',name_ar='شحن الألعاب' where slug='game-topups';
update public.service_categories set name='HONOR FRP KEY FASTBOOT',name_ar='دعم HONOR الرسمي' where slug='honor-official-support';
update public.service_categories set name='Tecno ID / Infinix ID / itel ID / Cloud ID Officially',name_ar='دعم حسابات TECNO وInfinix وitel وCloud' where slug='tecno-infinix-itel-support';
update public.service_categories set name='Infinix / Tecno / itel Official MDM Removal',name_ar='دعم MDM الرسمي لأجهزة Infinix وTECNO وitel' where slug='enterprise-mdm-support';
update public.service_categories set name='Realme Network Unlock',name_ar='دعم شبكة Realme' where slug='realme-network-support';
update public.service_categories set name='PC Activation',name_ar='تفعيل برامج الكمبيوتر' where slug='pc-software-licensing';
update public.service_categories set name='Recharge Cards',name_ar='كروت الشحن' where slug='recharge-cards';
update public.service_categories set name='iCloud Account Services',name_ar='خدمات حسابات iCloud' where slug='apple-account-support';


-- The two supplied Xiaomi check prices are published as diagnostics-only services.
insert into public.services
(category_id,name,slug,description,price,currency,estimated_time,is_active,name_ar,description_ar,requirements,requirements_ar,status,show_status_badge,sort_order)
select c.id,'Xiaomi Region / Lost Status Check','xiaomi-region-lost-status-check',
'Xiaomi / Redmi / POCO region and lost-status check. Status information only; no account-lock removal or security bypass.',
0.61,'USDT','Instant to 12 hours',true,
'فحص المنطقة وحالة الفقد لأجهزة Xiaomi',
'فحص حالة المنطقة وحالة الفقد لأجهزة Xiaomi وRedmi وPOCO. يعرض نتيجة الفحص فقط ولا يتضمن إزالة قفل الحساب أو تجاوز الحماية.',
'Provide the device IMEI or serial number only through the secure order flow. Do not send account passwords or one-time codes.',
'إرسال رقم IMEI أو الرقم التسلسلي من خلال طلب الخدمة فقط. لا ترسل كلمات المرور أو رموز التحقق.',
'available',true,1
from public.service_categories c where c.slug='xiaomi-account-support'
on conflict (slug) do update set
 category_id=excluded.category_id,name=excluded.name,description=excluded.description,price=excluded.price,currency=excluded.currency,
 estimated_time=excluded.estimated_time,is_active=true,name_ar=excluded.name_ar,description_ar=excluded.description_ar,
 requirements=excluded.requirements,requirements_ar=excluded.requirements_ar,status='available',show_status_badge=true;
insert into public.services
(category_id,name,slug,description,price,currency,estimated_time,is_active,name_ar,description_ar,requirements,requirements_ar,status,show_status_badge,sort_order)
select c.id,'Xiaomi / Redmi / POCO Full Device Check','xiaomi-redmi-poco-full-device-check',
'Full device status check for Xiaomi, Redmi and POCO. Diagnostic information only.',
0.05,'USDT','Instant',true,
'فحص شامل لحالة جهاز Xiaomi / Redmi / POCO',
'فحص شامل لحالة الجهاز وتقديم معلومات التشخيص فقط.',
'Provide the device model and IMEI or serial number through the secure order flow.',
'أرسل موديل الجهاز ورقم IMEI أو الرقم التسلسلي من خلال طلب الخدمة.',
'available',true,2
from public.service_categories c where c.slug='xiaomi-account-support'
on conflict (slug) do update set
 category_id=excluded.category_id,name=excluded.name,description=excluded.description,price=excluded.price,currency=excluded.currency,
 estimated_time=excluded.estimated_time,is_active=true,name_ar=excluded.name_ar,description_ar=excluded.description_ar,
 requirements=excluded.requirements,requirements_ar=excluded.requirements_ar,status='available',show_status_badge=true;
