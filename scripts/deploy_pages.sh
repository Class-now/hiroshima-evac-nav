#!/bin/sh
# アプリ（index.html・css・js・data）だけを Cloudflare Pages の本番 https://hiroshima-evac-nav.pages.dev へ出す。
#   sh scripts/deploy_pages.sh
# 2026-12-12 から公開先は Cloudflare Pages（プロジェクト hiroshima-evac-nav、本番ブランチ main）。
# class-now.github.io/hiroshima-evac-nav/ は gh-pages ブランチの案内ページと応募資料（docs/pitch/out の PDF・動画）だけを出す。
# 認証は手元の wrangler の OAuth ログイン（npx wrangler whoami）。update_river.sh が push の後に呼ぶ。
set -eu
cd "$(dirname "$0")/.."
STAGE="${TMPDIR:-/tmp}/hiroshima-evac-nav-pages"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp index.html "$STAGE/"
cp -r css js data "$STAGE/"
rm -f "$STAGE/data/README.md"
cp scripts/pages_headers "$STAGE/_headers"
SHA="$(git rev-parse HEAD)"
MSG="$(git log -1 --format=%s)"
# リポジトリの中で wrangler を動かすと Workers 用の設定を勝手に作るので、空の作業場所から出す。
RUN="${TMPDIR:-/tmp}/hiroshima-evac-nav-wrangler"
mkdir -p "$RUN"
cd "$RUN"
export WRANGLER_HIDE_BANNER=true
# wrangler 4.173 の pages deploy は ~/.wrangler（設定の無い旧い置き場）を作ってから、そこにログインが無いと言って止まる。
# そこで whoami で OAuth のトークンを更新し、その値を CLOUDFLARE_API_TOKEN で渡す（値はファイルに書かない）。
WCONF="${APPDATA:-$HOME/.config}/xdg.config/.wrangler/config/default.toml"
[ -d "$HOME/.wrangler" ] && [ ! -d "$HOME/.wrangler/config" ] && rm -rf "$HOME/.wrangler"
npx -y wrangler@4 whoami >/dev/null 2>&1 || true
CLOUDFLARE_API_TOKEN="$(sed -n 's/^oauth_token *= *"\(.*\)"/\1/p' "$WCONF")"
export CLOUDFLARE_API_TOKEN
export CLOUDFLARE_ACCOUNT_ID=2a2cd17e54df7e92d0f3fcd804ec1f55
npx -y wrangler@4 pages deploy "$STAGE" \
  --project-name hiroshima-evac-nav --branch main \
  --commit-hash "$SHA" --commit-message "$MSG" --commit-dirty=true
[ -d "$HOME/.wrangler" ] && [ ! -d "$HOME/.wrangler/config" ] && rm -rf "$HOME/.wrangler"
exit 0
