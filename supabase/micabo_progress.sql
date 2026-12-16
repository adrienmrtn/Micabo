-- Progress of the Micabo Chinese course, one row per account, synced from the iOS app.
create table if not exists public.micabo_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

comment on table public.micabo_progress is 'Chinese course progress of the Micabo iOS app: one JSON snapshot per account, read and written only by its owner.';

alter table public.micabo_progress enable row level security;

create policy "micabo_progress_select_own" on public.micabo_progress
  for select to authenticated using ((select auth.uid()) = user_id);
create policy "micabo_progress_insert_own" on public.micabo_progress
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "micabo_progress_update_own" on public.micabo_progress
  for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);

revoke all on public.micabo_progress from anon;
grant select, insert, update on public.micabo_progress to authenticated;
