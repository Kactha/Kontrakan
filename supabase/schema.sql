-- =====================================================================
-- Sahlu Kontrakan - Supabase PostgreSQL, Auth, RLS & Storage Schema
-- Jalankan script ini di Supabase Dashboard -> SQL Editor -> New Query
-- Mengikuti best practices keamanan Supabase 2025/2026:
--   • Tidak memakai auth.role() (deprecated) — memakai klausa TO
--   • Membungkus (select auth.uid()) untuk performa & caching RLS
--   • GRANT eksplisit untuk eksposur Data API
--   • Proteksi anti-eskalasi role pada public.profiles
--   • UPDATE policy selalu memakai USING dan WITH CHECK
-- =====================================================================

-- 1. Tabel Profil Pengguna (Pembeli & Pemilik)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  name text not null,
  phone text default '',
  role text not null check (role in ('buyer', 'owner')),
  property_summary text,
  avatar_url text,
  city_area text default 'Bandung (ITB, Unpad, Dago)',
  address text default '',
  auto_approve_survey boolean default false,
  notify_survey boolean default true,
  notify_chat boolean default true,
  default_pin text default 'PIN-8821',
  survey_hours text default '08:00 - 20:00 WIB',
  updated_at timestamptz default now()
);

-- Mencegah pengguna mengubah kolom role miliknya sendiri (anti privilege escalation)
create or replace function public.prevent_profile_role_change()
returns trigger
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if new.role is distinct from old.role then
    raise exception 'Perubahan role akun tidak diizinkan.';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_profile_role_change on public.profiles;
create trigger trg_prevent_profile_role_change
  before update on public.profiles
  for each row
  execute function public.prevent_profile_role_change();

-- 2. Tabel Unit Kontrakan
create table if not exists public.kontrakan (
  id text primary key,
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null,
  owner_name text not null,
  owner_phone text not null,
  city_area text not null default 'Bandung (ITB, Unpad, Dago)',
  address text not null,
  gang_name text not null,
  distance_to_campus text not null default '',
  monthly_price integer not null check (monthly_price >= 0),
  estimated_electricity integer default 120000,
  water_fee integer default 35000,
  rt_trash_fee integer default 25000,
  deposit_fee integer default 200000,
  status text not null default 'tersedia' check (status in ('tersedia', 'sedangDisurvei', 'penuh')),
  status_note text not null default 'Tersedia Siap Huni',
  petak_type text not null default 'tigaSekat',
  electricity_watt integer default 1300,
  water_source text default 'Air Bersih Lancar 24 Jam',
  is_motor_accessible boolean default true,
  is_car_accessible boolean default false,
  is_flood_free boolean default true,
  can_monthly boolean default true,
  can_split_bill boolean default true,
  is_oper_kontrak boolean default false,
  rating numeric(3,1) default 5.0,
  review_count integer default 0,
  image_urls jsonb not null default '[]'::jsonb,
  facilities jsonb not null default '[]'::jsonb,
  description text default '',
  latitude double precision not null,
  longitude double precision not null,
  check_in_instruction text default '',
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create index if not exists idx_kontrakan_owner_id on public.kontrakan(owner_id);
create index if not exists idx_kontrakan_city_area on public.kontrakan(city_area);

-- 3. Tabel Pesan Chat (Pembeli <-> Pemilik)
create table if not exists public.chat_messages (
  id text primary key,
  conversation_id text not null,
  kontrakan_id text not null,
  kontrakan_title text not null,
  buyer_id text not null,
  buyer_name text not null,
  buyer_phone text default '',
  owner_id text not null,
  owner_name text not null,
  owner_phone text default '',
  sender_id text not null,
  sender_name text not null,
  sender_role text not null check (sender_role in ('buyer', 'owner')),
  message text not null,
  is_read boolean default false,
  created_at timestamptz default now()
);

create index if not exists idx_chat_conversation on public.chat_messages(conversation_id, created_at);
create index if not exists idx_chat_buyer_id on public.chat_messages(buyer_id);
create index if not exists idx_chat_owner_id on public.chat_messages(owner_id);

-- 4. Eksposur Eksplisit ke Data API (REST / PostgREST)
grant usage on schema public to anon, authenticated;

grant select, insert, update on public.profiles to authenticated;
grant select on public.kontrakan to anon, authenticated;
grant insert, update, delete on public.kontrakan to authenticated;
grant select, insert, update on public.chat_messages to authenticated;

-- 5. Aktifkan Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.kontrakan enable row level security;
alter table public.chat_messages enable row level security;

-- Policy Profiles (hanya pemilik akun yang boleh baca/tulis profil sendiri)
drop policy if exists "Profiles readable by everyone" on public.profiles;
drop policy if exists "Users can read own profile" on public.profiles;
create policy "Users can read own profile"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

drop policy if exists "Users can insert own profile" on public.profiles;
create policy "Users can insert own profile"
  on public.profiles for insert
  to authenticated
  with check ((select auth.uid()) = id);

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Policy Kontrakan (publik boleh baca; hanya pemilik unit dengan role 'owner' yang boleh ubah)
drop policy if exists "Kontrakan readable by everyone" on public.kontrakan;
create policy "Kontrakan readable by everyone"
  on public.kontrakan for select
  to anon, authenticated
  using (true);

drop policy if exists "Authenticated owners can insert kontrakan" on public.kontrakan;
drop policy if exists "Owners can insert own kontrakan" on public.kontrakan;
create policy "Owners can insert own kontrakan"
  on public.kontrakan for insert
  to authenticated
  with check (
    (select auth.uid()) = owner_id
    and exists (
      select 1 from public.profiles p
      where p.id = (select auth.uid()) and p.role = 'owner'
    )
  );

drop policy if exists "Authenticated owners can update kontrakan" on public.kontrakan;
drop policy if exists "Owners can update own kontrakan" on public.kontrakan;
create policy "Owners can update own kontrakan"
  on public.kontrakan for update
  to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

drop policy if exists "Authenticated owners can delete kontrakan" on public.kontrakan;
drop policy if exists "Owners can delete own kontrakan" on public.kontrakan;
create policy "Owners can delete own kontrakan"
  on public.kontrakan for delete
  to authenticated
  using ((select auth.uid()) = owner_id);

-- Policy Chat Messages (hanya partisipan percakapan yang boleh baca/kirim/update)
drop policy if exists "Authenticated users can read chat" on public.chat_messages;
drop policy if exists "Participants can read chat" on public.chat_messages;
create policy "Participants can read chat"
  on public.chat_messages for select
  to authenticated
  using (
    buyer_id = (select auth.uid())::text
    or owner_id = (select auth.uid())::text
  );

drop policy if exists "Authenticated users can send chat" on public.chat_messages;
drop policy if exists "Participants can send chat" on public.chat_messages;
create policy "Participants can send chat"
  on public.chat_messages for insert
  to authenticated
  with check (
    sender_id = (select auth.uid())::text
    and (
      buyer_id = (select auth.uid())::text
      or owner_id = (select auth.uid())::text
    )
  );

drop policy if exists "Authenticated users can mark chat read" on public.chat_messages;
drop policy if exists "Participants can mark chat read" on public.chat_messages;
create policy "Participants can mark chat read"
  on public.chat_messages for update
  to authenticated
  using (
    buyer_id = (select auth.uid())::text
    or owner_id = (select auth.uid())::text
  )
  with check (
    buyer_id = (select auth.uid())::text
    or owner_id = (select auth.uid())::text
  );

-- 6. Storage Bucket untuk Upload Gambar Kontrakan & Avatar Pemilik
-- Upsert membutuhkan policy INSERT + SELECT + UPDATE
insert into storage.buckets (id, name, public)
values ('kontrakan-images', 'kontrakan-images', true)
on conflict (id) do nothing;

drop policy if exists "Public read kontrakan images" on storage.objects;
create policy "Public read kontrakan images"
  on storage.objects for select
  to anon, authenticated
  using (bucket_id = 'kontrakan-images');

drop policy if exists "Authenticated upload kontrakan images" on storage.objects;
drop policy if exists "Users upload own kontrakan images" on storage.objects;
create policy "Users upload own kontrakan images"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'kontrakan-images'
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );

drop policy if exists "Authenticated update kontrakan images" on storage.objects;
drop policy if exists "Users update own kontrakan images" on storage.objects;
create policy "Users update own kontrakan images"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'kontrakan-images'
    and (storage.foldername(name))[2] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'kontrakan-images'
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );

drop policy if exists "Authenticated delete kontrakan images" on storage.objects;
drop policy if exists "Users delete own kontrakan images" on storage.objects;
create policy "Users delete own kontrakan images"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'kontrakan-images'
    and (storage.foldername(name))[2] = (select auth.uid())::text
  );
