#!/bin/bash
# Imunify 介面套件（imunify-ui*）安裝或更新後，由 cPanel 的 dnf universal-hooks 自動執行，重新套用繁體中文。
# 由 scripts/install-update-hook.sh 建立連結，不需要手動執行。一律回傳 0，不影響套件更新。
DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
{
  echo "== $(date '+%F %T') Imunify 介面套件更新，重新套用繁中修改"
  bash "$DIR/apply-zh-tw.sh" || echo "-- imunify/apply-zh-tw.sh：失敗"
} >>/var/log/cpanel-zh-tw.log 2>&1 </dev/null
exit 0
