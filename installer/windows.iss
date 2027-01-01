; Windows installer. Build: ISCC /DSource=<exported windows folder> /O<output folder> installer\windows.iss
#ifndef Source
  #define Source "..\build\windows"
#endif

[Setup]
AppId={{B0A8E7C4-5D1F-4E0B-9C55-3A6C2F7E1D92}
AppName=PNGTuber Rejig
AppVersion=1.5
AppPublisher=bluefroguk1
AppPublisherURL=https://github.com/bluefroguk1/PNGTuber-Rejig
; Per user, so no administrator prompt.
PrivilegesRequired=lowest
DefaultDirName={autopf}\PNGTuber Rejig
DisableProgramGroupPage=yes
LicenseFile=..\LICENSE
SetupIconFile=..\icon.ico
UninstallDisplayIcon={app}\PNGTuber-Rejig.exe
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=PNGTuber-Rejig-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked

[Files]
Source: "{#Source}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\PNGTuber Rejig"; Filename: "{app}\PNGTuber-Rejig.exe"
Name: "{autodesktop}\PNGTuber Rejig"; Filename: "{app}\PNGTuber-Rejig.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\PNGTuber-Rejig.exe"; Description: "Start PNGTuber Rejig"; Flags: nowait postinstall skipifsilent
; An update started from inside Rejig reopens it.
Filename: "{app}\PNGTuber-Rejig.exe"; Flags: nowait; Check: Relaunching

[Code]
function Relaunching: Boolean;
begin
  Result := ExpandConstant('{param:relaunch|0}') = '1';
end;
