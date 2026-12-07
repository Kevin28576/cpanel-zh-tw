#!/bin/bash
# 把 cPanel 語言選單上的中文名稱改成：
#   zh_tw → 繁體中文（臺灣）
#   zh    → 简体中文
#   zh_cn → 简体中文（中国）
# 用法（root）：bash apply-locale-names.sh
# cPanel 更新後名稱若變回「中文（台湾）」，重新執行一次即可；重複執行不會出問題。
set -euo pipefail

F="${NATIVE_PM:-/usr/local/cpanel/Cpanel/CPAN/Locales/DB/Native.pm}"
PERL="${PERL_BIN:-/usr/local/cpanel/3rdparty/bin/perl}"
[ -x "$PERL" ] || PERL=perl
[ -f "$F" ] || { echo "錯誤：找不到 $F，未做任何變更。"; exit 1; }

if grep -q "'zh_tw'  *=> *'繁體中文（臺灣）'" "$F"; then
  echo "名稱已經是新的，略過。"
  exit 0
fi

for pat in "'zh'  *=> *'中文'," "'zh_cn'  *=> *'中文（中国）'," "'zh_tw'  *=> *'中文（台湾）',"; do
  n=$(grep -c "^ *$pat" "$F" || true)
  if [ "$n" -ne 1 ]; then
    echo "錯誤：$F 的內容和預期不同（$pat 找到 $n 處），可能是 cPanel 版本更新改了寫法。未做任何變更，請把這個訊息回報。"
    exit 1
  fi
done

BAK="$F.bak-$(date +%Y%m%d%H%M%S)"
cp -p "$F" "$BAK"
perl -pi -e "s/^(\s*'zh'\s*=>\s*)'中文',/\$1'简体中文',/; s/^(\s*'zh_cn'\s*=>\s*)'中文（中国）',/\$1'简体中文（中国）',/; s/^(\s*'zh_tw'\s*=>\s*)'中文（台湾）',/\$1'繁體中文（臺灣）',/" "$F"

if ! "$PERL" -I/usr/local/cpanel -c "$F" >/dev/null 2>&1; then
  cp -p "$BAK" "$F"
  echo "錯誤：修改後語法檢查失敗，已自動還原原檔。"
  exit 1
fi

echo "已修改 $F（原檔備份：$BAK）："
grep -n "'zh\(_cn\|_tw\)\?'  *=>" "$F"
echo "正在重新啟動 cpsrvd 讓變更生效（可能需要一兩分鐘）…"
/scripts/restartsrv_cpsrvd && echo "cpsrvd 已重新啟動。" || echo "注意：cpsrvd 重新啟動失敗，請手動執行 /scripts/restartsrv_cpsrvd。"
echo "完成。請重新整理 cPanel 的「變更語言」頁面確認。"
