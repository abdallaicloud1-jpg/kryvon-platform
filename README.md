# KRYVON Platform

ENGINEERED FOR WHAT'S NEXT.

## Stack
Static HTML/CSS/JavaScript frontend, Supabase Auth and PostgreSQL with Row Level Security, Vercel hosting, GitHub source control.

## Implemented foundation
- Bilingual English/Arabic UI with RTL support and responsive layout.
- Customer signup/login using Supabase Auth and its email-confirmation flow.
- Public bilingual catalog with category filters, service availability states, and owner-managed prices/descriptions.
- Customer profile, order history, and wallet balance view (read-only).
- Owner console UI for service editing, order status updates, customer list, default currency and FX settings.
- USDT/EGP currency display; conversion remains unavailable until the owner sets a valid current rate.
- Order creation uses a database trigger to enforce the current service price, currency, and exchange-rate snapshot; customers cannot choose their own order amount or status.
- Admin-only RLS policies, private authorization helper, and protection against self-promoting a customer profile to admin.

## Database migrations
Apply in filename order:
- supabase/migrations/202611240001_kryvon_platform_foundation.sql
- supabase/migrations/202611240002_catalog_localization_and_rls_cleanup.sql

Both migrations have been applied to the connected Supabase project.

## Owner setup still required
The only existing profile currently has the customer role. Verify which Auth account is the owner, then promote only that verified account to admin in Supabase SQL Editor:
UPDATE public.profiles SET role='admin' WHERE id='<verified-auth-user-uuid>';

Set the current USDT/EGP exchange rate in the owner console. Enable leaked-password protection in Supabase Auth and confirm the production redirect URL for email verification.

## Catalog status
Seven safe categories are present. Four starter services are currently published; their existing EGP prices are starter values, not verified prices from another provider. Populate the rest of the final catalog and confirm every price before opening the store to customers. Services that bypass device/account security controls are intentionally excluded; use official diagnostics, account recovery and authorized support instead.

## Not yet enabled
Real-money deposits/withdrawals, payment gateway webhooks, professional assignment/payout workflows, external service-provider integrations, scheduled security monitoring, push notifications, and Android/iOS apps require additional provider setup and testing. No Supabase service-role key is used in browser code.
