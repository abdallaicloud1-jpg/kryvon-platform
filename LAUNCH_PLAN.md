# KRYVON — Official Launch Plan

Last reviewed: 2026-11-24
Production: https://kryvon-platform.vercel.app/
Admin: https://kryvon-platform.vercel.app/admin.html

This is the working launch checklist. A task is complete only after it has been tested and verified. Do not announce a fixed public launch date until all critical launch gates are closed.

## Status key
- [x] Implemented and verified at the stated level
- [ ] Not yet completed or not yet verified
- [!] Critical launch blocker / decision required

## Track A — Platform readiness

### A1. Current foundation
- [x] Public visitors can browse the catalog without signing in.
- [x] Login is required for account actions and order submission.
- [x] Support contact is displayed in the storefront.
- [x] EGP is the current default display currency and remains owner-changeable; USDT is supported.
- [x] Separate USDT and EGP customer wallet balances are implemented.
- [x] Unknown provider costs remain NULL rather than being treated as zero profit.
- [x] Owner order/deposit/provider action selectors were corrected in production.
- [ ] Test every owner action end-to-end using the real owner session.
- [ ] Test category/service create, edit, status toggle, and delete/archive behavior.
- [ ] Verify every customer-facing edit appears correctly in Arabic and English.

### A2. Accounts and access
- [x] Telegram linking and OTP login flow are implemented in Supabase Edge Function `kryvon-telegram` v4.
- [x] Owner Telegram OTP login was confirmed working by the owner.
- [ ] Test customer registration, sign-in, sign-out, password reset, and email confirmation.
- [ ] Verify Supabase redirect URLs and email delivery using a test account.
- [ ] Verify customer, owner, and admin permissions.
- [ ] Test Telegram linking and OTP login end-to-end with a dedicated customer account.
- [ ] Review owner account protection and session management.

### A3. Wallet and payments — critical
- [x] Separate currency wallets per customer; no automatic conversion between wallet balances.
- [x] Currency-isolated wallet credits, owner adjustments, and deposit approvals are implemented transactionally.
- [x] Database order creation rejects services with NULL prices.
- [x] Direct client INSERT access to the orders table is revoked; authenticated customers use the guarded order RPC.
- [x] Order creation now inserts the order, debits the matching-currency wallet, and writes the debit ledger entry in one database transaction.
- [x] Insufficient balance causes the order operation to fail and roll back instead of leaving an unpaid order.
- [ ] Run a successful order/debit test with a dedicated funded test account.
- [ ] Test insufficient balance and confirm no order or debit remains.
- [ ] Define and implement cancellation/refund behavior before paid orders are accepted.
- [ ] Test approved, rejected, duplicate, and repeated deposit-review requests.
- [ ] Verify payment receiving destinations and ownership before publishing them.
- [ ] Implement and verify payment gateway processing and signed/verified webhooks.
- [ ] Run a complete test: deposit → wallet credit → order debit → completion/cancellation → refund if applicable.
- [ ] Keep real-money payment acceptance disabled until all payment tests pass.

### A4. Services and provider integrations
- [ ] Review the active catalog and confirm canonical categories.
- [ ] Review service names, descriptions, display prices, and availability.
- [ ] Set prices for the 207 services currently missing a price; do not invent values.
- [ ] Enter and verify provider cost for each service intended for sale.
- [ ] Add provider API documentation and credentials through server-side secrets only.
- [ ] Implement provider request/response handling and callback verification.
- [ ] Test success, failure, timeout, duplicate callback, and retry scenarios.
- [ ] Keep any service without a verified execution path unavailable or clearly marked manual.

### A5. Security, reliability, and quality
- [!] Review the Supabase SECURITY DEFINER warnings. The customer order RPC is intentionally callable by authenticated users, but it derives the customer identity from auth.uid(), locks the service row, and performs the wallet operation atomically. Review the remaining privileged functions individually; do not blindly revoke functions used by the owner console.
- [ ] Review RLS policies, grants, exposed schemas, and browser-side secrets.
- [ ] Enable leaked-password protection in Supabase Auth settings.
- [ ] Test owner console and customer journeys on desktop and mobile.
- [ ] Add automated end-to-end tests for registration, orders, deposits, and owner actions.
- [ ] Check backups and recovery procedure.
- [ ] Check production runtime errors and performance before and after launch.
- [ ] Add error monitoring and a documented incident/rollback procedure.

### A6. Legal and launch operations
- [ ] Publish Terms of Service.
- [ ] Publish Privacy Policy.
- [ ] Publish refund/cancellation policy and service-specific conditions.
- [ ] Publish support hours and expected response times.
- [ ] Review domain, SEO metadata, analytics, and social links.
- [ ] Prepare a support escalation and incident-response procedure.
- [ ] Complete a final release checklist and owner sign-off.

## Track B — Marketing and audience growth

### B1. Teaser phase
- [ ] Publish approved KRYVON teaser material.
- [ ] Pin the teaser post to the official page.
- [ ] Reply to comments and collect genuine questions and interest.
- [ ] Track reach, engagement, shares, messages, and profile visits.

### B2. Reveal and education
- [ ] Publish a short brand/mission introduction.
- [ ] Publish approved screenshots of the platform (hide private/customer data).
- [ ] Publish short walkthroughs of real, tested features.
- [ ] Explain supported services, account setup, and support process accurately.
- [ ] Collect feedback and frequently asked questions.

### B3. Controlled beta
- [ ] Invite a small group of testers after critical payment/security blockers are resolved.
- [ ] Use test accounts and test transactions; do not request real deposits during beta.
- [ ] Gather feedback, prioritize defects, and publish fixes where useful.
- [ ] Obtain permission before using customer quotes or screenshots.

### B4. Official launch campaign
- [ ] Set launch date only after the platform launch gates pass.
- [ ] Prepare launch video, feature posts, FAQs, and support response templates.
- [ ] Define a test advertising budget and campaign audience.
- [ ] Test tracking links and conversion measurement.
- [ ] Start with a controlled campaign; compare cost per qualified inquiry and registration.
- [ ] Scale only when service delivery, support capacity, and unit economics are proven.

## Launch gates — all must pass
1. No known critical security issue affecting customer accounts, wallet balances, or owner actions.
2. Wallet currency handling and order debit/refund behavior are implemented and tested.
3. Every advertised service has a verified fulfillment path and accurate price/cost configuration.
4. Registration, support, and owner workflows pass end-to-end tests.
5. Legal/payment disclosures and payment receiving details are verified.
6. Production monitoring and rollback/recovery procedures are ready.

## Marketing measurement
Track weekly:
- Reach and engagement
- Link clicks and landing-page visits
- Qualified inquiries and registrations
- First successful order
- Completed orders and repeat customers
- Support response time and unresolved issues

Do not treat likes or impressions alone as evidence of commercial success.
