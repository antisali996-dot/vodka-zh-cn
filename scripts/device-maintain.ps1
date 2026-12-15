[CmdletBinding(DefaultParameterSetName='Build')]
param(
    [Parameter(ParameterSetName='Build')][switch]$BuildOnly,
    [Parameter(ParameterSetName='Build')][switch]$PgoCollect,
    [Parameter(ParameterSetName='Build')][switch]$PgoUse,
    [Parameter(ParameterSetName='Deploy')][switch]$DeployBuilt,
    [Parameter(ParameterSetName='Deploy')][string]$ResumeFromBackup,
    [Parameter(ParameterSetName='Rollback')][switch]$Rollback
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$project = Split-Path -Parent $PSScriptRoot
$install = 'D:\GTA6\VODKA'
$work = 'D:\GTA6\work\vodka-device'
$build = Join-Path $work 'build'
$marker = Join-Path $build 'build.json'
$pgoDir = Join-Path $work 'pgo'
$pgoRaw = Join-Path $pgoDir 'raw'
$pgoMerged = Join-Path $pgoDir 'merged.profdata'
$pgoCollectMarker = Join-Path $pgoDir 'collect.json'

if ($PgoCollect -and $PgoUse) { throw '-PgoCollect 与 -PgoUse 不能同时指定。' }

if ($Rollback) {
    & (Join-Path $PSScriptRoot 'device-deploy.ps1') -Rollback
    return
}

$branch = (git -C $project branch --show-current).Trim()
if ($LASTEXITCODE -or $branch -ne 'device/12800hx-4070') { throw '请在 device/12800hx-4070 分支运行。' }
$revision = (git -C $project rev-parse HEAD).Trim()
if ($LASTEXITCODE) { throw '无法读取源码提交。' }
$dirty = git -C $project status --porcelain
if ($LASTEXITCODE -or $dirty) { throw '请先提交维护分支中的修改。' }

if (!$DeployBuilt) {
    $cpu = Get-CimInstance Win32_Processor
    if ($cpu.Name -notmatch 'i7-12800HX') { throw '当前处理器与本机维护版目标不符。' }
    $gpu = nvidia-smi --query-gpu=name,memory.total --format=csv,noheader,nounits
    if ($LASTEXITCODE -or $gpu -notmatch 'RTX 4070 Laptop GPU,\s*8[01]\d{2}') { throw '未检测到目标 RTX 4070 Laptop 8 GB。' }
    New-Item -ItemType Directory -Path $build -Force | Out-Null
    $toolchain = 'stable'
    $toolchainFile = Join-Path $project 'rust-toolchain.toml'
    if (Test-Path -LiteralPath $toolchainFile -PathType Leaf) {
        $match = [regex]::Match((Get-Content -LiteralPath $toolchainFile -Raw), '(?m)^\s*channel\s*=\s*"([^"]+)"')
        if ($match.Success) { $toolchain = $match.Groups[1].Value }
    }
    $env:RUSTUP_TOOLCHAIN = $toolchain
    $env:CARGO_ENCODED_RUSTFLAGS = $null
    $features = rustc "+$toolchain" --print cfg -C target-cpu=native
    if ($LASTEXITCODE -or $features -notcontains 'target_feature="avx2"') { throw 'Rust 本机目标未启用 AVX2。' }

    # Build only the active source list with local DXC, even when old outputs are newer.
    $shaderBaseline = '901ec6ca149c3440dbd732abfc98f64d00438ffe'
    $changedShaders = git -C $project diff --name-only $shaderBaseline HEAD -- shaders
    if ($LASTEXITCODE) { throw '无法核对 v0.5.4 着色器基线。' }
    if ($changedShaders) { Write-Host "以下着色器源码偏离 v0.5.4，将一并用 DXC 编译：$($changedShaders -join ', ')" }
    $shaderOut = Join-Path $build 'shader-replace'
    $env:VODKA_DEVICE_SHADER_OUT = $shaderOut
    if (Test-Path -LiteralPath $shaderOut -PathType Container) {
        Get-ChildItem -LiteralPath $shaderOut -File |
            Where-Object Name -Match '^[0-9a-f]{16}\.(compute|mesh|vertex|pixel)\.(dxil|views|interface|cbvs|srvs|tsrvs|tuavs)$' |
            Remove-Item
        $odOut = Join-Path $shaderOut 'nvidia-od'
        if (Test-Path -LiteralPath $odOut -PathType Container) {
            Get-ChildItem -LiteralPath $odOut -File |
                Where-Object Name -Match '^[0-9a-f]{16}\.(compute|mesh|vertex|pixel)\.dxil$' |
                Remove-Item
        }
    }
    $env:VODKA_DEVICE_EMBED_SHADERS = '1'
    if (!$env:DXC) {
        $localCompiler = Join-Path $work 'tools/dxc-1.10.2611/bin/x64/dxc.exe'
        if (Test-Path -LiteralPath $localCompiler -PathType Leaf) { $env:DXC = $localCompiler }
    }
    if (!$env:DXC) {
        $kits = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows Kits\Installed Roots' -ErrorAction SilentlyContinue).KitsRoot10
        if ($kits) {
            $compiler = Get-ChildItem -LiteralPath (Join-Path $kits 'bin') -Directory -ErrorAction SilentlyContinue |
                Where-Object Name -Match '^\d+(\.\d+){1,3}$' |
                Sort-Object { [version]$_.Name } -Descending |
                ForEach-Object { Join-Path $_.FullName 'x64\dxc.exe' } |
                Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
            if ($compiler) { $env:DXC = $compiler }
        }
    }

    $tag = if ($PgoCollect) { 'device-pgo-gen' } elseif ($PgoUse) { 'device-pgo' } else { 'device' }
    $id = $revision.Substring(0,12) + "-$tag-" + (Get-Date -Format 'yyyyMMddHHmmss')
    $env:VODKA_BUILD_ID = $id
    $env:CARGO_PROFILE_RELEASE_DEBUG = 'line-tables-only'

    if ($PgoCollect) {
        New-Item -ItemType Directory -Path $pgoRaw -Force | Out-Null
        Get-ChildItem -LiteralPath $pgoRaw -Filter '*.profraw' -File -ErrorAction SilentlyContinue | Remove-Item -Force
        $env:CARGO_PROFILE_RELEASE_LTO = 'thin'
        $env:CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '16'
        $env:RUSTFLAGS = "-C target-cpu=native -C profile-generate=$pgoRaw -C llvm-args=-instrprof-atomic-counter-update-all --cfg pgo_collect"
        $env:CARGO_TARGET_DIR = Join-Path $build 'core-pgo-gen'
        $core = Join-Path $env:CARGO_TARGET_DIR 'x86_64-pc-windows-msvc\release\vodka.exe'
        Push-Location $project
        try {
            cargo build --locked --release -j 6 -p larp --target x86_64-pc-windows-msvc
            if ($LASTEXITCODE) { throw 'PGO 采样版内核编译失败。' }
        } finally { Pop-Location }
        if (![Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($core)).Contains("VODKA-BUILD-ID:$id;")) {
            throw "构建编号不一致 $core"
        }
        [ordered]@{
            revision=$revision; buildId=$id; core=$core; rawDir=$pgoRaw
            coreSha256=(Get-FileHash -LiteralPath $core).Hash
        } | ConvertTo-Json | Set-Content -LiteralPath $pgoCollectMarker -Encoding utf8NoBOM
        Get-Content -LiteralPath $pgoCollectMarker
        return
    }

    $coreFlags = '-C target-cpu=native'
    if ($PgoUse) {
        $sysroot = (rustc "+$toolchain" --print sysroot).Trim()
        if ($LASTEXITCODE -or !$sysroot) { throw '无法定位 Rust sysroot。' }
        $profdataTool = Join-Path $sysroot 'lib\rustlib\x86_64-pc-windows-msvc\bin\llvm-profdata.exe'
        if (!(Test-Path -LiteralPath $profdataTool -PathType Leaf)) {
            throw '未找到与当前 rustc 匹配的 llvm-profdata，请先运行 rustup component add llvm-tools。'
        }
        $rawFiles = @(Get-ChildItem -LiteralPath $pgoRaw -Filter '*.profraw' -File -ErrorAction SilentlyContinue | Where-Object Length -gt 0)
        if ($rawFiles.Count -eq 0) { throw "未在 $pgoRaw 找到有效的 .profraw 采样文件，请先运行 PGO 采样版游玩 3~5 分钟。" }
        New-Item -ItemType Directory -Path $pgoDir -Force | Out-Null
        & $profdataTool merge -o $pgoMerged @($rawFiles.FullName)
        if ($LASTEXITCODE -or !(Test-Path -LiteralPath $pgoMerged -PathType Leaf)) { throw 'llvm-profdata 合并失败。' }
        $coreFlags = "-C target-cpu=native -C profile-use=$pgoMerged -C llvm-args=-pgo-warn-missing-function"
    }

    $env:CARGO_PROFILE_RELEASE_LTO = 'fat'
    $env:CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '1'
    $env:RUSTFLAGS = $coreFlags
    $env:CARGO_TARGET_DIR = Join-Path $build 'core'
    $core = Join-Path $env:CARGO_TARGET_DIR 'x86_64-pc-windows-msvc\release\vodka.exe'
    Push-Location $project
    try {
        cargo build --locked --release -j 6 -p larp --target x86_64-pc-windows-msvc
        if ($LASTEXITCODE) { throw '本机内核编译失败。' }
    } finally { Pop-Location }

    $expectedShaders = @(Get-ChildItem -LiteralPath (Join-Path $project 'shaders/replace') -Filter '*.hlsl' -File)
    foreach ($shader in $expectedShaders) {
        $output = Get-Item -LiteralPath (Join-Path $shaderOut ($shader.BaseName + '.dxil'))
        if ($output.Length -le 0) { throw "DXC 输出为空 $($shader.Name)" }
    }
    $expectedSidecars = @(Get-ChildItem -LiteralPath (Join-Path $project 'shaders/replace') -File |
        Where-Object Extension -In '.views','.interface','.cbvs','.srvs','.tsrvs','.tuavs')
    foreach ($car in $expectedSidecars) {
        if (!(Test-Path -LiteralPath (Join-Path $shaderOut $car.Name) -PathType Leaf)) {
            throw "着色器 sidecar 缺失 $($car.Name)"
        }
    }
    if (!(Test-Path -LiteralPath (Join-Path $shaderOut 'nvidia-od/191ecaed66eea3b1.compute.dxil') -PathType Leaf)) {
        throw 'nvidia-od 着色器变体缺失'
    }

    $env:CARGO_PROFILE_RELEASE_LTO = 'thin'
    $env:CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '16'
    $env:RUSTFLAGS = '-C target-cpu=native'
    $env:CARGO_TARGET_DIR = Join-Path $build 'launcher'
    $launcher = Join-Path $env:CARGO_TARGET_DIR 'x86_64-pc-windows-msvc\release\larp-launcher.exe'
    Push-Location (Join-Path $project 'launcher')
    try {
        pnpm install --frozen-lockfile --ignore-scripts
        if ($LASTEXITCODE) { throw '启动器依赖安装失败。' }
        & .\node_modules\.bin\tsc.cmd --noEmit
        if ($LASTEXITCODE) { throw '启动器 TypeScript 检查失败。' }
        & .\node_modules\.bin\vite.cmd build
        if ($LASTEXITCODE) { throw '启动器前端编译失败。' }
        cargo build --locked --release -j 6 --target x86_64-pc-windows-msvc --manifest-path src-tauri/Cargo.toml
        if ($LASTEXITCODE) { throw '中文启动器编译失败。' }
    } finally { Pop-Location }

    foreach ($path in $core,$launcher) {
        if (![Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($path)).Contains("VODKA-BUILD-ID:$id;")) {
            throw "构建编号不一致 $path"
        }
    }
    [ordered]@{
        revision=$revision; buildId=$id; core=$core; launcher=$launcher; shaderCount=$expectedShaders.Count
        coreSha256=(Get-FileHash -LiteralPath $core).Hash
        launcherSha256=(Get-FileHash -LiteralPath $launcher).Hash
    } | ConvertTo-Json | Set-Content -LiteralPath $marker -Encoding utf8NoBOM
}
if ($BuildOnly) { Get-Content -LiteralPath $marker; return }
$manifest = Get-Content -LiteralPath $marker -Raw | ConvertFrom-Json
if ($manifest.revision -ne $revision) {
    git -C $project diff --quiet $manifest.revision HEAD -- apps crates launcher shaders .cargo Cargo.toml Cargo.lock rust-toolchain.toml
    if ($LASTEXITCODE) { throw '构建产物与分支源码不符。' }
}
& (Join-Path $PSScriptRoot 'device-deploy.ps1') -Manifest $manifest -ResumeFromBackup $ResumeFromBackup
