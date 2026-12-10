$ErrorActionPreference = 'Stop'
$install = 'D:\GTA6\VODKA'
$work = 'D:\GTA6\work\vodka-device'
$pgoDir = Join-Path $work 'pgo'
$collectMarker = Join-Path $pgoDir 'collect.json'

if (Get-Process -Name vodka -ErrorAction SilentlyContinue) {
    throw '请先退出正在运行的 VODKA 游戏，再启动 PGO 采样版。'
}
if (!(Test-Path -LiteralPath $collectMarker -PathType Leaf)) {
    throw '未找到 PGO 采样版构建清单，请先运行 device-maintain.ps1 -PgoCollect。'
}

$collect = Get-Content -LiteralPath $collectMarker -Raw | ConvertFrom-Json
if (!(Test-Path -LiteralPath $collect.core -PathType Leaf)) {
    throw "找不到 PGO 采样版内核：$($collect.core)"
}
if ((Get-FileHash -LiteralPath $collect.core).Hash -ne $collect.coreSha256) {
    throw 'PGO 采样版内核校验失败，请重新编译 -PgoCollect。'
}

$config = Get-Content -LiteralPath (Join-Path $install 'launcher-config.json') -Raw | ConvertFrom-Json
New-Item -ItemType Directory -Path $collect.rawDir -Force | Out-Null

# Stage runtime DLLs (D3D12 Agility SDK, SDL3, DLSS, Streamline, MFG) beside the
# instrumented vodka.exe so D3D12SDKPath resolves relative to the executable directory.
$runtime = Join-Path $pgoDir 'runtime'
New-Item -ItemType Directory -Path $runtime -Force | Out-Null
Copy-Item -LiteralPath $collect.core -Destination (Join-Path $runtime 'vodka.exe') -Force
foreach ($name in 'D3D12','dlss','streamline','mfg','fsr','SDL3.dll','RTX40MFG-UI.ini','RTX40MFG-UI-layout.ini') {
    $src = Join-Path $install $name
    if (Test-Path -LiteralPath $src) {
        Copy-Item -LiteralPath $src -Destination $runtime -Recurse -Force
    }
}

$info = [Diagnostics.ProcessStartInfo]::new()
$info.FileName = Join-Path $runtime 'vodka.exe'
$info.WorkingDirectory = $runtime
$info.UseShellExecute = $false
$info.CreateNoWindow = $false

foreach ($arg in @('run', (Join-Path $config.paths.gameDir 'game_scarlett_master.exe'), '--execute', '--console', $config.launch.console)) {
    $info.ArgumentList.Add([string]$arg)
}
foreach ($opt in @(@('streamBudget','--stream-budget'), @('cardBudget','--card-budget'))) {
    $val = $config.launch.($opt[0])
    if ($null -ne $val) { $info.ArgumentList.Add($opt[1]); $info.ArgumentList.Add([string]$val) }
}
$info.ArgumentList.Add('--')
if ($config.launch.skipIntro) { $info.ArgumentList.Add('-skipToIIS') }

$vars = @{
    LARP_GAME_DIR          = $config.paths.gameDir
    LARP_CACHE_DIR         = $config.paths.cacheDir
    LARP_DATA_DIR          = $config.paths.dataDir
    LARP_SHADER_REPLACE    = $config.paths.shaderReplace
    LARP_MNK_BINDINGS      = $config.paths.bindings
    LARP_MODS_DIR          = (Join-Path $install 'mods')
    LARP_DLSS_PATH         = (Join-Path $runtime 'dlss')
    LARP_FSR_PATH          = (Join-Path $runtime 'fsr')
    LARP_STREAMLINE_DIR    = (Join-Path $runtime 'streamline')
    LARP_RESOLUTION        = $config.launch.resolution
    LARP_RT                = $config.launch.rt
    LARP_SUBRENDER_WORKERS = [string]$config.launch.subrenderWorkers
    LARP_LAZY_PIPELINES    = [string][int]$config.launch.lazyPipelines
    LARP_PERF_OVERLAY      = [string][int]$config.launch.perfOverlay
    LARP_ULTRAWIDE         = [string][int]$config.launch.ultrawide
    LARP_LOG               = 'info'
    NO_COLOR               = '1'
    LLVM_PROFILE_FILE      = (Join-Path $collect.rawDir 'vodka-%p-%m.profraw')
}
if ($config.launch.dlssPreset -and $config.launch.dlssPreset -ne 'default') {
    $vars.LARP_DLSS_PRESET = $config.launch.dlssPreset
}
if ($config.launch.useMfgUnlocker) {
    $mfg = Join-Path $runtime 'mfg\MFGUnlocker.dll'
    if (Test-Path -LiteralPath $mfg -PathType Leaf) { $vars.LARP_MFG_UNLOCKER = $mfg }
}
if (!$config.launch.dsTriggers) { $vars.LARP_DS_TRIGGERS = '0' }
if (!$config.launch.dsHaptics) { $vars.LARP_DS_HAPTICS = '0' }
if ($config.launch.dsTriggerStrength -in @('strong','medium','weak','off')) {
    $vars.LARP_DS_TRIGGER_STRENGTH = $config.launch.dsTriggerStrength
}
if ($config.launch.dsLightbar -and $config.launch.dsLightbar -ne 'dynamic') {
    $vars.LARP_DS_LIGHTBAR = $config.launch.dsLightbar
}
if ($null -ne $config.launch.mipBias) { $vars.LARP_MIP_BIAS = [string]$config.launch.mipBias }
if ($null -ne $config.launch.dstorageCacheGb) { $vars.LARP_DSTORAGE_CACHE_GB = [string]$config.launch.dstorageCacheGb }
foreach ($k in $vars.Keys) { $info.Environment[$k] = [string]$vars[$k] }

Write-Host "正在启动 PGO 采样版（$($collect.buildId)），不改动 D:\GTA6\VODKA 内的正式程序..."
Write-Host "请正常进入游戏世界游玩 3~5 分钟后正常退出，采样数据会自动写入 $($collect.rawDir)"
$proc = [Diagnostics.Process]::Start($info)
$proc.WaitForExit()

$raws = @(Get-ChildItem -LiteralPath $collect.rawDir -Filter '*.profraw' -File -ErrorAction SilentlyContinue | Where-Object Length -gt 0)
$totalMb = [math]::Round((($raws | Measure-Object Length -Sum).Sum / 1MB), 2)
Write-Host "PGO 采样已结束（退出码 $($proc.ExitCode)），共生成 $($raws.Count) 个 .profraw 文件（$totalMb MiB）。"
