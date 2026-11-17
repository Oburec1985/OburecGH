unit uRecorderMic140MeasurementRange;

{$mode objfpc}{$H+}

interface

uses uRecorderTags;

function RecorderMic140MeasurementRange(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag; out AMin, AMax: Double): Boolean;

implementation

uses SysUtils, Math, uRecorderCalibrationRange, uRecorderUnitManager,
  uRecorderMic140DataSource, uRecorderMic140DeviceConfig,
  uRecorderMic140StreamTypes;

function RecorderMic140MeasurementRange(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag; out AMin, AMax: Double): Boolean;
var
  lSettings: TRecorderMic140ChannelSettings;
  lChannel, I: Integer;
  lMin, lMax, lA, lB, lFactor: Double;
  lUnit: string;
  lCalibration: TRecorderCalibration;

  function Scale(AValue: Double): Boolean;
  begin
    lA := lMin * AValue;
    lB := lMax * AValue;
    Result := not (IsNan(lA) or IsInfinite(lA) or IsNan(lB) or IsInfinite(lB));
    if Result then begin lMin := Min(lA, lB); lMax := Max(lA, lB); end;
  end;

  function ConvertTo(const ATarget: string): Boolean;
  begin
    Result := True;
    if (Trim(ATarget) = '') or SameText(lUnit, ATarget) then Exit;
    lFactor := 1;
    Result := RecorderUnitManager.TryGetConversionFactor(lUnit, ATarget,
      lFactor) and Scale(lFactor);
    if Result then lUnit := ATarget;
  end;

begin
  Result := False;
  AMin := 0; AMax := 0;
  if (ARegistry = nil) or (ATag = nil) or
    not RecorderMic140TryGetChannelSettings(ARegistry, ATag, lChannel,
      lSettings) then Exit;
  { A balanced channel's raw-code limits are not established; CJC can make the
    result dependent on another channel. Do not invent either interval. }
  if (not ATag.HardwareCalibrationEnabled) or
    (lSettings.SoftBalance <> 0) or
    RecorderMic140ChannelUsesTemperature(lSettings) then Exit;
  if ARegistry.FindCalibrationByName(ATag.HardwareCalibrationName) = nil then Exit;
  if not SameText(ATag.SourceHardwareOutputUnitName, 'mV') then Exit;
  case lSettings.RangeIndex of
    0: begin lMin := -20; lMax := 80; end;
    1: begin lMin := -10; lMax := 40; end;
    2: begin lMin := -5; lMax := 20; end;
  else Exit; end;
  lUnit := 'mV';
  try
    if ATag.ChannelCalibrationEnabled then
      for I := 0 to ATag.CalibrationNames.Count - 1 do
      begin
        if not RecorderCalibrationStepEnabled(ATag.CalibrationNames, I) then
          Continue;
        lCalibration := ARegistry.FindCalibrationByName(ATag.CalibrationNames[I]);
        if (lCalibration = nil) or not ConvertTo(lCalibration.UnitIn) or
          not RecorderCalibrationRange(lCalibration, lMin, lMax, lA, lB) then Exit;
        lMin := lA; lMax := lB;
        if Trim(lCalibration.UnitOut) <> '' then lUnit := lCalibration.UnitOut;
      end;
    if not ATag.AutoUnit and not ConvertTo(ATag.UnitName) then Exit;
    AMin := lMin; AMax := lMax;
    Result := True;
  except
    on E: Exception do Result := False;
  end;
end;

initialization
  RecorderRegisterMeasurementRangeProvider(@RecorderMic140MeasurementRange);

end.
