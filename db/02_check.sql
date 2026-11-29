-- 移行の前後に実行して、数字を見比べる確認用（読み取りだけ。何も変更しません）
select '写真の枚数' as 項目, count(*)::text as 値 from public.photos
union all select '控えの枚数', (select count(*) from public.photos_backup_20261129)::text
  where to_regclass('public.photos_backup_20261129') is not null
union all select 'フォルダ名がある写真', count(*)::text from public.photos where btrim(folder) <> ''
union all select '未分類の写真（フォルダ名なし）', count(*)::text from public.photos where btrim(folder) = '';

-- フォルダ名ごとの枚数（移行前）
select btrim(folder) as フォルダ名, count(*) as 枚数 from public.photos group by 1 order by 1;

-- ↓ここから下は移行「後」に実行（移行前はエラーになります）
-- アルバムごとの枚数（上のフォルダ名ごとの枚数と一致すればOK。未分類は空欄の行）
select coalesce(a.name, '（未分類）') as アルバム, count(p.id) as 枚数
from public.photos p left join public.albums a on a.id = p.album_id group by 1 order by 1;
-- フォルダ名とアルバムが食い違う写真（0 行ならOK）
select p.id, p.folder, a.name from public.photos p left join public.albums a on a.id = p.album_id
where btrim(p.folder) <> coalesce(a.name, '');
-- メモ・追加者・追加日が控えと同じか（0 行ならOK）
select p.id from public.photos p join public.photos_backup_20261129 b using (id)
where p.caption is distinct from b.caption or p.added_name is distinct from b.added_name or p.created_at is distinct from b.created_at or p.path is distinct from b.path;
