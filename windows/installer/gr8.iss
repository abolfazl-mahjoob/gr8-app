; GR8 per-user development installer. Compile with package.ps1.
#ifndef ReleaseDir
  #error ReleaseDir is required
#endif
#ifndef OutputDir
  #error OutputDir is required
#endif
#ifndef AppVersion
  #error AppVersion is required
#endif

[Setup]
AppId={{8E66BD25-24AA-45FA-A699-435FBC7BB175}
AppName=GR8 Academy
AppVersion={#AppVersion}
AppPublisher=GR8 Academy
AppPublisherURL=https://gr8.academy
DefaultDirName={localappdata}\Programs\GR8
DefaultGroupName=GR8 Academy
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#OutputDir}
OutputBaseFilename=GR8 Installer
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\GR8 Academy.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked

[InstallDelete]
; Clean up only the exact old executable/shortcuts when upgrading.
Type: files; Name: "{app}\gr8_app.exe"
Type: files; Name: "{userprograms}\GR8.lnk"
Type: files; Name: "{userdesktop}\GR8.lnk"

[Files]
Source: "{#ReleaseDir}\gr8_app.exe"; DestDir: "{app}"; DestName: "GR8 Academy.exe"; Flags: ignoreversion
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Excludes: "*.pdb,gr8_app.exe"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{userprograms}\GR8 Academy"; Filename: "{app}\GR8 Academy.exe"; WorkingDir: "{app}"; IconFilename: "{app}\GR8 Academy.exe"
Name: "{userdesktop}\GR8 Academy"; Filename: "{app}\GR8 Academy.exe"; WorkingDir: "{app}"; IconFilename: "{app}\GR8 Academy.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\GR8 Academy.exe"; Description: "Open GR8 Academy"; Flags: nowait postinstall skipifsilent
