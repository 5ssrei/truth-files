# perf：整合與效能測試（Phase 8–9）

| 程式 | 做什麼 | 需要後端 |
|---|---|---|
| `sql_benchmark.py` | queries.sql #13–#17 計時＋EXPLAIN ANALYZE，報告在 `results/sql_*.md` | 否（直接連 Docker MySQL） |
| `e2e_test.py` | 完整遊戲流程＋機密洩漏檢查＋統計與資料庫核對 | 是 |
| `e2e_tf002.py` | TF-002：用警政資料庫查出答案 → 3 題查證 → 指認；只回統計、少於 3 件、顯名聲明、機密檢查；20 人同時查詢的耗時 | 是 |
| `check_tf002.py` | 用 SQL 算出 TF-002 三題的現值，確認故事方向（假報告數字和真實資料不符）且查詢 < 500 ms | 否 |
| `load_test.py` | 多人負載（`--users`、`--duration`、`--ramp`）＋同時重複送出測試，報告在 `results/load_*.md` | 是 |

- 後端一定要用模擬 AI 啟動：`set AI_PROVIDER=mock`，**不要對真正的 Gemini 做壓測**。
- 預設連開發用後端 `http://localhost:8080/api`；測 Docker 部署（經 nginx）時設 `TF_API_BASE=http://localhost:8088/api`，並用 `deploy\start.ps1 -Mock` 啟動。
- 連線設定讀取專案根目錄 `.env`（不會印出密碼）。只連 Docker MySQL（3307）。
- 測試帳號以 `e2e_`、`load_` 開頭，結束後自動刪除。
- 套件：`pip install requests pymysql`。
- 結果說明見 `docs/PHASE8_PROGRESS.md`。
