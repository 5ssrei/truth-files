# REST API

> 狀態：待 Phase 3 完成後補齊。以下為規劃的端點。

| 方法 | 路徑 | 說明 |
|---|---|---|
| POST | /api/auth/register | 註冊 |
| POST | /api/auth/login | 登入，回傳 JWT |
| GET | /api/cases | 案件列表 |
| GET | /api/cases/{id} | 案件背景 |
| POST | /api/cases/{id}/start | 開始案件 |
| GET | /api/cases/{id}/suspects | 嫌疑犯（不含機密欄位） |
| GET | /api/cases/{id}/evidence | 可調查證據 |
| POST | /api/progress/{pid}/investigate | 調查現場／取得證據 |
| GET | /api/progress/{pid}/inventory | 證據背包 |
| POST | /api/progress/{pid}/dialogue | AI 嫌疑犯對話 |
| POST | /api/progress/{pid}/analyze | AI 證據分析 |
| POST | /api/progress/{pid}/hint | AI 偵探提示 |
| POST | /api/progress/{pid}/accuse | 指認兇手 |
| GET | /api/leaderboard | 排行榜 |
| GET | /api/me | 個人資料與遊戲紀錄 |
| GET | /api/stats/traffic | 交通事故統計（背景分析） |
