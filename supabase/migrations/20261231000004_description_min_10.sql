-- Update listing description minimum length from 20 to 10 characters (max stays 500).
alter table public.listings
  drop constraint if exists listings_description_check;

alter table public.listings
  add constraint listings_description_check
  check (char_length(btrim(description)) >= 10 and char_length(btrim(description)) <= 500);
