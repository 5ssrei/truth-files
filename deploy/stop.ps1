# Truth Files：停止所有服務（資料保留）
# 用法（專案根目錄）：powershell -ExecutionPolicy Bypass -File deploy\stop.ps1
# 注意：不要執行 docker compose down -v，-v 會刪除資料卷（40 萬筆資料與玩家紀錄）。
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
Invoke-Compose stop
if ($LASTEXITCODE -ne 0) { throw 'docker compose stop 失敗' }
Write-Host '已停止。資料保留在 Docker 資料卷 deploy_db-data，下次執行 start.ps1 即可繼續。'
