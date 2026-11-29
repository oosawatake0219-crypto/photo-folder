# ふたりの写真フォルダ

スマホのホーム画面に追加して使う、ふたり用の写真保存アプリ（PWA）。
写真とメモは Supabase に保存。GitHub Pages（main ブランチ）で公開。

- 画面：`index.html`（背景の絵は `assets/`、ホーム画面のアイコンは `icons/`）
- 接続先：`config.js`（Supabase の URL と公開用キー。秘密のキーは入れない）
- データベース：最初の設定は `setup.sql`、アルバム・お気に入りの追加は `db/01_albums_favorites.sql`
  - 移行前後の確認は `db/02_check.sql`、元に戻すときは `db/03_rollback.sql`
- 画面を更新したら `sw.js` の `CACHE` の番号を上げる（スマホが新しい画面に切り替わる）
