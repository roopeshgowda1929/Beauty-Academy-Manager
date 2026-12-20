# Roopa n Gowda Beauty Academy Manager

A mobile-friendly, open-source academy administration app. Track admissions, agreed course fees, verified payments, receipts, course batches, enquiries, daily attendance, and private UPI QR settings.

## Install and explore

Upload `index.html` and `student.html` to your existing GitHub repository for an open-source **demo only**. Open the admin page, choose Explore demo mode, then Admissions. Open student preview to see the separate student-facing application. Both demos are fictional and independent; no request is transmitted or stored. For real login and student data, deploy both files on HTTPS hosting suitable for a business application, not GitHub Pages.

## Private cloud setup

1. Create a Supabase project at https://supabase.com/dashboard.
2. In the SQL Editor, run all of `schema.sql`. This includes the V1 workspace and the V2 admissions migration. Existing V1 workspace records are retained. It adds private portal and request tables, owner-only RLS policies, and narrowly scoped submission/status RPCs.
3. In Authentication → Users, create an email/password account for the academy administrator and confirm the email. For a private installation, disable public sign-ups in Auth configuration after creating your account. Use a strong unique password. Do not share the password or store it in source code.
4. In your Supabase project connection details, copy its HTTPS project URL and **publishable** API key (alternatively, a legacy anon key). Never use a secret key or service-role key in this app or GitHub.
5. Open the published app. Enter the project URL and publishable key, then sign in. Repeat setup using the same Supabase project and same owner account on your second device.
6. Upload your verified merchant UPI QR in private Settings. Verify payments in your bank or merchant app before recording them.
7. Open Admissions → Portal settings. Review the illustrative course names, fees (₹35,000 / ₹50,000) and advance (₹2,000). Edit them to reflect current offers. Publishing merchant payment information is optional; it copies your verified UPI ID/QR from Settings into the public portal configuration. The portal is closed by default. Test using fictional data before opening it.
8. When ready to test, enable admissions on the business-hosted app and copy its student link. It contains the public project URL and publishable key, plus a random portal identifier. It does not contain the admin password or any secret key. The student page displays course details, a form, optional photo (max 300 KB), optional claimed UTR, and private status reference. Review the request under Admissions and approve or reject it. Approval creates a student record exactly once in the same transaction; it does not record a payment. Open Payments to record verified payments separately.
9. Before using real records, test two separate accounts: account A must not be able to read or modify account B's workspace. Also test same-account synchronization across phone and computer and concurrent saves. Never put real student details, payment references, QR images, or database exports in the repository.

## Notes and limitations

- The static website hosts program code, not private student data. Records are written to Supabase only after authentication; database RLS isolates workspaces by user ID.
- The first release supports one administrator account per private workspace. Separate logins have separate workspaces; roles and multi-staff collaboration are not implemented.
- Sync runs every 15 seconds while the app is visible, or on demand. Optimistic revision checks reject conflicting saves instead of silently overwriting newer data. Reopen your form to reapply rejected changes.
- Direct UPI does not perform online payment verification. A payment acknowledgement is a manual receipt, not a tax invoice.
- CSV and JSON exports contain private data. Back them up securely. In-app restore, password recovery screen, and automated payment verification are not implemented.
- The app uses Supabase JS v2 from its documented CDN. For production, review and pin audited dependencies, test database policies, enable appropriate security controls (including MFA where applicable), and review your data retention requirements.
- Supabase hosting/account terms and quotas may apply. This starter has not been connected to a real database yet; SQL and browser behavior require live deployment tests. GitHub Pages blocks real database connection in this app.
- Verify anonymous users cannot read or change private tables, call approval, or retrieve other student records; a status lookup returns status only for a random reference plus portal identifier. Keep the reference private. Test cross-account access, concurrent approval, closed portal behavior, duplicate requests, and manual payment confirmation.
- Basic per-portal and per-phone throttling is included; it is not robust bot protection. Add suitable abuse controls/CAPTCHA, retention/deletion procedures, privacy notice and consent review, sufficient backup strategy, and review security/dependencies before real public launch. Incoming photos and application records remain in the private requests table; the V1 workspace JSON export does not include the request table. Arrange secure database backups separately.
- The demo student page accepts fictional entries only and will not send them to the admin demo. Demo examples and course amounts are placeholders, not live academy offers.
- More than 500 requests require adding pagination to the admin listing. Photos are retrieved on request review only. Real payments are not collected by the site; merchant details may be shown if explicitly published.

## License

MIT. See LICENSE.
