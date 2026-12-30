-- Run once in Supabase: SQL Editor > New query > Run. The app does not use this yet.
create table profiles (id uuid primary key references auth.users on delete cascade, name text, role text not null default 'team' check (role in ('owner','team')));
create table jobs (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null default auth.uid() references auth.users,
  title text not null, description text, job_date date not null, deadline date,
  amount numeric not null default 0 check (amount >= 0),
  expenses numeric not null default 0 check (expenses >= 0),
  status text not null default 'pending' check (status in ('pending','accepted','declined')),
  completed boolean not null default false, paid boolean not null default false, uploaded boolean not null default false
);
create function is_owner() returns boolean language sql stable security definer set search_path = public
  as $$ select exists (select 1 from profiles where id = auth.uid() and role = 'owner') $$;
alter table profiles enable row level security;
alter table jobs enable row level security;
create policy "read own profile" on profiles for select using (id = auth.uid() or is_owner());
create policy "owner manages profiles" on profiles for all using (is_owner()) with check (is_owner());
create policy "owner manages jobs" on jobs for all using (is_owner()) with check (is_owner());
create policy "team reads own jobs" on jobs for select using (created_by = auth.uid());
create policy "team adds jobs" on jobs for insert with check (
  created_by = auth.uid() and exists (select 1 from profiles where id = auth.uid())
  and expenses = 0 and status = 'pending' and not completed and not paid and not uploaded);
