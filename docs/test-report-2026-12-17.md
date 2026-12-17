# Test report — 17 December 2026

## Executed
- `npm test`: 6 input-validation tests passed.
- `npm run typecheck` and `npm run build`: passed after dependency change.
- `npm audit --omit=dev --audit-level=moderate`: initially reported a high PostCSS advisory and a moderate dependency finding via Next.js; after overriding PostCSS to 8.5.35 it reports zero known vulnerabilities. An audit is not a security review.
- Supabase rollback-only SQL, temporary fixtures and authenticated role simulation: phone owner/member assignment and cross-business refusal; two-way admin–owner and owner–member private messaging and unauthorized/cross-tenant denial; community visibility and owner moderation; inactive-member access denial; attendance/payment visibility and duplicate attendance denial. These tests do not log in via Auth or exercise the website. Fixtures were rolled back.
- Prior turn: unauthenticated local HTTP smoke check without Supabase configuration — signup/login returned 200; protected pages redirected to setup. This does not verify configured auth.
- Vercel reported deployment f8f2865 READY. Readiness does not prove browser flows work. The PostCSS change requires a new deployment.

## Not verified / known gaps
- No real browser/end-to-end login, signup, account linking, actions, responsive layout, automatic refresh or load/performance benchmark has been completed. Network access to Supabase and Vercel from this sandbox is restricted; no browser is installed. The SQL tests simulate roles, not passwords, cookies, Auth or web UI.
- No OTP or phone-ownership verification; an unclaimed phone number can be registered by another person. Do not treat phone number alone as proof of identity or use with sensitive customer data. Password recovery is not implemented.
- Preview may be protected by Vercel SSO, while the existing production URL points to the old application. Preview-only variables apply to all previews of the existing project.
- Large parts of the original product scope remain unimplemented, including billing, notifications, PWA and Android packaging. No claim of production readiness or comprehensive security testing is made.
