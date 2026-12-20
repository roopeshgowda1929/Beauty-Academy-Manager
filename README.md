# Roopa n Gowda Beauty Academy Manager

A mobile-friendly, open-source academy administration app. Track admissions, agreed course fees, verified payments, receipts, course batches, enquiries, daily attendance, and private UPI QR settings.

## Install and explore

Upload `index.html` to a GitHub repository and publish it using GitHub Pages, or serve it on an HTTPS static hosting provider. Demo mode uses fictional, in-memory data so you can try the workflow without a database.

## Private cloud setup

1. Create a Supabase project at https://supabase.com/dashboard.
2. In the SQL Editor, run all of `schema.sql`. It creates the workspace table, restricts privileges, enables row-level security, and grants authenticated users access only to their own workspace.
3. In Authentication → Users, create an email/password account for the academy administrator and confirm the email. For a private installation, disable public sign-ups in Auth configuration after creating your account. Use a strong unique password. Do not share the password or store it in source code.
4. In your Supabase project connection details, copy its HTTPS project URL and **publishable** API key (alternatively, a legacy anon key). Never use a secret key or service-role key in this app or GitHub.
5. Open the published app. Enter the project URL and publishable key, then sign in. Repeat setup using the same Supabase project and same owner account on your second device.
6. Upload your verified merchant UPI QR in private Settings. Verify payments in your bank or merchant app before recording them.
7. Before using real records, test two separate accounts: account A must not be able to read or modify account B's workspace. Also test same-account synchronization across phone and computer and concurrent saves. Never put real student details, payment references, QR images, or database exports in the repository.

## Notes and limitations

- The static website hosts program code, not private student data. Records are written to Supabase only after authentication; database RLS isolates workspaces by user ID.
- The first release supports one administrator account per private workspace. Separate logins have separate workspaces; roles and multi-staff collaboration are not implemented.
- Sync runs every 15 seconds while the app is visible, or on demand. Optimistic revision checks reject conflicting saves instead of silently overwriting newer data. Reopen your form to reapply rejected changes.
- Direct UPI does not perform online payment verification. A payment acknowledgement is a manual receipt, not a tax invoice.
- CSV and JSON exports contain private data. Back them up securely. In-app restore, password recovery screen, and automated payment verification are not implemented.
- The app uses Supabase JS v2 from its documented CDN. For production, review and pin audited dependencies, test database policies, enable appropriate security controls (including MFA where applicable), and review your data retention requirements.
- Supabase hosting/account terms and quotas may apply. This starter has not been connected to a real database yet.

## License

MIT. See LICENSE.
