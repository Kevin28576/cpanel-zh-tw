# 更新紀錄

版本號格式：`v<對應的 cPanel 版本>-<修訂次數>`。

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
