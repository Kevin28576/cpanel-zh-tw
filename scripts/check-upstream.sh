#!/bin/bash
# 檢查 cPanel 官方有沒有新增或修改字串、修補腳本是否失敗；有變更就在 GitHub 開 PR。
# cPanel 更新後由 scripts/postupcp-hook.sh 自動執行，也可以手動執行。
# 用法（root）：
#   bash check-upstream.sh             檢查，有變更就開 PR（需要先設定 GitHub 權杖，見 README）
#   bash check-upstream.sh --dry-run   只檢查並顯示報告，不開 PR
# 選用參數：--patch-status 檔案（由掛勾傳入修補腳本的執行結果）
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
CONF="${CPANEL_ZH_TW_CONF:-/root/.config/cpanel-zh-tw/github.env}"
REPORT_DIR=/var/log/cpanel-zh-tw-reports
PERL=/usr/local/cpanel/3rdparty/bin/perl
[ -x "$PERL" ] || PERL=perl
GIT=git
command -v git >/dev/null 2>&1 || GIT=/usr/local/cpanel/3rdparty/lib/path-bin/git

DRY=0
STATUS_ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY=1 ;;
    --patch-status) STATUS_ARGS=(--patch-status "$2"); shift ;;
    *) echo "不認得的參數：$1"; exit 1 ;;
  esac
  shift
done

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
chmod 700 "$TMP"

GITHUB_REPO=Kevin28576/cpanel-zh-tw
HAVE_TOKEN=0
if [ -f "$CONF" ]; then
  # shellcheck disable=SC1090
  . "$CONF"
  [ -n "${GITHUB_TOKEN:-}" ] && HAVE_TOKEN=1
fi
URL="https://github.com/$GITHUB_REPO.git"
export GIT_TERMINAL_PROMPT=0
if [ "$HAVE_TOKEN" = 1 ]; then
  # 權杖只放在環境變數與權限 600 的暫存檔，不會出現在指令列或 .git/config
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=http.extraHeader
  GIT_CONFIG_VALUE_0="Authorization: Basic $(printf "x-access-token:%s" "$GITHUB_TOKEN" | base64 -w0)"
  export GIT_CONFIG_VALUE_0
fi

# 以 GitHub 上最新的 main 為比對基準（只讀取 upstream/ 的資料，不執行下載的程式）；連不上就用本機副本
BASE="$REPO"
if "$GIT" clone -q --depth 1 "$URL" "$TMP/repo" 2>/dev/null; then
  BASE="$TMP/repo"
else
  echo "注意：無法連到 $URL，改用本機副本的基準線比對。"
fi

"$PERL" "$REPO/scripts/lib/upstream-scan.pl" --repo "$BASE" --out "$TMP/out" "${STATUS_ARGS[@]}"
read_json() { "$PERL" -CO -MJSON::PP -e 'local $/; my $d=JSON::PP->new->utf8->decode(<STDIN>); print $d->{$ARGV[0]}' "$1" < "$TMP/out/summary.json"; }
CHANGES="$(read_json changes)"
VER="$(read_json version)"

if [ "$CHANGES" = "0" ]; then
  echo "沒有發現官方變更。"
  exit 0
fi

if [ "$DRY" = 1 ]; then
  cat "$TMP/out/report.md"
  exit 0
fi

# 用變更內容產生識別碼：同樣的變更每次都得到同一個（不會重複開 PR），
# 同一個 cPanel 版本裡 Meridian 外掛又更新時會得到新的（會再開一個 PR）
CID="$(cat "$TMP/out/upstream/"* "$TMP/out/report.md" | sha1sum | cut -c1-8)"
ID="$VER-$CID"

mkdir -p "$REPORT_DIR" && chmod 700 "$REPORT_DIR"
cp "$TMP/out/report.md" "$REPORT_DIR/$ID.md"

if [ "$HAVE_TOKEN" != 1 ]; then
  echo "發現官方變更，但沒有設定 GitHub 權杖（$CONF），不開 PR。報告：$REPORT_DIR/$ID.md"
  exit 0
fi
if [ "$BASE" != "$TMP/repo" ]; then
  echo "發現官方變更，但連不到 GitHub，不開 PR。報告：$REPORT_DIR/$ID.md"
  exit 1
fi
GIT_NAME="${GIT_AUTHOR_NAME:-Kevin28576}"
GIT_EMAIL="${GIT_AUTHOR_EMAIL:-89570292+Kevin28576@users.noreply.github.com}"
BRANCH="upstream/$ID"

if [ -n "$("$GIT" ls-remote --heads "$URL" "$BRANCH")" ]; then
  echo "分支 $BRANCH 已經存在（同樣的變更已經開過 PR），略過。報告：$REPORT_DIR/$ID.md"
  exit 0
fi

cd "$TMP/repo"
"$GIT" checkout -q -b "$BRANCH"
mkdir -p upstream/reports
cp "$TMP/out/upstream/"* upstream/
cp "$TMP/out/report.md" "upstream/reports/$ID.md"
"$GIT" add upstream
"$GIT" -c user.name="$GIT_NAME" -c user.email="$GIT_EMAIL" commit -q -m "$(read_json title)"
"$GIT" push -q origin "$BRANCH"

umask 077
printf 'Authorization: Bearer %s\n' "$GITHUB_TOKEN" > "$TMP/auth.hdr"
"$PERL" -MJSON::PP -e '
  local $/; open my $r, "<", $ARGV[0] or die; my $body = <$r>;
  open my $s, "<", $ARGV[1] or die; my $sum = JSON::PP->new->utf8->decode(<$s>);
  utf8::decode($body); $body = substr($body, 0, 60000);
  print JSON::PP->new->utf8->encode({ title => $sum->{title}, head => $ARGV[2], base => "main", body => $body });
' "$TMP/out/report.md" "$TMP/out/summary.json" "$BRANCH" > "$TMP/pr.json"

curl -sS -o "$TMP/pr-resp.json" -w '%{http_code}' -X POST \
  -H @"$TMP/auth.hdr" -H 'Accept: application/vnd.github+json' -H 'X-GitHub-Api-Version: 2022-11-28' \
  "https://api.github.com/repos/$GITHUB_REPO/pulls" --data-binary @"$TMP/pr.json" > "$TMP/code"

if [ "$(cat "$TMP/code")" = "201" ]; then
  echo "已開 PR：$("$PERL" -CO -MJSON::PP -e 'local $/; print JSON::PP->new->utf8->decode(<STDIN>)->{html_url}' < "$TMP/pr-resp.json")"
else
  echo "分支 $BRANCH 已推送，但開 PR 失敗（HTTP $(cat "$TMP/code")）：$(head -c 300 "$TMP/pr-resp.json")"
  exit 1
fi
