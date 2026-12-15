# REST API

> 狀態：Phase 3 完成，Phase 5 新增 hints／solution（2026-12-15）。AI 相關端點（dialogue／analyze）於 Phase 6 實作，目前回傳 501。
> Base URL：`http://<host>:8080/api`。需登入的端點請帶 `Authorization: Bearer <token>`。
> 錯誤格式一律為 `{"status":404,"error":"Not Found","message":"找不到案件","timestamp":"..."}`。

| 方法 | 路徑 | 登入 | 說明 |
|---|---|---|---|
| POST | /api/auth/register | 否 | 註冊 `{username,email,password,displayName}` → 201 + token |
| POST | /api/auth/login | 否 | 登入 `{username,password}`（username 可填 Email）→ token |
| GET | /api/cases | 否 | 已發布案件列表 |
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
| POST | /api/progress/{pid}/dialogue | 是 | AI 嫌疑犯對話（Phase 6，目前 501） |
| POST | /api/progress/{pid}/analyze | 是 | AI 證據分析（Phase 6，目前 501） |
| GET | /api/leaderboard | 否 | 全站排行；`?caseId=1` 為單一案件排行；`limit` 1–100 |
| GET | /api/me | 是 | 個人資料與遊戲紀錄 |
| GET | /api/stats/traffic | 否 | 交通事故統計（年度／縣市／時段／肇因） |

## 遊戲規則（後端實作）
- 分數 = 500 + 已取得關鍵證據分數 − 50 × 提示次數 − 100 × 先前錯誤指認次數，限制在 0～案件 max_score。
- 每案最多指認 3 次，錯 3 次 → FAILED（0 分，不揭露答案）。
- 指認正確（SOLVED）時回應的 `solution` 才會有值（兇手、動機、手法、explanation），其餘情況為 null。
- 他人的進度一律回 404；結案後調查／提示／指認回 409。

## 狀態碼
200／201 成功、400 參數錯誤、401 未登入或 token 無效、404 不存在、409 狀態衝突、501 尚未實作。
