-- ふたりの写真フォルダ：アルバム・お気に入り追加（2026-11-29）
-- Supabase の「SQL Editor」に全部貼り付けて「Run」。何回実行しても結果は同じです（重複しません）。
-- 既存の写真・メモ・追加者・日時・旧フォルダ名（photos.folder）は消しません。

-- 0) 念のための控え（初回だけ作成。写真の表をまるごとコピー）
create table if not exists public.photos_backup_20261129 as table public.photos;
revoke all on public.photos_backup_20261129 from anon, authenticated;
alter table public.photos_backup_20261129 enable row level security;

-- 1) アルバムの表（ふたりで共有）
create table if not exists public.albums (
  id uuid primary key default gen_random_uuid(),
  name text not null unique check (char_length(name) between 1 and 40 and name = btrim(name)),
  cover_photo_id uuid references public.photos(id) on delete set null,
  created_by uuid default auth.uid(),
  created_name text,
  created_at timestamptz not null default now()
);
grant select, insert, update, delete on public.albums to authenticated;
alter table public.albums enable row level security;
drop policy if exists "members can do everything" on public.albums;
create policy "members can do everything" on public.albums
  for all to authenticated using (true) with check (true);

-- 2) 写真に「所属アルバム」を追加（空 = 未分類）
alter table public.photos add column if not exists album_id uuid references public.albums(id) on delete set null;
create index if not exists photos_album_id_idx on public.photos(album_id);
create index if not exists photos_created_at_idx on public.photos(created_at desc);

-- 3) 旧フォルダ名 → アルバムへ（前後の空白は無視。空のフォルダ名は未分類のまま）
insert into public.albums (name, created_at)
select btrim(folder), min(created_at) from public.photos
where btrim(folder) <> '' and char_length(btrim(folder)) <= 40
group by btrim(folder)
on conflict (name) do nothing;

update public.photos p set album_id = a.id
from public.albums a
where p.album_id is null and btrim(p.folder) = a.name;

-- 4) アルバムと旧フォルダ名を自動でそろえる（古い画面が残っていても食い違わないように）
create or replace function public.photos_sync_album() returns trigger
language plpgsql set search_path = public as $$
declare f text;
begin
  if (tg_op = 'INSERT' and new.album_id is not null)
     or (tg_op = 'UPDATE' and new.album_id is distinct from old.album_id) then
    -- 新しい画面：アルバムが決まっている → 旧フォルダ名をアルバム名に合わせる（未分類なら空）
    if new.album_id is null then new.folder := ''; return new; end if;
    select name into f from public.albums where id = new.album_id;
    if f is null then new.album_id := null; new.folder := ''; else new.folder := f; end if;
    return new;
  end if;
  if tg_op = 'UPDATE' and new.folder is not distinct from old.folder then return new; end if;
  -- 古い画面：フォルダ名だけが来た → 同じ名前のアルバムに入れる（なければ作る）
  f := btrim(coalesce(new.folder, ''));
  new.folder := f;
  if f = '' or char_length(f) > 40 then new.album_id := null; return new; end if;
  insert into public.albums (name, created_name) values (f, new.updated_name) on conflict (name) do nothing;
  select id into new.album_id from public.albums where name = f;
  return new;
end $$;
drop trigger if exists photos_sync_album on public.photos;
create trigger photos_sync_album before insert or update of album_id, folder on public.photos
  for each row execute function public.photos_sync_album();

-- アルバム名を変えたら、写真側の旧フォルダ名も合わせる
create or replace function public.albums_sync_name() returns trigger
language plpgsql set search_path = public as $$
begin
  if new.name is distinct from old.name then
    update public.photos set folder = new.name where album_id = new.id;
  end if;
  return new;
end $$;
drop trigger if exists albums_sync_name on public.albums;
create trigger albums_sync_name after update of name on public.albums
  for each row execute function public.albums_sync_name();

-- 5) お気に入り（アカウントごと。自分の分しか見えない・変えられない）
create table if not exists public.favorites (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  photo_id uuid not null references public.photos(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, photo_id)
);
revoke all on public.favorites from anon;
grant select, insert, delete on public.favorites to authenticated;
alter table public.favorites enable row level security;
drop policy if exists "own favorites read" on public.favorites;
drop policy if exists "own favorites add" on public.favorites;
drop policy if exists "own favorites remove" on public.favorites;
create policy "own favorites read" on public.favorites for select to authenticated using (user_id = auth.uid());
create policy "own favorites add" on public.favorites for insert to authenticated with check (user_id = auth.uid());
create policy "own favorites remove" on public.favorites for delete to authenticated using (user_id = auth.uid());

-- 6) 保存容量（写真ファイルの合計サイズ）を画面から確認するための関数
create or replace function public.photo_storage_usage() returns bigint
language sql stable security definer set search_path = '' as $$
  select coalesce(sum((metadata->>'size')::bigint), 0)::bigint from storage.objects where bucket_id = 'photos'
$$;
revoke all on function public.photo_storage_usage() from public, anon;
grant execute on function public.photo_storage_usage() to authenticated;

-- 7) 相手の変更をすぐ反映（アルバム・お気に入りも）
do $$ begin alter publication supabase_realtime add table public.albums; exception when duplicate_object then null; end $$;
do $$ begin alter publication supabase_realtime add table public.favorites; exception when duplicate_object then null; end $$;
