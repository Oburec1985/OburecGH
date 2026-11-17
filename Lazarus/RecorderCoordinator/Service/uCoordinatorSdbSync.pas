unit uCoordinatorSdbSync;

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, fpjson;

type
  TCoordinatorSdbSyncResultEvent = procedure(Sender: TObject;
    const AReport, AError: string) of object;

procedure StartCoordinatorSdbSync(const ASourceAddress, AShareName: string;
  ATargetAddresses: TStrings; AOnComplete: TCoordinatorSdbSyncResultEvent);

procedure BuildCoordinatorSdbTargets(AHosts: TJSONArray;
  const APrimaryHostId: string; out APrimaryAddress, APrimaryPath: string;
  ATargets, ASkipped: TStrings);

implementation

uses
  Process, FileUtil, StrUtils;

procedure BuildCoordinatorSdbTargets(AHosts: TJSONArray;
  const APrimaryHostId: string; out APrimaryAddress, APrimaryPath: string;
  ATargets, ASkipped: TStrings);
var
  I: Integer;
  lHost: TJSONObject;
  lAddress: string;
begin
  APrimaryAddress := '';
  APrimaryPath := '';
  ATargets.Clear;
  ASkipped.Clear;
  if AHosts = nil then Exit;
  for I := 0 to AHosts.Count - 1 do
  begin
    if AHosts.Items[I].JSONType <> jtObject then Continue;
    lHost := AHosts.Objects[I];
    if SameText(lHost.Get('instance_id', ''), APrimaryHostId) then
    begin
      APrimaryAddress := Trim(lHost.Get('address', ''));
      APrimaryPath := Trim(lHost.Get('mera_files_path', ''));
      Break;
    end;
  end;
  for I := 0 to AHosts.Count - 1 do
  begin
    if AHosts.Items[I].JSONType <> jtObject then Continue;
    lHost := AHosts.Objects[I];
    lAddress := Trim(lHost.Get('address', ''));
    if (lAddress = '') or SameText(lAddress, APrimaryAddress) then Continue;
    if Trim(lHost.Get('mera_files_path', '')) = '' then
      ASkipped.Add(lAddress)
    else
      ATargets.Add(lAddress);
  end;
  { If an address appears with conflicting responses, do not write to it. }
  for I := 0 to ASkipped.Count - 1 do
    while ATargets.IndexOf(ASkipped[I]) >= 0 do
      ATargets.Delete(ATargets.IndexOf(ASkipped[I]));
end;

type
  TCoordinatorSdbSyncTask = class(TThread)
  private
    fSourceAddress: string;
    fShareName: string;
    fTargets: TStringList;
    fReport: string;
    fError: string;
    fOnComplete: TCoordinatorSdbSyncResultEvent;
    function RunTool(const AExecutable: string; const AParameters: array of string;
      const AWorkingDirectory: string; out AOutput: string): Integer;
    procedure ExecuteWindows;
    procedure ExecuteUnix;
    procedure Deliver;
  protected
    procedure Execute; override;
  public
    constructor Create(const ASourceAddress, AShareName: string;
      ATargetAddresses: TStrings; AOnComplete: TCoordinatorSdbSyncResultEvent);
    destructor Destroy; override;
  end;

function NewTemporaryDirectory: string;
var
  lGuid: TGuid;
begin
  CreateGUID(lGuid);
  Result := IncludeTrailingPathDelimiter(GetTempDir(False)) + 'rcpanel-sdb-' +
    StringReplace(StringReplace(GUIDToString(lGuid), '{', '', []), '}', '', []);
end;

function EqualFileContents(const AFirst, ASecond: string): Boolean;
var
  lFirst, lSecond: TFileStream;
  lBuf1, lBuf2: array[0..65535] of Byte;
  lCount1, lCount2: LongInt;
begin
  Result := False;
  if not FileExists(ASecond) then Exit;
  lFirst := TFileStream.Create(AFirst, fmOpenRead or fmShareDenyNone);
  try
    lSecond := TFileStream.Create(ASecond, fmOpenRead or fmShareDenyNone);
    try
      if lFirst.Size <> lSecond.Size then Exit;
      repeat
        lCount1 := lFirst.Read(lBuf1, SizeOf(lBuf1));
        lCount2 := lSecond.Read(lBuf2, SizeOf(lBuf2));
        if (lCount1 <> lCount2) or
          ((lCount1 > 0) and (CompareByte(lBuf1, lBuf2, lCount1) <> 0)) then Exit;
      until lCount1 = 0;
      Result := True;
    finally
      lSecond.Free;
    end;
  finally
    lFirst.Free;
  end;
end;

constructor TCoordinatorSdbSyncTask.Create(const ASourceAddress,
  AShareName: string; ATargetAddresses: TStrings;
  AOnComplete: TCoordinatorSdbSyncResultEvent);
begin
  inherited Create(True);
  FreeOnTerminate := True;
  fSourceAddress := Trim(ASourceAddress);
  fShareName := Trim(AShareName);
  fTargets := TStringList.Create;
  fTargets.Assign(ATargetAddresses);
  fOnComplete := AOnComplete;
end;

destructor TCoordinatorSdbSyncTask.Destroy;
begin
  fTargets.Free;
  inherited Destroy;
end;

function TCoordinatorSdbSyncTask.RunTool(const AExecutable: string;
  const AParameters: array of string; const AWorkingDirectory: string;
  out AOutput: string): Integer;
var
  lProcess: TProcess;
  lStream: TStringStream;
  lIndex: Integer;
  lCount: LongInt;
  lBuffer: array[0..8191] of Byte;
begin
  lProcess := TProcess.Create(nil);
  lStream := TStringStream.Create('');
  try
    lProcess.Executable := AExecutable;
    for lIndex := Low(AParameters) to High(AParameters) do
      lProcess.Parameters.Add(AParameters[lIndex]);
    lProcess.CurrentDirectory := AWorkingDirectory;
    lProcess.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
    lProcess.Execute;
    { Drain the pipe while the subprocess runs: smbclient can produce more
      output than the pipe can hold and then cannot exit until it is read. }
    repeat
      while lProcess.Output.NumBytesAvailable > 0 do
      begin
        lCount := lProcess.Output.Read(lBuffer, SizeOf(lBuffer));
        if lCount > 0 then lStream.WriteBuffer(lBuffer, lCount);
      end;
      if not lProcess.Running then Break;
      Sleep(10);
    until False;
    lProcess.WaitOnExit;
    AOutput := Trim(lStream.DataString);
    Result := lProcess.ExitStatus;
  finally
    lStream.Free;
    lProcess.Free;
  end;
end;

procedure TCoordinatorSdbSyncTask.ExecuteWindows;
var
  lIndex, lCode: Integer;
  lOutput, lSource, lTarget: string;
begin
  lSource := '\\' + fSourceAddress + '\' + fShareName + '\SDB';
  for lIndex := 0 to fTargets.Count - 1 do
  begin
    if Terminated then Exit;
    lTarget := '\\' + fTargets[lIndex] + '\' + fShareName + '\SDB';
    lCode := RunTool('robocopy.exe', [lSource, lTarget, '/E', '/COPY:DAT',
      '/DCOPY:DAT', '/R:1', '/W:1', '/FFT'], '', lOutput);
    if lCode > 7 then
      fReport := fReport + LineEnding + fTargets[lIndex] + ': ОШИБКА ' +
        Format('robocopy=%d %s', [lCode, lOutput])
    else
      fReport := fReport + LineEnding + fTargets[lIndex] + ': OK';
  end;
end;

procedure TCoordinatorSdbSyncTask.ExecuteUnix;
var
  lIndex, lCode, lFileIndex: Integer;
  lOutput, lTempDirectory, lCredentials, lVerifyDir, lRelative, lMismatch: string;
  lFiles: TStringList;
begin
  lCredentials := IncludeTrailingPathDelimiter(GetUserDir) +
    '.config/recorderlnx/smb.credentials';
  if not FileExists(lCredentials) then
    raise Exception.Create('Не найдены учётные данные Samba: ' + lCredentials +
      '. Настройте подключение SMB для текущего пользователя.');
  lTempDirectory := NewTemporaryDirectory;
  if not ForceDirectories(lTempDirectory) then
    raise Exception.Create('Не удалось создать временный каталог: ' +
      lTempDirectory);
  try
    lCode := RunTool('smbclient', ['//' + fSourceAddress + '/' + fShareName,
      '-A', lCredentials, '-c', 'cd SDB; prompt OFF; recurse ON; mget *'],
      lTempDirectory, lOutput);
    if (lCode <> 0) or ContainsText(lOutput, 'NT_STATUS_') then
      raise Exception.CreateFmt('Основной хост %s: smbclient=%d %s',
        [fSourceAddress, lCode, lOutput]);
    lFiles := FindAllFiles(lTempDirectory, '*', True);
    try
      if lFiles.Count = 0 then
        raise Exception.Create('В SDB основного хоста нет файлов; копирование отменено.');
      for lIndex := 0 to fTargets.Count - 1 do
      begin
        if Terminated then Exit;
        lVerifyDir := lTempDirectory + '-verify-' + IntToStr(lIndex);
        try
          lCode := RunTool('smbclient', ['//' + fTargets[lIndex] + '/' + fShareName,
            '-A', lCredentials, '-c', 'cd SDB; prompt OFF; recurse ON; mput *'],
            lTempDirectory, lOutput);
          if (lCode <> 0) or ContainsText(lOutput, 'NT_STATUS_') then
            raise Exception.CreateFmt('запись smbclient=%d %s', [lCode, lOutput]);
          if not ForceDirectories(lVerifyDir) then
            raise Exception.Create('Не удалось создать каталог для проверки.');
          lCode := RunTool('smbclient', ['//' + fTargets[lIndex] + '/' + fShareName,
            '-A', lCredentials, '-c', 'cd SDB; prompt OFF; recurse ON; mget *'],
            lVerifyDir, lOutput);
          if (lCode <> 0) or ContainsText(lOutput, 'NT_STATUS_') then
            raise Exception.CreateFmt('проверка smbclient=%d %s', [lCode, lOutput]);
          lMismatch := '';
          for lFileIndex := 0 to lFiles.Count - 1 do
          begin
            lRelative := ExtractRelativePath(IncludeTrailingPathDelimiter(lTempDirectory), lFiles[lFileIndex]);
            if not EqualFileContents(lFiles[lFileIndex],
              IncludeTrailingPathDelimiter(lVerifyDir) + lRelative) then
            begin lMismatch := lRelative; Break; end;
          end;
          if lMismatch <> '' then
            raise Exception.Create('не совпадает файл ' + lMismatch);
          fReport := fReport + LineEnding + fTargets[lIndex] + ': OK (' +
            IntToStr(lFiles.Count) + ' файлов проверено)';
        except
          on E: Exception do
            fReport := fReport + LineEnding + fTargets[lIndex] + ': ОШИБКА ' + E.Message;
        end;
        if DirectoryExists(lVerifyDir) then DeleteDirectory(lVerifyDir, False);
      end;
    finally
      lFiles.Free;
    end;
  finally
    DeleteDirectory(lTempDirectory, False);
  end;
end;

procedure TCoordinatorSdbSyncTask.Execute;
begin
  try
    if (fSourceAddress = '') or (fTargets.Count = 0) then
      raise Exception.Create('Не задан основной хост или список получателей');
    {$IFDEF MSWINDOWS}
    ExecuteWindows;
    {$ELSE}
    ExecuteUnix;
    {$ENDIF}
    fReport := 'Синхронизация SDB с основного хоста ' + fSourceAddress +
      ':' + fReport;
  except
    on E: Exception do fError := E.Message;
  end;
  Synchronize(@Deliver);
end;

procedure TCoordinatorSdbSyncTask.Deliver;
begin
  if Assigned(fOnComplete) then fOnComplete(Self, fReport, fError);
end;

procedure StartCoordinatorSdbSync(const ASourceAddress, AShareName: string;
  ATargetAddresses: TStrings; AOnComplete: TCoordinatorSdbSyncResultEvent);
var
  lTask: TCoordinatorSdbSyncTask;
begin
  lTask := TCoordinatorSdbSyncTask.Create(ASourceAddress, AShareName,
    ATargetAddresses, AOnComplete);
  lTask.Start;
end;

end.
