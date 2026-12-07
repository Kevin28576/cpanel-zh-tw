# cPanel 繁體中文（臺灣）翻譯

雲際科技工作室（CloudXact Studio）整理的 cPanel & WHM 繁體中文介面翻譯與安裝腳本。

- 把 cPanel / WHM 的繁中翻譯全部校對過，統一成臺灣慣用語（帳號、網域、憑證、重新導向…）。
- 為新版 **Meridian** 主題加上繁體中文。官方目前（cPanel v138）沒有提供繁中，這份是我們自己翻譯的。
- 把語言選單裡的「中文（台湾）」改成「繁體中文（臺灣）」、「中文」改成「简体中文」。
- 讓 Jupiter 首頁的「試用 Meridian」彈窗把繁中視為已支援的語言，不再提示「您的語言尚未支援」。

> 這是非官方的社群專案，與 cPanel / WebPros 沒有隸屬關係。

## 版本

版本號格式是 `v<對應的 cPanel 版本>-<修訂次數>`，例如 `v138.0.18-1` 表示「對應 cPanel 138.0.18 的第 1 版翻譯」。
同一個 cPanel 版本再修正翻譯，就往上加成 `-2`、`-3`。

| 版本 | 對應 cPanel | 說明 |
|---|---|---|
| [v138.0.18-1](CHANGELOG.md) | 138.0.18 | 第一版 |

目前版本也寫在 [`VERSION`](VERSION)。不同版本的 cPanel 大多也能用，但新增的字串會是英文，腳本遇到格式不同時會停下來、不做任何修改。

## 內容

| 路徑 | 用途 |
|---|---|
| `whm/zh_tw.xml` | WHM 語系 XML，從 WHM 上傳匯入 |
| `meridian/` | Meridian 主題繁中翻譯檔（`_assets/meridian-shell/locales/zh-TW/*.js`）與安裝腳本 `apply-zh-tw.sh` |
| `scripts/apply-locale-names.sh` | 修改語言選單上的中文名稱 |
| `scripts/apply-meridian-promo.sh` | 讓「試用 Meridian」彈窗把 zh_tw 當成已支援的語言 |
| `docs/zh_tw-changes.txt` | 這一版和 cPanel 原本繁中翻譯的差異對照（英文原文／舊譯／新譯） |

## 安裝

以下步驟需要 WHM 的 root 權限。建議先在測試主機試過再上正式機。

### 1. 匯入 cPanel / WHM 翻譯

1. 先到 WHM「**Locales → Locale XML Download**」下載目前的 `zh_tw.xml` 留作備份（要還原時上傳這份即可）。
2. 到「**Locales → Locale XML Upload**」上傳本倉庫的 `whm/zh_tw.xml`。

> XML 裡同一條字串會出現在好幾個區塊（`en.yaml`、`pending.yaml`、官方 `zh_tw.yaml`、`/var/cpanel/locale.local/zh_tw.yaml`）。
> 本機自訂區塊會覆寫其他區塊，所以這份檔案把新翻譯寫進了所有區塊；自己修改時也要每個區塊都改，否則不會生效。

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
- 在 Meridian 的語言清單（`assets/src.js`）加上 `zh-TW`，原檔備份成 `src.js.bak-日期時間`。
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

### 腳本的安全措施

三支腳本都會：
- 先確認要修改的內容和預期完全一致，不一致就停止、不做任何變更。
- 修改前備份原檔（`*.bak-日期時間`）。
- Perl 檔案修改後用 `perl -c` 做語法檢查，失敗就自動還原。
- 重複執行不會出問題，已經改過就略過。

## cPanel 更新之後

cPanel 更新（upcp）可能會把上面修改過的系統檔案換回原版，介面就會變回英文或原本的名稱。
這時重新執行第 3～5 步的腳本即可。第 1 步匯入的翻譯存在 `/var/cpanel/locale.local/`，一般不會被更新覆蓋。

## 還原

- **翻譯**：上傳第 1 步下載的原始 `zh_tw.xml`。
- **腳本修改的檔案**：把同一個資料夾裡的 `*.bak-日期時間` 複製回原檔名，然後執行 `/scripts/restartsrv_cpsrvd`。
  Meridian 翻譯檔可直接刪除 `locales/zh-TW/` 資料夾。

## 已知限制

下列字串不在語系 XML 裡，這個方式翻不到，會維持英文：
- 頁尾的 Privacy Policy 連結、首頁的 cPanel AI 橫幅
- Monitoring、WP Toolkit 等外掛自帶的 JavaScript 字串

看到沒翻到或不通順的地方，歡迎開 [Issue](https://github.com/Kevin28576/cpanel-zh-tw/issues) 附上截圖。

## 授權與聲明

- 本倉庫的**腳本**與**我們撰寫的翻譯**以 [MIT License](LICENSE) 授權。
- 語系檔中的英文原文、官方既有翻譯，以及 cPanel、WHM、Meridian、Jupiter 等名稱與商標，版權屬 cPanel, L.L.C. / WebPros International, LLC 所有，不在上述授權範圍內。
- 腳本會修改 cPanel 的系統檔案，使用風險自負；修改後的系統不在 cPanel 官方支援範圍。
