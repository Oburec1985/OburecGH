unit uRecorderMic185MeasurementRange;

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses uRecorderTags;

{ Nominal range of a configured MIC183/185 measurement channel, in the
  resulting tag unit. False means the configuration or calibration cannot
  establish a reliable result. The source's nominal ADC range is +/-32768. }
function RecorderMic185MeasurementRange(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag; out AMin, AMax: Double): Boolean;

implementation

uses SysUtils, Math, uMic185MebiusTypes, uMic185Constants,
  uRecorderMic185DataSource, uRecorderCalibrationRange;

function ValidNumber(AValue: Double): Boolean;
begin
  Result := not (IsNan(AValue) or IsInfinite(AValue));
end;

function RecorderMic185MeasurementRange(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag; out AMin, AMax: Double): Boolean;
var
  I: Integer;
  lSettings: TMic185ChannelProgramSettings;
  lTransform: TRecorderMic185ValueTransform;
  lHardware: TRecorderCalibration;
  lCopy: TRecorderTag;
  lSerial, lVersion: LongWord;
  lMin, lMax, lA, lB, lFactor: Double;
  lUnit: string;

  function ApplyScale(AFactor: Double): Boolean;
  begin
    lA := lMin * AFactor;
    lB := lMax * AFactor;
    Result := ValidNumber(lA) and ValidNumber(lB);
    if Result then
    begin
      lMin := Min(lA, lB);
      lMax := Max(lA, lB);
    end;
  end;

  function ApplyCalibration(ACal: TRecorderCalibration): Boolean;
  begin
    Result := RecorderCalibrationRange(ACal, lMin, lMax, lA, lB);
    if Result then begin lMin := lA; lMax := lB; end;
  end;

  function ApplyPrepared(AK, AB, AK2: Double): Boolean;
  var lLow, lHigh, lVertex, lValue, lEnd: Double;
  begin
    lLow := AB + AK * lMin + AK2 * lMin * lMin;
    lHigh := AB + AK * lMax + AK2 * lMax * lMax;
    Result := ValidNumber(lLow) and ValidNumber(lHigh);
    if not Result then Exit;
    lEnd := lLow;
    lLow := Min(lEnd, lHigh);
    lHigh := Max(lEnd, lHigh);
    if AK2 <> 0 then
    begin
      lVertex := -AK / (2 * AK2);
      if (lVertex > lMin) and (lVertex < lMax) then
      begin
        lValue := AB + AK * lVertex + AK2 * lVertex * lVertex;
        if not ValidNumber(lValue) then Exit(False);
        lLow := Min(lLow, lValue);
        lHigh := Max(lHigh, lValue);
      end;
    end;
    lMin := lLow;
    lMax := lHigh;
  end;

begin
  Result := False;
  AMin := 0;
  AMax := 0;
  if (ARegistry = nil) or (ATag = nil) or
    not SameText(ATag.ModuleType, 'MIC183/185') or
    (RecorderMic185ChannelAddressToIndex(ATag.Address) < 0) then Exit;
  if not RecorderMic185GetSourceChannelMode(ARegistry, ATag.SourceId,
    ATag.Address, ATag.PollFrequencyHz, lSettings) then Exit;
  if lSettings.MeasRangeIndex > CMic185Range05mV then Exit;
  lHardware := nil;
  if ATag.HardwareCalibrationEnabled then
  begin
    lHardware := ARegistry.FindTagHardwareCalibration(ATag);
    if lHardware = nil then Exit;
  end;
  try
    { The runtime planner may normalize units and warnings. Give it a private
      tag and request its cache-only path so a table repaint does no I/O. }
    lCopy := TRecorderTag.Create(ATag.Id, ATag.Name, 1, ATag.IsVirtual);
    try
      lCopy.SourceId := ATag.SourceId;
      lCopy.Address := ATag.Address;
      lCopy.SourceUnitName := ATag.SourceUnitName;
      lCopy.SourceHardwareOutputUnitName := ATag.SourceHardwareOutputUnitName;
      lCopy.HardwareCalibrationName := ATag.HardwareCalibrationName;
      lCopy.HardwareCalibrationEnabled := ATag.HardwareCalibrationEnabled;
      lCopy.ChannelCalibrationEnabled := ATag.ChannelCalibrationEnabled;
      lCopy.CalibrationNames.Assign(ATag.CalibrationNames);
      lCopy.UnitName := ATag.UnitName;
      lCopy.AutoUnit := ATag.AutoUnit;
      lCopy.PollFrequencyHz := ATag.PollFrequencyHz;
      lTransform := RecorderMic185BuildValueTransform(ARegistry, lCopy,
        lSettings, lHardware, True);
      if not SameText(lCopy.UnitName, ATag.UnitName) then Exit;
    finally
      lCopy.Free;
    end;
    if not lTransform.Valid then Exit;
    if ATag.HardwareCalibrationEnabled and
      (lTransform.UnitMode in [mruOhm, mruStrain]) then
    begin
      { The regular runtime planner can load a current calibration from disk.
        Do not guess its value or perform that load while rendering the table. }
      if not RecorderMic185GetKnownIdentity(ARegistry, ATag.SourceId,
        lSerial, lVersion) or (lSerial = 0) then Exit;
      if ARegistry.FindCalibrationByName(Format('MIC185 sn%.4d current ch%.2d',
        [lSerial, RecorderMic185ChannelAddressToIndex(ATag.Address) + 1])) = nil
        then Exit;
    end;
    lMin := -32768.0;
    lMax := 32768.0;
    if lTransform.IsLinear then
    begin
      lA := RecorderMic185ApplyValueTransform(lMin, lTransform);
      lB := RecorderMic185ApplyValueTransform(lMax, lTransform);
      if not ValidNumber(lA) or not ValidNumber(lB) then Exit;
      lMin := Min(lA, lB);
      lMax := Max(lA, lB);
    end
    else
    begin
      lMin := lMin - lTransform.Settings.SoftBalanceFine;
      lMax := lMax - lTransform.Settings.SoftBalanceFine;
      if (lTransform.HardwareCalibration <> nil) and
        not ApplyCalibration(lTransform.HardwareCalibration) then Exit;
      case lTransform.UnitMode of
        mruOhm: lUnit := 'Ом';
        mruStrain: lUnit := 'мкстрн';
      else lUnit := 'мВ'; end;
      lFactor := RecorderMic185ConvertValue(1, lTransform.Settings, lUnit,
        nil, lTransform.PowerMa);
      if not ApplyScale(lFactor) then Exit;
      for I := 0 to High(lTransform.ChannelCalibrations) do
        if lTransform.ChannelCalibrations[I] <> nil then
        begin
          if (I <= High(lTransform.ChannelConversions)) and
            not ApplyScale(lTransform.ChannelConversions[I]) then Exit;
          if (I <= High(lTransform.ChannelPrepared)) and
            lTransform.ChannelPrepared[I] then
          begin
            if not ApplyPrepared(lTransform.ChannelK[I], lTransform.ChannelB[I],
              lTransform.ChannelK2[I]) then Exit;
          end
          else if not ApplyCalibration(lTransform.ChannelCalibrations[I]) then Exit;
        end;
      if not ApplyScale(lTransform.OutputScale) then Exit;
    end;
    AMin := lMin;
    AMax := lMax;
    Result := True;
  except
    on E: Exception do Result := False;
  end;
end;

initialization
  RecorderRegisterMeasurementRangeProvider(@RecorderMic185MeasurementRange);

end.
