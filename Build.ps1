#requires -Version 7.1
param([string]$Compiler="$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe")
$ErrorActionPreference='Stop'
if(!(Test-Path -LiteralPath $Compiler)){throw 'Supply -Compiler with the path to ISCC.exe (Inno Setup 6).'}
$dist=Join-Path $PSScriptRoot dist
New-Item -ItemType Directory -Force $dist | Out-Null
& "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /target:winexe /platform:x64 "/lib:$env:windir\Microsoft.NET\Framework64\v4.0.30319\WPF" /r:WindowsBase.dll,PresentationCore.dll,PresentationFramework.dll,System.Xaml.dll "/resource:$PSScriptRoot\Panel.xaml,Panel.xaml" "/out:$dist\TrayBattery.exe" "$PSScriptRoot\TrayBattery.cs" "$PSScriptRoot\Bluetooth.cs"
if($LASTEXITCODE){throw 'Application build failed'}
& $Compiler /Qp (Join-Path $PSScriptRoot 'TrayBattery.iss')
if($LASTEXITCODE){throw 'Installer build failed'}
$setup=Get-Item "$dist\TrayBattery-Setup-x64.exe"
"$((Get-FileHash $setup).Hash.ToLowerInvariant())  $($setup.Name)" | Set-Content "$dist\SHA256SUMS.txt" -Encoding ascii
