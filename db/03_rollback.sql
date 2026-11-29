-- 元に戻す手順（アルバム・お気に入り機能を外して、改修前の状態に戻す）
-- 先に GitHub で main を改修前のコミットに戻してから実行してください。
-- 写真・メモ・フォルダ名（photos.folder）はそのまま残るので、旧画面でそのまま使えます。
-- ※ 移行後に作った「写真ゼロのアルバム」「表紙の設定」「お気に入り」は消えます。
drop trigger if exists photos_sync_album on public.photos;
drop function if exists public.photos_sync_album();
drop trigger if exists albums_sync_name on public.albums;
drop function if exists public.albums_sync_name();
drop function if exists public.photo_storage_usage();
drop table if exists public.favorites;
alter table public.photos drop column if exists album_id;
drop table if exists public.albums;
-- 控え（photos_backup_20261129）は残します。不要になったら次の1行で削除できます。
-- drop table public.photos_backup_20261129;

-- 【写真の表そのものが壊れた場合だけ】控えから中身を戻す（最終手段。控え作成後に追加・編集した分は失われます）
-- begin;
-- delete from public.photos;
-- insert into public.photos (id, path, thumb_path, caption, folder, added_by, added_name, updated_name, created_at, updated_at)
--   select id, path, thumb_path, caption, folder, added_by, added_name, updated_name, created_at, updated_at from public.photos_backup_20261129;
-- commit;
