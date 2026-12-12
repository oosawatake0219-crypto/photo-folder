-- ふたりの写真フォルダ：1枚の写真を複数のアルバムに入れられるようにする（2026-12）
-- Supabase の「SQL Editor」に全部貼り付けて「Run」。何回実行しても結果は同じです。
-- 写真・メモ・今のアルバム分けはそのまま残ります（今入っているアルバムは新しい表にも写します）。

-- 1) 「どの写真がどのアルバムに入っているか」の表
create table if not exists public.album_photos (
  album_id uuid not null references public.albums(id) on delete cascade,
  photo_id uuid not null references public.photos(id) on delete cascade,
  added_name text,
  created_at timestamptz not null default now(),
  primary key (album_id, photo_id)
);
create index if not exists album_photos_photo_idx on public.album_photos(photo_id);
grant select, insert, update, delete on public.album_photos to authenticated;
alter table public.album_photos enable row level security;
drop policy if exists "members can do everything" on public.album_photos;
create policy "members can do everything" on public.album_photos
  for all to authenticated using (true) with check (true);

-- 2) 今のアルバム分けを新しい表に写す
insert into public.album_photos (album_id, photo_id, created_at)
select album_id, id, created_at from public.photos where album_id is not null
on conflict do nothing;

-- 3) 相手が入れたら、自分の画面にもすぐ反映されるようにする
do $$
begin
  alter publication supabase_realtime add table public.album_photos;
exception when duplicate_object then null;
end $$;

-- 元に戻すとき（アプリを前の版に戻したあと）： drop table public.album_photos;
