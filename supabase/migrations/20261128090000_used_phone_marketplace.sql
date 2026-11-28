-- KRYVON Used Phones Marketplace (additive; does not alter existing commerce tables)
create table if not exists public.used_phone_listings (
 id uuid primary key default gen_random_uuid(),
 seller_id uuid not null references public.profiles(id) on delete cascade,
 title text not null check (char_length(title) between 8 and 120),
 brand text not null,
 model text not null,
 storage_capacity text,
 ram text,
 color text,
 condition text not null check (condition in ('new','like_new','excellent','good','fair','for_parts')),
 battery_health smallint check (battery_health between 1 and 100),
 screen_condition text,
 body_condition text,
 repair_history text,
 accessories text[] not null default '{}',
 description text not null check (char_length(description) between 20 and 5000),
 price numeric(12,2) not null check (price > 0),
 currency text not null default 'EGP' check (currency in ('EGP','USD')),
 governorate text not null,
 city text,
 allow_negotiation boolean not null default true,
 status text not null default 'draft' check (status in ('draft','pending_review','published','paused','sold','rejected','archived')),
 moderation_note text,
 published_at timestamptz,
 expires_at timestamptz,
 views_count bigint not null default 0 check (views_count >= 0),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create index if not exists used_phone_listings_public_idx on public.used_phone_listings(status,published_at desc) where status='published';
create index if not exists used_phone_listings_seller_idx on public.used_phone_listings(seller_id,created_at desc);
create index if not exists used_phone_listings_filters_idx on public.used_phone_listings(brand,governorate,price);
create table if not exists public.used_phone_listing_images (
 id uuid primary key default gen_random_uuid(),
 listing_id uuid not null references public.used_phone_listings(id) on delete cascade,
 owner_id uuid not null references public.profiles(id) on delete cascade,
 storage_path text not null unique,
 alt_text text,
 sort_order smallint not null default 0,
 created_at timestamptz not null default now()
);
create index if not exists used_phone_images_listing_idx on public.used_phone_listing_images(listing_id,sort_order);
create table if not exists public.used_phone_favorites (
 user_id uuid not null references public.profiles(id) on delete cascade,
 listing_id uuid not null references public.used_phone_listings(id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(user_id,listing_id)
);
create table if not exists public.used_phone_conversations (
 id uuid primary key default gen_random_uuid(),
 listing_id uuid not null references public.used_phone_listings(id) on delete cascade,
 buyer_id uuid not null references public.profiles(id) on delete cascade,
 seller_id uuid not null references public.profiles(id) on delete cascade,
 last_message_at timestamptz,
 created_at timestamptz not null default now(),
 unique(listing_id,buyer_id),
 check (buyer_id <> seller_id)
);
create index if not exists used_phone_conversations_buyer_idx on public.used_phone_conversations(buyer_id,last_message_at desc);
create index if not exists used_phone_conversations_seller_idx on public.used_phone_conversations(seller_id,last_message_at desc);
create table if not exists public.used_phone_messages (
 id uuid primary key default gen_random_uuid(),
 conversation_id uuid not null references public.used_phone_conversations(id) on delete cascade,
 sender_id uuid not null references public.profiles(id) on delete cascade,
 body text not null check (char_length(body) between 1 and 2000),
 read_at timestamptz,
 created_at timestamptz not null default now()
);
create index if not exists used_phone_messages_conversation_idx on public.used_phone_messages(conversation_id,created_at);
create table if not exists public.used_phone_reports (
 id uuid primary key default gen_random_uuid(),
 listing_id uuid not null references public.used_phone_listings(id) on delete cascade,
 reporter_id uuid not null references public.profiles(id) on delete cascade,
 reason text not null check (reason in ('fraud','counterfeit','misleading','prohibited','spam','other')),
 details text,
 status text not null default 'open' check (status in ('open','reviewing','resolved','dismissed')),
 moderator_id uuid references public.profiles(id) on delete set null,
 moderator_note text,
 created_at timestamptz not null default now(),
 resolved_at timestamptz,
 unique(listing_id,reporter_id)
);
create index if not exists used_phone_reports_status_idx on public.used_phone_reports(status,created_at desc);

alter table public.used_phone_listings enable row level security;
alter table public.used_phone_listing_images enable row level security;
alter table public.used_phone_favorites enable row level security;
alter table public.used_phone_conversations enable row level security;
alter table public.used_phone_messages enable row level security;
alter table public.used_phone_reports enable row level security;

drop policy if exists used_phone_listings_read on public.used_phone_listings;
drop policy if exists used_phone_listings_public_read on public.used_phone_listings;
drop policy if exists used_phone_listings_authenticated_read on public.used_phone_listings;
create policy used_phone_listings_public_read on public.used_phone_listings for select to anon using (status='published');
create policy used_phone_listings_authenticated_read on public.used_phone_listings for select to authenticated
 using (status='published' or seller_id=(select auth.uid()) or (select private.is_admin()));
drop policy if exists used_phone_listings_insert on public.used_phone_listings;
create policy used_phone_listings_insert on public.used_phone_listings for insert to authenticated
 with check (seller_id=(select auth.uid()) and status in ('draft','pending_review'));
drop policy if exists used_phone_listings_update on public.used_phone_listings;
create policy used_phone_listings_update on public.used_phone_listings for update to authenticated
 using (seller_id=(select auth.uid()) or (select private.is_admin()))
 with check ((seller_id=(select auth.uid()) and status in ('draft','pending_review','paused','sold','archived')) or (select private.is_admin()));
drop policy if exists used_phone_listings_delete on public.used_phone_listings;
create policy used_phone_listings_delete on public.used_phone_listings for delete to authenticated
 using (seller_id=(select auth.uid()) or (select private.is_admin()));

drop policy if exists used_phone_images_read on public.used_phone_listing_images;
drop policy if exists used_phone_images_public_read on public.used_phone_listing_images;
drop policy if exists used_phone_images_authenticated_read on public.used_phone_listing_images;
create policy used_phone_images_public_read on public.used_phone_listing_images for select to anon
 using (exists(select 1 from public.used_phone_listings l where l.id=listing_id and l.status='published'));
create policy used_phone_images_authenticated_read on public.used_phone_listing_images for select to authenticated
 using (exists(select 1 from public.used_phone_listings l where l.id=listing_id and (l.status='published' or l.seller_id=(select auth.uid()) or (select private.is_admin()))));
drop policy if exists used_phone_images_insert on public.used_phone_listing_images;
create policy used_phone_images_insert on public.used_phone_listing_images for insert to authenticated
 with check (owner_id=(select auth.uid()) and storage_path like (select auth.uid())::text || '/%' and exists(select 1 from public.used_phone_listings l where l.id=listing_id and l.seller_id=(select auth.uid())));
drop policy if exists used_phone_images_delete on public.used_phone_listing_images;
create policy used_phone_images_delete on public.used_phone_listing_images for delete to authenticated
 using (owner_id=(select auth.uid()) or (select private.is_admin()));

drop policy if exists used_phone_favorites_manage on public.used_phone_favorites;
create policy used_phone_favorites_manage on public.used_phone_favorites for all to authenticated
 using (user_id=(select auth.uid())) with check (user_id=(select auth.uid()));

drop policy if exists used_phone_conversations_read on public.used_phone_conversations;
create policy used_phone_conversations_read on public.used_phone_conversations for select to authenticated
 using (buyer_id=(select auth.uid()) or seller_id=(select auth.uid()) or (select private.is_admin()));
drop policy if exists used_phone_conversations_create on public.used_phone_conversations;
create policy used_phone_conversations_create on public.used_phone_conversations for insert to authenticated
 with check (buyer_id=(select auth.uid()) and buyer_id<>seller_id and exists(select 1 from public.used_phone_listings l where l.id=listing_id and l.seller_id=used_phone_conversations.seller_id and l.status='published'));

drop policy if exists used_phone_messages_read on public.used_phone_messages;
create policy used_phone_messages_read on public.used_phone_messages for select to authenticated
 using (exists(select 1 from public.used_phone_conversations c where c.id=conversation_id and (c.buyer_id=(select auth.uid()) or c.seller_id=(select auth.uid()) or (select private.is_admin()))));
drop policy if exists used_phone_messages_insert on public.used_phone_messages;
create policy used_phone_messages_insert on public.used_phone_messages for insert to authenticated
 with check (sender_id=(select auth.uid()) and exists(select 1 from public.used_phone_conversations c where c.id=conversation_id and (c.buyer_id=(select auth.uid()) or c.seller_id=(select auth.uid()))));

drop policy if exists used_phone_reports_read on public.used_phone_reports;
create policy used_phone_reports_read on public.used_phone_reports for select to authenticated
 using (reporter_id=(select auth.uid()) or (select private.is_admin()));
drop policy if exists used_phone_reports_insert on public.used_phone_reports;
drop policy if exists used_phone_reports_admin_update on public.used_phone_reports;
create policy used_phone_reports_admin_update on public.used_phone_reports for update to authenticated using((select private.is_admin())) with check((select private.is_admin()));
create policy used_phone_reports_insert on public.used_phone_reports for insert to authenticated
 with check (reporter_id=(select auth.uid()));

grant select on public.used_phone_listings,public.used_phone_listing_images to anon,authenticated;
grant insert,update,delete on public.used_phone_listings,public.used_phone_listing_images to authenticated;
grant select,insert,update,delete on public.used_phone_favorites to authenticated;
grant select,insert on public.used_phone_conversations,public.used_phone_messages to authenticated;
grant select,insert on public.used_phone_reports to authenticated;
grant update on public.used_phone_reports to authenticated;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 values('used-phone-photos','used-phone-photos',true,6291456,array['image/jpeg','image/png','image/webp'])
 on conflict(id) do nothing;
drop policy if exists used_phone_photo_public_read on storage.objects;
create policy used_phone_photo_public_read on storage.objects for select to anon,authenticated
 using(bucket_id='used-phone-photos' and (
   exists(select 1 from public.used_phone_listing_images i join public.used_phone_listings l on l.id=i.listing_id where i.storage_path=name and l.status='published')
   or (select auth.uid())::text=(storage.foldername(name))[1]
   or (select private.is_admin())
 ));
drop policy if exists used_phone_photo_owner_insert on storage.objects;
create policy used_phone_photo_owner_insert on storage.objects for insert to authenticated
 with check(bucket_id='used-phone-photos' and (storage.foldername(name))[1]=(select auth.uid())::text);
drop policy if exists used_phone_photo_owner_update on storage.objects;
create policy used_phone_photo_owner_update on storage.objects for update to authenticated
 using(bucket_id='used-phone-photos' and (storage.foldername(name))[1]=(select auth.uid())::text)
 with check(bucket_id='used-phone-photos' and (storage.foldername(name))[1]=(select auth.uid())::text);
drop policy if exists used_phone_photo_owner_delete on storage.objects;
create policy used_phone_photo_owner_delete on storage.objects for delete to authenticated
 using(bucket_id='used-phone-photos' and ((storage.foldername(name))[1]=(select auth.uid())::text or (select private.is_admin())));

create or replace function public.touch_used_phone_listing() returns trigger language plpgsql set search_path='' as $$
begin new.updated_at=now(); return new; end; $$;
drop trigger if exists used_phone_listing_touch on public.used_phone_listings;
create trigger used_phone_listing_touch before update on public.used_phone_listings for each row execute function public.touch_used_phone_listing();

create or replace function public.touch_used_phone_conversation() returns trigger language plpgsql security definer set search_path='' as $
begin update public.used_phone_conversations set last_message_at=new.created_at where id=new.conversation_id; return new; end; $$;
drop trigger if exists used_phone_message_touch on public.used_phone_messages;
create trigger used_phone_message_touch after insert on public.used_phone_messages for each row execute function public.touch_used_phone_conversation();
