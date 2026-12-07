#!/bin/bash
# 讓 Jupiter 的「試用 Meridian」彈窗把繁體中文（zh_tw）當成已支援的語言，
# 不再顯示「您的語言尚未支援，Meridian 會以英文顯示」。
# 前提：已經執行過 meridian/apply-zh-tw.sh（Meridian 真的有繁中翻譯）。
# 用法（root）：bash apply-meridian-promo.sh
# cPanel 更新後若提示又出現，重新執行一次即可；重複執行不會出問題。
set -euo pipefail

F="${PROMO_PM:-/usr/local/cpanel/Cpanel/Plugins/Components/cpanel/all/MeridianThemePromo.pm}"
PERL="${PERL_BIN:-/usr/local/cpanel/3rdparty/bin/perl}"
[ -x "$PERL" ] || PERL=perl
[ -f "$F" ] || { echo "錯誤：找不到 $F，未做任何變更。"; exit 1; }

if grep -q '^our @SUPPORTED_LOCALES = qw(.* zh_tw .*);' "$F"; then
  echo "清單已包含 zh_tw，略過。"
  exit 0
fi

n=$(grep -c '^our @SUPPORTED_LOCALES = qw( [a-z_ ]* );$' "$F" || true)
if [ "$n" -ne 1 ]; then
  echo "錯誤：$F 的語言清單寫法和預期不同（找到 $n 處），可能是 cPanel 版本更新改了寫法。未做任何變更，請把這個訊息回報。"
  exit 1
fi

BAK="$F.bak-$(date +%Y%m%d%H%M%S)"
cp -p "$F" "$BAK"
perl -pi -e 's/^(our \@SUPPORTED_LOCALES = qw\( [a-z_ ]*?) \);$/$1 zh_tw );/' "$F"

if ! grep -q '^our @SUPPORTED_LOCALES = qw(.* zh_tw );' "$F" || ! "$PERL" -I/usr/local/cpanel -c "$F" >/dev/null 2>&1; then
  cp -p "$BAK" "$F"
  echo "錯誤：修改或語法檢查失敗，已自動還原原檔。"
  exit 1
fi

echo "已修改 $F（原檔備份：$BAK）："
grep -n '^our @SUPPORTED_LOCALES' "$F"
echo "正在重新啟動 cpsrvd 讓變更生效（可能需要一兩分鐘）…"
/scripts/restartsrv_cpsrvd && echo "cpsrvd 已重新啟動。" || echo "注意：cpsrvd 重新啟動失敗，請手動執行 /scripts/restartsrv_cpsrvd。"
echo "完成。請重新整理 cPanel（Jupiter）首頁，再打開「試用 Meridian」確認。"
