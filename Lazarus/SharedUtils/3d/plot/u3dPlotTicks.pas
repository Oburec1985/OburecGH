unit u3dPlotTicks;

{$mode objfpc}{$H+}

{ Linear axis ticks independent of rendering and UI. }
interface

type
  TPlotTick = record
    Value: Double;
    Major: Boolean;
  end;
  TPlotTicks = array of TPlotTick;

{ Returns False for non-finite, empty or unrepresentable ranges. MajorStep is
  in data units; ticks are ordered and restricted to [AMin, AMax]. }
function CalculatePlotTicks(AMin, AMax: Double; APixels: Integer;
  out ATicks: TPlotTicks; out AMajorStep: Double): Boolean;

implementation

uses Math;

function CalculatePlotTicks(AMin, AMax: Double; APixels: Integer;
  out ATicks: TPlotTicks; out AMajorStep: Double): Boolean;
var
  Span, Wanted, Scale, Fraction, SmallStep, Magnitude, V: Double;
  MajorCount, N, Limit: Integer;
  FirstIndex, LastIndex, Index: Int64;
begin
  Result := False;
  ATicks := nil;
  AMajorStep := 0;
  if IsNan(AMin) or IsNan(AMax) or IsInfinite(AMin) or
    IsInfinite(AMax) or (AMax <= AMin) then Exit;
  Span := AMax - AMin;
  if IsInfinite(Span) or (Span <= 0) then Exit;
  MajorCount := Max(2, Min(30, APixels div 80));
  Wanted := Span / MajorCount;
  Magnitude := Max(Abs(AMin), Abs(AMax));
  { Avoid both stalled increments and overflowing the integer tick index. }
  Wanted := Max(Wanted, Magnitude * 1e-14);
  if Wanted <= 0 then Exit;
  Scale := Power(10, Floor(Log10(Wanted)));
  if (Scale <= 0) or IsInfinite(Scale) then Exit;
  Fraction := Wanted / Scale;
  if Fraction <= 1 then AMajorStep := Scale
  else if Fraction <= 2 then AMajorStep := 2 * Scale
  else if Fraction <= 5 then AMajorStep := 5 * Scale
  else AMajorStep := 10 * Scale;
  if IsInfinite(AMajorStep) or (AMajorStep <= 0) then Exit;
  SmallStep := AMajorStep / 5;
  if SmallStep <= 0 then Exit;
  { Math.Ceil/Floor return Integer in FPC 3.2.2; tick indices may be much
    larger even when the number of visible ticks is small. }
  V := AMin / SmallStep;
  FirstIndex := Trunc(V);
  if V > FirstIndex then Inc(FirstIndex);
  V := AMax / SmallStep;
  LastIndex := Trunc(V);
  if V < LastIndex then Dec(LastIndex);
  if LastIndex < FirstIndex then begin Result := True; Exit end;
  if LastIndex - FirstIndex > 1000 then Exit;
  Limit := LastIndex - FirstIndex + 1;
  SetLength(ATicks, Limit);
  N := 0;
  for Index := FirstIndex to LastIndex do begin
    V := Index * SmallStep;
    if (V < AMin) or (V > AMax) then Continue;
    if Index = 0 then V := 0;
    ATicks[N].Value := V;
    ATicks[N].Major := (Index mod 5) = 0;
    Inc(N);
  end;
  SetLength(ATicks, N);
  Result := True;
end;

end.
