#!/bin/bash
# 為 cPanel Meridian 主題加上繁體中文（zh-TW）
# 用法（root）：在伺服器上取得本倉庫（git clone 或下載 Release 壓縮檔解開）後執行
#   bash cpanel-zh-tw/meridian/apply-zh-tw.sh
# cPanel 更新（upcp）後如果 Meridian 又變回英文，重新執行一次即可。重複執行不會出問題。
set -euo pipefail

SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
MERIDIAN="${MERIDIAN:-/usr/local/cpanel/base/frontend/meridian}"
SHELL_DIR="$MERIDIAN/_assets/meridian-shell"
LOC_SRC="$SRC_DIR/_assets/meridian-shell/locales/zh-TW"
LOC_DST="$SHELL_DIR/locales/zh-TW"

ASSETS="$SHELL_DIR/assets"
KEEP_BAK=3   # 每個檔案只保留最新的幾份備份

[ -d "$ASSETS" ] || { echo "錯誤：找不到 $ASSETS（Meridian 路徑或版本不同），未做任何變更。"; exit 1; }
[ -d "$LOC_SRC" ] || { echo "錯誤：找不到翻譯檔 $LOC_SRC，未做任何變更。"; exit 1; }

# 1. 找出寫有支援語言清單的檔案（舊版是 src.js，新版是 index.js；檔名可能再變，所以用內容找）
LIST_RE='\[`en`,`de`,[^]]*`tr`(,`zh-TW`)?\]'
mapfile -t HITS < <(grep -lE "$LIST_RE" "$ASSETS"/*.js 2>/dev/null || true)
if [ "${#HITS[@]}" -ne 1 ]; then
  echo "錯誤：在 $ASSETS 找到 ${#HITS[@]} 個檔案含有語言清單（預期 1 個），可能是 cPanel 版本更新改了寫法。未做任何變更，請把這個訊息回報。"
  exit 1
fi
JS="${HITS[0]}"
NAME="$(basename "$JS")"

if grep -qE '\[`en`,`de`,[^]]*`zh-TW`\]' "$JS"; then
  echo "$NAME 的語言清單已包含 zh-TW，略過修改。"
else
  n=$(grep -oE "$LIST_RE" "$JS" | wc -l)
  if [ "$n" -ne 1 ]; then
    echo "錯誤：$NAME 的語言清單格式和預期不同（找到 $n 處），可能是 cPanel 版本更新改了寫法。未做任何變更，請把這個訊息回報。"
    exit 1
  fi
  cp -p "$JS" "$JS.bak-$(date +%Y%m%d%H%M%S)"
  perl -0pi -e 's/(\[`en`,`de`,[^\]]*`tr`)\]/$1,`zh-TW`]/' "$JS"
  grep -qE '\[`en`,`de`,[^]]*`zh-TW`\]' "$JS" || { echo "錯誤：修改 $NAME 失敗。"; exit 1; }
  echo "已在 $NAME 的語言清單加入 zh-TW（原檔已備份為 $NAME.bak-*）。"
  # cPanel 每次更新都會換回原檔，備份會一直累積，只留最新的幾份
  ls -1t "$JS".bak-* 2>/dev/null | tail -n +$((KEEP_BAK + 1)) | xargs -r rm -f --
fi

# 2. 複製翻譯檔
mkdir -p "$LOC_DST"
cp -f "$LOC_SRC"/*.js "$LOC_DST"/
OWNER=$(stat -c '%U:%G' "$SHELL_DIR/locales/en")
MODE=$(stat -c '%a' "$SHELL_DIR/locales/en/common.js")
chown -R "$OWNER" "$LOC_DST"
chmod 755 "$LOC_DST"
chmod "$MODE" "$LOC_DST"/*.js
echo "已複製 $(ls "$LOC_DST"/*.js | wc -l) 個翻譯檔到 $LOC_DST"
echo "完成。請在 cPanel 切換到 Meridian 並重新整理（必要時清除瀏覽器快取）。"
