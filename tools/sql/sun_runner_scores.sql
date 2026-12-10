-- SUN RUNNER leaderboard table for Supabase (Postgres).
-- Apply with the Supabase connector (create_migration) or `supabase db push`.

create table if not exists public.sun_runner_scores (
    id          bigint generated always as identity primary key,
    player_id   text        not null unique,
    player_name text        not null check (char_length(player_name) between 1 and 18),
    score       integer     not null default 0 check (score >= 0),
    coins       integer     not null default 0 check (coins >= 0),
    distance    integer     not null default 0 check (distance >= 0),
    updated_at  timestamptz not null default now()
);

create index if not exists sun_runner_scores_score_idx
    on public.sun_runner_scores (score desc);

alter table public.sun_runner_scores enable row level security;

drop policy if exists "scores are public" on public.sun_runner_scores;
create policy "scores are public"
    on public.sun_runner_scores for select
    using (true);

drop policy if exists "players can insert their own row" on public.sun_runner_scores;
create policy "players can insert their own row"
    on public.sun_runner_scores for insert
    with check (score >= 0 and score <= 5000000);

drop policy if exists "players can update their own row" on public.sun_runner_scores;
create policy "players can update their own row"
    on public.sun_runner_scores for update
    using (true)
    with check (score >= 0 and score <= 5000000);
