program PlotGradientDragSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, Math, Graphics, Menus, LCLType, u3dPlotData, u3dPlotSections;
type TTestMap=class(T3dPlotSections)
 procedure Down(X,Y:Integer); procedure MoveTo(X,Y:Integer); procedure Up(X,Y:Integer);
 procedure AddStop(X,Y:Integer); procedure DeleteStop(X,Y:Integer); procedure RightAdd(X,Y:Integer); procedure PressDelete;
end;
procedure TTestMap.Down(X,Y:Integer); begin MouseDown(mbLeft,[ssLeft],X,Y) end;
procedure TTestMap.MoveTo(X,Y:Integer); begin MouseMove([ssLeft],X,Y) end;
procedure TTestMap.Up(X,Y:Integer); begin MouseUp(mbLeft,[],X,Y) end;
procedure TTestMap.AddStop(X,Y:Integer); begin Down(X,Y); Up(X,Y); DblClick end;
procedure TTestMap.DeleteStop(X,Y:Integer); begin MouseDown(mbLeft,[ssLeft,ssShift],X,Y); MouseUp(mbLeft,[ssShift],X,Y) end;
procedure TTestMap.RightAdd(X,Y:Integer); begin MouseDown(mbRight,[ssRight],X,Y); MouseUp(mbRight,[],X,Y) end;
procedure TTestMap.PressDelete; var K:Word; begin K:=VK_DELETE; KeyDown(K,[]) end;
var F:TForm; D:T3dPlotData; M:TTestMap; X,Y,X2:Integer; V:Double; C:TColor;
begin
 Application.Initialize; F:=TForm.Create(nil); D:=T3dPlotData.Create;
 try
  F.SetBounds(50,50,500,500); M:=TTestMap.Create(F); M.Parent:=F; M.SetBounds(0,0,400,400); M.DisplayMode:=psmMap;
  D.SetData([0,1],[0,1],[0,1,0,1]); M.Data:=D; F.Show; Application.ProcessMessages;
  X:=50+Round((400-16-50)*0.375); Y:=400-65+16; X2:=X+35;
  M.Down(X,Y);
  if M.ColorStopCount<3 then Halt(1);
  V:=M.ColorStop(2).Value; C:=M.ColorForValue(0.4);
  M.MoveTo(X2,Y);
  if M.ColorStop(2).Value<=V then Halt(2);
  if M.ColorForValue(0.4)=C then Halt(3);
  M.Up(X2,Y);
  if M.ColorStop(2).Value<=V then Halt(4);
  M.AddStop(50+Round((400-16-50)*0.55),Y);
  if M.ColorStopCount<>7 then Halt(5);
  M.DeleteStop(50+Round((400-16-50)*0.55),Y);
  if M.ColorStopCount<>6 then Halt(6);
  M.RightAdd(50+Round((400-16-50)*0.55),Y);
  if M.ColorStopCount<>6 then Halt(7);
  TPopupMenu(M.FindComponent('GradientPopup')).Items[0].Click;
  if M.ColorStopCount<>7 then Halt(9);
  M.PressDelete;
  if M.ColorStopCount<>6 then Halt(8);
  WriteLn('PlotGradientDragSmoke OK');
 finally F.Free; D.Free end;
end.


