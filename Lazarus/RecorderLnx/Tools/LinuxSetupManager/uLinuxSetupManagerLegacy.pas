unit uLinuxSetupManagerLegacy;

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses Classes;

function ExecuteLegacySetup(const Section: string; Args: TStrings;
  out Output: string): Integer;

implementation

uses SysUtils, Process, fpjson, uLinuxSetupManagerShareConfig
  {$IFDEF UNIX}, BaseUnix{$ENDIF};

const
  CRegistry = '/etc/recorderlnx/network-shares.d';
  CMountRoot = '/home/user/Сеть/MeraFiles';
  CCredentials = '/etc/samba/kip-obmen.credentials';
  CWolHelper = '/usr/local/sbin/recorderlnx-configure-wol';
  CSmbSettings = '/etc/recorderlnx/smb-server.conf';

function PublishedUsers(out AUser, AError: string): Boolean;
var lSettings: TStringList;
begin
  Result := True;
  AUser := '';
  AError := '';
  if not FileExists(CSmbSettings) then Exit;
  lSettings := TStringList.Create;
  try
    try
      lSettings.LoadFromFile(CSmbSettings);
      if Trim(lSettings.Values['User']) <> '' then
        AUser := Trim(lSettings.Values['User']);
    except
      on E: Exception do
      begin
        Result := False;
        AError := 'Не удалось прочитать настройки пользователя Samba: ' + E.Message;
      end;
    end;
  finally
    lSettings.Free;
  end;
end;

function Run(const ProgramName: string; const Arguments: array of string;
  out Text: string; const WorkingDir: string = ''): Boolean;
var
  P: TProcess;
  Buffer: array[0..4095] of Byte;
  Count, I: Integer;
  Stream: TMemoryStream;
begin
  Text := '';
  Result := False;
  P := TProcess.Create(nil);
  Stream := TMemoryStream.Create;
  try
    P.Executable := ProgramName;
    if WorkingDir <> '' then P.CurrentDirectory := WorkingDir;
    for I := Low(Arguments) to High(Arguments) do P.Parameters.Add(Arguments[I]);
    P.Options := [poUsePipes, poStderrToOutPut];
    try
      P.Execute;
      while P.Running or (P.Output.NumBytesAvailable > 0) do
      begin
        Count := P.Output.Read(Buffer, SizeOf(Buffer));
        if Count > 0 then Stream.WriteBuffer(Buffer, Count);
      end;
      P.WaitOnExit;
      SetLength(Text, Stream.Size);
      if Stream.Size > 0 then
      begin
        Stream.Position := 0;
        Stream.ReadBuffer(Text[1], Stream.Size);
      end;
      Result := P.ExitStatus = 0;
    except on E: Exception do Text := E.Message; end;
  finally
    Stream.Free;
    P.Free;
  end;
end;

function NeedRun(const ProgramName: string; const Arguments: array of string;
  out Output: string): Boolean; forward;
function SaveSystemFile(const Path, Content: string;
  out ErrorText: string): Boolean; forward;

function UserInfo(out UserName, HomeDir, ErrorText: string): Boolean;
var Uid, Entry: string; Parts: TStringArray;
begin
  Result := False;
  Uid := GetEnvironmentVariable('PKEXEC_UID');
  if Uid <> '' then
  begin
    if not Run('getent', ['passwd', Uid], Entry) then
    begin ErrorText := 'Пользователь PKEXEC_UID не найден.'; Exit; end;
    Parts := Entry.Split(':');
    if Length(Parts) < 6 then Exit;
    UserName := Parts[0];
    HomeDir := Parts[5];
  end
  else
  begin
    UserName := GetEnvironmentVariable('SUDO_USER');
    if UserName = '' then UserName := 'user';
    if not Run('getent', ['passwd', UserName], Entry) then
    begin ErrorText := 'Пользователь рабочего стола не найден.'; Exit; end;
    Parts := Entry.Split(':');
    if Length(Parts) < 6 then Exit;
    HomeDir := Parts[5];
  end;
  Result := (UserName <> '') and (HomeDir <> '') and
    (HomeDir[1] = '/');
  if not Result then ErrorText := 'Некорректная запись пользователя.';
end;

function SetMimeDefault(const UserName, HomeDir, DesktopId,
  MimeType: string; out Output: string): Boolean;
begin
  Result := Run('runuser', ['-u', UserName, '--', 'env',
    'HOME=' + HomeDir, 'XDG_CONFIG_HOME=' + HomeDir + '/.config',
    'xdg-mime', 'default', DesktopId, MimeType], Output);
end;

function XmlPackage(const MimeType, Extension, Comment: string): string;
var MagicRule: string;
begin
  MagicRule := '';
  if SameText(Extension, 'mera') then
    MagicRule := '    <magic priority="100"><match type="string" offset="0" value="[MERA]"/></magic>' + LineEnding;
  Result := '<?xml version="1.0" encoding="UTF-8"?>' + LineEnding +
    '<mime-info xmlns="http://www.freedesktop.org/standards/shared-mime-info">' + LineEnding +
    '  <mime-type type="' + MimeType + '">' + LineEnding +
    '    <comment>' + Comment + '</comment>' + LineEnding +
    '    <glob pattern="*.' + Extension + '" weight="100"/>' + LineEnding +
    MagicRule +
    '  </mime-type>' + LineEnding + '</mime-info>' + LineEnding;
end;

function DesktopArgument(const Value: string): string;
begin
  Result := StringReplace(Value, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '\"', [rfReplaceAll]);
  Result := StringReplace(Result, '$', '\$', [rfReplaceAll]);
  Result := StringReplace(Result, '`', '\`', [rfReplaceAll]);
  Result := '"' + Result + '"';
end;

function InstallAssociation(const Extension, MimeType, DesktopId,
  DesktopName, ExecArgs: string; out Output: string): Boolean;
var Desktop: string;
begin
  Result := False;
  if not SaveSystemFile('/usr/share/mime/packages/recorderlnx-' +
    Extension + '.xml', XmlPackage(MimeType, Extension, DesktopName), Output) then Exit;
  Desktop := '[Desktop Entry]' + LineEnding + 'Type=Application' + LineEnding +
    'Name=' + DesktopName + LineEnding +
    'Exec=/opt/mera/RecorderLnx/LinuxSetupManager --internal ' +
    ExecArgs + ' %f' + LineEnding +
    'Terminal=false' + LineEnding + 'MimeType=' + MimeType + ';';
  if Extension = 'mera' then
    Desktop += 'application/x-wine-extension-mera;';
  Desktop +=
    LineEnding + 'NoDisplay=true' + LineEnding +
    'Categories=Utility;' + LineEnding;
  if not SaveSystemFile('/usr/share/applications/' + DesktopId,
    Desktop, Output) then Exit;
  if not NeedRun('update-mime-database', ['/usr/share/mime'], Output) then Exit;
  Result := NeedRun('update-desktop-database',
    ['/usr/share/applications'], Output);
end;

function AssociateMera(const Args: TStrings; out Output: string): Integer;
var UserName, HomeDir: string;
begin
  Result := 1;
  if (Args.Count > 1) or ((Args.Count = 1) and
    not SameText(Args[0], 'signalstudio')) then
  begin Output := 'associate-mera [signalstudio]'; Exit; end;
  if not FileExists('/opt/mera/RecorderLnx/LinuxSetupManager') then
  begin Output := 'LinuxSetupManager не установлен в /opt/mera/RecorderLnx.'; Exit; end;
  if not UserInfo(UserName, HomeDir, Output) then Exit;
  if Args.Count = 1 then begin
    if not FileExists('/opt/mera/SignalStudio/SignalStudio') then
    begin Output := 'SignalStudio не найден в /opt/mera/SignalStudio.'; Exit; end;
    if not InstallAssociation('mera', 'application/x-mera-measurement',
      'recorderlnx-signalstudio.desktop', 'SignalStudio', 'open-associated ' +
      DesktopArgument('/opt/mera/SignalStudio/SignalStudio'), Output) then Exit;
    if not SetMimeDefault(UserName, HomeDir, 'recorderlnx-signalstudio.desktop',
      'application/x-mera-measurement', Output) then Exit;
    if not SetMimeDefault(UserName, HomeDir, 'recorderlnx-signalstudio.desktop',
      'application/x-wine-extension-mera', Output) then Exit;
    Output := '.mera -> SignalStudio (' + UserName + ')';
    Result := 0;
    Exit;
  end;
  if not InstallAssociation('mera', 'application/x-mera-measurement',
    'recorderlnx-winpos.desktop', 'WinPOS', 'open-mera', Output) then Exit;
  if not SetMimeDefault(UserName, HomeDir, 'recorderlnx-winpos.desktop',
    'application/x-mera-measurement', Output) then Exit;
  if not SetMimeDefault(UserName, HomeDir, 'recorderlnx-winpos.desktop',
    'application/x-wine-extension-mera', Output) then Exit;
  Output := '.mera -> WinPOS (' + UserName + ')';
  Result := 0;
end;

function AssociateFile(const Args: TStrings; out Output: string): Integer;
var Extension, ProgramName, UserName, HomeDir, MimeType, DesktopId: string;
    I: Integer;
begin
  Result := 1;
  if Args.Count <> 2 then
  begin Output := 'associate-file ФАЙЛ ПРОГРАММА'; Exit; end;
  if not FileExists(Args[0]) then
  begin Output := 'Файл-пример не найден.'; Exit; end;
  ProgramName := ExpandFileName(Args[1]);
  if (ProgramName[1] <> '/') or not FileExists(ProgramName) then
  begin Output := 'Программа не найдена.'; Exit; end;
  Extension := ExtractFileExt(Args[0]);
  if Extension = '' then
  begin Output := 'У файла нет расширения.'; Exit; end;
  Delete(Extension, 1, 1);
  Extension := LowerCase(Extension);
  for I := 1 to Length(Extension) do
    if not (Extension[I] in ['a'..'z','0'..'9','_','-']) then
    begin Output := 'Недопустимое расширение.'; Exit; end;
  if not UserInfo(UserName, HomeDir, Output) then Exit;
  MimeType := 'application/x-recorderlnx-' + Extension;
  DesktopId := 'recorderlnx-open-' + Extension + '.desktop';
  if not InstallAssociation(Extension, MimeType, DesktopId,
    ExtractFileName(ProgramName), 'open-associated ' +
    DesktopArgument(ProgramName), Output) then Exit;
  if not SetMimeDefault(UserName, HomeDir, DesktopId,
    MimeType, Output) then Exit;
  Output := '*.' + Extension + ' -> ' + ProgramName + ' (' + UserName + ')';
  Result := 0;
end;

function FindFileByName(const DirectoryName, FileName: string;
  MaxDepth: Integer): string;
var
  Info: TSearchRec;
  ItemPath: string;
begin
  Result := '';
  if (MaxDepth < 0) or not DirectoryExists(DirectoryName) then Exit;
  if FindFirst(IncludeTrailingPathDelimiter(DirectoryName) + '*', faAnyFile,
    Info) <> 0 then Exit;
  try
    repeat
      if (Info.Name = '.') or (Info.Name = '..') then Continue;
      ItemPath := IncludeTrailingPathDelimiter(DirectoryName) + Info.Name;
      if (Info.Attr and faDirectory) <> 0 then
        Result := FindFileByName(ItemPath, FileName, MaxDepth - 1)
      else if SameText(Info.Name, FileName) then
        Result := ItemPath;
      if Result <> '' then Exit;
    until FindNext(Info) <> 0;
  finally
    FindClose(Info);
  end;
end;

function ResolveWinPos(const Prefix: string): string;
const
  KnownPaths: array[0..3] of string = (
    '/drive_c/Program Files (x86)/Mera/WinPOS/WinPos.exe',
    '/drive_c/Program Files (x86)/MERA/WinPOS/WinPos.exe',
    '/drive_c/Program Files/Mera/WinPOS/WinPos.exe',
    '/drive_c/Program Files/MERA/WinPOS/WinPos.exe');
var
  I: Integer;
  ProgramsDir: string;
begin
  Result := '';
  for I := Low(KnownPaths) to High(KnownPaths) do
    if FileExists(Prefix + KnownPaths[I]) then Exit(Prefix + KnownPaths[I]);
  ProgramsDir := Prefix + '/drive_c/Program Files (x86)';
  Result := FindFileByName(ProgramsDir, 'WinPos.exe', 4);
  if Result <> '' then Exit;
  ProgramsDir := Prefix + '/drive_c/Program Files';
  Result := FindFileByName(ProgramsDir, 'WinPos.exe', 4);
end;

function FindWinPos(const HomeDir: string; out Prefix: string): string;
var
  Info: TSearchRec;
  Candidate: string;
begin
  Result := '';
  Prefix := GetEnvironmentVariable('WINEPREFIX');
  if Prefix <> '' then
  begin
    Result := ResolveWinPos(Prefix);
    if Result <> '' then Exit;
  end;
  Prefix := IncludeTrailingPathDelimiter(HomeDir) + '.wineetersoft';
  Result := ResolveWinPos(Prefix);
  if Result <> '' then Exit;
  Prefix := IncludeTrailingPathDelimiter(HomeDir) + '.wine';
  Result := ResolveWinPos(Prefix);
  if Result <> '' then Exit;
  if FindFirst(IncludeTrailingPathDelimiter(HomeDir) + '.wine*', faDirectory,
    Info) <> 0 then Exit;
  try
    repeat
      if (Info.Attr and faDirectory) = 0 then Continue;
      Candidate := IncludeTrailingPathDelimiter(HomeDir) + Info.Name;
      Prefix := Candidate;
      Result := ResolveWinPos(Prefix);
      if Result <> '' then Exit;
    until FindNext(Info) <> 0;
  finally
    FindClose(Info);
  end;
  Prefix := '';
end;

function OpenMera(const Args: TStrings; out Output: string): Integer;
var Prefix, WinPos, HomeDir: string;
begin
  Result := 1;
  if (Args.Count <> 1) or not FileExists(Args[0]) then
  begin Output := 'Файл замера не найден.'; Exit; end;
  HomeDir := GetEnvironmentVariable('HOME');
  WinPos := FindWinPos(HomeDir, Prefix);
  if not FileExists(WinPos) then
  begin Output := 'WinPOS не найден в Wine-префиксах: ' + HomeDir; Exit; end;
  if not Run('env', ['WINEPREFIX=' + Prefix, 'wine', 'start',
    '/ProgIDOpen', 'WinPos', ExpandFileName(Args[0])], Output) then Exit;
  Result := 0;
end;

function OpenAssociated(const Args: TStrings; out Output: string): Integer;
begin
  Result := 1;
  if (Args.Count <> 2) or (Args[0] = '') or (Args[0][1] <> '/') or
     not FileExists(Args[0]) or not FileExists(Args[1]) then
  begin Output := 'Программа или файл не найдены.'; Exit; end;
  if Run(Args[0], [ExpandFileName(Args[1])], Output) then Result := 0;
end;

function NeedRun(const ProgramName: string; const Arguments: array of string;
  out Output: string): Boolean;
begin
  Result := Run(ProgramName, Arguments, Output);
  if not Result then Output := ProgramName + ': ' + Trim(Output);
end;

function SafeToken(const Value: string; AllowDot: Boolean = True): Boolean;
var I: Integer;
begin
  Result := (Value <> '') and (Length(Value) <= 63) and
    (Value[1] <> '-') and (Value[Length(Value)] <> '-');
  if not Result then Exit;
  for I := 1 to Length(Value) do
    if not (Value[I] in ['a'..'z','A'..'Z','0'..'9','_','-']) and
       not (AllowDot and (Value[I] = '.')) then Exit(False);
end;

function SafeLocalName(const Value: string): Boolean;
var I: Integer;
begin
  Result := (Value <> '') and (Value <> '.') and (Value <> '..') and
    (Pos('/', Value) = 0) and (Pos('\', Value) = 0) and
    (Pos(#10, Value) = 0) and (Pos(#13, Value) = 0);
  if not Result then Exit;
  for I := 1 to Length(Value) do
    if Ord(Value[I]) < 32 then Exit(False);
end;

function SaveSystemFile(const Path, Content: string; out ErrorText: string): Boolean;
var Lines: TStringList;
begin
  Result := False;
  Lines := TStringList.Create;
  try
    if FileExists(Path) and not Run('cp', ['-p', '--', Path,
      Path + '.recorderlnx.bak'], ErrorText) then
    begin ErrorText := 'Не удалось создать резервную копию ' + Path; Exit; end;
    Lines.Text := Content;
    try
      Lines.SaveToFile(Path);
      Result := True;
    except on E: Exception do ErrorText := E.Message; end;
  finally Lines.Free; end;
end;

function ReadValue(const Path, Key: string): string;
var Lines: TStringList; I: Integer;
begin
  Result := '';
  if not FileExists(Path) then Exit;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(Path);
    for I := 0 to Lines.Count - 1 do
      if Copy(Lines[I], 1, Length(Key) + 1) = Key + '=' then
        Exit(Copy(Lines[I], Length(Key) + 2, MaxInt));
  finally Lines.Free; end;
end;

function Hostname(const Args: TStrings; out Output: string): Integer;
var Name, OldName, Hosts: string; Lines: TStringList; I: Integer;
begin
  Result := 1;
  if Args.Count <> 1 then begin Output := 'Требуется новое имя ПК.'; Exit; end;
  Name := Args[0];
  if not SafeToken(Name, False) then begin Output := 'Недопустимое имя ПК.'; Exit; end;
  if not NeedRun('hostname', [], OldName) then begin Output := OldName; Exit; end;
  OldName := Trim(OldName);
  if not NeedRun('hostnamectl', ['set-hostname', Name], Output) then Exit;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile('/etc/hosts');
    Hosts := '';
    for I := 0 to Lines.Count - 1 do
    begin
      if (Pos('#', TrimLeft(Lines[I])) <> 1) and
         (Pos(OldName, Lines[I]) > 0) then
        Lines[I] := StringReplace(Lines[I], OldName, Name, [rfReplaceAll]);
      if Pos(Name, Lines[I]) > 0 then Hosts := Name;
    end;
    if Hosts = '' then Lines.Add('127.0.1.1' + #9 + Name);
    if not SaveSystemFile('/etc/hosts', Lines.Text, Output) then Exit;
  finally Lines.Free; end;
  Run('systemctl', ['try-reload-or-restart', 'smbd'], Hosts);
  Output := Name;
  Result := 0;
end;

function Wol(const Args: TStrings; out Output: string): Integer;
begin
  Result := 1;
  if not FileExists(CWolHelper) then
  begin Output := 'Не найден системный помощник Wake-on-LAN. Переустановите программу.'; Exit; end;
  if Args.Count = 0 then
  begin
    if not NeedRun(CWolHelper, [], Output) then Exit;
  end
  else if (Args.Count = 2) and (Args[0] = '--interface') then
  begin
    if not NeedRun(CWolHelper, ['--interface', Args[1]], Output) then Exit;
  end
  else
  begin
    Output := 'Использование: wol [--interface ИМЯ]';
    Exit;
  end;
  Result := 0;
end;

function ConfigPath(const LocalName: string): string;
var I: Integer; Base: string;
begin
  Base := LocalName;
  for I := 1 to Length(Base) do
    if not (Base[I] in ['a'..'z','A'..'Z','0'..'9','_','-','.']) then Base[I] := '_';
  Result := CRegistry + '/' + Base + '.ini';
end;

function FindConfig(const LocalName: string): string;
var Search: TSearchRec;
begin
  Result := ConfigPath(LocalName);
  if FileExists(Result) and (ReadValue(Result, 'LocalName') = LocalName) then Exit;
  Result := '';
  if FindFirst(CRegistry + '/*.ini', faAnyFile, Search) = 0 then
  try repeat
    if ReadValue(CRegistry + '/' + Search.Name, 'LocalName') = LocalName then
      Exit(CRegistry + '/' + Search.Name);
  until FindNext(Search) <> 0;
  finally FindClose(Search); end;
end;

function Mounted(const MountPoint: string): Boolean;
var Text: string;
begin Result := Run('mountpoint', ['-q', MountPoint], Text); end;

function UnmountPublishedRoot(const MountPoint: string;
  out ErrorText: string): Boolean;
var
  lNormalError: string;
begin
  ErrorText := '';
  if not Mounted(MountPoint) then
    Exit(True);
  if Run('umount', [MountPoint], ErrorText) then
    Exit(True);
  lNormalError := Trim(ErrorText);
  { Активный SMB-клиент может удерживать старый bind-mount. Lazy detach
    немедленно освобождает стабильную точку публикации для нового источника,
    а старые открытые дескрипторы закрываются ядром после отключения клиента. }
  if Run('umount', ['-l', MountPoint], ErrorText) then
  begin
    ErrorText := '';
    Exit(True);
  end;
  ErrorText := 'Не удалось отключить опубликованный ресурс ' + MountPoint +
    '. Обычное размонтирование: ' + lNormalError +
    '; lazy detach: ' + Trim(ErrorText);
  Result := False;
end;

function ShareMarker(const Name, Suffix: string): string;
begin
  Result := '# RECORDERLNX-SHARE-' + Name + '-' + Suffix;
end;

function ManagedShareRange(const Lines: TStrings; const Name: string;
  out First, Last: Integer): Boolean;
var I: Integer;
begin
  First := -1;
  Last := -1;
  for I := 0 to Lines.Count - 1 do
  begin
    if Trim(Lines[I]) = ShareMarker(Name, 'BEGIN') then First := I;
    if Trim(Lines[I]) = ShareMarker(Name, 'END') then
    begin Last := I; Break; end;
  end;
  Result := (First >= 0) and (Last > First);
end;

function ShareSource(const Name: string): string;
var Lines: TStringList; I: Integer; Marker, Entry: string;
begin
  Result := '';
  Marker := '# recorderlnx-share-' + Name + '-bind';
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile('/etc/fstab');
    for I := 0 to Lines.Count - 1 do
    begin
      Entry := Trim(Lines[I]);
      if (Entry <> '') and (Entry[1] <> '#') and
         (Pos(' ' + Marker, Entry) > 0) then
      begin
        Result := Copy(Entry, 1, Pos(' ', Entry) - 1);
        Result := StringReplace(Result, '\040', ' ', [rfReplaceAll]);
        Exit;
      end;
    end;
  finally Lines.Free; end;
end;

function ManagedShareList(out Output: string): Integer;
var lRaw, lFstab: TStringList; lItems: TJSONArray; lEffective: string;
begin
  Result := 1;
  // testparm resolves includes and inherited defaults; marker comments determine
  // ownership/editing policy only, never visibility of an existing Samba share.
  if not Run('/usr/bin/testparm', ['-s'], lEffective) then
  begin Output := 'Не удалось прочитать конфигурацию Samba: ' + Trim(lEffective); Exit; end;
  lRaw := TStringList.Create;
  lFstab := TStringList.Create;
  try
    lRaw.LoadFromFile('/etc/samba/smb.conf');
    lFstab.LoadFromFile('/etc/fstab');
    lItems := SambaShareList(lEffective, lRaw.Text, lFstab.Text);
    try Output := lItems.AsJSON; finally lItems.Free; end;
    Result := 0;
  finally lFstab.Free; lRaw.Free; end;
end;

function SameDirectory(const Left, Right: string): Boolean;
var A, B: string;
begin
  Result := Run('stat', ['-Lc', '%d:%i', '--', Left], A) and
    Run('stat', ['-Lc', '%d:%i', '--', Right], B) and
    (Trim(A) = Trim(B));
end;

function ValidPublishedSource(const Path: string; out Source,
  Output: string): Boolean;
var I: Integer;
begin
  Result := False;
  for I := 1 to Length(Path) do
    if Ord(Path[I]) < 32 then
    begin Output := 'Путь содержит недопустимый управляющий символ.'; Exit; end;
  if not NeedRun('readlink', ['-f', '--', Path], Source) then
  begin Output := Source; Exit; end;
  Source := Trim(Source);
  if (Source = '/') or not DirectoryExists(Source) then
  begin Output := 'Каталог не существует или выбран корень файловой системы.'; Exit; end;
  Result := True;
end;

function RestoreConfigFile(const Path, Content: string): Boolean;
var Lines: TStringList;
begin
  Result := False;
  Lines := TStringList.Create;
  try
    Lines.Text := Content;
    try Lines.SaveToFile(Path); Result := True;
    except end;
  finally Lines.Free; end;
end;

function ChangeStaticPublishedShare(const Name, Path, Users: string;
  Writable, DeleteShare: Boolean; out Output: string): Integer;
var lRaw: TStringList; lItems: TJSONArray; lItem: TJSONObject;
  lEffective, lOld, lNew, lSource, lUsers, lTemp, lError: string;
  lIndex: Integer; lFound: Boolean;
begin
  Result := 1;
  if not SambaShareNameValid(Name) then
  begin Output := 'Недопустимое сетевое имя.'; Exit; end;
  for lIndex := 1 to Length(Users) do
    if Ord(Users[lIndex]) < 32 then
    begin Output := 'Имя пользователя содержит управляющий символ.'; Exit; end;
  lSource := '';
  if not DeleteShare and not ValidPublishedSource(Path, lSource, Output) then Exit;
  if not Run('/usr/bin/testparm', ['-s'], lEffective) then
  begin Output := 'Не удалось прочитать конфигурацию Samba: ' + lEffective; Exit; end;
  lRaw := TStringList.Create;
  try
    lRaw.LoadFromFile('/etc/samba/smb.conf');
    lOld := lRaw.Text;
    lItems := SambaShareList(lEffective, lOld, '');
    try
      lFound := False;
      lUsers := Users;
      for lIndex := 0 to lItems.Count - 1 do
      begin
        lItem := TJSONObject(lItems.Items[lIndex]);
        if not SameText(lItem.Get('name', ''), Name) then Continue;
        if lItem.Get('managed', False) or not lItem.Get('editable', False) then
        begin Output := 'Ресурс нельзя изменить как обычную секцию основного smb.conf.'; Exit; end;
        if lUsers = '' then lUsers := lItem.Get('users', '');
        lFound := True;
        Break;
      end;
      if not lFound then
      begin Output := 'Опубликованный ресурс не найден: ' + Name; Exit; end;
    finally lItems.Free; end;
    if not EditSambaShare(lOld, Name, lSource, lUsers, Writable,
      DeleteShare, lNew, Output) then Exit;
    lTemp := GetTempFileName('/tmp', 'smb');
    try
      lRaw.Text := lNew;
      lRaw.SaveToFile(lTemp);
      if not NeedRun('/usr/bin/testparm', ['-s', lTemp], Output) then Exit;
    finally DeleteFile(lTemp); end;
    // Ordinary publications use their direct path. Never touch fstab/bind mounts
    // or filesystem contents while editing/removing their Samba section.
    if not SaveSystemFile('/etc/samba/smb.conf', lNew, Output) then
    begin
      lError := Output;
      if not RestoreConfigFile('/etc/samba/smb.conf', lOld) then
        lError := lError + '; не удалось восстановить smb.conf';
      Output := lError;
      Exit;
    end;
    if not Run('systemctl', ['reload', 'smbd'], Output) then
    begin
      lError := 'Не удалось перечитать Samba: ' + Output;
      if not RestoreConfigFile('/etc/samba/smb.conf', lOld) then
        lError := lError + '; не удалось восстановить smb.conf';
      Run('systemctl', ['reload', 'smbd'], Output);
      Output := lError;
      Exit;
    end;
  finally lRaw.Free; end;
  if DeleteShare then Output := 'Публикация ' + Name + ' удалена; файлы сохранены.'
  else Output := 'Публикация ' + Name + ' обновлена.';
  Result := 0;
end;

function ApplyPublishedChange(const Root, OldSource, NewSource,
  NewSmb, NewFstab: string; out Output: string): Boolean;
label Rollback;
var Smb, Fstab: TStringList; OldSmb, OldFstab, ErrorText,
    Current: string; WasMounted, ChangedMount: Boolean;
begin
  Result := False;
  Smb := TStringList.Create;
  Fstab := TStringList.Create;
  try
    Smb.LoadFromFile('/etc/samba/smb.conf');
    Fstab.LoadFromFile('/etc/fstab');
    OldSmb := Smb.Text;
    OldFstab := Fstab.Text;
  finally Smb.Free; Fstab.Free; end;
  if DirectoryExists(Root) then
  begin
    if not NeedRun('readlink', ['-f', '--', Root], Current) then
    begin Output := Current; Exit; end;
    if Trim(Current) <> Root then
    begin Output := 'Точка публикации является ссылкой: ' + Root; Exit; end;
  end;
  WasMounted := Mounted(Root);
  if WasMounted and ((OldSource = '') or
     not SameDirectory(Root, OldSource)) then
  begin Output := 'Точка занята чужим монтированием: ' + Root; Exit; end;
  if not SaveSystemFile('/etc/samba/smb.conf', NewSmb, Output) then
  begin
    ErrorText := Output;
    if not RestoreConfigFile('/etc/samba/smb.conf', OldSmb) then
      ErrorText := ErrorText + '; не удалось восстановить smb.conf';
    Output := ErrorText;
    Exit;
  end;
  if not SaveSystemFile('/etc/fstab', NewFstab, Output) then
  begin
    ErrorText := Output;
    if not RestoreConfigFile('/etc/samba/smb.conf', OldSmb) then
      ErrorText := ErrorText + '; не удалось восстановить smb.conf';
    if not RestoreConfigFile('/etc/fstab', OldFstab) then
      ErrorText := ErrorText + '; не удалось восстановить fstab';
    Output := ErrorText;
    Exit;
  end;
  ChangedMount := False;
  if WasMounted and ((NewSource = '') or
     not SameDirectory(OldSource, NewSource)) then
  begin
    if not UnmountPublishedRoot(Root, Output) then goto Rollback;
    ChangedMount := True;
  end;
  if (NewSource <> '') and not Mounted(Root) then
  begin
    if not NeedRun('mount', ['--bind', NewSource, Root], Output) then
      goto Rollback;
    ChangedMount := True;
  end;
  Run('systemctl', ['daemon-reload'], Current);
  if not Run('systemctl', ['reload', 'smbd'], Current) and
     not NeedRun('systemctl', ['restart', 'smbd'], Output) then
    goto Rollback;
  Result := True;
  Exit;
Rollback:
  ErrorText := Output;
  if ChangedMount then
  begin
    if Mounted(Root) then UnmountPublishedRoot(Root, Current);
    if WasMounted and not Run('mount', ['--bind', OldSource, Root], Current) then
      ErrorText := ErrorText + '; прежнее монтирование не восстановлено: ' + Current;
  end;
  if not RestoreConfigFile('/etc/samba/smb.conf', OldSmb) then
    ErrorText := ErrorText + '; не удалось восстановить smb.conf';
  if not RestoreConfigFile('/etc/fstab', OldFstab) then
    ErrorText := ErrorText + '; не удалось восстановить fstab';
  Run('systemctl', ['daemon-reload'], Current);
  Run('systemctl', ['reload', 'smbd'], Current);
  Output := ErrorText;
end;

function MountShare(const Host, ShareName, LocalName: string;
  out Output: string): Boolean;
var MountPoint, Options, Uid, Gid: string;
begin
  Result := False;
  if not SafeToken(Host) or not SafeToken(ShareName) or
     not SafeLocalName(LocalName) then
  begin Output := 'Недопустимый хост, ресурс или локальное имя.'; Exit; end;
  if not FileExists(CCredentials) then
  begin Output := 'Нет SMB-учётных данных: ' + CCredentials; Exit; end;
  MountPoint := CMountRoot + '/' + LocalName;
  if not ForceDirectories(MountPoint) then
  begin Output := 'Не удалось создать каталог ' + MountPoint; Exit; end;
  if not NeedRun('id', ['-u', 'user'], Uid) then Exit;
  if not NeedRun('id', ['-g', 'user'], Gid) then Exit;
  if Mounted(MountPoint) then Exit(True);
  Options := 'credentials=' + CCredentials + ',uid=' + Trim(Uid) +
    ',gid=' + Trim(Gid) + ',iocharset=utf8,vers=3.0,noperm';
  Result := Run('mount', ['-t', 'cifs', '//' + Host + '/' + ShareName,
    MountPoint, '-o', Options], Output);
  if not Result then
  begin
    Options := StringReplace(Options, 'vers=3.0', 'vers=2.1', []);
    Result := Run('mount', ['-t', 'cifs', '//' + Host + '/' + ShareName,
      MountPoint, '-o', Options], Output);
  end;
end;

function ShareList(out Output: string): Integer;
var Search: TSearchRec; Path, Point, State: string;
begin
  Output := 'HOST' + #9 + 'SHARE' + #9 + 'LOCAL_NAME' + #9 +
    'MOUNT_POINT' + #9 + 'STATE' + LineEnding;
  if FindFirst(CRegistry + '/*.ini', faAnyFile, Search) = 0 then
  try repeat
    Path := CRegistry + '/' + Search.Name;
    Point := ReadValue(Path, 'MountPoint');
    State := 'disconnected';
    if (Point <> '') and Mounted(Point) then State := 'mounted';
    Output += ReadValue(Path, 'Host') + #9 + ReadValue(Path, 'Name') + #9 +
      ReadValue(Path, 'LocalName') + #9 + Point + #9 + State + LineEnding;
  until FindNext(Search) <> 0;
  finally FindClose(Search); end;
  Result := 0;
end;

function Shares(const Args: TStrings; out Output: string): Integer;
var Action, Path, Name, Point, Host, ShareName, ErrorText: string;
    Search: TSearchRec; Failed: Boolean;
begin
  Result := 1;
  if Args.Count < 1 then begin Output := 'Не указано действие.'; Exit; end;
  Action := Args[0];
  if Action = 'list' then Exit(ShareList(Output));
  if Action = 'restore' then
  begin
    Failed := False;
    if FindFirst(CRegistry + '/*.ini', faAnyFile, Search) = 0 then
    try repeat
      Path := CRegistry + '/' + Search.Name;
      if not MountShare(ReadValue(Path, 'Host'), ReadValue(Path, 'Name'),
        ReadValue(Path, 'LocalName'), ErrorText) then
      begin Failed := True; Output += Search.Name + ': ' + ErrorText + LineEnding; end;
    until FindNext(Search) <> 0;
    finally FindClose(Search); end;
    if Failed then Exit(1) else Exit(0);
  end;
  if Action = 'connect' then
  begin
    if Args.Count <> 4 then begin Output := 'connect ХОСТ РЕСУРС ИМЯ'; Exit; end;
    Host := Args[1]; ShareName := Args[2]; Name := Args[3];
    if not MountShare(Host, ShareName, Name, Output) then Exit;
    if not ForceDirectories(CRegistry) then Exit;
    Point := CMountRoot + '/' + Name;
    if not SaveSystemFile(ConfigPath(Name), '[Share]' + LineEnding +
      'Host=' + Host + LineEnding + 'Name=' + ShareName + LineEnding +
      'LocalName=' + Name + LineEnding + 'MountPoint=' + Point + LineEnding,
      Output) then Exit;
    Output := Point;
    Exit(0);
  end;
  if (Action = 'disconnect') or (Action = 'reconnect') then
  begin
    if Args.Count = 2 then Name := Args[1]
    else if Args.Count = 4 then Name := Args[3]
    else begin Output := Action + ' ИМЯ'; Exit; end;
    if not SafeLocalName(Name) then begin Output := 'Недопустимое имя.'; Exit; end;
    Path := FindConfig(Name);
    if Path = '' then begin Output := 'Подключение не найдено.'; Exit; end;
    Point := ReadValue(Path, 'MountPoint');
    if (Point = '') or (Pos(CMountRoot + '/', Point) <> 1) then
    begin Output := 'Недопустимый каталог монтирования в реестре.'; Exit; end;
    if Mounted(Point) and not NeedRun('umount', [Point], Output) then Exit;
    if Action = 'reconnect' then
    begin
      if not MountShare(ReadValue(Path, 'Host'), ReadValue(Path, 'Name'),
        Name, Output) then Exit;
    end
    else
    begin
      if not DeleteFile(Path) then begin Output := 'Не удалить ' + Path; Exit; end;
      RemoveDir(Point);
    end;
    Output := Point;
    Exit(0);
  end;
  Output := 'Неизвестное действие: ' + Action;
end;

function PublishFolder(const Args: TStrings; out Output: string): Integer;
var Source, ShareName, Root, Marker, Fstab, Smb, TestFile, Current,
    OldSource, ShareUsers, PublishUser, OldSmb, ErrorText: string;
    Lines: TStringList; I, First, Last: Integer; Writable: Boolean;

  function ExistingUsers(const AFirst, ALast: Integer): string;
  var lIndex, lSeparator: Integer;
  begin
    Result := '';
    if (AFirst < 0) or (ALast < AFirst) then Exit;
    for lIndex := AFirst to ALast do
      if Pos('valid users =', LowerCase(Trim(Lines[lIndex]))) = 1 then
      begin
        lSeparator := Pos('=', Lines[lIndex]);
        Result := Trim(Copy(Lines[lIndex], lSeparator + 1, MaxInt));
        Exit;
      end;
  end;

  function ExistingWritable(const AFirst, ALast: Integer): Boolean;
  var lIndex, lSeparator: Integer; lValue: string;
  begin
    Result := False;
    if (AFirst < 0) or (ALast < AFirst) then Exit;
    for lIndex := AFirst to ALast do
      if Pos('read only =', LowerCase(Trim(Lines[lIndex]))) = 1 then
      begin
        lSeparator := Pos('=', Lines[lIndex]);
        lValue := Trim(Copy(Lines[lIndex], lSeparator + 1, MaxInt));
        Exit(SameText(lValue, 'no'));
      end;
  end;

  function SambaUserExists(const AUser: string): Boolean;
  var lText: string;
  begin
    Result := Run('/usr/bin/pdbedit', ['-L', '-u', AUser], lText) and
      (Pos(LowerCase(AUser) + ':', LowerCase(lText)) > 0);
  end;

  function ResolveDefaultUser(out AUser, AError: string): Boolean;
  var lText: string;
  begin
    Result := False;
    if not PublishedUsers(AUser, AError) then Exit;
    if AUser = '' then AUser := 'user';
    if not Run('getent', ['passwd', AUser], lText) then
    begin
      AError := 'Локальный пользователь для публикации не найден: ' + AUser +
        '. Настройте пользователя Samba в утилите.';
      Exit;
    end;
    if not SambaUserExists(AUser) then
    begin
      AError := 'Пользователь Samba для публикации не настроен: ' + AUser +
        '. Настройте пользователя Samba в утилите.';
      Exit;
    end;
    Result := True;
  end;

  function EnsureAclTool(out AError: string): Boolean;
  begin
    if FileExists('/usr/bin/setfacl') then Exit(True);
    Result := NeedRun('/usr/bin/apt-get', ['install', '-y', 'acl'], AError);
    if Result then Result := FileExists('/usr/bin/setfacl');
    if not Result and (Trim(AError) = '') then
      AError := 'Не удалось установить пакет acl.';
  end;

  function UserCanAccess(const AUser, APath: string; AWrite: Boolean): Boolean;
  var lText: string;
  begin
    Result := Run('/usr/sbin/runuser',
      ['-u', AUser, '--', '/usr/bin/test', '-r', APath], lText) and
      Run('/usr/sbin/runuser',
      ['-u', AUser, '--', '/usr/bin/test', '-x', APath], lText);
    if Result and AWrite then
      Result := Run('/usr/sbin/runuser',
        ['-u', AUser, '--', '/usr/bin/test', '-w', APath], lText);
  end;

  function GrantAccess(const AUser, APath: string; AWrite: Boolean;
    out AError: string): Boolean;
  var lParent, lText, lPermissions: string;
  begin
    Result := False;
    if UserCanAccess(AUser, APath, AWrite) then Exit(True);
    if not EnsureAclTool(AError) then Exit;
    lParent := ExcludeTrailingPathDelimiter(APath);
    repeat
      lParent := ExtractFileDir(lParent);
      if lParent = '' then lParent := PathDelim;
      if not Run('/usr/sbin/runuser',
        ['-u', AUser, '--', '/usr/bin/test', '-x', lParent], lText) then
        if not Run('/usr/bin/setfacl', ['-m', 'u:' + AUser + ':x', lParent], AError) then Exit;
    until lParent = PathDelim;
    if AWrite then lPermissions := 'rwX' else lPermissions := 'rX';
    if not Run('/usr/bin/setfacl', ['-R', '-m', 'u:' + AUser + ':' + lPermissions, APath], AError) then Exit;
    if not Run('/usr/bin/find', [APath, '-type', 'd', '-exec', '/usr/bin/setfacl',
      '-m', 'd:u:' + AUser + ':' + lPermissions, '{}', '+'], AError) then Exit;
    if not UserCanAccess(AUser, APath, AWrite) then
    begin AError := 'После изменения ACL пользователь не получил требуемый доступ.'; Exit; end;
    Result := True;
  end;
begin
  Result := 1;
  if (Args.Count < 1) or (Args.Count > 4) then
  begin Output := 'publish КАТАЛОГ [СЕТЕВОЕ_ИМЯ] [ПОЛЬЗОВАТЕЛЬ] [ro|rw]'; Exit; end;
  if not ValidPublishedSource(Args[0], Source, Output) then Exit;
  ShareName := 'MeraFiles';
  if Args.Count >= 2 then ShareName := Args[1];
  PublishUser := '';
  if Args.Count >= 3 then PublishUser := Trim(Args[2]);
  Writable := (Args.Count = 4) and SameText(Trim(Args[3]), 'rw');
  if (Args.Count = 4) and not (Writable or SameText(Trim(Args[3]), 'ro')) then
  begin Output := 'Режим публикации должен быть ro или rw.'; Exit; end;
  if (PublishUser <> '') and not SambaUserExists(PublishUser) then
  begin Output := 'Пользователь Samba не настроен: ' + PublishUser; Exit; end;
  if not SafeToken(ShareName) then
  begin Output := 'Недопустимое сетевое имя.'; Exit; end;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile('/etc/samba/smb.conf');
    if not ManagedShareRange(Lines, ShareName, First, Last) then
    begin First := -1; Last := -1; end;
    ShareUsers := ExistingUsers(First, Last);
    if Args.Count < 4 then Writable := ExistingWritable(First, Last);
    for I := 0 to Lines.Count - 1 do
      if not SameText(ShareName, 'MeraFiles') and
         (Trim(Lines[I]) = '[' + ShareName + ']') and
         ((I <= First) or (I >= Last) or (First < 0)) then
      begin Output := 'Имя занято чужой секцией Samba: ' + ShareName; Exit; end;
  finally Lines.Free; end;
  Root := '/srv/recorderlnx/' + ShareName;
  OldSource := ShareSource(ShareName);
  { MeraFiles was historically the bind mount holding RecorderLnx settings.
    Change only Samba's path; preserve the mount and its fstab entry. }
  if SameText(ShareName, 'MeraFiles') then
  begin
    Lines := TStringList.Create;
    try
      Lines.LoadFromFile('/etc/samba/smb.conf');
      OldSmb := Lines.Text;
      if ManagedShareRange(Lines, ShareName, First, Last) then
        for I := Last downto First do Lines.Delete(I);
      for I := 0 to Lines.Count - 1 do
        if SameText(Trim(Lines[I]), '[MeraFiles]') then
        begin
          if Args.Count < 4 then
          begin
            Last := I + 1;
            while (Last < Lines.Count) and
              ((Trim(Lines[Last]) = '') or (Trim(Lines[Last])[1] <> '[')) do
              Inc(Last);
            Writable := ExistingWritable(I + 1, Last - 1);
          end;
          Result := ChangeStaticPublishedShare(ShareName, Source,
            PublishUser, Writable, False, Output);
          Exit;
        end;
      if PublishUser <> '' then ShareUsers := PublishUser;
      if ShareUsers = '' then
      begin
        if not ResolveDefaultUser(PublishUser, Output) then Exit;
        ShareUsers := PublishUser;
      end;
      Lines.Add('');
      Lines.Add('[MeraFiles]');
      Lines.Add('   path = ' + Source);
      Lines.Add('   browseable = yes');
      if Writable then Lines.Add('   read only = no')
      else Lines.Add('   read only = yes');
      Lines.Add('   guest ok = no');
      Lines.Add('   valid users = ' + ShareUsers);
      TestFile := GetTempFileName('/tmp', 'smb');
      try
        Lines.SaveToFile(TestFile);
        if not NeedRun('testparm', ['-s', TestFile], Output) then Exit;
      finally DeleteFile(TestFile); end;
      if (PublishUser <> '') and not GrantAccess(PublishUser, Source, Writable, Output) then Exit;
      if not SaveSystemFile('/etc/samba/smb.conf', Lines.Text, Output) then Exit;
      if not Run('systemctl', ['reload', 'smbd'], Output) then
      begin
        ErrorText := Output;
        RestoreConfigFile('/etc/samba/smb.conf', OldSmb);
        Run('systemctl', ['reload', 'smbd'], Output);
        Output := 'Не удалось перечитать Samba: ' + ErrorText;
        Exit;
      end;
      Output := 'Опубликован ресурс MeraFiles; системная точка монтирования сохранена.';
      Result := 0;
      Exit;
    finally Lines.Free; end;
  end;
  if (OldSource <> '') and (First < 0) then
  begin Output := 'Запись /etc/fstab занята без управляемой секции Samba.'; Exit; end;
  if (OldSource = '') and (First >= 0) then
  begin Output := 'Управляемая секция Samba не имеет записи /etc/fstab.'; Exit; end;
  if Mounted(Root) and (OldSource = '') then
  begin Output := 'Каталог публикации уже занят другим монтированием: ' + Root; Exit; end;
  if (PublishUser = '') and (ShareUsers = '') then
  begin
    if not ResolveDefaultUser(PublishUser, Output) then Exit;
    ShareUsers := PublishUser;
  end;
  if not ForceDirectories(Root) then
  begin Output := 'Не удалось создать каталог публикации.'; Exit; end;
  if not NeedRun('readlink', ['-f', '--', Root], Current) then Exit;
  if Trim(Current) <> Root then
  begin Output := 'Точка публикации является ссылкой: ' + Root; Exit; end;
  Marker := '# recorderlnx-share-' + ShareName + '-bind';
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile('/etc/fstab');
    for I := Lines.Count - 1 downto 0 do
      if (Pos(' ' + Marker, Trim(Lines[I])) > 0) or
         ((ShareName = 'MeraFiles') and
          (Pos(' # recorderlnx-merafiles-bind', Trim(Lines[I])) > 0)) then
        Lines.Delete(I);
    Fstab := StringReplace(Source, '\', '\\', [rfReplaceAll]);
    Fstab := StringReplace(Fstab, ' ', '\040', [rfReplaceAll]);
    Lines.Add(Fstab + ' ' + Root + ' none bind,nofail 0 0 ' + Marker);
    Current := Lines.Text;
    Lines.LoadFromFile('/etc/samba/smb.conf');
    Smb := '# RECORDERLNX-SHARE-' + ShareName + '-BEGIN';
    Fstab := '# RECORDERLNX-SHARE-' + ShareName + '-END';
    if ManagedShareRange(Lines, ShareName, First, Last) then
    begin
      for I := Last downto First do Lines.Delete(I);
    end;
    Lines.Add('');
    Lines.Add(Smb);
    Lines.Add('[' + ShareName + ']');
    Lines.Add('   path = ' + Root);
    Lines.Add('   browseable = yes');
    if Writable then
    begin
      Lines.Add('   read only = no');
      Lines.Add('   inherit acls = yes');
      Lines.Add('   create mask = 0660');
      Lines.Add('   directory mask = 0770');
    end
    else Lines.Add('   read only = yes');
    Lines.Add('   guest ok = no');
    if PublishUser <> '' then ShareUsers := PublishUser;
    Lines.Add('   valid users = ' + ShareUsers);
    Lines.Add(Fstab);
    TestFile := GetTempFileName('/tmp', 'smb');
    try
      Lines.SaveToFile(TestFile);
      if not NeedRun('testparm', ['-s', TestFile], Output) then Exit;
    finally DeleteFile(TestFile); end;
    if (PublishUser <> '') and not GrantAccess(PublishUser, Source, Writable, Output) then
    begin Output := 'Не удалось настроить доступ к каталогу: ' + Trim(Output); Exit; end;
    if not ApplyPublishedChange(Root, OldSource, Source,
      Lines.Text, Current, Output) then Exit;
  finally Lines.Free; end;
  if not NeedRun('hostname', ['-f'], Current) then Run('hostname', [], Current);
  Output := 'smb://' + Trim(Current) + '/' + ShareName;
  Result := 0;
end;

function DeletePublishedShare(const Name: string; out Output: string): Integer;
var Smb, Fstab: TStringList; First, Last, I: Integer;
    Root, Marker, TestFile, OldSource: string;
begin
  Result := 1;
  if not SambaShareNameValid(Name) then
  begin Output := 'Недопустимое сетевое имя.'; Exit; end;
  Smb := TStringList.Create;
  Fstab := TStringList.Create;
  try
    Smb.LoadFromFile('/etc/samba/smb.conf');
    if not ManagedShareRange(Smb, Name, First, Last) then
      Exit(ChangeStaticPublishedShare(Name, '', '', False, True, Output));
    if not SafeToken(Name) then
    begin Output := 'Недопустимое имя управляемой публикации.'; Exit; end;
    OldSource := ShareSource(Name);
    if OldSource = '' then
    begin Output := 'Не найдена управляемая запись /etc/fstab: ' + Name; Exit; end;
    for I := Last downto First do Smb.Delete(I);
    TestFile := GetTempFileName('/tmp', 'smb');
    try
      Smb.SaveToFile(TestFile);
      if not NeedRun('testparm', ['-s', TestFile], Output) then Exit;
    finally DeleteFile(TestFile); end;
    Fstab.LoadFromFile('/etc/fstab');
    Marker := ' # recorderlnx-share-' + Name + '-bind';
    for I := Fstab.Count - 1 downto 0 do
      if Pos(Marker, Trim(Fstab[I])) > 0 then Fstab.Delete(I);
    Root := '/srv/recorderlnx/' + Name;
    if not ApplyPublishedChange(Root, OldSource, '',
      Smb.Text, Fstab.Text, Output) then Exit;
  finally Smb.Free; Fstab.Free; end;
  RemoveDir(Root);
  Output := 'Публикация ' + Name + ' удалена.';
  Result := 0;
end;

function Publish(const Args: TStrings; out Output: string): Integer;
var Params, Smb: TStringList; Name: string; First, Last: Integer;
begin
  if (Args.Count = 1) and (Args[0] = 'list') then
    Exit(ManagedShareList(Output));
  if (Args.Count = 2) and (Args[0] = 'delete') then
    Exit(DeletePublishedShare(Args[1], Output));
  if (Args.Count in [3, 4, 5]) and (Args[0] = 'update') then
  begin
    Name := Args[1];
    if not SambaShareNameValid(Name) then
    begin Output := 'Управляемая публикация не найдена: ' + Name; Exit(1); end;
    Smb := TStringList.Create;
    try
      Smb.LoadFromFile('/etc/samba/smb.conf');
      if not ManagedShareRange(Smb, Name, First, Last) then
      begin
        if Args.Count <> 5 then
        begin Output := 'Укажите пользователя и режим ro или rw.'; Exit(1); end;
        if not SameText(Args[4], 'ro') and not SameText(Args[4], 'rw') then
        begin Output := 'Режим публикации должен быть ro или rw.'; Exit(1); end;
        Exit(ChangeStaticPublishedShare(Name, Args[2], Args[3],
          SameText(Args[4], 'rw'), False, Output));
      end;
    finally Smb.Free; end;
    if not SafeToken(Name) then
    begin Output := 'Недопустимое имя управляемой публикации.'; Exit(1); end;
    if ShareSource(Name) = '' then
    begin Output := 'Управляемая публикация не имеет записи fstab: ' + Name; Exit(1); end;
    Params := TStringList.Create;
    try
      Params.Add(Args[2]);
      Params.Add(Name);
      if Args.Count >= 4 then Params.Add(Args[3]);
      if Args.Count = 5 then Params.Add(Args[4]);
      Exit(PublishFolder(Params, Output));
    finally Params.Free; end;
  end;
  Result := PublishFolder(Args, Output);
end;

function ExecuteLegacySetup(const Section: string; Args: TStrings;
  out Output: string): Integer;
begin
  Output := '';
  {$IFDEF UNIX}
  if Section = 'open-mera' then Exit(OpenMera(Args, Output));
  if Section = 'open-associated' then Exit(OpenAssociated(Args, Output));
  if (Section = 'publish') and (Args.Count = 1) and
     (Args[0] = 'list') then Exit(Publish(Args, Output));
  if fpGetEUID <> 0 then
  begin Output := 'Требуются права root (pkexec/sudo).'; Exit(1); end;
  if Section = 'hostname' then Exit(Hostname(Args, Output));
  if Section = 'wol' then Exit(Wol(Args, Output));
  if Section = 'shares' then Exit(Shares(Args, Output));
  if Section = 'publish' then Exit(Publish(Args, Output));
  if Section = 'associate-mera' then Exit(AssociateMera(Args, Output));
  if Section = 'associate-file' then Exit(AssociateFile(Args, Output));
  {$ENDIF}
  Result := 1;
  Output := 'Раздел пока не перенесён во встроенный код: ' + Section;
end;

end.
