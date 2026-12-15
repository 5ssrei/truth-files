# 真相檔案：AI 推理偵探（Truth Files – AI Detective）

Flutter 手機／平板偵探推理遊戲。玩家調查現場、收集證據、與 AI 嫌疑犯對話，並指認兇手。
後端使用 Spring Boot + MySQL 8，AI 由後端呼叫 Google Gemini API，並整合台灣政府開放資料（警政署道路交通事故 A1／A2）做統計背景分析。

> 目前進度：**Phase 1–2 完成（專案架構、文件、資料庫設計）**。其餘階段請見 [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)。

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
| 關聯式資料庫 | MySQL 8，17 張資料表（見 docs/ERD.md） |
| 網路連線版 | APP ⇄ REST API ⇄ MySQL |
| AI 功能 | 嫌疑犯對話、證據矛盾分析、偵探提示 |
| 20 萬筆公開資料 | 警政署 A1／A2 → `open_traffic_accidents` |
| GitHub | 本 Repository |
| VM 部署 | Docker Compose |

## 安全原則
- 真兇答案存放於 `case_solutions`，只有後端可讀，API 不回傳給一般玩家。
- `GEMINI_API_KEY`、資料庫密碼只放 `.env`（已列入 `.gitignore`）。
- 交通事故資料僅用於統計與背景分析，不冒充真實命案。

## 快速開始（Phase 9 完成後適用）
```bash
cp .env.example .env     # 填入密碼與 Gemini Key
docker compose -f deploy/docker-compose.yml up -d
```
目前可先驗證資料庫：
```bash
mysql -u root -p -e "CREATE DATABASE truth_files CHARACTER SET utf8mb4;"
mysql -u root -p truth_files < database/schema.sql
```

## 文件
- [DEVELOPMENT_PLAN.md](DEVELOPMENT_PLAN.md)
- [docs/ERD.md](docs/ERD.md)
- [docs/API.md](docs/API.md)
- [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)
- [docs/USER_GUIDE.md](docs/USER_GUIDE.md)

- [CLAUDE.md](CLAUDE.md)（給 Claude Code 的專案說明）
- [docs/UI_DESIGN.md](docs/UI_DESIGN.md)（介面設計規格）
