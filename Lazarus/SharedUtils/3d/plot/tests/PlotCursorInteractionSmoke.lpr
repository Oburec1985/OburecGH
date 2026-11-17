program PlotCursorInteractionSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, LCLType, Math,
 u3dPlotWidget,u3dPlotSections,u3dPlotData,u3dCoreTypes,u3dScene,u3dInteractionTypes,u3dScreenGeometryMath;
type
 TW=class(T3dPlotWidget)
  procedure Click(X,Y:Integer); procedure Drag(X,Y,TX,TY:Integer);
  procedure Press(K:Word; Shift:TShiftState); procedure Release(K:Word; Shift:TShiftState);
 end;
 TM=class(T3dPlotSections)
  procedure Click(X,Y:Integer); procedure Drag(X,Y,TX,TY:Integer);
 end;
procedure TW.Click(X,Y:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y); MouseUp(mbLeft,[],X,Y) end;
procedure TW.Drag(X,Y,TX,TY:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y); MouseMove([ssLeft],TX,TY); MouseUp(mbLeft,[],TX,TY) end;
procedure TW.Press(K:Word; Shift:TShiftState); begin KeyDown(K,Shift) end;
procedure TW.Release(K:Word; Shift:TShiftState); begin KeyUp(K,Shift) end;
procedure TM.Click(X,Y:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y); MouseUp(mbLeft,[],X,Y) end;
procedure TM.Drag(X,Y,TX,TY:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y); MouseMove([ssLeft],TX,TY); MouseUp(mbLeft,[],TX,TY) end;
var F:TForm; W:TW; M:TM; V:T3dViewport; A,B:T3dPoint; Dep:Single; R:T3dNode;
begin
 try
 Application.Initialize; F:=TForm.Create(nil); W:=TW.Create(F); M:=TM.Create(F);
 try
  F.SetBounds(40,40,1100,500); W.Parent:=F; W.SetBounds(0,0,600,400); M.Parent:=F; M.SetBounds(600,0,400,400); M.DisplayMode:=psmMap;
  W.SetData([0,1,2],[0,1],[1,4,2,3,5,0]); M.Data:=W.Data;
  F.Show; Application.ProcessMessages;
  V.Width:=W.ClientWidth; V.Height:=W.ClientHeight;
  R:=W.Scene.FindNode('Plot row 1');
  if not ProjectWorldToScreen(R.ShapeLines[0].Points[1],W.CurrentOrbitCamera,V,B,Dep) then raise Exception.Create('target projection');
  W.Click(Round(B.X),Round(B.Y));
  if (W.PlotCursor.XIndex<>0) or (W.PlotCursor.ZIndex<>0) then raise Exception.Create('3D click moved cursor');
  if not ProjectWorldToScreen(Vector3d(-2,0,-2),W.CurrentOrbitCamera,V,A,Dep) then raise Exception.Create('cursor projection');
  W.Drag(Round(A.X),Round(A.Y),Round(B.X),Round(B.Y));
  if (W.PlotCursor.XIndex=0) and (W.PlotCursor.ZIndex=0) then raise Exception.Create('3D cursor drag failed');
  W.SetInputMode(imRotate); W.Press(VK_ESCAPE,[]);
  if W.InputMode<>imSelect then raise Exception.Create('Escape failed');
  W.Press(VK_SHIFT,[ssShift]); if W.InputMode<>imPan then raise Exception.Create('Shift pan failed');
  W.Release(VK_SHIFT,[]); if W.InputMode<>imSelect then raise Exception.Create('Shift release failed');
  { Map rectangle x=50..384, y=22..335 for 400x400. The initial cursor is
    at its lower-left intersection. A random click does not move it. }
  M.SetPlotCursor(0,0); M.Click(200,120);
  if (M.PlotCursor.XIndex<>0) or (M.PlotCursor.ZIndex<>0) then raise Exception.Create('map click moved cursor');
  M.Drag(50,334,215,150);
  if (M.PlotCursor.XIndex=0) or (M.PlotCursor.ZIndex=0) then raise Exception.Create('map crosshair drag failed');
  Writeln('PASS 3D/map click protection, cursor drag, Escape and Shift pan');
 finally F.Free end;
 except on E:Exception do begin Writeln(ErrOutput,E.Message); Halt(1) end end;
end.
