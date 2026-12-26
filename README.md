# cPanel 繁體中文（臺灣）翻譯

雲際科技工作室（CloudXact Studio）整理的 cPanel & WHM 繁體中文介面翻譯與安裝腳本。

- 把 cPanel / WHM 的繁中翻譯全部校對過，統一成臺灣慣用語（帳號、網域、憑證、重新導向…）。
- 為新版 **Meridian** 主題加上繁體中文。官方目前（cPanel v138）沒有提供繁中，這份是我們自己翻譯的。
- 把語言選單裡的「中文（台湾）」改成「繁體中文（臺灣）」、「中文」改成「简体中文」。
- 為 **Imunify360 / ImunifyAV** 加上繁體中文。官方只有簡體中文，繁中使用者原本會看到簡體。
- 讓 Jupiter 首頁的「試用 Meridian」彈窗把繁中視為已支援的語言，不再提示「您的語言尚未支援」。

> 這是非官方的社群專案，與 cPanel / WebPros、CloudLinux / Imunify 沒有隸屬關係。

## 版本

版本號格式是 `v<對應的 cPanel 版本>-<修訂次數>`，例如 `v138.0.18-1` 表示「對應 cPanel 138.0.18 的第 1 版翻譯」。
同一個 cPanel 版本再修正翻譯，就往上加成 `-2`、`-3`。

| 版本 | 對應 cPanel | 說明 |
|---|---|---|
| [v138.0.46-2](CHANGELOG.md) | 138.0.46 | 修正官方變更檢查把已翻譯的外掛字串誤報成新增 |
| [v138.0.46-1](CHANGELOG.md) | 138.0.46 | 新增 138.0.46 的 10 條字串翻譯 |
| [v138.0.37-3](CHANGELOG.md) | 138.0.37 | 新增 Imunify360 繁體中文 |
| [v138.0.36-3](CHANGELOG.md) | 138.0.36 | 「密碼&安全性」等 16 條譯文改用中文連接詞 |
| [v138.0.36-2](CHANGELOG.md) | 138.0.36 | 新增 14 條外掛選單名稱翻譯 |
| [v138.0.36-1](CHANGELOG.md) | 138.0.36 | Meridian 新增 244 條字串的翻譯；cPanel 更新後自動重新套用 |
| [v138.0.18-1](CHANGELOG.md) | 138.0.18 | 第一版 |

目前版本也寫在 [`VERSION`](VERSION)。不同版本的 cPanel 大多也能用，但新增的字串會是英文，腳本遇到格式不同時會停下來、不做任何修改。

## 內容

| 路徑 | 用途 |
|---|---|
| `whm/zh_tw.xml` | WHM 語系 XML，從 WHM 上傳匯入 |
| `meridian/` | Meridian 主題繁中翻譯檔（`_assets/meridian-shell/locales/zh-TW/*.js`）與安裝腳本 `apply-zh-tw.sh` |
| `imunify/` | Imunify360 / ImunifyAV 繁中翻譯檔（`zh-tw.json`）與安裝腳本 `apply-zh-tw.sh` |
| `scripts/apply-locale-names.sh` | 修改語言選單上的中文名稱 |
| `scripts/apply-meridian-promo.sh` | 讓「試用 Meridian」彈窗把 zh_tw 當成已支援的語言 |
| `scripts/install-update-hook.sh` | 註冊 cPanel 掛勾，更新後自動重新套用第 3～5 步並檢查官方變更（執行的是 `scripts/postupcp-hook.sh`） |
| `scripts/repair-en-locale.sh` | 修正用過 v138.0.18-1 XML 後英文介面變中文的問題 |
| `scripts/check-upstream.sh` | 比對官方字串有沒有新增或修改；有變更就在 GitHub 開 PR |
| `upstream/` | 比對用的基準線（每條英文字串的雜湊值，不含 cPanel 原文）與歷次變更報告 |
| `docs/zh_tw-changes.txt` | 這一版和 cPanel 原本繁中翻譯的差異對照（英文原文／舊譯／新譯） |

## 安裝

以下步驟需要 WHM 的 root 權限。建議先在測試主機試過再上正式機。

### 1. 匯入 cPanel / WHM 翻譯

1. 先到 WHM「**Locales → Locale XML Download**」下載目前的 `zh_tw.xml` 留作備份（要還原時上傳這份即可）。
2. 到「**Locales → Locale XML Upload**」上傳本倉庫的 `whm/zh_tw.xml`。

已經在伺服器上取得本倉庫（第 2 步）的話，也可以改用指令匯入，效果相同：

```bash
/usr/local/cpanel/scripts/locale_import --import=/root/cpanel-zh-tw/whm/zh_tw.xml
```

> XML 裡同一條字串會出現在好幾個區塊。繁中翻譯寫在 `zh_tw.yaml` 與 `/var/cpanel/locale.local/zh_tw.yaml` 兩個區塊，
> 自己修改時兩個都要改，否則會被本機自訂區塊的舊值蓋掉。
> `en.yaml` 與 `queue/pending.yaml` 是**英文語系**，值保持空白（代表顯示英文原文），**不要填中文**，否則英文介面也會變成中文。

> ⚠️ **用過 v138.0.18-1 的 `whm/zh_tw.xml` 請注意**：那一版把中文也寫進了英文區塊，選英文的使用者會看到中文。
> 重新上傳 XML **無法**修正（匯入不會用空白值覆蓋已有的值），請在取得本倉庫（第 2 步）後執行：
> `bash /root/cpanel-zh-tw/scripts/repair-en-locale.sh`
> 之後用 `https://你的主機:2083/?locale=en` 確認登入頁是英文。

### 2. 在伺服器上取得本倉庫

```bash
cd /root
git clone https://github.com/Kevin28576/cpanel-zh-tw.git
```

或從 [Releases](https://github.com/Kevin28576/cpanel-zh-tw/releases) 下載壓縮檔解開。

### 3. Meridian 主題繁中

```bash
bash /root/cpanel-zh-tw/meridian/apply-zh-tw.sh
```

腳本會：
- 在 Meridian 的語言清單加上 `zh-TW`。清單所在的檔案會依內容自動尋找（目前是 `assets/index.js`，舊版是 `src.js`），原檔備份成 `<檔名>.bak-日期時間`，只保留最新 3 份。
- 把翻譯檔複製到 `/usr/local/cpanel/base/frontend/meridian/_assets/meridian-shell/locales/zh-TW/`，權限比照官方的 `en`。

### 4. 語言選單名稱（選用）

```bash
bash /root/cpanel-zh-tw/scripts/apply-locale-names.sh
```

修改 `/usr/local/cpanel/Cpanel/CPAN/Locales/DB/Native.pm` 並重新啟動 cpsrvd（可能要等一兩分鐘）。

### 5. 「試用 Meridian」彈窗（選用）

```bash
bash /root/cpanel-zh-tw/scripts/apply-meridian-promo.sh
```

在 `/usr/local/cpanel/Cpanel/Plugins/Components/cpanel/all/MeridianThemePromo.pm` 的 `@SUPPORTED_LOCALES` 加上 `zh_tw`，並重新啟動 cpsrvd。
請先完成第 3 步，否則繁中使用者切到 Meridian 會看到英文。

### Imunify360 / ImunifyAV 繁中（選用，有安裝才需要）

```bash
bash /root/cpanel-zh-tw/imunify/apply-zh-tw.sh
```

在 WHM、Jupiter、Meridian 的 Imunify 介面加上繁中，重新整理頁面即可看到。還原：加上 `--remove`。
曾在 Imunify 選單裡手動選過語言的使用者會沿用原本的選擇，請在選單改選「繁體中文」。

### 6. cPanel 更新後自動重新套用與檢查（建議）

```bash
bash /root/cpanel-zh-tw/scripts/install-update-hook.sh
```

用 cPanel 官方的 Standardized Hooks 註冊 `System::upcp`（post）掛勾。之後每次 cPanel 更新完成，會自動：

1. 重跑第 3～5 步與 Imunify 的腳本。
2. 執行 `scripts/check-upstream.sh`，比對官方有沒有新增或修改字串、第 3～5 步的腳本有沒有因為官方改寫法而失敗。
   有設定第 7 步的 GitHub 權杖就自動開 PR；沒設定的話，報告存在 `/var/log/cpanel-zh-tw-reports/`。

Imunify 的介面套件和 cPanel 分開更新，所以另外用 cPanel 內建的 dnf universal-hooks，在套件更新後立刻重新套用繁中。

結果寫在 `/var/log/cpanel-zh-tw.log`。不會修改 `/usr/local/cpanel/scripts/postupcp`；掛勾執行失敗也不會影響更新本身。

掛勾執行的是 `/root/cpanel-zh-tw/` 裡的腳本，裝好後請不要移動或刪除這個資料夾。
要移除掛勾：`bash /root/cpanel-zh-tw/scripts/install-update-hook.sh --remove`。

### 7. 官方有變更時自動開 PR（選用）

1. 在 GitHub 建立 **Fine-grained personal access token**（Settings → Developer settings → Personal access tokens → Fine-grained tokens）：
   - Repository access：**Only select repositories** → 只選 `cpanel-zh-tw`
   - Permissions：**Contents** Read and write、**Pull requests** Read and write（其他都不用）
   - 設一個到期日，到期前更新權杖。
2. 在伺服器上把權杖存成只有 root 能讀的檔案（執行後貼上權杖，按 Enter，再按 Ctrl+D）：

```bash
install -d -m 700 /root/.config/cpanel-zh-tw
( umask 077; printf "GITHUB_TOKEN=%s
" "$(cat)" > /root/.config/cpanel-zh-tw/github.env )
```

3. 手動試一次（只看報告、不開 PR）：`bash /root/cpanel-zh-tw/scripts/check-upstream.sh --dry-run`

開出來的 PR 只更新 `upstream/` 的基準線與報告，分支名稱是 `upstream/<cPanel 版本>-<變更識別碼>`。同樣的變更只會開一次 PR；同一個 cPanel 版本裡 Meridian 外掛又更新的話，會再開一個新的 PR。
補完翻譯、合併 PR 之後，在伺服器上更新：

```bash
cd /root/cpanel-zh-tw && git pull && bash meridian/apply-zh-tw.sh
```

伺服器**不會自動 `git pull`**：比對時只讀取 GitHub 上最新的基準線資料，不會執行下載的程式，避免 GitHub 帳號外洩時被拿來在伺服器上執行指令。

### 腳本的安全措施

三支腳本都會：
- 先確認要修改的內容和預期完全一致，不一致就停止、不做任何變更。
- 修改前備份原檔（`*.bak-日期時間`）。
- Perl 檔案修改後用 `perl -c` 做語法檢查，失敗就自動還原。
- 重複執行不會出問題，已經改過就略過。

## cPanel 更新之後

cPanel 更新（upcp）可能會把上面修改過的系統檔案換回原版，介面就會變回英文或原本的名稱。
裝了第 6 步的掛勾就會自動處理；沒裝的話，重新執行第 3～5 步的腳本即可。第 1 步匯入的翻譯存在 `/var/cpanel/locale.local/`，一般不會被更新覆蓋。

更新到新版 cPanel 時，Meridian 可能新增字串，這些字串在本倉庫發布對應版本之前會顯示英文（第 7 步會自動開 PR 通知）。
更新本倉庫：`cd /root/cpanel-zh-tw && git pull`，再執行一次 `bash meridian/apply-zh-tw.sh`。

## 還原

- **翻譯**：上傳第 1 步下載的原始 `zh_tw.xml`。
- **腳本修改的檔案**：把同一個資料夾裡的 `*.bak-日期時間` 複製回原檔名，然後執行 `/scripts/restartsrv_cpsrvd`。
  Meridian 翻譯檔可直接刪除 `locales/zh-TW/` 資料夾。

## 已知限制

下列字串不在語系 XML 裡，這個方式翻不到，會維持英文：
- SocialBee（社群媒體管理）頁面內的主要內容
- 頁尾的 Privacy Policy 連結、首頁的 cPanel AI 橫幅
- Monitoring、WP Toolkit 等外掛自帶的 JavaScript 字串

看到沒翻到或不通順的地方，歡迎開 [Issue](https://github.com/Kevin28576/cpanel-zh-tw/issues) 附上截圖。

## 授權與聲明

- 本倉庫的**腳本**與**我們撰寫的翻譯**以 [MIT License](LICENSE) 授權。
- 語系檔中的英文原文、官方既有翻譯，以及 cPanel、WHM、Meridian、Jupiter 等名稱與商標，版權屬 cPanel, L.L.C. / WebPros International, LLC 所有；Imunify360 相關原文與商標屬 CloudLinux 所有，不在上述授權範圍內。
- 腳本會修改 cPanel 的系統檔案，使用風險自負；修改後的系統不在 cPanel 官方支援範圍。
