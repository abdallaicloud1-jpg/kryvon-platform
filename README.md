# KRYVON Platform

**ENGINEERED FOR WHAT'S NEXT**  
Founded and owned by Abdullah Ayman.

## Production
- Store: https://kryvon-platform.vercel.app/
- Owner console: https://kryvon-platform.vercel.app/admin.html
- Hosting: Vercel, connected to GitHub branch `main`; pushes trigger production deployments.

## Stack
- Static HTML/CSS/JavaScript frontend
- Supabase Auth and PostgreSQL with Row Level Security
- Vercel hosting and GitHub source control

## Current implemented foundation
- Arabic/English storefront with RTL support and responsive layout.
- Public catalog browsing without requiring sign-in; authentication is required for account actions and order submission.
- Supabase customer registration, sign-in, email confirmation flow, and password reset.
- Owner-only console with role verification for catalog, categories, orders, deposit requests, customers, settings, promotions, accounting, and provider records.
- Owner-managed bilingual categories and service names, descriptions, prices, costs, and availability.
- Customer profile, order history, wallet balance view, and manual wallet deposit requests.
- USDT is the configured default display currency; EGP is supported with a configured conversion rate that must be verified before launch.
- Order creation derives service name, current price, currency, and exchange-rate snapshots from the database rather than trusting client-submitted prices.
- Provider cost and profit snapshots remain NULL when no provider cost is configured; unknown costs are not silently treated as zero.
- Admin-only database policies and server-side authorization checks; no Supabase service-role key is used in browser code.
- Support contact is published through the WhatsApp support links.

## Current catalog / operational snapshot
Database snapshot checked on 2026-11-24:
- 291 service records.
- 28 active category records (including nested carrier categories).
- 291 services currently marked active/available.
- Provider cost has not yet been entered for the current service catalog.
- No customer orders or wallet deposit requests were present at the time of the snapshot.
- No provider integrations were registered and no Supabase Edge Functions were deployed at the time of the snapshot.

Counts change as the owner edits the catalog and customers begin using the store.

## Database migrations
Migration files are stored under `supabase/migrations/` and should be applied in order. The connected Supabase project has the core platform, security, nested category, catalog, provider integration, and 2026-11-24 currency/cost-snapshot migrations recorded.

Recent migrations:
- `202611240004_restore_usdt_default_and_null_unknown_order_costs.sql`
- `202611240005_index_provider_and_deposit_foreign_keys.sql`
- `20261124190000_multi_currency_customer_wallets.sql`

## Not yet ready for public commercial launch
- Real payment gateway processing and verified payment webhooks.
- Automated provider API execution and callbacks; provider records are currently drafts only.
- Complete provider cost entry and price validation for all published services.
- Customer support ticketing and operational SLA.
- Telegram notifications and two-factor authentication integration.
- Automated end-to-end tests for signup, order creation, deposit review, and owner workflows.
- Verified final payment receiving details.
- Production legal pages: terms, privacy, refund/cancellation policy, and service-specific disclosures.
- Custom company domain, analytics, SEO metadata review, and launch monitoring.

## Owner launch checklist
1. Verify the current USDT/EGP rate and payment receiving destinations.
2. Review the 28 categories and remove/archive only confirmed duplicates.
3. Enter a real provider cost for every service intended for sale.
4. Test the full customer journey with a dedicated test account.
5. Test every owner action using the actual owner account.
6. Configure and test email redirect URLs, password protection settings, and stronger owner authentication.
7. Add official provider API documentation and credentials using server-side secrets only.
8. Complete policies and legal review before accepting real payments.
