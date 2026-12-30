-- DTU Bazaar - Module 1: Profiles, RLS, and Domain-Restricted Auth Hook
-- Run this migration in the Supabase SQL Editor (or via Supabase CLI).

-- ---------------------------------------------------------------------------
-- 1. Allowed email domains table (server-side source of truth)
-- ---------------------------------------------------------------------------
create table if not exists public.allowed_domains (
  domain text primary key check (domain = lower(trim(domain)) and domain <> ''),
  is_active boolean not null default true,
  notes text,
  created_at timestamptz not null default now()
);

alter table public.allowed_domains enable row level security;

-- Keep allowed_domains private; only Supabase Auth admin (via hook) reads it.
revoke all on table public.allowed_domains from public, anon, authenticated;
grant select on table public.allowed_domains to supabase_auth_admin;

insert into public.allowed_domains (domain, is_active, notes)
values
  ('dtu.ac.in', true, 'Official DTU student/faculty domain'),
  ('delhitechnologicaluniversity.edu', true, 'Official DTU alternate domain'),
  ('gmail.com', true, 'Allowed domain (kept enabled by product decision; toggle is_active anytime)')
on conflict (domain) do update
set is_active = excluded.is_active,
    notes = excluded.notes;

-- ---------------------------------------------------------------------------
-- 2. Supabase "Before User Created" Auth Hook
--    Enable in Dashboard: Authentication -> Hooks -> Before User Created
--    Schema: public, Function: before_user_created
-- ---------------------------------------------------------------------------
create or replace function public.before_user_created(event jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text;
  v_domain text;
  v_allowed boolean;
begin
  v_email := lower(trim(coalesce(event -> 'user' ->> 'email', '')));

  if v_email = '' or position('@' in v_email) = 0 then
    return jsonb_build_object(
      'error', jsonb_build_object(
        'http_code', 403,
        'message', 'A valid email address is required to sign up.'
      )
    );
  end if;

  v_domain := split_part(v_email, '@', 2);

  select exists (
    select 1
    from public.allowed_domains
    where domain = v_domain
      and is_active = true
  )
  into v_allowed;

  if not v_allowed then
    return jsonb_build_object(
      'error', jsonb_build_object(
        'http_code', 403,
        'message', 'Domain not allowed. Please sign in with your DTU email (@dtu.ac.in).'
      )
    );
  end if;

  return '{}'::jsonb;
end;
$$;

grant execute on function public.before_user_created(jsonb) to supabase_auth_admin;
revoke execute on function public.before_user_created(jsonb) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 3. Profiles table
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null unique,
  name text not null default '',
  avatar_url text,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- Lock down table privileges; RLS policies below control row-level access.
revoke all on table public.profiles from public, anon;
grant select, update on table public.profiles to authenticated;

-- Drop existing policies if re-running this migration idempotently.
drop policy if exists "Users can read own profile" on public.profiles;
drop policy if exists "Users can update own profile" on public.profiles;

create policy "Users can read own profile"
  on public.profiles
  for select
  to authenticated
  using (auth.uid() = id);

create policy "Users can update own profile"
  on public.profiles
  for update
  to authenticated
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Enforce immutability of id and email on update (RLS cannot compare OLD vs NEW).
create or replace function public.prevent_profile_immutable_column_changes()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.id is distinct from old.id then
    raise exception 'Profile id cannot be changed.';
  end if;

  if new.email is distinct from old.email then
    raise exception 'Profile email cannot be changed.';
  end if;

  return new;
end;
$$;

drop trigger if exists trg_profiles_immutable_columns on public.profiles;
create trigger trg_profiles_immutable_columns
  before update on public.profiles
  for each row
  execute function public.prevent_profile_immutable_column_changes();

-- ---------------------------------------------------------------------------
-- 4. Auto-create profile row when a new auth.users record is inserted
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
  v_avatar text;
begin
  v_name := coalesce(
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'name',
    split_part(coalesce(new.email, ''), '@', 1)
  );

  v_avatar := coalesce(
    new.raw_user_meta_data ->> 'avatar_url',
    new.raw_user_meta_data ->> 'picture'
  );

  insert into public.profiles (id, email, name, avatar_url)
  values (new.id, lower(trim(new.email)), v_name, v_avatar)
  on conflict (id) do nothing;

  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row
  execute function public.handle_new_user();
