# 部署說明（Phase 10：在自己的電腦一鍵啟動，平板用同一個 Wi-Fi 連線）

> 目前只支援**網頁版**（不做 Android APK），執行在自己的 Windows 電腦上，不使用付費雲端。
> 學校 VM 的部署步驟待確認學校有提供 VM 後補上（見最後一節）。

## 架構
```
平板／手機（同一個 Wi-Fi） ──► 電腦:8088  [web：nginx＋Flutter 網頁]
                                         │  /api/* 轉給後端（容器內網路）
                                         ▼
                              [backend：Spring Boot]  ◄─ 127.0.0.1:8080（只限本機）
                                         │
                                         ▼
                              [db：MySQL 8.4]  ◄─ 127.0.0.1:3307（只限本機）
                              資料卷 deploy_db-data（403,393 筆交通事故＋玩家資料）
```
- **對區網開放的只有 8088。** MySQL 與後端都綁在 127.0.0.1，同一個 Wi-Fi 的其他裝置連不到。
- APP 用相對路徑 `/api` 呼叫後端，網頁從哪個位址打開就連哪個位址，所以平板不需要另外設定。
- Gemini Key、資料庫密碼、JWT 只在 `.env`，啟動時以環境變數傳給後端容器；**不會進映像檔，也不會出現在網頁裡**。

## 需要的軟體
- Windows 10／11、**Docker Desktop**（要保持開啟）。
- 專案根目錄的 `.env`（從 `.env.example` 複製後填值；不可提交）。
- 不需要在電腦上安裝 Java、Maven 或 Flutter：都在 Docker 裡建置。

## 第一次啟動
在專案根目錄開 PowerShell：
```powershell
powershell -ExecutionPolicy Bypass -File deploy\start.ps1
```
- 第一次要下載 Flutter、Maven、MySQL、nginx 映像並建置，約 20–30 分鐘（視網速）；之後重新啟動約 1 分鐘。
- 完成後會印出：
  - 這台電腦：`http://localhost:8088`
  - 同一個 Wi-Fi 的平板：`http://<電腦的區網 IP>:8088`
- 後端啟動後約 10–30 秒會把 40 萬筆資料載入記憶體（警政資料庫用），在這之前第一次查詢會比較慢。

### 讓平板連得到（只要做一次）
1. 確認 Windows 的 Wi-Fi 網路類型是「**私人網路**」（設定 → 網路和網際網路 → Wi-Fi → 網路設定檔類型）。
2. 用「系統管理員」身分開 PowerShell，開放 8088：
   ```powershell
   New-NetFirewallRule -DisplayName 'Truth Files 8088' -Direction Inbound -Protocol TCP -LocalPort 8088 -Action Allow -Profile Private
   ```
   只開放私人網路，在咖啡廳等公用 Wi-Fi 不會對外開放。
3. 平板連同一個 Wi-Fi，開 `start.ps1` 印出的網址。

## 日常操作
| 動作 | 指令（專案根目錄） |
|---|---|
| 啟動／更新程式後重新建置 | `powershell -ExecutionPolicy Bypass -File deploy\start.ps1` |
| 啟動但不重新建置 | `... deploy\start.ps1 -NoBuild` |
| 測試用（模擬 AI，不呼叫 Gemini） | `... deploy\start.ps1 -Mock` |
| 停止（資料保留） | `powershell -ExecutionPolicy Bypass -File deploy\stop.ps1` |
| 看後端紀錄 | `docker compose -f deploy/docker-compose.yml logs -f backend` |
| 看服務狀態 | `docker compose -f deploy/docker-compose.yml ps` |

> ⚠️ **絕對不要執行 `docker compose down -v`**。`-v` 會刪除資料卷，40 萬筆資料與所有玩家紀錄都會消失（只能從備份還原）。
> 一般的 `down`（不加 -v）或 `stop` 都會保留資料。

## 更換資料庫密碼（不會遺失資料）
MySQL 的密碼只在資料卷**第一次建立**時從 `.env` 設定。之後只改 `.env` 不會改到資料庫，反而會讓後端登不進去。請用腳本：
```powershell
powershell -ExecutionPolicy Bypass -File deploy\change-db-passwords.ps1
```
腳本會依序：
1. 用目前 `.env` 的密碼確認可以登入，記下交通事故筆數。
2. 備份整個資料庫到 `deploy\backups\`。
3. 產生 32 字元隨機密碼（root、truth_user）與 64 字元 JWT_SECRET，**不顯示在畫面上**。
4. 把 `.env` 複製成 `.env.bak_時間`。
5. 在資料庫裡改密碼，用新密碼登入驗證，確認筆數沒有變。
6. 只改 `.env` 的 `MYSQL_ROOT_PASSWORD`、`MYSQL_PASSWORD`、`JWT_SECRET` 三行（Gemini Key 等其他設定不動）。
7. 重新啟動服務。

- 換了 JWT_SECRET 後，所有玩家要重新登入一次（帳號與紀錄都還在）。不想換可以加 `-KeepJwt`。
- 任何一步失敗都會停下並說明；改密碼之前失敗的話 `.env` 不會變。
- 確認一切正常後，可以刪除 `.env.bak_*`（裡面是舊密碼；已列入 .gitignore）。
- 如果另外用 `mvnw spring-boot:run` 開著開發用後端，也要重開才會讀到新密碼。

## 備份與還原
```powershell
# 備份（輸出到 deploy\backups\truth_files_時間.sql，約 130 MB；已列入 .gitignore）
powershell -ExecutionPolicy Bypass -File deploy\backup-db.ps1
```
還原（會覆蓋目前資料庫的同名資料表，請先確認）：
```powershell
docker cp deploy\backups\truth_files_YYYYMMDD_HHMMSS.sql truth-files-db:/tmp/restore.sql
docker exec -it truth-files-db sh -c 'mysql -uroot -p < /tmp/restore.sql'   # 依提示輸入 .env 的 MYSQL_ROOT_PASSWORD
docker exec truth-files-db rm /tmp/restore.sql
```
2026-12-15 已實測：把備份還原到一個全新的 MySQL 容器，交通事故 403,393 筆、案件 TF-001／TF-002、查證題 3 題都完整。

## 排行榜示範資料
```powershell
powershell -ExecutionPolicy Bypass -File deploy\demo-data.ps1           # 新增 46 位示範玩家（重複執行不會重複）
powershell -ExecutionPolicy Bypass -File deploy\demo-data.ps1 -Remove   # 全部移除
```
只會動到 `users.is_demo = TRUE` 的帳號，執行前後會自動核對真實玩家與交通事故筆數。示範玩家不是真人，報告中請註明「排行榜含示範資料」。空資料庫不會自動建立示範玩家。

## 升級既有資料庫（Phase 11）
已有資料卷時，新的資料表不會自動建立。先備份，再依序執行 `database/migrations/V11_01`、`V11_02`、`V11_03` 與 `database/seed_locked_cases.sql`，最後用 `start.ps1` 重新建置。

## 在另一台電腦從零開始
1. 安裝 Docker Desktop，`git clone` 專案，複製 `.env.example` 為 `.env` 並填入強密碼與 Gemini Key。
2. 執行 `deploy\start.ps1`。資料卷是空的，MySQL 會自動執行 `schema.sql`、`seed_tf001.sql`、`seed_tf002.sql`、`seed_locked_cases.sql`（兩個可玩案件與 6 個封存檔案都會建立）。
3. **交通事故資料不會自動匯入**（原始檔約數百 MB，不放在 Git）。兩種方式擇一：
   - 用備份還原（見上節），最快。
   - 依 [DATA_SOURCES.md](DATA_SOURCES.md) 與 `data-pipeline/README.md` 下載警政署開放資料並匯入（需要 Python）。
4. 沒有交通事故資料時遊戲仍可玩 TF-001；TF-002 的查證題需要資料才能答對。

## 疑難排解
| 狀況 | 原因與處理 |
|---|---|
| `start.ps1` 說 Docker 沒有在執行 | 開啟 Docker Desktop，等它顯示 Engine running 再執行 |
| 埠 8080 或 3307 被占用 | 另一個後端或 MySQL 正在使用。關掉它，或在 `.env` 設 `BACKEND_HOST_PORT`／`MYSQL_HOST_PORT` 換埠（只影響本機存取） |
| 埠 8088 被占用 | 在 `.env` 設 `WEB_PORT=其他埠`，防火牆規則也要改成同一個埠 |
| 平板打不開 | 同一個 Wi-Fi？防火牆規則？網路類型是私人網路？電腦有沒有睡眠？部分學校／公司 Wi-Fi 會阻擋裝置互連（AP 隔離），可改用手機熱點 |
| 後端一直重啟 | `docker compose -f deploy/docker-compose.yml logs backend`；常見是 `.env` 的資料庫密碼和資料庫不一致（見「更換資料庫密碼」） |
| AI 沒有回應 | `.env` 的 `AI_PROVIDER=gemini` 且 `GEMINI_API_KEY` 正確；Gemini 暫時無法使用時 APP 會顯示「AI 暫時無法使用」，不扣次數 |
| 在專案資料夾直接 `flutter build web` 失敗（ShaderCompilerException） | 專案路徑有中文（桌面），Flutter 的著色器編譯器不支援。用 Docker 建置（start.ps1）就沒有這個問題；或用 `--output` 輸出到英文路徑 |

## 學校 VM（待確認）
> 待確認學校是否提供 VM、作業系統與網路規則後補上。預計流程：VM 安裝 Docker → clone 專案 → 建立 `.env` → 依「從零開始」啟動並還原資料 → 開放 VM 的 8088 → 平板以 `http://<VM-IP>:8088` 連線。
