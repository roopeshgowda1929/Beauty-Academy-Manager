-- Run once in the Supabase SQL Editor before enabling real use.
-- Each authenticated user gets one isolated workspace. No anonymous data access.
begin;
create table if not exists public.academy_workspaces (
  owner_id uuid primary key references auth.users(id) on delete cascade default auth.uid(),
  revision bigint not null default 0 check (revision >= 0),
  payload jsonb not null check (jsonb_typeof(payload) = 'object' and octet_length(payload::text) <= 8000000),
  updated_at timestamptz not null default now()
);
alter table public.academy_workspaces enable row level security;
revoke all on public.academy_workspaces from public, anon, authenticated;
grant select, insert, update on public.academy_workspaces to authenticated;
drop policy if exists academy_read_own on public.academy_workspaces;
drop policy if exists academy_create_own on public.academy_workspaces;
drop policy if exists academy_update_own on public.academy_workspaces;
create policy academy_read_own on public.academy_workspaces for select to authenticated
  using ((select auth.uid()) = owner_id);
create policy academy_create_own on public.academy_workspaces for insert to authenticated
  with check ((select auth.uid()) = owner_id);
create policy academy_update_own on public.academy_workspaces for update to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);
commit;
