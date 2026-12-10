; Claude Account Switcher - setup program
; Built by the GitHub Actions workflow in .github/workflows/build.yml with Inno Setup 6:
;   ISCC.exe /DAppVersion=1.4.1 installer\ClaudeSwitcher.iss
; Installs for the current Windows user only (no admin rights), then runs ClaudeSwitcher.ps1 -Install
; hidden, so nobody needs a console window or PowerShell.

#ifndef AppVersion
  #define AppVersion "0.0"
#endif
#define RepoUrl "https://github.com/blackrowan-studio/claude-account-switcher"

[Setup]
AppId={{C239B974-4911-4960-AA31-34072B29FD32}
AppName=Claude Switcher
AppVersion={#AppVersion}
AppVerName=Claude Switcher {#AppVersion}
AppPublisher=Blackrowan Studio (free community tool, not made by Anthropic)
AppPublisherURL={#RepoUrl}
AppSupportURL={#RepoUrl}/issues
AppUpdatesURL={#RepoUrl}/releases
DefaultDirName={localappdata}\ClaudeSwitcher
DisableDirPage=yes
DisableProgramGroupPage=yes
UsePreviousAppDir=no
PrivilegesRequired=lowest
OutputDir=Output
OutputBaseFilename=ClaudeSwitcher-Setup-{#AppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
WizardImageFile=images\wizard-large-100.bmp,images\wizard-large-150.bmp,images\wizard-large-200.bmp
WizardSmallImageFile=images\wizard-small-100.bmp,images\wizard-small-150.bmp,images\wizard-small-200.bmp
SetupIconFile=..\assets\claude-switcher.ico
CloseApplications=no
UninstallDisplayName=Claude Switcher
UninstallDisplayIcon={app}\claude-switcher.ico
SetupLogging=yes

[Files]
Source: "..\src\ClaudeSwitcher.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\CHANGELOG.md"; DestDir: "{app}"; DestName: "RELEASE-NOTES.txt"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion
Source: "..\assets\claude-switcher.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
; The account shortcuts and the tray shortcut are made by the script itself (it knows the account names).
Name: "{userprograms}\Claude Switcher\Uninstall Claude Switcher"; Filename: "{uninstallexe}"; IconFilename: "{app}\claude-switcher.ico"

[UninstallRun]
; Removes the tray icon, shortcuts, link router and settings. Saved accounts and backups are kept.
Filename: "{sysnative}\WindowsPowerShell\v1.0\powershell.exe"; \
  Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\ClaudeSwitcher.ps1"" -Uninstall -Force -FromInstaller"; \
  Flags: runhidden waituntilterminated; RunOnceId: "RemoveSwitcher"

[Code]
var
  NamesPage: TInputQueryWizardPage;
  WasSetUp: Boolean;
  SetupFailed: Boolean;

function IsSetUp: Boolean;
begin
  // config.json exists once the switcher has been set up; setup then keeps the existing accounts.
  Result := FileExists(ExpandConstant('{localappdata}\ClaudeSwitcher\config.json'));
end;

procedure InitializeWizard;
begin
  WasSetUp := IsSetUp;
  NamesPage := CreateInputQueryPage(wpWelcome,
    'Name your Claude accounts',
    'Before you continue, open the Claude desktop app and make sure it''s signed in to one of your accounts.',
    'Give the account Claude is signed in to right now a short name. Then name your other account(s); separate several names with commas.');
  NamesPage.Add('Account Claude is signed in to now:', False);
  NamesPage.Add('Your other account(s):', False);
  NamesPage.Values[0] := 'Work';
  NamesPage.Values[1] := 'Personal';
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := (PageID = NamesPage.ID) and WasSetUp;
end;

function IsValidName(const S: String): Boolean;
var
  I: Integer;
  C: String;
begin
  // Same rule as the script: starts with a letter or number; letters, numbers, spaces, . _ - ; up to 30 characters.
  Result := (Length(S) >= 1) and (Length(S) <= 30);
  if not Result then Exit;
  for I := 1 to Length(S) do begin
    C := Copy(S, I, 1);
    if Pos(Uppercase(C), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789') = 0 then begin
      if (I = 1) or (Pos(C, ' ._-') = 0) then begin
        Result := False;
        Exit;
      end;
    end;
  end;
end;

function OtherNamesValid(const S: String): Boolean;
var
  Rest, Part: String;
  P, Count: Integer;
begin
  Result := True;
  Count := 0;
  Rest := S;
  while Rest <> '' do begin
    P := Pos(',', Rest);
    if P = 0 then begin
      Part := Trim(Rest);
      Rest := '';
    end else begin
      Part := Trim(Copy(Rest, 1, P - 1));
      Rest := Copy(Rest, P + 1, Length(Rest));
    end;
    if Part <> '' then begin
      Count := Count + 1;
      if not IsValidName(Part) then Result := False;
    end;
  end;
  if Count = 0 then Result := False;
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
  if CurPageID = NamesPage.ID then begin
    if not IsValidName(Trim(NamesPage.Values[0])) then begin
      MsgBox('Please give the account Claude is signed in to a name: letters, numbers, spaces, dots, dashes or underscores, up to 30 characters, starting with a letter or number.', mbError, MB_OK);
      Result := False;
    end else if not OtherNamesValid(NamesPage.Values[1]) then begin
      MsgBox('Please name at least one other account. Use letters, numbers, spaces, dots, dashes or underscores (up to 30 characters each, starting with a letter or number), and separate several names with commas.', mbError, MB_OK);
      Result := False;
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Params: String;
  Code: Integer;
begin
  if CurStep = ssPostInstall then begin
    Params := '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' +
      ExpandConstant('{app}\ClaudeSwitcher.ps1') + '" -Install -FromInstaller';
    if not WasSetUp then
      Params := Params + ' -CurrentProfile "' + Trim(NamesPage.Values[0]) +
        '" -OtherProfiles "' + Trim(NamesPage.Values[1]) + '"';
    WizardForm.StatusLabel.Caption := 'Setting up Claude Switcher...';
    // 64-bit PowerShell on 64-bit Windows ({sysnative}), so the script can see Claude's processes.
    if not Exec(ExpandConstant('{sysnative}\WindowsPowerShell\v1.0\powershell.exe'), Params,
                ExpandConstant('{app}'), SW_HIDE, ewWaitUntilTerminated, Code) then begin
      Log('Could not start PowerShell: ' + SysErrorMessage(Code));
      SetupFailed := True;
    end else if Code <> 0 then begin
      // The script has already shown a pop-up saying what went wrong.
      Log('ClaudeSwitcher.ps1 -Install exited with code ' + IntToStr(Code));
      SetupFailed := True;
    end;
  end;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpFinished then begin
    if SetupFailed then
      WizardForm.FinishedLabel.Caption :=
        'The files were installed, but Claude Switcher couldn''t finish setting up (a message said why).' + #13#10#13#10 +
        'Fix that - usually by opening Claude and signing in to one of your accounts - then run this setup again.'
    else
      WizardForm.FinishedLabel.Caption :=
        'Claude Switcher is running. Its icon is by the clock (look under the ^ arrow): right-click it to switch accounts, or press Ctrl+Alt+F8.' + #13#10#13#10 +
        'The first time you switch to a new account, Claude opens signed out. Sign in once and it''s saved.';
  end;
end;
