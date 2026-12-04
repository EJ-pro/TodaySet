-- TodaySet server schema 1.
-- Mirrors the phone database (lib/data/db/database.dart, local schema 3)
-- with user_id on every row. Design: docs/02 Dev/Supabase 연동과 로그인.md
--
-- Rules
-- - ids are UUIDs made on the phone (offline-safe, no clashes across phones).
-- - updated_at is the phone's clock: last write wins on it.
-- - server_updated_at is the server's clock, set by trigger: the pull cursor.
-- - Clients never hard-delete: deleted_at tombstones sync like any change.
--   Rows go away for real only with the account (delete_my_account).
-- - RLS: each signed-in user sees and writes only their own rows.

-- ---------------------------------------------------------------- helpers
create or replace function public.touch_server_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.server_updated_at := now();
  return new;
end;
$$;

-- --------------------------------------------------------------- sessions
create table public.workout_sessions (
  id                uuid primary key,
  user_id           uuid not null default auth.uid()
                    references auth.users (id) on delete cascade,
  started_at        timestamptz not null,
  duration_seconds  integer not null check (duration_seconds >= 0),
  source            text not null default 'drawn'
                    check (source in ('drawn', 'daily', 'manual')),
  updated_at        timestamptz not null,
  deleted_at        timestamptz,
  server_updated_at timestamptz not null default now(),
  -- Lets children reference (id, user_id), so a row can't point at
  -- another user's session even with a known id.
  unique (id, user_id)
);
create index workout_sessions_pull on public.workout_sessions (user_id, server_updated_at);

-- ---------------------------------------------------------- exercise logs
create table public.exercise_logs (
  id                uuid primary key,
  user_id           uuid not null default auth.uid()
                    references auth.users (id) on delete cascade,
  session_id        uuid not null,
  -- Catalog id (the catalog is app code, not a table).
  exercise_id       text not null check (length(exercise_id) between 1 and 120),
  sort_order        integer not null check (sort_order >= 0),
  updated_at        timestamptz not null,
  deleted_at        timestamptz,
  server_updated_at timestamptz not null default now(),
  unique (id, user_id),
  foreign key (session_id, user_id)
    references public.workout_sessions (id, user_id) on delete cascade
);
create index exercise_logs_pull on public.exercise_logs (user_id, server_updated_at);
create index exercise_logs_session on public.exercise_logs (session_id);

-- --------------------------------------------------------------- set logs
create table public.set_logs (
  id                uuid primary key,
  user_id           uuid not null default auth.uid()
                    references auth.users (id) on delete cascade,
  exercise_log_id   uuid not null,
  sort_order        integer not null check (sort_order >= 0),
  weight_kg         real check (weight_kg is null or (weight_kg >= 0 and weight_kg < 2000)),
  reps              integer check (reps is null or reps between 0 and 10000),
  seconds           integer check (seconds is null or seconds between 0 and 86400),
  updated_at        timestamptz not null,
  deleted_at        timestamptz,
  server_updated_at timestamptz not null default now(),
  foreign key (exercise_log_id, user_id)
    references public.exercise_logs (id, user_id) on delete cascade
);
create index set_logs_pull on public.set_logs (user_id, server_updated_at);
create index set_logs_exercise_log on public.set_logs (exercise_log_id);

-- ------------------------------------------------------- hidden exercises
create table public.hidden_exercises (
  user_id           uuid not null default auth.uid()
                    references auth.users (id) on delete cascade,
  exercise_id       text not null check (length(exercise_id) between 1 and 120),
  updated_at        timestamptz not null,
  deleted_at        timestamptz,
  server_updated_at timestamptz not null default now(),
  primary key (user_id, exercise_id)
);
create index hidden_exercises_pull on public.hidden_exercises (user_id, server_updated_at);

-- ---------------------------------------------------------------- settings
-- Only keys that follow the account (see the doc's settings table).
-- Phone-only keys (language, onboarding flags, sync cursors) never leave it.
create table public.app_settings (
  user_id           uuid not null default auth.uid()
                    references auth.users (id) on delete cascade,
  setting_key       text not null check (length(setting_key) between 1 and 64),
  setting_value     text not null check (length(setting_value) <= 4000),
  updated_at        timestamptz not null,
  server_updated_at timestamptz not null default now(),
  primary key (user_id, setting_key)
);
create index app_settings_pull on public.app_settings (user_id, server_updated_at);

-- ------------------------------------------------------------ body weight
-- Health data: synced only after the separate health-data consent.
create table public.body_weights (
  id                uuid primary key,
  user_id           uuid not null default auth.uid()
                    references auth.users (id) on delete cascade,
  measured_at       timestamptz not null,
  weight_kg         real not null check (weight_kg between 20 and 700),
  updated_at        timestamptz not null,
  deleted_at        timestamptz,
  server_updated_at timestamptz not null default now()
);
create index body_weights_pull on public.body_weights (user_id, server_updated_at);

-- ---------------------------------------------------------------- consents
-- Proof of what each user agreed to, and when (개인정보 보호법: 동의 입증).
-- Append-only from the app: a withdrawal is a new row with agreed = false.
create table public.consents (
  id         bigint generated always as identity primary key,
  user_id    uuid not null default auth.uid()
             references auth.users (id) on delete cascade,
  kind       text not null check (kind in ('terms', 'privacy', 'health_data', 'marketing')),
  version    text not null check (length(version) between 1 and 32),
  agreed     boolean not null,
  created_at timestamptz not null default now()
);
create index consents_user on public.consents (user_id, kind, created_at desc);

-- ---------------------------------------------------------------- triggers
do $$
declare
  t text;
begin
  foreach t in array array[
    'workout_sessions', 'exercise_logs', 'set_logs',
    'hidden_exercises', 'app_settings', 'body_weights'
  ] loop
    execute format(
      'create trigger touch_server_updated_at before insert or update on public.%I
         for each row execute function public.touch_server_updated_at()', t);
  end loop;
end;
$$;

-- -------------------------------------------------------------------- RLS
-- No DELETE policy on purpose: clients write tombstones instead.
do $$
declare
  t text;
begin
  foreach t in array array[
    'workout_sessions', 'exercise_logs', 'set_logs',
    'hidden_exercises', 'app_settings', 'body_weights'
  ] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on table public.%I from anon, authenticated', t);
    execute format('grant select, insert, update on table public.%I to authenticated', t);
    execute format(
      'create policy "own rows: read" on public.%I for select to authenticated
         using (user_id = (select auth.uid()))', t);
    execute format(
      'create policy "own rows: insert" on public.%I for insert to authenticated
         with check (user_id = (select auth.uid()))', t);
    execute format(
      'create policy "own rows: update" on public.%I for update to authenticated
         using (user_id = (select auth.uid()))
         with check (user_id = (select auth.uid()))', t);
  end loop;
end;
$$;

alter table public.consents enable row level security;
revoke all on table public.consents from anon, authenticated;
grant select, insert on table public.consents to authenticated;
create policy "own consents: read" on public.consents for select to authenticated
  using (user_id = (select auth.uid()));
create policy "own consents: insert" on public.consents for insert to authenticated
  with check (user_id = (select auth.uid()));

-- --------------------------------------------------------- account delete
-- Google Play and the App Store require in-app account deletion.
-- Deleting the auth user cascades to every table above.
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  delete from auth.users where id = uid;
end;
$$;

revoke execute on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
