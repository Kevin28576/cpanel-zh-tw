#!/bin/bash
# 註冊 cPanel 掛勾：每次 cPanel 更新（upcp）完成後，自動執行 scripts/postupcp-hook.sh：
# 重新套用繁中修改，並用 check-upstream.sh 檢查官方變更（有設定 GitHub 權杖就自動開 PR）。
# 使用 cPanel 官方的 Standardized Hooks（System::upcp，post 階段），不會修改 /usr/local/cpanel/scripts/postupcp。
# 用法（root）：
#   bash install-update-hook.sh            安裝（重複執行不會出問題）
#   bash install-update-hook.sh --remove   移除
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "錯誤：請用 root 執行。"; exit 1; }

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
HOOK="$REPO/scripts/postupcp-hook.sh"
MH=/usr/local/cpanel/bin/manage_hooks
ARGS=(--manual --category System --event upcp --stage post)

[ -x "$MH" ] || { echo "錯誤：找不到 $MH，未做任何變更。"; exit 1; }
[ -f "$HOOK" ] || { echo "錯誤：找不到 $HOOK，未做任何變更。"; exit 1; }

# 先把輸出存起來再比對：直接接 grep -q 會讓 manage_hooks 收到 SIGPIPE，在 pipefail 下被誤判成失敗
installed() {
  local out
  out="$("$MH" list 2>/dev/null || true)$(cat /var/cpanel/hooks.yaml 2>/dev/null || true)"
  grep -qF "$HOOK" <<<"$out"
}

if [ "${1:-}" = "--remove" ]; then
  if installed; then
    "$MH" delete script "$HOOK" "${ARGS[@]}"
    echo "已移除更新後自動套用的掛勾。"
  else
    echo "沒有安裝掛勾，略過。"
  fi
  exit 0
fi

chmod 700 "$HOOK"
if installed; then
  echo "掛勾已經安裝，略過。"
else
  "$MH" add script "$HOOK" "${ARGS[@]}"
  installed || { echo "錯誤：註冊掛勾失敗，請執行 $MH list 檢查。"; exit 1; }
  echo "已安裝掛勾：每次 cPanel 更新完成後會自動執行 $HOOK"
fi
echo "執行紀錄會寫在 /var/log/cpanel-zh-tw.log。"
echo "注意：掛勾執行的是這個資料夾裡的腳本，請不要移動或刪除 $REPO。"
