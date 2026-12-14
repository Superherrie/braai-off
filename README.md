# Braai Off scoring

Phone scorecard for a braai competition: 3 judges, 3 teams, 7 categories, 50 points per judge per team, with a shared 1 hour countdown.

- Live: https://superherrie.github.io/braai-off/ (needs the event code at the end of the link)
- Plain static site, no build: `index.html`, `config.js`.
- Data: the shared Supabase project, tables `braai_events` and `braai_scores`. The tables are closed; the page uses the `braai_*` functions, which need the event code. Schema in `supabase/001_init.sql`.
- New event: add a row to `braai_events` with a new code and judge names, and share the link with `?e=code`.
