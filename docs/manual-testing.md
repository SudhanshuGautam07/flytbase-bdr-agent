# Owner and member manual test (preview only)

Use only test data and three separate browsers or browser profiles (admin, owner and member). Creating an account writes to the shared database; records are not automatically deleted. Choose three distinct, valid Indian mobile numbers you control, and keep passwords private. All passwords must contain 12–128 characters. The preview may require Vercel access. If so, contact the deployment administrator. Do not use the old production site for this test.

**Security:** No OTP is sent and a mobile number is not verified. Someone else can register an unclaimed number. Independently verify the signup account and person before linking; do not use this prototype for sensitive/real customer data. A number already assigned a role cannot be linked again with these forms. Password recovery is not yet implemented.

## Admin and owner
1. In the admin browser, sign in with the existing admin mobile number and password. Do not create a new admin. Add a test business and leave it active (or use an existing active test business).
2. In the separate owner browser, open `/signup`, enter the owner's number and a password they choose, and select **Create account**. Wait for the success message. Do not sign in yet; the admin needs to link the account first.
3. In the admin browser, on Overview under **Link an owner**, select that business, enter the owner's name and exactly the number used to sign up, and select **Link owner**. Look for the success message. If it fails, check the number, business status and whether the account is already assigned a role. Never share passwords.
4. In the owner browser, open `/login`, sign in with the same number and password, and confirm the owner Overview appears. Try navigating to Messages, Community, Activity and Problems.
5. As admin open Messages, select the owner and choose **Open conversation**; send a test message. As owner, open Messages, select the admin and open the conversation; verify the message and send a reply. Return to admin, keeping the tab visible and not typing, and wait up to 20 seconds for refresh (or manually reload). Confirm the reply.

## Member
1. As owner, on Overview add a test member record, keeping it active.
2. In a third browser profile, open `/signup` and create an account using the member's separate mobile number and their chosen password. Wait for confirmation.
3. As owner, use **Link a member login**, select the test member record, and enter the same number. Confirm success.
4. In the member browser, sign in at `/login`. Confirm the member Overview appears. Open Messages, select the owner, open the conversation and send a test message. Confirm it appears for the owner and send a reply. Allow up to 20 seconds for refresh while not typing or reload manually.
5. On Community, post as the owner and confirm the member can see it. Post as the member and confirm the owner can see it. Try hiding the test post as owner, then reload as member. On Activity, record test attendance or an offline payment as owner and check member visibility. On Problems, create a test ticket as member and reply as owner.
6. Confirm each browser only sees its own role and business. Sign out using the sidebar icon when finished. Report the page, action, displayed error and approximate time if anything fails; never send a password.

Automatic chat refresh is polling, not realtime. It runs only while the tab is visible and no text field is focused or draft is present. Chat currently shows only the latest 100 messages; it has no read receipts, notifications or attachments. These steps are a manual checklist, not proof of an end-to-end pass.
