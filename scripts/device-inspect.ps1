$ErrorActionPreference = 'Stop'
$install = 'D:\GTA6\VODKA'
$config = Get-Content -LiteralPath "$install\launcher-config.json" -Raw | ConvertFrom-Json
$log = Join-Path $install 'logs\launcher.log'
if (!(Test-Path -LiteralPath $log -PathType Leaf)) { throw '找不到启动器日志。' }
$lines = Get-Content -LiteralPath $log
$start = -1
for ($i = $lines.Length-1; $i -ge 0; $i--) {
    if ($lines[$i] -match '^\[launcher\] Play\s+•') { $start=$i; break }
}
if ($start -lt 0) { '日志里没有完整的游戏启动记录。'; return }
$run = @($lines[$start..($lines.Length-1)])
$finished = [bool]($run -match '^\[launcher\] Play finished')
$overlap = @($run -match 'a window of title memory outside buffers').Count
$issues = @($run -match 'ERROR|panicked at|host GPU device removed|0x887a000[567]|exited with|Play failed')
"日志 $log"
"最新一局已结束 $finished"
"GPU 区域重叠日志行数 $overlap"
$run | Select-String 'vodka build|recording threads:|host pipeline workers:|E cores|category target|returned arena pages|swap chain: presenting' |
    Select-Object -First 20 | ForEach-Object Line
if ($issues.Count) { $issues | Select-Object -Last 12 }
$crash = Join-Path $config.paths.dataDir '7952987A\crashes.log'
if (Test-Path -LiteralPath $crash -PathType Leaf) {
    "崩溃日志 $crash，最近更新时间 $((Get-Item -LiteralPath $crash).LastWriteTime)"
}
