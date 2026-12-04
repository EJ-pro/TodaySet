-- Indexes that cover the composite foreign keys (Supabase advisor:
-- unindexed_foreign_keys). Replaces the single-column ones from init.
drop index public.exercise_logs_session;
create index exercise_logs_session on public.exercise_logs (session_id, user_id);
drop index public.set_logs_exercise_log;
create index set_logs_exercise_log on public.set_logs (exercise_log_id, user_id);
