-- Additive migration for ImageKit media storage & draft-first upload flow.
-- Preserves all existing rows and Supabase Storage fallback compatibility.

-- 1. Allow 'draft' status on public.listings so uploads are verified before publishing.
alter table public.listings
  drop constraint if exists listings_status_check;

alter table public.listings
  add constraint listings_status_check
  check (status in ('draft', 'active', 'sold', 'deleted'));

-- 2. Add ImageKit / media metadata columns to public.listing_images (all nullable/defaulted).
alter table public.listing_images
  add column if not exists provider text not null default 'supabase'
    check (provider in ('supabase', 'imagekit')),
  add column if not exists file_id text,
  add column if not exists mime_type text not null default 'image/webp',
  add column if not exists width integer,
  add column if not exists height integer,
  add column if not exists file_size integer;
