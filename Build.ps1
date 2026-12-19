#requires -Version 7.1
param([string]$Compiler="$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe")
$ErrorActionPreference='Stop'
if(!(Test-Path -LiteralPath $Compiler)){throw 'Supply -Compiler with the path to ISCC.exe (Inno Setup 6).'}
$dist=Join-Path $PSScriptRoot dist
New-Item -ItemType Directory -Force $dist | Out-Null
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe "/out:$dist\TrayBattery.exe" (Join-Path $PSScriptRoot 'BatteryLauncher.cs')
if($LASTEXITCODE){throw 'Launcher build failed'}
& $Compiler /Qp (Join-Path $PSScriptRoot 'TrayBattery.iss')
if($LASTEXITCODE){throw 'Installer build failed'}
$setup=Get-Item "$dist\TrayBattery-Setup-x64.exe"
"$((Get-FileHash $setup).Hash.ToLowerInvariant())  $($setup.Name)" | Set-Content "$dist\SHA256SUMS.txt" -Encoding ascii
