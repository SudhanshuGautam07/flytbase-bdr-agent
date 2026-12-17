# Nexora — foundation in progress

Nexora is the beginning of a multi-tenant membership platform. **This is not production-ready or a completed implementation of the master prompt.** The current slice provides Supabase phone/password sign-in, role-specific pages, admin business creation, confirmed-account role linking and owner member-record creation, status controls, member-to-owner support tickets and replies, attendance entries and manual offline member payment records. The member page shows the associated business. All reads and writes use the signed-in user's Supabase session and RLS; no service-role key is used by the app. There are no demo records or fake metrics.

## Audit (17 December 2026)
- The repository working tree was cleared at the user's request before this project began. The previous project remains in Git history; the deletions are part of the current working tree.
- One existing Supabase project was listed as INACTIVE. It has not been modified or restored. Its existing data and suitability have not been assessed.
- Vercel's personal project list was empty. Listing teams failed due to permissions; team projects could not be audited. No Vercel project or deployment was modified.

## Local setup
1. Use Node.js 22, `npm ci`, and `cp .env.example .env.local`. Set `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` for a dedicated development project. They are public identifiers, not service-role credentials. Never commit secrets.
2. Review and apply migrations in filename order. The phone/password flow requires phone auth with auto-confirm enabled: no SMS is sent and the number is **not verified**. Do not use a phone number as proof of identity. Admins and owners must independently verify a person before linking their account. Anyone can register an unclaimed number, including someone else's; this also makes account recovery unsafe without an independent process.
3. A trusted operator can install a random 32-byte hex code's SHA-256 hash and short expiry into `admin_bootstrap` (never store the code itself). Visit `/setup` to create the initial admin. The code is consumed atomically on success; no automatic reset or code is included. Do not expose database access to app users.
4. An owner or member signs up using an Indian mobile number and a password of at least 12 characters. Admin links the owner's registered number; owner creates a member record and links the member's registered number. Linking does not verify who controls the number. Passwords are managed by Supabase Auth, not stored by this app. Password recovery, invitation acceptance and account revocation are not implemented.
5. Run `npm run dev`. This is a development foundation, not production-ready.

## Security and scope
`profiles` cannot be written by authenticated clients. RLS permits admins to read businesses and members and create businesses; owners may read their active business and its members and add unlinked member records; members may read their active business and only their own linked member record. Suspended/inactive tenants are blocked by the policies. Role enforcement happens in server pages/actions and in PostgreSQL policies. The support migration restricts each ticket and its replies to its creator and owners of the same active business, with only owners able to change its status. A limited live transactional RLS check passed on the dedicated project; complete adversarial and end-to-end tests are still required before real data or deployment. Admins can change business status and owners can change member-record status; member-record inactivity does not currently disable the linked login. Linking is audited but phone identity is not verified, but invitation acceptance, account unlinking, role revocation and end-to-end verification are not yet implemented.

## Not implemented
Invitation acceptance and account revocation, password reset, editing, account deactivation, seats, advanced attendance reporting, fee invoices and dues, staff, subscriptions, billing, payments, chat, realtime, attachments/storage, community, support-ticket notifications, notifications, charts/reports, full category modules, PWA, dark theme, Android, backups, and production deployment are not implemented. No payment or notification provider is configured. Apply migrations and test against two businesses and multiple roles before building further sensitive workflows. Do not consider this ready for production until those tests, security review and operational safeguards are complete.

## Deployment and operations
The Next.js app is compatible with Vercel in principle, but has not been deployed or verified there. Configure the public Supabase environment variables in the selected Vercel project; never expose a service-role key. Use separate development and production databases, reviewed migrations, backups and a tested recovery procedure before going live. Supabase/Vercel free-tier limits and availability can change; verify current quotas and backup/retention terms before choosing a plan. No paid services have been purchased. New business categories currently require a reviewed database migration and UI option; a configuration-driven model is future work. Android packaging should only begin after web workflows, PWA, security and device testing are complete.

## Tests
Run `npm test`, `npm run typecheck`, and `npm run build`. The unit tests cover only input validation; they do not verify authentication, actual database operations, RLS, concurrent updates, or tenant isolation. Those require a dedicated live test project and real test accounts. The support listing currently loads at most the latest 100 tickets, without pagination.

## Earlier service audit (17 December 2026)
The old Supabase project was INACTIVE and was not modified. Initial Vercel team listing failed; the user subsequently reconnected Vercel, after which the existing project was found. Its production deployment still serves the old project.

## Connected development project update (17 December 2026)
The user-created `library managment` Supabase project had no public tables or migrations before the first three migrations were applied. RLS is enabled on all five created tables. Two transaction-rolled-back SQL checks passed for basic two-business owner/member visibility, ticket visibility, owner status changes, cross-tenant update denial, and suspended business visibility. These checks are not a comprehensive security audit or real end-to-end tests. The project had zero Auth users when checked. No first super-admin account has been created or assigned. Vercel remains on the previous repository code and has not been changed or deployed for this app.

## Attendance and member payments
The operations migration adds tenant-bound attendance and owner-confirmed offline payment entries. A transaction-rolled-back database test checked basic owner/member isolation and duplicate attendance. It does not cover all authorization cases or browser workflows. Payments cannot yet be edited/reversed, reconciled to invoices, or processed online. They should not be used as production financial records without audit and reconciliation controls. Each list is limited to 100 records.

## Account linking update
The `provisioning` migration was applied to the connected development project. A rolled-back SQL check verified basic admin/owner role assignment, rejection of an unconfirmed identity, cross-tenant denial, and audit visibility. It does not cover browser signup, email delivery, races, abuse or all adversarial cases. The first super admin remains unassigned. Do not use for real customers until the remaining security review and full end-to-end tests are complete.

## Phone onboarding update
At the user's request phone authentication was enabled with SMS auto-confirm in the connected development project. This does **not** verify phone ownership: any number can be claimed by another person, and attaching a role by number can grant that person access. Treat as development only and verify identity independently. No recovery mechanism is implemented. The single-use bootstrap and phone-linking migrations were applied. A transactional SQL test checked a wrong admin code and single use; concurrent requests, actual Auth signups and browser flows remain untested. Never put a bootstrap code or service-role key in the repository.
