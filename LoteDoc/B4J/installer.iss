; Makes LoteDoc-<version>-setup.exe, the Windows installer, with Inno Setup (https://jrsoftware.org/isdl.php).
; First build the package in B4J (Project > Build Standalone Package). Then open this file in Inno Setup and choose Build > Compile.
; It installs for the current user, without the administrator password, because LoteDoc keeps its data in bin\Data
; and the Update button replaces the program. Windows does not allow either of these in Program Files.
#define Build AddBackslash(SourcePath) + "Objects\temp\build"
#define Version GetStringFileInfo(Build + "\bin\LoteDoc.exe", "ProductVersion")
#if Version == ""
  #error Build the package in B4J first
#endif

[Setup]
; Never change AppId: with it, a newer installer replaces the version that is there
AppId={{7E0B6C52-4A0D-4B7E-9C35-1D2F8A64B913}
AppName=LoteDoc
AppVersion={#Version}
AppVerName=LoteDoc {#Version}
AppPublisher=Abdul Cadre Hassamo
AppPublisherURL=https://abdullcadre.github.io/
AppUpdatesURL=https://github.com/abdullcadre/LoteDoc/releases
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\LoteDoc
DisableDirPage=yes
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
SetupIconFile=..\..\Assets\Icons\windows\lotedoc.ico
UninstallDisplayIcon={app}\bin\LoteDoc.exe
OutputDir=Objects\{#Version}
OutputBaseFilename=LoteDoc-{#Version}-setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "pt"; MessagesFile: "compiler:Languages\Portuguese.isl"

[CustomMessages]
en.DeleteData=Do you also want to delete the templates, the history and the documents saved in the LoteDoc folder? This cannot be undone.
pt.DeleteData=Quer também apagar os modelos, o histórico e os documentos guardados na pasta do LoteDoc? Não é possível recuperá-los.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"

[Files]
; bin\Data holds the batches and templates of the computer that made the build
Source: "{#Build}\*"; DestDir: "{app}"; Excludes: "\bin\Data,\run_debug.bat"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\LoteDoc"; Filename: "{app}\LoteDoc.exe"; WorkingDir: "{app}"; IconFilename: "{app}\bin\LoteDoc.exe"
Name: "{autodesktop}\LoteDoc"; Filename: "{app}\LoteDoc.exe"; WorkingDir: "{app}"; IconFilename: "{app}\bin\LoteDoc.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\LoteDoc.exe"; WorkingDir: "{app}"; Description: "{cm:LaunchProgram,LoteDoc}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Written by the Update button
Type: files; Name: "{app}\portable.txt"

[Code]
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Data: String;
begin
  if CurUninstallStep <> usPostUninstall then
    Exit;
  Data := ExpandConstant('{app}\bin\Data');
  if DirExists(Data) then
    if SuppressibleMsgBox(CustomMessage('DeleteData'), mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES then
    begin
      DelTree(Data, True, True, True);
      RemoveDir(ExpandConstant('{app}\bin'));
      RemoveDir(ExpandConstant('{app}'));
    end;
end;
