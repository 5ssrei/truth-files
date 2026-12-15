# deploy/*.ps1 共用：讀 .env（不印出任何值）與固定名稱
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$EnvFile = Join-Path $ProjectRoot '.env'
$ComposeFile = Join-Path $PSScriptRoot 'docker-compose.yml'
$DbContainer = 'truth-files-db'

if (-not (Test-Path $EnvFile)) { throw "找不到 $EnvFile，請先複製 .env.example 為 .env 並填入密碼" }

function Get-EnvValue([string]$name, [string]$default = $null) {
    $line = Get-Content $EnvFile -Encoding UTF8 | Where-Object { $_ -match "^\s*$name\s*=" } | Select-Object -First 1
    if (-not $line) { return $default }
    $v = ($line -replace "^\s*$name\s*=\s*", '').Trim().Trim('"').Trim("'")
    if ($v -eq '') { return $default }
    return $v
}

function Invoke-Compose {
    # 一律帶 .env 與固定的 compose 檔；專案名稱在 compose 檔內固定為 deploy（沿用既有資料卷 deploy_db-data）
    docker compose --env-file $EnvFile -f $ComposeFile @args
}
