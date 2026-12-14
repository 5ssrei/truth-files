# Phase 3 完成報告（2026-12-15）

## 環境
| 工具 | 狀態 |
|---|---|
| Java | JDK 25（Temurin）；專案以 `--release 17` 編譯，JDK 17 以上皆可執行 |
| Maven | 不需安裝，使用 `backend/mvnw.cmd`（Maven 3.9.16） |
| Docker | Docker Desktop 29.10.1 ✅（命令列位於 `%LOCALAPPDATA%\Programs\DockerDesktop\resources\bin`，新開的終端機才會在 PATH 中） |
| MySQL | 使用 Docker `mysql:8.4`（8.4.13）。本機 MySQL 9.5 未使用、未更動 |
| Flutter | 未安裝（Phase 4 需要） |
| Python | 3.9.5（Phase 7 前建議升級到 3.11+） |

## schema.sql 驗證（MySQL 8.4.13）
- `schema.sql` 無錯誤，建立 17 張表；可重複執行（先 DROP 再 CREATE）。
- 產生欄位（occurred_year／occurred_hour）、CHECK 約束（difficulty 1–5）實測有效。
- `queries.sql` 全部 20 段在設定參數與測試資料後可完整執行；#20 Transaction 計分結果正確（650 分）。
- 發現：直接執行 `queries.sql` 而未設定 `@progress_id` 等參數時，#20 會因 NULL 失敗——屬於範例參數未給值，不是語法錯誤，因此未修改檔案。
- **schema.sql 不需修正。**

## 後端（backend/）
- Spring Boot 4.1.3、Hibernate 7、Spring Security 7（JWT＋BCrypt）、分層 controller／service／repository／dto。
- 端點與規則見 `docs/API.md`。
- 指認計分、調查取證、提示：`@Transactional`＋`SELECT ... FOR UPDATE` 鎖定進度列。
- 機密保護：DTO 不含 secret_notes／ai_persona_prompt／關鍵證據旗標／分數；只有 SOLVED 才回傳解答。
- `deploy/docker-compose.yml`：MySQL 8.4，對外 3307，首次啟動自動載入 schema.sql。

## 測試結果（`cd backend && mvnw.cmd verify`）
| 類別 | 測試 | 結果 |
|---|---|---|
| 單元 | ScoringServiceTest（4）、JwtServiceTest（4） | 通過 |
| 防護 | DtoSecretFieldGuardTest（2）：掃描所有 DTO 不得含機密欄位 | 通過 |
| Web | SecurityWebTest（6）：401／400／501、偽造 token | 通過 |
| 整合 | SchemaIT（3）：17 表、產生欄位、CHECK、完整 queries.sql | 通過 |
| 整合 | GameFlowIT（5）：完整流程、3 次錯誤→FAILED、越權存取 404、6 執行緒同時指認只成功 1 次、交通統計 | 通過 |
| **合計** | **24 個，0 失敗，0 略過** | |

另以 docker-compose 啟動 MySQL＋實際執行 jar，用 curl 走完 註冊→開案→提示→調查→指認→個人紀錄→統計，結果正確（測試完已刪除暫時資料庫）。

## 注意事項
- 你的 `.env` 仍是範本的 `change_me...` 密碼。正式啟動 `docker compose` 前請改成自己的密碼與至少 32 字元的 `JWT_SECRET`，並新增 `DB_HOST=localhost`、`DB_PORT=3307`、`MYSQL_HOST_PORT=3307`（見 `.env.example`）。
- 用 `mysql` 命令列匯入含中文的 SQL 時要加 `--default-character-set=utf8mb4`，否則中文會變亂碼。
- 測試用種子資料（`backend/src/test/resources/it-seed.sql`）只存在於測試的暫時資料庫，不是正式案件，也不是公開資料。

## 未完成（留給後續階段）
- 正式案件種子資料（Phase 5）。
- AI 對話／分析／輸出驗證、dialogue_sessions／dialogue_messages 的 entity（Phase 6）。
- 20 萬筆公開資料匯入（Phase 7）。
- backend 的 Docker 映像與 compose 服務（Phase 9）。
- 尚未 git commit（等待確認）。
