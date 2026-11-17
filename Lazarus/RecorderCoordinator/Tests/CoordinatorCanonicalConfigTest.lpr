program CoordinatorCanonicalConfigTest;
{$mode objfpc}{$H+}{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Classes, SysUtils, IniFiles, Process, fpjson,
  uCoordinatorHostStore, uCoordinatorConfig, uCoordinatorModel,
  uRecorderMeraPaths;

procedure Check(B: Boolean; const S: string);
begin if not B then raise Exception.Create(S); end;

function ReadText(const P: string): string;
var L: TStringList;
begin
  L := TStringList.Create;
  try L.LoadFromFile(P); Result := L.Text; finally L.Free; end;
end;

procedure WriteText(const P, S: string);
var L: TStringList;
begin
  ForceDirectories(ExtractFileDir(P));
  L := TStringList.Create;
  try L.Text := S; L.SaveToFile(P); finally L.Free; end;
end;

procedure IncrementFile(const P: string);
var I, N: Integer; Ini: TCoordinatorBufferedIni;
begin
  for I := 1 to 30 do
  begin
    BeginCoordinatorConfigAccess(P);
    Ini := nil;
    try
      Ini := TCoordinatorBufferedIni.Create(P);
      N := Ini.ReadInteger('concurrent', 'counter', 0);
      Sleep(2);
      Ini.WriteInteger('concurrent', 'counter', N + 1);
      Ini.Commit;
    finally Ini.Free; EndCoordinatorConfigAccess; end;
  end;
end;

function Spawn(const AArgs: array of string): TProcess;
var I: Integer;
begin
  Result := TProcess.Create(nil);
  Result.Executable := ParamStr(0);
  Result.Options := [poNoConsole];
  for I := 0 to High(AArgs) do Result.Parameters.Add(AArgs[I]);
  Result.Execute;
end;

procedure WaitChildren(A, B: TProcess);
begin
  try
    A.WaitOnExit; B.WaitOnExit;
    Check((A.ExitStatus = 0) and (B.ExitStatus = 0), 'Child process failed');
  finally A.Free; B.Free; end;
end;

procedure Run;
var
  Id: TGuid;
  Root, LegacyExe, Canonical, Original, SQLFile, BeforeModel: string;
  C: TCoordinatorConfig;
  M: TCoordinatorModel;
  S: TCoordinatorHostStore;
  Hosts: TCoordinatorStoredHosts;
  Ini: TIniFile;
begin
  CreateGUID(Id);
  Root := IncludeTrailingPathDelimiter(GetTempDir) + 'rcpanel-config-' + GUIDToString(Id);
  ForceDirectories(Root);
  SetRecorderMeraFilesPath(Root + PathDelim + 'MeraFiles');
  LegacyExe := Root + PathDelim + 'old-install' + PathDelim + 'RecorderCoordinator';
  SQLFile := ExtractFileDir(LegacyExe) + PathDelim + 'profile.ini';
  WriteText(SQLFile, '[SQLdb]' + LineEnding + 'Backend=sqlite' + LineEnding);
  Original := '[coordinator]' + LineEnding + 'instance_id=preserved-panel' + LineEnding +
    'auth_token=fixture-private' + LineEnding + '[events]' + LineEnding +
    'create_recording_events=1' + LineEnding + 'sql_db_config=profile.ini' + LineEnding +
    '[commands]' + LineEnding + 'start_all_on_any_recording=1' + LineEnding +
    '[hosts]' + LineEnding + 'count=2' + LineEnding +
    '[host.0]' + LineEnding + 'id=host-a' + LineEnding + 'address=192.0.2.1' + LineEnding +
    'managed=1' + LineEnding + 'disable_recording=1' + LineEnding +
    '[host.1]' + LineEnding + 'id=host-b' + LineEnding + 'address=192.0.2.2' + LineEnding +
    'managed=1' + LineEnding + 'disable_shutdown=1' + LineEnding +
    '[ignored_hosts]' + LineEnding + 'count=1' + LineEnding +
    '[ignored_host.0]' + LineEnding + 'id=ignored-a' + LineEnding + 'address=192.0.2.3' + LineEnding +
    '[unknown_plugin]' + LineEnding + 'custom_value=keep exactly' + LineEnding;
  WriteText(ChangeFileExt(LegacyExe, '.ini'), Original);
  Canonical := ResolveCoordinatorConfigFile('', LegacyExe, Root + PathDelim + 'user-config');
  Check(Pos(Original, ReadText(Canonical)) = 1, 'Migration changed legacy content');
  C := TCoordinatorConfig.Create(Canonical);
  try
    C.Load;
    Check(C.CreateRecordingEvents and C.StartAllOnAnyRecording, 'Global flags lost during migration');
    Check(C.SqlDbConfigFile = ExpandFileName(SQLFile), 'Relative SQL pointer changed meaning');
    Check(C.CoordinatorId = 'preserved-panel', 'Coordinator identity changed');
    C.Save;
  finally C.Free; end;
  BeforeModel := ReadText(Canonical);
  M := TCoordinatorModel.Create;
  try
    M.EnableHostPersistence(Canonical);
    Check(ReadText(Canonical) = BeforeModel, 'Opening model rewrote configuration');
    Check(M.IgnoreHost('host-a'), 'Cannot persist ignored host');
  finally M.Free; end;
  S := TCoordinatorHostStore.Create(Canonical);
  try
    Hosts := S.Load;
    Check((Length(Hosts) = 1) and (Hosts[0].InstanceId = 'host-b') and
      Hosts[0].DisableShutdown, 'Host exceptions or identity lost');
    S.Save(Hosts);
  finally S.Free; end;
  Ini := TIniFile.Create(Canonical);
  try
    Check(Ini.ReadBool('events', 'create_recording_events', False), 'Host save reset event flag');
    Check(Ini.ReadBool('commands', 'start_all_on_any_recording', False), 'Host save reset automatic start');
    Check(Ini.ReadInteger('ignored_hosts', 'count', 0) = 2, 'Ignored list did not share canonical file');
    Check(Ini.ReadString('unknown_plugin', 'custom_value', '') = 'keep exactly', 'Unknown section lost');
  finally Ini.Free; end;
  BeforeModel := ReadText(Canonical);
  WriteText(ChangeFileExt(LegacyExe, '.ini'), '[events]' + LineEnding + 'create_recording_events=0');
  Check(ResolveCoordinatorConfigFile('', Root + PathDelim + 'new-name',
    Root + PathDelim + 'user-config') = Canonical, 'Executable rename changed config path');
  Check(ReadText(Canonical) = BeforeModel, 'Update overwrote canonical configuration');
  Check(ResolveCoordinatorConfigFile(Root + PathDelim + 'explicit.ini', LegacyExe,
    Root + PathDelim + 'user-config') = Root + PathDelim + 'explicit.ini', 'Explicit config ignored');
  Check(not FileExists(Root + PathDelim + 'explicit.ini'), 'Explicit config unexpectedly migrated');
  WaitChildren(Spawn(['--increment', Canonical]), Spawn(['--increment', Canonical]));
  Ini := TIniFile.Create(Canonical);
  try Check(Ini.ReadInteger('concurrent', 'counter', 0) = 60, 'Concurrent writer lost changes');
  finally Ini.Free; end;
  WaitChildren(Spawn(['--migrate', LegacyExe, Root + PathDelim + 'race-config']),
    Spawn(['--migrate', LegacyExe, Root + PathDelim + 'race-config']));
  Check(FileExists(ResolveCoordinatorConfigFile('', LegacyExe,
    Root + PathDelim + 'race-config')), 'Concurrent migration failed');
  C := TCoordinatorConfig.Create(Root + PathDelim + 'new' + PathDelim + 'rcpanel.ini');
  try C.Load; Check(FileExists(C.FileName), 'Fresh canonical config not initialized');
  finally C.Free; end;
  WriteLn('CoordinatorCanonicalConfigTest PASS');
end;

begin
  try
    if (ParamCount = 2) and (ParamStr(1) = '--increment') then IncrementFile(ParamStr(2))
    else if (ParamCount = 3) and (ParamStr(1) = '--migrate') then
      ResolveCoordinatorConfigFile('', ParamStr(2), ParamStr(3))
    else Run;
  except
    on E: Exception do begin WriteLn(E.ClassName, ': ', E.Message); Halt(1); end;
  end;
end.
