# KRYVON — Official Launch Plan

Last reviewed: 2026-11-24  
Owner: Abdullah Ayman  
Production: https://kryvon-platform.vercel.app/  
Admin: https://kryvon-platform.vercel.app/admin.html

This is the working launch checklist. A task is complete only after it has been tested and verified. Do not announce a fixed public launch date until all critical launch gates are closed.

## Status key
- [x] Implemented and verified
- [ ] Not yet completed or not yet verified
- [!] Critical launch blocker / decision required

## Track A — Platform readiness

### A1. Current foundation
- [x] Public visitors can browse the catalog without signing in.
- [x] Login is required for account actions and order submission.
- [x] Support contact is displayed in the storefront.
- [x] USDT is configured as the default currency; EGP remains supported.
- [x] Unknown provider costs remain NULL rather than being treated as zero profit.
- [x] Admin order/deposit/provider action selectors were corrected in production.
- [ ] Test every owner action end-to-end using the real owner session.
- [ ] Test category/service create, edit, status toggle, and delete/archive behavior.
- [ ] Verify every customer-facing edit appears correctly in Arabic and English.

### A2. Accounts and access
- [ ] Test registration, sign-in, sign-out, password reset, and email confirmation.
- [ ] Verify Supabase redirect URLs and email delivery using a test account.
- [ ] Verify customer, owner, and admin permissions.
- [ ] Implement and test Telegram account linking and two-factor authentication.
- [ ] Review owner account protection and session management.

### A3. Wallet and payments — critical
- [x] Adopt separate USDT and EGP wallets per customer; no automatic currency conversion.
- [x] Replace the one-wallet-per-user key with a composite (user_id, currency) key and backfill missing zero-balance currency rows.
- [!] Decide whether service orders debit the wallet automatically at submission, and define cancellation/refund behavior.
- [x] Implement currency-isolated wallet credits, owner adjustments, and deposit approvals transactionally.
- [ ] Implement and test service-order debit/refund behavior (separate launch blocker).
- [ ] Test approved, rejected, duplicate, and repeated deposit-review requests.
- [ ] Verify payment receiving destinations and ownership before publishing them.
- [ ] Verify the USDT/EGP rate source and store the rate snapshot used for each conversion.
- [ ] Run a complete test: deposit → wallet credit → order debit → completion/cancellation → refund if applicable.
- [ ] Keep real-money payment acceptance disabled until all payment tests pass.

### A4. Services and provider integrations
- [ ] Review the active catalog and confirm canonical categories.
- [ ] Review service names, descriptions, display prices, and availability.
- [ ] Enter and verify provider cost for each service intended for sale.
- [ ] Add provider API documentation and credentials through server-side secrets only.
- [ ] Implement provider request/response handling and callback verification.
- [ ] Test success, failure, timeout, duplicate callback, and retry scenarios.
- [ ] Keep any service without a verified execution path clearly marked unavailable or manual.

### A5. Security, reliability, and quality
- [!] Review the five Supabase SECURITY DEFINER function warnings. Preserve admin-only behavior; do not simply revoke authenticated execution until the admin UI is migrated and tested.
- [ ] Move privileged database operations behind a safe non-exposed boundary or narrow authenticated wrappers, with explicit authorization checks.
- [ ] Enable leaked-password protection in Supabase Auth settings.
- [ ] Review RLS policies, grants, exposed schemas, and browser-side secrets.
- [ ] Test owner console and customer journeys on desktop and mobile.
- [ ] Add automated end-to-end tests for registration, orders, deposits, and owner actions.
- [ ] Check backups and recovery procedure.
- [ ] Check production runtime errors and performance before and after launch.

### A6. Legal and launch operations
- [ ] Publish Terms of Service.
- [ ] Publish Privacy Policy.
- [ ] Publish refund/cancellation policy and service-specific conditions.
- [ ] Publish support hours and expected response times.
- [ ] Review domain, SEO metadata, analytics, and social links.
- [ ] Prepare a support escalation and incident-response procedure.
- [ ] Complete a final release checklist and owner sign-off.

## Track B — Marketing and audience growth

### B1. Teaser phase — start now
- [ ] Publish the first KRYVON teaser image and approved teaser copy on Facebook.
- [ ] Pin the teaser post to the Facebook page.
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
- [ ] Start with a controlled campaign; compare cost per qualified lead and registration.
- [ ] Scale spend only when service delivery, support capacity, and unit economics are proven.

## Launch gates — all must pass
1. No known critical security issue affecting customer accounts, wallet balances, or owner actions.
2. Wallet currency handling and order debit/refund behavior are implemented and tested.
3. Every advertised service has a verified fulfillment path and accurate price/cost configuration.
4. Registration, support, and owner workflows pass end-to-end tests.
5. Legal/payment disclosures and payment receiving details are verified.
6. Production monitoring and rollback/recovery procedures are ready.

## Marketing measurement
Track weekly:
- Facebook reach and engagement
- Link clicks and landing-page visits
- Qualified inquiries and registrations
- First successful order
- Completed orders and repeat customers
- Advertising spend and cost per qualified registration
- Support response time and unresolved issues

Do not treat likes or impressions alone as evidence of commercial success.
