#!/bin/bash
# 修正 v138.0.18-1 的 whm/zh_tw.xml 造成的問題：英文語系（en.yaml、queue/pending.yaml）被寫入中文，
# 選英文的使用者看到中文。重新上傳 XML 無法修正（匯入不會用空白值覆蓋已有的值），所以直接還原這兩個檔案：
# 官方原本的值除了 __legacy_ERROR 以外都是空白（代表顯示英文原文），這裡把值清回空白，然後重建英文語系資料庫。
# 用法（root）：bash repair-en-locale.sh
# 修改前會備份原檔（*.bak-日期時間），失敗會自動還原；英文語系已經正常就不會做任何事。
set -euo pipefail

[ "$(id -u)" -eq 0 ] || { echo "錯誤：請用 root 執行。"; exit 1; }
DIR="${WHM_LOCALE_DIR:-/usr/local/cpanel/locale}"
PERL="${PERL_BIN:-/usr/local/cpanel/3rdparty/bin/perl}"
BUILD=/usr/local/cpanel/bin/build_locale_databases
[ -x "$PERL" ] && [ -x "$BUILD" ] || { echo "錯誤：找不到 cPanel 的 perl 或 build_locale_databases，未做任何變更。"; exit 1; }

STAMP="$(date +%Y%m%d%H%M%S)"
CHANGED=0
for f in "$DIR/en.yaml" "$DIR/queue/pending.yaml"; do
  [ -f "$f" ] || { echo "略過：找不到 $f"; continue; }
  n=$("$PERL" -MYAML::Syck -e '$h=YAML::Syck::LoadFile($ARGV[0]); print scalar grep { defined && /[\xe3-\xe9][\x80-\xbf]{2}/ } values %$h' "$f")
  if [ "$n" = "0" ]; then
    echo "$f：沒有中文，略過。"
    continue
  fi
  cp -p "$f" "$f.bak-$STAMP"
  if ! "$PERL" -MYAML::Syck -e '
      my ($f) = @ARGV;
      $YAML::Syck::ImplicitUnicode = 1;    # 以 UTF-8 原樣寫出，不要變成 \xE2 這類跳脫
      my $h = YAML::Syck::LoadFile($f);
      $h->{$_} = "" for keys %$h;
      $h->{"__legacy_ERROR"} = "[output,cpanel_error,begin][_*][output,cpanel_error,end]" if exists $h->{"__legacy_ERROR"};
      YAML::Syck::DumpFile("$f.tmp", $h);
      $YAML::Syck::ImplicitUnicode = 0;    # 用原始位元組比對每一個鍵
      my ($o, $n) = (YAML::Syck::LoadFile($f), YAML::Syck::LoadFile("$f.tmp"));
      die "鍵不一致\n" if keys(%$o) != keys(%$n) || grep { !exists $n->{$_} } keys %$o;
      die "仍有中文\n" if grep { /[\xe3-\xe9][\x80-\xbf]{2}/ } values %$n;
      rename "$f.tmp", $f or die "$!\n";
    ' "$f"; then
    cp -p "$f.bak-$STAMP" "$f"; rm -f "$f.tmp"
    echo "錯誤：處理 $f 失敗，已還原原檔。"; exit 1
  fi
  chmod --reference="$f.bak-$STAMP" "$f"; chown --reference="$f.bak-$STAMP" "$f"
  echo "已還原 $f（清除 $n 條中文，原檔備份：$f.bak-$STAMP）"
  CHANGED=1
done

if [ "$CHANGED" = 1 ]; then
  echo "正在重建英文語系資料庫…"
  "$BUILD" --locale=en --force --quiet
  echo "完成。請用 https://你的主機:2083/?locale=en 確認登入頁是英文（必要時清除瀏覽器快取）。"
else
  echo "英文語系正常，沒有做任何變更。"
fi
