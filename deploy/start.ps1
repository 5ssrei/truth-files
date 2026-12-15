# Truth Files：一鍵啟動（資料庫＋後端＋網頁版），完成後印出電腦與平板要開的網址
# 用法（專案根目錄）：powershell -ExecutionPolicy Bypass -File deploy\start.ps1
# 參數：-Mock 用模擬 AI（不呼叫 Gemini，測試用）；-NoBuild 不重新建置映像
param([switch]$Mock, [switch]$NoBuild)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

docker info --format '{{.ServerVersion}}' *> $null
if ($LASTEXITCODE -ne 0) { throw 'Docker 沒有在執行，請先開啟 Docker Desktop' }

$files = @('-f', $ComposeFile)
if ($Mock) { $files += @('-f', (Join-Path $PSScriptRoot 'docker-compose.mock.yml')) }
$upArgs = @('up', '-d')
if (-not $NoBuild) { $upArgs += '--build' }

Write-Host '啟動中（第一次建置需要下載映像，可能要 10 分鐘以上）...'
docker compose --env-file $EnvFile @files @upArgs
if ($LASTEXITCODE -ne 0) { throw 'docker compose up 失敗' }

Write-Host '等待後端就緒（載入 40 萬筆資料約需 10–30 秒）...'
$deadline = (Get-Date).AddMinutes(5)
do {
    Start-Sleep -Seconds 3
    $state = docker inspect -f '{{.State.Health.Status}}' truth-files-web 2>$null
} while ($state -ne 'healthy' -and (Get-Date) -lt $deadline)
if ($state -ne 'healthy') { throw '網頁服務沒有在 5 分鐘內就緒，請執行：docker compose -f deploy/docker-compose.yml logs backend' }

$port = Get-EnvValue 'WEB_PORT' '8088'
Write-Host ''
Write-Host '=== 啟動完成 ===' -ForegroundColor Green
Write-Host "這台電腦：http://localhost:$port"
$ips = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.)' -and $_.InterfaceAlias -notmatch 'vEthernet|WSL|Docker|Loopback' -and $_.PrefixOrigin -ne 'WellKnown' }
foreach ($ip in $ips) { Write-Host ("同一個 Wi-Fi 的平板：http://{0}:{1}（{2}）" -f $ip.IPAddress, $port, $ip.InterfaceAlias) }

$rule = Get-NetFirewallRule -DisplayName 'Truth Files 8088' -ErrorAction SilentlyContinue
if (-not $rule) {
    Write-Host ''
    Write-Host '平板連不上時：Windows 防火牆還沒開放 8088。請用「系統管理員」開 PowerShell 執行：' -ForegroundColor Yellow
    Write-Host "  New-NetFirewallRule -DisplayName 'Truth Files 8088' -Direction Inbound -Protocol TCP -LocalPort $port -Action Allow -Profile Private"
    Write-Host '  （並確認 Wi-Fi 的網路類型是「私人網路」）'
}
if ($Mock) { Write-Host '注意：目前是模擬 AI（-Mock），嫌疑犯回覆是固定句子。' -ForegroundColor Yellow }
