program PlotTicksTest;
{$mode objfpc}{$H+}
uses SysUtils, Math, u3dPlotTicks;

procedure Check(Condition: Boolean; const MessageText: string);
begin
  if not Condition then raise Exception.Create(MessageText);
end;

procedure CheckRange(Lo, Hi: Double; Pixels: Integer);
var T: TPlotTicks; Step: Double; I, Majors: Integer;
begin
  Check(CalculatePlotTicks(Lo, Hi, Pixels, T, Step), 'valid range rejected');
  Check((Step > 0) and (Length(T) > 0), 'no ticks ' + FloatToStr(Lo));
  Majors := 0;
  for I := 0 to High(T) do begin
    Check((T[I].Value >= Lo) and (T[I].Value <= Hi), 'outside range');
    if I > 0 then Check(T[I].Value > T[I-1].Value, 'unordered ticks');
    if T[I].Major then Inc(Majors);
  end;
  Check(Majors > 0, 'no major ticks');
end;

var T: TPlotTicks; S: Double;
begin
  CheckRange(-1, 1, 640);
  CheckRange(0, 5000, 800);
  CheckRange(1e9, 1e9 + 0.01, 500);
  CheckRange(1e-100, 2e-100, 500);
  Check(not CalculatePlotTicks(1, 1, 100, T, S), 'zero span');
  Check(not CalculatePlotTicks(NaN, 1, 100, T, S), 'NaN');
  Check(not CalculatePlotTicks(0, Infinity, 100, T, S), 'infinity');
  WriteLn('PlotTicksTest PASS');
end.
