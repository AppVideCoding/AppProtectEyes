; ============================================================
; Inno Setup Script - Protect Eyes AI Installer
; Tạo bộ cài đặt chuyên nghiệp cho ứng dụng Protect Eyes AI
; ============================================================

#define MyAppName "Protect Eyes AI"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Protect Eyes AI Team"
#define MyAppURL "https://github.com/your-repo/protect-eyes-ai"
#define MyAppExeName "app_protect_eyes.exe"

; Đường dẫn tuyệt đối đến thư mục Release của Flutter build
#define ReleasePath "d:\04_Videcoding\AppProtectEyes\app_protect_eyes\build\windows\x64\runner\Release"
#define AssetsPath "d:\04_Videcoding\AppProtectEyes\app_protect_eyes\assets"

[Setup]
; Thông tin cơ bản của bộ cài đặt
AppId={{B3D7A1C4-E5F6-4890-9BCD-EF1234567890}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}

; Thư mục cài đặt mặc định
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}

; Cho phép người dùng chọn có tạo shortcut Desktop không
AllowNoIcons=yes

; File cài đặt đầu ra
OutputDir=d:\04_Videcoding\AppProtectEyes\app_protect_eyes\installer_output
OutputBaseFilename=ProtectEyesAI_Setup_v{#MyAppVersion}

; Icon cho bộ cài đặt
SetupIconFile={#AssetsPath}\app_icon.ico
UninstallDisplayIcon={app}\{#MyAppExeName}

; Nén file để giảm dung lượng
Compression=lzma2/ultra64
SolidCompression=yes

; Giao diện cài đặt hiện đại
WizardStyle=modern
WizardSizePercent=110

; Yêu cầu quyền Admin để cài vào Program Files
PrivilegesRequired=admin

; (Không sử dụng LicenseFile và InfoBeforeFile)

; Kiến trúc 64-bit
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
; Ngôn ngữ mặc định: Tiếng Anh (Inno Setup không có sẵn tiếng Việt)
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
; Tùy chọn tạo shortcut trên Desktop
Name: "desktopicon"; Description: "Tạo biểu tượng trên Desktop"

[Files]
; === Copy toàn bộ file từ thư mục Release vào thư mục cài đặt ===

; File thực thi chính
Source: "{#ReleasePath}\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion

; Tất cả file DLL đi kèm
Source: "{#ReleasePath}\*.dll"; DestDir: "{app}"; Flags: ignoreversion

; File JSON
Source: "{#ReleasePath}\*.json"; DestDir: "{app}"; Flags: ignoreversion

; Thư mục data (chứa flutter_assets, app.so, icudtl.dat)
Source: "{#ReleasePath}\data\*"; DestDir: "{app}\data"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
; Shortcut trong Start Menu
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{group}\Gỡ cài đặt {#MyAppName}"; Filename: "{uninstallexe}"

; Shortcut trên Desktop (nếu người dùng chọn)
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
; Tự động mở ứng dụng sau khi cài đặt xong (tùy chọn)
Filename: "{app}\{#MyAppExeName}"; Description: "Mở {#MyAppName} ngay bây giờ"; Flags: nowait postinstall skipifsilent
