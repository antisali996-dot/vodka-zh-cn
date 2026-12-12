[CmdletBinding(DefaultParameterSetName='Deploy')]
param(
    [Parameter(ParameterSetName='Deploy', Mandatory)]$Manifest,
    [Parameter(ParameterSetName='Deploy')][string]$ResumeFromBackup,
    [Parameter(ParameterSetName='Rollback', Mandatory)][switch]$Rollback
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$install = 'D:\GTA6\VODKA'
$work = 'D:\GTA6\work\vodka-device'
$backups = Join-Path $work 'backups'
$latest = Join-Path $work 'last-deploy.json'
$binaries = @('vodka.exe','vodka-launcher-zh-CN.exe')

function Assert-GameStopped {
    if (Get-Process -Name vodka -ErrorAction SilentlyContinue) { throw '请先退出游戏，再部署或回滚。' }
}

function Close-IdleLaunchers {
    Assert-GameStopped
    foreach ($name in 'vodka-launcher','vodka-launcher-zh-CN') {
        $path = Join-Path $install "$name.exe"
        foreach ($app in @(Get-Process -Name $name -ErrorAction SilentlyContinue | Where-Object Path -eq $path)) {
            if (!$app.CloseMainWindow() -or !$app.WaitForExit(7000)) { throw '请关闭 VODKA 启动器后重试。' }
        }
    }
    Assert-GameStopped
}

function New-BinaryBackup {
    New-Item -ItemType Directory -Path $backups -Force | Out-Null
    $dir = Join-Path $backups ((Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0,6))
    New-Item -ItemType Directory -Path $dir | Out-Null
    $saved = [ordered]@{}
    foreach ($name in $binaries) {
        $source = Join-Path $install $name
        $target = Join-Path $dir $name
        $sha = (Get-FileHash -LiteralPath $source).Hash
        Copy-Item -LiteralPath $source -Destination $target
        if ((Get-FileHash -LiteralPath $target).Hash -ne $sha) { throw "备份校验失败 $name" }
        $saved[$name] = [ordered]@{ file=$target; sha256=$sha }
    }
    return [pscustomobject]@{ directory=$dir; binaries=$saved }
}

function Install-Binaries($files) {
    # Stage beside each destination for an atomic replacement on the same volume.
    $staged = @()
    $done = @()
    try {
        foreach ($name in $binaries) {
            $entry = $files[$name]
            $target = Join-Path $install $name
            $stage = $target + '.device-' + [guid]::NewGuid().ToString('N')
            $item = [pscustomobject]@{ target=$target; stage=$stage; old=$stage+'.previous'; hash=$entry.sha256 }
            $staged += $item
            Copy-Item -LiteralPath $entry.file -Destination $stage
            if ((Get-FileHash -LiteralPath $stage).Hash -ne $item.hash) { throw "待安装程序校验失败 $name" }
        }
        foreach ($item in $staged) {
            [IO.File]::Replace($item.stage,$item.target,$item.old)
            $done += $item
            if ((Get-FileHash -LiteralPath $item.target).Hash -ne $item.hash) { throw "安装校验失败 $($item.target)" }
        }
    } catch {
        foreach ($item in $done) {
            if (Test-Path -LiteralPath $item.old -PathType Leaf) {
                [IO.File]::Replace($item.old,$item.target,[NullString]::Value)
            }
        }
        throw
    } finally {
        foreach ($item in $staged) {
            foreach ($file in $item.stage,$item.old) {
                if (Test-Path -LiteralPath $file -PathType Leaf) { Remove-Item -LiteralPath $file }
            }
        }
    }
}

function Get-PreservedState($config) {
    $state = [ordered]@{}
    $paths = [ordered]@{
        launcherConfig=(Join-Path $install 'launcher-config.json')
        gameSettings=(Join-Path $config.paths.dataDir '7952987A\settings.ini')
        bindings=$config.paths.bindings
        saves=(Join-Path $config.paths.dataDir '7952987A\saves')
        mods=(Join-Path $install 'mods')
        cache=$config.paths.cacheDir
    }
    foreach ($key in $paths.Keys) {
        $path = $paths[$key]
        if (!$path -or !(Test-Path -LiteralPath $path)) { $state[$key]='missing'; continue }
        if (Test-Path -LiteralPath $path -PathType Leaf) {
            $state[$key] = (Get-FileHash -LiteralPath $path).Hash
            continue
        }
        $sha = [Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA256)
        try {
            $files = Get-ChildItem -LiteralPath $path -File -Force -Recurse | Sort-Object FullName
            if ($key -eq 'cache') {
                # Fast tamper-evident check for 88k+ cache blobs: full metadata manifest + SHA-256 of index/manifest files.
                $keyNames = @('index.bin','created-pipelines.bin','created-shaders.bin','quad-pipelines.txt','warm-manifest-v1.bin')
                foreach ($file in $files) {
                    $name = [IO.Path]::GetRelativePath($path,$file.FullName)
                    if ($keyNames -contains $file.Name) {
                        $signature = (Get-FileHash -LiteralPath $file.FullName).Hash
                        $sha.AppendData([Text.Encoding]::UTF8.GetBytes("$name|sha:$signature`n"))
                    } else {
                        $sha.AppendData([Text.Encoding]::UTF8.GetBytes("$name|$($file.Length)|$($file.LastWriteTimeUtc.Ticks)`n"))
                    }
                }
            } else {
                foreach ($file in $files) {
                    $name = [IO.Path]::GetRelativePath($path,$file.FullName)
                    $signature = (Get-FileHash -LiteralPath $file.FullName).Hash
                    $sha.AppendData([Text.Encoding]::UTF8.GetBytes("$name|${signature}`n"))
                }
            }
            $state[$key] = [Convert]::ToHexString($sha.GetHashAndReset())
        } finally { $sha.Dispose() }
    }
    return ($state | ConvertTo-Json -Compress)
}

function Invoke-StartupCheck($config,$binary,[string]$label,[bool]$requireDevice) {
    $trial = Join-Path $work ('smoke-' + [guid]::NewGuid().ToString('N'))
    $runtime = Join-Path $trial 'runtime'
    $data = Join-Path $trial 'data'
    $cached = Join-Path $trial 'cache'
    $title = Join-Path $data '7952987A'
    $logRoot = Join-Path $work 'verification'
    New-Item -ItemType Directory -Path $runtime,$cached,$title,$logRoot -Force | Out-Null
    $stdout = Join-Path $trial 'stdout.log'
    $stderr = Join-Path $trial 'stderr.log'
    $process = $null
    try {
        Copy-Item -LiteralPath $binary -Destination (Join-Path $runtime 'vodka.exe')
        foreach ($name in 'D3D12','dlss','dlss-int8','streamline','mfg','fsr','xess','SDL3.dll','RTX40MFG-UI.ini','RTX40MFG-UI-layout.ini') {
            $source=Join-Path $install $name
            if (Test-Path -LiteralPath $source) { Copy-Item -LiteralPath $source -Destination $runtime -Recurse }
        }
        Copy-Item -LiteralPath (Join-Path $config.paths.dataDir '7952987A\settings.ini') -Destination $title
        $bindings=Join-Path $data 'bindings.ini'
        if ($config.paths.bindings -and (Test-Path -LiteralPath $config.paths.bindings)) {
            Copy-Item -LiteralPath $config.paths.bindings -Destination $bindings
        }
        if (Test-Path -LiteralPath $config.paths.cacheDir) {
            robocopy $config.paths.cacheDir $cached /E /XJ /COPY:DAT /R:0 /W:0 /MT:8 /NFL /NDL /NJH /NJS /NP | Out-Host
            if ($LASTEXITCODE -ge 8) { throw '自检缓存副本复制失败。' }
        }
        $shaderDir = $config.paths.shaderReplace
        $standardShaders = Join-Path $install 'shader-replace'
        if (!$shaderDir -or ([IO.Path]::GetFullPath($shaderDir).TrimEnd('\') -eq $standardShaders)) {
            $shaderDir = Join-Path $runtime 'shader-replace'
            if (Test-Path -LiteralPath $standardShaders -PathType Container) {
                Copy-Item -LiteralPath $standardShaders -Destination $shaderDir -Recurse
            }
        }
        $expectEmbedded = $requireDevice -and $Manifest.shaderCount -and $shaderDir -eq (Join-Path $runtime 'shader-replace')
        $info = [Diagnostics.ProcessStartInfo]::new()
        $info.FileName = Join-Path $runtime 'vodka.exe'
        $info.WorkingDirectory = $runtime
        $info.UseShellExecute = $false
        $info.CreateNoWindow = $true
        $info.RedirectStandardOutput = $true
        $info.RedirectStandardError = $true
        foreach ($argument in @('run',(Join-Path $config.paths.gameDir 'game_scarlett_master.exe'),'--execute','--console',$config.launch.console)) {
            $info.ArgumentList.Add([string]$argument)
        }
        foreach ($option in @(@('streamBudget','--stream-budget'),@('cardBudget','--card-budget'))) {
            $value=$config.launch.($option[0])
            if ($null -ne $value) { $info.ArgumentList.Add($option[1]); $info.ArgumentList.Add([string]$value) }
        }
        $info.ArgumentList.Add('--')
        if ($config.launch.skipIntro) { $info.ArgumentList.Add('-skipToIIS') }
        $vars = @{
            LARP_GAME_DIR=$config.paths.gameDir; LARP_CACHE_DIR=$cached; LARP_DATA_DIR=$data
            LARP_SHADER_REPLACE=$shaderDir; LARP_MNK_BINDINGS=$bindings
            LARP_DLSS_PATH=(Join-Path $runtime 'dlss'); LARP_FSR_PATH=(Join-Path $runtime 'fsr')
            LARP_STREAMLINE_DIR=(Join-Path $runtime 'streamline'); LARP_XESS_PATH=(Join-Path $runtime 'xess')
            LARP_RESOLUTION=$config.launch.resolution; LARP_RT=$config.launch.rt
            LARP_SUBRENDER_WORKERS=$config.launch.subrenderWorkers
            LARP_LAZY_PIPELINES=[int]$config.launch.lazyPipelines
            LARP_LOG='info'; LARP_NO_MODS='1'; NO_COLOR='1'
        }
        if ($config.launch.useMfgUnlocker) {
            $vars.LARP_MFG_UNLOCKER=Join-Path $runtime 'mfg\MFGUnlocker.dll'
        }
        foreach ($key in $vars.Keys) { $info.Environment[$key]=[string]$vars[$key] }
        Assert-GameStopped
        $process = [Diagnostics.Process]::Start($info)
        $outFile = [IO.File]::Open($stdout,'Create','Write','ReadWrite')
        $errFile = [IO.File]::Open($stderr,'Create','Write','ReadWrite')
        $pumpOut = $process.StandardOutput.BaseStream.CopyToAsync($outFile)
        $pumpErr = $process.StandardError.BaseStream.CopyToAsync($errFile)
        try {
            $timer =[Diagnostics.Stopwatch]::StartNew()
            $success=$false
            do {
                Start-Sleep -Seconds 2
                if ($process.HasExited) { throw "启动自检退出 $($process.ExitCode)" }
                $errFile.Flush()
                $reader = [IO.StreamReader]::new([IO.File]::Open($stderr,'Open','Read','ReadWrite'))
                try { $log = $reader.ReadToEnd() } finally { $reader.Dispose() }
                if ($log -match 'panicked at|host GPU device removed|fatal error') { throw '自检日志出现致命错误。' }
                if ($log -match 'dstorage store: new[^\r\n]*emptied_mb=(?!0\b)\d+') {
                    throw '新内核会使现有 DirectStorage 缓存失效，禁止部署到原目录。'
                }
                $shaderPackOK = !$expectEmbedded
                if ($expectEmbedded) {
                    $embedded = [regex]::Match($log,'embedded device shader replacements loaded usable=(\d+)')
                    if ($embedded.Success) {
                        $retired = [regex]::Matches($log,'shader replacement [0-9a-f]{16}\.(compute|mesh|vertex|pixel)\.dxil is retired').Count
                        if (([int]$embedded.Groups[1].Value + $retired) -ne $Manifest.shaderCount) {
                            throw '内置替换着色器校验失败：可用与已退役的 DXIL 合计和构建清单不符。'
                        }
                        $shaderPackOK = $true
                    }
                }
                $success = $log -match 'swap chain: presenting to a window' -and $shaderPackOK -and
                    (!$requireDevice -or ($log -match 'background worker on E cores role="pipeline-compile"' -and
                        $log -match 'background worker on E cores role="dstorage-cache"' -and
                        $log -match 'background worker on E cores role="dstorage-worker"' -and
                        $log -notmatch 'device placement: .*affinity .*rejected')) -and
                    [regex]::Matches($log,'\b[0-9.]+ fps, [0-9.]+ ms/frame').Count -ge 2
            } until ($success -or $timer.Elapsed.TotalSeconds -ge 100)
            if (!$success) { throw '启动自检未在 100 秒内输出足够的画面、着色器与线程日志。' }
            $t0 = [regex]::Match($log,'(?m)^([0-9T:.\-]+Z).*vodka build').Groups[1].Value
            $t1 = [regex]::Match($log,'(?m)^([0-9T:.\-]+Z).*swap chain: presenting').Groups[1].Value
            $first = if ($t0 -and $t1) {
                [math]::Round(([DateTimeOffset]::Parse($t1)-[DateTimeOffset]::Parse($t0)).TotalSeconds,2)
            }
            $workers = [regex]::Match($log,'host pipeline workers: started workers=(\d+)').Groups[1].Value
            $kept = [regex]::Match($log,'up to (\d+) MB of returned arena pages').Groups[1].Value
            Write-Host "$label 实机启动自检通过（交换链 $first 秒，管线编译线程 $workers，arena 留存上限 $kept MiB）。"
            [pscustomobject]@{label=$label;swapChainSeconds=$first;workers=$workers;idleArenaMiB=$kept}
        } finally {
            if (!$process.HasExited) {
                if (!$process.CloseMainWindow() -or !$process.WaitForExit(8000)) { $process.Kill(); $process.WaitForExit() }
            }
            try { [void]$pumpOut.GetAwaiter().GetResult(); [void]$pumpErr.GetAwaiter().GetResult() } finally {
                $outFile.Dispose(); $errFile.Dispose()
            }
        }
    } finally {
        if ($process -and !$process.HasExited) { $process.Kill(); $process.WaitForExit() }
        foreach($name in 'stdout.log','stderr.log') {
            $source=Join-Path $trial $name
            if (Test-Path -LiteralPath $source) {
                Copy-Item -LiteralPath $source -Destination (Join-Path $logRoot ("$($Manifest.buildId)-$label-$name"))
            }
        }
        $resolved=(Resolve-Path -LiteralPath $trial).Path
        if ($resolved.StartsWith($work+'\smoke-',[StringComparison]::OrdinalIgnoreCase) -and
            (Split-Path -Parent $resolved) -eq $work) {
            # This cache is a disposable validation copy created by this invocation.
            for ($attempt = 1; $attempt -le 10; $attempt++) {
                try {
                    Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction Stop
                    break
                } catch {
                    if ($attempt -eq 10) {
                        Write-Warning "临时自检目录暂被系统占用，已跳过删除（不影响部署，稍后可清理）: $resolved ($($_.Exception.Message))"
                        break
                    }
                    Start-Sleep -Seconds 1
                }
            }
        }
    }
}

$config = Get-Content -LiteralPath (Join-Path $install 'launcher-config.json') -Raw | ConvertFrom-Json
Assert-GameStopped
if ($Rollback) {
    $saved = Get-Content -LiteralPath $latest -Raw | ConvertFrom-Json -AsHashtable
    Close-IdleLaunchers
    Install-Binaries $saved.backup.binaries
    Write-Host "已校验并恢复上一版内核和中文启动器 $($saved.backup.directory)"
    return
}
$paths = [ordered]@{
    'vodka.exe' = [ordered]@{file=$Manifest.core;sha256=$Manifest.coreSha256}
    'vodka-launcher-zh-CN.exe' = [ordered]@{file=$Manifest.launcher;sha256=$Manifest.launcherSha256}
}
foreach ($entry in $paths.Values) {
    if ((Get-FileHash -LiteralPath $entry.file).Hash -ne $entry.sha256) { throw '新构建的文件校验失败。' }
}
$before = Get-PreservedState $config
$baseline = $null
if ($ResumeFromBackup) {
    # Recover a deploy interrupted after smoke testing. Both logs must be fresh,
    # match the exact build, and use the same still-installed personal settings.
    $resume = (Resolve-Path -LiteralPath $ResumeFromBackup).Path
    if ((Split-Path -Parent $resume) -ne $backups) { throw '恢复点必须在维护备份目录中。' }
    $saved = Get-Content -LiteralPath (Join-Path $resume 'manifest.json') -Raw | ConvertFrom-Json
    foreach ($name in 'vodka.exe','launcher-config.json','data\7952987A\settings.ini') {
        $expected = ($saved | Where-Object Path -eq $name).SHA256
        if (!$expected -or (Get-FileHash -LiteralPath (Join-Path $install $name)).Hash -ne $expected -or
            (Get-FileHash -LiteralPath (Join-Path $resume $name)).Hash -ne $expected) {
            throw "恢复点与现用文件不符 $name"
        }
    }
    $stats = @{}
    $effective = @{}
    foreach ($label in 'baseline','device') {
        $prefix = Join-Path $work ("verification\$($Manifest.buildId)-$label")
        $logFile = Get-Item -LiteralPath "$prefix-stderr.log"
        if ($logFile.LastWriteTime -lt (Get-Date).AddMinutes(-30)) { throw '启动自检结果已过期。' }
        $log = [IO.File]::ReadAllText($logFile.FullName)
        $out = [IO.File]::ReadAllText("$prefix-stdout.log")
        $effective[$label] = [regex]::Match($out,'options set: ([^\r\n]+)').Groups[1].Value
        if (!$effective[$label] -or $log -match 'panicked at|host GPU device removed|fatal error' -or
            $log -match 'dstorage store: new[^\r\n]*emptied_mb=(?!0\b)\d+' -or
            [regex]::Matches($log,'\b[0-9.]+ fps, [0-9.]+ ms/frame').Count -lt 2) {
            throw "启动记录未通过复核 $label"
        }
        if ($label -eq 'device' -and (!$log.Contains("VODKA-BUILD-ID:$($Manifest.buildId);") -or
            $log -notmatch 'background worker on E cores')) { throw '专属构建或 E 核日志未通过复核。' }
        $t0 = [regex]::Match($log,'(?m)^([0-9T:.\-]+Z).*vodka build').Groups[1].Value
        $t1 = [regex]::Match($log,'(?m)^([0-9T:.\-]+Z).*swap chain: presenting').Groups[1].Value
        if (!$t0 -or !$t1) { throw "启动计时缺失 $label" }
        $stats[$label]=[pscustomobject]@{
            label=$label
            swapChainSeconds=[math]::Round(([DateTimeOffset]::Parse($t1)-[DateTimeOffset]::Parse($t0)).TotalSeconds,2)
            workers=[regex]::Match($log,'host pipeline workers: started workers=(\d+)').Groups[1].Value
            idleArenaMiB=[regex]::Match($log,'up to (\d+) MB of returned arena pages').Groups[1].Value
        }
    }
    if ($effective.baseline -ne $effective.device) { throw '新旧自检的实际生效配置不同。' }
    $baseline=$stats.baseline; $device=$stats.device
} else {
    if (!(Test-Path -LiteralPath $latest)) {
        # Same personal settings and independent copies of the same starting cache.
        # Only compare startup, not gameplay or frame generation configurations.
        try { $baseline = Invoke-StartupCheck $config (Join-Path $install 'vodka.exe') 'baseline' $false }
        catch { Write-Warning "旧版对照启动未完成 $($_.Exception.Message)" }
    }
    if (!$baseline -and (Test-Path -LiteralPath $latest)) {
        $last = Get-Content -LiteralPath $latest -Raw | ConvertFrom-Json -AsHashtable
        if ($last.startup.baseline -and $last.backup.binaries['vodka.exe'].sha256 -eq (Get-FileHash -LiteralPath (Join-Path $install 'vodka.exe')).Hash -and
            $last.preservation.launcherConfig -eq (Get-FileHash -LiteralPath (Join-Path $install 'launcher-config.json')).Hash -and
            $last.preservation.gameSettings -eq (Get-FileHash -LiteralPath (Join-Path $config.paths.dataDir '7952987A\settings.ini')).Hash) {
            $baseline = $last.startup.baseline
        }
    }
    $device = Invoke-StartupCheck $config $Manifest.core 'device' $true
}
Close-IdleLaunchers
if ((Get-PreservedState $config) -ne $before) { throw '自检期间用户文件发生变化，部署已中止。' }
$backup = New-BinaryBackup
Install-Binaries $paths
try {
    if ((Get-PreservedState $config) -ne $before) { throw '部署期间用户文件发生变化。' }
} catch {
    Install-Binaries $backup.binaries
    throw
}
$deployment = [ordered]@{
    backup=$backup; buildId=$Manifest.buildId; revision=$Manifest.revision
    preservation=($before | ConvertFrom-Json)
    startup=[ordered]@{baseline=$baseline;device=$device}
}
$deployment | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $latest -Encoding utf8NoBOM
Write-Host "已替换并校验两个 exe，个人配置、存档和 mods 的内容哈希一致，缓存文件元数据与关键索引校验通过。回滚备份 $($backup.directory)"
