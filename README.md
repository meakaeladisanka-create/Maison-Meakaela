# Maison Meakaela · Phase 0

Private headquarters. Next.js + Supabase (Postgres, Auth, Row-Level Security) + Vercel.

## What Phase 0 includes
- Solenne design tokens (Tailwind), serif headings, gold hairlines, responsive layout (iPhone/iPad/Mac)
- Login-only access (no public sign-up) and route protection in middleware
- Database: profiles & roles, 13 seeded departments, projects, tasks (task_code T001…), dependencies,
  import staging, audit log, live computed views (deadline indicator, days remaining, project progress)
- Owner-only Row-Level Security on every HQ table, role-escalation blocked
- Security headers; no secrets in code

## Deploy (one time)

### 1. Supabase
1. Authentication → Sign In / Providers → turn OFF "Allow new users to sign up".
2. Authentication → Users → Add user → create your login (email + a strong unique password). Tick auto-confirm.
3. SQL Editor → New query → paste all of `supabase/migrations/0001_foundation.sql` → Run.
4. Make yourself owner. New query (use your own email):
   ```sql
   update profiles set role = 'owner' where email = 'YOUR_EMAIL_HERE';
   ```
5. Project Settings → API: copy the **Project URL** and the **anon public** key. (Never copy the service_role key anywhere in this phase.)

### 2. GitHub
Upload this folder to your private `maison-meakaela` repository (GitHub web: Add file → Upload files, or `git push`).
`.env*` files are ignored, so no keys are uploaded.

### 3. Vercel
1. Add New → Project → import the GitHub repository.
2. Environment Variables: `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` (values from step 1.5).
3. Deploy. Open the URL, sign in, and you should see the 13 departments.

### 4. Supabase URL settings
Authentication → URL Configuration → set Site URL to your Vercel URL.

## Verify
- Signed out, every page redirects to /login.
- Signed in as owner: 13 departments in the sidebar, dashboard shows 0 tasks.
- Create a second test user: after login they land on "no access" and see no HQ data.

## Tests already run (local Postgres)
New users default to least privilege · owner sees all 13 departments · non-owner sees 0 rows in every HQ table and views ·
non-owner insert rejected · role change from the app rejected · deadline indicators OVERDUE / DUE TODAY / NEXT 7 DAYS /
COMPLETE / DEFERRED match the spreadsheet rules · project progress rollup.
