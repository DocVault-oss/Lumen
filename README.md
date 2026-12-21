# Lumen

A glass-styled movie and show request site with voting, comments, a live activity feed and an admin dashboard.

## Set up Supabase (5 minutes)
1. Create a project at supabase.com.
2. SQL Editor: paste and run `supabase.sql`.
3. Authentication > Sign In / Providers: turn on **Anonymous sign-ins** (and Discord if you want it).
4. Authentication > URL Configuration: add your GitHub Pages URL as the Site URL and a Redirect URL.
5. Project Settings > API: copy the **Project URL** and the **anon public** key.
6. Open `index.html`, find `const SUPA={url:'',key:''}` and paste both values in. The anon key is safe to publish because the SQL policies protect your data.
7. Make yourself admin: run `insert into admins values ('you@email.com');`, then sign in with that email from Settings > Account.

## Deploy on GitHub Pages
1. Create a repo and upload `index.html`, `supabase.sql` and `README.md`.
2. Settings > Pages > Source: `main` branch, `/ (root)`.
3. Your site goes live at `https://USERNAME.github.io/REPO`.

## Notes
- Without Supabase keys the site still works, but data stays in each visitor's browser.
- The admin login screen is only a gate for the interface. Real protection comes from the SQL policies, so only signed-in admin emails can change or delete requests.
- Votes made as a guest stay with that guest account. Signing in with email or Discord creates a separate account.
- Poster and trailer data comes from TMDB: this product uses the TMDB API but is not endorsed or certified by TMDB.
