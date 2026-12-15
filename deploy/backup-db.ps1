# Truth Files：備份 Docker MySQL（含 403,393 筆交通事故與玩家資料）
# 用法（專案根目錄）：powershell -ExecutionPolicy Bypass -File deploy\backup-db.ps1
# 備份檔放在 deploy\backups\（已列入 .gitignore，不會被提交）。密碼不會顯示在畫面上。
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

$db = Get-EnvValue 'MYSQL_DATABASE' 'truth_files'
$rootPw = Get-EnvValue 'MYSQL_ROOT_PASSWORD'
if (-not $rootPw) { throw '.env 沒有 MYSQL_ROOT_PASSWORD' }

$dir = Join-Path $PSScriptRoot 'backups'
New-Item -ItemType Directory -Force $dir | Out-Null
$out = Join-Path $dir ("truth_files_{0}.sql" -f (Get-Date -Format 'yyyyMMdd_HHmmss'))

Write-Host "備份資料庫 $db ..."
# 在容器內輸出到暫存檔再複製出來，避免 PowerShell 轉碼破壞中文；密碼經環境變數 MYSQL_PWD 傳入，不出現在指令列
$env:MYSQL_PWD = $rootPw
try {
    docker exec -e MYSQL_PWD $DbContainer sh -c "mysqldump -uroot --single-transaction --routines --triggers --hex-blob --default-character-set=utf8mb4 --databases $db > /tmp/tf_backup.sql"
    if ($LASTEXITCODE -ne 0) { throw 'mysqldump 失敗' }
} finally {
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}
docker cp "${DbContainer}:/tmp/tf_backup.sql" $out | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'docker cp 失敗' }
docker exec $DbContainer rm -f /tmp/tf_backup.sql | Out-Null

$tail = Get-Content $out -Tail 1 -Encoding UTF8
if ($tail -notmatch 'Dump completed') { throw "備份檔不完整：$out" }
$size = [math]::Round((Get-Item $out).Length / 1MB, 1)
Write-Host "完成：$out（$size MB）"
Write-Host '還原方式見 DEPLOYMENT.md「備份與還原」。'
