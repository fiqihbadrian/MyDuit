-- ====================================================================
-- MyDuit — "Tabungan Bareng" (shared savings) · skema Supabase
--
-- Cara pakai: Supabase Dashboard → SQL Editor → New query → tempel
-- seluruh isi file ini → Run. Aman dijalankan berulang kali.
--
-- Sebelum itu, di Authentication → Sign In / Providers → aktifkan
-- "Allow anonymous sign-ins".
-- ====================================================================

-- 1. Tabel ------------------------------------------------------------

create table if not exists public.shared_goals (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  target      bigint not null default 0,
  invite_code text not null unique,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.shared_members (
  goal_id   uuid not null references public.shared_goals(id) on delete cascade,
  user_id   uuid not null references auth.users(id) on delete cascade,
  label     text not null default 'Anggota',
  joined_at timestamptz not null default now(),
  primary key (goal_id, user_id)
);

-- Baris kejadian: hanya ditambah, tidak pernah diubah/dihapus.
-- id dibuat di HP (uuid v4) supaya kirim ulang aman (idempoten).
create table if not exists public.shared_entries (
  id         uuid primary key,
  goal_id    uuid not null references public.shared_goals(id) on delete cascade,
  user_id    uuid not null references auth.users(id),
  label      text not null default 'Anggota',
  kind       text not null check (kind in ('deposit', 'withdraw')),
  amount     bigint not null check (amount > 0),
  at         timestamptz not null,
  created_at timestamptz not null default now()
);

create index if not exists shared_entries_goal_at_idx
  on public.shared_entries (goal_id, at desc);
create index if not exists shared_members_user_idx
  on public.shared_members (user_id);

-- 2. Helper: apakah saya anggota target ini? ---------------------------
-- security definer supaya tidak kena RLS shared_members (hindari rekursi).

create or replace function public.shared_is_member(g uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.shared_members m
    where m.goal_id = g and m.user_id = auth.uid()
  );
$$;

grant execute on function public.shared_is_member(uuid) to authenticated;

-- 3. RLS --------------------------------------------------------------

alter table public.shared_goals   enable row level security;
alter table public.shared_members enable row level security;
alter table public.shared_entries enable row level security;

-- goals: anggota bisa baca & ubah nama/target
drop policy if exists "shared_goals_select" on public.shared_goals;
create policy "shared_goals_select" on public.shared_goals
  for select using (public.shared_is_member(id));

drop policy if exists "shared_goals_update" on public.shared_goals;
create policy "shared_goals_update" on public.shared_goals
  for update using (public.shared_is_member(id))
  with check (public.shared_is_member(id));

-- members: anggota bisa lihat semua anggota; hanya bisa ubah barisnya sendiri
drop policy if exists "shared_members_select" on public.shared_members;
create policy "shared_members_select" on public.shared_members
  for select using (public.shared_is_member(goal_id));

drop policy if exists "shared_members_update_self" on public.shared_members;
create policy "shared_members_update_self" on public.shared_members
  for update using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- entries: anggota bisa baca; hanya bisa menambah atas nama sendiri
drop policy if exists "shared_entries_select" on public.shared_entries;
create policy "shared_entries_select" on public.shared_entries
  for select using (public.shared_is_member(goal_id));

drop policy if exists "shared_entries_insert" on public.shared_entries;
create policy "shared_entries_insert" on public.shared_entries
  for insert with check (
    public.shared_is_member(goal_id) and user_id = auth.uid()
  );

-- Sengaja TIDAK ada policy update/delete untuk shared_entries:
-- baris hanya boleh ditambah (append-only), dijaga di level database.

-- 4. RPC: bikin & gabung ----------------------------------------------
-- Ditulis sebagai security definer supaya:
--  - pembuat target otomatis jadi anggota pertama (di luar RLS),
--  - penggabung tidak perlu hak "select semua kode" untuk menemukan target.

create or replace function public.shared_create_goal(
  p_code   text,
  p_name   text,
  p_target bigint,
  p_label  text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id  uuid := gen_random_uuid();
  v_row public.shared_goals;
begin
  if auth.uid() is null then
    raise exception 'BELUM_LOGIN';
  end if;
  if coalesce(trim(p_name), '') = '' then
    raise exception 'NAMA_KOSONG';
  end if;

  insert into public.shared_goals (id, name, target, invite_code)
  values (v_id, trim(p_name), greatest(coalesce(p_target, 0), 0), upper(trim(p_code)))
  returning * into v_row;

  insert into public.shared_members (goal_id, user_id, label)
  values (v_id, auth.uid(), coalesce(nullif(trim(p_label), ''), 'Aku'));

  return to_jsonb(v_row);
end;
$$;

create or replace function public.shared_join_goal(
  p_code  text,
  p_label text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row public.shared_goals;
begin
  if auth.uid() is null then
    raise exception 'BELUM_LOGIN';
  end if;

  select * into v_row
    from public.shared_goals
   where invite_code = upper(trim(p_code));

  if v_row.id is null then
    raise exception 'KODE_TIDAK_DITEMUKAN';
  end if;

  -- Tidak boleh gabung kode sendiri / target yang sudah diikuti.
  if exists (
    select 1 from public.shared_members m
     where m.goal_id = v_row.id
       and m.user_id = auth.uid()
  ) then
    raise exception 'SUDAH_JADI_ANGGOTA';
  end if;

  insert into public.shared_members (goal_id, user_id, label)
  values (v_row.id, auth.uid(), coalesce(nullif(trim(p_label), ''), 'Dia'))
  on conflict (goal_id, user_id)
  do update set label = coalesce(nullif(trim(p_label), ''), public.shared_members.label);

  return to_jsonb(v_row);
end;
$$;

grant execute on function public.shared_create_goal(text, text, bigint, text) to authenticated;
grant execute on function public.shared_join_goal(text, text) to authenticated;

-- 5. Hak akses tabel ---------------------------------------------------
-- (Supabase biasanya sudah memberantas default grant; ditulis eksplisit
--  supaya RLS-lah yang menentukan, bukan tidak adanya grant.)

grant select, insert, update on public.shared_goals   to authenticated;
grant select, insert, update on public.shared_members to authenticated;
grant select, insert         on public.shared_entries to authenticated;

-- 6. Realtime (opsional, untuk nanti) ----------------------------------
-- alter publication supabase_realtime add table public.shared_entries;
