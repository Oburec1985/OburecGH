program SdbEditingSmoke;

{$mode objfpc}{$H+}
{$codepage UTF8}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, StdCtrls, Classes, SysUtils, FileUtil, LazFileUtils,
  uRecorderMeraPaths, uRecorderTags, uRecorderSdbStore,
  uRecorderStrainCalibration, uRecorderCalibrationPropertiesDialog,
  uRecorderStrainCalibrationFrame;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then raise Exception.Create(AMessage);
end;

procedure WriteText(const APath, AText: string);
var L: TStringList;
begin
  L := TStringList.Create;
  try L.Text := AText; L.SaveToFile(APath); finally L.Free; end;
end;

function CountBackupFiles(const ARoot: string): Integer;
var L: TStringList;
begin
  L := FindAllFiles(ARoot, '*', True);
  try Result := L.Count; finally L.Free; end;
end;

procedure CheckStrainEditor;
var
  Host: TForm;
  Editor: TRecorderCalibrationPropertiesDialog;
  Frame: TRecorderStrainCalibrationFrame;
  C, Restored: TRecorderCalibration;
  Config: TRecorderStrainConfig;
  I, TypeIndex: Integer;
  Key, ErrorText: string;
begin
  Host := TForm.Create(nil);
  Editor := TRecorderCalibrationPropertiesDialog.Create(nil);
  C := TRecorderCalibration.Create(rckScale);
  Restored := TRecorderCalibration.Create(rckScale);
  Config := TRecorderStrainConfig.Create;
  try
    C.Name := 'Editor strain';
    Editor.EmbedIn(Host, C);
    TypeIndex := Editor.cbType.Items.IndexOf('Тензометрическая ГХ');
    Check(TypeIndex >= 0, 'Strain type missing from editor');
    Editor.cbType.ItemIndex := TypeIndex;
    Editor.cbTypeChange(Editor.cbType);
    Frame := nil;
    for I := 0 to Editor.ComponentCount - 1 do
      if Editor.Components[I] is TRecorderStrainCalibrationFrame then
        Frame := TRecorderStrainCalibrationFrame(Editor.Components[I]);
    Check(Frame <> nil, 'Strain frame not created by type switch');
    Check(Editor.pcMain.ActivePage = Editor.tsStrain, 'Strain tab not selected');
    Frame.edName.Text := 'Edited strain';
    Frame.edGaugeFactor.Text := '2.5';
    Check(Editor.ApplyChanges, 'Valid strain editor did not apply');
    Check(C.Kind = rckStrain, 'Type switch did not set strain kind');
    Config.Load(C.ModuleData);
    Check(Abs(Config.GaugeFactor - 2.5) < 1E-12, 'Strain parameter not applied');
    Check(RecorderSdbExportCalibration('', C, False, Key, ErrorText),
      'Export edited strain: ' + ErrorText);
    Check(RecorderSdbLoadScaleCalibration(Key, Restored), 'Reload edited strain');
    Check(Restored.Kind = rckStrain, 'Edited strain kind not persisted');
    Config.Load(Restored.ModuleData);
    Check(Abs(Config.GaugeFactor - 2.5) < 1E-12, 'Edited strain parameter not persisted');
    Editor.EditCalibration(Restored);
    Check(Editor.cbType.ItemIndex = TypeIndex, 'Reopened editor has wrong type');
    Editor.cbType.ItemIndex := 0;
    Editor.cbTypeChange(Editor.cbType);
    Check(Editor.pcMain.ActivePage = Editor.tsCommon, 'Switch back leaves strain tab active');
    Check(Editor.ApplyChanges, 'Switch back to scale failed');
    Check(Restored.Kind = rckScale, 'Switch back did not restore scale kind');
    Check(RecorderSdbDeleteCalibration(Key, ErrorText), 'Delete edited strain fixture');
    WriteLn('PASS: embedded editor strain type, parameter apply, JSON round-trip, reopen and switch back');
  finally
    Config.Free; Restored.Free; C.Free; Editor.Free; Host.Free;
  end;
end;

var
  Root, Key, OtherKey, ErrorText, Sentinel, BackupRoot: string;
  Id: TGuid;
  Cal, Loaded: TRecorderCalibration;
  Config: TRecorderStrainConfig;
  Keys: TStringList;
  RelativeError: Double;
begin
  try
    Application.Initialize;
    CreateGUID(Id);
    Root := IncludeTrailingPathDelimiter(GetTempDir(False)) +
      'SdbEditingSmoke-' + GUIDToString(Id);
    Check(not DirectoryExists(Root), 'Fresh test root required');
    Check(ForceDirectoriesUTF8(Root + PathDelim + 'SDB'), 'Create isolated SDB');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath)) =
      ExpandFileName(Root), 'MERA root escaped test isolation');
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderSdbRootDir)) =
      ExpandFileName(Root + PathDelim + 'SDB'), 'SDB root escaped test isolation');
    Cal := TRecorderCalibration.Create(rckStrain);
    Loaded := TRecorderCalibration.Create(rckScale);
    Config := TRecorderStrainConfig.Create;
    Keys := TStringList.Create;
    try
      Check(RecorderStrainBuildCalibration(Config, Cal, RelativeError, ErrorText),
        'Build strain: ' + ErrorText);
      Cal.Name := 'Strain test';
      Check(RecorderSdbExportCalibration('', Cal, False, Key, ErrorText),
        'Export strain: ' + ErrorText);
      Check(FileExistsUTF8(RecorderSdbScaleJsonPath(Key)), 'Strain JSON missing');
      Check(RecorderSdbLoadScaleCalibration(Key, Loaded), 'Load strain JSON');
      Check(Loaded.Kind = rckStrain, 'Strain kind not restored');
      Cal.Name := 'Sibling';
      Check(RecorderSdbExportCalibration('', Cal, False, OtherKey, ErrorText),
        'Export sibling: ' + ErrorText);
      Check(RecorderSdbDeleteCalibration(Key, ErrorText), 'Delete strain: ' + ErrorText);
      Check(not RecorderSdbLoadScaleCalibration(Key, Loaded), 'Deleted strain still loads');
      RecorderSdbListScaleKeys('', Keys);
      Check(Keys.IndexOf(Key) < 0, 'Deleted strain still listed');
      Check(Keys.IndexOf(OtherKey) >= 0, 'Sibling disappeared from list');
      Check(RecorderSdbLoadScaleCalibration(OtherKey, Loaded), 'Sibling corrupted');
      BackupRoot := Root + PathDelim + 'backup' + PathDelim + 'SDB-deleted';
      Check(CountBackupFiles(BackupRoot) = 1, 'Deleted JSON not recoverable outside SDB');

      Cal.Kind := rckLinear;
      Cal.Name := 'All formats';
      Cal.UnitIn := 'mV'; Cal.UnitOut := 'V'; Cal.Scale := 0.001;
      Check(RecorderSdbExportCalibration('', Cal, False, Key, ErrorText),
        'Export XML/CSV: ' + ErrorText);
      Check(FileExistsUTF8(RecorderSdbScaleXmlPath(Key)), 'XML missing');
      Check(FileExistsUTF8(RecorderSdbScaleCsvPath(Key)), 'CSV missing');
      WriteText(RecorderSdbScaleJsonPath(Key), '{}');
      Check(RecorderSdbDeleteCalibration(Key, ErrorText), 'Delete all representations: ' + ErrorText);
      Check(not FileExistsUTF8(RecorderSdbScaleXmlPath(Key)), 'XML not removed');
      Check(not FileExistsUTF8(RecorderSdbScaleCsvPath(Key)), 'CSV not removed');
      Check(not FileExistsUTF8(RecorderSdbScaleJsonPath(Key)), 'JSON not removed');
      Check(CountBackupFiles(BackupRoot) = 4, 'Not all representations recoverable');

      Sentinel := Root + PathDelim + 'sentinel.json';
      WriteText(Sentinel, 'outside SDB');
      Check(not RecorderSdbDeleteCalibration('', ErrorText), 'Empty key accepted');
      Check(not RecorderSdbDeleteCalibration('missing', ErrorText), 'Missing key accepted');
      Check(not RecorderSdbDeleteCalibration('..\sentinel', ErrorText), 'Traversal accepted');
      Check(FileExistsUTF8(Sentinel), 'Outside sentinel removed');
      Check(RecorderSdbLoadScaleCalibration(OtherKey, Loaded), 'Sibling changed by rejection');
      CheckStrainEditor;
      WriteLn('PASS: strain JSON delete/reload/list; all representations; sibling; traversal; recoverable backup');
      WriteLn('Isolated artifacts: ', Root);
    finally
      Keys.Free; Config.Free; Loaded.Free; Cal.Free;
    end;
  except
    on E: Exception do
    begin WriteLn(StdErr, 'FAIL: ', E.Message); Halt(1); end;
  end;
end.
