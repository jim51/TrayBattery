# TrayBattery

**English** · [繁體中文](README.zh-TW.md)

See the lowest reported Bluetooth battery percentage in the Windows notification area. Click the number to see every device with a reading. The app runs locally, without a console window or a taskbar button.

[Download the Windows x64 installer](https://github.com/jim51/TrayBattery/releases/latest/download/TrayBattery-Setup-x64.exe) · [Releases and checksums](https://github.com/jim51/TrayBattery/releases/latest)

## Install

1. Use Windows 10 or 11 x64. Version 1.1 uses the built-in .NET Framework and Windows device APIs. **No separate PowerShell installation or script policy changes required.**
2. Download and run **TrayBattery-Setup-x64.exe**. This unsigned, per-user installer may trigger a Windows publisher warning. Compare the SHA-256 hash with the release checksum before running.
3. Keep **Start TrayBattery when I sign in** selected for automatic startup. Select **Launch TrayBattery** on the last page. If the icon is hidden, drag it from the overflow menu to the taskbar.

## Read the icon

| Display | Meaning |
| --- | --- |
| Green percentage | Lowest reported battery is above 20% |
| Orange percentage | At least one device is at 20% or below |
| Gray dash | Waiting for data, no valid readings, or a failed query |

Hover for a short summary. Click for the full list and last check time. Drag the header to move the panel. **−** hides it. **×** or right-click → **Exit** quits until you start it again or sign in with automatic startup enabled.

Only devices that Windows reports as connected are shown. If none are connected, the next scan replaces the percentage with a gray dash. The app groups Bluetooth PnP nodes by device container and uses the first valid 0–100 reading per group. It waits 10 seconds after each scan. Devices without a reading are omitted. No device names or readings are sent to a server.

## Update or remove

Exit from the tray first. Run the new installer to update, or remove **TrayBattery** in Windows Settings → Apps. The installer uses the current user's LocalAppData Programs folder. The app follows the Windows UI language (Traditional Chinese for Chinese locales, English otherwise). Setup is in English.

## Build and check

From the repository root in PowerShell 7, with [Inno Setup 6](https://jrsoftware.org/isinfo.php) and the .NET Framework 4.x C# compiler installed, run the following commands independently. For a non-default Inno installation, pass the full ISCC.exe path with the -Compiler parameter.

~~~powershell
pwsh -NoProfile -File ./Build.ps1
~~~

The installer and SHA256SUMS.txt are written to dist/. The check below tests display states, hide/restore and a live scan. Its output may contain personal device names. Redact them before sharing.

~~~powershell
(Start-Process -FilePath ./dist/TrayBattery.exe -ArgumentList '-Check' -Wait -PassThru -WindowStyle Hidden).ExitCode  # OK = 0
~~~
