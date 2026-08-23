# Connecting your live database (Supabase — free tier)

Your report generator (`index.html`) stays exactly as it was. These are new
files that add school accounts, a real database, and a dashboard on top of it:

- `supabase-schema.sql` — the database structure
- `config.js` — where your Supabase keys go
- `auth.html` / `auth.js` — school registration & sign in
- `dashboard.html` / `dashboard.js` — Academic Years, Classes, Subjects, Students
- `style.css` — extended with the dashboard/sidebar look

## Steps

1. Go to https://supabase.com → **New project** (the free tier is enough to start).
2. Once it's created, open **SQL Editor** → paste the entire contents of
   `supabase-schema.sql` → **Run**. This creates every table and locks each
   school's data to that school only.
3. Open **Project Settings → API**. Copy the **Project URL** and the
   **anon public** key.
4. Open `config.js` and paste them in place of the two placeholder strings.
5. Upload all files to GitHub Pages as before (`auth.html` becomes your new
   entry point — link to it from `index.html`, or make it the homepage).
6. Open `auth.html` → **Register School** → create your first account. That
   signs you in as the school's admin automatically.

## What works right now

Sign in/registration, School Profile (name, location, badge upload), Academic
Years, Classes & Streams, Subjects, and adding Students with a permanent
`STU-000001`-style code tied to a class/year.

## What's next

Results entry (marks 0–100, midterm vs end-term, auto-grading) and wiring the
existing report generator to pull real students/marks instead of manual
typing. Tell me once you've connected Supabase and confirmed sign-in works,
and I'll build that next — it's the part that finishes the loop back to your
report cards.
