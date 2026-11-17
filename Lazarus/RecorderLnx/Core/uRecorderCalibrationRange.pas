unit uRecorderCalibrationRange;

{$mode objfpc}{$H+}

interface

uses uRecorderTags;

{ Exact image of an input interval for the supported continuous calibration
  kinds. False means that a trustworthy range cannot be calculated. Call this
  sequentially for each stage, including explicit unit conversion stages. }
function RecorderCalibrationRange(ACalibration: TRecorderCalibration;
  AInputMin, AInputMax: Double; out AOutputMin, AOutputMax: Double): Boolean;

type
  TRecorderMeasurementRangeProvider = function(ARegistry: TRecorderTagRegistry;
    ATag: TRecorderTag; out AMin, AMax: Double): Boolean;

procedure RecorderRegisterMeasurementRangeProvider(
  AProvider: TRecorderMeasurementRangeProvider);
function RecorderTryMeasurementRange(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag; out AMin, AMax: Double): Boolean;

implementation

uses Math, SysUtils;

var
  GRangeProviders: array of TRecorderMeasurementRangeProvider;

procedure RecorderRegisterMeasurementRangeProvider(
  AProvider: TRecorderMeasurementRangeProvider);
var I: Integer;
begin
  if not Assigned(AProvider) then Exit;
  for I := 0 to High(GRangeProviders) do
    if Pointer(GRangeProviders[I]) = Pointer(AProvider) then Exit;
  SetLength(GRangeProviders, Length(GRangeProviders) + 1);
  GRangeProviders[High(GRangeProviders)] := AProvider;
end;

function RecorderTryMeasurementRange(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag; out AMin, AMax: Double): Boolean;
var I: Integer;
begin
  AMin := 0; AMax := 0;
  for I := 0 to High(GRangeProviders) do
    if GRangeProviders[I](ARegistry, ATag, AMin, AMax) then Exit(True);
  Result := False;
end;

function Finite(AValue: Double): Boolean;
begin
  Result := not (IsNan(AValue) or IsInfinite(AValue));
end;

function RecorderCalibrationRange(ACalibration: TRecorderCalibration;
  AInputMin, AInputMax: Double; out AOutputMin, AOutputMax: Double): Boolean;
var
  I, lDegree: Integer;
  lPoint, lPrevious: TRecorderCalibrationPoint;
  lVertex, lK1, lK2, lY: Double;

  function IncludeValue(AX: Double): Boolean;
  begin
    lY := ACalibration.Transform(AX);
    Result := Finite(lY);
    if Result then
    begin
      AOutputMin := Min(AOutputMin, lY);
      AOutputMax := Max(AOutputMax, lY);
    end;
  end;

begin
  Result := False;
  AOutputMin := 0;
  AOutputMax := 0;
  if (ACalibration = nil) or not Finite(AInputMin) or
    not Finite(AInputMax) or (AInputMin > AInputMax) then Exit;
  try
    lK1 := 0;
    lK2 := 0;
    case ACalibration.Kind of
      rckScale, rckLinear: ;
      rckStrain:
        begin
          lK1 := ACalibration.K1;
          lK2 := ACalibration.K2;
        end;
      rckPolynomial:
        for I := 0 to ACalibration.PointCount - 1 do
        begin
          lPoint := ACalibration.PointAt(I);
          if (lPoint = nil) or not Finite(lPoint.X) or
            not Finite(lPoint.Y) or (Abs(lPoint.X) > 1000) then Exit;
          lDegree := Max(0, Round(lPoint.X));
          if (lDegree > 2) and (lPoint.Y <> 0) then Exit;
          if lDegree = 1 then lK1 := lK1 + lPoint.Y
          else if lDegree = 2 then lK2 := lK2 + lPoint.Y;
        end;
      rckPiecewiseLinear:
        begin
          lPrevious := nil;
          for I := 0 to ACalibration.PointCount - 1 do
          begin
            lPoint := ACalibration.PointAt(I);
            if (lPoint = nil) or not Finite(lPoint.X) or
              not Finite(lPoint.Y) or ((lPrevious <> nil) and
              (lPoint.X <= lPrevious.X)) then Exit;
            lPrevious := lPoint;
          end;
        end;
    else
      Exit;
    end;
    lY := ACalibration.Transform(AInputMin);
    if not Finite(lY) then Exit;
    AOutputMin := lY;
    AOutputMax := lY;
    if not IncludeValue(AInputMax) then Exit;
    if ACalibration.Kind = rckPiecewiseLinear then
      for I := 0 to ACalibration.PointCount - 1 do
      begin
        lPoint := ACalibration.PointAt(I);
        if (lPoint.X > AInputMin) and (lPoint.X < AInputMax) and
          not IncludeValue(lPoint.X) then Exit;
      end;
    if not Finite(lK1) or not Finite(lK2) then Exit;
    if lK2 <> 0 then
    begin
      lVertex := -lK1 / (2 * lK2);
      if not Finite(lVertex) then Exit;
      if (lVertex > AInputMin) and (lVertex < AInputMax) and
        not IncludeValue(lVertex) then Exit;
    end;
    Result := True;
  except
    on E: Exception do Result := False;
  end;
end;

end.
