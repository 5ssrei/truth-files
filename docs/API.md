# REST API

> 狀態：Phase 3 完成，Phase 5 新增 hints／solution（2026-12-15）。Phase 6 新增 AI 端點（Gemini，只在後端呼叫）。Phase 9 新增警政資料庫與查證任務。
> Base URL：Docker 部署為 `http://<電腦 IP>:8088/api`（經 nginx）；開發時直連 `http://localhost:8080/api`。需登入的端點請帶 `Authorization: Bearer <token>`。
> 錯誤格式一律為 `{"status":404,"error":"Not Found","message":"找不到案件","timestamp":"..."}`。

| 方法 | 路徑 | 登入 | 說明 |
|---|---|---|---|
| POST | /api/auth/register | 否 | 註冊 `{username,email,password,displayName}` → 201 + token |
| POST | /api/auth/login | 否 | 登入 `{username,password}`（username 可填 Email）→ token |
| GET | /api/cases | 否 | 案件列表。`status`：`PUBLISHED` 可遊玩；`LOCKED` 為封存檔案，排在後面，`location`、`maxScore` 為 null |
| GET | /api/cases/{id} | 否 | 案件背景 |
| GET | /api/cases/{id}/suspects | 否 | 嫌疑犯公開資料（不含 secret_notes、ai_persona_prompt） |
| GET | /api/cases/{id}/evidence | 否 | 可調查地點與證據數量（不含證據內容） |
| POST | /api/cases/{id}/start | 是 | 開始案件（已開始則回傳原進度）→ ProgressDto |
| GET | /api/progress/{pid} | 是 | 進度、分數、剩餘指認次數 |
| POST | /api/progress/{pid}/investigate | 是 | `{location}` 調查地點，取得該處證據（Transaction） |
| GET | /api/progress/{pid}/inventory | 是 | 證據背包 |
| POST | /api/progress/{pid}/hint | 是 | 偵探提示（已解鎖線索），每次 −50 分；無新提示回 409 |
| GET | /api/progress/{pid}/hints | 是 | 已使用過的提示（依使用順序） |
| POST | /api/progress/{pid}/accuse | 是 | `{caseSuspectId,reasoning}` 指認兇手（Transaction + 列鎖定） |
| GET | /api/progress/{pid}/solution | 是 | 破案後重新查看解答；未破案（含 FAILED）回 409 |
| GET | /api/progress/{pid}/board-links | 是 | 線索牆紅線 `[{caseEvidenceId,caseSuspectId}]`（玩家自己連的，不影響計分） |
| PUT | /api/progress/{pid}/board-links/{caseEvidenceId}/{caseSuspectId} | 是 | 新增紅線（冪等，204）；證據未取得或嫌疑犯不屬於本案回 400 |
| DELETE | /api/progress/{pid}/board-links/{caseEvidenceId}/{caseSuspectId} | 是 | 移除紅線（冪等，204） |
| POST | /api/progress/{pid}/dialogue | 是 | AI 審問 `{caseSuspectId,message(≤200字),presentedEvidenceId?}` → `{question,reply,questionsLeft}` |
| GET | /api/progress/{pid}/dialogue/{caseSuspectId} | 是 | 與該嫌疑犯的對話紀錄 `{messages[],questionsLeft}`（只含 PLAYER／SUSPECT） |
| POST | /api/progress/{pid}/analyze | 是 | AI 證據分析 `{caseEvidenceIds:[2～3 件已取得證據]}` → `{analysis,analysesLeft}`，不扣分 |
| GET | /api/progress/{pid}/analyze | 是 | 剩餘分析次數 `{analysesLeft}` |
| GET | /api/leaderboard | 否 | 全站排行；`?caseId=1` 為單一案件排行；`limit` 1–100。含示範玩家（見 DEPLOYMENT.md） |
| GET | /api/me | 是 | 個人資料與遊戲紀錄 |
| GET | /api/stats/traffic | 否 | 交通事故統計（年度／縣市／時段／肇因），附資料來源與顯名聲明 |
| GET | /api/police-db/options | 是 | 警政資料庫可選條件（年度、事故類別、縣市、天候、道路、事故類型、肇因、分組方式）＋ minCell ＋ sources |
| POST | /api/police-db/query | 是 | `{filter:{year?,accidentClass?,county?,month?,hourFrom?,hourTo?,weather?,roadType?,accidentType?,primaryCause?},groupBy?,progressId?}` → 只回統計；每人每分鐘 30 次（429） |
| GET | /api/progress/{pid}/data-checks | 是 | 本案查證任務 `{checks[],completed,total,sources}`（不含答案與計算方式） |
| POST | /api/progress/{pid}/data-checks/{checkId} | 是 | `{answer}` 送出查證；答對解鎖證據（Transaction + 列鎖定） |

### 封存檔案（LOCKED）
TF-003～TF-008 只在列表顯示公開摘要。對封存案件呼叫詳情、嫌疑犯、證據、開案、單一案件排行，或任何以其進度操作的 API（指認、查證、審問等），一律回 **423** `此檔案尚未解密`。

### 交通統計回應（`/api/stats/traffic`）
- `totalRows`、`earliest`、`latest`、`byYear[]`（year、accidentClass、accidents、deaths、injuries）、`byCounty[]`（county、accidents、avgCasualty）、`byHour[]`（hour、accidents）、`topCauses[]`（前 10：cause、accidents）。
- `sources[]`：datasetName、agency、sourceUrl、licenseName、licenseUrl、`attribution`（顯名聲明，每行一個字串）。**顯示這些統計時必須同時顯示 attribution**（政府資料開放授權條款）。
- `computedAt`：統計計算時間。結果快取在後端記憶體，匯入新批次後下一次請求會自動重算。

### 警政資料庫（Phase 9）
- 回應：`description`、`accidents`、`deaths`、`injuries`、`suppressed`、`sharePercent`／`shareBase`（占同年度全部事故）、`groupBy`／`groupByLabel`、`groups[]`（label、accidents、deaths、injuries、suppressed、sharePercent）、`totalGroups`、`groupsTruncated`（最多 20 組）、`minCell`、`sources[]`（含顯名聲明）。
- **只回統計**：不回傳地點、行政區、座標、精確時間或事故編號。1～2 件（少於 `minCell`=3）時數字為 null、`suppressed=true`，APP 顯示「少於 3 件」；0 件照常顯示 0。
- 條件只接受選項清單中的值（白名單），時段 0–23 且起 ≤ 迄，否則 400。帶 `progressId` 時寫入調查紀錄（POLICE_DB_QUERY）。
- 查證答案：INTEGER 須完全相同（可含千分位逗號）；PERCENT 允許題目設定的誤差（TF-002 為 ±0.1）；CATEGORY 從選單擇一（並列第一都算對）。答案格式錯誤回 400 且不計次；答錯不扣分。正確答案由後端在送出時即時用 SQL 從 `open_traffic_accidents` 計算，不存在資料庫或程式碼中。
- 有查證任務的案件，查證未全部完成前指認回 409「還缺少關鍵查證…」（不算一次指認）。

## 遊戲規則（後端實作）
- 分數 = 500 + 已取得關鍵證據分數 − 50 × 提示次數 − 100 × 先前錯誤指認次數，限制在 0～案件 max_score。
- 每案最多指認 3 次，錯 3 次 → FAILED（0 分，不揭露答案）。
- 指認正確（SOLVED）時回應的 `solution` 才會有值（兇手、動機、手法、explanation），其餘情況為 null。
- 他人的進度一律回 404；結案後調查／提示／指認回 409。

## 狀態碼
200／201 成功、400 參數錯誤、401 未登入或 token 無效、404 不存在、409 狀態衝突、501 尚未實作。

## AI 規則（Phase 6）
- AI 錯誤碼：400 出示／分析未取得的證據、404 不是本案嫌疑犯、409 案件已結束、429 次數用完、503 AI 暫時無法使用（不扣次數、不寫入紀錄）。
- 嫌疑犯的 prompt 只含：該嫌疑犯自己的設定、案件公開資訊、玩家「已取得」的證據；證據分析的 prompt 完全不含機密與解答。
- 後端驗證每則 AI 輸出：不得自稱 AI／洩漏設定、兇手不得認罪、任何人不得斷定兇手、不得提到未取得的證據或機密時間金額。違規時重新生成一次，仍違規改用固定回覆；被擋紀錄存為 SYSTEM 訊息，不回傳 APP。
- 用量：每則嫌疑犯回覆的 tokens 存在 dialogue_messages.tokens_used；審問與分析都寫入 investigation_logs。
