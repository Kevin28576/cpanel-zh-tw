#!/bin/bash
# 為 Imunify360 / ImunifyAV 的 cPanel、WHM 介面加上繁體中文（zh-tw）
# 官方只有簡體中文，而且把繁中（zh_tw）使用者直接導到簡體。這支腳本加上繁中語言檔，並把 zh_tw 指過去。
# 用法（root）：
#   bash cpanel-zh-tw/imunify/apply-zh-tw.sh            套用（重複執行不會出問題）
#   bash cpanel-zh-tw/imunify/apply-zh-tw.sh --remove   還原成官方原檔
# Imunify 更新後會換回官方檔案，重新執行一次即可（install-update-hook.sh 會設定成自動執行）。
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CPANEL="${CPANEL_ROOT:-/usr/local/cpanel}"
PERL=/usr/local/cpanel/3rdparty/bin/perl
[ -x "$PERL" ] || PERL=perl

PRISTINE="$CPANEL/whostmgr/docroot/cgi/imunify/brought_by_package_manager"   # 套件附的官方原檔，只讀取
if [ ! -d "$PRISTINE/nav-root" ]; then
  echo "沒有安裝 Imunify360 / ImunifyAV，略過。"
  exit 0
fi

TARGETS=()
for d in "$CPANEL/whostmgr/docroot/cgi/imunify/assets/static" "$CPANEL"/base/frontend/*/imunify/assets/static; do
  [ -d "$d/nav-root" ] && TARGETS+=("$d")
done
[ "${#TARGETS[@]}" -gt 0 ] || { echo "錯誤：找不到 Imunify 的介面資料夾，未做任何變更。"; exit 1; }

MODE=apply
[ "${1:-}" = "--remove" ] && MODE=remove
exec "$PERL" "$SRC_DIR/lib/patch-ui.pl" "$MODE" "$SRC_DIR/zh-tw.json" "$PRISTINE" "${TARGETS[@]}"
