program PlotWidgetSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, Graphics, Types, u3dPlotWidget, u3dScene,
  u3dInteractionTypes, u3dScreenGeometryMath, u3dPlotData, Math;
type TTestPlot = class(T3dPlotWidget)
  public
    procedure ClickAt(X,Y: Integer);
    procedure DragBack(X,Y: Integer);
    procedure RightDrag;
    function ConsumePopup:Boolean;
  end;
procedure TTestPlot.ClickAt(X,Y: Integer);
begin
  MouseDown(mbLeft,[ssLeft],X,Y);
  MouseUp(mbLeft,[],X,Y);
end;
procedure TTestPlot.DragBack(X,Y: Integer);
begin
  MouseDown(mbLeft,[ssLeft],X,Y);
  MouseMove([ssLeft],X+25,Y);
  MouseMove([ssLeft],X,Y);
  MouseUp(mbLeft,[],X,Y);
end;
procedure TTestPlot.RightDrag;
begin
  MouseDown(mbRight,[ssRight],200,200);
  MouseMove([ssRight],250,220);
  MouseUp(mbRight,[],250,220);
end;
function TTestPlot.ConsumePopup:Boolean;
begin Result:=False; DoContextPopup(Point(250,220),Result) end;
var W: TTestPlot; F: TForm; I: Integer; N: T3dNode; P: Boolean;
    V: T3dViewport; S: T3dPoint; D: Single; Before,After:T3dOrbitCamera; Extra:T3dPlotData;
begin
  try
  Application.Initialize;
  F:=TForm.Create(nil);
  W:=TTestPlot.Create(F); W.Parent:=F; W.SetBounds(0,0,600,400);
  try
    W.SetData([0,1,2],[0,0],[1,4,2,3,5,0]);
    if (W.ViewZRange.Min<>0) or (W.ViewZRange.Max<>1) or (W.Data.Z[0]<>0) or (W.Data.Z[1]<>0) then Halt(21);
    N:=W.Scene.FindNode('Plot axis 0');
    if (N=nil) or (N.ColorOverride.R<>190) or (N.ColorOverride.G<>40) then Halt(18);
    N:=W.Scene.FindNode('Plot axis 1');
    if (N=nil) or (N.ColorOverride.G<>125) then Halt(19);
    N:=W.Scene.FindNode('Plot axis 2');
    if (N=nil) or (N.ColorOverride.B<>190) then Halt(20);
    W.SetPlotCursorByIndex(1,1);
    W.AddFlag; W.SetPlotCursorByIndex(0,0); W.AddFlag;
    if W.FlagCount<>2 then Halt(9);
    W.ClearFlags;
    if W.FlagCount<>0 then Halt(10);
    W.AddFlag;
    W.LineColor:=clRed;
    N:=W.Scene.FindNode('Plot row 1');
    if (N=nil) or not N.HasColorOverride or (N.ColorOverride.R<>255) or
      (N.ColorOverride.G<>0) or (N.ColorOverride.B<>0) then Halt(11);
    W.SetPlotCursorByIndex(1,1);
    if (W.PlotCursor.ZIndex<>1) or (W.PlotCursor.Y<>5) then Halt(1);
    N:=W.Scene.FindNode('Plot cursor');
    if (N=nil) or (Length(N.ShapeLines)<>20) then Halt(2);
    N:=W.Scene.FindNode('Plot cursor intersections');
    if (N=nil) or (N.ColorOverride.R<>0) or (N.ColorOverride.G<>0) or
       (N.ColorOverride.B<>0) or (Length(N.ShapeLines)<>3) then Halt(25);
    if Abs(N.ShapeLines[0].Points[0].Y-0.4)>0.001 then Halt(26);
    W.SetPlotCursorByIndex(0,0);
    N:=W.Scene.FindNode('Plot cursor intersections');
    if (N=nil) or (Length(N.ShapeLines)<>3) or (Abs(N.ShapeLines[0].Points[0].Y+1.2)>0.001) then Halt(27);
    W.SetPlotCursorByIndex(1,1);
    W.SetAxisMaximums(1.5,3,1);
    if (W.ViewXRange.Max<>1.5) or (W.ViewYRange.Max<>3) or
      (W.ViewZRange.Max<>1) or (W.Data.Values[1,1]<>5) then Halt(12);
    N:=W.Scene.FindNode('Plot row 1');
    for I:=0 to High(N.ShapeLines) do begin
      if (Abs(N.ShapeLines[I].Points[0].X)>2.00001) or
         (Abs(N.ShapeLines[I].Points[0].Y)>2.00001) or
         (Abs(N.ShapeLines[I].Points[1].X)>2.00001) or
         (Abs(N.ShapeLines[I].Points[1].Y)>2.00001) then Halt(13);
    end;
    try W.SetAxisMaximums(0,3,1); Halt(14); except on E:EArgumentException do ; end;
    if W.ViewXRange.Max<>1.5 then Halt(15);
    W.AutoScaleAxes;
    if (W.ViewXRange.Max<>2) or (W.ViewYRange.Max<>5) then Halt(16);
    W.SetAxisMaximums(1.5,3,1);
    W.SetData([10,11],[10,11],[10,11,12,13]);
    if (W.ViewXRange.Min<>10) or (W.ViewXRange.Max<>11) or
       (W.ViewYRange.Max<>13) then Halt(17);
    W.SetData([0,1,2],[0,0],[1,4,2,3,5,0]);
    W.MaxPointsPerLine:=2;
    N:=W.Scene.FindNode('Plot row 1');
    P:=False;
    for I:=0 to High(N.ShapeLines[0].Points) do
      if N.ShapeLines[0].Points[I].Y=2 then P:=True;
    if not P then Halt(3);
    if W.Scene.FindNode('Plot cursor')=nil then Halt(4);
    F.Show; Application.ProcessMessages;
    V.Width:=W.ClientWidth; V.Height:=W.ClientHeight;
    N:=W.Scene.FindNode('Plot row 1');
    if not ProjectWorldToScreen(N.ShapeLines[0].Points[1],W.CurrentOrbitCamera,V,S,D) then Halt(6);
    W.SetPlotCursorByIndex(0,0);
    W.ClickAt(Round(S.X),Round(S.Y));
    if (W.PlotCursor.XIndex<>0) or (W.PlotCursor.ZIndex<>0) then Halt(7);
    W.SetPlotCursorByIndex(0,0);
    W.DragBack(Round(S.X),Round(S.Y));
    if (W.PlotCursor.XIndex<>0) or (W.PlotCursor.ZIndex<>0) then Halt(8);
    W.SetInputMode(imRotate);
    Before:=W.CurrentOrbitCamera;
    W.RightDrag;
    After:=W.CurrentOrbitCamera;
    if (Abs(After.Target.X-Before.Target.X)+Abs(After.Target.Y-Before.Target.Y)+
        Abs(After.Target.Z-Before.Target.Z)<1e-6) then Halt(22);
    if W.InputMode<>imRotate then Halt(23);
    if not W.ConsumePopup then Halt(24);
    Extra:=T3dPlotData.Create;
    try
      Extra.SetData([0,1,2],[0,1],[1,3,1,2,3,2]);
      W.AddAdditionalPlot(Extra);
      W.SetPrimaryPlotVisible(False);
      if not W.Scene.FindNode('Plot row 0').Hidden then Halt(32);
      if not W.Scene.FindNode('Plot cursor intersections').Hidden then Halt(33);
      if W.Scene.FindNode('Additional plot 0').Hidden then Halt(34);
      W.SetPrimaryPlotVisible(True);
      if W.Scene.FindNode('Plot row 0').Hidden then Halt(35);
      N:=W.Scene.FindNode('Additional plot 0');
      if (N=nil) or (Length(N.ShapeLines)=0) then Halt(28);
      W.SetAxisMaximums(1.5,3,1);
      N:=W.Scene.FindNode('Additional plot 0');
      if (N=nil) or (Length(N.ShapeLines)=0) then Halt(29);
      W.AutoScaleAxes;
      if W.Scene.FindNode('Additional plot 0')=nil then Halt(30);
      W.ClearAdditionalPlots;
      if W.Scene.FindNode('Additional plot 0')<>nil then Halt(31);
      Extra.SetData([-5,1,20],[-10,0,10],[0,2,20,0,2,20,0,2,20]);
      W.AddAdditionalPlot(Extra); N:=W.Scene.FindNode('Additional plot 0');
      if (N=nil) or (Length(N.ShapeLines)=0) then Halt(36);
      for I:=0 to High(N.ShapeLines) do begin
        if (Abs(N.ShapeLines[I].Points[0].X)>2.00001) or (Abs(N.ShapeLines[I].Points[0].Y)>2.00001) or
           (Abs(N.ShapeLines[I].Points[0].Z)>2.00001) or (Abs(N.ShapeLines[I].Points[High(N.ShapeLines[I].Points)].X)>2.00001) or
           (Abs(N.ShapeLines[I].Points[High(N.ShapeLines[I].Points)].Y)>2.00001) then Halt(37);
      end;
      W.ClearAdditionalPlots;
    finally Extra.Free end;
    W.ClearPlot;
    if (W.Data.XCount<>0) or (W.FlagCount<>0) then Halt(5);
    WriteLn('PASS plot widget');
  finally F.Free end;
  except on E: Exception do begin WriteLn(ErrOutput,E.ClassName,': ',E.Message); Halt(98) end end;
end.
