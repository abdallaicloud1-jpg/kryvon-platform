# KRYVON Platform

ENGINEERED FOR WHAT'S NEXT.

## Stack
Static HTML/CSS/JavaScript frontend, Supabase Auth and PostgreSQL with RLS, Vercel hosting, GitHub source control.

## Implemented foundation
- Bilingual English/Arabic UI with RTL support.
- Customer signup/login using Supabase Auth and email confirmation flow.
- Public catalog with category filters, bilingual service fields, editable prices and availability.
- Customer profile, order history, wallet balance view.
- Owner console for service CRUD, order status updates, customer list, default currency and FX settings.
- USDT/EGP currency display; conversion remains unavailable until the owner sets the rate.
- Database RPC creates orders using authoritative service prices and stores currency and FX snapshots.
- Admin-only RLS policies and private authorization helper.

## Required owner setup
The only existing profile is currently role=customer. After identifying the correct owner auth user UUID, promote that account explicitly in the Supabase SQL editor:
UPDATE public.profiles SET role='admin' WHERE id='<verified-auth-user-uuid>';

Configure email confirmation and production redirect URLs in Supabase Auth. Enable leaked-password protection. Set the current USDT/EGP exchange rate from the owner console.

## Not yet enabled
Real-money deposits/withdrawals, payment gateway webhooks, professional payouts, external service-provider integrations, scheduled security monitoring, push notifications, and Android/iOS apps require additional provider setup and testing. No secret service-role key is used in the browser.

Only legitimate diagnostics, official account recovery and authorized technical support workflows should be listed. Do not add functions that bypass device or account security controls.
