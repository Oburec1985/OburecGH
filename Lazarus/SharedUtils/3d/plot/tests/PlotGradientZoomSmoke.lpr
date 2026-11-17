program PlotGradientZoomSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, Math, Graphics, Types, u3dPlotData, u3dPlotSections;
type TTestMap=class(T3dPlotSections)
 function WheelAt(X,Y,Delta:Integer):Boolean;
end;
function TTestMap.WheelAt(X,Y,Delta:Integer):Boolean;
begin Result:=DoMouseWheel([],Delta,ClientToScreen(Point(X,Y))) end;
var F:TForm; D:T3dPlotData; M:TTestMap; Stops:T3dColorStops; V,CMin,CMax:Double; C:TColor;
begin
 Application.Initialize; F:=TForm.Create(nil); D:=T3dPlotData.Create;
 try
  F.SetBounds(50,50,500,500); M:=TTestMap.Create(F); M.Parent:=F; M.SetBounds(0,0,400,400); M.DisplayMode:=psmMap;
  D.SetData([0,1],[0,1],[0,1,0,1]); M.Data:=D;
  SetLength(Stops,2); Stops[0].Value:=0; Stops[0].Color:=clBlue; Stops[1].Value:=1; Stops[1].Color:=clRed; M.SetColorStops(Stops);
  F.Show; Application.ProcessMessages;
  M.SetColorScaleRange(0,2); Application.ProcessMessages;
  if (Abs(M.ColorScaleMin)>1e-9) or (Abs(M.ColorScaleMax-2)>1e-9) then Halt(1);
  C:=M.ColorForValue(0.5); V:=M.ColorStop(1).Value; CMin:=M.ColorScaleMin; CMax:=M.ColorScaleMax;
  if not M.WheelAt(200,359,120) then Halt(2);
  if M.ColorScaleMax-M.ColorScaleMin>=CMax-CMin then Halt(3);
  if (M.ColorStop(1).Value<>V) or (M.ColorForValue(0.5)<>C) then Halt(4);
  M.ResetColorScaleRange;
  if M.ColorScaleManual then Halt(5);
  WriteLn('PlotGradientZoomSmoke OK');
 finally F.Free; D.Free end;
end.
