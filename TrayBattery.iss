#define Version "1.0.0"
[Setup]
AppId=jim51.TrayBattery
AppName=TrayBattery
AppVersion={#Version}
AppPublisher=jim51
AppPublisherURL=https://github.com/jim51/TrayBattery
DefaultDirName={localappdata}\Programs\TrayBattery
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
OutputDir=dist
OutputBaseFilename=TrayBattery-Setup-x64
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
AppMutex=Local\jim51.TrayBattery
UninstallDisplayIcon={app}\TrayBattery.exe
DisableProgramGroupPage=yes
[Tasks]
Name: "startup"; Description: "Start TrayBattery when I sign in"
[Files]
Source: "dist\TrayBattery.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "Battery.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "README*.md"; DestDir: "{app}"; Flags: ignoreversion
[Icons]
Name: "{userprograms}\TrayBattery"; Filename: "{app}\TrayBattery.exe"
Name: "{userstartup}\TrayBattery"; Filename: "{app}\TrayBattery.exe"; Parameters: "-Tray"; Tasks: startup
[Run]
Filename: "{app}\TrayBattery.exe"; Parameters: "-Tray"; Description: "Launch TrayBattery"; Flags: nowait postinstall skipifsilent
[Code]
function InitializeSetup(): Boolean;
begin
  Result := FileExists(ExpandConstant('{commonpf64}\PowerShell\7\pwsh.exe'));
  if not Result then
    SuppressibleMsgBox('Install PowerShell 7 x64 in Program Files first, then rerun Setup. https://aka.ms/powershell-release?tag=stable', mbError, MB_OK, IDOK);
end;
