# data-pipeline：交通事故公開資料匯入

來源、授權與顯名聲明見 [`../docs/DATA_SOURCES.md`](../docs/DATA_SOURCES.md)，下載網址記錄在 `sources.json`。

## 需求
Python 3.9 以上，以及 `requests`、`pymysql`：
```
pip install requests pymysql
```
資料庫使用 Docker 的 mysql:8（`deploy/docker-compose.yml`，對外 3307），連線設定讀取專案根目錄的 `.env`。

## 使用（在專案根目錄執行）
```
python data-pipeline/import_traffic.py --download      # 下載官方 ZIP（約 43 MB）後匯入
python data-pipeline/import_traffic.py --dry-run       # 只清洗與統計，不寫入
python data-pipeline/import_traffic.py --verify-dedup  # 重新寫入後 ROLLBACK，確認新增 0 筆
python data-pipeline/test_import_traffic.py            # 單元測試（不需資料庫、網路）
```
- 原始檔存放在 `raw/`（不提交到 git）。
- 匯入報告輸出到 `reports/`（會提交）。

## 處理規則
- **一列 ≠ 一件事故**：原始資料每列是一位「當事者」。程式依下列欄位把同一事故的多列合併為一件：類別、發生日期時間、處理警局、發生地點、經緯度、死傷人數。
  - 同時同地若當事者順位又從 1 開始，視為另一件事故。
  - 順位重複的列仍併入同一事故，並記錄在報告中。
- **去重**：`record_hash` 是事故關鍵欄位的 SHA-256，資料表上有唯一鍵。另外，`data_import_batches.file_sha256` 也有唯一鍵，同一個檔案匯入成功後，再執行會直接略過。
- **拒絕**：以下列會被拒絕，並在報告中列出原因：
  - 檔尾說明列。
  - 日期或時間無效。
  - 事故類別不是 A1／A2。
  - 死傷人數格式錯誤。
- **清洗**：
  - 去除空白與全形空白。
  - 「台」統一為「臺」。
  - 從發生地點拆出縣市與鄉鎮市區。
  - 座標超出台灣範圍時設為空值，但事故本身保留。
  - 超過欄位長度的文字會截斷。
- **分批寫入**：每批 `IMPORT_BATCH_SIZE`（預設 5000）筆，每批各自 commit。失敗的批次會標成 FAILED；再執行一次會沿用同一個批次，並靠 record_hash 接續寫入。
- **資料來源**：只使用官方檔案，不產生或複製任何資料。
