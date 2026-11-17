program SourceStrainContextSmoke;
{$mode objfpc}{$H+}
{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Classes, SysUtils, Math, LazFileUtils,
  uRecorderMeraPaths, uRecorderTags, uRecorderDataSources, uRecorderSdbStore,
  uRecorderStrainCalibration, uRecorderMic185DataSource,
  uRecorderMic185Calibration, uMic185MebiusTypes;

procedure Check(C: Boolean; const S: string);
begin if not C then raise Exception.Create(S); end;

procedure Near(A, B: Double; const S: string);
begin
  Check(Abs(A-B) <= Max(1.0, Abs(B)) * 1E-9,
    S + ': got=' + FloatToStr(A) + '; expected=' + FloatToStr(B));
end;

function CurrentCoefficient(I: Double; GaugeFactor: Double = 2;
  Resistance: Double = 350): Double;
begin
  Result := 1000000.0 / (I * Resistance * GaugeFactor);
end;

function FileBytes(const FileName: string): RawByteString;
var S: TFileStream;
begin
  S := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, S.Size);
    if Length(Result) > 0 then S.ReadBuffer(Result[1], Length(Result));
  finally S.Free; end;
end;

type
  TObservedMic185Source = class(TRecorderMic185DataSource)
  public
    RefreshCount: Integer;
    procedure RefreshRuntimeTransforms; override;
  end;
  TSourceBinding = class
  public
    Source: IInterface;
    function Resolve(const ASourceId: string): IInterface;
  end;

procedure TObservedMic185Source.RefreshRuntimeTransforms;
begin
  Inc(RefreshCount);
  inherited RefreshRuntimeTransforms;
end;

function TSourceBinding.Resolve(const ASourceId: string): IInterface;
begin
  if ASourceId = 'MIC-185: 192.0.2.185:4000' then Result := Source
  else Result := nil;
end;

var
  Root, ExpectedConfig, Key, ErrorText, SavedModule, SavedName, SavedKey,
    SavedSourceFile, SdbFile: string;
  R: TRecorderTagRegistry;
  Binding: TSourceBinding;
  Source: IRecorderDataSource;
  ObservedSource: TObservedMic185Source;
  Tags: array[0..1] of TRecorderTag;
  Adc: array[0..1] of TRecorderCalibration;
  Settings: array[0..1] of TMic185ChannelProgramSettings;
  AfterSettings: TMic185ChannelProgramSettings;
  ActualCurrent: array[0..1] of Double;
  Template, Current, Draft, RatioTemplate, Previous, LocaleTemplate: TRecorderCalibration;
  Config, LocaleConfig: TRecorderStrainConfig;
  Plan: TRecorderMic185ValueTransform;
  SavedFile: RawByteString;
  SavedK1, SavedK2, SavedOffset, NominalCurrent, RelativeError, ExpectedK,
    InputMv, ExpectedValue: Double;
  PowerCode: LongWord;
  I, J: Integer;
begin
  try
    Check((ParamCount = 1) and (Copy(ParamStr(1), 1, 5) = '/cfg:'), 'Require exact isolated /cfg');
    ExpectedConfig := ExpandFileName(Copy(ParamStr(1), 6, MaxInt));
    Check(ExpandFileName(RecorderAppConfigFileName) = ExpectedConfig, 'Config path mismatch');
    Check(Pos(ExpandFileName(GetTempDir(False)), ExpectedConfig) = 1, 'Config must be beneath TEMP');
    Check(not FileExists(ExpectedConfig), 'Fresh config required');
    Root := ExtractFileDir(ExpectedConfig);
    Check(ForceDirectoriesUTF8(Root + PathDelim + 'SDB'), 'Create test root');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath)) = Root,
      'MERA path mismatch');
    R := TRecorderTagRegistry.Create;
    Binding := TSourceBinding.Create;
    ObservedSource := TObservedMic185Source.Create(
      'MIC-185: 192.0.2.185:4000', '192.0.2.185', 4000, 100, 200);
    Binding.Source := ObservedSource;
    Check(Supports(Binding.Source, IRecorderDataSource, Source), 'Standard datasource interface unavailable');
    Config := TRecorderStrainConfig.Create;
    LocaleConfig := TRecorderStrainConfig.Create;
    Template := TRecorderCalibration.Create(rckStrain);
    RatioTemplate := nil;
    LocaleTemplate := nil;
    try
      R.ConfigureTagSources(@Binding.Resolve);
      Config.ExcitationKind := rsekCurrent;
      Config.ExcitationValue := 5;
      Config.InputUnit := rsiMilliVolt;
      Config.OutputUnit := rsoMicrostrain;
      Config.NominalResistanceOhm := 350;
      Config.GaugeFactor := 2;
      Check(RecorderStrainBuildCalibration(Config, Template, RelativeError, ErrorText), ErrorText);
      Template.Name := 'Shared five mA tenzo';
      Check(RecorderSdbCreateFolder('', '3252', Key, ErrorText), ErrorText);
      Check(RecorderSdbExportCalibration('3252', Template, False, Key, ErrorText), ErrorText);
      Template.SdbKey := Key;
      Template.SourceFileName := RecorderSdbScaleJsonPath(Key);
      SdbFile := Template.SourceFileName;
      SavedFile := FileBytes(SdbFile);
      SavedK1 := Template.K1; SavedK2 := Template.K2; SavedOffset := Template.Offset;
      SavedModule := Template.ModuleData; SavedName := Template.Name;
      SavedKey := Template.SdbKey; SavedSourceFile := Template.SourceFileName;
      R.Calibrations.Add(Template);
      Near(SavedK1, CurrentCoefficient(5), 'Shared template five mA coefficient');
      PowerCode := Mic185PowerMaToCode(4);
      NominalCurrent := Abs(Mic185PowerCodeToMa(PowerCode));
      ActualCurrent[0] := 3.9; ActualCurrent[1] := 4.1;
      RecorderMic185SetSourcePowerMaCode(R, Source.SourceId, 100, PowerCode);
      for I := 0 to 1 do
      begin
        Tags[I] := R.AddTag(TRecorderTag.Create(101 + I, 'Tenzo-' + IntToStr(I), 16));
        Tags[I].SourceId := Source.SourceId;
        Tags[I].Address := Format('185-%.2d', [I + 1]);
        Tags[I].PollFrequencyHz := 100;
        Tags[I].SourceUnitName := 'mV'; Tags[I].SourceHardwareOutputUnitName := 'mV';
        Tags[I].UnitName := 'mV'; Tags[I].AutoUnit := True;
        RecorderMic185ReadChannelMode('', 100, Settings[I]);
        Settings[I].MeasRangeIndex := 0;
        Settings[I].PowerMaCode := PowerCode;
        Settings[I].Resistance := 350;
        Settings[I].TensoSensitivity := 2;
        RecorderMic185SetSourceChannelMode(R, Source.SourceId, Tags[I].Address, 100, Settings[I]);
        RecorderMic185SetSourceChannelUnitName(R, Source.SourceId, Tags[I].Address, 100, 'мВ');
        Adc[I] := TRecorderCalibration.Create(rckScale);
        Adc[I].Name := Format('MIC185 sn0171 range1 ch%.2d', [I + 1]);
        Adc[I].UnitIn := 'code'; Adc[I].UnitOut := 'mV'; Adc[I].Scale := 0.01;
        R.Calibrations.Add(Adc[I]);
        Tags[I].HardwareCalibrationName := Adc[I].Name;
        Tags[I].HardwareCalibrationEnabled := True;
        Current := TRecorderCalibration.Create(rckLinear);
        Current.Name := Format('MIC185 sn0171 current ch%.2d', [I + 1]);
        Current.UnitIn := 'mA'; Current.UnitOut := 'mA';
        if I = 0 then
        begin Current.Scale := 1; Current.Offset := ActualCurrent[I] - NominalCurrent; end
        else
        begin Current.Scale := ActualCurrent[I] / NominalCurrent; Current.Offset := 0; end;
        R.Calibrations.Add(Current);
        Tags[I].CalibrationNames.Add(Template.Name);
        Tags[I].ChannelCalibrationEnabled := True;
      end;

      for J := 0 to 2 do
      for I := 0 to 1 do
      begin
        ExpectedK := 1E6/(ActualCurrent[I]*350*2);
        Near(RecorderMic185ApplyCachedCurrentCalibration(R, Tags[I], NominalCurrent),
          ActualCurrent[I], 'Per-channel current GX including offset');
        Draft := RecorderPrepareTagCalibration(Tags[I], Template, 'mV');
        try
          Check(Draft <> Template, 'Prepare returned shared calibration');
          Near(Draft.K1, ExpectedK, 'Prepared current-derived coefficient');
          Source.PrepareCalibration(Tags[I], Draft, 'mV');
          Near(Draft.K1, ExpectedK, 'Repeated prepare compounded current correction');
          Check((Draft.Name = SavedName) and (Draft.SdbKey = SavedKey), 'Prepared clone lost identity');
        finally Draft.Free; end;
        InputMv := ActualCurrent[I] * 350 * 2 * 0.001;
        Tags[I].InvalidateCalibrationScale;
        Near(R.TransformTagSourceOutput(Tags[I], InputMv), 1000,
          'Generic prepared channel pipeline');
        Plan := RecorderMic185BuildValueTransform(R, Tags[I], Settings[I], Adc[I], True);
        Near(Plan.PowerMa, ActualCurrent[I], 'MIC185 prepared actual current');
        Near(RecorderMic185ApplyValueTransform(InputMv / Adc[I].Scale, Plan), 1000,
          'MIC185 optimized numeric pipeline');
      end;
      WriteLn('PASS: 4 mA nominal -> channel current GX 3.9/4.1 mA, independent prepared coefficients, repeated generic/MIC185 plans');

      for I := 0 to 1 do
      begin
        RecorderMic185SetSourceChannelUnitName(R, Source.SourceId, Tags[I].Address, 100, 'Ом');
        Tags[I].SourceUnitName := 'Ohm'; Tags[I].SourceHardwareOutputUnitName := 'Ohm';
        Draft := RecorderPrepareTagCalibration(Tags[I], Template, 'Ohm');
        try Near(Draft.K1, CurrentCoefficient(1), 'Ohm input must not divide current again');
        finally Draft.Free; end;
        Tags[I].InvalidateCalibrationScale;
        Near(R.TransformTagSourceOutput(Tags[I], 0.7), 1000, 'Generic Ohm -> strain');
        Plan := RecorderMic185BuildValueTransform(R, Tags[I], Settings[I], Adc[I], True);
        InputMv := ActualCurrent[I] * 0.7;
        Near(RecorderMic185ApplyValueTransform(InputMv / Adc[I].Scale, Plan), 1000,
          'MIC185 Ohm source current correction applied once');
      end;
      WriteLn('PASS: Ohm source already corrected by actual current, no double current factor');

      RecorderMic185SetSourceChannelUnitName(R, Source.SourceId, Tags[0].Address, 100, 'мВ');
      Tags[0].SourceUnitName := 'V'; Tags[0].SourceHardwareOutputUnitName := 'V';
      Draft := RecorderPrepareTagCalibration(Tags[0], Template, 'V');
      try
        Check(Draft.UnitIn = Template.UnitIn, 'Voltage prefix changed strain model input mode');
        Near(Draft.K1, CurrentCoefficient(3.9), 'V boundary keeps mV-model coefficient');
      finally Draft.Free; end;
      Tags[0].InvalidateCalibrationScale;
      Near(R.TransformTagSourceOutput(Tags[0], 0.00273), 1000, 'V -> mV unit conversion before strain');
      WriteLn('PASS: V source boundary converts to original mV strain model without changing model kind');

      Config.InputUnit := rsiRatio;
      RatioTemplate := TRecorderCalibration.Create(rckStrain);
      Check(RecorderStrainBuildCalibration(Config, RatioTemplate, RelativeError, ErrorText), ErrorText);
      Draft := RecorderPrepareTagCalibration(Tags[0], RatioTemplate, 'dU/U');
      try
        Near(Draft.K1, RatioTemplate.K1, 'dU/U input must not acquire another current factor');
        Near(Draft.Transform(0.0005), RatioTemplate.Transform(0.0005), 'dU/U numeric result');
      finally Draft.Free; end;

      Tags[0].SourceUnitName := 'mV'; Tags[0].SourceHardwareOutputUnitName := 'mV';
      Previous := TRecorderCalibration.Create(rckPiecewiseLinear);
      Previous.Name := 'Nonlinear previous step';
      Previous.UnitIn := 'mV'; Previous.UnitOut := 'mV';
      Previous.AddPoint(0, 0); Previous.AddPoint(1, 2); Previous.AddPoint(2, 3);
      R.Calibrations.Add(Previous);
      Tags[0].CalibrationNames.Insert(0, Previous.Name);
      Tags[0].InvalidateCalibrationScale;
      ExpectedValue := 2 * CurrentCoefficient(3.9);
      Near(R.TransformTagSourceOutput(Tags[0], 1), ExpectedValue, 'Derived strain after nonlinear previous step');
      Plan := RecorderMic185BuildValueTransform(R, Tags[0], Settings[0], Adc[0], True);
      Check(not Plan.IsLinear, 'Nonlinear preceding step was flattened');
      Near(RecorderMic185ApplyValueTransform(100, Plan), ExpectedValue,
        'MIC185 nonlinear snapshot uses derived strain coefficients');
      WriteLn('PASS: ratio input independent of current; nonlinear preceding GX keeps prepared strain coefficients');

      Config.InputUnit := rsiMilliVolt;
      Config.GaugeFactor := 2.12;
      Config.Poisson := 0.27;
      Config.NominalResistanceOhm := 120.5;
      LocaleTemplate := TRecorderCalibration.Create(rckStrain);
      Check(RecorderStrainBuildCalibration(Config, LocaleTemplate, RelativeError, ErrorText), ErrorText);
      if DefaultFormatSettings.DecimalSeparator = '.' then
        LocaleTemplate.ModuleData := StringReplace(LocaleTemplate.ModuleData, '.', ',', [rfReplaceAll])
      else
        LocaleTemplate.ModuleData := StringReplace(LocaleTemplate.ModuleData, ',', '.', [rfReplaceAll]);
      Draft := RecorderPrepareTagCalibration(Tags[0], LocaleTemplate, 'mV');
      try
        Near(Draft.K1, CurrentCoefficient(3.9, 2.12, 120.5), 'Cross-locale saved gauge factor/resistance preserved');
        LocaleConfig.Load(Draft.ModuleData);
        Near(LocaleConfig.GaugeFactor, 2.12, 'Cross-locale gauge factor metadata');
        Near(LocaleConfig.Poisson, 0.27, 'Cross-locale Poisson metadata');
        Near(LocaleConfig.NominalResistanceOhm, 120.5, 'Cross-locale resistance metadata');
      finally Draft.Free; end;
      WriteLn('PASS: opposite-locale ModuleData decimal separators preserve custom gauge factor and Poisson');

      Near(Template.K1, SavedK1, 'Shared template K1 mutated');
      Near(Template.K2, SavedK2, 'Shared template K2 mutated');
      Near(Template.Offset, SavedOffset, 'Shared template offset mutated');
      Check((Template.ModuleData = SavedModule) and (Template.Name = SavedName) and
        (Template.SdbKey = SavedKey) and (Template.SourceFileName = SavedSourceFile),
        'Shared template metadata mutated');
      Check(FileBytes(SdbFile) = SavedFile, 'Shared SDB JSON mutated');
      Check(RecorderMic185GetSourcePowerMaCode(R, Source.SourceId) = PowerCode,
        'Preparing a calibration changed programmed excitation');
      for I := 0 to 1 do
      begin
        RecorderMic185GetSourceChannelMode(R, Source.SourceId, Tags[I].Address,
          100, AfterSettings);
        Check(RecorderMic185FormatChannelMode(AfterSettings) =
          RecorderMic185FormatChannelMode(Settings[I]),
          'Preparing a calibration changed physical channel settings');
        Check(Tags[I].HardwareCalibrationEnabled, 'Preparing a calibration changed AH enable flag');
      end;
      Check(not FileExists(ExpectedConfig), 'Test unexpectedly saved application config');
      WriteLn('PASS: shared template object/identity/moduleData and SDB JSON unchanged');

      { Explicit cold edits intentionally change model objects. They must
        invalidate indirect current dependencies and publish once per source. }
      for I := 0 to 1 do
      begin
        RecorderMic185SetSourceChannelUnitName(R, Source.SourceId, Tags[I].Address, 100, 'мВ');
        Tags[I].SourceUnitName := 'mV'; Tags[I].SourceHardwareOutputUnitName := 'mV';
        Tags[I].CalibrationNames.Clear;
        Tags[I].CalibrationNames.Add(Template.Name);
        Tags[I].InvalidateCalibrationScale;
        R.TransformTagSourceOutput(Tags[I], ActualCurrent[I]*350*2*0.001);
      end;
      Current := R.FindCalibrationByName('MIC185 sn0171 current ch01');
      Check(Current <> nil, 'Current GX fixture missing');
      Check(Tags[0].CalibrationNames.IndexOf(Current.Name) < 0,
        'Current GX must be an indirect dependency for this regression');
      Draft := Current.Clone;
      try
        Draft.Kind := rckLinear; Draft.Scale := 1;
        Draft.Offset := 3.8 - NominalCurrent;
        ObservedSource.RefreshCount := 0;
        Check(R.CommitCalibrationEdit(Current, Draft), 'Current GX commit failed');
      finally Draft.Free; end;
      Check(ObservedSource.RefreshCount = 1, 'Current GX commit must refresh shared source exactly once');
      ActualCurrent[0] := 3.8;
      Near(R.TransformTagSourceOutput(Tags[0], ActualCurrent[0]*350*2*0.001), 1000,
        'Indirect current GX edit left generic scales stale');
      Near(R.TransformTagSourceOutput(Tags[1], ActualCurrent[1]*350*2*0.001), 1000,
        'Other channel changed after current GX edit');

      Draft := Template.Clone;
      try
        LocaleConfig.Load(Draft.ModuleData);
        LocaleConfig.GaugeFactor := 2.5;
        Check(RecorderStrainBuildCalibration(LocaleConfig, Draft, RelativeError, ErrorText), ErrorText);
        ObservedSource.RefreshCount := 0;
        Check(R.CommitCalibrationEdit(Template, Draft), 'Shared strain commit failed');
      finally Draft.Free; end;
      Check(ObservedSource.RefreshCount = 1, 'Shared strain edit refreshed once per tag instead of once per source');
      for I := 0 to 1 do
      begin
        Near(R.TransformTagSourceOutput(Tags[I], ActualCurrent[I]*350*2.5*0.001), 1000,
          'Shared strain edit left generic coefficients stale');
        Plan := RecorderMic185BuildValueTransform(R, Tags[I], Settings[I], Adc[I], True);
        Near(RecorderMic185ApplyValueTransform(ActualCurrent[I]*350*2.5*0.001/Adc[I].Scale, Plan),
          1000, 'Rebuilt MIC185 snapshot after shared edit');
      end;
      WriteLn('PASS: indirect current GX and common strain commits rebuild core coefficients and refresh one source once for two tags');

      PowerCode := Mic185PowerMaToCode(5);
      NominalCurrent := Abs(Mic185PowerCodeToMa(PowerCode));
      ObservedSource.RefreshCount := 0;
      RecorderMic185SetSourcePowerMaCode(R, Source.SourceId, 100, PowerCode);
      Check(ObservedSource.RefreshCount = 0, 'Power JSON setter published an intermediate runtime batch');
      for I := 0 to 1 do
      begin
        Current := R.FindCalibrationByName(Format('MIC185 sn0171 current ch%.2d', [I + 1]));
        ActualCurrent[I] := Current.Transform(NominalCurrent);
        { No explicit invalidation before this assertion: the JSON setter
          must make the previously prepared cold coefficients obsolete. }
        Near(R.TransformTagSourceOutput(Tags[I], ActualCurrent[I]*350*2.5*0.001), 1000,
          'Programmed power change did not invalidate core coefficients');
        Source.UpdateScales(Tags[I]);
      end;
      Check(ObservedSource.RefreshCount = 0, 'Stopped per-tag UpdateScales published an intermediate batch');
      Source.RefreshRuntimeTransforms;
      Check(ObservedSource.RefreshCount = 1, 'Final runtime refresh was not issued once');
      for I := 0 to 1 do
      begin
        Settings[I].PowerMaCode := PowerCode;
        Plan := RecorderMic185BuildValueTransform(R, Tags[I], Settings[I], Adc[I], True);
        Near(Plan.PowerMa, ActualCurrent[I], 'Refreshed plan uses stale programmed excitation');
        Near(RecorderMic185ApplyValueTransform(ActualCurrent[I]*350*2.5*0.001/Adc[I].Scale, Plan),
          1000, 'Updated power snapshot coefficients');
      end;
      Check(FileBytes(SdbFile) = SavedFile, 'Cold in-memory edits unexpectedly wrote SDB JSON');
      WriteLn('PASS: power JSON setter invalidates core without mid-batch publication; explicit source rebuild uses new corrected current');
      WriteLn('Isolated artifacts: ', Root);
    finally
      LocaleTemplate.Free; LocaleConfig.Free;
      RatioTemplate.Free; Config.Free; Source := nil; R.Free; Binding.Free;
    end;
  except
    on E: Exception do begin WriteLn(StdErr, 'FAIL: ', E.Message); Halt(1); end;
  end;
end.
