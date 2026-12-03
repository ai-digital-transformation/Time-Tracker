-- Pinnacle R&D Time Tracker: Supabase setup.
-- Paste this whole file into Supabase > SQL Editor > New query > Run. Run it once.

-- 1. People and roles. The name must match the team list in the app exactly.
create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  name    text not null,
  role    text not null default 'member' check (role in ('member','manager','admin'))
);

-- 2. One simple table holds tasks, workflows, progress logs, activity and settings.
create table if not exists public.docs (
  collection text not null,
  id         text not null,
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (collection, id)
);
create index if not exists docs_collection_idx on public.docs (collection);

-- 3. Helper functions used by the access rules.
create or replace function public.my_name() returns text
language sql stable security definer set search_path = public as
$$ select name from public.profiles where user_id = auth.uid() $$;

-- True for the manager and for admins (Dina Mohamed): they may change anything.
create or replace function public.is_manager() returns boolean
language sql stable security definer set search_path = public as
$$ select coalesce((select role in ('manager','admin') from public.profiles where user_id = auth.uid()), false) $$;

-- 4. Access rules (row level security).
alter table public.profiles enable row level security;
alter table public.docs     enable row level security;

drop policy if exists "profiles read" on public.profiles;
create policy "profiles read" on public.profiles for select to authenticated using (true);

drop policy if exists "docs read" on public.docs;
create policy "docs read" on public.docs for select to authenticated using (true);

-- Tasks and progress logs: a person changes their own, the manager changes anyone's.
-- Workflows and status lists: any signed-in team member. Activity: anyone adds, only the manager deletes.
drop policy if exists "docs insert" on public.docs;
create policy "docs insert" on public.docs for insert to authenticated with check (
  public.is_manager()
  or (collection in ('tasks','logs') and data->>'owner' = public.my_name())
  or collection in ('workflows','settings','activity')
);

drop policy if exists "docs update" on public.docs;
create policy "docs update" on public.docs for update to authenticated
using (
  public.is_manager()
  or (collection in ('tasks','logs') and data->>'owner' = public.my_name())
  or collection in ('workflows','settings')
)
with check (
  public.is_manager()
  or (collection in ('tasks','logs') and data->>'owner' = public.my_name())
  or collection in ('workflows','settings')
);

drop policy if exists "docs delete" on public.docs;
create policy "docs delete" on public.docs for delete to authenticated using (
  public.is_manager()
  or (collection in ('tasks','logs') and data->>'owner' = public.my_name())
  or collection = 'workflows'
);

-- 5. Live updates between phones.
alter table public.docs replica identity default;
do $$ begin
  alter publication supabase_realtime add table public.docs;
exception when duplicate_object then null; end $$;
