-- Braai Off scoring. Shared Supabase project; everything is prefixed braai_.
-- Re-runnable. No login: the tables are closed to the public, and the page can only
-- reach them through the functions below, which need the event code from the link.

create table if not exists braai_events (
  code text primary key check (code ~ '^[a-z0-9]{8,20}$'),
  team_names text[] not null default array['Team 1','Team 2','Team 3'],
  judge_names text[] not null default array['','',''],
  started_at timestamptz,
  created_at timestamptz not null default now()
);
create table if not exists braai_scores (
  code text not null references braai_events(code),
  judge int not null check (judge between 1 and 3),
  team int not null check (team between 1 and 3),
  scores jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (code, judge, team)
);
alter table braai_events enable row level security;
alter table braai_scores enable row level security;
revoke all on braai_events, braai_scores from anon, authenticated;

create or replace function braai_get(p_code text) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'teams', e.team_names, 'judges', e.judge_names,
    'started_at', e.started_at, 'now', now(),
    'scores', coalesce((select jsonb_agg(jsonb_build_object('judge', s.judge, 'team', s.team, 'scores', s.scores))
                        from braai_scores s where s.code = e.code), '[]'::jsonb))
  from braai_events e where e.code = p_code
$$;

create or replace function braai_save(p_code text, p_judge int, p_team int, p_scores jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare
  maxes constant jsonb := '{"taste":10,"cooked":10,"look":10,"skill":5,"creative":5,"sides":5,"overall":5}';
  r record;
begin
  if not exists (select 1 from braai_events where code = p_code) then raise exception 'unknown event'; end if;
  if jsonb_typeof(p_scores) is distinct from 'object' then raise exception 'bad scores'; end if;
  for r in select key, value from jsonb_each(p_scores) loop
    if not maxes ? r.key or jsonb_typeof(r.value) <> 'number' then raise exception 'bad score'; end if;
    if (r.value #>> '{}')::numeric not between 1 and (maxes ->> r.key)::numeric
       or (r.value #>> '{}')::numeric % 1 <> 0 then raise exception 'score out of range'; end if;
  end loop;
  insert into braai_scores (code, judge, team, scores) values (p_code, p_judge, p_team, p_scores)
  on conflict (code, judge, team) do update set scores = excluded.scores, updated_at = now();
end $$;

create or replace function braai_name(p_code text, p_kind text, p_idx int, p_name text) returns void
language plpgsql security definer set search_path = public as $$
declare n text := left(btrim(coalesce(p_name, '')), 24);
begin
  if p_idx not between 1 and 3 then raise exception 'bad index'; end if;
  if p_kind = 'team' then
    update braai_events set team_names[p_idx] = coalesce(nullif(n, ''), 'Team ' || p_idx) where code = p_code;
  elsif p_kind = 'judge' then
    update braai_events set judge_names[p_idx] = n where code = p_code;
  else raise exception 'bad kind'; end if;
end $$;

create or replace function braai_timer(p_code text, p_on boolean) returns void
language sql security definer set search_path = public as $$
  update braai_events set started_at = case when p_on then now() end where code = p_code
$$;

revoke all on function braai_get(text), braai_save(text,int,int,jsonb), braai_name(text,text,int,text), braai_timer(text,boolean) from public;
grant execute on function braai_get(text), braai_save(text,int,int,jsonb), braai_name(text,text,int,text), braai_timer(text,boolean) to anon, authenticated;
