program PlotSectionsZoomSmoke;
{$mode objfpc}{$H+}
uses Classes, Interfaces, Forms, Controls, Types, Math, u3dPlotData, u3dPlotSections;
type TTestSections=class(T3dPlotSections)
  procedure WheelAt(X,Y:Integer; S:TShiftState);
  procedure Drag(X,Y,X2,Y2:Integer);
end;
procedure TTestSections.WheelAt(X,Y:Integer; S:TShiftState);
begin if not DoMouseWheel(S,120,ClientToScreen(Point(X,Y))) then Halt(10) end;
procedure TTestSections.Drag(X,Y,X2,Y2:Integer);
begin MouseDown(mbRight,[],X,Y); MouseMove([ssRight],X2,Y2); MouseUp(mbRight,[],X2,Y2) end;
var D:T3dPlotData; P:TTestSections; F:TForm; A,B:TPlotRange;
begin
 Application.Initialize; F:=TForm.Create(nil); D:=T3dPlotData.Create;
 try
  F.SetBounds(100,100,500,500); P:=TTestSections.Create(F); P.Parent:=F; P.SetBounds(0,0,400,400);
  D.SetData([0,10],[0,20],[0,10,20,30]); P.Data:=D; F.Show; Application.ProcessMessages;
  A:=P.ZView; B:=P.ZYView; P.WheelAt(100,300,[]);
  if not (P.XView.Max-P.XView.Min<10) or (P.ZView.Min<>A.Min) or (P.ZView.Max<>A.Max) then Halt(1);
  P.WheelAt(100,300,[ssShift]); if not (P.XYView.Max-P.XYView.Min<30) or (P.ZYView.Min<>B.Min) then Halt(2);
  A:=P.XView; P.Drag(100,300,120,310); if (P.XView.Min=A.Min) then Halt(3);
  A:=P.XView; P.WheelAt(300,300,[]); if (P.XView.Min<>A.Min) or not (P.ZView.Max-P.ZView.Min<20) then Halt(4);
  P.FitSections; if (P.XView.Min<>0) or (P.XView.Max<>10) or (P.ZView.Max<>20) or (P.XYView.Max<>30) then Halt(5);
  WriteLn('PlotSectionsZoomSmoke OK');
 finally F.Free; D.Free end;
end.

