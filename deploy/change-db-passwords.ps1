# Truth Files：把 MySQL 密碼（root、truth_user）與 JWT_SECRET 換成隨機強密碼，資料完全保留
# 用法（專案根目錄）：powershell -ExecutionPolicy Bypass -File deploy\change-db-passwords.ps1
#
# 為什麼不能只改 .env：MySQL 的密碼只在「資料卷第一次建立」時從 .env 設定，之後改 .env 不會改到資料庫，
# 反而會讓後端登不進去。所以要「在資料庫裡改密碼」，再把同樣的新密碼寫進 .env。
#
# 步驟：1 先備份資料庫 → 2 產生 32 字元隨機密碼（不顯示）→ 3 備份 .env 為 .env.bak_時間
#       → 4 在資料庫裡改密碼 → 5 用新密碼驗證登入與資料筆數 → 6 寫入 .env → 7 重新啟動後端
# 任何一步失敗都會停下，.env 保持原樣；失敗時請看畫面上的說明。
param(
    [switch]$KeepJwt,          # 不換 JWT_SECRET（換了的話，所有玩家要重新登入一次）
    [switch]$SkipBackup,       # 已經自己備份過
    [switch]$NoRestart,        # 不自動重新啟動 compose 服務
    [string]$EnvPath,          # 測試用：指定其他 .env
    [string]$Container         # 測試用：指定其他 MySQL 容器
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
if ($EnvPath) { $EnvFile = (Resolve-Path $EnvPath).Path }
if ($Container) { $DbContainer = $Container }

function New-StrongSecret([int]$length = 32) {
    # 只用英數字：不會被 .env、SQL 或 JDBC 誤判；32 字元 ≈ 190 bits
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789'.ToCharArray()
    $bytes = New-Object byte[] ($length * 2)
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $sb = New-Object System.Text.StringBuilder
    foreach ($b in $bytes) {
        if ($b -lt (256 - (256 % $chars.Length))) { [void]$sb.Append($chars[$b % $chars.Length]) }
        if ($sb.Length -eq $length) { break }
    }
    if ($sb.Length -lt $length) { return New-StrongSecret $length }
    return $sb.ToString()
}

function Invoke-Mysql([string]$user, [string]$password, [string]$sql) {
    # 密碼經 MYSQL_PWD 環境變數、SQL 經 stdin 傳入，不出現在指令列與畫面上
    $env:MYSQL_PWD = $password
    try {
        $out = $sql | docker exec -i -e MYSQL_PWD $DbContainer mysql "-u$user" -N -B 2>&1
        return @{ ok = ($LASTEXITCODE -eq 0); out = ($out | Out-String) }
    } finally { Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue }
}

$dbUser = Get-EnvValue 'MYSQL_USER' 'truth_user'
$dbName = Get-EnvValue 'MYSQL_DATABASE' 'truth_files'
$oldRoot = Get-EnvValue 'MYSQL_ROOT_PASSWORD'
if (-not $oldRoot) { throw '.env 沒有 MYSQL_ROOT_PASSWORD' }
if ($dbUser -notmatch '^[A-Za-z0-9_]+$') { throw 'MYSQL_USER 只能是英數字與底線' }

Write-Host '[1/7] 確認目前的 root 密碼可以登入...'
$r = Invoke-Mysql 'root' $oldRoot "SELECT COUNT(*) FROM $dbName.open_traffic_accidents;"
if (-not $r.ok) { throw '用 .env 目前的 MYSQL_ROOT_PASSWORD 登不進資料庫，請先確認 .env 與資料庫一致（沒有做任何變更）' }
$before = $r.out.Trim()
Write-Host "      目前交通事故資料：$before 筆"

if (-not $SkipBackup) {
    Write-Host '[2/7] 備份資料庫...'
    & (Join-Path $PSScriptRoot 'backup-db.ps1')
} else { Write-Host '[2/7] 略過備份（-SkipBackup）' }

Write-Host '[3/7] 產生新的隨機密碼（不會顯示）...'
$newRoot = New-StrongSecret 32
$newUser = New-StrongSecret 32
$newJwt = New-StrongSecret 64

$bak = "$EnvFile.bak_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
Copy-Item $EnvFile $bak
Write-Host "[4/7] 已備份 .env → $(Split-Path -Leaf $bak)（含舊密碼，不會被提交；確認一切正常後可刪除）"

Write-Host '[5/7] 在資料庫裡更改密碼...'
$sql = @"
ALTER USER '$dbUser'@'%' IDENTIFIED BY '$newUser';
ALTER USER IF EXISTS 'root'@'localhost' IDENTIFIED BY '$newRoot';
ALTER USER 'root'@'%' IDENTIFIED BY '$newRoot';
FLUSH PRIVILEGES;
"@
$r = Invoke-Mysql 'root' $oldRoot $sql
if (-not $r.ok) {
    throw "資料庫改密碼失敗，.env 沒有變更。錯誤：$($r.out -replace '(?i)identified by ''[^'']*''', 'IDENTIFIED BY ***')"
}

Write-Host '[6/7] 用新密碼驗證...'
$r1 = Invoke-Mysql 'root' $newRoot 'SELECT 1;'
$r2 = Invoke-Mysql $dbUser $newUser "SELECT COUNT(*) FROM $dbName.open_traffic_accidents;"
if (-not ($r1.ok -and $r2.ok)) {
    # 新密碼已生效但驗證失敗：把新密碼寫進另一個檔，避免被鎖在外面
    $rescue = "$EnvFile.new_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    "MYSQL_ROOT_PASSWORD=$newRoot`nMYSQL_PASSWORD=$newUser" | Set-Content -Path $rescue -Encoding UTF8
    throw "新密碼驗證失敗。新密碼已存到 $(Split-Path -Leaf $rescue)（不會被提交），舊 .env 未變更；請把訊息貼給開發者處理。"
}
$after = $r2.out.Trim()
if ($after -ne $before) { throw "資料筆數不一致（$before → $after），請停止並檢查" }

# 只改這三行，其他內容（含 Gemini Key）原封不動；保持 UTF-8（無 BOM）
$lines = [System.IO.File]::ReadAllLines($EnvFile, [System.Text.Encoding]::UTF8)
$set = @{ 'MYSQL_ROOT_PASSWORD' = $newRoot; 'MYSQL_PASSWORD' = $newUser }
if (-not $KeepJwt) { $set['JWT_SECRET'] = $newJwt }
$done = @{}
$lines = foreach ($l in $lines) {
    $m = [regex]::Match($l, '^\s*([A-Z_]+)\s*=')
    if ($m.Success -and $set.ContainsKey($m.Groups[1].Value)) { $done[$m.Groups[1].Value] = $true; "$($m.Groups[1].Value)=$($set[$m.Groups[1].Value])" } else { $l }
}
$lines = @($lines) + @($set.Keys | Where-Object { -not $done.ContainsKey($_) } | ForEach-Object { "$_=$($set[$_])" })
[System.IO.File]::WriteAllLines($EnvFile, [string[]]$lines, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "      .env 已更新（MYSQL_ROOT_PASSWORD、MYSQL_PASSWORD$(if (-not $KeepJwt) { '、JWT_SECRET' })）；交通事故資料仍為 $after 筆。"

if (-not $NoRestart -and -not $EnvPath) {
    Write-Host '[7/7] 重新啟動服務，讓後端讀到新密碼...'
    Invoke-Compose up -d
    if ($LASTEXITCODE -ne 0) { throw 'docker compose up 失敗，請執行 deploy\start.ps1' }
} else { Write-Host '[7/7] 略過重新啟動' }

Write-Host ''
Write-Host '完成。新密碼只存在 .env，畫面上沒有顯示。' -ForegroundColor Green
if (-not $KeepJwt) { Write-Host '因為換了 JWT_SECRET，所有玩家需要重新登入一次（帳號與紀錄都還在）。' }
Write-Host '若另外用 mvnw spring-boot:run 開著開發用後端，也要重開它才會讀到新密碼。'
