# 公開資料來源與授權

## 道路交通事故（A1／A2）
| 項目 | 內容 |
|---|---|
| 資料集 | 114年傷亡道路交通事故資料 |
| 提供機關 | 內政部警政署 |
| 資料集頁面 | https://data.gov.tw/dataset/177136 |
| 詮釋資料 API | https://data.gov.tw/api/v2/rest/dataset/177136 |
| 下載網址 | 見 `data-pipeline/sources.json`（opdadm.moi.gov.tw，ZIP，約 43 MB） |
| 授權 | 政府資料開放授權條款－第1版（https://data.gov.tw/license） |
| 資料集上架／更新 | 2026-03-06 上架，2026-08-05 更新（下載日 2026-12-15） |
| 下載檔 SHA-256 | `2a8e32266708fba9bd9764cefc07717ded978f65bae834c3b6795a992d04fbc7` |

- 定義（資料集說明）：
  - A1 類：造成人員當場或 24 小時內死亡的交通事故。
  - A2 類：造成人員受傷，或超過 24 小時後死亡的交通事故。
- 授權條款第三條第二款規定，使用者必須依附件的「顯名聲明」標示原資料提供機關，否則視為自始未取得授權。
- APP 或報告中使用這份資料時，必須附上下列顯名聲明（APP「交通檔案」頁底部與 `/api/stats/traffic` 的 `sources[].attribution` 已實作）：

> 內政部警政署 114年傷亡道路交通事故資料
> 此開放資料依政府資料開放授權條款 (Open Government Data License) 進行公眾釋出，使用者於遵守本條款各項規定之前提下，得利用之。
> 政府資料開放授權條款：https://data.gov.tw/license

## 曾評估但未使用
| 資料集 | 原因 |
|---|---|
| https://data.gov.tw/dataset/12197 歷史交通事故資料（102–110 年） | 114 年資料已超過 20 萬筆；警政署說明 106 年以前的資料可能不完整 |
| https://data.gov.tw/dataset/172969 113年、https://data.gov.tw/dataset/161199 111年 | 同一系列的資料集，之後需要多年度比較時可以用同一個程式匯入（在 sources.json 加入即可） |
| https://data.gov.tw/dataset/12818 即時交通事故資料(A1類) | 不是最終審核結果 |
