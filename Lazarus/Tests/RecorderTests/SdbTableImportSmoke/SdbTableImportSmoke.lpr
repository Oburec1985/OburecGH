program SdbTableImportSmoke;
{$mode objfpc}{$H+}
{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Classes, SysUtils, LazFileUtils, FileUtil,
  fpspreadsheet, fpstypes, xlsxooxml, fpjson, jsonparser,
  uRecorderMeraPaths, uRecorderTags, uRecorderSdbStore, uRecorderSdbTypes,
  uRecorderStrainCalibration, uRecorderTagTableExchange;

procedure Check(C: Boolean; const S: string);
begin
  if not C then raise Exception.Create(S);
end;

procedure LoadTagMetadata(ARegistry: TRecorderTagRegistry; const AFileName: string);
var
  Stream: TFileStream;
  Data: TJSONData;
  Tags, Pipeline: TJSONArray;
  Obj: TJSONObject;
  Tag: TRecorderTag;
  I, J: Integer;
begin
  Stream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try Data := GetJSON(Stream); finally Stream.Free; end;
  try
    Tags := TJSONObject(Data).Arrays['tags'];
    for I := 0 to Tags.Count - 1 do
    begin
      Obj := TJSONObject(Tags.Items[I]);
      Tag := ARegistry.AddTag(TRecorderTag.Create(Obj.Get('id', Int64(I + 1)),
        Obj.Get('name', '')));
      Tag.Address := Obj.Get('address', '');
      Tag.SourceId := Obj.Get('sourceId', '');
      Tag.UnitName := Obj.Get('unit', '');
      Tag.AutoUnit := Obj.Get('autoUnit', False);
      Tag.ChannelCalibrationEnabled := Obj.Get('channelCalibrationEnabled', False);
      Pipeline := Obj.Arrays['calibrationPipeline'];
      for J := 0 to Pipeline.Count - 1 do
        if Pipeline.Items[J] is TJSONObject then
          Tag.CalibrationNames.Add(TJSONObject(Pipeline.Items[J]).Get('name', ''))
        else
          Tag.CalibrationNames.Add(Pipeline.Strings[J]);
    end;
    WriteLn('Metadata registry tags=', ARegistry.TagCount);
  finally Data.Free; end;
end;

var
  Root, Key, ErrorText, FileName, ExpectedConfig: string;
  Registry: TRecorderTagRegistry;
  Tag: TRecorderTag;
  Cal, Imported: TRecorderCalibration;
  Config: TRecorderStrainConfig;
  Book: TsWorkbook;
  Sheet: TsWorksheet;
  Report: TRecorderTagTableExchangeResult;
  RelativeError: Double;
  I: Integer;
  Keys: TStringList;
  Info: TSdbScaleInfo;
begin
  try
    Check(ParamCount in [1, 2, 3], 'Require exact /cfg:<fresh-owned-temp>/app.ini [actual.ods [tags.json]]');
    Check(Copy(ParamStr(1), 1, 5) = '/cfg:', 'Require explicit config path');
    ExpectedConfig := ExpandFileName(Copy(ParamStr(1), 6, MaxInt));
    Check(ExpandFileName(RecorderAppConfigFileName) = ExpectedConfig,
      'Resolved config does not match isolated argument');
    Check(Pos(ExpandFileName(GetTempDir(False)), ExpectedConfig) = 1,
      'Config must live beneath temp');
    Check(not FileExists(ExpectedConfig), 'Test config must not preexist');
    Root := ExtractFileDir(ExpectedConfig);
    Check(ForceDirectoriesUTF8(Root + PathDelim + 'SDB'), 'Create isolated SDB');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath)) = Root,
      'MERA path escaped isolation');
    Registry := TRecorderTagRegistry.Create;
    Cal := TRecorderCalibration.Create(rckStrain);
    Config := TRecorderStrainConfig.Create;
    Book := TsWorkbook.Create;
    RecorderTagTableExchangeResultInit(Report);
    try
      Check(RecorderStrainBuildCalibration(Config, Cal, RelativeError, ErrorText), ErrorText);
      Cal.Name := 'StrainГХ';
      Cal.UnitIn := 'dU/U'; Cal.UnitOut := 'мкстр';
      Cal.K1 := 1999975.5; Cal.K2 := 0;
      Cal.ModuleData := StringReplace(Cal.ModuleData, '.', ',', [rfReplaceAll]);
      Check(RecorderSdbCreateFolder('', '3252', Key, ErrorText), ErrorText);
      Check(RecorderSdbExportCalibration('3252', Cal, False, Key, ErrorText), ErrorText);
      Check(Key = '3252\StrainГХ', 'Unexpected nested SDB key: ' + Key);
      Keys := TStringList.Create;
      try
        RecorderSdbListScaleKeys('', Keys);
        WriteLn('SDB keys=', Keys.Count, ' root=', RecorderSdbRootDir);
        for I := 0 to Keys.Count - 1 do
          if RecorderSdbTryLoadScale(Keys[I], Info) then
            WriteLn('Key=', Keys[I], '; name=', Info.Name,
              '; exact=', Info.Name = 'StrainГХ');
      finally Keys.Free; end;
      if ParamCount = 3 then
      begin
        LoadTagMetadata(Registry, ParamStr(3));
        Tag := Registry.FindByName('3Е1');
        Check(Tag <> nil, '3Е1 missing from metadata snapshot');
        WriteLn('Target before: name=', Tag.Name, '; address=', Tag.Address,
          '; source=', Tag.SourceId, '; scales=', Tag.CalibrationNames.Count);
      end
      else if ParamCount = 2 then
      begin
        Tag := Registry.AddTag(TRecorderTag.Create(100, '3Е1'));
        Tag.Address := '156-01';
        Tag.SourceId := 'MIC-185: 192.168.9.156:4000';
      end
      else
      begin
        Tag := Registry.AddTag(TRecorderTag.Create(100, '3E65'));
        Tag.Address := '158-01';
      end;
      Sheet := Book.AddWorksheet('Recorder_Tags');
      Sheet.WriteUTF8Text(0, 0, 'Имя канала');
      Sheet.WriteUTF8Text(0, 1, 'Адрес канала');
      Sheet.WriteUTF8Text(0, 2, 'Scales');
      Sheet.WriteUTF8Text(1, 0, Tag.Name);
      Sheet.WriteUTF8Text(1, 1, Tag.Address);
      Sheet.WriteUTF8Text(1, 2, 'StrainГХ');
      FileName := Root + PathDelim + 'import.xlsx';
      Book.WriteToFile(FileName, sfOOXML, True);
      if ParamCount >= 2 then
      begin
        FileName := Root + PathDelim + 'actual.ods';
        Check(CopyFile(ParamStr(2), FileName, [cffOverwriteFile]), 'Cannot copy actual ODS read-only');
      end;
      ImportRecorderTagsFromTable(Registry, nil, FileName, Report);
      WriteLn('Updated=', Report.UpdatedTags, '; warnings=', Report.Warnings.Count,
        '; scales=', Tag.CalibrationNames.Count);
      for I := 0 to Report.Warnings.Count - 1 do
        if I < 12 then WriteLn(Report.Warnings[I]);
      if ParamCount < 3 then
      begin
        Check(Report.UpdatedTags = 1, 'Expected one imported channel');
        Check(Report.Warnings.Count = 0, 'Unexpected calibration import warning');
      end;
      Check(Tag.CalibrationNames.Count = 1, 'Named strain scale not attached to tag');
      Check(Tag.ChannelCalibrationEnabled, 'Channel calibration not enabled');
      Imported := Registry.FindCalibrationByName(Tag.CalibrationNames[0]);
      Check(Imported <> nil, 'Attached calibration absent from registry');
      Check(Imported.Kind = rckStrain, 'Imported calibration lost strain kind');
      Check(Imported.SdbKey = '3252\StrainГХ', 'Imported calibration lost nested SDB key');
      Check(Abs(Imported.K1 - 1999975.5) < 1E-6, 'Imported coefficient changed');
      Check(not FileExists(ExpectedConfig), 'Import unexpectedly wrote application config');
      if ParamCount >= 2 then
        WriteLn('PASS: actual ODS row 3Е1 / 156-01 resolves named nested JSON strain')
      else
        WriteLn('PASS: XLSX Scales name resolves nested JSON strain to channel');
      WriteLn('Isolated artifacts: ', Root);
    finally
      RecorderTagTableExchangeResultDone(Report);
      Book.Free; Config.Free; Cal.Free; Registry.Free;
    end;
  except
    on E: Exception do begin WriteLn(StdErr, 'FAIL: ', E.Message); Halt(1); end;
  end;
end.
