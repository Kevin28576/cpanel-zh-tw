#!/usr/local/cpanel/3rdparty/bin/perl
# 由 imunify/apply-zh-tw.sh 呼叫。
# 參數：apply|remove  翻譯檔  官方原檔資料夾  介面資料夾...
# 一律從官方原檔重新產生，全部檢查通過才寫入；任何一處和預期不同就停止，不做任何修改。
use strict;
use warnings;
use utf8;
use JSON::PP    ();
use Digest::SHA qw(sha1_hex);
use File::Basename qw(basename);
binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';

my ( $mode, $tr_file, $pristine, @targets ) = @ARGV;
my $src = "$pristine/nav-root";

sub fail  { print "錯誤：$_[0]。未做任何變更，請把這個訊息回報。\n"; exit 1 }
sub slurp { my ($f) = @_; open my $fh, '<:raw', $f or fail("無法讀取 $f"); local $/; my $d = <$fh>; close $fh; return $d }
sub put {    # 先寫暫存檔再改名，避免使用者讀到寫到一半的檔案；權限比照 $like
    my ( $f, $d, $like ) = @_;
    my @st = stat $like;
    open my $fh, '>:raw', "$f.tmp$$" or die "無法寫入 $f：$!\n";
    print {$fh} $d or die "無法寫入 $f：$!\n";
    close $fh or die "無法寫入 $f：$!\n";
    chmod $st[2] & 07777, "$f.tmp$$";
    chown $st[4], $st[5], "$f.tmp$$";
    rename "$f.tmp$$", $f or die "無法寫入 $f：$!\n";
}
sub one { my ( $what, @f ) = @_; fail( "找到 " . @f . " 個$what（預期 1 個），可能是 Imunify 更新改了寫法" ) if @f != 1; return $f[0] }

my $main  = basename( one( '主程式', grep { !/\.map\z/ } glob("$src/main.*.js") ) );
my $entry = qr{("\@imunify/nav-root"\s*:\s*"nav-root/\Q$main\E)(?:\?v=[\w-]+)?"};
my %map;
for my $t (@targets) {
    fail("$t 的主程式和套件附的版本不同（可能正在更新）") unless -f "$t/nav-root/$main";
    $map{$t} = slurp("$t/importmap.json");
    my $n = () = $map{$t} =~ /$entry/g;
    fail("$t/importmap.json 的格式和預期不同") if $n != 1;
}

my ( $js, $json, $name, $ver );
if ( $mode eq 'apply' ) {
    # 1. 合併翻譯：以官方英文為底，沒翻到或變數對不上的用英文
    my $en = JSON::PP->new->utf8->decode( slurp( one( '英文語言檔', glob("$src/i18n/en.i18n.*.json") ) ) );
    my $zh = JSON::PP->new->utf8->decode( slurp($tr_file) );
    my ( $ok, $miss ) = ( 0, 0 );
    my $sig = sub {
        my %v = map { $_ => 1 } $_[0] =~ /(?<![A-Za-z0-9_])\{(\w+)(?=\s*[,}])/g;
        my $pipes = () = $_[0] =~ /\|/g;
        return join( ',', sort keys %v ) . "#$pipes";
    };
    my $merge;
    $merge = sub {
        my ( $e, $z ) = @_;
        return { map { $_ => $merge->( $e->{$_}, ref $z eq 'HASH' ? $z->{$_} : undef ) } keys %$e } if ref $e eq 'HASH';
        if ( !ref $e && defined $z && !ref $z && $sig->($e) eq $sig->($z) ) { $ok++; return $z }
        $miss++;
        return $e;
    };
    $json = JSON::PP->new->utf8->canonical->encode( $merge->( $en, $zh ) );
    fail("翻譯檔對得上的字串太少（$ok 條）") if $ok < $miss;
    $name = 'zh-tw.i18n.' . substr( sha1_hex($json), 0, 16 ) . '.json';

    # 2. 修改主程式：語言檔路徑、日期語系、語言對應、語言選單
    $js = slurp("$src/$main");
    my $chunk = slurp( one( '簡體日期語系檔', glob("$src/node_modules_dayjs_locale_zh-cn_js.*.js") ) );
    my ($dayjs) = $chunk =~ /\}\(\w+\((\d+)\)\)\}\}\]\)/ or fail('日期語系檔的寫法和預期不同');
    my $u = sub { my $s = JSON::PP->new->ascii->allow_nonref->encode( $_[0] ); return $s };
    my $w = sub { my ( $k, $l ) = @_; return "$k:[" . join( ',', map { $u->($_) } @$l ) . ']' };
    my @d = qw(日 一 二 三 四 五 六);
    my $loc = join ',', 'name:"zh-tw"',
      $w->( 'weekdays', [ map {"星期$_"} @d ] ), $w->( 'weekdaysShort', [ map {"週$_"} @d ] ), $w->( 'weekdaysMin', \@d ),
      $w->( 'months', [ map {"${_}月"} qw(一 二 三 四 五 六 七 八 九 十 十一 十二) ] ), $w->( 'monthsShort', [ map {"${_}月"} 1 .. 12 ] ),
      'ordinal:(t,e)=>t+("W"===e?' . $u->('週') . ':' . $u->('日') . ')',
      'formats:{LT:"HH:mm",LTS:"HH:mm:ss",L:"YYYY/MM/DD",l:"YYYY/M/D",'
      . join( ',', map { "$_->[0]:" . $u->( $_->[1] ) }
          [ LL => 'YYYY年M月D日' ], [ LLL => 'YYYY年M月D日 HH:mm' ], [ LLLL => 'YYYY年M月D日dddd HH:mm' ],
          [ ll => 'YYYY年M月D日' ], [ lll => 'YYYY年M月D日 HH:mm' ], [ llll => 'YYYY年M月D日dddd HH:mm' ] ) . '}',
      'relativeTime:{' . join( ',', map { "$_->[0]:" . $u->( $_->[1] ) }
          [ future => '%s後' ], [ past => '%s前' ], [ s => '幾秒' ], [ m => '1 分鐘' ], [ mm => '%d 分鐘' ],
          [ h => '1 小時' ], [ hh => '%d 小時' ], [ d => '1 天' ], [ dd => '%d 天' ],
          [ M => '1 個月' ], [ MM => '%d 個月' ], [ y => '1 年' ], [ yy => '%d 年' ] ) . '}',
      'meridiem:(t,e)=>{const i=100*t+e;return i<600?' . $u->('凌晨') . ':i<900?' . $u->('早上') . ':i<1100?' . $u->('上午')
      . ':i<1300?' . $u->('中午') . ':i<1800?' . $u->('下午') . ':' . $u->('晚上') . '}';

    my $step = sub { my ( $what, $n ) = @_; $n ||= 0; fail("主程式的「$what」和預期不同（找到 $n 處）") if $n != 1 };
    $step->( '語言檔路徑', scalar( $js =~ s{("zh-cn":"i18n/zh-cn\.i18n\.\w+\.json")}{$1,"zh-tw":"i18n/$name"}g ) );
    $step->( '日期語系', scalar( $js =~ s{("zh-cn":\(\)=>(\w+)\.e\("node_modules_dayjs_locale_zh-cn_js"\)\.then\(\2\.t\.bind\(\2,\d+,23\)\))}
        {$1,"zh-tw":()=>$2.e("node_modules_dayjs_locale_zh-cn_js").then(()=>{$2($dayjs).locale({$loc},null,!0)})}g ) );
    $step->( '語言對應', scalar( $js =~ s{\bzh_tw:"zh-cn"}{zh_tw:"zh-tw"}g ) );
    $step->( '語言選單', scalar( $js =~ s{(\{code:"zh-cn",dayjs:"zh-cn",name:"[^"]*"\})}{ "$1,{code:\"zh-tw\",dayjs:\"zh-tw\",name:" . $u->('繁體中文') . '}' }ge ) );
    $ver = 'zhtw-' . substr( sha1_hex($js), 0, 10 );
    print "翻譯 $ok 條，未翻譯而顯示英文 $miss 條。\n";
}
else {
    $js = slurp("$src/$main");
}

# 3. 寫入：先放語言檔，再換主程式，最後改 importmap（加上 ?v= 讓瀏覽器不用舊快取）
my $changed = 0;
for my $t (@targets) {
    my $m = $map{$t};
    my $v = $ver ? "?v=$ver" : '';
    $m =~ s/$entry/$1$v"/;
    my $lang_ok = $name ? -f "$t/nav-root/i18n/$name" && slurp("$t/nav-root/i18n/$name") eq $json : 1;
    my @old = grep { !$name || basename($_) ne $name } glob("$t/nav-root/i18n/zh-tw.i18n.*.json");
    if ( $lang_ok && !@old && $m eq $map{$t} && slurp("$t/nav-root/$main") eq $js ) {
        print "已是最新，略過：$t\n";
        next;
    }
    my ($like) = glob("$t/nav-root/i18n/en.i18n.*.json");
    put( "$t/nav-root/i18n/$name", $json, $like ) if $name && !$lang_ok;
    put( "$t/nav-root/$main", $js, "$t/nav-root/$main" );
    put( "$t/importmap.json", $m, "$t/importmap.json" );
    unlink @old;
    $changed++;
    print( ( $name ? '已套用繁體中文：' : '已還原：' ), "$t\n" );
}
print "完成，更新 $changed 個資料夾。", ( $changed ? '重新整理頁面即可看到。' : '' ), "\n";
