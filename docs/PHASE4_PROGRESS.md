# Phase 4 進度（2026-12-15）

## 已完成
- `app/`：Flutter 3.38.5 專案（套件名 truth_files；平台 android／ios／web／windows）。
- 架構：`config/`（API 位址）、`theme/`（色彩、字體、斷點）、`api/`（ApiClient＋端點）、`models/`、`state/`（AuthController、TokenStorage、驗證規則）、`widgets/`（共用元件）、`screens/`。
- 主題：UI_DESIGN.md 色彩；字體 Special Elite＋Noto Serif TC（google_fonts，執行時下載）。
- 共用元件：PaperCard、Polaroid（含佔位人像）、Stamp（蓋章動畫）、StickyNote、RedButton／GoldButton／FileOutlineButton（最小 44×44）、DeskNavBar（手機）／DeskNavRail（平板）、EvidenceSlot、PaperTextField、CaseFolderTile。
- 畫面：登入、註冊（前端驗證與後端規則一致）、主框架（首頁／案件／排行榜／我的）、首頁、案件列表、案件檔案（嫌疑犯拍立得）、排行榜、偵探日誌（個人紀錄＋登出）。
- 串接 API：/auth/login、/auth/register、/me、/cases、/cases/{id}、/cases/{id}/suspects、/leaderboard；JWT 存於 flutter_secure_storage，啟動時自動恢復登入，token 過期自動登出。
- 響應式：寬度 ≥ 840 為平板（左側導覽、雙欄版面），不寫死寬度。
- 後端：新增 CORS（預設只允許 localhost／127.0.0.1，可用 `CORS_ALLOWED_ORIGINS` 覆寫），並加測試。
- 素材規格：`docs/ASSETS.md`。

## 測試
- `flutter analyze`：No issues found。
- `flutter test`：31 個全部通過（API client 5、登入狀態與驗證 9、元件 9、畫面流程與響應式 8）。測試使用模擬後端，不需伺服器。
- 後端 `mvnw verify`：加入 CORS 測試後單元測試 17 個通過（整合測試 8 個先前已通過，未變更相關程式）。
- 實機預覽：`flutter run -d chrome` 連到本機後端（測試案件資料）。

## 未完成
- 現場調查、證據背包、線索牆、AI 審問、指認、破案結果畫面（Phase 5／6）。
- 正式人物與場景圖（見 docs/ASSETS.md）。
- 字型離線打包（目前由 google_fonts 線上下載，離線時退回系統字型）。
- Android 尚未設定；Windows 桌面版需開啟「開發人員模式」才能建置（外掛需要 symlink）。
