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
