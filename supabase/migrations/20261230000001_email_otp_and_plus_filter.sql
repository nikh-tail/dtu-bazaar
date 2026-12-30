-- DTU Bazaar - Module 1 Enhancement: Email OTP & '+' alias restriction
-- Leaves previous applied migration untouched.

-- ---------------------------------------------------------------------------
-- 1. Mark gmail.com as a permanent allowed domain (not testing-only)
-- ---------------------------------------------------------------------------
update public.allowed_domains
set is_active = true,
    notes = 'Permanent allowed domain (Gmail accounts permitted)'
where domain = 'gmail.com';

-- ---------------------------------------------------------------------------
-- 2. Update "Before User Created" Auth Hook
--    - Rejects empty/malformed email addresses
--    - Rejects addresses containing '+' for new accounts (limits duplicates)
--    - Enforces active domains from public.allowed_domains
--    - Returns clear error message stating DTU email or Gmail is accepted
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
    from public.allowed_domains
    where domain = v_domain
      and is_active = true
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
