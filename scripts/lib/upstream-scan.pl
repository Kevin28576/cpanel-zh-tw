#!/usr/local/cpanel/3rdparty/bin/perl
# 比對 cPanel 目前的英文字串和倉庫裡的基準線（upstream/），找出官方新增、修改、刪除的字串。
# 只讀取系統檔案，結果寫到 --out 指定的資料夾：
#   upstream/            新的基準線（合併 PR 後成為新的比對基準）
#   report.md            變更報告（PR 內文）
#   summary.json         {"version": ..., "changes": 變更數量}
# 由 scripts/check-upstream.sh 呼叫，一般不需要直接執行。
use strict;
use warnings;
use utf8;
use Getopt::Long ();
binmode STDOUT, ':encoding(UTF-8)';
binmode STDERR, ':encoding(UTF-8)';
use JSON::PP     ();
use Digest::SHA  qw(sha1_hex);
use File::Path   qw(make_path);

my %o = (
    meridian_en => $ENV{MERIDIAN_EN}    // '/usr/local/cpanel/base/frontend/meridian/_assets/meridian-shell/locales/en',
    whm_dir     => $ENV{WHM_LOCALE_DIR} // '/usr/local/cpanel/locale',
    imunify_dir => $ENV{IMUNIFY_I18N} // '/usr/local/cpanel/whostmgr/docroot/cgi/imunify/brought_by_package_manager/nav-root/i18n',
    version     => $ENV{CPANEL_VERSION_FILE} // '/usr/local/cpanel/version',
);
Getopt::Long::GetOptions( \%o, 'repo=s', 'out=s', 'patch-status=s' ) or die "參數錯誤\n";
die "需要 --repo 與 --out\n" unless $o{repo} && $o{out};

my $HASHER = JSON::PP->new->canonical->utf8->allow_nonref;
my $PRETTY = JSON::PP->new->canonical->utf8->pretty->indent_length(1);
sub h     { substr( sha1_hex( $_[0] ), 0, 12 ) }
sub slurp { my ($f) = @_; open my $fh, '<:raw', $f or return undef; local $/; my $d = <$fh>; close $fh; return $d }
sub spew  { my ( $f, $d ) = @_; open my $fh, '>:raw', $f or die "無法寫入 $f：$!\n"; print {$fh} $d; close $fh }

my $version = slurp( $o{version} ) // 'unknown';
$version =~ s/\s+//g;

# ---- 目前的 Meridian 英文字串 ----
my ( %cur, %en );
opendir my $dh, $o{meridian_en} or die "找不到 Meridian 英文語系資料夾 $o{meridian_en}\n";
for my $f ( sort grep { /\.js\z/ } readdir $dh ) {
    my $d = eval { JSON::PP->new->utf8->decode( slurp("$o{meridian_en}/$f") ) };
    die "無法解析 $f：$@\n" unless ref $d eq 'HASH';
    for my $k ( keys %$d ) {
        $cur{$f}{$k} = h( $HASHER->encode( $d->{$k} ) );
        $en{$f}{$k}  = $d->{$k};
    }
}
closedir $dh;

# ---- 目前的 WHM / cPanel 字串（語系 XML 的英文鍵）----
my %whm;
{
    require YAML::Syck;
    for my $y ( "$o{whm_dir}/en.yaml", "$o{whm_dir}/queue/pending.yaml" ) {
        next unless -f $y;
        my $d = YAML::Syck::LoadFile($y);
        $whm{ h($_) } = $_ for keys %$d;
    }
}

# ---- 目前的 Imunify360 英文字串（沒有安裝就略過，沿用原本的基準線）----
my ( %im, %im_en );
{
    my @f = glob("$o{imunify_dir}/en.i18n.*.json");
    if ( @f == 1 ) {
        my $walk;
        $walk = sub {
            my ( $d, $p ) = @_;
            for my $k ( keys %$d ) {
                my $path = length $p ? "$p.$k" : $k;
                if ( ref $d->{$k} eq 'HASH' ) { $walk->( $d->{$k}, $path ); next }
                $im{$path}    = h( $HASHER->encode( $d->{$k} ) );
                $im_en{$path} = $d->{$k};
            }
        };
        $walk->( JSON::PP->new->utf8->decode( slurp( $f[0] ) ), '' );
    }
}

# ---- 基準線 ----
my $base_dir  = "$o{repo}/upstream";
my $base_mer  = slurp("$base_dir/meridian-en.json");
my $base_whm  = slurp("$base_dir/whm-keys.txt");
my $base_ver  = slurp("$base_dir/VERSION") // '';
$base_ver =~ s/\s+//g;
my $have_base = defined $base_mer && defined $base_whm;
my $bm = $have_base ? JSON::PP->new->utf8->decode($base_mer) : {};
my %bw = $have_base ? map { $_ => 1 } grep { length } split /\n/, $base_whm : ();

# 匯入 whm/zh_tw.xml 時，cPanel 會把裡面的外掛字串以空白值寫進 en.yaml 與 pending.yaml。
# 這些字串倉庫已經有譯文，不是官方新增的，不列入報告，也不寫進新的基準線。
if ( $have_base && defined( my $xml = slurp("$o{repo}/whm/zh_tw.xml") ) ) {
    my %ent = ( amp => '&', lt => '<', gt => '>', quot => '"', apos => "'" );
    while ( $xml =~ m{<item key="([^"]*)">[^<]+</item>}g ) {
        my $k = $1;
        $k =~ s/&(amp|lt|gt|quot|apos);/$ent{$1}/g;
        my $id = h($k);
        delete $whm{$id} unless $bw{$id};
    }
}

my ( @added, @changed, @removed, @newfiles );
for my $f ( sort keys %cur ) {
    push @newfiles, $f if $have_base && !$bm->{$f};
    for my $k ( sort keys %{ $cur{$f} } ) {
        my $b = $bm->{$f}{$k};
        if    ( !defined $b )           { push @added,   [ $f, $k ] }
        elsif ( $b ne $cur{$f}{$k} )    { push @changed, [ $f, $k ] }
    }
}
for my $f ( sort keys %$bm ) {
    for my $k ( sort keys %{ $bm->{$f} } ) { push @removed, [ $f, $k ] unless exists $cur{$f}{$k} }
}
my $base_im = slurp("$base_dir/imunify-en.json");
my $bi      = defined $base_im ? JSON::PP->new->utf8->decode($base_im) : undef;
my ( @im_added, @im_changed, @im_removed );
if ( $bi && %im ) {
    @im_added   = grep { !defined $bi->{$_} } sort keys %im;
    @im_changed = grep { defined $bi->{$_} && $bi->{$_} ne $im{$_} } sort keys %im;
    @im_removed = grep { !defined $im{$_} } sort keys %$bi;
}
my @whm_added   = sort map { $whm{$_} } grep { !$bw{$_} } keys %whm;
my $whm_removed = grep { !$whm{$_} } keys %bw;

# ---- 修補腳本的執行結果（由掛勾傳入）----
my @patch_fail;
if ( $o{'patch-status'} && open my $ps, '<:raw', $o{'patch-status'} ) {
    while ( my $l = <$ps> ) {
        chomp $l;
        my ( $name, $st, $msg ) = split /\t/, $l, 3;
        push @patch_fail, [ $name, $msg // '' ] if ( $st // '' ) ne 'ok';
    }
}

@added = @changed = @removed = @newfiles = @whm_added = () unless $have_base;
$whm_removed = 0 unless $have_base;
my $changes = @added + @changed + @removed + @whm_added + @im_added + @im_changed + @im_removed + @patch_fail;

# ---- 輸出新的基準線 ----
make_path("$o{out}/upstream");
spew( "$o{out}/upstream/meridian-en.json", $PRETTY->encode( \%cur ) );
spew( "$o{out}/upstream/whm-keys.txt", join( "\n", sort keys %whm ) . "\n" );
if    (%im)             { spew( "$o{out}/upstream/imunify-en.json", $PRETTY->encode( \%im ) ) }
elsif ( defined $base_im ) { spew( "$o{out}/upstream/imunify-en.json", $base_im ) }
spew( "$o{out}/upstream/VERSION", "$version\n" );

# ---- 報告 ----
my $LIMIT = 400;
sub cell {
    my ($v) = @_;
    my $s = ref $v ? JSON::PP->new->canonical->encode($v) : $v;
    utf8::decode($s) unless utf8::is_utf8($s);
    $s =~ s/\|/\\|/g;
    $s =~ s/\r?\n/<br>/g;
    return length($s) > 300 ? substr( $s, 0, 300 ) . '…' : $s;
}
my @r;
push @r, "## cPanel $version 上游變更報告", '';
push @r, $have_base
  ? "和基準線（cPanel $base_ver）比對的結果，由伺服器在 cPanel 更新後自動產生。"
  : '倉庫還沒有基準線，這次只建立基準線。';
push @r, '';
push @r, '| 項目 | 數量 |', '|---|---|';
push @r, "| Meridian 新增字串 | " . @added . " |";
push @r, "| Meridian 英文有修改 | " . @changed . " |";
push @r, "| Meridian 已刪除 | " . @removed . " |";
push @r, "| Meridian 新的語系檔 | " . ( @newfiles ? join( '、', map {"`$_`"} @newfiles ) : 0 ) . " |";
push @r, "| WHM／cPanel 語系新增字串 | " . @whm_added . " |";
push @r, "| WHM／cPanel 語系已刪除 | $whm_removed |";
push @r, "| Imunify360 新增字串 | " . @im_added . " |";
push @r, "| Imunify360 英文有修改 | " . @im_changed . " |";
push @r, "| Imunify360 已刪除 | " . @im_removed . " |";
push @r, "| 修補腳本失敗（官方可能改了寫法） | " . @patch_fail . " |";
push @r, '';

if (@patch_fail) {
    push @r, '### 修補腳本失敗', '', '這些腳本預期的內容和新版不同，已停止且沒有做任何修改，需要更新腳本：', '';
    push @r, "- `$_->[0]`：" . cell( $_->[1] ) for @patch_fail;
    push @r, '';
}
for my $sec ( [ 'Meridian 新增字串', \@added ], [ 'Meridian 英文有修改（需要檢查譯文）', \@changed ] ) {
    my ( $title, $list ) = @$sec;
    next unless @$list;
    push @r, "### $title", '', '| 檔案 | 鍵 | 英文 |', '|---|---|---|';
    my $n = 0;
    for (@$list) {
        last if ++$n > $LIMIT;
        push @r, "| $_->[0] | `$_->[1]` | " . cell( $en{ $_->[0] }{ $_->[1] } ) . ' |';
    }
    push @r, '', '另外還有 ' . ( @$list - $LIMIT ) . ' 條沒有列出。' if @$list > $LIMIT;
    push @r, '';
}
if (@removed) {
    push @r, '### Meridian 已刪除的鍵', '', join( '、', map {"`$_->[0]:$_->[1]`"} @removed[ 0 .. ( $#removed < 99 ? $#removed : 99 ) ] ), '';
}
for my $sec ( [ 'Imunify360 新增字串', \@im_added ], [ 'Imunify360 英文有修改（需要檢查譯文）', \@im_changed ] ) {
    my ( $title, $list ) = @$sec;
    next unless @$list;
    push @r, "### $title", '', '| 鍵 | 英文 |', '|---|---|';
    my $n = 0;
    for (@$list) { last if ++$n > $LIMIT; push @r, '| `' . cell($_) . '` | ' . cell( $im_en{$_} ) . ' |' }
    push @r, '', '另外還有 ' . ( @$list - $LIMIT ) . ' 條沒有列出。' if @$list > $LIMIT;
    push @r, '';
}
if (@im_removed) {
    push @r, '### Imunify360 已刪除的鍵', '', join( '、', map {"`$_`"} @im_removed[ 0 .. ( $#im_removed < 99 ? $#im_removed : 99 ) ] ), '';
}
if (@whm_added) {
    push @r, '### WHM／cPanel 語系新增字串', '', '這些字串可能已有官方繁中翻譯，需要逐條確認：', '';
    my $n = 0;
    for (@whm_added) { last if ++$n > $LIMIT; push @r, '- ' . cell($_) }
    push @r, '', '另外還有 ' . ( @whm_added - $LIMIT ) . ' 條沒有列出。' if @whm_added > $LIMIT;
    push @r, '';
}
push @r, '---', '這個 PR 只更新 `upstream/` 的基準線與報告，翻譯要另外補上，補完後再合併。';
my $report = join( "\n", @r ) . "\n";
utf8::encode($report) if utf8::is_utf8($report);
spew( "$o{out}/report.md", $report );

my $title = "cPanel $version 上游變更：" . join( '、',
    ( @added   ? 'Meridian 新增 ' . @added . ' 條'   : () ),
    ( @changed ? 'Meridian 修改 ' . @changed . ' 條' : () ),
    ( @whm_added ? 'WHM 新增 ' . @whm_added . ' 條'  : () ),
    ( @im_added   ? 'Imunify360 新增 ' . @im_added . ' 條'   : () ),
    ( @im_changed ? 'Imunify360 修改 ' . @im_changed . ' 條' : () ),
    ( @patch_fail ? @patch_fail . ' 個腳本失敗'      : () ),
    ( !@added && !@changed && !@whm_added && !@im_added && !@im_changed && !@patch_fail ? '字串刪除' : () ) );
spew( "$o{out}/summary.json", JSON::PP->new->canonical->utf8->encode( { version => $version, base_version => $base_ver, changes => $changes + 0, title => $title } ) );
print "cPanel $version：變更 $changes 項（Meridian +", scalar(@added), " ~", scalar(@changed), " -", scalar(@removed), "；WHM +", scalar(@whm_added), " -$whm_removed；Imunify360 +", scalar(@im_added), " ~", scalar(@im_changed), " -", scalar(@im_removed), "；腳本失敗 ", scalar(@patch_fail), "）\n";
