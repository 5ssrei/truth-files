# CLAUDE.md – Truth Files: AI Detective（給 Claude Code 的專案說明）

## 專案
Flutter 手機／平板偵探推理遊戲。後端 Spring Boot + MySQL 8，AI 由後端呼叫 Google Gemini（2026-12-15 由 OpenAI 改為 Gemini），公開資料為警政署道路交通事故 A1／A2（至少 20 萬筆真實資料）。
完整需求見 DEVELOPMENT_PLAN.md；介面設計見 docs/UI_DESIGN.md；資料庫見 database/schema.sql 與 docs/ERD.md。

## 目前進度
- Phase 1–3 已完成。schema.sql 已在 MySQL 8.4 驗證；後端測試：`cd backend && mvnw.cmd verify`（需 Docker）。詳見 docs/PHASE3_PROGRESS.md。
- Phase 4–5 完成（docs/PHASE4_PROGRESS.md、docs/PHASE5_PROGRESS.md），正式案件 TF-001 見 docs/cases/TF-001.md 與 database/seed_tf001.sql。Phase 6（Gemini AI 審問／證據分析）完成，見 docs/PHASE6_PROGRESS.md。Phase 7 完成：警政署 114 年 A1／A2 共 403,393 件已匯入（data-pipeline/、docs/DATA_SOURCES.md、docs/PHASE7_PROGRESS.md；使用資料須附顯名聲明）。Phase 8（整合與效能測試、APP 交通檔案頁）完成，見 docs/PHASE8_PROGRESS.md 與 perf/。Phase 9（遊戲內警政資料庫、案件 TF-002、遊戲說明）完成，見 docs/PHASE9_PROGRESS.md、docs/cases/TF-002.md、database/seed_tf002.sql、database/migrations/。Phase 10（Docker 一鍵啟動網頁版：deploy/start.ps1，網頁 8088 對區網、MySQL 與後端只限本機）完成，見 docs/PHASE10_PROGRESS.md、docs/DEPLOYMENT.md。學校 VM 部署待確認。`cd app && flutter analyze && flutter test`；開發預覽需先啟動後端（localhost:8080）。專案路徑含中文，`flutter build web` 請用 `--output` 輸出到英文路徑，或用 Docker 建置。圖檔規格見 docs/ASSETS.md。資料庫一律用 Docker mysql:8（deploy/docker-compose.yml，專案名稱固定 deploy、資料卷 deploy_db-data，只綁 127.0.0.1:3307），不可使用或更動本機 MySQL 9.5；不可執行 `docker compose down -v`。

## 工作規則
1. 直接建立與修改檔案，不要只輸出程式碼。
2. 每個模組完成後執行測試，失敗要修正。測試結果必須如實回報，不可虛報。
3. 不可用假資料或重複資料冒充公開資料；若真實資料不足 20 萬筆，如實回報。
4. API Key、密碼只放 `.env`，不得提交。Flutter 端不得出現任何 AI Key（Gemini）。整合測試一律用 AI 替身，不可呼叫真正的 AI。
5. 真兇答案（case_solutions）與 case_suspects.secret_notes／ai_persona_prompt 不得出現在任何 API 回應中，直到破案後才可揭露 explanation。
6. AI 嫌疑犯只能依案件設定與玩家「已取得」的證據回答，不得更改兇手或創造不存在的證據；後端需驗證輸出。
7. 後端分層：controller / service / repository / dto。重要操作（指認計分、取得證據）使用 Transaction。
8. 不要覆蓋或刪除既有重要檔案。需要外部帳號授權、API Key 或付費操作時先詢問使用者。
9. 每個階段完成後整理「已完成／未完成」。

## 介面風格（已與使用者確認）
復古案件檔案風：軟木塞線索牆、紅線、拍立得照片、打字機字體、米色紙張、紅色印章。桌面與導覽列為深藍黑，按鈕深紅與金色紙條。細節見 docs/UI_DESIGN.md。
