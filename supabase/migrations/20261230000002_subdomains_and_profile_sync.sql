-- DTU Bazaar - Subdomain support for DTU domains & OTP->Google profile backfill
-- Leaves previous applied migrations untouched.

-- ---------------------------------------------------------------------------
-- 1. Support subdomains for official DTU domains only (not gmail.com)
-- ---------------------------------------------------------------------------
alter table public.allowed_domains
  add column if not exists allow_subdomains boolean not null default false;

update public.allowed_domains
set allow_subdomains = true
where domain in ('dtu.ac.in', 'delhitechnologicaluniversity.edu');

update public.allowed_domains
set allow_subdomains = false
where domain = 'gmail.com';

-- ---------------------------------------------------------------------------
-- 2. Update "Before User Created" Auth Hook to accept exact match OR allowed
--    subdomain (e.g. student@mail.dtu.ac.in), while still blocking spoofed
--    suffixes like dtu.ac.in.evil.com and '+' aliases.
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
        'http_code', 400,
        'message', 'Please enter a valid email address.'
      )
    );
  end if;

  if position('+' in v_email) > 0 then
    return jsonb_build_object(
      'error', jsonb_build_object(
        'http_code', 403,
        'message', 'Email aliases containing "+" are not allowed. Please use your primary DTU email or Gmail address.'
      )
    );
  end if;

  v_domain := split_part(v_email, '@', 2);

  if v_domain = '' then
    return jsonb_build_object(
      'error', jsonb_build_object(
        'http_code', 400,
        'message', 'Please enter a valid email address.'
      )
    );
  end if;

  select exists (
    select 1
    from public.allowed_domains d
    where d.is_active = true
      and (
        v_domain = d.domain
        or (d.allow_subdomains = true and v_domain like '%.' || d.domain)
      )
  )
  into v_allowed;

  if not v_allowed then
    return jsonb_build_object(
      'error', jsonb_build_object(
        'http_code', 403,
        'message', 'This email domain is not allowed. Only DTU email (@dtu.ac.in, @delhitechnologicaluniversity.edu) or Gmail (@gmail.com) is accepted.'
      )
    );
  end if;

  return '{}'::jsonb;
end;
$$;

grant execute on function public.before_user_created(jsonb) to supabase_auth_admin;
revoke execute on function public.before_user_created(jsonb) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 3. Backfill empty profile name/avatar when an OTP-first user later links
--    Google (never overwrites user-customized values).
-- ---------------------------------------------------------------------------
create or replace function public.sync_profile_from_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_incoming_name text;
  v_incoming_avatar text;
  v_email_prefix text;
begin
  v_incoming_name := nullif(trim(coalesce(
    new.raw_user_meta_data ->> 'full_name',
    new.raw_user_meta_data ->> 'name',
    ''
  )), '');

  v_incoming_avatar := nullif(trim(coalesce(
    new.raw_user_meta_data ->> 'avatar_url',
    new.raw_user_meta_data ->> 'picture',
    ''
  )), '');

  if v_incoming_name is null and v_incoming_avatar is null then
    return new;
  end if;

  v_email_prefix := split_part(coalesce(new.email, ''), '@', 1);

  update public.profiles p
  set
    name = case
      when (p.name is null or trim(p.name) = '' or p.name = v_email_prefix)
           and v_incoming_name is not null
        then v_incoming_name
      else p.name
    end,
    avatar_url = case
      when (p.avatar_url is null or trim(p.avatar_url) = '')
           and v_incoming_avatar is not null
        then v_incoming_avatar
      else p.avatar_url
    end
  where p.id = new.id;

  return new;
end;
$$;

revoke execute on function public.sync_profile_from_auth_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_updated on auth.users;
create trigger on_auth_user_updated
  after update of raw_user_meta_data on auth.users
  for each row
  execute function public.sync_profile_from_auth_user();
