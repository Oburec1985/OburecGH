program PlotSliceChartsSmoke;
{$mode objfpc}{$H+}
uses Interfaces, Forms, Controls, Classes, SysUtils, Types, Math, u3dPlotData,
  u3dPlotSliceCharts, uOglChartPage, uOglChartAxis, uOglChartTrend,
  uOglChartRenderer, uOglChartDrawObj;
type THackChart=class(TPlotSliceChart)
  procedure ClickAt(X,Y:Integer);
  procedure DragAt(X,Y,DX:Integer);
  procedure WheelAt(X,Y:Integer; Delta:Integer);
  procedure PanAt(X,Y,DX,DY:Integer);
  procedure YWheelAt(X,Y:Integer; Delta:Integer);
end;
procedure THackChart.ClickAt(X,Y:Integer);
begin MouseDown(mbLeft,[ssLeft],X,Y); MouseUp(mbLeft,[],X,Y) end;
procedure THackChart.DragAt(X,Y,DX:Integer);
begin MouseDown(mbLeft,[ssLeft],X,Y); MouseMove([ssLeft],X+DX,Y); MouseUp(mbLeft,[],X+DX,Y) end;
procedure THackChart.WheelAt(X,Y:Integer; Delta:Integer);
begin DoMouseWheel([],Delta,Point(X,Y)) end;
procedure THackChart.YWheelAt(X,Y:Integer; Delta:Integer);
begin DoMouseWheel([ssShift],Delta,Point(X,Y)) end;
procedure THackChart.PanAt(X,Y,DX,DY:Integer);
begin MouseDown(mbRight,[ssRight],X,Y); MouseMove([ssRight],X+DX,Y+DY); MouseUp(mbRight,[],X+DX,Y+DY) end;
var F:TForm; D:T3dPlotData; S:T3dPlotSliceCharts; A:array of Double;
  I:Integer; Xs:array of Double; L:cLineSeries; P:TChartPage; Axis:TChartAxis; R:TOpenGLChartRenderer;
  B:TChartPixelRect; OldMin,OtherMin,OldSpan:Double; FoundPeak:Boolean; PX,TargetX:Integer;
begin
  Application.Initialize;
  F:=TForm.Create(nil); D:=T3dPlotData.Create; S:=T3dPlotSliceCharts.Create(F);
  try
    F.SetBounds(100,100,1000,400); S.Parent:=F; S.Align:=alClient;
    SetLength(A,40002); for I:=0 to 40001 do A[I]:=0;
    A[12345]:=99; A[20001+12345]:=77;
    { Every coordinate is distinct; the reduction must retain the isolated peak. }
    SetLength(A,40002);
    { Prepare X separately from the row-major values. }
    SetLength(Xs,20001);
    for I:=0 to 20000 do Xs[I]:=I;
    D.SetData(Xs,[0,1],A); S.Data:=D;
    F.Show; Application.ProcessMessages;
    P:=S.Charts[0].Page; Axis:=TChartAxis(P.Children[0]); L:=cLineSeries(Axis.Children[0]);
    FoundPeak:=False; for I:=0 to L.PointCount-1 do if L.Points[I].Y=99 then FoundPeak:=True;
    if not FoundPeak then raise Exception.Create('Peak lost');
    S.SetPlotCursor(12345,1);
    if (S.PlotCursor.Y<>77) or (S.Charts[1].Page=nil) then raise Exception.Create('Cursor/model');
    R:=TOpenGLChartRenderer(S.Charts[0].GetRenderer); B:=R.GetPageContentRect(P);
    if B.Right<=B.Left then raise Exception.Create('No chart rect');
    TargetX:=Round(B.Left+(B.Right-B.Left)*0.25);
    THackChart(S.Charts[0]).ClickAt(TargetX,Round((B.Top+B.Bottom)/2));
    if S.PlotCursor.XIndex<>12345 then raise Exception.Create('Click moved cursor');
    PX:=Round(R.XValueToPixel(P,nil,S.PlotCursor.X,B.Left,B.Right));
    THackChart(S.Charts[0]).DragAt(PX,B.Top+12,TargetX-PX);
    if Abs(S.PlotCursor.X-5000)>100 then raise Exception.CreateFmt('Cursor drag %.1f',[S.PlotCursor.X]);
    OldSpan:=P.XMaxValue-P.XMinValue; OtherMin:=S.Charts[1].Page.XMinValue;
    THackChart(S.Charts[0]).WheelAt(Round((B.Left+B.Right)/2),Round((B.Top+B.Bottom)/2),120);
    if P.XMaxValue-P.XMinValue>=OldSpan then raise Exception.Create('Wheel zoom');
    OldSpan:=P.XMaxValue-P.XMinValue; OldMin:=Axis.MaxValue-Axis.MinValue;
    THackChart(S.Charts[0]).YWheelAt(Round((B.Left+B.Right)/2),Round((B.Top+B.Bottom)/2),120);
    if (P.XMaxValue-P.XMinValue<>OldSpan) or (Axis.MaxValue-Axis.MinValue>=OldMin) then raise Exception.Create('Y only wheel zoom');
    if S.Charts[1].Page.XMinValue<>OtherMin then raise Exception.Create('Zoom not independent');
    OldMin:=P.XMinValue;
    THackChart(S.Charts[0]).PanAt(Round((B.Left+B.Right)/2),Round((B.Top+B.Bottom)/2),20,0);
    if P.XMinValue=OldMin then raise Exception.Create('Pan');
    P:=S.Charts[1].Page; R:=TOpenGLChartRenderer(S.Charts[1].GetRenderer);
    B:=R.GetPageContentRect(P); OtherMin:=S.Charts[0].Page.XMinValue;
    TargetX:=Round(B.Left+(B.Right-B.Left)*0.1);
    THackChart(S.Charts[1]).ClickAt(TargetX,Round((B.Top+B.Bottom)/2));
    if S.PlotCursor.ZIndex<>1 then raise Exception.Create('Z click moved cursor');
    PX:=Round(R.XValueToPixel(P,nil,S.PlotCursor.Z,B.Left,B.Right));
    THackChart(S.Charts[1]).DragAt(PX,B.Top+12,TargetX-PX);
    if S.PlotCursor.ZIndex<>0 then raise Exception.Create('Z cursor drag');
    OldSpan:=P.XMaxValue-P.XMinValue;
    THackChart(S.Charts[1]).WheelAt(Round((B.Left+B.Right)/2),Round((B.Top+B.Bottom)/2),120);
    if P.XMaxValue-P.XMinValue>=OldSpan then raise Exception.Create('Z wheel zoom');
    if S.Charts[0].Page.XMinValue<>OtherMin then raise Exception.Create('Z zoom not independent');
    OldMin:=P.XMinValue;
    THackChart(S.Charts[1]).PanAt(Round((B.Left+B.Right)/2),Round((B.Top+B.Bottom)/2),20,0);
    if P.XMinValue=OldMin then raise Exception.Create('Z pan');
    S.SetPlotCursor(12345,1); S.Data:=nil; D.Free; D:=nil;
    F.Hide; Application.ProcessMessages;
    WriteLn('PlotSliceChartsSmoke OK');
  finally S.Free; D.Free; F.Free end;
end.
