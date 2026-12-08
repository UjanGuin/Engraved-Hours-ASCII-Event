#define Product "Engraved Hours"
#define AppVersion GetEnv("ENGRAVED_HOURS_VERSION")
[Setup]
AppId={{6ACA6677-1CC5-4206-BE5C-D3BD9EC87BD8}
AppName={#Product}
AppVersion={#AppVersion}
AppPublisher=UjanGuin
AppPublisherURL=https://github.com/UjanGuin/Engraved-Hours-ASCII-Event
DefaultDirName={localappdata}\Programs\Engraved Hours
DefaultGroupName={#Product}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern
SetupIconFile=Hourglass.ico
UninstallDisplayIcon={app}\EngravedHoursLauncher.exe
OutputDir=..\release
OutputBaseFilename=EngravedHours-Setup
Compression=lzma2/fast
SolidCompression=yes
CloseApplications=force
RestartApplications=no
SignTool=EHRelease
SignedUninstaller=yes

[Files]
Source: "..\release\app\*"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Engraved Hours"; Filename: "{app}\EngravedHoursLauncher.exe"

[Run]
Filename: "{app}\EngravedHoursLauncher.exe"; Parameters: "--detect-display"; Flags: runhidden waituntilterminated
Filename: "{app}\EngravedHoursLauncher.exe"; Description: "Launch Engraved Hours"; Flags: nowait postinstall skipifsilent
Filename: "{app}\EngravedHoursLauncher.exe"; Flags: nowait; Check: IsLauncherUpdate

[Code]
function IsLauncherUpdate(): Boolean;
begin
  Result := ExpandConstant('{param:LAUNCHERUPDATE|0}') = '1';
end;
