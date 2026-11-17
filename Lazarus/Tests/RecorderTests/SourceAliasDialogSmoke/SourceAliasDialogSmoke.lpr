program SourceAliasDialogSmoke;
{$mode objfpc}{$H+}
{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Controls, ExtCtrls, Classes, SysUtils, ComCtrls, Menus,
  LazFileUtils, LCLType, LMessages,
  uRecorderSourceAliasDialog, uRecorder, uRecorderTags, uRecorderSettingsDialog,
  uRecorderConfiguredDataSources, uRecorderHardwareTree, uRecorderProjectFiles,
  uRecorderMeraPaths, uRecorderPxiMx248Addressing;

procedure Check(C: Boolean; const S: string);
begin if not C then raise Exception.Create(S); end;

type
  TDialogScript = class
    Timer: TTimer;
    ExpectedAlias, NewAlias, ExpectedSource, Failure: string;
    Cancel: Boolean;
    Seen: Integer;
    constructor Create;
    destructor Destroy; override;
    procedure Tick(Sender: TObject);
  end;

constructor TDialogScript.Create;
begin
  inherited Create;
  Timer := TTimer.Create(nil);
  Timer.Interval := 20;
  Timer.OnTimer := @Tick;
end;
destructor TDialogScript.Destroy;
begin Timer.Free; inherited Destroy; end;

procedure TDialogScript.Tick(Sender: TObject);
var I: Integer; D: TRecorderSourceAliasDialog;
begin
  for I := 0 to Screen.CustomFormCount - 1 do
    if Screen.CustomForms[I] is TRecorderSourceAliasDialog then
    begin
      D := TRecorderSourceAliasDialog(Screen.CustomForms[I]);
      if not (fsModal in D.FormState) then Continue;
      Timer.Enabled := False;
      Inc(Seen);
      if D.edAlias.Text <> ExpectedAlias then Failure := 'Old alias was not prefilled';
      if D.edSource.Text <> ExpectedSource then Failure := 'Source identity was not shown';
      if not D.edSource.ReadOnly then Failure := 'Source identity must be read-only';
      if not D.btnOk.Default or not D.btnCancel.Cancel then Failure := 'Enter/Esc button flags absent';
      D.edAlias.Text := NewAlias;
      if Cancel then D.btnCancel.Click else D.btnOk.Click;
    end;
end;

procedure TestDialog(const OldAlias, NewAlias: string; ACancel: Boolean;
  const ExpectedResult: string);
var Script: TDialogScript; Alias: string; Accepted: Boolean;
begin
  Script := TDialogScript.Create;
  try
    Script.ExpectedAlias := OldAlias;
    Script.NewAlias := NewAlias;
    Script.ExpectedSource := 'MIC-185: 192.0.2.185:4000';
    Script.Cancel := ACancel;
    Script.Timer.Enabled := True;
    Accepted := ShowRecorderSourceAliasDialog(nil, Script.ExpectedSource, OldAlias, Alias);
    Check(Script.Seen = 1, 'Expected exactly one dedicated dialog');
    Check(Script.Failure = '', Script.Failure);
    Check(Accepted = not ACancel, 'Wrong accept/cancel result');
    Check(Alias = ExpectedResult, 'Wrong alias value after dialog');
  finally Script.Free; end;
end;

function SelectSource(D: TRecorderSettingsDialog; const Id: string): TTreeNode;
begin
  Result := D.fHardwareTree.Items.GetFirstNode;
  while Result <> nil do
  begin
    if RecorderHardwareTreeSourceId(Result) = Id then
    begin D.fHardwareTree.Selected := Result; Exit; end;
    Result := Result.GetNext;
  end;
  Check(False, 'Configured source absent from settings tree: ' + Id);
end;

procedure RenameFromContext(D: TRecorderSettingsDialog; const Id, OldAlias,
  NewAlias: string; Cancel: Boolean = False);
var Item: TMenuItem; Script: TDialogScript;
begin
  SelectSource(D, Id);
  D.fHardwareTree.PopupMenu.OnPopup(D.fHardwareTree.PopupMenu);
  Item := D.fHardwareTree.PopupMenu.Items.Find('Переименовать алиас');
  Check((Item <> nil) and Item.Visible, 'Supported source has no alias command');
  Script := TDialogScript.Create;
  try
    Script.ExpectedSource := Id;
    Script.ExpectedAlias := OldAlias;
    Script.NewAlias := NewAlias;
    Script.Cancel := Cancel;
    Script.Timer.Enabled := True;
    Item.Click;
    Check((Script.Seen = 1) and (Script.Failure = ''), 'Context alias form failed: ' + Script.Failure);
  finally Script.Free; end;
end;

procedure TestSettings(const Root: string);
const
  Ids: array[0..2] of string = ('MIC-185: 192.0.2.185:4000',
    'PXI MX-248: PXI1Slot3', 'MCbus: 192.0.2.44:4000');
  Types: array[0..2] of string = ('MIC183/185', 'PXI MX-248', 'MCbus');
var
  R: TRecorder;
  D: TRecorderSettingsDialog;
  Restored: TRecorderTagRegistry;
  Config: TRecorderConfiguredDataSource;
  Tags: array[0..2] of TRecorderTag;
  I, Channel: Integer;
  Alias, ActualId, FileName: string;
  Item: TMenuItem;
begin
  R := TRecorder.Create;
  D := nil;
  Restored := TRecorderTagRegistry.Create;
  try
    R.Tags.Clear;
    for I := 0 to 2 do
    begin
      Config := RecorderConfiguredDataSourcesEnsure(R.Tags, Ids[I], Types[I], 100);
      Config.Enabled := False;
      Config.SourceAddress := 'old-' + IntToStr(I);
      Tags[I] := R.Tags.AddTag(TRecorderTag.Create(100 + I, 'Alias channel ' + IntToStr(I)));
      Tags[I].SourceId := Config.SourceId;
      if I = 0 then Tags[I].Address := Config.SourceAddress + '-01'
      else Tags[I].Address := Config.SourceAddress + '-1';
    end;
    Config := RecorderConfiguredDataSourcesEnsure(R.Tags,
      'MIC-140: 192.0.2.140:4000', 'MIC-140', 10);
    Config.Enabled := False;
    D := TRecorderSettingsDialog.Create(nil);
    D.Recorder := R;
    D.Show;
    Application.ProcessMessages;
    for I := 0 to 2 do
    begin
      ActualId := Tags[I].SourceId;
      Alias := 'Новый-' + IntToStr(I);
      RenameFromContext(D, ActualId, 'old-' + IntToStr(I), Alias);
      Check(Tags[I].SourceId = ActualId, 'Alias changed source identity');
      Check(RecorderConfiguredSourceAddress(R.Tags, ActualId) = Alias,
        'Alias was not committed');
      if I = 0 then
        Check(Tags[I].Address = Alias + '-01', 'MIC185 channel presentation address not remapped consistently')
      else
        Check(Tags[I].Address = Alias + '-1', 'Channel presentation address not remapped consistently');
      Check(RecorderHardwareTreeSourceId(D.fHardwareTree.Selected) = ActualId,
        'Selected source was lost after refresh');
      Check(Pos(Alias, D.fHardwareTree.Selected.Text) > 0, 'Tree did not display new alias');
      if I = 1 then
        Check(PxiMx248TryChannelFromAddress(Tags[I].Address, Channel) and (Channel = 1),
          'MX248 physical channel changed');
      RenameFromContext(D, ActualId, Alias, 'cancelled', True);
      Check(RecorderConfiguredSourceAddress(R.Tags, ActualId) = Alias, 'Cancel changed alias');
    end;
    Check(D.DataSourcesChanged, 'Alias edit did not mark project settings changed');
    FileName := Root + PathDelim + 'alias-project.json';
    SaveRecorderProjectConfig(FileName, R.Tags);
    LoadRecorderProjectConfig(FileName, Restored);
    for I := 0 to 2 do
    begin
      Check(RecorderConfiguredSourceAddress(Restored, Tags[I].SourceId) = 'Новый-' + IntToStr(I),
        'Alias lost after project reopen');
      Check(Restored.FindById(Tags[I].Id).Address = Tags[I].Address,
        'Channel address lost after project reopen');
    end;
    RenameFromContext(D, Tags[0].SourceId, 'Новый-0', '');
    Config := RecorderConfiguredDataSourcesFind(R.Tags, Tags[0].SourceId);
    Check(Config.SourceAddress = '', 'Clear alias did not restore automatic mode');
    Check(Tags[0].Address = RecorderConfiguredSourceAddress(R.Tags, Tags[0].SourceId) + '-01',
      'Clear alias left inconsistent channel address');
    SelectSource(D, 'MIC-140: 192.0.2.140:4000');
    D.fHardwareTree.PopupMenu.OnPopup(D.fHardwareTree.PopupMenu);
    Item := D.fHardwareTree.PopupMenu.Items.Find('Переименовать алиас');
    Check((Item <> nil) and not Item.Visible, 'Unsupported MIC140 alias command remains visible');
    WriteLn('PASS: MIC185/MX248/MCbus context rename, cancel, identity/channel invariants, JSON reopen, clear and MIC140 exclusion');
  finally D.Free; Restored.Free; R.Free; end;
end;

var ExpectedConfig, Root: string;
begin
  Application.Initialize;
  try
    Check((ParamCount = 1) and (Copy(ParamStr(1), 1, 5) = '/cfg:'), 'Require exact isolated /cfg');
    ExpectedConfig := ExpandFileName(Copy(ParamStr(1), 6, MaxInt));
    Check(ExpandFileName(RecorderAppConfigFileName) = ExpectedConfig, 'Config path mismatch');
    Check(Pos(ExpandFileName(GetTempDir(False)), ExpectedConfig) = 1, 'Config must be beneath TEMP');
    Check(not FileExists(ExpectedConfig), 'Fresh config required');
    Root := ExtractFileDir(ExpectedConfig);
    Check(ForceDirectoriesUTF8(Root), 'Create test root');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath)) = Root,
      'MERA path mismatch');
    TestDialog('Старый алиас', '  Новый алиас  ', False, 'Новый алиас');
    TestDialog('Старый алиас', 'Отменённый алиас', True, 'Старый алиас');
    TestDialog('Старый алиас', '', False, '');
    TestSettings(Root);
    WriteLn('PASS: dedicated alias form prefill, read-only identity, Enter/save, Esc/cancel, clear');
  except
    on E: Exception do begin WriteLn(StdErr, 'FAIL: ', E.Message); Halt(1); end;
  end;
end.
