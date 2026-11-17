param(
    [string]$Version = '0.1.0',
    [string]$Lazbuild = 'C:\lazarus\lazbuild.exe',
    [string]$Iscc = 'C:\Program Files\Inno Setup 7\ISCC.exe'
)
$ErrorActionPreference = 'Stop'
if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw 'Version must be X.Y.Z' }
$root = 'D:\works\OburecGH\Lazarus\SignalStudio'
$project = Join-Path $root 'docs\src\SignalStudio.lpi'
$binary = Join-Path $PSScriptRoot 'lib\SignalStudio.exe'
foreach ($tool in @($Lazbuild, $Iscc)) {
    if (-not (Test-Path -LiteralPath $tool)) { throw "Build tool not found: $tool" }
}
New-Item -ItemType Directory -Force (Split-Path $binary) | Out-Null
& $Lazbuild -B "--opt=-o$binary" $project
if ($LASTEXITCODE -ne 0) { throw 'SignalStudio Windows build failed' }
& $Iscc "/DAppVersion=$Version" "/DAppBinary=$binary" (Join-Path $PSScriptRoot 'SignalStudio.iss')
if ($LASTEXITCODE -ne 0) { throw 'SignalStudio Inno Setup build failed' }
Get-FileHash -Algorithm SHA256 (Join-Path $PSScriptRoot "Output\SignalStudio-Setup-$Version-win64.exe")

