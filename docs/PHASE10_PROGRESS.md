# Phase 10：Docker 一鍵啟動（網頁版）與部署文件（2026-12-15）

使用者決定：**只做網頁版**（不做 Android APK）；先在**自己的電腦**執行（docker compose 一鍵啟動，平板在同一個 Wi-Fi 開網址），不租付費雲端；學校 VM 待確認後再補步驟。

## 已完成
### Docker
| 檔案 | 內容 |
|---|---|
| `backend/Dockerfile` | Maven 建置 → Temurin 17 JRE，非 root 執行，內建健康檢查（`/api/cases`）。不複製 .env |
| `deploy/web/Dockerfile`、`deploy/web/nginx.conf` | 在容器內建置 Flutter Web（避開專案路徑有中文造成的著色器編譯失敗），nginx 提供網頁並把 `/api/` 轉給後端；保留含埠號的 Host，後端視為同源 |
| `deploy/docker-compose.yml` | db＋backend＋web。專案名稱固定 `deploy`，沿用既有資料卷 `deploy_db-data`。**只有 8088 對區網開放**；MySQL（3307）與後端（8080）綁 127.0.0.1。空資料卷第一次啟動會建立 TF-001 與 TF-002 |
| `deploy/docker-compose.mock.yml` | 測試用：AI 改模擬 |
| `backend/.dockerignore`、`app/.dockerignore` | 建置內容排除 .env、target、build 等 |

### APP
- `Env.apiBaseUrl`：建置時給相對路徑 `/api`，執行時自動接在目前網頁的位址後面（平板開 `http://192.168.x.x:8088` 就連 `http://192.168.x.x:8088/api`），不用為每台裝置重新建置。新增 `test/env_test.dart`。

### 腳本（deploy/，Windows PowerShell 5.1 可直接執行）
| 腳本 | 用途 |
|---|---|
| `start.ps1` | 一鍵啟動（`-Mock` 模擬 AI、`-NoBuild` 不重建），等到就緒後印出電腦與平板網址；防火牆還沒開放時印出要用系統管理員執行的指令 |
| `stop.ps1` | 停止，資料保留 |
| `backup-db.ps1` | 備份整個資料庫到 `deploy/backups/`（已列入 .gitignore） |
| `change-db-passwords.ps1` | 安全更換 MySQL root／truth_user 密碼與 JWT_SECRET（見下方） |

### 更換密碼（回答使用者的問題）
只改 `.env` **不會**改到資料庫：MySQL 密碼只在資料卷第一次建立時設定，之後只改 .env 會讓後端登不進去。
`change-db-passwords.ps1` 的作法：確認舊密碼可登入 → 備份資料庫 → 產生 32 字元隨機密碼（JWT 64 字元，不顯示）→ 備份 .env → 在資料庫內 `ALTER USER` → 用新密碼驗證登入與交通事故筆數不變 → 只改 .env 的三行 → 重新啟動服務。
**資料卷完全不動，所以 403,393 筆資料不會受影響。** 腳本已在拋棄式 MySQL 容器（假密碼）實測：舊密碼失效、新密碼可登入、資料筆數不變、.env 其他行（含 API Key）不變、不加 BOM。**尚未對正式資料庫執行**，由使用者自己執行。

### 文件
- `docs/DEPLOYMENT.md`：架構、第一次啟動、平板連線與防火牆、日常操作、更換密碼、備份還原、從零開始、疑難排解、學校 VM（待確認）。
- `docs/USER_GUIDE.md`：玩家說明（原本是 Phase 1 的待補範本，已改寫）。
- README 快速開始、API.md（Base URL）、DEVELOPMENT_PLAN、perf/README（`TF_API_BASE`）、`.env.example`（WEB_PORT、BACKEND_HOST_PORT）。
- `docs/ASSETS.md`：4 張重做圖（c001_s01、c001_s02、c002_s04、c002_victim）與來源變更；Canva 由 5 張變 3 張。

## 驗收結果（全部實際執行）
| # | 項目 | 結果 |
|---|---|---|
| 1 | 一鍵啟動 | **通過**。第一次建置 923 秒（約 15 分鐘，大部分是下載 Flutter 映像）；`start.ps1` 啟動到全部 healthy 214 秒（含重建 web）；之後重新啟動 61 秒。映像大小：web 141 MB、backend 572 MB |
| 2 | 電腦可玩 | **通過**（以 API 端對端驗證，見 #4）；網頁 `http://localhost:8088` 回 200 |
| 3 | 區網可連 | **本機以區網 IP 驗證通過**：`http://192.168.50.102:8088` 網頁與 `/api` 都是 200；同源 POST 正常（401），外來網域的 POST 被擋（403）。**實體平板尚未測試**：需要使用者先用系統管理員開放防火牆 8088 |
| 4 | 端對端（經 nginx、模擬 AI） | **通過**。TF-001 19/19、TF-002 15/15；警政資料庫 20 人同時查詢 P95 404 ms（< 500 ms） |
| 5 | 資料保留 | **通過**。stop → start 後交通事故仍 403,393 筆，測試帳號仍可登入（之後已刪除）。另外把備份還原到拋棄式 MySQL：403,393 筆、TF-001／TF-002、查證題 3 題都完整 |
| 6 | 安全 | Docker 部分**通過**：區網連 3307、18080 被拒；兩個映像所有分層都找不到 .env 的任何值（Gemini Key、兩組資料庫密碼、JWT）、沒有 .env 檔、沒有 AIza 字串。**另外發現**：區網連得到 8080，那是開發預覽用的 `mvnw spring-boot:run`（PID 1620，預設綁所有網卡），不是 Docker 後端；使用者看完預覽、停掉它之後要再驗證一次 |
| 7 | 回歸 | **通過**。後端 69（單元 37＋整合 32）、APP 59（新增 2）、`flutter analyze` 無問題、匯入程式 13 |
| 8 | 文件 | 完成（DEPLOYMENT、USER_GUIDE 等，見上方） |

另外驗證：空資料卷第一次啟動會自動建立 19 張表與 TF-001、TF-002（PUBLISHED）、3 題查證；交通事故資料為 0，需要還原備份或匯入（DEPLOYMENT.md 有說明）。

## 未完成／已知限制
- **實體平板測試**：需要使用者以系統管理員執行 `start.ps1` 印出的防火牆指令（規則名稱 `Truth Files 8088`，只開私人網路的 8088），再用平板開 `http://192.168.50.102:8088`（IP 可能會變，以 start.ps1 印出的為準）。
- **更換密碼**：腳本已備妥並在測試容器驗證，正式資料庫由使用者執行 `deploy\change-db-passwords.ps1`。
- 打字機字型（Google Fonts）從網路載入，沒有網路時改用內建字型。
- 負載測試未在另一台機器重跑（沒有第二台機器）；Phase 8 記錄的 50 人同一秒登入 P95 偏高仍然存在。
- phpMyAdmin 未加入；學校 VM 部署步驟待確認。

## 收尾驗證（2026-12-15，停掉開發預覽之後）
- 停掉開發預覽 `mvnw spring-boot:run`（PID 1620），用 `start.ps1 -NoBuild` 重新啟動：Docker 後端回到 `127.0.0.1:8080`，不再用 18080。
- 從區網 IP `192.168.50.102` 連：8080、18080、3307 **都連不到**；8088 可連，網頁與 `/api/cases` 都回 200。本機 127.0.0.1:8080／3307 正常。**驗收 #6 改為通過。**
- 用 `-Mock` 經 nginx（`TF_API_BASE=http://localhost:8088/api`）重跑端對端：TF-001 19/19（交通事故 403,393 筆與資料庫一致）。TF-002 第一次 14/15：後端剛重新啟動還沒暖機，20 人同時查詢 P95 646 ms（> 500 ms）；暖機後重跑 15/15（P95 264 ms）。
- 測完已切回真正的 Gemini（`AI_PROVIDER=gemini`），三個容器都正常（healthy）。
- 已知：後端剛啟動的第一分鐘，查詢比較慢（JIT 暖機），正式使用不受影響。
