program PlotColorMapperSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Classes, Graphics, SysUtils, u3dPlotWidget, u3dScene, u3dPlotData;
type TMapper=class
 Flip:Boolean;
 function Color(V:Double):TColor;
end;
function TMapper.Color(V:Double):TColor;
begin if (V<1) xor Flip then Result:=clBlue else Result:=clRed end;
var F:TForm; W:T3dPlotWidget; M:TMapper; N:T3dNode; D:T3dPlotData;
begin
 Application.Initialize; F:=TForm.Create(nil); M:=TMapper.Create;
 try
  W:=T3dPlotWidget.Create(F); W.Parent:=F; W.SetBounds(0,0,400,300);
  W.SetData([0,1],[0,1],[0,2,0,2]); W.ColorMapper:=@M.Color; W.SetColorBreakpoints([1.5,0.5]); W.RefreshPlotColors;
  N:=W.Scene.FindNode('Plot row 1');
  if (N=nil) or (Length(N.ShapeLines)=0) or (Length(N.ShapeLines[0].Colors)<2) then Halt(1);
  if (N.ShapeLines[0].Colors[0].B<>255) or (N.ShapeLines[0].Colors[1].R<>255) then Halt(2);
  if (Length(N.ShapeLines[0].Points)<>2) or (Length(N.ShapeLines[0].RenderPoints)<>4) then Halt(4);
  if (Abs(N.ShapeLines[0].RenderPoints[1].Y+1)>1e-6) or (Abs(N.ShapeLines[0].RenderPoints[2].Y-1)>1e-6) then Halt(5);
  M.Flip:=True; W.RefreshPlotColors; N:=W.Scene.FindNode('Plot row 1');
  if (N.ShapeLines[0].Colors[0].R<>255) or (N.ShapeLines[0].Colors[1].B<>255) then Halt(3);
  W.SetData([0,1],[0,1],[2,0,2,0]);
  N:=W.Scene.FindNode('Plot row 1');
  if (Length(N.ShapeLines[0].Points)<>2) or (Length(N.ShapeLines[0].RenderPoints)<>4) then Halt(6);
  if (Abs(N.ShapeLines[0].RenderPoints[1].Y-1)>1e-6) or (Abs(N.ShapeLines[0].RenderPoints[2].Y+1)>1e-6) then Halt(7);
  D:=T3dPlotData.Create;
  try
    D.SetData([0,1],[0,1],[0,2,0,2]); W.AddAdditionalPlot(D);
    N:=W.Scene.FindNode('Additional plot 0');
    if (N=nil) or (Length(N.ShapeLines)=0) or (Length(N.ShapeLines[0].Points)<>4) then Halt(8);
    if N.ShapeLines[0].Colors[0].R<>255 then Halt(9);
    M.Flip:=False; W.RefreshPlotColors; N:=W.Scene.FindNode('Additional plot 0');
    if (N=nil) or (N.ShapeLines[0].Colors[0].B<>255) then Halt(10);
    W.ClearAdditionalPlots;
  finally D.Free end;
  WriteLn('PlotColorMapperSmoke OK');
 finally F.Free; M.Free end;
end.
