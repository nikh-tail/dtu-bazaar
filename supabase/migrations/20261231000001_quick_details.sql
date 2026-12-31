-- DTU Bazaar - Quick details profile completion fields & constraints
-- Leaves previous applied migrations untouched.
-- Existing RLS on public.profiles restricts SELECT and UPDATE to auth.uid() = id,
-- so gender, residence_type, and hostel are never visible to other users.

alter table public.profiles
  add column if not exists first_name text,
  add column if not exists gender text,
  add column if not exists residence_type text,
  add column if not exists hostel text;

alter table public.profiles
  drop constraint if exists profiles_first_name_length_check,
  drop constraint if exists profiles_gender_check,
  drop constraint if exists profiles_residence_type_check,
  drop constraint if exists profiles_hostel_check;

alter table public.profiles
  add constraint profiles_first_name_length_check
    check (
      first_name is null
      or (char_length(btrim(first_name)) >= 2 and char_length(btrim(first_name)) <= 30)
    ),
  add constraint profiles_gender_check
    check (gender is null or gender in ('male', 'female')),
  add constraint profiles_residence_type_check
    check (residence_type is null or residence_type in ('day_scholar', 'hosteller')),
  add constraint profiles_hostel_check
    check (
      -- Incomplete row
      (residence_type is null and hostel is null)
      -- Day scholars must have no hostel
      or (residence_type = 'day_scholar' and hostel is null)
      -- Male hostellers: must match exact male hostel list
      or (
        residence_type = 'hosteller'
        and gender = 'male'
        and hostel in (
          'Type-II Hostel',
          'Aryabhatta',
          'Bhaskaracharya',
          'Sir C. V. Raman',
          'Sir J. C. Bose',
          'Varahmihir',
          'Sir Visvesvaraya',
          'Homi Jehangir Bhabha',
          'Ramanujan',
          'Dr. APJ Abdul Kalam'
        )
      )
      -- Female hostellers: must match exact female hostel list
      or (
        residence_type = 'hosteller'
        and gender = 'female'
        and hostel in (
          'Sister Nivedita',
          'Kalpana Chawla',
          'Virangana Lakshmibai Block 1',
          'Virangana Lakshmibai Block 2'
        )
      )
    );
