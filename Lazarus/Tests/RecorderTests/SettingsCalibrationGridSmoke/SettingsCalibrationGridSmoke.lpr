program SettingsCalibrationGridSmoke;
{$mode objfpc}{$H+}
{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Controls, Classes, SysUtils, Grids, ComCtrls, LazFileUtils,
  fpspreadsheet, fpstypes, xlsxooxml,
  uRecorder, uRecorderTags, uRecorderMeraPaths, uRecorderSettingsDialog,
  uRecorderSdbStore, uRecorderStrainCalibration, uRecorderTagTableExchange,
  uRecorderUnitManager, uRecorderDataSources, uRecorderMic185DataSource,
  uRecorderMic185Calibration, uMic185MebiusTypes;

type
  TUnitSource = class(TRecorderDataSourceBase)
  protected
    procedure DoCreateTags(ARegistry: TRecorderTagRegistry); override;
    procedure DoTick; override;
  public
    SetUnitsCalls: Integer;
    function GetUnits(ATag: TRecorderTag): string; override;
    procedure GetUnitNames(ATag: TRecorderTag; AUnitNames: TStrings); override;
    function SetUnits(ATag: TRecorderTag; const AUnitName: string;
      out AErrorText: string): Boolean; override;
  end;
  TUnitSourceBinding = class
  public
    Source, MicSource: IInterface;
    function Resolve(const ASourceId: string): IInterface;
  end;

procedure TUnitSource.DoCreateTags(ARegistry: TRecorderTagRegistry);
begin end;
procedure TUnitSource.DoTick;
begin end;
function TUnitSource.GetUnits(ATag: TRecorderTag): string;
begin
  case ATag.Id of
    101: Result := 'Ohm';
    102: Result := 'Pa';
    104: Result := 'Hz';
  else Result := 'V'; end;
end;
procedure TUnitSource.GetUnitNames(ATag: TRecorderTag; AUnitNames: TStrings);
begin
  AUnitNames.Clear;
  case ATag.Id of
    101: AUnitNames.Add('Ohm');
    102: AUnitNames.Add('mV');
    103: AUnitNames.Add('V');
  end;
end;
function TUnitSource.SetUnits(ATag: TRecorderTag; const AUnitName: string;
  out AErrorText: string): Boolean;
begin
  Inc(SetUnitsCalls);
  Result := inherited SetUnits(ATag, AUnitName, AErrorText);
end;
function TUnitSourceBinding.Resolve(const ASourceId: string): IInterface;
begin
  if ASourceId = 'test.units' then Result := Source
  else if ASourceId = 'MIC-185: 192.0.2.185:4000' then Result := MicSource
  else Result := nil;
end;

procedure Check(C: Boolean; const S: string); forward;
function FindRow(D: TRecorderSettingsDialog; const N: string): Integer; forward;
procedure Refresh(D: TRecorderSettingsDialog); forward;
function Category(const U: string): string; forward;

procedure TestMic185Capabilities(R: TRecorder; D: TRecorderSettingsDialog;
  Binding: TUnitSourceBinding; const ACalibrationName: string);
var
  Tags: array[0..1] of TRecorderTag;
  Settings, AfterSettings: TMic185ChannelProgramSettings;
  SavedMode, SavedUnits, SavedSourceUnits: array[0..1] of string;
  Index, I: Integer;
begin
  Binding.MicSource := TRecorderMic185DataSource.Create(
    'MIC-185: 192.0.2.185:4000', '192.0.2.185', 4000, 100, 200);
  for I := 0 to 1 do
  begin
    Tags[I] := R.Tags.AddTag(TRecorderTag.Create(201 + I,
      'MIC185 capability-' + IntToStr(I), 32));
    Tags[I].SourceId := 'MIC-185: 192.0.2.185:4000';
    Tags[I].Address := Format('185-%.2d', [I + 1]);
    Tags[I].UnitName := 'mV'; Tags[I].SourceUnitName := 'mV';
    Tags[I].SourceHardwareOutputUnitName := 'mV';
    Tags[I].PollFrequencyHz := 100;
    Tags[I].AutoUnit := True;
    Tags[I].HardwareCalibrationEnabled := False;
    RecorderMic185ReadChannelMode('', 100, Settings);
    Settings.MeasRangeIndex := 3;
    RecorderMic185SetSourceChannelMode(R.Tags, Tags[I].SourceId,
      Tags[I].Address, 100, Settings);
    RecorderMic185SetSourceChannelUnitName(R.Tags, Tags[I].SourceId,
      Tags[I].Address, 100, 'мВ');
    SavedMode[I] := RecorderMic185FormatChannelMode(Settings);
    SavedUnits[I] := Tags[I].UnitName;
    SavedSourceUnits[I] := RecorderMic185GetSourceChannelUnitName(R.Tags,
      Tags[I].SourceId, Tags[I].Address);
  end;
  Tags[0].CalibrationNames.Add(ACalibrationName);
  Tags[0].ChannelCalibrationEnabled := True;
  D.cbFilterChannelUnits.Checked := False;
  D.cbFilterSourceUnits.Checked := True;
  Refresh(D);
  Check(D.cmbChannelUnitCategory.Items.IndexOf(Category('Ом')) >= 0,
    'MIC185 supported Ohm category absent while current mode is mV/code');
  Check(D.cmbChannelUnitCategory.Items.IndexOf(Category('мкстрн')) >= 0,
    'MIC185 supported microstrain category absent while current mode is mV/code');
  Check(D.cmbChannelUnitCategory.Items.IndexOf(Category('mV')) >= 0,
    'MIC185 supported voltage category absent');
  Index := D.cmbChannelUnitCategory.Items.IndexOf(Category('Ом'));
  D.cmbChannelUnitCategory.ItemIndex := Index;
  D.cbFilterChannelUnits.Checked := True;
  for I := 0 to 1 do
    Check(FindRow(D, Tags[I].Name) > 0,
      'Ohm capability filter hid a MIC185 channel currently configured in mV');
  D.cbFilterChannelUnits.Checked := False;
  Index := D.cmbChannelUnitCategory.Items.IndexOf(Category('мкстрн'));
  D.cmbChannelUnitCategory.ItemIndex := Index;
  D.cbFilterChannelUnits.Checked := True;
  for I := 0 to 1 do
  begin
    Check(FindRow(D, Tags[I].Name) > 0, 'Microstrain capability filter hid MIC185 channel');
    Check(not Tags[I].HardwareCalibrationEnabled, 'Capability filter enabled hardware GX');
    Check(Tags[I].UnitName = SavedUnits[I], 'Capability filter changed stored units');
    RecorderMic185GetSourceChannelMode(R.Tags, Tags[I].SourceId,
      Tags[I].Address, 100, AfterSettings);
    Check(RecorderMic185FormatChannelMode(AfterSettings) = SavedMode[I],
      'Capability filter changed MIC185 hardware range/settings');
    Check(RecorderMic185GetSourceChannelUnitName(R.Tags, Tags[I].SourceId,
      Tags[I].Address) = SavedSourceUnits[I], 'Capability filter changed source unit mode');
  end;
  D.cbFilterChannelUnits.Checked := False;
  WriteLn('PASS: real offline MIC185 capabilities Ohm/microstrain/voltage without changing units/range/AH flags');
end;

procedure Check(C: Boolean; const S: string);
begin if not C then raise Exception.Create(S); end;

function FindRow(D: TRecorderSettingsDialog; const N: string): Integer;
var I: Integer;
begin
  for I := 1 to D.fSelectedChannelsGrid.RowCount - 1 do
    if D.fSelectedChannelsGrid.Cells[1, I] = N then Exit(I);
  Result := -1;
end;

procedure Refresh(D: TRecorderSettingsDialog);
begin
  D.edSelectedChannelsFilter.Text := '___force_refresh___';
  D.edSelectedChannelsFilter.Clear;
  Application.ProcessMessages;
end;

function Category(const U: string): string;
var Info: TRecorderUnitInfo;
begin
  Result := U;
  if RecorderUnitManager.TryGetUnitInfo(U, Info) then
  begin
    Result := RecorderUnitManager.QuantityCaption(Info.QuantityId);
    if Result = Info.QuantityId then Result := Info.BaseUnitName;
  end;
end;

var
  Root, ExpectedConfig, Key, ErrorText, FileName: string;
  R: TRecorder;
  D: TRecorderSettingsDialog;
  T, Other, Third, Fallback: TRecorderTag;
  C: TRecorderCalibration;
  Config: TRecorderStrainConfig;
  Book: TsWorkbook;
  Sheet: TsWorksheet;
  Report: TRecorderTagTableExchangeResult;
  ParentControl: TWinControl;
  Row, Index: Integer;
  RelativeError: Double;
  Binding: TUnitSourceBinding;
  UnitSource: TUnitSource;
begin
  try
    Application.Initialize;
    Check((ParamCount = 1) and (Copy(ParamStr(1), 1, 5) = '/cfg:'),
      'Require /cfg:<fresh-owned-temp>/app.ini');
    ExpectedConfig := ExpandFileName(Copy(ParamStr(1), 6, MaxInt));
    Check(ExpandFileName(RecorderAppConfigFileName) = ExpectedConfig,
      'Exact isolated cfg mismatch');
    Check(Pos(ExpandFileName(GetTempDir(False)), ExpectedConfig) = 1,
      'Config must be beneath TEMP');
    Check(not FileExists(ExpectedConfig), 'Fresh config required');
    Root := ExtractFileDir(ExpectedConfig);
    Check(ForceDirectoriesUTF8(Root + PathDelim + 'SDB'), 'Create isolated SDB');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath)) = Root,
      'Isolated MERA root mismatch');
    R := TRecorder.Create;
    D := TRecorderSettingsDialog.Create(nil);
    C := TRecorderCalibration.Create(rckStrain);
    Config := TRecorderStrainConfig.Create;
    Book := TsWorkbook.Create;
    Binding := TUnitSourceBinding.Create;
    UnitSource := TUnitSource.Create('test.units', 'Test units', 100);
    Binding.Source := UnitSource;
    RecorderTagTableExchangeResultInit(Report);
    try
      R.Tags.Clear;
      T := R.Tags.AddTag(TRecorderTag.Create(101, 'Strain channel', 32, True));
      T.UnitName := 'Ohm'; T.SourceUnitName := 'Ohm'; T.AutoUnit := False;
      T.Address := '156-01';
      Other := R.Tags.AddTag(TRecorderTag.Create(102, 'MilliVolt channel', 32, True));
      Other.UnitName := 'V'; Other.SourceUnitName := 'Pa'; Other.Address := '156-02';
      Other.SourceHardwareOutputUnitName := 'Pa';
      Third := R.Tags.AddTag(TRecorderTag.Create(103, 'Voltage channel', 32, True));
      Third.UnitName := 'V'; Third.SourceUnitName := 'V'; Third.Address := '156-03';
      T.SourceId := 'test.units'; Other.SourceId := 'test.units'; Third.SourceId := 'test.units';
      R.Tags.ConfigureTagSources(@Binding.Resolve, Binding);
      Check(RecorderStrainBuildCalibration(Config, C, RelativeError, ErrorText), ErrorText);
      C.Name := 'StrainГХ'; C.UnitOut := 'мкстр';
      Check(RecorderSdbCreateFolder('', '3252', Key, ErrorText), ErrorText);
      Check(RecorderSdbExportCalibration('3252', C, False, Key, ErrorText), ErrorText);
      D.Recorder := R;
      ParentControl := D.fSelectedChannelsGrid.Parent;
      while ParentControl <> nil do
      begin
        if ParentControl is TTabSheet then
          TTabSheet(ParentControl).PageControl.ActivePage := TTabSheet(ParentControl);
        ParentControl := ParentControl.Parent;
      end;
      D.Show;
      Application.ProcessMessages;
      Row := FindRow(D, T.Name);
      Check(Row > 0, 'Initial channel row absent');
      Check(D.fSelectedChannelsGrid.Cells[6, Row] = '-', 'Initial scale should be empty');
      Sheet := Book.AddWorksheet('Recorder_Tags');
      Sheet.WriteUTF8Text(0, 0, 'Имя канала');
      Sheet.WriteUTF8Text(0, 1, 'Адрес канала');
      Sheet.WriteUTF8Text(0, 2, 'Scales');
      Sheet.WriteUTF8Text(1, 0, T.Name);
      Sheet.WriteUTF8Text(1, 1, T.Address);
      Sheet.WriteUTF8Text(1, 2, 'StrainГХ');
      FileName := Root + PathDelim + 'import.xlsx';
      Book.WriteToFile(FileName, sfOOXML, True);
      ImportRecorderTagsFromTable(R.Tags, nil, FileName, Report);
      Check((Report.UpdatedTags = 1) and (Report.Warnings.Count = 0), 'Fixture import failed');
      Check(T.UnitName = 'Ohm', 'Fixture must preserve stale stored unit');
      Check(T.GetUnits = 'мкстр', 'Fixture resolved output unit is not strain');
      Refresh(D);
      Row := FindRow(D, T.Name);
      Check(D.fSelectedChannelsGrid.Cells[6, Row] = 'StrainГХ', 'Imported scale not visible in settings grid');
      Check(D.fSelectedChannelsGrid.Cells[5, Row] = 'мкстр', 'Grid shows stale stored input unit');
      Index := D.cmbChannelUnitCategory.Items.IndexOf(Category('мкстр'));
      Check(Index >= 0, 'Output strain category absent');
      D.cmbChannelUnitCategory.ItemIndex := Index;
      D.cbFilterChannelUnits.Checked := True;
      Check((FindRow(D, T.Name) > 0) and (FindRow(D, Other.Name) < 0),
        'Unit filter did not use resolved output category');
      D.cbFilterChannelUnits.Checked := False;
      D.cbFilterSourceUnits.Checked := True;
      WriteLn('Source categories: ', D.cmbChannelUnitCategory.Items.CommaText,
        '; expected Ohm=', Category('Ohm'), '; sourceId=', T.SourceId,
        '; cache=', T.SourceUnitName, '; bound=', T.GetSource <> nil);
      Index := D.cmbChannelUnitCategory.Items.IndexOf(Category('Ohm'));
      Check(Index >= 0, 'Source resistance category absent');
      Check(D.cmbChannelUnitCategory.Items.IndexOf(Category('мкстр')) < 0,
        'Source mode contains downstream strain category');
      D.cmbChannelUnitCategory.ItemIndex := Index;
      D.cbFilterChannelUnits.Checked := True;
      Check((FindRow(D, T.Name) > 0) and (FindRow(D, Other.Name) < 0) and
        (FindRow(D, Third.Name) < 0), 'Source Ohm filter did not select strain channel');
      Row := FindRow(D, T.Name);
      Check(D.fSelectedChannelsGrid.Cells[5, Row] = 'мкстр',
        'Source filter changed displayed result unit');
      D.cbFilterChannelUnits.Checked := False;
      Check(D.cmbChannelUnitCategory.Items.Count = 2,
        'mV/V source units did not merge into one voltage category');
      Index := D.cmbChannelUnitCategory.Items.IndexOf(Category('mV'));
      Check(Index >= 0, 'Live datasource voltage category absent');
      D.cmbChannelUnitCategory.ItemIndex := Index;
      D.cbFilterChannelUnits.Checked := True;
      Check((FindRow(D, T.Name) < 0) and (FindRow(D, Other.Name) > 0) and
        (FindRow(D, Third.Name) > 0), 'Source voltage filter ignored live GetUnits or mV/V merge');
      D.cbFilterChannelUnits.Checked := False;
      Check(UnitSource.SetUnitsCalls = 0, 'Capability filtering called datasource SetUnits');
      Fallback := R.Tags.AddTag(TRecorderTag.Create(104, 'Empty capability list', 32, True));
      Fallback.SourceId := 'test.units'; Fallback.UnitName := 'Hz';
      Fallback.SourceUnitName := 'Pa';
      Refresh(D);
      Index := D.cmbChannelUnitCategory.Items.IndexOf(Category('Hz'));
      Check(Index >= 0, 'Empty capability list did not fall back to current source units');
      D.cmbChannelUnitCategory.ItemIndex := Index;
      D.cbFilterChannelUnits.Checked := True;
      Check(FindRow(D, Fallback.Name) > 0, 'Fallback current unit did not match category');
      Check(FindRow(D, Other.Name) < 0, 'Fallback category selected unrelated source');
      D.cbFilterChannelUnits.Checked := False;
      D.cbFilterSourceUnits.Checked := False;
      T.ChannelCalibrationEnabled := False;
      Refresh(D);
      Row := FindRow(D, T.Name);
      Check(Pos('StrainГХ', D.fSelectedChannelsGrid.Cells[6, Row]) > 0,
        'Disabled chain hid its calibration name');
      Check(Pos('цепочка выкл.', D.fSelectedChannelsGrid.Cells[6, Row]) > 0,
        'Disabled chain marker missing');
      Check(D.fSelectedChannelsGrid.Cells[5, Row] = 'Ohm', 'Disabled chain did not revert to source unit');
      Check(D.cmbChannelUnitCategory.Items.IndexOf(Category('мкстр')) < 0,
        'Disabled output category remains in filter');
      T.ChannelCalibrationEnabled := True;
      RecorderSetCalibrationStepEnabled(T.CalibrationNames, 0, False);
      T.InvalidateCalibrationScale;
      Refresh(D);
      Row := FindRow(D, T.Name);
      Check(Pos('(выкл.)', D.fSelectedChannelsGrid.Cells[6, Row]) > 0,
        'Disabled individual step marker missing');
      Check(D.fSelectedChannelsGrid.Cells[5, Row] = 'Ohm', 'Disabled step did not revert to source unit');
      TestMic185Capabilities(R, D, Binding, T.CalibrationNames[0]);
      WriteLn('PASS: post-import GH name/output unit, result/capability filters, GetUnitNames priority/fallback, mV/V merge, disabled chain/step');
      WriteLn('Isolated artifacts: ', Root);
    finally
      RecorderTagTableExchangeResultDone(Report);
      Book.Free; Config.Free; C.Free; D.Free; R.Free; Binding.Free;
    end;
  except
    on E: Exception do begin WriteLn(StdErr, 'FAIL: ', E.Message); Halt(1); end;
  end;
end.
