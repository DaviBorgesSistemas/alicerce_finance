; Instalador do Alicerce para Windows (Inno Setup 6).
; Antes de compilar: flutter build windows --release e copiar para a pasta Release
; as DLLs msvcp140.dll, vcruntime140.dll e vcruntime140_1.dll (de C:\Windows\System32).
; Os caminhos abaixo são relativos a esta pasta (installer\).

#define AppName "Alicerce"
#define AppVersion "1.0.0"
#define ReleaseDir "..\apps\alicerce_app\build\windows\x64\runner\Release"

[Setup]
; O mesmo AppId em versões novas faz o instalador atualizar por cima.
AppId={{br.com.dcbsys.alicerce}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=DCB Sys
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
OutputDir=dist
OutputBaseFilename=Alicerce-Setup
SetupIconFile=..\apps\alicerce_app\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\alicerce.exe
Compression=lzma2
SolidCompression=yes
; Instala só para o usuário atual, sem pedir administrador.
PrivilegesRequired=lowest
ArchitecturesInstallIn64BitMode=x64compatible

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\alicerce.exe"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\alicerce.exe"

[Run]
Filename: "{app}\alicerce.exe"; Description: "Abrir o Alicerce"; Flags: nowait postinstall skipifsilent
