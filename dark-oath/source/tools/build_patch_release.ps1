param([string]$Godot = 'D:/Godot/Godot_v4.7-stable_win64_console.exe')
$ErrorActionPreference = 'Stop'
$sourceRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$gameRoot = (Resolve-Path (Join-Path $sourceRoot '..')).Path
$webOutput = Join-Path $gameRoot 'build/patch-ready-web'
$bundleOutput = Join-Path $gameRoot 'bundle'
New-Item -ItemType Directory -Force $webOutput, $bundleOutput | Out-Null
& $Godot --headless --path $sourceRoot --script tools/build_act2_pack.gd
if ($LASTEXITCODE -ne 0) { throw 'Act II pack failed' }
& $Godot --headless --path $sourceRoot --editor --import --quit
if ($LASTEXITCODE -ne 0) { throw 'Import failed' }
& $Godot --headless --path $sourceRoot --export-release Web (Join-Path $webOutput 'index.html')
if ($LASTEXITCODE -ne 0) { throw 'Web export failed' }
Copy-Item -LiteralPath (Join-Path $sourceRoot 'art/logo/loading.png') -Destination (Join-Path $webOutput 'loading.png')
Copy-Item -LiteralPath (Join-Path $webOutput 'index.pck') -Destination (Join-Path $bundleOutput 'act1-base.pck')
$checksums = foreach ($fileName in @('act1-base.pck','act2-1.0.0.pck','manifest.json')) {
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $bundleOutput $fileName)).Hash.ToLowerInvariant()
    "$hash  $fileName"
}
Set-Content -LiteralPath (Join-Path $bundleOutput 'SHA256SUMS.txt') -Value $checksums -Encoding ascii
Compress-Archive -Path @((Join-Path $webOutput '*'), $bundleOutput) -DestinationPath (Join-Path $gameRoot 'build/dark-oath-patch-release.zip') -Force
Write-Output "Release ready: $gameRoot/build/dark-oath-patch-release.zip"
