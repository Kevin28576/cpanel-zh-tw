#!/bin/bash
# cPanel 更新（upcp）完成後自動執行：
#   1. 重新套用 Meridian 繁中、語言選單名稱、「試用 Meridian」彈窗、Imunify360 繁中四項修改
#   2. 執行 check-upstream.sh：官方有新增／修改字串，或上面的腳本因為官方改了寫法而失敗，就在 GitHub 開 PR
# 由 scripts/install-update-hook.sh 註冊成 cPanel 的 System::upcp（post）掛勾，不需要手動執行。
# 結果寫在 /var/log/cpanel-zh-tw.log。不論成功或失敗都回傳 0，不會影響 cPanel 更新本身。

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
LOG=/var/log/cpanel-zh-tw.log
STATUS="$(mktemp)"
trap 'rm -f "$STATUS"' EXIT

[ -t 0 ] || cat >/dev/null 2>&1 || true   # cPanel 會從 stdin 傳入掛勾資料，這裡用不到

{
  echo "== $(date '+%F %T') cPanel 更新完成（$(cat /usr/local/cpanel/version 2>/dev/null)），重新套用繁中修改"
  for s in meridian/apply-zh-tw.sh scripts/apply-locale-names.sh scripts/apply-meridian-promo.sh imunify/apply-zh-tw.sh; do
    echo "-- $s"
    out="$(bash "$REPO/$s" 2>&1)"; rc=$?
    echo "$out"
    if [ $rc -eq 0 ]; then
      printf '%s\tok\t\n' "$s" >> "$STATUS"
    else
      echo "-- $s：失敗（代碼 $rc）"
      printf '%s\tfail\t%s\n' "$s" "$(echo "$out" | tail -1)" >> "$STATUS"
    fi
  done
  echo "-- 檢查官方變更"
  bash "$REPO/scripts/check-upstream.sh" --patch-status "$STATUS" || echo "-- 檢查官方變更：失敗"
} >>"$LOG" 2>&1

exit 0
