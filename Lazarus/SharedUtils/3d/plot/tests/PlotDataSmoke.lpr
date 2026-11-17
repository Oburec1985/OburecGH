program PlotDataSmoke;
{$mode objfpc}{$H+}
uses SysUtils, Math, u3dPlotData;
var P: T3dPlotData; C: TPlotCursor; S: TPlotDoubleArray; Failed: Boolean;
begin
  P := T3dPlotData.Create;
  try
    P.SetData([1, 3, 9], [2, 5], [1, 2, 3, 4, 5, 6]);
    C := P.CursorAt(8, 3.8);
    if (C.XIndex <> 2) or (C.ZIndex <> 1) or (C.Y <> 6) then Halt(1);
    C := P.CursorAt(-100, 100);
    if (C.XIndex <> 0) or (C.ZIndex <> 1) or (C.Y <> 4) then Halt(2);
    S := P.SliceAtX(1);
    if (Length(S) <> 2) or (S[0] <> 2) or (S[1] <> 5) then Halt(3);
    S := P.SliceAtZ(1);
    if (Length(S) <> 3) or (S[0] <> 4) or (S[2] <> 6) then Halt(4);
    if (P.YRange.Min <> 1) or (P.YRange.Max <> 6) then Halt(5);
    Failed := False;
    try P.SetData([1, 1], [0], [1, 2]); except on EArgumentException do Failed := True; end;
    if not Failed or (P.XCount <> 3) or (P.Values[2, 1] <> 6) then Halt(6);
    Failed := False;
    try P.SetData([1], [0], [NaN]); except on EArgumentException do Failed := True; end;
    if not Failed then Halt(7);
    P.SetData([1, 2], [5, 5, 8, 8], [1, 2, 3, 4, 5, 6, 7, 8]);
    C := P.CursorAt(2, 99);
    if (C.ZIndex <> 2) or (C.Y <> 6) then Halt(9);
    C := P.CursorAt(1, 5);
    if (C.ZIndex <> 0) or (C.Y <> 1) then Halt(10);
    P.SetData([1], [5, 5], [1, 2]);
    C := P.CursorAt(1, 5);
    if (C.ZIndex <> 0) or (P.ZRange.Min <> P.ZRange.Max) then Halt(11);
    P.Clear;
    if (P.XCount <> 0) or (P.ZCount <> 0) then Halt(8);
    Writeln('PlotDataSmoke OK');
  finally P.Free end;
end.
