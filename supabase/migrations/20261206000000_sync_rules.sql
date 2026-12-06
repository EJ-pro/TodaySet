-- Sync rules on the server (app side: lib/sync).
--
-- 1. keep_newer: when two phones push the same row, the copy with the later
--    updated_at stays, whichever arrives last. An older update is skipped
--    (a BEFORE UPDATE trigger returning NULL), so upserts never roll a row
--    back. Named to run before touch_server_updated_at (triggers of one
--    timing fire in name order), so a skipped update keeps its server time.
-- 2. delete_my_health_data: consent for health data withdrawn → body
--    weights and injury settings leave the server (개인정보 보호법: 동의
--    철회 시 지체 없이 파기). Phone copies stay.

create or replace function public.keep_newer_row()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.updated_at < old.updated_at then
    return null;
  end if;
  return new;
end;
$$;

do $$
declare
  t text;
begin
  foreach t in array array[
    'workout_sessions', 'exercise_logs', 'set_logs',
    'hidden_exercises', 'app_settings', 'body_weights'
  ] loop
    execute format(
      'create trigger keep_newer before update on public.%I
         for each row execute function public.keep_newer_row()', t);
  end loop;
end;
$$;

create or replace function public.delete_my_health_data()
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
  delete from public.body_weights where user_id = uid;
  delete from public.app_settings
    where user_id = uid and setting_key in ('injuries', 'injuryNote');
end;
$$;

revoke execute on function public.delete_my_health_data() from public, anon;
grant execute on function public.delete_my_health_data() to authenticated;
