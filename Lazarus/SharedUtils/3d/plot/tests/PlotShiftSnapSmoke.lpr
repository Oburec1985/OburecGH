program PlotShiftSnapSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, Math, Graphics, LCLType,
 u3dPlotWidget,u3dCoreTypes,u3dInteractionTypes,u3dScreenGeometryMath;
type TW=class(T3dPlotWidget)
 procedure Hover(X,Y:Integer); procedure Drag(X,Y,TX,TY:Integer); procedure ShiftDrag(X,Y,TX,TY:Integer); procedure ShiftDuring(X,Y,TX,TY:Integer); procedure PanShift;
end;
procedure TW.Hover(X,Y:Integer); begin MouseMove([],X,Y) end;
procedure TW.Drag(X,Y,TX,TY:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y); MouseMove([ssLeft],TX,TY); MouseUp(mbLeft,[],TX,TY) end;
procedure TW.ShiftDrag(X,Y,TX,TY:Integer); var K:Word; begin K:=VK_SHIFT; KeyDown(K,[ssShift]); MouseDown(mbLeft,[ssLeft,ssShift],X,Y); MouseMove([ssLeft,ssShift],TX,TY); MouseUp(mbLeft,[ssShift],TX,TY); K:=VK_SHIFT; KeyUp(K,[]) end;
procedure TW.ShiftDuring(X,Y,TX,TY:Integer);
var K:Word;
begin MouseDown(mbLeft,[ssLeft],X,Y); K:=VK_SHIFT; KeyDown(K,[ssLeft,ssShift]); MouseMove([ssLeft,ssShift],TX,TY); MouseUp(mbLeft,[ssShift],TX,TY); K:=VK_SHIFT; KeyUp(K,[]) end;
procedure TW.PanShift;
var K:Word;
begin K:=VK_SHIFT; KeyDown(K,[ssShift]); MouseDown(mbLeft,[ssLeft,ssShift],5,5); MouseMove([ssLeft,ssShift],45,30); MouseUp(mbLeft,[ssShift],45,30); K:=VK_SHIFT; KeyUp(K,[]) end;
var F:TForm; W:TW; V:T3dViewport; A,B:T3dPoint; D:Single; C0,C1:T3dOrbitCamera;
procedure Project(X,Y,Z:Single; out P:T3dPoint);
begin if not ProjectWorldToScreen(Vector3d(X,Y,Z),W.CurrentOrbitCamera,V,P,D) then raise Exception.Create('Projection failed') end;
begin
 try
 Application.Initialize; F:=TForm.Create(nil); W:=TW.Create(F);
 try
  F.SetBounds(40,40,900,650); W.Parent:=F; W.SetBounds(0,0,800,550);
  W.SetData([0,1,2,3,4],[0,1,2,3,4],[0,4,0,3,0,4,8,4,7,4,0,4,0,3,0,3,7,3,6,3,0,4,0,3,0]); W.SetPlotCursorByIndex(2,2);
  F.Show; Application.ProcessMessages; W.SetInputMode(imSelect); V.Width:=W.ClientWidth; V.Height:=W.ClientHeight;
  Project(0,-1,-1.5,A); Project(-0.6,-1,-1.5,B);
  W.ShiftDrag(Round(A.X),Round(A.Y),Round(B.X),Round(B.Y));
  if (W.PlotCursor.XIndex<>1) or (W.PlotCursor.ZIndex<>2) then raise Exception.CreateFmt('X snap %d/%d',[W.PlotCursor.XIndex,W.PlotCursor.ZIndex]);
  W.SetPlotCursorByIndex(2,2);
  Project(-1.5,-1,0,A); Project(-1.5,-1,-0.6,B);
  W.ShiftDrag(Round(A.X),Round(A.Y),Round(B.X),Round(B.Y));
  if (W.PlotCursor.XIndex<>2) or (W.PlotCursor.ZIndex<>1) then raise Exception.CreateFmt('Z snap %d/%d',[W.PlotCursor.XIndex,W.PlotCursor.ZIndex]);
  W.SetPlotCursorByIndex(2,2);
  Project(0,-1,-1.5,A); Project(-0.6,-1,-1.5,B);
  W.ShiftDuring(Round(A.X),Round(A.Y),Round(B.X),Round(B.Y));
  if W.PlotCursor.XIndex<>1 then raise Exception.Create('Shift pressed during drag');
  C0:=W.CurrentOrbitCamera; W.PanShift; C1:=W.CurrentOrbitCamera;
  if Abs(C0.Target.X-C1.Target.X)+Abs(C0.Target.Y-C1.Target.Y)+Abs(C0.Target.Z-C1.Target.Z)<1e-6 then raise Exception.Create('Shift pan');
  W.SetData([0,1,2,3,4],[0,1,2,3,4],[0,4,4,4,0,0,4,4,4,0,0,4,4,4,0,0,4,4,4,0,0,4,4,4,0]); W.SetPlotCursorByIndex(0,2);
  Project(-2,-1,-1.5,A); Project(0,-1,-1.5,B);
  W.ShiftDrag(Round(A.X),Round(A.Y),Round(B.X),Round(B.Y));
  if W.PlotCursor.XIndex<>2 then raise Exception.CreateFmt('Plateau snap %d',[W.PlotCursor.XIndex]);
  W.SetData([0,1,2,3,4],[0,1,2,3,4],[1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1]); W.SetPlotCursorByIndex(2,2);
  Project(0,-1,-1.5,A); Project(-1,-1,-1.5,B);
  W.ShiftDrag(Round(A.X),Round(A.Y),Round(B.X),Round(B.Y));
  if W.PlotCursor.XIndex<>2 then raise Exception.CreateFmt('Constant snap %d',[W.PlotCursor.XIndex]);
  WriteLn('PASS independent cursor planes');
 finally F.Free end;
 except on E:Exception do begin WriteLn(StdErr,E.Message); Halt(1) end end;
end.
