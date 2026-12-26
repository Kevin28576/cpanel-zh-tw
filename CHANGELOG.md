# 更新紀錄

版本號格式：`v<對應的 cPanel 版本>-<修訂次數>`。

## v138.0.46-2 — 2026-12-26

對應 cPanel & WHM 138.0.46。

### 官方變更檢查
- 修正匯入 `whm/zh_tw.xml` 後，檢查腳本把倉庫已有譯文的外掛字串誤報成官方新增字串（約 340 條）並多開 PR 的問題。

### 語系 XML（Jupiter / WHM）
- 補上 1 條舊版字串的翻譯（PHP 8.1 或更舊版本的通知說明）。

### 說明文件
- 新增用指令匯入語系 XML 的方式，不必從 WHM 上傳。

## v138.0.46-1 — 2026-12-26

對應 cPanel & WHM 138.0.46。Meridian 與 Imunify360 的字串沒有變動。

### 語系 XML（Jupiter / WHM）
- 新增 138.0.46 的 10 條字串翻譯（舊版 PHP 的 ELS 安全性修補說明、限制還原、IPv6 位址範圍等）。已上傳過舊版 XML 的主機，重新上傳 `whm/zh_tw.xml` 即可。

## v138.0.37-5 — 2026-12-26

對應 cPanel & WHM 138.0.37。

### 語系 XML（Jupiter）
- 新增 WHMCS 整合選單「Billing & Support」共 15 條譯文（帳務與支援、管理帳務資訊、建立支援單等）。已上傳過舊版 XML 的主機，重新上傳 `whm/zh_tw.xml` 即可。

## v138.0.37-4 — 2026-12-26

對應 cPanel & WHM 138.0.37、Imunify360 介面 8.16.0。

### Imunify360 / ImunifyAV
- 「人工清理」相關譯文的「工單」統一成「支援單」，和 cPanel／WHM 的用語一致。

## v138.0.37-3 — 2026-12-26

對應 cPanel & WHM 138.0.37、Imunify360 介面 8.16.0。

### Imunify360 / ImunifyAV（新增）
- 官方只有簡體中文，並把繁中使用者直接導到簡體。新增臺灣用語的繁中翻譯（2,210 條，從英文重新翻譯），WHM、Jupiter、Meridian 都適用。
- `imunify/apply-zh-tw.sh`：加上繁中語言檔與日期格式，把 `zh_tw` 指向繁中；`--remove` 可還原成官方原檔。
- 官方新增、還沒翻譯的字串會顯示英文，不會變成簡體。

### 其他
- `scripts/install-update-hook.sh`：另外註冊 dnf 掛勾，Imunify 介面套件更新後立刻重新套用。已安裝過掛勾的主機要重新執行一次。
- `scripts/check-upstream.sh`：自動 PR 也會列出 Imunify360 新增、修改、刪除的字串。

## v138.0.37-2 — 2026-12-19

對應 cPanel & WHM 138.0.37，翻譯沒有變動。

### 其他
- `scripts/check-upstream.sh`：自動 PR 的分支與報告改用 `upstream/<cPanel 版本>-<變更識別碼>` 命名。
  原本用 cPanel 版本命名，同一個版本裡 Meridian 外掛又更新時，會因為分支已存在而不開新的 PR。
  識別碼由變更內容算出，同樣的變更仍然只會開一次 PR。

## v138.0.37-1 — 2026-12-19

對應 cPanel & WHM 138.0.37（Meridian 外掛 2026-12-18 的版本）。

### Meridian 主題
- 新增 38 條字串的翻譯：儀表板統計卡片的「顯示更多／較少」、應用程式數量上限、取代 WordPress 網站的警告、
  從 Claude 或 ChatGPT 連線（MCP）、應用程式資料庫可選 MySQL 或 PostgreSQL、擴充分頁載入中。
- 官方修改英文的 3 條譯文同步更新（應用程式數量上限、刪除應用程式時的資料庫說明）。
- 移除官方已刪除的 9 個鍵。

### 其他
- `meridian/apply-zh-tw.sh`：新版 Meridian 把語言清單從 `src.js` 搬到 `index.js`，舊腳本找不到檔案而失敗。
  改成依內容尋找寫有語言清單的檔案，之後檔名再變也不用改腳本。
- `meridian/apply-zh-tw.sh`：每次 cPanel 更新都會留下一份約 570 KB 的備份，現在每個檔案只保留最新 3 份。

## v138.0.36-3 — 2026-12-08

對應 cPanel & WHM 138.0.36。

### cPanel / WHM 翻譯（`whm/zh_tw.xml`）
- 16 條譯文原本用 `[output,amp]` 連接，畫面上會顯示成「密碼&安全性」這類寫法，改成中文連接詞：
  密碼與安全性、檢視與編輯、編輯與檢視、取消並離開、簡單又強大、加入白名單並遞送、修改與建立語系等。

## v138.0.36-2 — 2026-12-08

對應 cPanel & WHM 138.0.36。

### cPanel / WHM 翻譯（`whm/zh_tw.xml`）
- 新增 14 條外掛選單名稱的繁中翻譯：社群媒體管理（SocialBee）、WordPress 管理、資源使用量、選擇 PHP 版本、
  設定 Node.js／Python／Ruby 應用程式、SitePad 網站建置工具、Softaculous 應用程式安裝工具、LiteSpeed 快取管理員、X-Ray 應用程式。
  AccelerateWP、Backuply、Imunify360、JetBackup 5 為品牌名稱，維持英文。

### 其他
- 修正 `scripts/install-update-hook.sh`：已安裝的掛勾被誤判為註冊失敗。

## v138.0.36-1 — 2026-12-08

對應 cPanel & WHM 138.0.36。

### Meridian 主題
- 新增 244 條字串的翻譯，主要是：Node.js 應用程式的健康狀態與診斷、Nova for WordPress 編輯、電子郵件轉寄程式頁面，
  以及各列表的搜尋功能；新增 `extension-runtime.js`（共 30 個檔案、4,817 條字串）。
- 更新 6 條英文原文有修改的譯文。
- 移除 33 條新版已不再使用的字串。

### cPanel / WHM 翻譯（`whm/zh_tw.xml`）
- **修正**：v138.0.18-1 把中文也寫進了 `en.yaml` 與 `queue/pending.yaml` 兩個英文區塊，匯入後英文介面會顯示中文。
  本版把這兩個區塊還原成官方原本的內容（外掛字串的鍵保留、值留空），繁中翻譯只寫在 zh_tw 的兩個區塊。
  用過 v138.0.18-1 的主機，重新上傳 XML 無法修正，請執行新增的 `scripts/repair-en-locale.sh`
  （把伺服器上這兩個英文語系檔的值清回空白並重建英文語系資料庫，會先備份）。

### 其他
- 新增 `scripts/check-upstream.sh` 與 `upstream/` 基準線：cPanel 更新後比對官方有沒有新增或修改字串、修補腳本有沒有失敗，
  有變更就在 GitHub 自動開 PR（需要設定 Fine-grained 權杖，見 README 第 7 步）。
- 新增 `scripts/install-update-hook.sh` 與 `scripts/postupcp-hook.sh`：用 cPanel 的 Standardized Hooks（`System::upcp` post）
  在每次 cPanel 更新後自動重新套用 Meridian 繁中、語言選單名稱與「試用 Meridian」彈窗的修改。

## v138.0.18-1 — 2026-12-07

對應 cPanel & WHM 138.0.18。

### cPanel / WHM 翻譯（`whm/zh_tw.xml`）
- 全面校對繁中譯文，修正 3,522 條（含 333 條本版新增字串），對照見 `docs/zh_tw-changes.txt`。
- 新增 320 條外掛字串的繁中翻譯：Sitejet、Web 應用程式、Comet Backup、XOVI，以及「試用 Meridian」彈窗。
- 統一用語：account → 帳號、theme → 主題、locale → 語系、temporary domain → 暫時網域、repository → 儲存庫、
  passphrase → 密碼片語、2FA → 雙重驗證、redirect → 重新導向、support ticket → 支援單、File Manager → 檔案管理員、
  News → 最新消息；「發佈」統一為「發布」。
- 新翻譯寫入 XML 的所有區塊，避免被 `locale.local` 區塊的舊值覆寫。

### Meridian 主題
- 新增繁體中文翻譯：29 個檔案、4,606 條字串。
- 新增 `meridian/apply-zh-tw.sh`：把 `zh-TW` 加進語言清單並安裝翻譯檔。

### 其他
- 新增 `scripts/apply-locale-names.sh`：語言選單顯示「繁體中文（臺灣）」「简体中文」。
- 新增 `scripts/apply-meridian-promo.sh`：「試用 Meridian」彈窗不再對繁中使用者顯示「語言尚未支援」。
