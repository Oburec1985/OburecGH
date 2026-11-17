program PlotPlaneDragSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, Math, Graphics,
 u3dPlotWidget,u3dCoreTypes,u3dInteractionTypes,u3dScreenGeometryMath;
type TW=class(T3dPlotWidget)
 procedure Hover(X,Y:Integer); procedure Drag(X,Y,TX,TY:Integer);
end;
procedure TW.Hover(X,Y:Integer); begin MouseMove([],X,Y) end;
procedure TW.Drag(X,Y,TX,TY:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y); MouseMove([ssLeft],TX,TY); MouseUp(mbLeft,[],TX,TY) end;
var F:TForm; W:TW; V:T3dViewport; A,B:T3dPoint; D:Single;
procedure Project(X,Y,Z:Single; out P:T3dPoint);
begin if not ProjectWorldToScreen(Vector3d(X,Y,Z),W.CurrentOrbitCamera,V,P,D) then raise Exception.Create('Projection failed') end;
begin
 try
 Application.Initialize; F:=TForm.Create(nil); W:=TW.Create(F);
 try
  F.SetBounds(40,40,900,650); W.Parent:=F; W.SetBounds(0,0,800,550);
  W.SetData([0,1,2],[0,1,2],[0,1,2,1,2,3,2,3,4]); W.SetPlotCursorByIndex(1,1);
  F.Show; Application.ProcessMessages; W.SetInputMode(imSelect); V.Width:=W.ClientWidth; V.Height:=W.ClientHeight;
  Project(0,-1,-1.5,A); Project(2,-1,-1.5,B);
  W.Hover(Round(A.X),Round(A.Y)); if W.Cursor<>crSizeWE then raise Exception.CreateFmt('X plane hover cursor=%d point=%d,%d size=%d,%d',[W.Cursor,Round(A.X),Round(A.Y),V.Width,V.Height]);
  W.Drag(Round(A.X),Round(A.Y),Round(B.X),Round(B.Y));
  if (W.PlotCursor.XIndex=1) or (W.PlotCursor.ZIndex<>1) then raise Exception.Create('X plane drag');
  W.SetPlotCursorByIndex(1,1);
  Project(-1.5,-1,0,A); Project(-1.5,-1,2,B);
  W.Hover(Round(A.X),Round(A.Y)); if W.Cursor<>crSizeNS then raise Exception.Create('Z plane hover');
  W.Drag(Round(A.X),Round(A.Y),Round(B.X),Round(B.Y));
  if (W.PlotCursor.ZIndex=1) or (W.PlotCursor.XIndex<>1) then raise Exception.Create('Z plane drag');
  WriteLn('PASS independent cursor planes');
 finally F.Free end;
 except on E:Exception do begin WriteLn(StdErr,E.Message); Halt(1) end end;
end.
