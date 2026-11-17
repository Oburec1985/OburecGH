program PlotSectionsSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, u3dPlotData, u3dPlotSections;
var D: T3dPlotData; P: T3dPlotSections;
begin
  Application.Initialize;
  D := T3dPlotData.Create;
  P := T3dPlotSections.Create(nil);
  try
    D.SetData([0,1], [0,1], [1,2,3,4]);
    P.Data := D;
    P.SetPlotCursor(1,1);
    if not P.HasCursor or (P.PlotCursor.Y <> 4) then Halt(1);
    WriteLn('PlotSectionsSmoke OK');
  finally
    P.Free;
    D.Free;
  end;
end.
