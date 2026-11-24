# KRYVON Platform

**ENGINEERED FOR WHAT'S NEXT**

## Production
- Store: https://kryvon-platform.vercel.app/
- Owner console: https://kryvon-platform.vercel.app/admin.html
- Hosting: Vercel, connected to GitHub branch `main`; pushes trigger production deployments.

## Stack
- Static HTML/CSS/JavaScript frontend
- Supabase Auth and PostgreSQL with Row Level Security
- Supabase Edge Functions for Telegram linking and login verification
- Vercel hosting and GitHub source control

## Implemented foundation
- Arabic/English storefront with RTL support and responsive layout.
- Public catalog browsing; authentication is required for account actions and order submission.
- Customer registration, sign-in, email confirmation flow, and password reset.
- Owner-only console with role verification for catalog, categories, orders, deposit requests, customers, settings, promotions, accounting, and provider records.
- Owner-managed bilingual categories and service names, descriptions, prices, costs, and availability.
- Customer profile, order history, wallet balance view, and manual wallet deposit requests.
- **EGP is the current default display currency** and can be changed by the owner; USDT is also supported. Each customer has separate EGP and USDT wallet balances.
- Service order creation is handled by a database RPC. The database rejects services with NULL prices, blocks direct client inserts into orders, and performs the order insert, matching-currency wallet debit, and debit-ledger entry in one transaction.
- A failed/insufficient-balance order rolls back instead of leaving an unpaid order row.
- Provider cost and profit snapshots remain NULL when no provider cost is configured; unknown costs are not silently treated as zero.
- Telegram bot linking and OTP-based login verification are implemented in Supabase Edge Function `kryvon-telegram` (v4). Owner login has been confirmed by the owner; customer end-to-end testing remains open.
- Admin-only database policies and server-side authorization checks; no Supabase service-role key is used in browser code.
- Support contact is published through the WhatsApp support links.

## Current catalog / operational snapshot
Database snapshot checked on 2026-11-24:
- 28 active category records.
- 291 service records, all currently marked active/available.
- 84 services have a positive price; 207 services have no configured price and must not be sold until the owner sets one.
- Provider cost is still NULL for all 291 service records at the time of the snapshot.
- No provider integrations were registered.
- No customer orders, deposit requests, or wallet debit transactions were present at the time of the snapshot.
- Manual deposit approval exists; no real payment gateway or verified automatic payment webhook is configured.

Counts change as the owner edits the catalog and customers begin using the store.

## Database migrations
Migration files are stored under `supabase/migrations/`. Apply migrations in order and keep the repository history synchronized with the connected Supabase project.

Recent migrations:
- `202611240004_restore_usdt_default_and_null_unknown_order_costs.sql`
- `202611240005_index_provider_and_deposit_foreign_keys.sql`
- `20261124190000_multi_currency_customer_wallets.sql`
- `20261124193935_atomic_order_debit_and_price_validation.sql`

## Not yet ready for public commercial launch
- Successful order/debit/refund end-to-end test using a dedicated funded test account.
- Real payment gateway processing and verified payment webhooks.
- Automated provider API execution and callbacks; no provider integrations are currently registered.
- Owner-entered prices for the 207 unpriced services and verified provider costs for services intended for sale.
- Customer end-to-end test of Telegram linking and OTP login.
- Automated end-to-end tests for signup, order creation, deposit review, and owner workflows.
- Verify payment receiving details before publishing them.
- Production legal pages: terms, privacy, refund/cancellation policy, and service-specific disclosures.
- Custom company domain, analytics, SEO metadata review, and launch monitoring.
- Leaked-password protection and final security review.

## Owner launch checklist
1. Enter and verify prices only for services approved for sale.
2. Enter actual provider costs; do not guess or auto-fill unknown costs.
3. Test the full order lifecycle with a dedicated funded test account, including insufficient balance and cancellation/refund handling.
4. Configure and test payment receiving destinations and gateway webhooks before accepting real payments.
5. Add official provider API documentation and credentials using server-side secrets only.
6. Test customer Telegram linking and OTP login, then test every owner action.
7. Enable leaked-password protection and review database security advisories.
8. Complete policies and legal review before accepting real payments.
