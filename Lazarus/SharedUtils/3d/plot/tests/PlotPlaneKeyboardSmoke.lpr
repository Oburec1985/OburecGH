program PlotPlaneKeyboardSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, Math, Graphics, LCLType, LMessages, StdCtrls,
 u3dPlotWidget,u3dCoreTypes,u3dInteractionTypes,u3dScreenGeometryMath;
type TW=class(T3dPlotWidget)
 procedure Hover(X,Y:Integer); procedure Drag(X,Y,TX,TY:Integer); procedure Click(X,Y:Integer); procedure Key(K:Word; Shift:TShiftState);
end;
procedure TW.Hover(X,Y:Integer); begin MouseMove([],X,Y) end;
procedure TW.Drag(X,Y,TX,TY:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y); MouseMove([ssLeft],TX,TY); MouseUp(mbLeft,[],TX,TY) end;
procedure TW.Click(X,Y:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y); MouseUp(mbLeft,[],X,Y) end;
procedure TW.Key(K:Word; Shift:TShiftState); begin KeyDown(K,Shift) end;
var F:TForm; W:TW; E:TEdit; V:T3dViewport; A,B:T3dPoint; D:Single;
procedure Project(X,Y,Z:Single; out P:T3dPoint);
begin if not ProjectWorldToScreen(Vector3d(X,Y,Z),W.CurrentOrbitCamera,V,P,D) then raise Exception.Create('Projection failed') end;
begin
 try
 Application.Initialize; F:=TForm.Create(nil); W:=TW.Create(F);
 try
  F.SetBounds(40,40,900,650); W.Parent:=F; W.SetBounds(0,0,800,550);
  W.SetData([0,1,2],[0,1,2],[0,1,2,1,2,3,2,3,4]); W.SetPlotCursorByIndex(1,1);
  E:=TEdit.Create(F); E.Parent:=F; E.SetBounds(0,560,100,24);
  F.Show; Application.ProcessMessages;
  if (W.Perform(LM_GETDLGCODE,0,0) and DLGC_WANTARROWS)=0 then raise Exception.Create('Arrow keys not requested'); W.SetInputMode(imSelect); V.Width:=W.ClientWidth; V.Height:=W.ClientHeight;
  W.Key(VK_RIGHT,[]);
  if (W.PlotCursor.XIndex<>1) or (W.PlotCursor.ZIndex<>1) then raise Exception.Create('unselected moved');
  Project(0,-1,-1.5,A); W.Click(Round(A.X),Round(A.Y));
  W.Key(VK_RIGHT,[]);
  if (W.PlotCursor.XIndex<>2) or (W.PlotCursor.ZIndex<>1) then raise Exception.Create('X right');
  W.Key(VK_RIGHT,[]); if W.PlotCursor.XIndex<>2 then raise Exception.Create('X upper boundary');
  W.Key(VK_LEFT,[]); if W.PlotCursor.XIndex<>1 then raise Exception.Create('X left');
  Project(-1.5,-1,0,A); W.Click(Round(A.X),Round(A.Y)); W.Key(VK_LEFT,[]);
  if (W.PlotCursor.ZIndex<>0) or (W.PlotCursor.XIndex<>1) then raise Exception.Create('Z left');
  W.Key(VK_LEFT,[]); if W.PlotCursor.ZIndex<>0 then raise Exception.Create('Z lower boundary');
  W.Key(VK_RIGHT,[]); if W.PlotCursor.ZIndex<>1 then raise Exception.Create('Z right');
  W.Key(VK_RIGHT,[ssCtrl]); if W.PlotCursor.ZIndex<>1 then raise Exception.Create('Ctrl arrow');
  E.SetFocus; Application.ProcessMessages;
  if W.Focused or not E.Focused then raise Exception.Create('Focus remained on 3D while editing');
  WriteLn('PASS independent cursor planes');
 finally F.Free end;
 except on E:Exception do begin WriteLn(StdErr,E.Message); Halt(1) end end;
end.
