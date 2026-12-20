# 真相檔案：AI 推理偵探（Truth Files – AI Detective）

Flutter 手機／平板偵探推理遊戲。玩家調查現場、收集證據、與 AI 嫌疑犯對話，並指認兇手。
後端使用 Spring Boot + MySQL 8，AI 由後端呼叫 Google Gemini API，並整合台灣政府開放資料（警政署道路交通事故 A1／A2）做統計背景分析。

> 目前進度：**Phase 1–10 完成**（後端、APP、AI 審問、40 萬筆交通事故資料、效能測試、遊戲內警政資料庫與案件 TF-002、Docker 一鍵啟動網頁版）。學校 VM 部署待確認，詳見 [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)。
   
## 技術架構
| 層級 | 技術 |
|---|---|
| APP | Flutter + Dart（手機／平板響應式） |
| 後端 | Java 17 + Spring Boot 3（REST API，Controller / Service / Repository / DTO） |
| 資料庫 | MySQL 8 |
| AI | Google Gemini API（只在後端呼叫） |
| 資料處理 | Python 3（下載、清洗、去重、匯入） |
| 部署 | Docker Compose（支援 VM） |

## 專案結構
```
truth-files/
├── app/            Flutter APP
├── backend/        Spring Boot API
├── data-pipeline/  Python 公開資料處理
├── database/       schema.sql、queries.sql
├── deploy/         Docker Compose 與部署腳本
└── docs/           ERD、API、部署、使用說明
```

## 學校要求對照
| 要求 | 對應 |
|---|---|
| 手機／平板 APP | Flutter 響應式介面 |
| 關聯式資料庫 | MySQL 8，20 張資料表（見 docs/ERD.md） |
| 網路連線版 | APP ⇄ REST API ⇄ MySQL |
| AI 功能 | 嫌疑犯對話、證據矛盾分析、偵探提示 |
| 20 萬筆公開資料 | 警政署 A1／A2 → `open_traffic_accidents` |
| GitHub | 本 Repository |
| VM 部署 | Docker Compose |

## 安全原則
- 真兇答案存放於 `case_solutions`，只有後端可讀，API 不回傳給一般玩家。
- `GEMINI_API_KEY`、資料庫密碼只放 `.env`（已列入 `.gitignore`）。
- 交通事故資料僅用於統計與背景分析，不冒充真實命案；遊戲內警政資料庫只顯示統計，不顯示任何一件事故的地點，少於 3 件不顯示確切數字。

## 快速開始（網頁版，在自己的電腦一鍵啟動）
需要 Docker Desktop。在專案根目錄的 PowerShell：
```powershell
copy .env.example .env      # 填入強密碼與 Gemini Key（.env 不可提交）
powershell -ExecutionPolicy Bypass -File deploy\start.ps1
```
- 電腦開 `http://localhost:8088`；同一個 Wi-Fi 的平板開畫面上印出的 `http://<電腦 IP>:8088`（防火牆設定見 DEPLOYMENT.md）。
- 停止：`deploy\stop.ps1`（資料保留；**不要**用 `docker compose down -v`）。
- 換密碼、備份還原、匯入交通事故資料：見 [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)；玩法見 [docs/USER_GUIDE.md](docs/USER_GUIDE.md)。

## 排行榜含示範資料
排行榜中有 46 位**示範玩家**（`users.is_demo = TRUE`，帳號 `demo_01`～`demo_46`），是為了展示名次而建立，**不是真人，也不是真實遊玩紀錄**；帳號無法登入。分數依遊戲的計分公式算出。報告引用排行榜時請註明「排行榜含示範資料」。
- 新增：`powershell -ExecutionPolicy Bypass -File deploy\demo-data.ps1`
- 移除：`powershell -ExecutionPolicy Bypass -File deploy\demo-data.ps1 -Remove`（不影響真實玩家與交通事故資料）

## 文件
- [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)
- [docs/ERD.md](docs/ERD.md)
- [docs/API.md](docs/API.md)
- [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)
- [docs/USER_GUIDE.md](docs/USER_GUIDE.md)

- [docs/UI_DESIGN.md](docs/UI_DESIGN.md)（介面設計規格）
