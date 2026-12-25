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
DNF_ROOT=/etc/dnf/universal-hooks/multi_pkgs/transaction   # cPanel 內建的 dnf 掛勾
DNF_DIR="$DNF_ROOT/imunify-ui__WILDCARD__"
DNF_LINK="$DNF_DIR/900-cpanel-zh-tw.sh"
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
  if [ -L "$DNF_LINK" ]; then
    rm -f "$DNF_LINK"; rmdir --ignore-fail-on-non-empty "$DNF_DIR"
    echo "已移除 Imunify 更新後自動套用的掛勾。"
  fi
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
# Imunify 的介面套件和 cPanel 分開更新，用 dnf 掛勾在套件更新後立刻重新套用
if [ -d "$DNF_ROOT" ]; then
  chmod 700 "$REPO/imunify/dnf-hook.sh"
  mkdir -p "$DNF_DIR"
  ln -sfn "$REPO/imunify/dnf-hook.sh" "$DNF_LINK"
  echo "已安裝掛勾：Imunify 介面套件更新後會自動重新套用繁體中文。"
else
  echo "找不到 $DNF_ROOT，Imunify 的繁中只會在 cPanel 更新後重新套用。"
fi
echo "執行紀錄會寫在 /var/log/cpanel-zh-tw.log。"
echo "注意：掛勾執行的是這個資料夾裡的腳本，請不要移動或刪除 $REPO。"
