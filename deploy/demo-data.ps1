# Truth Files：新增或移除排行榜示範玩家（46 位，users.is_demo = TRUE，不是真人）
# 新增：powershell -ExecutionPolicy Bypass -File deploy\demo-data.ps1
# 移除：powershell -ExecutionPolicy Bypass -File deploy\demo-data.ps1 -Remove
# 重複執行新增不會產生重複資料。真實玩家與交通事故資料不會被更動（執行前後會自動核對）。
param([switch]$Remove)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

$db = Get-EnvValue 'MYSQL_DATABASE' 'truth_files'
$rootPw = Get-EnvValue 'MYSQL_ROOT_PASSWORD'
if (-not $rootPw) { throw '.env 沒有 MYSQL_ROOT_PASSWORD' }
$file = if ($Remove) { 'demo_leaderboard_remove.sql' } else { 'demo_leaderboard.sql' }
$sqlPath = Join-Path $ProjectRoot "database\$file"

function Invoke-Sql([string]$query) {
    $r = docker exec -e MYSQL_PWD $DbContainer mysql -uroot -N -B $db -e $query
    if ($LASTEXITCODE -ne 0) { throw 'SQL 執行失敗' }
    return ($r -join "`n")
}
# 真實玩家的帳號、進度、證據、指認，以及交通事故筆數
$realData = @'
SELECT (SELECT COUNT(*) FROM users WHERE NOT is_demo),
 (SELECT CONCAT(COUNT(*),'/',COALESCE(SUM(g.score),0),'/',COALESCE(SUM(g.hints_used),0),'/',COALESCE(SUM(g.attempts),0)) FROM user_case_progress g JOIN users u USING (user_id) WHERE NOT u.is_demo),
 (SELECT COUNT(*) FROM user_evidence e JOIN user_case_progress g USING (progress_id) JOIN users u USING (user_id) WHERE NOT u.is_demo),
 (SELECT COUNT(*) FROM accusations a JOIN user_case_progress g USING (progress_id) JOIN users u USING (user_id) WHERE NOT u.is_demo),
 (SELECT COUNT(*) FROM open_traffic_accidents)
'@

# 密碼經環境變數傳入，不出現在指令列；SQL 檔複製進容器執行，避免 PowerShell 轉碼破壞中文
$env:MYSQL_PWD = $rootPw
try {
    $before = Invoke-Sql $realData
    docker cp $sqlPath "${DbContainer}:/tmp/tf_demo.sql" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'docker cp 失敗' }
    docker exec -e MYSQL_PWD $DbContainer sh -c "mysql --default-character-set=utf8mb4 -uroot $db < /tmp/tf_demo.sql"
    $code = $LASTEXITCODE
    docker exec $DbContainer rm -f /tmp/tf_demo.sql | Out-Null
    if ($code -ne 0) { throw "執行 $file 失敗，資料已還原（Transaction 未提交）" }
    $after = Invoke-Sql $realData
    $demo = Invoke-Sql 'SELECT COUNT(*) FROM users WHERE is_demo'
    $ranked = Invoke-Sql "SELECT COUNT(DISTINCT user_id) FROM user_case_progress WHERE status = 'SOLVED'"
} finally {
    Remove-Item Env:\MYSQL_PWD -ErrorAction SilentlyContinue
}
Write-Host "示範玩家：$demo 位；排行榜總人數：$ranked 位"
if ($before -eq $after) { Write-Host '核對：真實玩家資料與交通事故筆數沒有改變。' }
else { Write-Warning "真實資料在執行期間有變動（可能有人正在玩）。執行前：$before；執行後：$after" }
