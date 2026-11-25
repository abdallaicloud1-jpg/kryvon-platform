ALTER TABLE public.site_settings
ADD COLUMN IF NOT EXISTS ramadan_theme jsonb NOT NULL
DEFAULT '{"enabled":false,"style":"crescent","title":"رمضان كريم","subtitle":"كل عام وأنتم بخير من KRYVON","banner":true,"start_date":null,"end_date":null}'::jsonb;
