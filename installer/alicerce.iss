; Instalador do Alicerce para Windows (Inno Setup 6).
; Gere com installer\build-installer.ps1: ele faz o build de release, copia as DLLs
; do Visual C++ e passa a versão do pubspec.yaml do app (/DAppVersion=X.Y.Z).
; Os caminhos abaixo são relativos a esta pasta (installer\).

#define AppName "Alicerce"
#ifndef AppVersion
  ; Compilado direto pelo Inno Setup, sem o script: versão de desenvolvimento.
  #define AppVersion "0.0.0"
#endif
#define ReleaseDir "..\apps\alicerce_app\build\windows\x64\runner\Release"

[Setup]
; O mesmo AppId em versões novas faz o instalador atualizar por cima.
AppId={{br.com.dcbsys.alicerce}
AppName={#AppName}
AppVersion={#AppVersion}
VersionInfoVersion={#AppVersion}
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
