program PlotMapNavigationSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, Types, Math, u3dPlotData, u3dPlotSections;
type TM=class(T3dPlotSections)
 function Wheel(X,Y,D:Integer):Boolean;
 procedure Pan(X,Y,DX,DY:Integer);
 procedure Box(X,Y,X2,Y2:Integer);
end;
function TM.Wheel(X,Y,D:Integer):Boolean; begin Result:=DoMouseWheel([],D,ClientToScreen(Point(X,Y))) end;
procedure TM.Pan(X,Y,DX,DY:Integer); begin MouseDown(mbRight,[ssRight],X,Y); MouseMove([ssRight],X+DX,Y+DY); MouseUp(mbRight,[],X+DX,Y+DY) end;
procedure TM.Box(X,Y,X2,Y2:Integer); begin MouseDown(mbLeft,[ssLeft,ssCtrl],X,Y); MouseMove([ssLeft,ssCtrl],X2,Y2); MouseUp(mbLeft,[ssCtrl],X2,Y2) end;
var F:TForm; D:T3dPlotData; M:TM; X,Z:TPlotRange; Lo,Hi:Double; IX,IZ:Integer;
begin
 Application.Initialize; F:=TForm.Create(nil); D:=T3dPlotData.Create;
 try
  F.SetBounds(20,20,500,500); M:=TM.Create(F); M.Parent:=F; M.SetBounds(0,0,400,400); M.DisplayMode:=psmMap;
  D.SetData([0,1,2],[0,1,2],[0,1,2,1,2,3,2,3,4]); M.Data:=D; M.SetPlotCursor(1,1); F.Show; Application.ProcessMessages;
  X:=M.MapXView; Z:=M.MapZView; Lo:=M.ColorScaleMin; Hi:=M.ColorScaleMax; IX:=M.PlotCursor.XIndex; IZ:=M.PlotCursor.ZIndex;
  if not M.Wheel(200,180,120) then Halt(1);
  if (M.MapXView.Max-M.MapXView.Min>=X.Max-X.Min) or (M.MapZView.Max-M.MapZView.Min>=Z.Max-Z.Min) then Halt(2);
  X:=M.MapXView; Z:=M.MapZView; M.Pan(200,180,30,20);
  if (Abs(M.MapXView.Min-X.Min)<1e-9) or (Abs(M.MapZView.Min-Z.Min)<1e-9) then Halt(3);
  if (M.ColorScaleMin<>Lo) or (M.ColorScaleMax<>Hi) then Halt(4);
  if (M.PlotCursor.XIndex<>IX) or (M.PlotCursor.ZIndex<>IZ) then Halt(5);
  M.FitSections;
  if (Abs(M.MapXView.Min)>1e-9) or (Abs(M.MapXView.Max-2)>1e-9) then Halt(6);
  M.Box(100,75,300,250);
  if (M.MapXView.Min<=0) or (M.MapXView.Max>=2) or (M.MapZView.Min<=0) or (M.MapZView.Max>=2) then Halt(7);
  X:=M.MapXView; Z:=M.MapZView;
  M.Box(150,150,150,150);
  if (M.MapXView.Min<>X.Min) or (M.MapZView.Max<>Z.Max) then Halt(8);
  M.Pan(200,180,2000,2000);
  if (M.MapXView.Min<0) or (M.MapXView.Max>2) or (M.MapZView.Min<0) or (M.MapZView.Max>2) then Halt(9);
  M.Wheel(200,180,-1200);
  if (M.MapXView.Min<0) or (M.MapXView.Max>2) or (M.MapZView.Min<0) or (M.MapZView.Max>2) then Halt(10);
  WriteLn('PlotMapNavigationSmoke OK');
 finally F.Free; D.Free end;
end.

