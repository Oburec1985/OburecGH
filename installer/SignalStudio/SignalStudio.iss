#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif
#ifndef AppBinary
  #define AppBinary "..\..\docs\src\lib\x86_64-win64\SignalStudio.exe"
#endif

[Setup]
AppId={{6C92B86F-4708-4DCC-8292-A0973C96BC51}
AppName=SignalStudio
AppVersion={#AppVersion}
AppPublisher=Mera
DefaultDirName={commonpf64}\Mera\SignalStudio
DefaultGroupName=Mera\SignalStudio
DisableProgramGroupPage=yes
OutputDir=Output
OutputBaseFilename=SignalStudio-Setup-{#AppVersion}-win64
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
WizardStyle=modern
SetupIconFile=SignalStudio.ico
UninstallDisplayIcon={app}\SignalStudio.ico

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Tasks]
Name: "desktopicon"; Description: "Создать ярлык на рабочем столе"; Flags: unchecked

[Files]
Source: "{#AppBinary}"; DestDir: "{app}"; Flags: ignoreversion
Source: "SignalStudio.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\SignalStudio"; Filename: "{app}\SignalStudio.exe"; IconFilename: "{app}\SignalStudio.ico"
Name: "{commondesktop}\SignalStudio"; Filename: "{app}\SignalStudio.exe"; IconFilename: "{app}\SignalStudio.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\SignalStudio.exe"; Description: "Запустить SignalStudio"; Flags: nowait postinstall skipifsilent
