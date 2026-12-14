# Braai Off scoring

Phone scorecard for a braai competition: 3 judges, 3 teams, 7 categories, 50 points per judge per team, with a 1 hour countdown.

- Live: https://superherrie.github.io/braai-off/
- One static page, no build and no database. Scores stay on each phone.
- Each judge taps "Send my scores", which makes a link holding their scores. Opening the three links on one phone adds them up and shows the winner.
- `supabase/001_init.sql` and `config.js` belong to a live-sync version that is not connected. The tables have not been created.
