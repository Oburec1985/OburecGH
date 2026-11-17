program PlotCursorFillSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, SysUtils, Math, u3dPlotWidget, u3dScene;
var F:TForm; W:T3dPlotWidget; N:T3dNode; I,J:Integer; OldY:Single;
begin
 Application.Initialize; F:=TForm.Create(nil);
 try
  W:=T3dPlotWidget.Create(F); W.Parent:=F; W.SetBounds(0,0,500,400);
  W.SetData([0,1,2],[0,1,2],[0,2,0,1,4,1,0,3,0]);
  W.SetPlotCursorByIndex(1,1); N:=W.Scene.FindNode('Plot cursor intersections');
  if (N=nil) or (Length(N.ShapeLines)<>4) then Halt(1);
  OldY:=N.ShapeLines[0].Points[1].Y;
  W.SetPlotCursorByIndex(0,0); N:=W.Scene.FindNode('Plot cursor intersections');
  if (N=nil) or (Length(N.ShapeLines)<>4) or (Abs(N.ShapeLines[0].Points[1].Y-OldY)<0.001) then Halt(2);
  W.SetAxisMaximums(1.5,2.5,1.5); N:=W.Scene.FindNode('Plot cursor intersections');
  if N=nil then Halt(3);
  for I:=0 to High(N.ShapeLines) do for J:=0 to High(N.ShapeLines[I].Points) do
   if (Abs(N.ShapeLines[I].Points[J].X)>2.0001) or (Abs(N.ShapeLines[I].Points[J].Y)>2.0001) or (Abs(N.ShapeLines[I].Points[J].Z)>2.0001) then Halt(4);
  N:=W.Scene.FindNode('Plot cursor fills');
  if (N=nil) or (Length(N.ShapeLines)=0) then Halt(5);
  for I:=0 to High(N.ShapeLines) do begin
   if Length(N.ShapeLines[I].Points)<>2 then Halt(6);
   for J:=0 to 1 do
    if (Abs(N.ShapeLines[I].Points[J].X)>2.0001) or (Abs(N.ShapeLines[I].Points[J].Y)>2.0001) or (Abs(N.ShapeLines[I].Points[J].Z)>2.0001) then Halt(7);
  end;
  W.SetData([0,1,2],[0,1],[0,10,10,0,10,10]); W.SetAxisMaximums(2,2,1);
  W.SetPlotCursorByIndex(0,0); N:=W.Scene.FindNode('Plot cursor fills');
  if (N=nil) or (Length(N.ShapeLines)<2) then Halt(8);
  if Abs(N.ShapeLines[1].Points[0].Y-2)>0.001 then Halt(9);
  if Abs(N.ShapeLines[1].Points[1].Y-2)>0.001 then Halt(10);
  WriteLn('PlotCursorFillSmoke OK');
 finally F.Free end;
end.
