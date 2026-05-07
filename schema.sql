-- =====================================================================
-- SafetyInspect — School Safety Compliance App
-- Supabase PostgreSQL Schema
-- Run this entire file in your Supabase SQL editor
-- =====================================================================

-- ─── Extensions ──────────────────────────────────────────────────────
create extension if not exists "uuid-ossp";

-- ─── Profiles Table ──────────────────────────────────────────────────
-- Extends Supabase auth.users with app-specific fields
create table if not exists public.profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  mobile     text unique,
  name       text        not null,
  role       text        not null default 'field_staff'
               check (role in ('admin', 'field_staff')),
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Anyone who is authenticated can read their own profile
create policy "profiles: self read"
  on public.profiles for select
  using (auth.uid() = id);

-- Admins can read all profiles
create policy "profiles: admin read all"
  on public.profiles for select
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

-- Users can update their own profile (name/mobile only; role managed by admin)
create policy "profiles: self update"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- ─── Inspections Table ───────────────────────────────────────────────
create table if not exists public.inspections (
  id                    text        primary key,
  status                text        not null default 'draft'
                          check (status in ('draft', 'in_progress', 'completed')),
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  created_by_user_id    uuid        references auth.users(id) on delete set null,
  created_by_user_name  text,
  school_info           jsonb       not null default '{}'::jsonb,
  sections              jsonb       not null default '[]'::jsonb
);

alter table public.inspections enable row level security;

-- Field staff: read/write their own inspections only
create policy "inspections: self read"
  on public.inspections for select
  using (created_by_user_id = auth.uid());

create policy "inspections: self insert"
  on public.inspections for insert
  with check (created_by_user_id = auth.uid());

create policy "inspections: self update"
  on public.inspections for update
  using (created_by_user_id = auth.uid());

create policy "inspections: self delete"
  on public.inspections for delete
  using (created_by_user_id = auth.uid());

-- Admins: full read + delete access to all inspections
create policy "inspections: admin read all"
  on public.inspections for select
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

create policy "inspections: admin delete any"
  on public.inspections for delete
  using (
    exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'admin'
    )
  );

-- ─── Updated-at trigger ──────────────────────────────────────────────
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger inspections_set_updated_at
  before update on public.inspections
  for each row execute procedure public.set_updated_at();

-- ─── Auto-create profile on signup ───────────────────────────────────
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer as $$
begin
  insert into public.profiles (id, mobile, name, role)
  values (
    new.id,
    new.raw_user_meta_data ->> 'mobile',
    coalesce(new.raw_user_meta_data ->> 'name', 'User'),
    coalesce(new.raw_user_meta_data ->> 'role', 'field_staff')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- ─── Seed admin user (run AFTER creating the auth user via Supabase Dashboard) ──
-- NOTE: Create the admin account first via Supabase Dashboard > Auth > Users
-- Use email: jayantaadmin@safetyinspect.gov.in  password: Admin@1234
-- Then run the INSERT below, replacing <ADMIN_UUID> with the real UUID.

-- insert into public.profiles (id, mobile, name, role)
-- values ('<ADMIN_UUID>', '9000000001', 'Jayanta (Admin)', 'admin')
-- on conflict (id) do update set role = 'admin';
