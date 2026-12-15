# 開發計畫

狀態標記：✅ 完成　🔄 進行中　⬜ 未開始

## Phase 1：專案架構與文件 ✅
- 目錄結構、README、.gitignore、.env.example
- 文件骨架（API／部署／使用說明標示為待補）

## Phase 2：MySQL 與 ER Diagram ✅（已於 MySQL 8.4.13 實際驗證，2026-12-15）
- `database/schema.sql`：17 張資料表、主外鍵、索引
- `database/queries.sql`：JOIN、GROUP BY、COUNT、AVG、ORDER BY、排行榜、Transaction 範例
- `docs/ERD.md`：Mermaid ER Diagram

## Phase 3：Spring Boot 後端 ✅（2026-12-15，24 個測試通過，詳見 docs/PHASE3_PROGRESS.md）
- 套件：controller / service / repository / dto / entity / config / security
- JWT 登入、BCrypt 密碼雜湊
- 案件、嫌疑犯、證據、調查、對話、指認、計分、排行榜 API
- 以 DTO 過濾，`case_solutions` 與 `case_suspects.secret_notes` 不外洩
- 單元與整合測試（Testcontainers MySQL 8.4）
- AI 對話／分析端點先回 501，於 Phase 6 實作

## Phase 4：Flutter APP 🔄（架構、主題、共用元件、登入註冊、API 串接完成；見 docs/PHASE4_PROGRESS.md）
- 深藍／黑／金主題、繁體中文
- 手機／平板響應式（LayoutBuilder / breakpoints）
- 狀態管理、API 層、安全儲存 Token

## Phase 5：完整遊戲流程 ✅（2026-12-15，見 docs/PHASE5_PROGRESS.md；AI 審問於 Phase 6）
- 註冊登入 → 首頁 → 選案 → 背景 → 現場調查 → 證據背包 → 嫌疑犯 → 指認 → 結果計分 → 排行榜 → 個人紀錄
- 至少 1 個完整案件（4 名以上嫌疑犯）的種子資料

## Phase 6：AI 整合 ✅（2026-12-15，改用 Google Gemini，見 docs/PHASE6_PROGRESS.md）
- 嫌疑犯角色扮演：system prompt 由後端依案件設定組成，並限制只能引用該玩家已發現的事實
- 證據矛盾分析、偵探提示（分級，扣分）
- 輸出驗證：AI 不得改兇手、不得創造不存在的證據
- 失敗重試、逾時、用量紀錄

## Phase 7：匯入 20 萬筆公開資料 ✅（2026-12-15，114 年 403,393 件，見 docs/PHASE7_PROGRESS.md）
- 來源：data.gov.tw 警政署道路交通事故 A1／A2
- 確認授權（政府資料開放授權條款）並記錄於 `data_import_batches`
- 流程：下載 → 校驗 SHA-256 → 清洗 → 以內容雜湊去重 → 批次匯入
- 產出匯入報告（讀取／寫入／重複／拒絕筆數）
- 不使用重複或合成資料湊數；若真實資料不足 20 萬，如實回報

## Phase 8：整合與效能測試 ✅（2026-12-15，見 docs/PHASE8_PROGRESS.md）
- 端對端流程測試、API 負載測試、統計查詢 EXPLAIN 與索引驗證
- 統計 API 快取與顯名聲明；APP「交通檔案」頁
- 未達標：50 人同一秒同時登入時，開案 P95 > 500 ms（BCrypt 與單機 CPU 限制）

## Phase 9：警政資料庫與案件 TF-002 ✅（2026-12-15，見 docs/PHASE9_PROGRESS.md）
- 遊戲內「警政資料庫」：依年度、縣市、時段、天候、道路、事故類型、肇因查詢與分組，只顯示統計、少於 3 件不顯示確切數字、每次附顯名聲明
- 新案件 TF-002「被竄改的安全報告」：3 題查證（時段、天候、A1 肇因），答案由後端即時計算，查證完成才能指認
- 遊戲說明：首頁說明頁；第一次開始案件前顯示遊戲說明，有查證任務的案件另顯示本案特別規則

## Phase 10：Docker 部署（網頁版）與文件 ✅（2026-12-15，見 docs/PHASE10_PROGRESS.md）
- 使用者決定：只做網頁版（不做 Android APK）；先在自己的電腦執行，不租付費雲端
- docker-compose：db＋backend＋web（nginx＋Flutter Web，/api 轉給後端）；只對區網開放 8088，MySQL 與後端只限本機
- 一鍵啟動／停止、資料庫備份、安全更換密碼腳本（deploy/*.ps1）
- DEPLOYMENT.md、USER_GUIDE.md
- 待辦：學校 VM 部署步驟（確認學校提供 VM 後補上）；phpMyAdmin 未加入（需要時再加）

## 已知待辦與風險
- 目前有 2 個正式案件（TF-001、TF-002），之後可依 docs/cases/ 的格式新增。
- A1／A2 已確認：原始資料每列為一位當事者，匯入時合併為事故；`open_traffic_accidents` 欄位不需調整。
- Gemini API 需要有效 Key 與額度（已由你提供，放在 .env）；免費額度有每分鐘／每日上限，超過時 APP 會顯示「AI 暫時無法使用」。
