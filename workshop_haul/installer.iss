; Inno Setup 脚本：把 Flutter Windows 构建产物打成一个安装程序 exe
#define AppName "WorkshopHaul"
#define AppVersion "1.0.0"
#define ExeName "workshop_haul.exe"

[Setup]
AppId={{8F3B2C1E-4D5A-4B7C-9E21-7A6C5D4B3A10}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=WorkshopHaul
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
OutputDir=.
OutputBaseFilename=WorkshopHaul-x86_64-Windows-Setup
SetupIconFile=assets\icons\app_icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
UninstallDisplayIcon={app}\{#ExeName}

[Languages]
#if FileExists("ChineseSimplified.isl")
Name: "chinesesimp"; MessagesFile: "ChineseSimplified.isl"
#else
Name: "english"; MessagesFile: "compiler:Default.isl"
#endif

[Tasks]
Name: "desktopicon"; Description: "创建桌面快捷方式"; GroupDescription: "附加任务："; Flags: unchecked

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#ExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#ExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#ExeName}"; Description: "立即运行 {#AppName}"; Flags: nowait postinstall skipifsilent
