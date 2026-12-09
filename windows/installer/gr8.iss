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
AppName=GR8
AppVersion={#AppVersion}
AppPublisher=GR8 Academy
AppPublisherURL=https://gr8.academy
DefaultDirName={localappdata}\Programs\GR8
DefaultGroupName=GR8
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#OutputDir}
OutputBaseFilename=GR8-Setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\gr8_app.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Excludes: "*.pdb"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{userprograms}\GR8"; Filename: "{app}\gr8_app.exe"; WorkingDir: "{app}"; IconFilename: "{app}\gr8_app.exe"
Name: "{userdesktop}\GR8"; Filename: "{app}\gr8_app.exe"; WorkingDir: "{app}"; IconFilename: "{app}\gr8_app.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\gr8_app.exe"; Description: "Open GR8"; Flags: nowait postinstall skipifsilent
