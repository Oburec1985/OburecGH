unit u3dPlotSliceCharts;
{$mode objfpc}{$H+}
{$codepage UTF8}
interface
uses Classes, SysUtils, Math, Controls, Types, OpenGLContext, u3dPlotData,
  uOglChart, uOglChartPage, uOglChartAxis, uOglChartTrend, uOglChartCursor;
type
  TSliceClickEvent = procedure(Sender:TObject; AValue:Double) of object;
  TPlotSliceChart = class(TOglChart)
  private
    FPage: TChartPage;
    FAxis: TChartAxis;
    FDownX,FDownY:Integer;
    FClick:Boolean;
    FInitialRedrawQueued:Boolean;
    FOnSliceClick:TSliceClickEvent;
    procedure InitialRedraw(Data:PtrInt);
  protected
    procedure MouseDown(Button:TMouseButton; Shift:TShiftState; X,Y:Integer); override;
    procedure MouseUp(Button:TMouseButton; Shift:TShiftState; X,Y:Integer); override;
    function DoMouseWheel(Shift:TShiftState; WheelDelta:Integer; MousePos:TPoint):Boolean; override;
  public
    destructor Destroy; override;
    procedure Paint; override;
    property Page:TChartPage read FPage write FPage;
    property Axis:TChartAxis read FAxis write FAxis;
    property OnSliceClick:TSliceClickEvent read FOnSliceClick write FOnSliceClick;
    property OnDblClick;
  end;
  { The matrix is borrowed; detach Data before freeing its owner. Each chart
    owns its model and maintains its own viewport when the cursor moves. }
  T3dPlotSliceCharts = class(TCustomControl)
  private
    FData:T3dPlotData;
    FXCaption,FYCaption,FZCaption:string;
    FPlotCursor:TPlotCursor;
    FHasCursor:Boolean;
    FSoloChart:Integer;
    FOnCursorChanged:TNotifyEvent;
    FCharts:array[0..1] of TPlotSliceChart;
    FPages:array[0..1] of TChartPage;
    FAxes:array[0..1] of TChartAxis;
    FLines:array[0..1] of cLineSeries;
    FCursors:array[0..1] of TChartCursor;
    procedure SetSoloChart(AValue:Integer);
    procedure SetXCaption(const S:string);
    procedure SetYCaption(const S:string);
    procedure SetZCaption(const S:string);
    procedure SetData(AValue:T3dPlotData);
    procedure ClickChart(Sender:TObject; AValue:Double);
    procedure CursorMoved(Sender:TObject; ACursor:TObject);
    procedure RebuildSlice(AIndex:Integer);
    function GetChart(AIndex:Integer):TPlotSliceChart;
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner:TComponent); override;
    procedure DataChanged;
    procedure SetPlotCursor(AXIndex,AZIndex:Integer);
    procedure FitSections;
    property Data:T3dPlotData read FData write SetData;
    property PlotCursor:TPlotCursor read FPlotCursor;
    property HasCursor:Boolean read FHasCursor;
    property SoloChart:Integer read FSoloChart write SetSoloChart;
    property Charts[AIndex:Integer]:TPlotSliceChart read GetChart;
    property OnCursorChanged:TNotifyEvent read FOnCursorChanged write FOnCursorChanged;
  published
    property Align; property Anchors; property Visible; property Font;
    property XCaption:string read FXCaption write SetXCaption;
    property YCaption:string read FYCaption write SetYCaption;
    property ZCaption:string read FZCaption write SetZCaption;
  end;
procedure Register;
implementation
uses Forms, uOglChartRenderer, uOglChartTypes, uOglChartDrawObj;

procedure Register;
begin
  RegisterComponents('SharedUtils',[T3dPlotSliceCharts]);
end;

procedure TPlotSliceChart.InitialRedraw(Data:PtrInt);
begin
  if not (csDestroying in ComponentState) then Redraw;
end;

procedure TPlotSliceChart.Paint;
begin
  inherited Paint;
  { GTK can allocate the GL drawable at its initial size after the first
    layout/paint. Repaint once when the widget-set returns to its event loop. }
  if not FInitialRedrawQueued and HandleAllocated and Visible then begin
    FInitialRedrawQueued:=True;
    Application.QueueAsyncCall(@InitialRedraw,0);
  end;
end;

destructor TPlotSliceChart.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  if HandleAllocated then TOpenGLControl(Self).MakeCurrent;
  inherited Destroy;
end;
procedure TPlotSliceChart.MouseDown(Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
begin
  { TOglChart's own cursor listener starts a drag only when its existing
    cursor line or label is hit; ordinary clicks do not select a new sample. }
  inherited MouseDown(Button,Shift,X,Y);
end;
procedure TPlotSliceChart.MouseUp(Button:TMouseButton; Shift:TShiftState; X,Y:Integer);
begin
  inherited MouseUp(Button,Shift,X,Y);
end;
function TPlotSliceChart.DoMouseWheel(Shift:TShiftState; WheelDelta:Integer; MousePos:TPoint):Boolean;
var P:TPoint; R:TOpenGLChartRenderer; B:TChartPixelRect; A,F,Span:Double;
begin
  Result:=False;
  if (FPage=nil) or (FAxis=nil) or (WheelDelta=0) then Exit;
  { LCL delivers LM_MOUSEWHEEL positions in control coordinates on GTK and Win32. }
  P:=MousePos; R:=TOpenGLChartRenderer(GetRenderer);
  if R=nil then Exit;
  B:=R.GetPageContentRect(FPage);
  if (P.X<B.Left) or (P.X>B.Right) or (P.Y<B.Top) or (P.Y>B.Bottom) or
     (B.Right<=B.Left) or (B.Bottom<=B.Top) then Exit;
  F:=Power(1.2,-WheelDelta/120);
  if ssShift in Shift then begin
    A:=R.PixelToAxisValue(FAxis,P.Y,B.Bottom,B.Top); Span:=FAxis.MaxValue-FAxis.MinValue;
    if (Span<=0) or (Span*F<1e-12*Max(1,Abs(A))) or IsInfinite(Span*F) then Exit;
    FAxis.MinValue:=A+(FAxis.MinValue-A)*F; FAxis.MaxValue:=A+(FAxis.MaxValue-A)*F;
  end else begin
    A:=R.PixelToXValue(FPage,nil,P.X,B.Left,B.Right); Span:=FPage.XMaxValue-FPage.XMinValue;
    if (Span<=0) or (Span*F<1e-12*Max(1,Abs(A))) or IsInfinite(Span*F) then Exit;
    FPage.XMinValue:=A+(FPage.XMinValue-A)*F; FPage.XMaxValue:=A+(FPage.XMaxValue-A)*F;
    FPage.ZoomedX:=True;
  end;
  Redraw; Result:=True;
end;
constructor T3dPlotSliceCharts.Create(AOwner:TComponent);
var I:Integer;
begin
  inherited Create(AOwner);
  FSoloChart:=-1; Width:=800; Height:=250;
  FXCaption:='X'; FYCaption:='Y'; FZCaption:='Z';
  for I:=0 to 1 do begin
    FCharts[I]:=TPlotSliceChart.Create(Self); FCharts[I].Parent:=Self;
    FPages[I]:=TChartPage.Create; FPages[I].SetFloatRect(0,0,1,1);
    FCharts[I].Model.AddChild(FPages[I]); FCharts[I].Page:=FPages[I];
    FAxes[I]:=TChartAxis.Create; FAxes[I].DisplayUnit:=FYCaption;
    FPages[I].AddChild(FAxes[I]); FCharts[I].Axis:=FAxes[I];
    FLines[I]:=cLineSeries.Create; FLines[I].Caption:=FYCaption; FLines[I].Color:=$FF0000FF;
    FLines[I].DrawLine:=True; FLines[I].DrawMarkers:=False;
    FAxes[I].AddChild(FLines[I]);
    FCursors[I]:=GetOrCreatePageCursor(FPages[I]);
    FCursors[I].Visible:=False; FCursors[I].ShowLabel:=True;
    FPages[I].Caption:='Нет данных';
    FCharts[I].OnSliceClick:=@ClickChart;
    FCharts[I].OnCursorChanged:=@CursorMoved;
  end;
  Resize;
end;
function T3dPlotSliceCharts.GetChart(AIndex:Integer):TPlotSliceChart;
begin
  if (AIndex<0) or (AIndex>1) then raise ERangeError.Create('Slice index');
  Result:=FCharts[AIndex];
end;
procedure T3dPlotSliceCharts.Resize;
var W:Integer;
begin
  inherited Resize;
  if (FCharts[0]=nil) or (FCharts[1]=nil) then Exit;
  if FSoloChart>=0 then begin
    FCharts[0].Visible:=FSoloChart=0; FCharts[1].Visible:=FSoloChart=1;
    FCharts[FSoloChart].SetBounds(0,0,ClientWidth,ClientHeight);
    Exit;
  end;
  FCharts[0].Visible:=True; FCharts[1].Visible:=True;
  W:=ClientWidth div 2;
  if FCharts[0]<>nil then FCharts[0].SetBounds(0,0,W,ClientHeight);
  if FCharts[1]<>nil then FCharts[1].SetBounds(W,0,ClientWidth-W,ClientHeight);
end;
procedure T3dPlotSliceCharts.SetSoloChart(AValue:Integer);
begin
  if (AValue < -1) or (AValue > 1) then raise ERangeError.Create('Slice index');
  if FSoloChart=AValue then Exit;
  FSoloChart:=AValue; Resize;
end;
procedure T3dPlotSliceCharts.SetXCaption(const S:string);
begin FXCaption:=S; if FHasCursor then RebuildSlice(0) else begin FPages[0].Caption:=S+' — нет данных'; FCharts[0].Redraw end end;
procedure T3dPlotSliceCharts.SetYCaption(const S:string);
var I:Integer;
begin
  FYCaption:=S;
  for I:=0 to 1 do begin FAxes[I].DisplayUnit:=S; FLines[I].Caption:=S; FCharts[I].Redraw end;
end;
procedure T3dPlotSliceCharts.SetZCaption(const S:string);
begin FZCaption:=S; if FHasCursor then RebuildSlice(1) else begin FPages[1].Caption:=S+' — нет данных'; FCharts[1].Redraw end end;
procedure T3dPlotSliceCharts.SetData(AValue:T3dPlotData);
begin FData:=AValue; DataChanged end;
procedure T3dPlotSliceCharts.DataChanged;
begin
  FHasCursor:=Assigned(FData) and (FData.XCount>0) and (FData.ZCount>0);
  FCursors[0].Visible:=FHasCursor; FCursors[1].Visible:=FHasCursor;
  if FHasCursor then begin
    FPlotCursor:=FData.CursorByIndex(0,0);
    RebuildSlice(0); RebuildSlice(1); FitSections;
    FCursors[0].X1:=FPlotCursor.X; FCursors[1].X1:=FPlotCursor.Z;
  end else begin
    FLines[0].ClearPoints; FLines[1].ClearPoints;
    FPages[0].Caption:=FXCaption+' — нет данных';
    FPages[1].Caption:=FZCaption+' — нет данных';
    FCharts[0].Redraw; FCharts[1].Redraw;
  end;
end;
procedure T3dPlotSliceCharts.RebuildSlice(AIndex:Integer);
var N,B,First,Last,I,MinI,MaxI,P,Buckets:Integer; Points:array of TChartPoint;
  function ValueAt(K:Integer):Double;
  begin if AIndex=0 then Result:=FData.Values[K,FPlotCursor.ZIndex]
        else Result:=FData.Values[FPlotCursor.XIndex,K] end;
  procedure Add(K:Integer);
  begin
    if AIndex=0 then Points[P].X:=FData.X[K] else Points[P].X:=FData.Z[K];
    Points[P].Y:=ValueAt(K); Inc(P);
  end;
begin
  if AIndex=0 then N:=FData.XCount else N:=FData.ZCount;
  Buckets:=Min(N,6000); SetLength(Points,Buckets*2); P:=0;
  for B:=0 to Buckets-1 do begin
    First:=Int64(B)*N div Buckets; Last:=Int64(B+1)*N div Buckets-1;
    MinI:=First; MaxI:=First;
    for I:=First+1 to Last do begin
      if ValueAt(I)<ValueAt(MinI) then MinI:=I;
      if ValueAt(I)>ValueAt(MaxI) then MaxI:=I;
    end;
    if MinI<=MaxI then begin Add(MinI); if MaxI<>MinI then Add(MaxI) end
    else begin Add(MaxI); Add(MinI) end;
  end;
  FLines[AIndex].ReplacePoints(Points,P);
  if AIndex=0 then FPages[0].Caption:=Format('%s; %s = %.5g',[FXCaption,FZCaption,FPlotCursor.Z])
  else FPages[1].Caption:=Format('%s; %s = %.5g',[FZCaption,FXCaption,FPlotCursor.X]);
  FCharts[AIndex].Redraw;
end;
procedure T3dPlotSliceCharts.SetPlotCursor(AXIndex,AZIndex:Integer);
var C:TPlotCursor; XC,ZC:Boolean;
begin
  if not FHasCursor then Exit;
  C:=FData.CursorByIndex(AXIndex,AZIndex);
  XC:=C.XIndex<>FPlotCursor.XIndex; ZC:=C.ZIndex<>FPlotCursor.ZIndex;
  if not (XC or ZC) then Exit;
  FPlotCursor:=C;
  if ZC then RebuildSlice(0);
  if XC then RebuildSlice(1);
  FCursors[0].X1:=C.X; FCursors[1].X1:=C.Z;
  FCharts[0].Redraw; FCharts[1].Redraw;
  if Assigned(FOnCursorChanged) then FOnCursorChanged(Self);
end;
procedure T3dPlotSliceCharts.ClickChart(Sender:TObject; AValue:Double);
var C:TPlotCursor;
begin
  if not FHasCursor then Exit;
  if Sender=FCharts[0] then C:=FData.CursorAt(AValue,FPlotCursor.Z)
  else C:=FData.CursorAt(FPlotCursor.X,AValue);
  SetPlotCursor(C.XIndex,C.ZIndex);
end;
procedure T3dPlotSliceCharts.CursorMoved(Sender:TObject; ACursor:TObject);
begin
  if not (ACursor is TChartCursor) or not FHasCursor then Exit;
  ClickChart(Sender,TChartCursor(ACursor).X1);
  if Sender=FCharts[0] then TChartCursor(ACursor).X1:=FPlotCursor.X
  else if Sender=FCharts[1] then TChartCursor(ACursor).X1:=FPlotCursor.Z;
end;
procedure T3dPlotSliceCharts.FitSections;
var XR,ZR,YR:TPlotRange; I:Integer; D:Double;
  procedure Expand(var R:TPlotRange);
  begin if R.Max<=R.Min then begin D:=Max(1,Abs(R.Min)*0.05); R.Min:=R.Min-D; R.Max:=R.Max+D end end;
begin
  if not FHasCursor then Exit;
  XR:=FData.XRange; ZR:=FData.ZRange; YR:=FData.YRange;
  Expand(XR); Expand(ZR); Expand(YR);
  FPages[0].XMinValue:=XR.Min; FPages[0].XMaxValue:=XR.Max;
  FPages[1].XMinValue:=ZR.Min; FPages[1].XMaxValue:=ZR.Max;
  for I:=0 to 1 do begin
    FAxes[I].MinValue:=YR.Min; FAxes[I].MaxValue:=YR.Max; FCharts[I].Redraw;
  end;
end;
end.
