unit uCoordinatorHostStore;

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, IniFiles;

type
  { Stage all INI changes in memory. A failed edit must not cause the
    TIniFile destructor to flush a partially updated real file. }
  TCoordinatorBufferedIni = class(TIniFile)
  private
    fBuffer: TMemoryStream;
    fTargetFile: string;
  public
    constructor Create(const AFileName: string); reintroduce;
    destructor Destroy; override;
    procedure Commit;
  end;

  TCoordinatorStoredHost = record
    InstanceId: string;
    Address: string;
    HostName: string;
    MacAddress: string;
    ExecutablePath: string;
    OperatingSystem: string;
    MeraFilesPath: string;
    RecorderState: string;
    Managed: Boolean;
    DisableRecording, DisableShutdown, DisableLaunch: Boolean;
  end;

  TCoordinatorStoredHosts = array of TCoordinatorStoredHost;

  TCoordinatorHostStore = class
  private
    fFileName: string;
  public
    constructor Create(const AFileName: string);
    function Load: TCoordinatorStoredHosts;
    procedure Save(const AHosts: TCoordinatorStoredHosts);
    property FileName: string read fFileName;
  end;

function DefaultCoordinatorHostStoreFile: string;
function ResolveCoordinatorConfigFile(const AExplicitFile: string = '';
  const ALegacyExecutable: string = ''; const AUserConfigRoot: string = ''): string;
procedure BeginCoordinatorConfigAccess(const AFileName: string = '');
procedure EndCoordinatorConfigAccess;

implementation

uses
  md5
  {$IFDEF WINDOWS}, Windows{$ELSE}, BaseUnix{$IFDEF LINUX}, Linux{$ENDIF}{$ENDIF};

{$IFNDEF WINDOWS}
function ConfigFlock(AHandle, AOperation: cint): cint;
  cdecl; external 'c' name 'flock';
{$ENDIF}

var
  gCoordinatorConfigLock: TRTLCriticalSection;
  gConfigAccessDepth: Integer = 0;
  gConfigFileLock: THandle;

function AcquireConfigFileLock(const AFileName: string): THandle;
var
  lDirectory: string;
  {$IFDEF WINDOWS}lWait: DWORD; lName: UnicodeString;{$ENDIF}
begin
  lDirectory := ExtractFileDir(AFileName);
  if (lDirectory <> '') and not ForceDirectories(lDirectory) then
    raise Exception.Create('Cannot create RCPanel configuration directory');
  {$IFDEF WINDOWS}
  lName := UTF8Decode('Local\Mera.RCPanel.Config.' +
    MD5Print(MD5String(LowerCase(ExpandFileName(AFileName)))));
  Result := CreateMutexW(nil, False, PWideChar(lName));
  if Result = 0 then raise Exception.Create('Cannot create RCPanel configuration lock');
  lWait := WaitForSingleObject(Result, INFINITE);
  if not (lWait in [WAIT_OBJECT_0, WAIT_ABANDONED]) then
  begin
    CloseHandle(Result);
    raise Exception.Create('Cannot lock RCPanel configuration');
  end;
  {$ELSE}
  Result := fpOpen(PChar(AFileName + '.lock'), O_CREAT or O_RDWR
    {$IFDEF LINUX}or O_CLOEXEC{$ENDIF}, &600);
  if Result < 0 then raise Exception.Create('Cannot open RCPanel configuration lock');
  {$IFNDEF LINUX}fpFcntl(Result, F_SETFD, FD_CLOEXEC);{$ENDIF}
  if ConfigFlock(Result, 2) <> 0 then
  begin
    fpClose(Result);
    raise Exception.Create('Cannot lock RCPanel configuration');
  end;
  {$ENDIF}
end;

procedure ReleaseConfigFileLock(AHandle: THandle);
begin
  {$IFDEF WINDOWS}
  ReleaseMutex(AHandle);
  CloseHandle(AHandle);
  {$ELSE}
  ConfigFlock(AHandle, 8);
  fpClose(AHandle);
  {$ENDIF}
end;

constructor TCoordinatorBufferedIni.Create(const AFileName: string);
begin
  fTargetFile := AFileName;
  fBuffer := TMemoryStream.Create;
  if FileExists(fTargetFile) then
    fBuffer.LoadFromFile(fTargetFile);
  fBuffer.Position := 0;
  inherited Create(fBuffer, [ifoStripQuotes]);
  CacheUpdates := True;
end;

destructor TCoordinatorBufferedIni.Destroy;
begin
  inherited Destroy;
  fBuffer.Free;
end;

procedure TCoordinatorBufferedIni.Commit;
var
  lDirectory, lTemp: string;
  lId: TGuid;
  lOutput: TFileStream;
begin
  UpdateFile;
  lDirectory := ExtractFileDir(fTargetFile);
  if (lDirectory <> '') and not ForceDirectories(lDirectory) then
    raise Exception.Create('Cannot create configuration directory: ' + lDirectory);
  CreateGUID(lId);
  lTemp := fTargetFile + '.tmp-' + GUIDToString(lId);
  try
    lOutput := TFileStream.Create(lTemp, fmCreate);
    try
      {$IFNDEF WINDOWS}
      if fpChmod(PChar(lTemp), &600) <> 0 then
        raise Exception.Create('Cannot protect RCPanel configuration');
      {$ENDIF}
      fBuffer.Position := 0;
      lOutput.CopyFrom(fBuffer, 0);
      if not FileFlush(lOutput.Handle) then
        raise Exception.Create('Cannot flush RCPanel configuration');
    finally lOutput.Free; end;
    {$IFDEF WINDOWS}
    if not MoveFileExW(PWideChar(UTF8Decode(lTemp)),
      PWideChar(UTF8Decode(fTargetFile)), MOVEFILE_REPLACE_EXISTING or $8) then
    {$ELSE}
    if not RenameFile(lTemp, fTargetFile) then
    {$ENDIF}
      raise Exception.Create('Cannot replace RCPanel configuration');
  finally
    if FileExists(lTemp) then SysUtils.DeleteFile(lTemp);
  end;
end;

procedure BeginCoordinatorConfigAccess(const AFileName: string);
var
  lFileName: string;
begin
  EnterCriticalSection(gCoordinatorConfigLock);
  try
    if gConfigAccessDepth = 0 then
    begin
      lFileName := AFileName;
      if lFileName = '' then lFileName := DefaultCoordinatorHostStoreFile;
      gConfigFileLock := AcquireConfigFileLock(ExpandFileName(lFileName));
    end;
    Inc(gConfigAccessDepth);
  except
    LeaveCriticalSection(gCoordinatorConfigLock);
    raise;
  end;
end;

procedure EndCoordinatorConfigAccess;
begin
  Dec(gConfigAccessDepth);
  if gConfigAccessDepth = 0 then ReleaseConfigFileLock(gConfigFileLock);
  LeaveCriticalSection(gCoordinatorConfigLock);
end;

function ResolveCoordinatorConfigFile(const AExplicitFile: string;
  const ALegacyExecutable: string; const AUserConfigRoot: string): string;
var
  lRoot, lLegacy, lTemp: string;
  lSqlPath: string;
  lMetadata: RawByteString;
  lLegacyIni: TIniFile;
  lSource, lDestination: TFileStream;
  lId: TGuid;
  lLock: THandle;
begin
  if Trim(AExplicitFile) <> '' then Exit(ExpandFileName(AExplicitFile));
  lRoot := Trim(AUserConfigRoot);
  if lRoot = '' then
  begin
    {$IFDEF WINDOWS}
    lRoot := SysUtils.GetEnvironmentVariable('APPDATA');
    if lRoot = '' then
      lRoot := IncludeTrailingPathDelimiter(GetUserDir) + 'AppData' + PathDelim + 'Roaming';
    {$ELSE}
    lRoot := SysUtils.GetEnvironmentVariable('XDG_CONFIG_HOME');
    if lRoot = '' then lRoot := IncludeTrailingPathDelimiter(GetUserDir) + '.config';
    {$ENDIF}
  end;
  {$IFDEF WINDOWS}
  Result := IncludeTrailingPathDelimiter(lRoot) + 'Mera' + PathDelim +
    'RCPanel' + PathDelim + 'rcpanel.ini';
  {$ELSE}
  Result := IncludeTrailingPathDelimiter(lRoot) + 'mera' + PathDelim +
    'rcpanel' + PathDelim + 'rcpanel.ini';
  {$ENDIF}
  Result := ExpandFileName(Result);
  if FileExists(Result) then Exit;
  lLegacy := ALegacyExecutable;
  if lLegacy = '' then lLegacy := ParamStr(0);
  lLegacy := ChangeFileExt(ExpandFileName(lLegacy), '.ini');
  if not FileExists(lLegacy) then Exit;
  { One-time complete-file migration retains unknown/plugin sections too.
    An existing canonical configuration always wins over installation files. }
  lLock := AcquireConfigFileLock(Result);
  try
    if FileExists(Result) then Exit;
    CreateGUID(lId);
    lTemp := Result + '.migrate-' + GUIDToString(lId);
    try
    lSource := TFileStream.Create(lLegacy, fmOpenRead or fmShareDenyNone);
    try
      lDestination := TFileStream.Create(lTemp, fmCreate);
      try
        {$IFNDEF WINDOWS}
        if fpChmod(PChar(lTemp), &600) <> 0 then
          raise Exception.Create('Cannot protect migrated RCPanel configuration');
        {$ENDIF}
        lDestination.CopyFrom(lSource, 0);
        lLegacyIni := TIniFile.Create(lLegacy);
        try
          lSqlPath := Trim(lLegacyIni.ReadString('events', 'sql_db_config', ''));
          if (lSqlPath <> '') and not (lSqlPath[1] in ['/', '\']) and
            not ((Length(lSqlPath) > 1) and (lSqlPath[2] = ':')) and
            not lLegacyIni.SectionExists('rcpanel_migration') then
          begin
            { Relative SQL pointers retain their original base directory.
              Append metadata without rewriting any legacy/unknown section. }
            lMetadata := LineEnding + '[rcpanel_migration]' + LineEnding +
              'legacy_config_directory=' + ExtractFileDir(lLegacy) + LineEnding;
            lDestination.WriteBuffer(lMetadata[1], Length(lMetadata));
          end;
        finally lLegacyIni.Free; end;
        if not FileFlush(lDestination.Handle) then
          raise Exception.Create('Cannot flush migrated RCPanel configuration');
      finally lDestination.Free; end;
    finally lSource.Free; end;
      if not RenameFile(lTemp, Result) then
        raise Exception.Create('Cannot migrate RCPanel configuration');
    finally
      if FileExists(lTemp) then SysUtils.DeleteFile(lTemp);
    end;
  finally
    ReleaseConfigFileLock(lLock);
  end;
end;

function DefaultCoordinatorHostStoreFile: string;
var
  I: Integer;
  lExplicit, lValue: string;
begin
  lExplicit := '';
  I := 1;
  while I <= ParamCount do
  begin
    lValue := ParamStr(I);
    if SameText(lValue, '--config') then
    begin
      Inc(I);
      if (I > ParamCount) or (Trim(ParamStr(I)) = '') then
        raise Exception.Create('--config requires a file name');
      lExplicit := ParamStr(I);
    end
    else if SameText(Copy(lValue, 1, 9), '--config=') then
    begin
      lExplicit := Copy(lValue, 10, MaxInt);
      if Trim(lExplicit) = '' then
        raise Exception.Create('--config requires a file name');
    end;
    Inc(I);
  end;
  Result := ResolveCoordinatorConfigFile(lExplicit);
end;

constructor TCoordinatorHostStore.Create(const AFileName: string);
begin
  inherited Create;
  fFileName := ExpandFileName(AFileName);
end;

function TCoordinatorHostStore.Load: TCoordinatorStoredHosts;
var
  lCount, lIndex: Integer;
  lIni: TIniFile;
  lSection: string;
begin
  Result := nil;
  if not FileExists(fFileName) then Exit;
  BeginCoordinatorConfigAccess(fFileName);
  lIni := nil;
  try
    lIni := TIniFile.Create(fFileName);
    lCount := lIni.ReadInteger('hosts', 'count', 0);
    SetLength(Result, lCount);
    for lIndex := 0 to lCount - 1 do
    begin
      lSection := 'host.' + IntToStr(lIndex);
      Result[lIndex].InstanceId := lIni.ReadString(lSection, 'id', '');
      Result[lIndex].Address := lIni.ReadString(lSection, 'address', '');
      Result[lIndex].HostName := lIni.ReadString(lSection, 'name', '');
      Result[lIndex].MacAddress := lIni.ReadString(lSection, 'mac', '');
      Result[lIndex].ExecutablePath := lIni.ReadString(lSection,
        'executable_path', '');
      Result[lIndex].OperatingSystem := lIni.ReadString(lSection, 'os', '');
      Result[lIndex].MeraFilesPath := lIni.ReadString(lSection,
        'mera_files_path', '');
      Result[lIndex].RecorderState := lIni.ReadString(lSection,
        'recorder_state', 'unknown');
      Result[lIndex].Managed := lIni.ReadBool(lSection, 'managed', False);
      Result[lIndex].DisableRecording := lIni.ReadBool(lSection, 'disable_recording', False);
      Result[lIndex].DisableShutdown := lIni.ReadBool(lSection, 'disable_shutdown', False);
      Result[lIndex].DisableLaunch := lIni.ReadBool(lSection, 'disable_launch', False);
    end;
  finally
    lIni.Free;
    EndCoordinatorConfigAccess;
  end;
end;

procedure TCoordinatorHostStore.Save(const AHosts: TCoordinatorStoredHosts);
var
  lIndex: Integer;
  lIni: TCoordinatorBufferedIni;
  lSection: string;
  lSections: TStringList;
begin
  ForceDirectories(ExtractFileDir(fFileName));
  BeginCoordinatorConfigAccess(fFileName);
  try
    lIni := TCoordinatorBufferedIni.Create(fFileName);
    lSections := nil;
    try
    lSections := TStringList.Create;
    lIni.ReadSections(lSections);
    for lIndex := lSections.Count - 1 downto 0 do
      if Pos('host.', LowerCase(lSections[lIndex])) = 1 then
        lIni.EraseSection(lSections[lIndex]);
    lIni.EraseSection('hosts');
    lIni.WriteInteger('hosts', 'count', Length(AHosts));
    for lIndex := 0 to High(AHosts) do
    begin
      lSection := 'host.' + IntToStr(lIndex);
      lIni.EraseSection(lSection);
      lIni.WriteString(lSection, 'id', AHosts[lIndex].InstanceId);
      lIni.WriteString(lSection, 'address', AHosts[lIndex].Address);
      lIni.WriteString(lSection, 'name', AHosts[lIndex].HostName);
      lIni.WriteString(lSection, 'mac', AHosts[lIndex].MacAddress);
      lIni.WriteString(lSection, 'executable_path',
        AHosts[lIndex].ExecutablePath);
      lIni.WriteString(lSection, 'os', AHosts[lIndex].OperatingSystem);
      lIni.WriteString(lSection, 'mera_files_path',
        AHosts[lIndex].MeraFilesPath);
      lIni.WriteString(lSection, 'recorder_state',
        AHosts[lIndex].RecorderState);
      lIni.WriteBool(lSection, 'managed', AHosts[lIndex].Managed);
      lIni.WriteBool(lSection, 'disable_recording', AHosts[lIndex].DisableRecording);
      lIni.WriteBool(lSection, 'disable_shutdown', AHosts[lIndex].DisableShutdown);
      lIni.WriteBool(lSection, 'disable_launch', AHosts[lIndex].DisableLaunch);
    end;
    lIni.Commit;
    finally
    lSections.Free;
    lIni.Free;
    end;
  finally
    EndCoordinatorConfigAccess;
  end;
end;

initialization
  InitCriticalSection(gCoordinatorConfigLock);

finalization
  DoneCriticalSection(gCoordinatorConfigLock);

end.
