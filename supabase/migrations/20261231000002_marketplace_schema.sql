-- DTU Bazaar - Phase 1: Full Marketplace Schema, RLS, Indexes, Storage & Realtime
-- Leaves previous applied migrations untouched.

-- ---------------------------------------------------------------------------
-- 1. listings
-- ---------------------------------------------------------------------------
create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 5 and 60),
  description text not null check (char_length(btrim(description)) between 20 and 500),
  category text not null check (category in ('books', 'electronics', 'cycles', 'hostel', 'lab', 'fashion')),
  condition text not null check (condition in ('New', 'Like new', 'Good', 'Fair')),
  price integer not null default 0 check (price >= 0 and price <= 100000),
  price_type text not null check (price_type in ('fixed', 'negotiable', 'free')),
  meetup_spot text not null check (char_length(btrim(meetup_spot)) between 2 and 60),
  status text not null default 'active' check (status in ('active', 'sold', 'deleted')),
  report_count integer not null default 0,
  is_hidden boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint listings_price_consistency_check check (
    (price_type = 'free' and price = 0)
    or (price_type in ('fixed', 'negotiable') and price >= 1)
  )
);

create index if not exists idx_listings_category on public.listings (category);
create index if not exists idx_listings_seller on public.listings (seller_id);
create index if not exists idx_listings_status on public.listings (status);
create index if not exists idx_listings_created_at on public.listings (created_at desc);
create index if not exists idx_listings_feed on public.listings (status, is_hidden, created_at desc);

alter table public.listings enable row level security;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_listings_updated_at on public.listings;
create trigger trg_listings_updated_at
  before update on public.listings
  for each row execute function public.set_updated_at();

create or replace function public.protect_listing_moderation_fields()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.seller_id is distinct from old.seller_id then
    raise exception 'seller_id cannot be changed';
  end if;
  if current_user in ('authenticated', 'anon') then
    new.report_count := old.report_count;
    new.is_hidden := old.is_hidden;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_listings_protect_fields on public.listings;
create trigger trg_listings_protect_fields
  before update on public.listings
  for each row execute function public.protect_listing_moderation_fields();

-- ---------------------------------------------------------------------------
-- 2. blocked_users (referenced by RLS policies below)
-- ---------------------------------------------------------------------------
create table if not exists public.blocked_users (
  blocker_id uuid not null references auth.users (id) on delete cascade,
  blocked_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint blocked_users_not_self check (blocker_id <> blocked_id)
);

alter table public.blocked_users enable row level security;

drop policy if exists "Users read own blocks" on public.blocked_users;
drop policy if exists "Users insert own blocks" on public.blocked_users;
drop policy if exists "Users delete own blocks" on public.blocked_users;

create policy "Users read own blocks"
  on public.blocked_users for select to authenticated
  using (blocker_id = auth.uid());

create policy "Users insert own blocks"
  on public.blocked_users for insert to authenticated
  with check (blocker_id = auth.uid());

create policy "Users delete own blocks"
  on public.blocked_users for delete to authenticated
  using (blocker_id = auth.uid());

-- Listings RLS policies
drop policy if exists "Users read visible or own listings" on public.listings;
drop policy if exists "Users create own listings" on public.listings;
drop policy if exists "Users update own listings" on public.listings;
drop policy if exists "Users delete own listings" on public.listings;

create policy "Users read visible or own listings"
  on public.listings for select to authenticated
  using (
    seller_id = auth.uid()
    or (
      status = 'active'
      and is_hidden = false
      and not exists (
        select 1 from public.blocked_users b
        where b.blocker_id = auth.uid() and b.blocked_id = listings.seller_id
      )
    )
  );

create policy "Users create own listings"
  on public.listings for insert to authenticated
  with check (seller_id = auth.uid());

create policy "Users update own listings"
  on public.listings for update to authenticated
  using (seller_id = auth.uid())
  with check (seller_id = auth.uid());

create policy "Users delete own listings"
  on public.listings for delete to authenticated
  using (seller_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 3. listing_images
-- ---------------------------------------------------------------------------
create table if not exists public.listing_images (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  owner_id uuid not null references auth.users (id) on delete cascade,
  image_url text not null,
  thumb_url text not null,
  storage_path text not null,
  thumb_path text not null,
  position integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_listing_images_listing_pos on public.listing_images (listing_id, position);

alter table public.listing_images enable row level security;

drop policy if exists "Users read visible listing images" on public.listing_images;
drop policy if exists "Users insert own listing images" on public.listing_images;
drop policy if exists "Users update own listing images" on public.listing_images;
drop policy if exists "Users delete own listing images" on public.listing_images;

create policy "Users read visible listing images"
  on public.listing_images for select to authenticated
  using (
    owner_id = auth.uid()
    or exists (
      select 1 from public.listings l
      where l.id = listing_images.listing_id
        and (
          l.seller_id = auth.uid()
          or (l.status = 'active' and l.is_hidden = false)
        )
    )
  );

create policy "Users insert own listing images"
  on public.listing_images for insert to authenticated
  with check (
    owner_id = auth.uid()
    and exists (
      select 1 from public.listings l
      where l.id = listing_images.listing_id and l.seller_id = auth.uid()
    )
  );

create policy "Users update own listing images"
  on public.listing_images for update to authenticated
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

create policy "Users delete own listing images"
  on public.listing_images for delete to authenticated
  using (owner_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 4. saved_items
-- ---------------------------------------------------------------------------
create table if not exists public.saved_items (
  user_id uuid not null references auth.users (id) on delete cascade,
  listing_id uuid not null references public.listings (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);

create index if not exists idx_saved_items_user on public.saved_items (user_id, created_at desc);

alter table public.saved_items enable row level security;

drop policy if exists "Users manage own saved items select" on public.saved_items;
drop policy if exists "Users manage own saved items insert" on public.saved_items;
drop policy if exists "Users manage own saved items delete" on public.saved_items;

create policy "Users manage own saved items select"
  on public.saved_items for select to authenticated
  using (user_id = auth.uid());

create policy "Users manage own saved items insert"
  on public.saved_items for insert to authenticated
  with check (user_id = auth.uid());

create policy "Users manage own saved items delete"
  on public.saved_items for delete to authenticated
  using (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 5. wanted_posts
-- ---------------------------------------------------------------------------
create table if not exists public.wanted_posts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 4 and 80),
  budget_label text not null check (char_length(btrim(budget_label)) between 1 and 40),
  category text not null check (category in ('books', 'electronics', 'cycles', 'hostel', 'lab', 'fashion')),
  note text not null default '' check (char_length(note) <= 240),
  status text not null default 'active' check (status in ('active', 'closed')),
  created_at timestamptz not null default now()
);

create index if not exists idx_wanted_posts_status_created on public.wanted_posts (status, created_at desc);
create index if not exists idx_wanted_posts_user on public.wanted_posts (user_id);

alter table public.wanted_posts enable row level security;

drop policy if exists "Users read active or own wanted posts" on public.wanted_posts;
drop policy if exists "Users create own wanted posts" on public.wanted_posts;
drop policy if exists "Users update own wanted posts" on public.wanted_posts;
drop policy if exists "Users delete own wanted posts" on public.wanted_posts;

create policy "Users read active or own wanted posts"
  on public.wanted_posts for select to authenticated
  using (
    user_id = auth.uid()
    or (
      status = 'active'
      and not exists (
        select 1 from public.blocked_users b
        where b.blocker_id = auth.uid() and b.blocked_id = wanted_posts.user_id
      )
    )
  );

create policy "Users create own wanted posts"
  on public.wanted_posts for insert to authenticated
  with check (user_id = auth.uid());

create policy "Users update own wanted posts"
  on public.wanted_posts for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy "Users delete own wanted posts"
  on public.wanted_posts for delete to authenticated
  using (user_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 6. reports (auto-hide listing after 3 distinct reporters)
-- ---------------------------------------------------------------------------
create table if not exists public.reports (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  reporter_id uuid not null references auth.users (id) on delete cascade,
  reason text not null check (char_length(btrim(reason)) between 2 and 120),
  created_at timestamptz not null default now(),
  unique (listing_id, reporter_id)
);

alter table public.reports enable row level security;

drop policy if exists "Users read own reports" on public.reports;
drop policy if exists "Users create own reports" on public.reports;

create policy "Users read own reports"
  on public.reports for select to authenticated
  using (reporter_id = auth.uid());

create policy "Users create own reports"
  on public.reports for insert to authenticated
  with check (reporter_id = auth.uid());

create or replace function public.handle_listing_report()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_distinct_count integer;
begin
  select count(distinct r.reporter_id)
  into v_distinct_count
  from public.reports r
  where r.listing_id = new.listing_id;

  update public.listings
  set report_count = v_distinct_count,
      is_hidden = (v_distinct_count >= 3)
  where id = new.listing_id;

  return new;
end;
$$;

revoke execute on function public.handle_listing_report() from public, anon, authenticated;

drop trigger if exists trg_after_report_insert on public.reports;
create trigger trg_after_report_insert
  after insert on public.reports
  for each row execute function public.handle_listing_report();

-- ---------------------------------------------------------------------------
-- 7. conversations (1 per buyer + listing, cannot chat with self)
-- ---------------------------------------------------------------------------
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  buyer_id uuid not null references auth.users (id) on delete cascade,
  seller_id uuid not null references auth.users (id) on delete cascade,
  last_message_text text,
  last_message_at timestamptz not null default now(),
  buyer_unread integer not null default 0,
  seller_unread integer not null default 0,
  created_at timestamptz not null default now(),
  unique (listing_id, buyer_id),
  constraint conversations_not_self check (buyer_id <> seller_id)
);

create index if not exists idx_conversations_buyer on public.conversations (buyer_id, last_message_at desc);
create index if not exists idx_conversations_seller on public.conversations (seller_id, last_message_at desc);

alter table public.conversations enable row level security;

drop policy if exists "Participants read conversations" on public.conversations;
drop policy if exists "Buyers create conversations" on public.conversations;
drop policy if exists "Participants update conversations" on public.conversations;

create policy "Participants read conversations"
  on public.conversations for select to authenticated
  using (buyer_id = auth.uid() or seller_id = auth.uid());

create policy "Buyers create conversations"
  on public.conversations for insert to authenticated
  with check (
    buyer_id = auth.uid()
    and buyer_id <> seller_id
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = buyer_id and b.blocked_id = seller_id)
         or (b.blocker_id = seller_id and b.blocked_id = buyer_id)
    )
  );

create policy "Participants update conversations"
  on public.conversations for update to authenticated
  using (buyer_id = auth.uid() or seller_id = auth.uid())
  with check (buyer_id = auth.uid() or seller_id = auth.uid());

-- ---------------------------------------------------------------------------
-- 8. messages
-- ---------------------------------------------------------------------------
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  sender_id uuid not null references auth.users (id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 1000),
  created_at timestamptz not null default now()
);

create index if not exists idx_messages_conversation_created on public.messages (conversation_id, created_at asc);

alter table public.messages enable row level security;

drop policy if exists "Participants read messages" on public.messages;
drop policy if exists "Participants send messages" on public.messages;

create policy "Participants read messages"
  on public.messages for select to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = messages.conversation_id
        and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
    )
  );

create policy "Participants send messages"
  on public.messages for insert to authenticated
  with check (
    sender_id = auth.uid()
    and exists (
      select 1 from public.conversations c
      where c.id = messages.conversation_id
        and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
    )
  );

create or replace function public.handle_new_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.conversations
  set
    last_message_text = new.body,
    last_message_at = new.created_at,
    buyer_unread = case when new.sender_id = seller_id then buyer_unread + 1 else buyer_unread end,
    seller_unread = case when new.sender_id = buyer_id then seller_unread + 1 else seller_unread end
  where id = new.conversation_id;

  return new;
end;
$$;

revoke execute on function public.handle_new_message() from public, anon, authenticated;

drop trigger if exists trg_after_message_insert on public.messages;
create trigger trg_after_message_insert
  after insert on public.messages
  for each row execute function public.handle_new_message();

-- ---------------------------------------------------------------------------
-- 9. offers
-- ---------------------------------------------------------------------------
create table if not exists public.offers (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  listing_id uuid not null references public.listings (id) on delete cascade,
  sender_id uuid not null references auth.users (id) on delete cascade,
  amount integer not null check (amount >= 1 and amount <= 100000),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_offers_conversation on public.offers (conversation_id, created_at desc);

alter table public.offers enable row level security;

drop policy if exists "Participants read offers" on public.offers;
drop policy if exists "Participants create offers" on public.offers;
drop policy if exists "Participants respond to offers" on public.offers;

create policy "Participants read offers"
  on public.offers for select to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = offers.conversation_id
        and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
    )
  );

create policy "Participants create offers"
  on public.offers for insert to authenticated
  with check (
    sender_id = auth.uid()
    and exists (
      select 1 from public.conversations c
      where c.id = offers.conversation_id
        and c.listing_id = offers.listing_id
        and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
    )
  );

create policy "Participants respond to offers"
  on public.offers for update to authenticated
  using (
    exists (
      select 1 from public.conversations c
      where c.id = offers.conversation_id
        and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.conversations c
      where c.id = offers.conversation_id
        and (c.buyer_id = auth.uid() or c.seller_id = auth.uid())
    )
  );

drop trigger if exists trg_offers_updated_at on public.offers;
create trigger trg_offers_updated_at
  before update on public.offers
  for each row execute function public.set_updated_at();

create or replace function public.protect_offer_fields()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.conversation_id is distinct from old.conversation_id
     or new.listing_id is distinct from old.listing_id
     or new.sender_id is distinct from old.sender_id
     or new.amount is distinct from old.amount then
    raise exception 'Offer details cannot be modified; only status can change.';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_offers_protect_fields on public.offers;
create trigger trg_offers_protect_fields
  before update on public.offers
  for each row execute function public.protect_offer_fields();

-- ---------------------------------------------------------------------------
-- 10. Privacy-safe first-name lookup RPC (never exposes email, gender, hostel, phone)
-- ---------------------------------------------------------------------------
create or replace function public.get_display_names(user_ids uuid[])
returns table (id uuid, first_name text)
language sql
security definer
set search_path = ''
as $$
  select
    p.id,
    coalesce(
      nullif(btrim(p.first_name), ''),
      nullif(split_part(btrim(p.name), ' ', 1), ''),
      'Student'
    ) as first_name
  from public.profiles p
  where p.id = any(user_ids);
$$;

revoke execute on function public.get_display_names(uuid[]) from public, anon;
grant execute on function public.get_display_names(uuid[]) to authenticated;

-- ---------------------------------------------------------------------------
-- 11. Public Storage bucket for listing images (own folder upload/delete only)
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'listing-images',
  'listing-images',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public read listing images" on storage.objects;
drop policy if exists "Users upload to own folder" on storage.objects;
drop policy if exists "Users delete from own folder" on storage.objects;

create policy "Public read listing images"
  on storage.objects for select
  using (bucket_id = 'listing-images');

create policy "Users upload to own folder"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'listing-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Users delete from own folder"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'listing-images'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ---------------------------------------------------------------------------
-- 12. Grant table privileges (RLS enforces row-level access)
-- ---------------------------------------------------------------------------
grant select, insert, update, delete on table public.listings to authenticated;
grant select, insert, update, delete on table public.listing_images to authenticated;
grant select, insert, delete on table public.saved_items to authenticated;
grant select, insert, update, delete on table public.wanted_posts to authenticated;
grant select, insert on table public.reports to authenticated;
grant select, insert, delete on table public.blocked_users to authenticated;
grant select, insert, update on table public.conversations to authenticated;
grant select, insert on table public.messages to authenticated;
grant select, insert, update on table public.offers to authenticated;

-- ---------------------------------------------------------------------------
-- 13. Enable Realtime on conversations, messages, and offers
-- ---------------------------------------------------------------------------
do $$
begin
  alter publication supabase_realtime add table public.conversations;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.offers;
exception when duplicate_object then null;
end $$;
