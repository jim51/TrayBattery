#define Version "1.1.0"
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

Source: "README*.md"; DestDir: "{app}"; Flags: ignoreversion
[InstallDelete]
Type: files; Name: "{app}\Battery.ps1"; Check: IsLegacyScript
[Icons]
Name: "{userprograms}\TrayBattery"; Filename: "{app}\TrayBattery.exe"
Name: "{userstartup}\TrayBattery"; Filename: "{app}\TrayBattery.exe"; Parameters: "-Tray"; Tasks: startup
[Run]
Filename: "{app}\TrayBattery.exe"; Parameters: "-Tray"; Description: "Launch TrayBattery"; Flags: nowait postinstall skipifsilent
[Code]
function IsLegacyScript(): Boolean;
var
  Path: String;
begin
  Path := ExpandConstant('{app}\Battery.ps1');
  Result := False;
  if FileExists(Path) then
    Result := CompareText(GetSHA256OfFile(Path), '9e259ac95841938196d40b1483a3ac673cbbac3156abe4146d953ad98eeaef3b') = 0;
end;
