-- TodaySet Plus subscriptions (Google Play now, App Store later).
--
-- Only the verify-purchase Edge Function writes here (service role, after
-- checking the purchase with Google). The app can read its own rows, so a
-- phone can't grant itself Plus by writing a row.
-- One row per purchase token: renewals keep the token, a resubscribe or a
-- plan change makes a new token that points at the old one (linked_purchase_token).

create table public.subscriptions (
  purchase_token        text primary key,
  user_id               uuid not null references auth.users (id) on delete cascade,
  platform              text not null check (platform in ('android', 'ios')),
  product_id            text not null,
  base_plan_id          text,
  -- Google's SubscriptionState, e.g. SUBSCRIPTION_STATE_ACTIVE.
  state                 text not null,
  expires_at            timestamptz,
  auto_renewing         boolean,
  test_purchase         boolean not null default false,
  linked_purchase_token text,
  updated_at            timestamptz not null default now()
);
create index subscriptions_user on public.subscriptions (user_id, expires_at desc);

alter table public.subscriptions enable row level security;
revoke all on table public.subscriptions from anon, authenticated;
grant select on table public.subscriptions to authenticated;
create policy "own subscriptions: read" on public.subscriptions
  for select to authenticated using (user_id = (select auth.uid()));

-- Until when the signed-in user has Plus (null: not now).
-- Entitled: active, in grace period, or canceled but not yet expired.
-- Not entitled: on hold, paused, expired, pending.
create or replace function public.my_plus_until()
returns timestamptz
language sql
stable
security invoker
set search_path = ''
as $$
  select max(expires_at)
  from public.subscriptions
  where user_id = (select auth.uid())
    and expires_at > now()
    and state in (
      'SUBSCRIPTION_STATE_ACTIVE',
      'SUBSCRIPTION_STATE_IN_GRACE_PERIOD',
      'SUBSCRIPTION_STATE_CANCELED'
    );
$$;

revoke execute on function public.my_plus_until() from public, anon;
grant execute on function public.my_plus_until() to authenticated;
