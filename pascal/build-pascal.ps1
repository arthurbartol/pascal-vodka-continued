<#
.SYNOPSIS
Compiles pascal-vodka-continued.exe (with pascal-gtx10 patches), meshemu (d3d12.dll + meshemu-conv.exe),
fetches verified runtimes (DXC 1.8.2502, Agility SDK 1.620.2, AMD FSR 3.1, SDL3), and stages
a ready-to-run folder in dist\pascal-vodka-continued\.
#>
[CmdletBinding()]
param(
    [string]$OutDir,
    [string]$Cpu = 'native',
    [switch]$SkipRuntimes,
    [switch]$SkipVodka,
    [switch]$SkipMeshemu
)

$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $OutDir) { $OutDir = Join-Path $repo 'dist\pascal-vodka-continued' }

function Find-Dxc {
    if ($env:DXC -and (Test-Path -LiteralPath $env:DXC)) { return $env:DXC }
    $found = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\dxc.exe" -ErrorAction SilentlyContinue |
        Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
    if (-not $found) { throw 'dxc.exe not found in Windows Kits.' }
    $found
}

$dxc = Find-Dxc
Write-Host "Using DXC: $dxc"

New-Item -ItemType Directory -Force $OutDir, "$OutDir\meshemu\tools", "$OutDir\shader-replace" | Out-Null

# 1. Build pascal-vodka-continued.exe + replacement shaders
if (-not $SkipVodka) {
    Write-Host "`n[1/4] Building pascal-vodka-continued.exe (release, target-cpu=$Cpu)..."
    $targetTriple = 'x86_64-pc-windows-msvc'
    $commit = (& git -C $repo rev-parse HEAD).Trim()
    $buildId = $commit.Substring(0, 12) + '-' + (Get-Date).ToUniversalTime().ToString('yyyyMMddHHmmss')
    $env:DXC = $dxc
    $env:VODKA_BUILD_ID = $buildId
    $env:RUSTFLAGS = $null
    $env:CARGO_ENCODED_RUSTFLAGS = "-C$([char]31)target-cpu=$Cpu"
    $env:CARGO_PROFILE_RELEASE_LTO = 'fat'
    $env:CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '1'
    Push-Location $repo
    try {
        $ErrorActionPreference = 'Continue'
        & cargo build --release --locked -p larp --target $targetTriple
        if ($LASTEXITCODE -ne 0) { throw "cargo build larp failed ($LASTEXITCODE)" }
        $ErrorActionPreference = 'Stop'
    } finally {
        Pop-Location
    }
    $exe = Join-Path $repo "target\$targetTriple\release\vodka.exe"
    Copy-Item -LiteralPath $exe -Destination (Join-Path $OutDir 'pascal-vodka-continued.exe') -Force
    Copy-Item -Path (Join-Path $repo 'target\shader-replace\*') -Destination (Join-Path $OutDir 'shader-replace') -Recurse -Force
    Write-Host "Built pascal-vodka-continued.exe -> $OutDir\pascal-vodka-continued.exe"
}

# 2. Build meshemu (d3d12.dll + meshemu-conv.exe)
if (-not $SkipMeshemu) {
    Write-Host "`n[2/4] Building meshemu (d3d12.dll + meshemu-conv.exe)..."
    $me = Join-Path $repo 'meshemu'
    $meTarget = Join-Path $repo 'target\meshemu'
    $proxyOut = Join-Path $meTarget 'proxy'
    New-Item -ItemType Directory -Force $proxyOut | Out-Null
    Copy-Item "$me\proxy\*" $proxyOut -Force
    Push-Location $proxyOut
    try {
        & $dxc -nologo -T vs_6_0 -E main nullvs.hlsl -Fo nullvs.dxil
        if ($LASTEXITCODE -ne 0) { throw 'dxc failed on nullvs.hlsl' }
        $hex = ([IO.File]::ReadAllBytes("$proxyOut\nullvs.dxil") | ForEach-Object { '0x{0:x2}' -f $_ }) -join ','
        [IO.File]::WriteAllText("$proxyOut\nullvs.h", "#pragma once`nstatic const unsigned char kNullVs[] = {$hex};`n")
        $vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        if (-not $vs) { throw 'Visual Studio C++ x64 Build Tools not found.' }
        $clCmd = "ml64 /nologo /c /Fo exports.obj exports.asm && ml64 /nologo /c /Fo genhooks.obj genhooks.asm && cl /nologo /LD /O2 /Oi /GL /Gy /Gw /arch:AVX2 /DNDEBUG /Zi /EHsc /std:c++17 /W3 /D_CRT_SECURE_NO_WARNINGS proxy.cpp exports.obj genhooks.obj /Fe:d3d12.dll /link /DEF:d3d12.def /DEBUG /PDBALTPATH:%%_PDB%% /OPT:REF /OPT:ICF /LTCG"
        [IO.File]::WriteAllText("$proxyOut\b.cmd", "@echo off`r`ncall `"$vs\VC\Auxiliary\Build\vcvars64.bat`" >nul`r`ncd /d `"%~dp0`"`r`n$clCmd`r`n")
        $ErrorActionPreference = 'Continue'
        & cmd /c "`"$proxyOut\b.cmd`""
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path "$proxyOut\d3d12.dll")) { throw 'Failed to compile meshemu d3d12.dll' }
        $ErrorActionPreference = 'Stop'
        Copy-Item "$proxyOut\d3d12.dll" (Join-Path $OutDir 'd3d12.dll') -Force
    } finally {
        Pop-Location
    }

    $convTarget = Join-Path $meTarget 'conv'
    $env:CARGO_TARGET_DIR = $convTarget
    $env:CARGO_ENCODED_RUSTFLAGS = $null
    $env:RUSTFLAGS = $null
    Push-Location "$me\conv"
    try {
        $ErrorActionPreference = 'Continue'
        & cargo build --release --locked
        if ($LASTEXITCODE -ne 0) { throw "cargo build meshemu-conv failed ($LASTEXITCODE)" }
        $ErrorActionPreference = 'Stop'
        Copy-Item (Join-Path $convTarget 'release\meshemu-conv.exe') (Join-Path $OutDir 'meshemu\tools\meshemu-conv.exe') -Force
    } finally {
        Pop-Location
        Remove-Item Env:CARGO_TARGET_DIR -ErrorAction SilentlyContinue
    }
    foreach ($f in 'LICENSE', 'README.md', 'THIRD_PARTY_NOTICES.md', 'CHANGELOG.md') {
        Copy-Item (Join-Path $me $f) (Join-Path $OutDir 'meshemu') -Force
    }
    Write-Host "Built d3d12.dll and meshemu-conv.exe"
}

# 3. Copy Pascal Vodka Continued launcher and configs
Write-Host "`n[3/4] Staging Pascal Vodka Continued configs and launcher..."
Copy-Item "$PSScriptRoot\Play-Pascal-Vodka.cmd", "$PSScriptRoot\ambient-live-default.txt", "$PSScriptRoot\settings-pascal-vodka.ini", "$PSScriptRoot\controls-qwerty.ini", "$PSScriptRoot\meshemu-corner-update.ps1" $OutDir -Force
Copy-Item "$PSScriptRoot\meshemu\*" (Join-Path $OutDir 'meshemu') -Force
Copy-Item (Join-Path $repo 'LICENSE') (Join-Path $OutDir 'LICENSE') -Force

# 4. Fetch verified runtimes (Agility SDK, FSR 3.1, SDL3, DXC 1.8.2502 dxcompiler.dll)
if (-not $SkipRuntimes) {
    Write-Host "`n[4/4] Fetching verified runtimes (D3D12 Agility SDK, AMD FSR 3.1, SDL3, DXC dxcompiler.dll)..."
    & (Join-Path $repo 'scripts\get-runtimes.ps1') -Destination $OutDir -Components D3D12,FSR,SDL3
    $dxcompiler = Join-Path $OutDir 'meshemu\tools\dxcompiler.dll'
    if (-not (Test-Path -LiteralPath $dxcompiler)) {
        . (Join-Path $repo 'meshemu\get-dxc.ps1')
        Get-DxcRelease (Join-Path $OutDir 'meshemu\tools') @('dxcompiler.dll')
    }
}

Write-Host "`nReady! Run: $OutDir\Play-Pascal-Vodka.cmd"
