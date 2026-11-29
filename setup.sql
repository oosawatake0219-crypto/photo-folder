-- ふたりの写真フォルダ：Supabase の初期設定
-- Supabase の「SQL Editor」にこのファイルの中身を全部貼り付けて「Run」を押してください（1回だけ）。

-- 1) 写真の情報（メモ・フォルダ名など）を入れる表
create table if not exists public.photos (
  id uuid primary key default gen_random_uuid(),
  path text not null,
  thumb_path text,
  caption text not null default '',
  folder text not null default '',
  added_by uuid default auth.uid(),
  added_name text,
  updated_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2) ログインした人（＝ふたり）だけが見る・追加・編集・削除できるようにする
grant select, insert, update, delete on public.photos to authenticated;
alter table public.photos enable row level security;
drop policy if exists "members can do everything" on public.photos;
create policy "members can do everything" on public.photos
  for all to authenticated using (true) with check (true);

-- 3) 写真ファイルの置き場所（非公開）
insert into storage.buckets (id, name, public)
values ('photos', 'photos', false)
on conflict (id) do nothing;

drop policy if exists "members read photos" on storage.objects;
drop policy if exists "members add photos" on storage.objects;
drop policy if exists "members change photos" on storage.objects;
drop policy if exists "members delete photos" on storage.objects;
create policy "members read photos" on storage.objects for select to authenticated using (bucket_id = 'photos');
create policy "members add photos" on storage.objects for insert to authenticated with check (bucket_id = 'photos');
create policy "members change photos" on storage.objects for update to authenticated using (bucket_id = 'photos');
create policy "members delete photos" on storage.objects for delete to authenticated using (bucket_id = 'photos');

-- 4) 相手が保存したら、自分の画面にもすぐ反映されるようにする
do $$
begin
  alter publication supabase_realtime add table public.photos;
exception when duplicate_object then null;
end $$;
