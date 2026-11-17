unit u3dPlotSections;
{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses Classes, SysUtils, Math, Types, Graphics, Controls, Menus, LCLIntf, u3dPlotData;

type
  TGradientPreviewEvent = procedure(Sender:TObject; AValue:Double; AActive:Boolean) of object;
  T3dPlotSectionsMode = (psmAll, psmMap, psmSlices);
  T3dColorStop = record
    Value: Double;
    Color: TColor;
  end;
  T3dColorStops = array of T3dColorStop;

  { Three synchronized projections. Data is borrowed and must outlive the
    control. Call DataChanged after modifying the data object. }
  T3dPlotSections = class(TCustomControl)
  private
    FData: T3dPlotData;
    FColorStops: T3dColorStops;
    FColorDrag, FSelectedColorStop: Integer;
    FColorDragging:Boolean;
    FColorClickX,FColorClickY,FGradientMenuX:Integer;
    FGradientMenu:TPopupMenu;
    FColorScaleMin,FColorScaleMax:Double;
    FColorScaleManual:Boolean;
    FShowColorScaleMaxLabel:Boolean;
    FOnColorScaleChanged:TNotifyEvent;
    FOnGradientPreview:TGradientPreviewEvent;
    FMode: T3dPlotSectionsMode;
    FPlotCursor: TPlotCursor;
    FHasCursor, FDragging, FDragStarted, FDragX, FDragZ: Boolean;
    FDragStartX,FDragStartY:Integer;
    FXView, FZView, FXYView, FZYView, FMapXView, FMapZView: TPlotRange;
    FMapPanMoved, FSuppressMapPopup:Boolean;
    FBoxZoom:Boolean; FBoxStart,FBoxEnd:TPoint;
    FPanSection, FPanX, FPanY: Integer;
    FOnCursorChanged, FOnColorMapChanged: TNotifyEvent;
    FXCaption, FZCaption, FYCaption: string;
    procedure SetData(AValue: T3dPlotData);
    procedure SetMode(AValue: T3dPlotSectionsMode);
    procedure SetXCaption(const AValue: string);
    procedure SetYCaption(const AValue: string);
    procedure SetZCaption(const AValue: string);
    procedure UpdateFromMouse(X, Y: Integer);
    procedure GetPlots(out AMap, AXSlice, AZSlice: TRect);
    procedure ColorMapChanged;
    procedure EndGradientPreview;
    procedure EnsureColorStops;
    function ColorStopAt(X,Y:Integer):Integer;
    procedure ConstrainMapView;
    procedure InsertColorStop(X:Integer);
    procedure GradientInsertClick(Sender:TObject);
  protected
    procedure Paint; override;
    procedure DoExit; override;
    procedure CaptureChanged; override;
    procedure DblClick; override;
    procedure KeyDown(var Key:Word; Shift:TShiftState); override;
    procedure Resize; override;
    procedure DoContextPopup(MousePos:TPoint; var Handled:Boolean); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure DataChanged;
    procedure FitSections;
    { A nonempty palette has at least two strictly increasing finite levels. }
    procedure SetColorStops(const AStops: array of T3dColorStop);
    procedure ResetColorStops;
    procedure SetColorScaleRange(AMin,AMax:Double);
    procedure ResetColorScaleRange;
    property ColorScaleMin:Double read FColorScaleMin;
    property ColorScaleMax:Double read FColorScaleMax;
    property ColorScaleManual:Boolean read FColorScaleManual;
    function ColorStopCount: Integer;
    function ColorStop(AIndex: Integer): T3dColorStop;
    function ColorForValue(AValue: Double): TColor;
    procedure SetMapView(AXMin,AXMax,AZMin,AZMax:Double);
    property MapXView:TPlotRange read FMapXView;
    property MapZView:TPlotRange read FMapZView;
    property XView: TPlotRange read FXView;
    property ZView: TPlotRange read FZView;
    property XYView: TPlotRange read FXYView;
    property ZYView: TPlotRange read FZYView;
    procedure SetPlotCursor(AXIndex, AZIndex: Integer);
    property Data: T3dPlotData read FData write SetData;
    property PlotCursor: TPlotCursor read FPlotCursor;
    property HasCursor: Boolean read FHasCursor;
  published
    property Align; property Anchors; property Visible; property Font; property OnDblClick;
    property DisplayMode: T3dPlotSectionsMode read FMode write SetMode default psmAll;
    property XCaption: string read FXCaption write SetXCaption;
    property YCaption: string read FYCaption write SetYCaption;
    property ZCaption: string read FZCaption write SetZCaption;
    property OnCursorChanged: TNotifyEvent read FOnCursorChanged write FOnCursorChanged;
    property ShowColorScaleMaxLabel:Boolean read FShowColorScaleMaxLabel write FShowColorScaleMaxLabel default True;
    property OnGradientPreview:TGradientPreviewEvent read FOnGradientPreview write FOnGradientPreview;
    property OnColorScaleChanged:TNotifyEvent read FOnColorScaleChanged write FOnColorScaleChanged;
    property OnColorMapChanged: TNotifyEvent read FOnColorMapChanged write FOnColorMapChanged;
  end;

implementation

uses Dialogs, LCLType;

function ClampValue(AValue, AMin, AMax: Double): Double; inline;
begin Result := Max(AMin, Min(AMax, AValue)); end;

function HeatColor(V: Double): TColor;
var R, G, B: Byte;
begin
  V := ClampValue(V, 0, 1);
  R := Round(255 * ClampValue(1.5-Abs(4*V-3), 0, 1));
  G := Round(255 * ClampValue(1.5-Abs(4*V-2), 0, 1));
  B := Round(255 * ClampValue(1.5-Abs(4*V-1), 0, 1));
  Result := RGBToColor(R, G, B);
end;

constructor T3dPlotSections.Create(AOwner: TComponent);
var Item:TMenuItem;
begin
  inherited Create(AOwner);
  Width := 400; Height := 400; FColorDrag:=-1; FSelectedColorStop:=-1; FShowColorScaleMaxLabel:=True; TabStop:=True;
  FXCaption := 'X'; FYCaption := 'Y'; FZCaption := 'Z';
  DoubleBuffered := True;
  FGradientMenu:=TPopupMenu.Create(Self); FGradientMenu.Name:='GradientPopup';
  Item:=TMenuItem.Create(FGradientMenu); Item.Caption:='Добавить флажок';
  Item.OnClick:=@GradientInsertClick; FGradientMenu.Items.Add(Item);
  Hint:='Шкала: перетащите флажок; правая кнопка — меню; Delete — удалить; двойной щелчок — цвет';
  ShowHint:=True;
end;

procedure T3dPlotSections.Resize;
begin
  inherited Resize;
  { GTK may invalidate only the newly exposed region on resize, while the
    map and colour scale have moved within the existing client area. }
  Invalidate;
end;

procedure T3dPlotSections.SetData(AValue: T3dPlotData);
begin
  FData := AValue;
  DataChanged;
end;

procedure T3dPlotSections.SetMode(AValue: T3dPlotSectionsMode);
begin
  if FMode = AValue then Exit;
  FMode := AValue; Invalidate;
end;

procedure T3dPlotSections.SetXCaption(const AValue: string);
begin FXCaption := AValue; Invalidate; end;
procedure T3dPlotSections.SetYCaption(const AValue: string);
begin FYCaption := AValue; Invalidate; end;
procedure T3dPlotSections.SetZCaption(const AValue: string);
begin FZCaption := AValue; Invalidate; end;

procedure T3dPlotSections.SetColorStops(const AStops: array of T3dColorStop);
var I: Integer; NewStops:T3dColorStops;
begin
  if Length(AStops)<2 then raise EArgumentException.Create('A colour map needs at least two levels');
  for I:=0 to High(AStops) do begin
    if IsNan(AStops[I].Value) or IsInfinite(AStops[I].Value) or
      ((I>0) and (AStops[I].Value<=AStops[I-1].Value)) then
      raise EArgumentException.Create('Colour map levels must be finite and increasing');
  end;
  SetLength(NewStops,Length(AStops));
  for I:=0 to High(AStops) do begin
    NewStops[I].Value:=AStops[I].Value;
    NewStops[I].Color:=ColorToRGB(AStops[I].Color);
  end;
  FColorStops:=NewStops; FSelectedColorStop:=-1; ColorMapChanged;
end;

procedure T3dPlotSections.SetColorScaleRange(AMin,AMax:Double);
begin
  if IsNan(AMin) or IsNan(AMax) or IsInfinite(AMin) or IsInfinite(AMax) or (AMax<=AMin) then
    raise EArgumentException.Create('Неверный диапазон цветовой шкалы');
  FColorScaleMin:=AMin; FColorScaleMax:=AMax; FColorScaleManual:=True;
  Invalidate; if Assigned(FOnColorScaleChanged) then FOnColorScaleChanged(Self);
end;

procedure T3dPlotSections.ResetColorScaleRange;
var R:TPlotRange;
begin
  FColorScaleManual:=False;
  if FHasCursor then begin
    R:=FData.YRange;
    if Length(FColorStops)>0 then begin R.Min:=Min(R.Min,FColorStops[0].Value); R.Max:=Max(R.Max,FColorStops[High(FColorStops)].Value) end;
    if R.Max<=R.Min then R.Max:=R.Min+1;
    FColorScaleMin:=R.Min; FColorScaleMax:=R.Max;
  end;
  Invalidate; if Assigned(FOnColorScaleChanged) then FOnColorScaleChanged(Self);
end;

procedure T3dPlotSections.ResetColorStops;
begin FColorStops:=nil; FSelectedColorStop:=-1; ColorMapChanged end;

function T3dPlotSections.ColorStopCount: Integer;
begin Result:=Length(FColorStops) end;

function T3dPlotSections.ColorStop(AIndex: Integer): T3dColorStop;
begin
  if (AIndex<0) or (AIndex>=Length(FColorStops)) then raise ERangeError.Create('Colour map index');
  Result:=FColorStops[AIndex];
end;

function T3dPlotSections.ColorForValue(AValue: Double): TColor;
var I: Integer; T:Double; A,B:LongInt; R,G,Bl:Byte; Range:TPlotRange;
begin
  if Length(FColorStops)=0 then begin
    if (FData=nil) or (FData.XCount=0) then Exit(HeatColor(0));
    Range:=FData.YRange;
    if Range.Max=Range.Min then Exit(HeatColor(0.5));
    Exit(HeatColor((AValue-Range.Min)/(Range.Max-Range.Min)));
  end;
  if AValue<=FColorStops[0].Value then Exit(FColorStops[0].Color);
  if AValue>=FColorStops[High(FColorStops)].Value then Exit(FColorStops[High(FColorStops)].Color);
  I:=1; while (I<High(FColorStops)) and (AValue>FColorStops[I].Value) do Inc(I);
  T:=(AValue-FColorStops[I-1].Value)/(FColorStops[I].Value-FColorStops[I-1].Value);
  A:=ColorToRGB(FColorStops[I-1].Color); B:=ColorToRGB(FColorStops[I].Color);
  R:=Round((A and $FF)+((B and $FF)-(A and $FF))*T);
  G:=Round(((A shr 8) and $FF)+(((B shr 8) and $FF)-((A shr 8) and $FF))*T);
  Bl:=Round(((A shr 16) and $FF)+(((B shr 16) and $FF)-((A shr 16) and $FF))*T);
  Result:=RGBToColor(R,G,Bl);
end;

procedure T3dPlotSections.EndGradientPreview;
var V:Double;
begin
  if not FColorDragging then Exit;
  V:=0; if (FColorDrag>=0) and (FColorDrag<Length(FColorStops)) then V:=FColorStops[FColorDrag].Value;
  FColorDragging:=False; FColorDrag:=-1;
  if Assigned(FOnGradientPreview) then FOnGradientPreview(Self,V,False);
end;

procedure T3dPlotSections.DoExit;
begin
  EndGradientPreview;
  inherited DoExit;
end;

procedure T3dPlotSections.CaptureChanged;
begin
  inherited CaptureChanged;
  if FColorDragging and not MouseCapture then EndGradientPreview;
end;

procedure T3dPlotSections.ColorMapChanged;
begin
  if not FColorScaleManual then ResetColorScaleRange;
  Invalidate;
  if Assigned(FOnColorMapChanged) then FOnColorMapChanged(Self);
end;

procedure T3dPlotSections.EnsureColorStops;
const T:array[0..5] of Double=(0,0.125,0.375,0.625,0.875,1);
var I:Integer; R:TPlotRange;
begin
  if (Length(FColorStops)>0) or not FHasCursor then Exit;
  R:=FData.YRange; if R.Max<=R.Min then R.Max:=R.Min+1;
  SetLength(FColorStops,Length(T));
  for I:=0 to High(T) do begin
    FColorStops[I].Value:=R.Min+(R.Max-R.Min)*T[I]; FColorStops[I].Color:=HeatColor(T[I]);
  end;
end;

function T3dPlotSections.ColorStopAt(X,Y:Integer):Integer;
var M,SX,SZ:TRect; I,P,Best:Integer;
begin
  Result:=-1; if not FHasCursor or (FMode=psmSlices) then Exit;
  GetPlots(M,SX,SZ);
  if (Y<M.Bottom+10) or (Y>M.Bottom+30) then Exit;
  Best:=9;
  for I:=0 to High(FColorStops) do begin
    P:=M.Left+Round((M.Right-M.Left)*(FColorStops[I].Value-FColorScaleMin)/Max(1e-300,FColorScaleMax-FColorScaleMin));
    if Abs(X-P)<Best then begin Best:=Abs(X-P); Result:=I end;
  end;
end;

procedure T3dPlotSections.InsertColorStop(X:Integer);
var M,SX,SZ:TRect; I,J:Integer; V:Double; C:TColor;
begin
  if Length(FColorStops)>=32 then Exit;
  GetPlots(M,SX,SZ);
  V:=FColorScaleMin+(FColorScaleMax-FColorScaleMin)*EnsureRange((X-M.Left)/Max(1,M.Right-M.Left),0.0,1.0);
  C:=ColorForValue(V); I:=0;
  while (I<Length(FColorStops)) and (FColorStops[I].Value<V) do Inc(I);
  if (I<Length(FColorStops)) and (FColorStops[I].Value=V) then begin FSelectedColorStop:=I; Invalidate; Exit end;
  SetLength(FColorStops,Length(FColorStops)+1);
  for J:=High(FColorStops) downto I+1 do FColorStops[J]:=FColorStops[J-1];
  FColorStops[I].Value:=V; FColorStops[I].Color:=C; FSelectedColorStop:=I;
  ColorMapChanged;
end;

procedure T3dPlotSections.GradientInsertClick(Sender:TObject);
begin
  if not FHasCursor then Exit;
  if CanFocus then SetFocus;
  EnsureColorStops;
  InsertColorStop(FGradientMenuX);
end;

procedure T3dPlotSections.KeyDown(var Key:Word; Shift:TShiftState);
var I:Integer;
begin
  if (Key=VK_ESCAPE) and FColorDragging then begin EndGradientPreview; MouseCapture:=False; Key:=0; Exit end;
  if (Key=VK_DELETE) and (FSelectedColorStop>0) and (FSelectedColorStop<High(FColorStops)) then begin
    for I:=FSelectedColorStop to High(FColorStops)-1 do FColorStops[I]:=FColorStops[I+1];
    SetLength(FColorStops,Length(FColorStops)-1); FSelectedColorStop:=-1;
    ColorMapChanged; Key:=0; Exit;
  end;
  inherited KeyDown(Key,Shift);
end;

procedure T3dPlotSections.DblClick;
var M,SX,SZ:TRect; I,J:Integer; V:Double; D:TColorDialog; C:TColor;
begin
  if FHasCursor and (FMode<>psmSlices) then begin
    GetPlots(M,SX,SZ);
    if (FColorClickY>=M.Bottom+10) and (FColorClickY<=M.Bottom+30) and
       (FColorClickX>=M.Left) and (FColorClickX<=M.Right) then begin
      EnsureColorStops; I:=ColorStopAt(FColorClickX,FColorClickY);
      if I>=0 then begin
        D:=TColorDialog.Create(Self);
        try D.Color:=FColorStops[I].Color; if D.Execute then FColorStops[I].Color:=D.Color;
        finally D.Free end;
      end else begin
        V:=FColorScaleMin+(FColorScaleMax-FColorScaleMin)*(FColorClickX-M.Left)/Max(1,M.Right-M.Left);
        C:=ColorForValue(V); I:=0;
        while (I<Length(FColorStops)) and (FColorStops[I].Value<V) do Inc(I);
        if (I>0) and (I<Length(FColorStops)) and (V>FColorStops[I-1].Value) and (V<FColorStops[I].Value) then begin
          SetLength(FColorStops,Length(FColorStops)+1);
          for J:=High(FColorStops) downto I+1 do FColorStops[J]:=FColorStops[J-1];
          FColorStops[I].Value:=V; FColorStops[I].Color:=C;
        end;
      end;
      ColorMapChanged; Exit;
    end;
  end;
  inherited DblClick;
end;

procedure T3dPlotSections.DataChanged;
begin
  FHasCursor := Assigned(FData) and (FData.XCount > 0) and (FData.ZCount > 0);
  if FHasCursor then
    FPlotCursor := FData.CursorByIndex(Min(FPlotCursor.XIndex, FData.XCount-1),
      Min(FPlotCursor.ZIndex, FData.ZCount-1));
  FitSections;
  if not FColorScaleManual then ResetColorScaleRange;
end;

procedure T3dPlotSections.ConstrainMapView;
  procedure Limit(var R:TPlotRange; const DataRange:TPlotRange);
  var Span,Total:Double;
  begin
    Total:=DataRange.Max-DataRange.Min; if Total<=0 then Exit;
    Span:=R.Max-R.Min;
    if Span>=Total then begin R:=DataRange; Exit end;
    if R.Min<DataRange.Min then begin R.Min:=DataRange.Min; R.Max:=R.Min+Span end;
    if R.Max>DataRange.Max then begin R.Max:=DataRange.Max; R.Min:=R.Max-Span end;
  end;
begin
  if FHasCursor and Assigned(FData) then begin Limit(FMapXView,FData.XRange); Limit(FMapZView,FData.ZRange) end;
end;

procedure T3dPlotSections.SetMapView(AXMin,AXMax,AZMin,AZMax:Double);
begin
  if IsNan(AXMin) or IsNan(AXMax) or IsNan(AZMin) or IsNan(AZMax) or
     IsInfinite(AXMin) or IsInfinite(AXMax) or IsInfinite(AZMin) or IsInfinite(AZMax) or
     (AXMax<=AXMin) or (AZMax<=AZMin) then
    raise EArgumentException.Create('Неверный диапазон карты');
  FMapXView.Min:=AXMin; FMapXView.Max:=AXMax;
  FMapZView.Min:=AZMin; FMapZView.Max:=AZMax; ConstrainMapView; Invalidate;
end;

procedure T3dPlotSections.FitSections;
begin
  if FHasCursor and Assigned(FData) then
  begin
    FXView := FData.XRange; FZView := FData.ZRange;
    FMapXView:=FXView; FMapZView:=FZView;
    if FMapXView.Max<=FMapXView.Min then FMapXView.Max:=FMapXView.Min+Max(1,Abs(FMapXView.Min)*0.05);
    if FMapZView.Max<=FMapZView.Min then FMapZView.Max:=FMapZView.Min+Max(1,Abs(FMapZView.Min)*0.05);
    FXYView := FData.YRange; FZYView := FData.YRange;
  end;
  Invalidate;
end;

procedure T3dPlotSections.SetPlotCursor(AXIndex, AZIndex: Integer);
var C: TPlotCursor; HasChanged: Boolean;
begin
  if not Assigned(FData) then Exit;
  C := FData.CursorByIndex(AXIndex, AZIndex);
  HasChanged := not FHasCursor or (C.XIndex <> FPlotCursor.XIndex) or
    (C.ZIndex <> FPlotCursor.ZIndex);
  FPlotCursor := C; FHasCursor := True;
  if HasChanged then
  begin
    Invalidate;
    if Assigned(FOnCursorChanged) then FOnCursorChanged(Self);
  end;
end;

procedure T3dPlotSections.GetPlots(out AMap, AXSlice, AZSlice: TRect);
var Middle, Split: Integer;
begin
  Middle := Height * 58 div 100;
  Split := Width div 2;
  if FMode = psmMap then begin
    AMap := Rect(50, 22, Max(51, Width-16), Max(23, Height-65));
    AXSlice := Rect(0,0,0,0); AZSlice := Rect(0,0,0,0);
  end else if FMode = psmSlices then begin
    AMap := Rect(0,0,0,0);
    AXSlice := Rect(50, 25, Max(51,Split-12), Max(26,Height-30));
    AZSlice := Rect(Split+45, 25, Max(Split+46,Width-16), Max(26,Height-30));
  end else begin
    AMap := Rect(50, 20, Max(51, Width-16), Max(21, Middle-30));
    AXSlice := Rect(50, Middle+35, Max(51, Split-12), Max(Middle+36, Height-30));
    AZSlice := Rect(Split+45, Middle+35, Max(Split+46, Width-16), Max(Middle+36, Height-30));
  end;
end;

procedure T3dPlotSections.Paint;
var M, SX, SZ: TRect; XR, YR, ZR, CR: TPlotRange;
    IX, IZ, PX, PY, PX2, PY2, I, J, StepsX, StepsY: Integer;
    V, XVal, ZVal: Double; C: TPlotCursor; DCState: Integer;

  function Scale(AValue, AMin, AMax: Double): Double;
  begin
    if AMax = AMin then Result := 0.5
    else Result := EnsureRange((AValue-AMin)/(AMax-AMin), -10000, 10000);
  end;
  procedure Grid(const R: TRect);
  var K: Integer;
  begin
    Canvas.Brush.Color := clWhite; Canvas.FillRect(R);
    Canvas.Pen.Color := $00E0E0E0;
    for K := 0 to 5 do
    begin
      Canvas.Line(R.Left+(R.Right-R.Left)*K div 5, R.Top,
        R.Left+(R.Right-R.Left)*K div 5, R.Bottom);
      Canvas.Line(R.Left, R.Top+(R.Bottom-R.Top)*K div 5,
        R.Right, R.Top+(R.Bottom-R.Top)*K div 5);
    end;
    Canvas.Pen.Color := clGray; Canvas.Brush.Style := bsClear;
    Canvas.Rectangle(R); Canvas.Brush.Style := bsSolid;
  end;
begin
  Canvas.Brush.Color := clWhite; Canvas.FillRect(ClientRect);
  if not FHasCursor or not Assigned(FData) then begin
    { Empty map is a neutral scaffold, not a fabricated spectrum. The colour
      legend remains visible but has no numeric limits without measurements. }
    if FMode <> psmSlices then begin
      GetPlots(M, SX, SZ);
      Grid(M);
      Canvas.Brush.Color := clWhite; Canvas.Font := Font;
      Canvas.Font.Color := clGray;
      Canvas.TextOut(M.Left+Max(0, (M.Right-M.Left-Canvas.TextWidth('Нет данных')) div 2),
        M.Top+Max(0, (M.Bottom-M.Top-Canvas.TextHeight('Нет данных')) div 2), 'Нет данных');
      for I := 0 to Max(1,M.Right-M.Left)-1 do begin
        Canvas.Pen.Color := HeatColor(I/Max(1,M.Right-M.Left-1));
        Canvas.Line(M.Left+I,M.Bottom+20,M.Left+I,M.Bottom+28);
      end;
      Canvas.Font.Color := Font.Color;
    end;
    Exit;
  end;
  GetPlots(M, SX, SZ);
  XR := FMapXView; YR := FData.YRange; ZR := FMapZView;
  CR:=YR;
  if Length(FColorStops)>0 then begin
    CR.Min:=Min(YR.Min,FColorStops[0].Value); CR.Max:=Max(YR.Max,FColorStops[High(FColorStops)].Value);
  end;
  if CR.Max<=CR.Min then CR.Max:=CR.Min+1;
  if FColorScaleManual then begin CR.Min:=FColorScaleMin; CR.Max:=FColorScaleMax end
  else begin FColorScaleMin:=CR.Min; FColorScaleMax:=CR.Max end;
  if FMode <> psmSlices then begin
  Grid(M);
  { Render a bounded raster so very large datasets remain interactive. }
  StepsX := Min(240, Max(1, M.Right-M.Left));
  StepsY := Min(160, Max(1, M.Bottom-M.Top));
  for J := 0 to StepsY-1 do
    for I := 0 to StepsX-1 do
    begin
      XVal := XR.Min+(XR.Max-XR.Min)*(I+0.5)/StepsX;
      ZVal := ZR.Max-(ZR.Max-ZR.Min)*(J+0.5)/StepsY;
      if ((FData.XRange.Max>FData.XRange.Min) and ((XVal<FData.XRange.Min) or (XVal>FData.XRange.Max))) or
         ((FData.ZRange.Max>FData.ZRange.Min) and ((ZVal<FData.ZRange.Min) or (ZVal>FData.ZRange.Max))) then
        Canvas.Brush.Color:=clWhite
      else begin
        C := FData.CursorAt(XVal, ZVal); Canvas.Brush.Color := ColorForValue(C.Y);
      end;
      Canvas.Pen.Color := Canvas.Brush.Color;
      Canvas.Rectangle(M.Left+(M.Right-M.Left)*I div StepsX,
        M.Top+(M.Bottom-M.Top)*J div StepsY,
        M.Left+(M.Right-M.Left)*(I+1) div StepsX+1,
        M.Top+(M.Bottom-M.Top)*(J+1) div StepsY+1);
    end;
  Canvas.Pen.Color := clBlack;
  PX := M.Left+Round((M.Right-M.Left)*Scale(FPlotCursor.X, XR.Min, XR.Max));
  PY := M.Bottom-Round((M.Bottom-M.Top)*Scale(FPlotCursor.Z, ZR.Min, ZR.Max));
  if (PX>=M.Left) and (PX<=M.Right) then Canvas.Line(PX, M.Top, PX, M.Bottom);
  if (PY>=M.Top) and (PY<=M.Bottom) then Canvas.Line(M.Left, PY, M.Right, PY);
  Canvas.Brush.Color := clWhite; Canvas.Font := Font;
  Canvas.TextOut(M.Left, 2, Format('%s %.5g   %s %.5g   %s %.5g',
    [FXCaption, FPlotCursor.X, FZCaption, FPlotCursor.Z, FYCaption, FPlotCursor.Y]));
  Canvas.TextOut(M.Left, M.Bottom+3, Format('%s: %.4g .. %.4g', [FXCaption, XR.Min, XR.Max]));
  for I := 0 to Max(1,M.Right-M.Left)-1 do begin
    V:=CR.Min+(CR.Max-CR.Min)*I/Max(1,M.Right-M.Left-1);
    Canvas.Pen.Color := ColorForValue(V);
    Canvas.Line(M.Left+I,M.Bottom+20,M.Left+I,M.Bottom+28);
  end;
  if Length(FColorStops)=0 then begin
    Canvas.Pen.Color:=clBlack;
    for I:=0 to 5 do begin
      case I of 0:V:=0; 1:V:=0.125; 2:V:=0.375; 3:V:=0.625; 4:V:=0.875; else V:=1 end;
      PX:=M.Left+Round((M.Right-M.Left)*(YR.Min+(YR.Max-YR.Min)*V-CR.Min)/(CR.Max-CR.Min));
      if (PX<M.Left) or (PX>M.Right) then Continue;
      Canvas.Brush.Color:=HeatColor(V);
      Canvas.Polygon([Point(PX,M.Bottom+19),Point(PX-5,M.Bottom+13),Point(PX+5,M.Bottom+13)]);
    end;
  end;
  if Length(FColorStops)>0 then begin
    Canvas.Pen.Color:=clBlack;
    for I:=0 to High(FColorStops) do begin
      PX:=M.Left+Round((M.Right-M.Left)*(FColorStops[I].Value-FColorScaleMin)/Max(1e-300,FColorScaleMax-FColorScaleMin));
      if (PX<M.Left) or (PX>M.Right) then Continue;
      Canvas.Brush.Color:=FColorStops[I].Color;
      if (I=FSelectedColorStop) and Focused then begin Canvas.Pen.Color:=clBlack; Canvas.Pen.Width:=2 end
      else begin Canvas.Pen.Color:=clBlack; Canvas.Pen.Width:=1 end;
      Canvas.Polygon([Point(PX,M.Bottom+19),Point(PX-5,M.Bottom+13),Point(PX+5,M.Bottom+13)]);
    end;
    Canvas.Pen.Width:=1;
  end;
  Canvas.Brush.Color := clWhite;
  Canvas.TextOut(M.Left,M.Bottom+29,Format('%.4g',[CR.Min]));
  if FShowColorScaleMaxLabel then
    Canvas.TextOut(Max(M.Left,M.Right-60),M.Bottom+29,Format('%.4g',[CR.Max]));
  Canvas.TextOut(M.Left,M.Bottom+45,Format('Максимум данных: %.5g',[YR.Max]));
  Canvas.TextOut(2,M.Top,Format('%.3g',[ZR.Max]));
  Canvas.TextOut(2,M.Bottom-12,Format('%.3g',[ZR.Min]));
  if FBoxZoom then begin
    Canvas.Brush.Style:=bsClear; Canvas.Pen.Color:=clBlack; Canvas.Pen.Style:=psDash;
    Canvas.Rectangle(Min(FBoxStart.X,FBoxEnd.X),Min(FBoxStart.Y,FBoxEnd.Y),
      Max(FBoxStart.X,FBoxEnd.X),Max(FBoxStart.Y,FBoxEnd.Y));
    Canvas.Pen.Style:=psSolid; Canvas.Brush.Style:=bsSolid;
  end;
  end;
  if FMode = psmMap then Exit;
  Grid(SX); Grid(SZ);
  DCState := SaveDC(Canvas.Handle);
  IntersectClipRect(Canvas.Handle, SX.Left, SX.Top, SX.Right+1, SX.Bottom+1);
  Canvas.Pen.Color := clBlue;
  for IX := 0 to FData.XCount-1 do
  begin
    PX2 := SX.Left+Round((SX.Right-SX.Left)*Scale(FData.X[IX], FXView.Min, FXView.Max));
    PY2 := SX.Bottom-Round((SX.Bottom-SX.Top)*Scale(FData.Values[IX,FPlotCursor.ZIndex], FXYView.Min,FXYView.Max));
    if IX = 0 then Canvas.MoveTo(PX2,PY2) else Canvas.LineTo(PX2,PY2);
  end;
  RestoreDC(Canvas.Handle, DCState);
  DCState := SaveDC(Canvas.Handle);
  IntersectClipRect(Canvas.Handle, SZ.Left, SZ.Top, SZ.Right+1, SZ.Bottom+1);
  for IZ := 0 to FData.ZCount-1 do
  begin
    PX2 := SZ.Left+Round((SZ.Right-SZ.Left)*Scale(FData.Z[IZ], FZView.Min,FZView.Max));
    PY2 := SZ.Bottom-Round((SZ.Bottom-SZ.Top)*Scale(FData.Values[FPlotCursor.XIndex,IZ], FZYView.Min,FZYView.Max));
    if IZ = 0 then Canvas.MoveTo(PX2,PY2) else Canvas.LineTo(PX2,PY2);
  end;
  RestoreDC(Canvas.Handle, DCState);
  Canvas.Pen.Color := clBlack;
  PX := SX.Left+Round((SX.Right-SX.Left)*Scale(FPlotCursor.X,FXView.Min,FXView.Max));
  if (PX>=SX.Left) and (PX<=SX.Right) then begin
    Canvas.Line(PX,SX.Top,PX,SX.Bottom);
    Canvas.Brush.Color:=clWhite;
    Canvas.TextOut(Min(PX+3, Max(SX.Left,SX.Right-Canvas.TextWidth(Format('%.5g / %.5g',[FPlotCursor.X,FPlotCursor.Y])))),
      SX.Top+3,Format('%.5g / %.5g',[FPlotCursor.X,FPlotCursor.Y]));
  end;
  PX := SZ.Left+Round((SZ.Right-SZ.Left)*Scale(FPlotCursor.Z,FZView.Min,FZView.Max));
  if (PX>=SZ.Left) and (PX<=SZ.Right) then begin
    Canvas.Line(PX,SZ.Top,PX,SZ.Bottom);
    Canvas.Brush.Color:=clWhite;
    Canvas.TextOut(Min(PX+3, Max(SZ.Left,SZ.Right-Canvas.TextWidth(Format('%.5g / %.5g',[FPlotCursor.Z,FPlotCursor.Y])))),
      SZ.Top+3,Format('%.5g / %.5g',[FPlotCursor.Z,FPlotCursor.Y]));
  end;
  Canvas.Brush.Color := clWhite; Canvas.Font := Font;
  Canvas.TextOut(SX.Left, SX.Top-18, Format('%s = %.5g', [FZCaption, FPlotCursor.Z]));
  Canvas.TextOut(SZ.Left, SZ.Top-18, Format('%s = %.5g', [FXCaption, FPlotCursor.X]));
  Canvas.TextOut(SX.Left, SX.Bottom+3, Format('%s %.4g .. %.4g', [FXCaption,FXView.Min,FXView.Max]));
  Canvas.TextOut(SZ.Left, SZ.Bottom+3, Format('%s %.4g .. %.4g', [FZCaption,FZView.Min,FZView.Max]));
end;

procedure T3dPlotSections.UpdateFromMouse(X, Y: Integer);
var M, SX, SZ: TRect; XR, ZR: TPlotRange; XV, ZV: Double; C: TPlotCursor;
begin
  if not FHasCursor or not Assigned(FData) then Exit;
  GetPlots(M,SX,SZ); XR := FMapXView; ZR := FMapZView;
  XV := FPlotCursor.X; ZV := FPlotCursor.Z;
  if PtInRect(M, Point(X,Y)) then
  begin
    if FDragX then XV := XR.Min+(XR.Max-XR.Min)*(X-M.Left)/Max(1,M.Right-M.Left);
    if FDragZ then ZV := ZR.Max-(ZR.Max-ZR.Min)*(Y-M.Top)/Max(1,M.Bottom-M.Top);
  end
  else if PtInRect(SX,Point(X,Y)) then
    XV := FXView.Min+(FXView.Max-FXView.Min)*(X-SX.Left)/Max(1,SX.Right-SX.Left)
  else if PtInRect(SZ,Point(X,Y)) then
    ZV := FZView.Min+(FZView.Max-FZView.Min)*(X-SZ.Left)/Max(1,SZ.Right-SZ.Left)
  else Exit;
  C := FData.CursorAt(XV,ZV);
  SetPlotCursor(C.XIndex,C.ZIndex);
end;

procedure T3dPlotSections.DoContextPopup(MousePos:TPoint; var Handled:Boolean);
var M,SX,SZ:TRect; P:TPoint;
begin
  if FSuppressMapPopup or ((FPanSection=3) and FMapPanMoved) then begin
    FSuppressMapPopup:=False; Handled:=True; Exit;
  end;
  if FHasCursor and (FMode<>psmSlices) then begin
    GetPlots(M,SX,SZ);
    if (MousePos.X>=M.Left) and (MousePos.X<=M.Right) and
       (MousePos.Y>=M.Bottom+10) and (MousePos.Y<=M.Bottom+30) then begin
      FGradientMenuX:=MousePos.X; Handled:=True;
      P:=ClientToScreen(MousePos); FGradientMenu.PopUp(P.X,P.Y); Exit;
    end;
  end;
  inherited DoContextPopup(MousePos,Handled);
end;

procedure T3dPlotSections.MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Integer);
var M, SX, SZ: TRect; XR,ZR:TPlotRange; PX,PY:Integer;
  function PosX(Value:Double; const R:TPlotRange; const P:TRect):Integer;
  begin
    if R.Max=R.Min then Result:=(P.Left+P.Right) div 2
    else Result:=P.Left+Round((P.Right-P.Left)*(Value-R.Min)/(R.Max-R.Min));
  end;
begin
  FColorClickX:=X; FColorClickY:=Y;
  inherited MouseDown(Button,Shift,X,Y);
  if not FHasCursor or not Assigned(FData) then Exit;
  GetPlots(M,SX,SZ);
  if (Button=mbLeft) and (ssCtrl in Shift) and (FMode<>psmSlices) and PtInRect(M,Point(X,Y)) then begin
    if CanFocus then SetFocus;
    FBoxZoom:=True; FBoxStart:=Point(X,Y); FBoxEnd:=FBoxStart;
    MouseCapture:=True; Invalidate; Exit;
  end;
  if (Button=mbRight) and (FMode<>psmSlices) and
     (Y>=M.Bottom+10) and (Y<=M.Bottom+30) and (X>=M.Left) and (X<=M.Right) then begin
    FSuppressMapPopup:=False; FGradientMenuX:=X;
    if CanFocus then SetFocus;
    Exit;
  end;
  if (Button=mbLeft) and (FMode<>psmSlices) and (Y>=M.Bottom+10) and (Y<=M.Bottom+30) and (X>=M.Left-6) and (X<=M.Right+6) then begin
    if CanFocus then SetFocus;
    EnsureColorStops;
    FSelectedColorStop:=ColorStopAt(X,Y);
    if (ssShift in Shift) then begin
      PX:=ColorStopAt(X,Y);
      if (PX>0) and (PX<High(FColorStops)) then begin
        for PY:=PX to High(FColorStops)-1 do FColorStops[PY]:=FColorStops[PY+1];
        SetLength(FColorStops,Length(FColorStops)-1); FSelectedColorStop:=-1; ColorMapChanged;
      end;
      Exit;
    end;
    FColorDrag:=-1; PY:=9;
    for PX:=0 to High(FColorStops) do begin
      XR.Min:=M.Left+(M.Right-M.Left)*(FColorStops[PX].Value-FColorScaleMin)/Max(1e-300,FColorScaleMax-FColorScaleMin);
      if Abs(X-Round(XR.Min))<PY then begin PY:=Abs(X-Round(XR.Min)); FColorDrag:=PX end;
    end;
    if FColorDrag>=0 then begin FColorDragging:=True; MouseCapture:=True;
      if Assigned(FOnGradientPreview) then FOnGradientPreview(Self,FColorStops[FColorDrag].Value,True); Invalidate end;
    Exit;
  end;
  if Button = mbLeft then begin
    FDragX:=False; FDragZ:=False;
    if PtInRect(M,Point(X,Y)) then begin
      XR:=FMapXView; ZR:=FMapZView;
      PX:=PosX(FPlotCursor.X,XR,M);
      if ZR.Max=ZR.Min then PY:=(M.Top+M.Bottom) div 2
      else PY:=M.Bottom-Round((M.Bottom-M.Top)*(FPlotCursor.Z-ZR.Min)/(ZR.Max-ZR.Min));
      FDragX:=Abs(X-PX)<=6; FDragZ:=Abs(Y-PY)<=6;
    end else if PtInRect(SX,Point(X,Y)) then
      FDragX:=Abs(X-PosX(FPlotCursor.X,FXView,SX))<=6
    else if PtInRect(SZ,Point(X,Y)) then
      FDragZ:=Abs(X-PosX(FPlotCursor.Z,FZView,SZ))<=6;
    FDragging:=FDragX or FDragZ; FDragStarted:=False;
    if FDragging then begin FDragStartX:=X; FDragStartY:=Y; MouseCapture:=True end;
  end else if Button = mbRight then begin
    FPanSection := 0; FSuppressMapPopup:=False; FMapPanMoved:=False;
    if (FMode<>psmSlices) and PtInRect(M,Point(X,Y)) then FPanSection:=3
    else if PtInRect(SX, Point(X,Y)) then FPanSection := 1
    else if PtInRect(SZ, Point(X,Y)) then FPanSection := 2;
    if FPanSection <> 0 then begin FPanX := X; FPanY := Y; MouseCapture := True end;
  end;
end;
procedure T3dPlotSections.MouseMove(Shift: TShiftState; X,Y: Integer);
var M, SX, SZ, R: TRect; DX, DY: Double;
  procedure Translate(var ARange: TPlotRange; Amount: Double);
  begin ARange.Min := ARange.Min+Amount; ARange.Max := ARange.Max+Amount end;
begin
  inherited MouseMove(Shift,X,Y);
  if FBoxZoom then begin
    GetPlots(M,SX,SZ); FBoxEnd:=Point(EnsureRange(X,M.Left,M.Right),EnsureRange(Y,M.Top,M.Bottom));
    Invalidate; Exit;
  end;
  if FColorDragging then begin
    GetPlots(M,SX,SZ);
    DX:=FColorScaleMin+(FColorScaleMax-FColorScaleMin)*EnsureRange((X-M.Left)/Max(1,M.Right-M.Left),0.0,1.0);
    DY:=Max(1e-12,Abs(FColorScaleMax-FColorScaleMin)*1e-9);
    if FColorDrag>0 then DX:=Max(DX,FColorStops[FColorDrag-1].Value+DY);
    if FColorDrag<High(FColorStops) then DX:=Min(DX,FColorStops[FColorDrag+1].Value-DY);
    if FColorStops[FColorDrag].Value<>DX then begin
      FColorStops[FColorDrag].Value:=DX; ColorMapChanged;
      if Assigned(FOnGradientPreview) then FOnGradientPreview(Self,DX,True);
    end;
    Exit;
  end;
  if FDragging then begin
    if (Abs(X-FDragStartX)>4) or (Abs(Y-FDragStartY)>4) then FDragStarted:=True;
    if FDragStarted then UpdateFromMouse(X,Y);
  end;
  if FPanSection <> 0 then begin
    GetPlots(M,SX,SZ);
    if FPanSection=3 then begin
      DX:=-(X-FPanX)*(FMapXView.Max-FMapXView.Min)/Max(1,M.Right-M.Left);
      DY:=(Y-FPanY)*(FMapZView.Max-FMapZView.Min)/Max(1,M.Bottom-M.Top);
      Translate(FMapXView,DX); Translate(FMapZView,DY); ConstrainMapView;
      if (X<>FPanX) or (Y<>FPanY) then FMapPanMoved:=True;
      FPanX:=X; FPanY:=Y; Invalidate; Exit;
    end;
    if FPanSection=1 then R:=SX else R:=SZ;
    if FPanSection=1 then begin
      DX := -(X-FPanX)*(FXView.Max-FXView.Min)/Max(1,R.Right-R.Left);
      DY := (Y-FPanY)*(FXYView.Max-FXYView.Min)/Max(1,R.Bottom-R.Top);
      Translate(FXView,DX); Translate(FXYView,DY);
    end else begin
      DX := -(X-FPanX)*(FZView.Max-FZView.Min)/Max(1,R.Right-R.Left);
      DY := (Y-FPanY)*(FZYView.Max-FZYView.Min)/Max(1,R.Bottom-R.Top);
      Translate(FZView,DX); Translate(FZYView,DY);
    end;
    FPanX:=X; FPanY:=Y; Invalidate;
  end;
end;
procedure T3dPlotSections.MouseUp(Button: TMouseButton; Shift: TShiftState; X,Y: Integer);
var M,SX,SZ:TRect; X1,X2,Z1,Z2:Double; A,B:TPoint;
begin
  inherited MouseUp(Button,Shift,X,Y);
  if FBoxZoom and (Button=mbLeft) then begin
    GetPlots(M,SX,SZ); A:=FBoxStart; B:=Point(EnsureRange(X,M.Left,M.Right),EnsureRange(Y,M.Top,M.Bottom));
    FBoxZoom:=False; MouseCapture:=False;
    if (Abs(A.X-B.X)>=5) and (Abs(A.Y-B.Y)>=5) then begin
      X1:=FMapXView.Min+(FMapXView.Max-FMapXView.Min)*(Min(A.X,B.X)-M.Left)/Max(1,M.Right-M.Left);
      X2:=FMapXView.Min+(FMapXView.Max-FMapXView.Min)*(Max(A.X,B.X)-M.Left)/Max(1,M.Right-M.Left);
      Z1:=FMapZView.Max-(FMapZView.Max-FMapZView.Min)*(Max(A.Y,B.Y)-M.Top)/Max(1,M.Bottom-M.Top);
      Z2:=FMapZView.Max-(FMapZView.Max-FMapZView.Min)*(Min(A.Y,B.Y)-M.Top)/Max(1,M.Bottom-M.Top);
      if (X2>X1) and (Z2>Z1) then SetMapView(X1,X2,Z1,Z2);
    end;
    Invalidate; Exit;
  end;
  if FColorDragging and (Button=mbLeft) then begin EndGradientPreview; MouseCapture:=False; Exit end;
  if Button = mbLeft then begin FDragging := False; FDragStarted:=False; MouseCapture := False; end
  else if Button = mbRight then begin
    if FPanSection=3 then FSuppressMapPopup:=FMapPanMoved;
    FPanSection := 0; MouseCapture := False
  end;
end;

function T3dPlotSections.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
var P: TPoint; M, SX, SZ, R: TRect; Factor, Anchor: Double; Section: Integer;
  procedure Zoom(var ARange: TPlotRange; AAnchor, AFactor: Double);
  var Span: Double;
  begin
    Span := ARange.Max-ARange.Min;
    if (Span<=0) or (Span*AFactor < 1e-12*Max(1,Abs(AAnchor))) or
      IsInfinite(Span*AFactor) then Exit;
    ARange.Min := AAnchor+(ARange.Min-AAnchor)*AFactor;
    ARange.Max := AAnchor+(ARange.Max-AAnchor)*AFactor;
  end;
begin
  Result := False;
  if not FHasCursor or (WheelDelta=0) then Exit;
  P := ScreenToClient(MousePos); GetPlots(M,SX,SZ); Section:=0;
  if (FMode<>psmSlices) and (P.X>=M.Left) and (P.X<=M.Right) and
     (P.Y>=M.Bottom+10) and (P.Y<=M.Bottom+45) then begin
    Factor:=Power(1.2,-WheelDelta/120);
    Anchor:=FColorScaleMin+(FColorScaleMax-FColorScaleMin)*(P.X-M.Left)/Max(1,M.Right-M.Left);
    if (FColorScaleMax-FColorScaleMin)*Factor>1e-12*Max(1,Abs(Anchor)) then
      SetColorScaleRange(Anchor+(FColorScaleMin-Anchor)*Factor,Anchor+(FColorScaleMax-Anchor)*Factor);
    Exit(True);
  end;
  if (FMode<>psmSlices) and PtInRect(M,P) then begin
    Factor:=Power(1.2,-WheelDelta/120);
    Anchor:=FMapXView.Min+(FMapXView.Max-FMapXView.Min)*(P.X-M.Left)/Max(1,M.Right-M.Left);
    Zoom(FMapXView,Anchor,Factor);
    Anchor:=FMapZView.Max-(FMapZView.Max-FMapZView.Min)*(P.Y-M.Top)/Max(1,M.Bottom-M.Top);
    Zoom(FMapZView,Anchor,Factor); ConstrainMapView;
    Invalidate; Exit(True);
  end;
  if PtInRect(SX,P) then begin R:=SX; Section:=1 end
  else if PtInRect(SZ,P) then begin R:=SZ; Section:=2 end;
  if Section=0 then Exit;
  Factor:=Power(1.2,-WheelDelta/120);
  if ssShift in Shift then begin
    if Section=1 then begin
      Anchor:=FXYView.Max-(FXYView.Max-FXYView.Min)*(P.Y-R.Top)/Max(1,R.Bottom-R.Top);
      Zoom(FXYView,Anchor,Factor)
    end else begin
      Anchor:=FZYView.Max-(FZYView.Max-FZYView.Min)*(P.Y-R.Top)/Max(1,R.Bottom-R.Top);
      Zoom(FZYView,Anchor,Factor)
    end;
  end else if Section=1 then begin
    Anchor:=FXView.Min+(FXView.Max-FXView.Min)*(P.X-R.Left)/Max(1,R.Right-R.Left);
    Zoom(FXView,Anchor,Factor)
  end else begin
    Anchor:=FZView.Min+(FZView.Max-FZView.Min)*(P.X-R.Left)/Max(1,R.Right-R.Left);
    Zoom(FZView,Anchor,Factor)
  end;
  Invalidate; Result:=True;
end;

end.
