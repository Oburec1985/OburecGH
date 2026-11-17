program SourceStrainContextUiSmoke;
{$mode objfpc}{$H+}
{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Controls, ExtCtrls, Classes, SysUtils, Math, LazFileUtils, FileUtil,
  uRecorderMeraPaths, uRecorderTags, uRecorderDataSources, uRecorderSdbStore,
  uRecorderStrainCalibration, uRecorderMic185DataSource,
  uRecorderMic185Calibration, uMic185MebiusTypes, uTagSettingsDialog,
  uRecorderStrainCalibrationDialog, uRecorderStrainCalibrationFrame,
  uRecorderCalibrationListDialog, uRecorderProjectFiles;

procedure Check(C: Boolean; const S: string);
begin if not C then raise Exception.Create(S); end;

function ReadNumber(const S: string): Double;
var Text: string;
begin
  Text := StringReplace(Trim(S), '.', DefaultFormatSettings.DecimalSeparator, [rfReplaceAll]);
  Text := StringReplace(Text, ',', DefaultFormatSettings.DecimalSeparator, [rfReplaceAll]);
  Result := StrToFloatDef(Text, NaN);
end;

function FileBytes(const FileName: string): RawByteString;
var Stream: TFileStream;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, Stream.Size);
    if Length(Result) > 0 then Stream.ReadBuffer(Result[1], Length(Result));
  finally Stream.Free; end;
end;

type
  TSourceBinding = class
  public
    Id: string;
    Source: IInterface;
    function Resolve(const ASourceId: string): IInterface;
  end;
  TEditorScript = class
    Timer: TTimer;
    ExpectedCurrent: Double;
    Seen: Integer;
    PipelineMode: Boolean;
    PipelineSeen: Integer;
    OhmInput: Boolean;
    CommitEdit: Boolean;
    Failure: string;
    constructor Create;
    destructor Destroy; override;
    procedure Tick(Sender: TObject);
    procedure OpenPipelineEditor(Data: PtrInt);
  end;

function TSourceBinding.Resolve(const ASourceId: string): IInterface;
begin
  if ASourceId = Id then Result := Source else Result := nil;
end;

constructor TEditorScript.Create;
begin
  inherited Create;
  Timer := TTimer.Create(nil);
  Timer.Interval := 20;
  Timer.OnTimer := @Tick;
end;
destructor TEditorScript.Destroy;
begin Timer.Free; inherited Destroy; end;

procedure TEditorScript.OpenPipelineEditor(Data: PtrInt);
var D: TRecorderCalibrationListDialog;
begin
  D := TRecorderCalibrationListDialog(Pointer(Data));
  D.gridList.Row := 1;
  D.gridListDblClick(D.gridList);
  if CommitEdit then D.btnOk.Click else D.btnCancel.Click;
end;

procedure TEditorScript.Tick(Sender: TObject);
var
  I, J, PlusAt, TimesAt: Integer;
  D: TRecorderStrainCalibrationDialog;
  Frame: TRecorderStrainCalibrationFrame;
  Coefficient, ExpectedK, Sensitivity, ExpectedSensitivity: Double;
  Text: string;
  Pipeline: TRecorderCalibrationListDialog;
begin
  if PipelineMode and (PipelineSeen = 0) then
    for I := 0 to Screen.CustomFormCount - 1 do
      if Screen.CustomForms[I] is TRecorderCalibrationListDialog then
      begin
        Pipeline := TRecorderCalibrationListDialog(Screen.CustomForms[I]);
        if not (fsModal in Pipeline.FormState) then Continue;
        Inc(PipelineSeen);
        Text := Pipeline.lbPipelineSensitivity.Caption;
        PlusAt := Pos(':', Text);
        Text := Trim(Copy(Text, PlusAt + 1, MaxInt));
        TimesAt := Pos(' ', Text);
        if TimesAt > 0 then Text := Copy(Text, 1, TimesAt - 1);
        Sensitivity := ReadNumber(Text);
        ExpectedSensitivity := 350.0 * 2.0 / 1000000.0;
        if not OhmInput then ExpectedSensitivity := ExpectedSensitivity * ExpectedCurrent;
        if IsNan(Sensitivity) or (Abs(Sensitivity - ExpectedSensitivity) > 1E-9) then
          Failure := 'Pipeline sensitivity ignores channel context: ' + Pipeline.lbPipelineSensitivity.Caption;
        Application.QueueAsyncCall(@OpenPipelineEditor, PtrInt(Pipeline));
        Break;
      end;
  for I := 0 to Screen.CustomFormCount - 1 do
    if Screen.CustomForms[I] is TRecorderStrainCalibrationDialog then
    begin
      D := TRecorderStrainCalibrationDialog(Screen.CustomForms[I]);
      if not (fsModal in D.FormState) then Continue;
      Timer.Enabled := False;
      Inc(Seen);
      Frame := nil;
      for J := 0 to D.ComponentCount - 1 do
        if D.Components[J] is TRecorderStrainCalibrationFrame then
          Frame := TRecorderStrainCalibrationFrame(D.Components[J]);
      if Frame = nil then Failure := 'Actual strain editor frame absent'
      else
      begin
        if IsNan(ReadNumber(Frame.edExcitation.Text)) or
          (Abs(ReadNumber(Frame.edExcitation.Text) - ExpectedCurrent) > 1E-8) then
          Failure := 'Editor shows template/nominal excitation: ' + Frame.edExcitation.Text;
        if Frame.cbExcitationKind.ItemIndex <> Ord(rsekCurrent) then
          Failure := 'Editor does not show current excitation';
        if Frame.edExcitation.Enabled or Frame.cbExcitationKind.Enabled then
          Failure := 'Source-derived excitation is editable';
        if Abs(ReadNumber(Frame.edResistance.Text) - 350) > 1E-8 then
          Failure := 'Editor lost template resistance';
        if Abs(ReadNumber(Frame.edGaugeFactor.Text) - 2) > 1E-8 then
          Failure := 'Editor lost template gauge factor';
        Text := Frame.lblCoefficients.Caption;
        PlusAt := Pos('+', Text); TimesAt := Pos('·', Text);
        if (PlusAt <= 0) or (TimesAt <= PlusAt) then
          Failure := 'Coefficient label absent: ' + Text
        else
        begin
          Coefficient := ReadNumber(Copy(Text, PlusAt + 1, TimesAt - PlusAt - 1));
          if OhmInput then ExpectedK := 1000000.0 / (350.0 * 2.0)
          else ExpectedK := 1000000.0 / (ExpectedCurrent * 350.0 * 2.0);
          if IsNan(Coefficient) or (Abs(Coefficient - ExpectedK) > Abs(ExpectedK) * 1E-7) then
            Failure := 'Editor coefficient is not source-derived: ' + Text;
        end;
      end;
      if OhmInput and (Frame <> nil) then
      begin
        if (Frame.cbInputUnit.ItemIndex < 0) or
          (PtrInt(Frame.cbInputUnit.Items.Objects[Frame.cbInputUnit.ItemIndex]) <> Ord(rsiOhm)) then
          Failure := 'Editor input is not source Ohm';
        if Frame.cbInputUnit.Enabled then Failure := 'Source-derived Ohm input is editable';
      end;
      if CommitEdit and (Frame <> nil) then
      begin
        Frame.edGaugeFactor.Text := '2.5';
        D.btnOk.Click;
      end
      else D.btnCancel.Click;
    end;
end;

function ReadCsvCurrent(const FileName: string; Nominal: Double): Double;
var
  Lines, Parts: TStringList;
  X0, X1, Y0, Y1: Double;
begin
  Lines := TStringList.Create;
  Parts := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    Check(Lines.Count >= 2, 'Actual current CSV needs two points');
    Parts.StrictDelimiter := True; Parts.Delimiter := ',';
    Parts.DelimitedText := Lines[0];
    X0 := ReadNumber(Parts[0]); Y0 := ReadNumber(Parts[1]);
    Parts.DelimitedText := Lines[1];
    X1 := ReadNumber(Parts[0]); Y1 := ReadNumber(Parts[1]);
    Check(not SameValue(X0, X1), 'Actual current CSV has duplicate X');
    Result := Y0 + (Nominal-X0)*(Y1-Y0)/(X1-X0);
  finally Parts.Free; Lines.Free; end;
end;

procedure TestActualFixture(const Root, FixtureDir: string);
const
  Names: array[0..3] of string = ('config-3E1-minimal.json', 'StrainGH-exact.json',
    'home-current01.csv', 'home-range1-01.csv');
var
  Original: array[0..3] of RawByteString;
  R: TRecorderTagRegistry;
  Binding: TSourceBinding;
  Source: IRecorderDataSource;
  Tag: TRecorderTag;
  Template: TRecorderCalibration;
  Config: TRecorderStrainConfig;
  Selected: TList;
  F: TTagSettingsDialog;
  Script: TEditorScript;
  Host, CalibrationDir, TempConfig, TempSdb, ErrorText, Key, SavedModule,
    SavedPipeline, SavedUnit: string;
  Port: Word;
  Code: LongWord;
  ExpectedCurrent, SavedK: Double;
  SavedAh, SavedChannel, SavedAuto: Boolean;
  SavedSdb: RawByteString;
  I: Integer;
begin
  for I := 0 to High(Names) do
    Original[I] := FileBytes(IncludeTrailingPathDelimiter(FixtureDir) + Names[I]);
  Check(RecorderSdbCreateFolder('', '3252', Key, ErrorText), ErrorText);
  TempSdb := RecorderSdbScaleJsonPath('3252\StrainГХ');
  Check(CopyFile(IncludeTrailingPathDelimiter(FixtureDir) + Names[1], TempSdb,
    [cffOverwriteFile]), 'Copy actual SDB JSON into isolated root');
  TempConfig := Root + PathDelim + 'actual-minimal.json';
  Check(CopyFile(IncludeTrailingPathDelimiter(FixtureDir) + Names[0], TempConfig,
    [cffOverwriteFile]), 'Copy actual project into isolated root');
  CalibrationDir := IncludeTrailingPathDelimiter(RecorderMeraCalibrRootDir) +
    'hardware' + PathDelim + 'MIC-185' + PathDelim + 'sn0168' + PathDelim;
  Check(ForceDirectoriesUTF8(CalibrationDir + 'current'), 'Create isolated current-GX directory');
  Check(ForceDirectoriesUTF8(CalibrationDir + 'range1'), 'Create isolated ADC-GX directory');
  Check(CopyFile(IncludeTrailingPathDelimiter(FixtureDir) + Names[2],
    CalibrationDir + 'current' + PathDelim + '01.csv', [cffOverwriteFile]), 'Copy actual current GX');
  Check(CopyFile(IncludeTrailingPathDelimiter(FixtureDir) + Names[3],
    CalibrationDir + 'range1' + PathDelim + '01.csv', [cffOverwriteFile]), 'Copy actual ADC GX');
  R := TRecorderTagRegistry.Create;
  Binding := TSourceBinding.Create;
  Selected := TList.Create;
  Config := TRecorderStrainConfig.Create;
  F := nil; Script := nil;
  try
    LoadRecorderProjectConfig(TempConfig, R);
    Tag := R.FindByName('3Е1');
    Check((Tag <> nil) and (Tag.Address = '156-01'), 'Actual 3Е1/156-01 was not loaded');
    Check(Tag.HardwareCalibrationName = 'MIC185 sn0168 range1 ch01', 'Actual ADC identity differs');
    Check(Tag.CalibrationNames.Count = 1, 'Actual tag pipeline differs');
    Template := R.FindCalibrationByName(Tag.CalibrationNames[0]);
    Check((Template <> nil) and (Template.Kind = rckStrain), 'Actual shared strain template not loaded');
    Check(ExpandFileName(Template.SourceFileName) = ExpandFileName(TempSdb),
      'Linked SDB must resolve to owned root, not private/original file');
    Config.Load(Template.ModuleData);
    Check((Config.InputUnit = rsiMilliVolt) and
      (Config.ExcitationKind = rsekCurrent) and (Abs(Config.ExcitationValue - 5) < 1E-9) and
      (Abs(Config.NominalResistanceOhm - 350) < 1E-9) and (Abs(Config.GaugeFactor - 2) < 1E-9),
      'Actual template context differs from reported 5 mA/mV/R350/S2');
    Check(TryParseRecorderMic185SourceId(Tag.SourceId, Host, Port), 'Actual MIC185 source id cannot be parsed');
    Binding.Id := Tag.SourceId;
    Binding.Source := TRecorderMic185DataSource.Create(Tag.SourceId, Host, Port,
      Tag.PollFrequencyHz, 200);
    Check(Supports(Binding.Source, IRecorderDataSource, Source), 'Actual source standard interface unavailable');
    R.ConfigureTagSources(@Binding.Resolve);
    Check(Source.State = dssStopped, 'Offline fixture unexpectedly started acquisition');
    Check(Source.GetUnits(Tag) = 'Ом', 'Actual source is not configured in Ohm');
    Code := RecorderMic185GetSourcePowerMaCode(R, Tag.SourceId);
    Check(Code = 10813, 'Actual programmed excitation code differs');
    ExpectedCurrent := ReadCsvCurrent(IncludeTrailingPathDelimiter(FixtureDir) + Names[2],
      Abs(Mic185PowerCodeToMa(Code)));
    Check((ExpectedCurrent > 4) and (ExpectedCurrent < 4.01), 'Actual current CSV correction differs');
    SavedK := Template.K1; SavedModule := Template.ModuleData;
    SavedSdb := FileBytes(TempSdb);
    Selected.Add(Tag);
    F := TTagSettingsDialog.CreateDialog(nil, R, Selected);
    Script := TEditorScript.Create;
    F.Show; Application.ProcessMessages;
    SavedPipeline := Tag.CalibrationNames.Text; SavedUnit := Tag.UnitName;
    SavedAh := Tag.HardwareCalibrationEnabled; SavedChannel := Tag.ChannelCalibrationEnabled;
    SavedAuto := Tag.AutoUnit;
    Script.PipelineMode := True; Script.OhmInput := True;
    Script.ExpectedCurrent := ExpectedCurrent; Script.Timer.Enabled := True;
    F.fChannelCurveSelectBtn.OnClick(F.fChannelCurveSelectBtn);
    Check((Script.PipelineSeen = 1) and (Script.Seen = 1) and (Script.Failure = ''), Script.Failure);
    Check((Template.K1 = SavedK) and (Template.ModuleData = SavedModule),
      'Actual-config cancel changed shared template');
    Check(FileBytes(TempSdb) = SavedSdb, 'Actual-config cancel wrote isolated SDB');
    Check((Tag.CalibrationNames.Text = SavedPipeline) and (Tag.UnitName = SavedUnit) and
      (Tag.HardwareCalibrationEnabled = SavedAh) and
      (Tag.ChannelCalibrationEnabled = SavedChannel) and (Tag.AutoUnit = SavedAuto),
      'Actual-config cancel changed tag flags/pipeline');
    Check(Source.State = dssStopped, 'Actual-config UI test started hardware');
    for I := 0 to High(Names) do
      Check(FileBytes(IncludeTrailingPathDelimiter(FixtureDir) + Names[I]) = Original[I],
        'Private fixture input file was changed');
    WriteLn('PASS: actual serialized 3Е1/156-01 nested pipeline: Ohm, K1428.571, CSV-corrected current=',
      ExpectedCurrent:0:8, ' mA; cancel preserves tag/template/private inputs; no hardware start');
  finally Script.Free; F.Free; Config.Free; Selected.Free; Source := nil; R.Free; Binding.Free; end;
end;

var
  Root, ExpectedConfig, Key, ErrorText, SavedModule, SavedPipeline,
    SavedName, SavedSourceFile, SavedSdbKey, SavedUnit: string;
  R: TRecorderTagRegistry;
  Binding: TSourceBinding;
  Tags: array[0..1] of TRecorderTag;
  Currents: array[0..1] of Double;
  Selected: TList;
  F: TTagSettingsDialog;
  Script: TEditorScript;
  Template, Curve, Loaded: TRecorderCalibration;
  Config: TRecorderStrainConfig;
  Settings: TMic185ChannelProgramSettings;
  PowerCode: LongWord;
  Nominal, RelativeError, SavedK, ExpectedStoredK: Double;
  SavedFile: RawByteString;
  SavedAuto, SavedAh, SavedChannel: Boolean;
  I, Path, SourceMode: Integer;
begin
  Application.Initialize;
  try
    Check((ParamCount in [1, 2]) and (Copy(ParamStr(1), 1, 5) = '/cfg:'), 'Require exact isolated /cfg [private-fixture-directory]');
    ExpectedConfig := ExpandFileName(Copy(ParamStr(1), 6, MaxInt));
    Check(ExpandFileName(RecorderAppConfigFileName) = ExpectedConfig, 'Config path mismatch');
    Check(Pos(ExpandFileName(GetTempDir(False)), ExpectedConfig) = 1, 'Config must be beneath TEMP');
    Check(not FileExists(ExpectedConfig), 'Fresh config required');
    Root := ExtractFileDir(ExpectedConfig);
    Check(ForceDirectoriesUTF8(Root + PathDelim + 'SDB'), 'Create isolated root');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath)) = Root,
      'MERA path mismatch');
    if ParamCount = 2 then
    begin
      TestActualFixture(Root, ParamStr(2));
      Halt(0);
    end;
    R := TRecorderTagRegistry.Create;
    Binding := TSourceBinding.Create;
    Binding.Id := 'MIC-185: 192.0.2.185:4000';
    Binding.Source := TRecorderMic185DataSource.Create(
      'MIC-185: 192.0.2.185:4000', '192.0.2.185', 4000, 100, 200);
    Config := TRecorderStrainConfig.Create;
    Selected := TList.Create;
    try
      R.ConfigureTagSources(@Binding.Resolve);
      Config.ExcitationKind := rsekCurrent; Config.ExcitationValue := 5;
      Config.InputUnit := rsiMilliVolt; Config.OutputUnit := rsoMicrostrain;
      Config.NominalResistanceOhm := 350; Config.GaugeFactor := 2;
      Template := TRecorderCalibration.Create(rckStrain);
      Check(RecorderStrainBuildCalibration(Config, Template, RelativeError, ErrorText), ErrorText);
      Template.Name := 'Shared five mA UI template';
      Check(RecorderSdbCreateFolder('', '3252', Key, ErrorText), ErrorText);
      Check(RecorderSdbExportCalibration('3252', Template, False, Key, ErrorText), ErrorText);
      Template.SdbKey := Key; Template.SourceFileName := RecorderSdbScaleJsonPath(Key);
      SavedFile := FileBytes(Template.SourceFileName);
      SavedK := Template.K1; SavedModule := Template.ModuleData;
      SavedName := Template.Name; SavedSourceFile := Template.SourceFileName; SavedSdbKey := Template.SdbKey;
      R.Calibrations.Add(Template);
      PowerCode := Mic185PowerMaToCode(4); Nominal := Abs(Mic185PowerCodeToMa(PowerCode));
      Currents[0] := 3.9; Currents[1] := 4.1;
      RecorderMic185SetSourcePowerMaCode(R, 'MIC-185: 192.0.2.185:4000', 100, PowerCode);
      for I := 0 to 1 do
      begin
        Tags[I] := R.AddTag(TRecorderTag.Create(101 + I, 'UI tenzo-' + IntToStr(I), 16));
        Tags[I].SourceId := 'MIC-185: 192.0.2.185:4000';
        Tags[I].Address := Format('185-%.2d', [I + 1]);
        Tags[I].PollFrequencyHz := 100;
        Tags[I].SourceUnitName := 'mV'; Tags[I].SourceHardwareOutputUnitName := 'mV';
        Tags[I].UnitName := 'mV'; Tags[I].AutoUnit := True;
        RecorderMic185ReadChannelMode('', 100, Settings);
        Settings.MeasRangeIndex := 0; Settings.PowerMaCode := PowerCode;
        Settings.Resistance := 350; Settings.TensoSensitivity := 2;
        RecorderMic185SetSourceChannelMode(R, Tags[I].SourceId, Tags[I].Address, 100, Settings);
        RecorderMic185SetSourceChannelUnitName(R, Tags[I].SourceId, Tags[I].Address, 100, 'мВ');
        Curve := TRecorderCalibration.Create(rckScale);
        Curve.Name := Format('MIC185 sn0171 range1 ch%.2d', [I + 1]);
        Curve.UnitIn := 'code'; Curve.UnitOut := 'mV'; Curve.Scale := 0.01;
        R.Calibrations.Add(Curve);
        Tags[I].HardwareCalibrationName := Curve.Name; Tags[I].HardwareCalibrationEnabled := True;
        Curve := TRecorderCalibration.Create(rckScale);
        Curve.Name := Format('MIC185 sn0171 current ch%.2d', [I + 1]);
        Curve.Scale := Currents[I]/Nominal;
        R.Calibrations.Add(Curve);
        Tags[I].CalibrationNames.Add(Template.Name); Tags[I].ChannelCalibrationEnabled := True;
      end;
      for I := 0 to 1 do
      for SourceMode := 0 to 1 do
      for Path := 0 to 1 do
      begin
        if SourceMode = 1 then
        begin
          RecorderMic185SetSourceChannelUnitName(R, Tags[I].SourceId, Tags[I].Address, 100, 'Ом');
          Tags[I].SourceUnitName := 'Ohm'; Tags[I].SourceHardwareOutputUnitName := 'Ohm';
          Tags[I].UnitName := 'Ohm';
        end
        else
        begin
          RecorderMic185SetSourceChannelUnitName(R, Tags[I].SourceId, Tags[I].Address, 100, 'мВ');
          Tags[I].SourceUnitName := 'mV'; Tags[I].SourceHardwareOutputUnitName := 'mV';
          Tags[I].UnitName := 'mV';
        end;
        Selected.Clear; Selected.Add(Tags[I]);
        F := TTagSettingsDialog.CreateDialog(nil, R, Selected);
        Script := TEditorScript.Create;
        try
          F.Show; Application.ProcessMessages;
          SavedUnit := Tags[I].UnitName; SavedAuto := Tags[I].AutoUnit;
          SavedAh := Tags[I].HardwareCalibrationEnabled;
          SavedChannel := Tags[I].ChannelCalibrationEnabled;
          SavedPipeline := Tags[I].CalibrationNames.Text;
          Script.ExpectedCurrent := Currents[I]; Script.Timer.Enabled := True;
          Script.PipelineMode := Path = 1;
          Script.OhmInput := SourceMode = 1;
          if Script.PipelineMode then
          begin
            Check(Assigned(F.fChannelCurveSelectBtn.OnClick), 'Tag settings pipeline action not wired');
            F.fChannelCurveSelectBtn.OnClick(F.fChannelCurveSelectBtn);
            Check(Script.PipelineSeen = 1, 'Pipeline editor path was not opened');
          end
          else
          begin
            Check(Assigned(F.fChannelCurveEdit.OnDblClick), 'Tag settings edit action not wired');
            F.fChannelCurveEdit.OnDblClick(F.fChannelCurveEdit);
          end;
          Check((Script.Seen = 1) and (Script.Failure = ''), Script.Failure);
          Check((Tags[I].UnitName = SavedUnit) and (Tags[I].AutoUnit = SavedAuto) and
            (Tags[I].HardwareCalibrationEnabled = SavedAh) and
            (Tags[I].ChannelCalibrationEnabled = SavedChannel) and
            (Tags[I].CalibrationNames.Text = SavedPipeline), 'Cancel changed tag state');
          Check((Template.K1 = SavedK) and (Template.ModuleData = SavedModule) and
            (Template.Name = SavedName) and (Template.SourceFileName = SavedSourceFile) and
            (Template.SdbKey = SavedSdbKey), 'Cancel changed shared template');
          Check(FileBytes(Template.SourceFileName) = SavedFile, 'Cancel wrote shared SDB JSON');
          WriteLn('PASS: actual TagSettings path=', Path, ' sourceOhm=', Script.OhmInput,
            ' strain editor shows ', Currents[I]:0:1,
            ' mA and derived coefficient; cancel preserves template/SDB/tag flags');
        finally Script.Free; F.Free; end;
      end;

      { Save a user model edit through the same nested pipeline path. Source
        current/input belong only to the view and must not leak into SDB. }
      for I := 0 to 1 do
      begin
        RecorderMic185SetSourceChannelUnitName(R, Tags[I].SourceId, Tags[I].Address, 100, 'Ом');
        Tags[I].SourceUnitName := 'Ohm'; Tags[I].SourceHardwareOutputUnitName := 'Ohm';
        Tags[I].InvalidateCalibrationScale;
        Check(Abs(R.TransformTagSourceOutput(Tags[I], 0.7) - 1000) < 1E-6,
          'Prime shared pre-edit coefficients');
      end;
      Selected.Clear; Selected.Add(Tags[0]);
      F := TTagSettingsDialog.CreateDialog(nil, R, Selected);
      Script := TEditorScript.Create;
      Loaded := TRecorderCalibration.Create(rckStrain);
      try
        F.Show; Application.ProcessMessages;
        Script.ExpectedCurrent := Currents[0];
        Script.PipelineMode := True; Script.OhmInput := True; Script.CommitEdit := True;
        Script.Timer.Enabled := True;
        F.fChannelCurveSelectBtn.OnClick(F.fChannelCurveSelectBtn);
        Check((Script.Seen = 1) and (Script.PipelineSeen = 1) and (Script.Failure = ''), Script.Failure);
        Config.Load(Template.ModuleData);
        Check((Config.ExcitationKind = rsekCurrent) and
          (Abs(Config.ExcitationValue - 5) < 1E-9) and
          (Config.InputUnit = rsiMilliVolt), 'Shared save persisted channel current/input context');
        Check(Abs(Config.GaugeFactor - 2.5) < 1E-9, 'Shared save lost user gauge-factor edit');
        ExpectedStoredK := 1000000.0 / (Config.ExcitationValue *
          Config.NominalResistanceOhm * Config.GaugeFactor);
        Check(Abs(Template.K1 - ExpectedStoredK) < Abs(ExpectedStoredK) * 1E-9,
          'Shared object saved contextual numeric coefficient with template metadata');
        Check(RecorderSdbLoadScaleCalibration(Template.SdbKey, Loaded), 'Reload shared saved SDB');
        Config.Load(Loaded.ModuleData);
        Check((Abs(Config.ExcitationValue - 5) < 1E-9) and
          (Config.InputUnit = rsiMilliVolt) and (Abs(Config.GaugeFactor - 2.5) < 1E-9),
          'SDB file persisted per-channel source context');
        Check(Abs(Loaded.K1 - ExpectedStoredK) < Abs(ExpectedStoredK) * 1E-9,
          'SDB saved contextual coefficient instead of rebuilt shared model');
        for I := 0 to 1 do
          Check(Abs(R.TransformTagSourceOutput(Tags[I], 0.875) - 1000) < 1E-6,
            'Shared pipeline edit did not refresh both tags');
        WriteLn('PASS: nested shared save persists user sensor edit, retains 5 mA/mV template context, refreshes both Ohm channels');
      finally Loaded.Free; Script.Free; F.Free; end;
      WriteLn('Isolated artifacts: ', Root);
    finally Selected.Free; Config.Free; R.Free; Binding.Free; end;
  except
    on E: Exception do begin WriteLn(StdErr, 'FAIL: ', E.Message); Halt(1); end;
  end;
end.
