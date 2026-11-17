program PlotCtrlOverlaySmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, StdCtrls, LCLType, SysUtils, u3dPlotWidget, u3dInteractionTypes, u3dScene, u3dCoreTypes, Math;
type TTestPlot=class(T3dPlotWidget)
  procedure CtrlDown;
  procedure CtrlUp;
  procedure DragHandle;
end;
procedure TTestPlot.CtrlDown;
var K:Word;
begin K:=VK_CONTROL; KeyDown(K,[ssCtrl]); end;
procedure TTestPlot.CtrlUp;
var K:Word;
begin K:=VK_CONTROL; KeyUp(K,[]); end;
procedure TTestPlot.DragHandle;
begin MouseDown(mbLeft,[ssCtrl,ssLeft],ClientWidth div 2+30,ClientHeight div 2);
 MouseMove([ssCtrl,ssLeft],ClientWidth div 2+60,ClientHeight div 2);
 MouseUp(mbLeft,[ssCtrl],ClientWidth div 2+60,ClientHeight div 2) end;
var F:TForm; W:TTestPlot; B:TButton; N:T3dNode; Before:T3dCamera; M:T3dMatrix; I:Integer;
begin
 Application.Initialize;
 F:=TForm.Create(nil); W:=TTestPlot.Create(F); B:=TButton.Create(F);
 try
  W.Parent:=F; W.SetBounds(0,0,500,350); B.Parent:=F; B.SetBounds(0,360,100,30);
  F.Show; Application.ProcessMessages; W.SetFocus; Application.ProcessMessages;
  if W.InputMode<>imSelect then raise Exception.Create('unexpected initial mode');
  if not W.Focused then raise Exception.Create('3D cannot receive focus');
  if W.CameraOverlayVisible then raise Exception.Create('overlay visible without Ctrl');
  W.SetData([0,1],[0,1],[1,2,3,4]); N:=W.Scene.FindNode('Plot axis 0');
  if N=nil then raise Exception.Create('missing node');
  W.SelectNode(N.Id); M:=N.WorldTransform; Before:=W.Camera;
  W.CtrlDown; if not W.CameraOverlayVisible then raise Exception.Create('overlay missing on Ctrl');
  W.DragHandle;
  if (Abs(W.Camera.Forward.X-Before.Forward.X)+Abs(W.Camera.Forward.Y-Before.Forward.Y)+Abs(W.Camera.Forward.Z-Before.Forward.Z)<1e-5) then raise Exception.Create('camera did not rotate');
  for I:=0 to 15 do if Abs(N.WorldTransform[I]-M[I])>1e-6 then raise Exception.Create('node rotated');
  W.CtrlUp; if W.InputMode<>imSelect then raise Exception.Create('mode not restored');
  if W.CameraOverlayVisible then raise Exception.Create('overlay survives Ctrl release');
  W.CtrlDown; B.SetFocus; Application.ProcessMessages;
  if W.CameraOverlayVisible then raise Exception.Create('overlay survives focus loss');
  WriteLn('PASS Ctrl overlay and focus');
 finally F.Free end;
end.

