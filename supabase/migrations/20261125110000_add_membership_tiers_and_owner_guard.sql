alter table public.profiles
  add column membership_tier text not null default 'basic';

alter table public.profiles
  add constraint profiles_membership_tier_check
  check (membership_tier in ('basic','premium','gold'));

alter table public.site_settings
  add column membership_config jsonb not null default
  '{
    "enabled": true,
    "tiers": {
      "basic": {
        "name_ar": "عادي",
        "name_en": "Basic",
        "subtitle_ar": "عضوية KRYVON الأساسية",
        "subtitle_en": "KRYVON essential membership",
        "color": "#8793A8",
        "glow": "#8793A833",
        "login_title_ar": "مرحبًا بك في KRYVON",
        "login_message_ar": "مساحتك الأساسية لإدارة خدماتك وطلباتك ومحفظتك.",
        "benefits_ar": ["الوصول إلى الخدمات المتاحة", "متابعة الطلبات والمحفظة", "الدعم الفني"]
      },
      "premium": {
        "name_ar": "Premium",
        "name_en": "Premium",
        "subtitle_ar": "تجربة أكثر تميزًا",
        "subtitle_en": "An elevated KRYVON experience",
        "color": "#00D4FF",
        "glow": "#00D4FF33",
        "login_title_ar": "أهلًا بك في مساحة Premium",
        "login_message_ar": "تجربة KRYVON المميزة، مع وصول واضح لكل خدماتك وطلباتك.",
        "benefits_ar": ["كل مزايا العضوية العادية", "واجهة Premium مميزة", "أولوية الدعم حسب إعدادات المالك"]
      },
      "gold": {
        "name_ar": "Gold",
        "name_en": "Gold",
        "subtitle_ar": "عضوية KRYVON الأعلى",
        "subtitle_en": "The highest KRYVON membership",
        "color": "#FFC56B",
        "glow": "#FFC56B44",
        "login_title_ar": "مرحبًا بك في مساحة Gold",
        "login_message_ar": "أنت في مساحة Gold الخاصة بك على KRYVON.",
        "benefits_ar": ["كل مزايا Premium", "واجهة Gold خاصة", "مزايا إضافية يحددها المالك"]
      }
    }
  }'::jsonb;

create or replace function private.guard_profile_membership_tier()
returns trigger
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if auth.uid() is not null
     and not private.is_admin()
     and new.membership_tier is distinct from old.membership_tier then
    raise exception 'Membership tier can only be changed by the KRYVON owner.'
      using errcode = '42501';
  end if;
  return new;
end;
$function$;

drop trigger if exists guard_profile_membership_tier on public.profiles;
create trigger guard_profile_membership_tier
before update of membership_tier on public.profiles
for each row execute function private.guard_profile_membership_tier();
