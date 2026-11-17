unit u3dPlotWidget;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Contnrs, Controls, Graphics, Types, LMessages, LCLType, u3dLclWidget, u3dPlotData, u3dScene,
  u3dCoreTypes, u3dInteractionTypes, uOglChartFontMng;

const
  PlotXAxisColor = $002828BE; { RGB(190,40,40) }
  PlotYAxisColor = $00287D14; { RGB(20,125,40) }
  PlotZAxisColor = $00BE461E; { RGB(30,70,190) }

type
  TPlotColorMapper = function(Value:Double):TColor of object;
  TPlotIndexRow = array of Integer;
  TPlotIndexRows = array of TPlotIndexRow;
  { 3D sampled plot. SetData copies values; Data is read-only to callers by
    convention. Cursor coordinates refer to actual, not reduced, samples. }
  T3dPlotWidget = class(T3dLclWidget)
  private
    FData: T3dPlotData;
    FAdditionalPlots:TObjectList;
    FPrimaryPlotVisible:Boolean;
    FColorMapper:TPlotColorMapper;
    FColorBreakpoints:array of Double;
    FPlotCursor: TPlotCursor;
    FOnCursorChanged: TNotifyEvent;
    FMaxPointsPerLine: Integer;
    FAxisFont: cOglFont;
    FXCaption, FYCaption, FZCaption: string;
    FVertexIndices: TPlotIndexRows;
    FFlags: array of TPlotCursor;
    FLineColor: TColor;
    FManualAxes: Boolean;
    FXMaximum, FYMaximum, FZMaximum: Double;
    FClickX, FClickY: Integer;
    FCursorDrag, FCursorDragStarted, FShiftPan: Boolean;
    FCursorPlane, FSelectedPlane, FDragStartIndex:Integer;
    FPreviousInputMode, FRightPanPreviousMode, FCtrlPreviousMode: T3dInputMode;
    FCtrlRotate: Boolean;
    FRightPan, FRightPanMoved, FSuppressContextPopup: Boolean;
    FRightPanX, FRightPanY: Integer;
    FEmptyNeedsFit: Boolean;
    procedure RebuildAdditionalPlots;
    procedure ApplyPrimaryVisibility;
    function AxisRange(AData: T3dPlotData; AAxis: Integer): TPlotRange;
    procedure RebuildForRanges;
    procedure SetXCaption(const AValue: string);
    procedure SetYCaption(const AValue: string);
    procedure SetZCaption(const AValue: string);
    procedure SetMaxPointsPerLine(AValue: Integer);
    procedure UpdateCursorGeometry;
    procedure SetLineColor(AValue: TColor);
    function BuildScene(AData: T3dPlotData; out AIndices: TPlotIndexRows): T3dScene;
    function BuildEmptyScene: T3dScene;
    function CursorHit(X,Y: Integer): Integer;
  protected
    function PickSample(X, Y: Integer; out AXIndex, AZIndex: Integer;
      MaxDistance: Single = 8): Boolean;
    function ObjectGizmoVisible: Boolean; override;
    procedure Resize; override;
    procedure WMGetDlgCode(var Msg:TLMNoParams); message LM_GETDLGCODE;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
    procedure DoExit; override;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); override;
    procedure DrawFrameOverlay; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetColorBreakpoints(const Values:array of Double);
    procedure RefreshPlotColors;
    property ColorMapper:TPlotColorMapper read FColorMapper write FColorMapper;
    procedure SetGradientLevelPreview(AValue:Double; AVisible:Boolean);
    procedure SetPrimaryPlotVisible(AVisible:Boolean);
    procedure ClearAdditionalPlots;
    procedure AddAdditionalPlot(AData:T3dPlotData);
    procedure SetData(const AX, AZ, AValues: array of Double);
    procedure ClearPlot;
    procedure SetAxisMaximums(AX, AY, AZ: Double);
    procedure AutoScaleAxes;
    function ViewXRange: TPlotRange;
    function ViewYRange: TPlotRange;
    function ViewZRange: TPlotRange;
    procedure AddFlag;
    procedure ClearFlags;
    procedure RemoveLastFlag;
    function FlagCount: Integer;
    procedure SetPlotCursor(AX, AZ: Double);
    procedure SetPlotCursorByIndex(AXIndex, AZIndex: Integer);
    property Data: T3dPlotData read FData;
    property PlotCursor: TPlotCursor read FPlotCursor;
    property OnCursorChanged: TNotifyEvent read FOnCursorChanged write FOnCursorChanged;
  published
    property OnDblClick;
    property LineColor: TColor read FLineColor write SetLineColor default clBlue;
    property MaxPointsPerLine: Integer read FMaxPointsPerLine
      write SetMaxPointsPerLine default 1000;
    property XCaption: string read FXCaption write SetXCaption;
    property YCaption: string read FYCaption write SetYCaption;
    property ZCaption: string read FZCaption write SetZCaption;
  end;

procedure Register;

implementation

uses gl, u3dPlotTicks, u3dPlotSections,
  u3dScreenGeometryMath;

procedure Register;
begin
  RegisterComponents('SharedUtils', [T3dPlotWidget, T3dPlotSections]);
end;

constructor T3dPlotWidget.Create(AOwner: TComponent);
var S: T3dScene;
begin
  inherited Create(AOwner);
  FMaxPointsPerLine := 1000;
  CameraOverlayCtrlOnly := True;
  TabStop := True;
  FLineColor := clBlue;
  FXCaption := 'X'; FYCaption := 'Y'; FZCaption := 'Z';
  FData := T3dPlotData.Create;
  FAdditionalPlots:=TObjectList.Create(True); FPrimaryPlotVisible:=True;
  S := BuildEmptyScene;
  ReplaceScene(S);
  SetView(7, False, $00FFFFFF);
  FEmptyNeedsFit := True;
  SetInputMode(imSelect);
end;

function T3dPlotWidget.BuildEmptyScene: T3dScene;
var D: T3dPlotData; Indices: TPlotIndexRows; N, Grid: T3dNode; I: Integer;
  procedure AddEdge(const A, B: T3dVector);
  var K: Integer;
  begin
    K:=Length(Grid.ShapeLines); SetLength(Grid.ShapeLines,K+1);
    SetLength(Grid.ShapeLines[K].Points,2);
    Grid.ShapeLines[K].Points[0]:=A; Grid.ShapeLines[K].Points[1]:=B;
    IncludePoint(Grid.Bounds,A); IncludePoint(Grid.Bounds,B);
  end;
begin
  { Only geometry is retained: these coordinates never enter Data, do not
    represent measurements and cannot be selected or saved as samples. }
  D:=T3dPlotData.Create;
  try
    D.SetData([0,1],[0,1],[0,1,0,1]);
    Result:=BuildScene(D,Indices);
    try
      for I:=0 to 1 do begin
        N:=Result.FindNode('Plot row '+IntToStr(I));
        if N<>nil then Result.RemoveNode(N.Id);
      end;
      { Complete the bounding box in the empty view; omit artificial axis
        values and sample curves until actual data are assigned. }
      Grid:=Result.FindNode('Plot grid');
      if Grid<>nil then begin
        AddEdge(Vector3d(-2,-2,2),Vector3d(-2,2,2));
        AddEdge(Vector3d(2,-2,2),Vector3d(2,2,2));
        AddEdge(Vector3d(-2,2,-2),Vector3d(-2,2,2));
        AddEdge(Vector3d(2,2,-2),Vector3d(2,2,2));
        AddEdge(Vector3d(-2,2,2),Vector3d(2,2,2));
      end;
      Result.RecalculateBounds;
    except Result.Free; raise end;
  finally D.Free end;
end;

procedure T3dPlotWidget.Resize;
begin
  inherited Resize;
  if FEmptyNeedsFit and (FData<>nil) and (FData.XCount=0) and
     (ClientWidth>40) and (ClientHeight>40) then begin
    FEmptyNeedsFit:=False;
    FitScene;
  end;
end;

procedure T3dPlotWidget.SetMaxPointsPerLine(AValue: Integer);
var S: T3dScene; OldValue: Integer; Indices: TPlotIndexRows;
begin
  if AValue < 2 then raise ERangeError.Create('MaxPointsPerLine must be >= 2');
  if AValue = FMaxPointsPerLine then Exit;
  OldValue:=FMaxPointsPerLine;
  FMaxPointsPerLine:=AValue;
  if (FData<>nil) and (FData.XCount>0) then begin
    try
      S:=BuildScene(FData,Indices);
      ReplaceScene(S);
      FVertexIndices:=Indices; RefreshPlotColors;
      UpdateCursorGeometry;
    except
      FMaxPointsPerLine:=OldValue;
      raise;
    end;
  end;
end;

function T3dPlotWidget.AxisRange(AData: T3dPlotData; AAxis: Integer): TPlotRange;
begin
  case AAxis of
    0: begin Result:=AData.XRange; if FManualAxes then Result.Max:=FXMaximum end;
    1: begin Result:=AData.YRange; if FManualAxes then Result.Max:=FYMaximum end;
  else begin Result:=AData.ZRange; if FManualAxes then Result.Max:=FZMaximum end end;
  { A single coordinate/value still needs a usable displayed axis. Keep the
    original samples intact and extend the automatic view upwards only. }
  if not FManualAxes and (Result.Max=Result.Min) then begin
    Result.Max:=Result.Min+Max(1.0,Abs(Result.Min)*0.01);
    if IsInfinite(Result.Max) then Result.Max:=Result.Min;
  end;
end;

function T3dPlotWidget.ViewXRange: TPlotRange;
begin Result:=AxisRange(FData,0) end;
function T3dPlotWidget.ViewYRange: TPlotRange;
begin Result:=AxisRange(FData,1) end;
function T3dPlotWidget.ViewZRange: TPlotRange;
begin Result:=AxisRange(FData,2) end;

procedure T3dPlotWidget.RebuildForRanges;
var S: T3dScene; Indices: TPlotIndexRows;
begin
  if (FData=nil) or (FData.XCount=0) then Exit;
  S:=BuildScene(FData,Indices);
  ReplaceScene(S);
  FVertexIndices:=Indices; RefreshPlotColors;
  UpdateCursorGeometry;
end;

procedure T3dPlotWidget.SetAxisMaximums(AX, AY, AZ: Double);
var OldX, OldY, OldZ: Double; OldManual: Boolean;
begin
  if (FData=nil) or (FData.XCount=0) then
    raise EInvalidOpException.Create('Plot is empty');
  if IsNan(AX) or IsInfinite(AX) or IsNan(AY) or IsInfinite(AY) or
     IsNan(AZ) or IsInfinite(AZ) or (AX<=FData.XRange.Min) or
     (AY<=FData.YRange.Min) or (AZ<=FData.ZRange.Min) then
    raise EArgumentException.Create('Axis maximum must be finite and greater than its data minimum');
  OldX:=FXMaximum; OldY:=FYMaximum; OldZ:=FZMaximum; OldManual:=FManualAxes;
  FXMaximum:=AX; FYMaximum:=AY; FZMaximum:=AZ; FManualAxes:=True;
  try RebuildForRanges except
    FXMaximum:=OldX; FYMaximum:=OldY; FZMaximum:=OldZ; FManualAxes:=OldManual;
    raise;
  end;
end;

procedure T3dPlotWidget.AutoScaleAxes;
var OldManual: Boolean;
begin
  if not FManualAxes then Exit;
  OldManual:=FManualAxes; FManualAxes:=False;
  try RebuildForRanges except FManualAxes:=OldManual; raise end;
end;

procedure T3dPlotWidget.SetLineColor(AValue: TColor);
var I: Integer; N: T3dNode; C: LongInt;
begin
  if FLineColor=AValue then Exit;
  FLineColor:=AValue;
  C:=ColorToRGB(AValue);
  for I:=0 to High(FVertexIndices) do begin
    N:=Scene.FindNode('Plot row '+IntToStr(I));
    if N<>nil then begin
      N.HasColorOverride:=True;
      N.ColorOverride.R:=C and $FF;
      N.ColorOverride.G:=(C shr 8) and $FF;
      N.ColorOverride.B:=(C shr 16) and $FF;
    end;
  end;
  MarkDirty;
end;

destructor T3dPlotWidget.Destroy;
begin
  FAdditionalPlots.Free;
  FData.Free;
  inherited Destroy;
end;

procedure T3dPlotWidget.SetXCaption(const AValue: string);
begin
  if FXCaption=AValue then Exit;
  FXCaption:=AValue; MarkDirty;
end;

procedure T3dPlotWidget.SetYCaption(const AValue: string);
begin
  if FYCaption=AValue then Exit;
  FYCaption:=AValue; MarkDirty;
end;

procedure T3dPlotWidget.SetZCaption(const AValue: string);
begin
  if FZCaption=AValue then Exit;
  FZCaption:=AValue; MarkDirty;
end;

procedure T3dPlotWidget.DrawFrameOverlay;
var
  Viewport: T3dViewport;
  Orbit: T3dOrbitCamera;
  Ticks: TPlotTicks;
  TickStep: Double;
  LabelRects: array of TRect;
  I: Integer;
  PlaneX, PlaneZ: Single;
  HasSamples: Boolean;

  procedure LabelAt(const P: T3dVector; const S: string; AFlag: Boolean = False);
  var Screen: T3dPoint; Depth: Single; R, Existing: TRect;
      J, Offset, TextWidth, TextHeight, LeftPos, TopPos: Integer;
      Overlap, Placed: Boolean;
  begin
    if not ProjectWorldToScreen(P,Orbit,Viewport,Screen,Depth) then Exit;
    TextWidth:=FAxisFont.TextPixelWidth(S)+4;
    TextHeight:=FAxisFont.TextPixelHeight+4;
    Placed:=False;
    { Move flag text away from previous labels; axis tick labels are simply
      suppressed when projected too close to one another. }
    for Offset:=0 to 12 do begin
      if (Offset>0) and not AFlag then Break;
      LeftPos:=Round(Screen.X)+3;
      TopPos:=Round(Screen.Y)+3+Offset*TextHeight;
      if AFlag then begin
        LeftPos:=EnsureRange(LeftPos,0,Max(0,Viewport.Width-TextWidth));
        if TopPos+TextHeight>Viewport.Height then
          TopPos:=Round(Screen.Y)-TextHeight-Offset*TextHeight;
      end;
      R:=Rect(LeftPos,TopPos,LeftPos+TextWidth,TopPos+TextHeight);
      if (R.Left<0) or (R.Top<0) or (R.Right>Viewport.Width) or
         (R.Bottom>Viewport.Height) then Continue;
      Overlap:=False;
      for J:=0 to High(LabelRects) do begin
        Existing:=LabelRects[J];
        if (R.Left<Existing.Right) and (R.Right>Existing.Left) and
           (R.Top<Existing.Bottom) and (R.Bottom>Existing.Top) then begin
          Overlap:=True; Break;
        end;
      end;
      if not Overlap then begin Placed:=True; Break end;
    end;
    if not Placed then Exit;
    SetLength(LabelRects,Length(LabelRects)+1);
    LabelRects[High(LabelRects)]:=R;
    if AFlag then begin
      glDisable(GL_TEXTURE_2D); glColor3f(0.75,0,0);
      glBegin(GL_LINES);
      glVertex2f(Screen.X,Screen.Y); glVertex2f(R.Left,R.Top);
      glEnd;
    end;
    FAxisFont.DrawText(S,R.Left,R.Top);
  end;

  function PlotCoordinate(V: Double; const R: TPlotRange): Single;
  begin
    if (R.Max<=R.Min) or IsInfinite(R.Max-R.Min) then Exit(0);
    Result:=-2+4*(V-R.Min)/(R.Max-R.Min);
  end;

  procedure DrawAxis(const R: TPlotRange; Axis: Integer; PixelLength: Integer;
    const Caption: string);
  var C: Single; P: T3dVector; I: Integer;
  begin
    case Axis of
      0: FAxisFont.Color:=$FF000000 or PlotXAxisColor;
      1: FAxisFont.Color:=$FF000000 or PlotYAxisColor;
    else FAxisFont.Color:=$FF000000 or PlotZAxisColor end;
    if CalculatePlotTicks(R.Min,R.Max,PixelLength,Ticks,TickStep) then
      for I:=0 to High(Ticks) do if Ticks[I].Major then begin
        C:=-2+4*((Ticks[I].Value-R.Min)/(R.Max-R.Min));
        case Axis of
          0: P:=Vector3d(C,-2,-2);
          1: P:=Vector3d(-2,C,-2);
        else P:=Vector3d(-2,-2,C) end;
        LabelAt(P,Format('%.5g',[Ticks[I].Value]));
      end;
    case Axis of
      0: P:=Vector3d(2,-2,-2);
      1: P:=Vector3d(-2,2,-2);
    else P:=Vector3d(-2,-2,2) end;
    LabelAt(P,Caption);
  end;
begin
  inherited DrawFrameOverlay;
  if FData=nil then Exit;
  HasSamples:=FData.XCount>0;
  Viewport.Width:=RenderWidth; Viewport.Height:=RenderHeight;
  if (Viewport.Width<=0) or (Viewport.Height<=0) then Exit;
  Orbit:=CurrentOrbitCamera;
  { The renderer leaves its camera matrices active. Draw translucent section
    planes against its depth buffer after the spectrum: do not write depth so
    the two planes blend without hiding lines in front of them. }
  if HasSamples then begin
  PlaneX:=PlotCoordinate(FPlotCursor.X,ViewXRange);
  PlaneZ:=PlotCoordinate(FPlotCursor.Z,ViewZRange);
  glPushAttrib(GL_ALL_ATTRIB_BITS);
  try
    glDisable(GL_LIGHTING); glDisable(GL_TEXTURE_2D); glDisable(GL_CULL_FACE);
    glEnable(GL_DEPTH_TEST); glDepthFunc(GL_LEQUAL); glDepthMask(GL_FALSE);
    glEnable(GL_BLEND); glBlendFunc(GL_SRC_ALPHA,GL_ONE_MINUS_SRC_ALPHA);
    glColor4f(0.9,0.1,0.1,0.12);
    glBegin(GL_QUADS);
    if (PlaneX>=-2) and (PlaneX<=2) then begin
      glVertex3f(PlaneX,-2,-2); glVertex3f(PlaneX,2,-2);
      glVertex3f(PlaneX,2,2); glVertex3f(PlaneX,-2,2);
    end;
    if (PlaneZ>=-2) and (PlaneZ<=2) then begin
      glVertex3f(-2,-2,PlaneZ); glVertex3f(2,-2,PlaneZ);
      glVertex3f(2,2,PlaneZ); glVertex3f(-2,2,PlaneZ);
    end;
    glEnd;
  finally
    glPopAttrib;
  end;
  end;
  { The atlas must be created and deleted in this control's current GL
    context. A window can be recreated or its parent destroyed before the
    component destructor; therefore keep the font strictly within the frame. }
  FAxisFont:=cOglFont.Create('Arial',1.45,$FF000000,False);
  try
  glPushAttrib(GL_ENABLE_BIT or GL_COLOR_BUFFER_BIT or GL_DEPTH_BUFFER_BIT or GL_TEXTURE_BIT);
  glDisable(GL_DEPTH_TEST);
  glMatrixMode(GL_PROJECTION); glPushMatrix; glLoadIdentity;
  glOrtho(0,Viewport.Width,Viewport.Height,0,-1,1);
  glMatrixMode(GL_MODELVIEW); glPushMatrix; glLoadIdentity;
  try
    if HasSamples then begin
      { Flags are drawn first so their values are not hidden by axis labels. }
      for I:=0 to High(FFlags) do
        LabelAt(Vector3d(PlotCoordinate(FFlags[I].X,ViewXRange),
          PlotCoordinate(FFlags[I].Y,ViewYRange),
          PlotCoordinate(FFlags[I].Z,ViewZRange)),
          Format('X=%.5g  Y=%.5g  Z=%.5g',
            [FFlags[I].X,FFlags[I].Y,FFlags[I].Z]),True);
      DrawAxis(ViewXRange,0,500,FXCaption);
      DrawAxis(ViewYRange,1,350,FYCaption);
      DrawAxis(ViewZRange,2,500,FZCaption);
    end else begin
      { Axis names remain useful before a source is selected. No numerical
        ticks are displayed until actual coordinates are available. }
      FAxisFont.Color:=$FF000000 or PlotXAxisColor;
      LabelAt(Vector3d(2,-2,-2),FXCaption);
      FAxisFont.Color:=$FF000000 or PlotYAxisColor;
      LabelAt(Vector3d(-2,2,-2),FYCaption);
      FAxisFont.Color:=$FF000000 or PlotZAxisColor;
      LabelAt(Vector3d(-2,-2,2),FZCaption);
    end;
  finally
    glMatrixMode(GL_MODELVIEW); glPopMatrix;
    glMatrixMode(GL_PROJECTION); glPopMatrix;
    glMatrixMode(GL_MODELVIEW); glPopAttrib;
  end;
  finally
    FreeAndNil(FAxisFont);
  end;
end;

function T3dPlotWidget.ObjectGizmoVisible: Boolean;
begin
  Result := False;
end;

function T3dPlotWidget.BuildScene(AData: T3dPlotData; out AIndices: TPlotIndexRows): T3dScene;
var
  N: T3dNode;
  XR, YR, ZR: TPlotRange;
  I, J, K, Count, First, Last, MinI, MaxI, B, P: Integer;
  Ticks: TPlotTicks;
  Step: Double;
  Coord: Single;
  C: LongInt;

  function Scale(V: Double; const R: TPlotRange): Single;
  var D: Double;
  begin
    D := R.Max-R.Min;
    if (D <= 0) or IsInfinite(D) then Exit(0);
    Result := -2+4*((V-R.Min)/D);
  end;

  procedure Line(const A, B: T3dVector);
  var L: Integer;
  begin
    L:=Length(N.ShapeLines);
    SetLength(N.ShapeLines,L+1);
    SetLength(N.ShapeLines[L].Points,2);
    N.ShapeLines[L].Points[0]:=A;
    N.ShapeLines[L].Points[1]:=B;
    IncludePoint(N.Bounds,A); IncludePoint(N.Bounds,B);
  end;

  procedure Vertex(AX, AZ: Integer);
  var V: T3dVector;
  begin
    V:=Vector3d(Scale(AData.X[AX],XR),Scale(AData.Values[AX,AZ],YR),
      Scale(AData.Z[AZ],ZR));
    N.ShapeLines[0].Points[P]:=V;
    AIndices[AZ][P]:=AX;
    Inc(P);
    IncludePoint(N.Bounds,V);
  end;

  procedure ClipPlotRow(ARow: Integer);
  var OldPoints: array of T3dVector; OldIndices: TPlotIndexRow;
      A,B,Q1,Q2: T3dVector; I, L: Integer; T0,T1: Double;
    function ClipEdge(P,Q: Double): Boolean;
    var T: Double;
    begin
      Result:=True;
      if Abs(P)<1e-30 then Exit(Q>=0);
      T:=Q/P;
      if P<0 then begin if T>T1 then Exit(False); if T>T0 then T0:=T end
      else begin if T<T0 then Exit(False); if T<T1 then T1:=T end;
    end;
    function Interpolate(T: Double): T3dVector;
    begin Result:=Vector3d(A.X+(B.X-A.X)*T,A.Y+(B.Y-A.Y)*T,A.Z+(B.Z-A.Z)*T) end;
  begin
    OldPoints:=N.ShapeLines[0].Points; OldIndices:=AIndices[ARow];
    N.ShapeLines:=nil; AIndices[ARow]:=nil; N.Bounds.Valid:=False;
    for I:=0 to High(OldPoints)-1 do begin
      A:=OldPoints[I]; B:=OldPoints[I+1]; T0:=0; T1:=1;
      if not (ClipEdge(A.X-B.X,A.X+2) and ClipEdge(B.X-A.X,2-A.X) and
        ClipEdge(A.Y-B.Y,A.Y+2) and ClipEdge(B.Y-A.Y,2-A.Y) and
        ClipEdge(A.Z-B.Z,A.Z+2) and ClipEdge(B.Z-A.Z,2-A.Z)) then Continue;
      Q1:=Interpolate(T0); Q2:=Interpolate(T1);
      L:=Length(N.ShapeLines); SetLength(N.ShapeLines,L+1);
      SetLength(N.ShapeLines[L].Points,2);
      N.ShapeLines[L].Points[0]:=Q1; N.ShapeLines[L].Points[1]:=Q2;
      SetLength(AIndices[ARow],2*(L+1));
      if T0<0.5 then AIndices[ARow][2*L]:=OldIndices[I]
        else AIndices[ARow][2*L]:=OldIndices[I+1];
      if T1<0.5 then AIndices[ARow][2*L+1]:=OldIndices[I]
        else AIndices[ARow][2*L+1]:=OldIndices[I+1];
      IncludePoint(N.Bounds,Q1); IncludePoint(N.Bounds,Q2);
    end;
    if (Length(OldPoints)=1) and (Abs(OldPoints[0].X)<=2) and
      (Abs(OldPoints[0].Y)<=2) and (Abs(OldPoints[0].Z)<=2) then begin
      SetLength(N.ShapeLines,1); SetLength(N.ShapeLines[0].Points,1);
      N.ShapeLines[0].Points[0]:=OldPoints[0];
      SetLength(AIndices[ARow],1); AIndices[ARow][0]:=OldIndices[0];
      IncludePoint(N.Bounds,OldPoints[0]);
    end;
  end;

begin
  Result:=T3dScene.Create;
  try
    XR:=AxisRange(AData,0); YR:=AxisRange(AData,1); ZR:=AxisRange(AData,2);
    if (FManualAxes) and ((XR.Max<=XR.Min) or (YR.Max<=YR.Min) or (ZR.Max<=ZR.Min)) then
      raise EArgumentException.Create('Manual axis maximum is below the new data minimum');
    N:=T3dNode.Create;
    try
      N.Id:=Result.NextNodeId; N.Name:='Plot grid'; N.Kind:=nkShape;
      N.HasColorOverride:=True; N.HasRenderOverride:=True;
      N.ColorOverride.R:=150; N.ColorOverride.G:=150; N.ColorOverride.B:=150;
      SetIdentity(N.LocalTransform); SetIdentity(N.WorldTransform);
      { Boundary is present even for constant/single-coordinate axes. }
      Line(Vector3d(2,-2,-2),Vector3d(2,-2,2));
      Line(Vector3d(-2,-2,2),Vector3d(2,-2,2));
      Line(Vector3d(-2,2,-2),Vector3d(2,2,-2));
      Line(Vector3d(2,-2,-2),Vector3d(2,2,-2));
      if CalculatePlotTicks(XR.Min,XR.Max,500,Ticks,Step) then
        for I:=0 to High(Ticks) do if Ticks[I].Major then begin
          Coord:=Scale(Ticks[I].Value,XR);
          Line(Vector3d(Coord,-2,-2),Vector3d(Coord,-2,2));
          Line(Vector3d(Coord,-2,-2),Vector3d(Coord,2,-2));
        end;
      if CalculatePlotTicks(YR.Min,YR.Max,350,Ticks,Step) then
        for I:=0 to High(Ticks) do if Ticks[I].Major then begin
          Coord:=Scale(Ticks[I].Value,YR);
          Line(Vector3d(-2,Coord,-2),Vector3d(2,Coord,-2));
        end;
      if CalculatePlotTicks(ZR.Min,ZR.Max,500,Ticks,Step) then
        for I:=0 to High(Ticks) do if Ticks[I].Major then begin
          Coord:=Scale(Ticks[I].Value,ZR);
          Line(Vector3d(-2,-2,Coord),Vector3d(2,-2,Coord));
          Line(Vector3d(-2,-2,Coord),Vector3d(-2,2,Coord));
        end;
      Result.AddNode(N); N:=nil;
    finally N.Free end;
    Count:=Min(AData.XCount,FMaxPointsPerLine);
    SetLength(AIndices,AData.ZCount);
    for J:=0 to AData.ZCount-1 do begin
      N:=T3dNode.Create;
      try
        N.Id:=Result.NextNodeId; N.Kind:=nkShape;
        N.Name:='Plot row '+IntToStr(J);
        C:=ColorToRGB(FLineColor); N.HasColorOverride:=True;
        N.HasRenderOverride:=True;
        N.ColorOverride.R:=C and $FF; N.ColorOverride.G:=(C shr 8) and $FF;
        N.ColorOverride.B:=(C shr 16) and $FF;
        SetIdentity(N.LocalTransform); SetIdentity(N.WorldTransform);
        SetLength(N.ShapeLines,1);
        SetLength(N.ShapeLines[0].Points,Count*2); P:=0;
        SetLength(AIndices[J],Count*2);
        for B:=0 to Count-1 do begin
          First:=Int64(B)*AData.XCount div Count;
          Last:=Int64(B+1)*AData.XCount div Count-1;
          MinI:=First; MaxI:=First;
          for K:=First+1 to Last do begin
            if AData.Values[K,J]<AData.Values[MinI,J] then MinI:=K;
            if AData.Values[K,J]>AData.Values[MaxI,J] then MaxI:=K;
          end;
          if MinI<=MaxI then begin
            Vertex(MinI,J); if MaxI<>MinI then Vertex(MaxI,J);
          end else begin
            Vertex(MaxI,J); Vertex(MinI,J);
          end;
        end;
        SetLength(N.ShapeLines[0].Points,P);
        SetLength(AIndices[J],P);
        if FManualAxes then ClipPlotRow(J);
        Result.AddNode(N); N:=nil;
      finally N.Free end;
    end;
    { Axis edges are separate from the neutral grid so their colours and
      their label colours communicate the same coordinate. }
    for I:=0 to 2 do begin
      N:=T3dNode.Create;
      try
        N.Id:=Result.NextNodeId; N.Kind:=nkShape;
        N.Name:='Plot axis '+IntToStr(I);
        N.HasColorOverride:=True; N.HasRenderOverride:=True;
        case I of
          0: C:=PlotXAxisColor;
          1: C:=PlotYAxisColor;
        else C:=PlotZAxisColor end;
        N.ColorOverride.R:=C and $FF;
        N.ColorOverride.G:=(C shr 8) and $FF;
        N.ColorOverride.B:=(C shr 16) and $FF;
        SetIdentity(N.LocalTransform); SetIdentity(N.WorldTransform);
        case I of
          0: Line(Vector3d(-2,-2,-2),Vector3d(2,-2,-2));
          1: Line(Vector3d(-2,-2,-2),Vector3d(-2,2,-2));
          2: Line(Vector3d(-2,-2,-2),Vector3d(-2,-2,2));
        end;
        Result.AddNode(N); N:=nil;
      finally N.Free end;
    end;
    Result.RecalculateBounds;
  except
    Result.Free;
    raise;
  end;
end;

procedure T3dPlotWidget.ApplyPrimaryVisibility;
var I:Integer; N:T3dNode;
begin
  if Scene=nil then Exit;
  for I:=0 to High(FVertexIndices) do begin
    N:=Scene.FindNode('Plot row '+IntToStr(I)); if N<>nil then N.Hidden:=not FPrimaryPlotVisible;
  end;
  N:=Scene.FindNode('Plot cursor fills'); if N<>nil then N.Hidden:=not FPrimaryPlotVisible;
  N:=Scene.FindNode('Plot cursor intersections'); if N<>nil then N.Hidden:=not FPrimaryPlotVisible;
end;

procedure T3dPlotWidget.SetPrimaryPlotVisible(AVisible:Boolean);
begin FPrimaryPlotVisible:=AVisible; ApplyPrimaryVisibility; MarkDirty end;

procedure T3dPlotWidget.ClearAdditionalPlots;
begin
  FAdditionalPlots.Clear;
  RebuildAdditionalPlots;
end;

procedure T3dPlotWidget.AddAdditionalPlot(AData:T3dPlotData);
var D:T3dPlotData; X,Z,V:array of Double; I,J:Integer;
begin
  if (AData=nil) or (AData.XCount=0) or (AData.ZCount=0) then Exit;
  SetLength(X,AData.XCount); SetLength(Z,AData.ZCount); SetLength(V,Length(X)*Length(Z));
  for I:=0 to High(X) do X[I]:=AData.X[I];
  for J:=0 to High(Z) do begin Z[J]:=AData.Z[J]; for I:=0 to High(X) do V[J*Length(X)+I]:=AData.Values[I,J] end;
  D:=T3dPlotData.Create;
  try D.SetData(X,Z,V); FAdditionalPlots.Add(D); D:=nil finally D.Free end;
  RebuildAdditionalPlots;
end;

procedure T3dPlotWidget.RebuildAdditionalPlots;
var I,J,K,L,B,Count,H:Integer; D:T3dPlotData; N:T3dNode; RX,RY,RZ:TPlotRange;
    A,P,Q:T3dVector; T0,T1,U,T,Value:Double; C:LongInt; Cuts:array of Double;
  function Sc(V:Double; const R:TPlotRange):Single;
  begin if R.Max<=R.Min then Exit(0); Result:=-2+4*(V-R.Min)/(R.Max-R.Min) end;
  function Edge(AP,AQ:Double):Boolean;
  begin
    if Abs(AP)<1e-30 then Exit(AQ>=0);
    U:=AQ/AP;
    if AP<0 then begin if U>T1 then Exit(False); if U>T0 then T0:=U end
    else begin if U<T0 then Exit(False); if U<T1 then T1:=U end;
    Result:=True;
  end;
  procedure AddPoint(const Pt:T3dVector);
  var H:Integer;
  begin
    H:=Length(N.ShapeLines[L].Points); SetLength(N.ShapeLines[L].Points,H+1);
    SetLength(N.ShapeLines[L].Colors,H+1); N.ShapeLines[L].Points[H]:=Pt;
    if Assigned(FColorMapper) then begin
      Value:=RY.Min+(Pt.Y+2)*(RY.Max-RY.Min)/4; C:=ColorToRGB(FColorMapper(Value));
    end else C:=ColorToRGB(FLineColor);
    N.ShapeLines[L].Colors[H].R:=C and $FF; N.ShapeLines[L].Colors[H].G:=(C shr 8) and $FF; N.ShapeLines[L].Colors[H].B:=(C shr 16) and $FF;
    IncludePoint(N.Bounds,Pt);
  end;
begin
  if Scene=nil then Exit;
  for I:=High(Scene.Nodes) downto 0 do
    if (Scene.Nodes[I]<>nil) and (Copy(Scene.Nodes[I].Name,1,16)='Additional plot ') then Scene.RemoveNode(Scene.Nodes[I].Id);
  if (FData=nil) or (FData.XCount=0) then begin MarkDirty; Exit end;
  RX:=ViewXRange; RY:=ViewYRange; RZ:=ViewZRange;
  for I:=0 to FAdditionalPlots.Count-1 do begin
    D:=T3dPlotData(FAdditionalPlots[I]); N:=T3dNode.Create;
    try
      N.Id:=Scene.NextNodeId; N.Name:='Additional plot '+IntToStr(I); N.Kind:=nkShape; N.HasRenderOverride:=True;
      SetIdentity(N.LocalTransform); SetIdentity(N.WorldTransform);
      for J:=0 to D.ZCount-1 do begin
        if (D.Z[J]<RZ.Min) or (D.Z[J]>RZ.Max) then Continue;
        for K:=0 to D.XCount-2 do begin
          A:=Vector3d(Sc(D.X[K],RX),Sc(D.Values[K,J],RY),Sc(D.Z[J],RZ));
          P:=Vector3d(Sc(D.X[K+1],RX),Sc(D.Values[K+1,J],RY),Sc(D.Z[J],RZ));
          T0:=0; T1:=1;
          if not (Edge(A.X-P.X,A.X+2) and Edge(P.X-A.X,2-A.X) and Edge(A.Y-P.Y,A.Y+2) and Edge(P.Y-A.Y,2-A.Y)) then Continue;
          Q:=Vector3d(A.X+(P.X-A.X)*T0,A.Y+(P.Y-A.Y)*T0,A.Z);
          L:=Length(N.ShapeLines); SetLength(N.ShapeLines,L+1); AddPoint(Q);
          SetLength(Cuts,Length(FColorBreakpoints)); Count:=0;
          if P.Y<>A.Y then for B:=0 to High(FColorBreakpoints) do begin
            T:=(Sc(FColorBreakpoints[B],RY)-A.Y)/(P.Y-A.Y);
            if (T>T0) and (T<T1) then begin Cuts[Count]:=T; Inc(Count) end;
          end;
          for B:=1 to Count-1 do begin H:=B; while (H>0) and (Cuts[H]<Cuts[H-1]) do begin T:=Cuts[H]; Cuts[H]:=Cuts[H-1]; Cuts[H-1]:=T; Dec(H) end end;
          for B:=0 to Count-1 do begin T:=Cuts[B]; Q:=Vector3d(A.X+(P.X-A.X)*T,A.Y+(P.Y-A.Y)*T,A.Z); AddPoint(Q) end;
          Q:=Vector3d(A.X+(P.X-A.X)*T1,A.Y+(P.Y-A.Y)*T1,A.Z); AddPoint(Q);
        end;
      end;
      Scene.AddNode(N); N:=nil;
    finally N.Free end;
  end;
  MarkDirty;
end;

procedure T3dPlotWidget.SetData(const AX, AZ, AValues: array of Double);
var D: T3dPlotData; S: T3dScene; Indices: TPlotIndexRows; OldManual: Boolean;
begin
  D:=T3dPlotData.Create;
  try
    D.SetData(AX,AZ,AValues);
    OldManual:=FManualAxes;
    FManualAxes:=False;
    try S:=BuildScene(D,Indices) except FManualAxes:=OldManual; raise end;
    try
      { Preserve Data object identity for dependent views. Both SetData calls
        validate and copy before changing their target. }
      FData.SetData(AX,AZ,AValues);
      ReplaceScene(S); S:=nil;
      FVertexIndices:=Indices; RefreshPlotColors;
      FEmptyNeedsFit:=False;
      FFlags:=nil;
      FPlotCursor:=FData.CursorByIndex(0,0);
      UpdateCursorGeometry;
      FitScene;
    finally S.Free end;
  finally D.Free end;
  if Assigned(FOnCursorChanged) then FOnCursorChanged(Self);
end;

procedure T3dPlotWidget.ClearPlot;
var S: T3dScene;
begin
  FManualAxes:=False;
  S:=BuildEmptyScene;
  ReplaceScene(S);
  FData.Clear;
  FEmptyNeedsFit:=True;
  if (ClientWidth>40) and (ClientHeight>40) then begin
    FEmptyNeedsFit:=False;
    FitScene;
  end;
  FVertexIndices:=nil;
  FFlags:=nil;
  FillChar(FPlotCursor,SizeOf(FPlotCursor),0);
end;

procedure T3dPlotWidget.AddFlag;
begin
  if (FData=nil) or (FData.XCount=0) then Exit;
  SetLength(FFlags,Length(FFlags)+1);
  FFlags[High(FFlags)]:=FPlotCursor;
  MarkDirty;
end;

procedure T3dPlotWidget.ClearFlags;
begin
  FFlags:=nil;
  MarkDirty;
end;

procedure T3dPlotWidget.RemoveLastFlag;
begin
  if Length(FFlags)=0 then Exit;
  SetLength(FFlags,Length(FFlags)-1);
  MarkDirty;
end;

function T3dPlotWidget.FlagCount: Integer;
begin
  Result:=Length(FFlags);
end;

procedure T3dPlotWidget.SetColorBreakpoints(const Values:array of Double);
var I:Integer;
begin
  SetLength(FColorBreakpoints,Length(Values));
  for I:=0 to High(Values) do FColorBreakpoints[I]:=Values[I];
end;

procedure T3dPlotWidget.RefreshPlotColors;
var I,J,K,B,TCount,L,Capacity,WriteIndex:Integer; N:T3dNode; R:TPlotRange; V,V0,V1,T,Swap:Double;
    C:LongInt; P,Q,Mid:T3dVector; Fractions:array of Double;
  procedure AddPoint(const APoint:T3dVector);
  var Index:Integer;
  begin
    Index:=WriteIndex; Inc(WriteIndex);
    N.ShapeLines[J].RenderPoints[Index]:=APoint;
    V:=R.Min+(APoint.Y+2)*(R.Max-R.Min)/4;
    C:=ColorToRGB(FColorMapper(V));
    N.ShapeLines[J].RenderColors[Index].R:=C and $FF;
    N.ShapeLines[J].RenderColors[Index].G:=(C shr 8) and $FF;
    N.ShapeLines[J].RenderColors[Index].B:=(C shr 16) and $FF;
  end;
begin
  if (FData=nil) or (FData.XCount=0) or (Scene=nil) then Exit;
  R:=ViewYRange;
  for I:=0 to High(FVertexIndices) do begin
    if I+1>High(Scene.Nodes) then Break;
    N:=Scene.Nodes[I+1];
    for J:=0 to High(N.ShapeLines) do begin
      N.ShapeLines[J].RenderPoints:=nil; N.ShapeLines[J].RenderColors:=nil;
      if not Assigned(FColorMapper) then begin N.ShapeLines[J].Colors:=nil; Continue end;
      Capacity:=Length(N.ShapeLines[J].Points);
      for K:=1 to High(N.ShapeLines[J].Points) do begin
        V0:=R.Min+(N.ShapeLines[J].Points[K-1].Y+2)*(R.Max-R.Min)/4;
        V1:=R.Min+(N.ShapeLines[J].Points[K].Y+2)*(R.Max-R.Min)/4;
        for B:=0 to High(FColorBreakpoints) do
          if (FColorBreakpoints[B]>Min(V0,V1)) and (FColorBreakpoints[B]<Max(V0,V1)) then Inc(Capacity);
      end;
      SetLength(N.ShapeLines[J].RenderPoints,Capacity);
      SetLength(N.ShapeLines[J].RenderColors,Capacity); WriteIndex:=0;
      SetLength(N.ShapeLines[J].Colors,Length(N.ShapeLines[J].Points));
      for K:=0 to High(N.ShapeLines[J].Points) do begin
        P:=N.ShapeLines[J].Points[K];
        V:=R.Min+(P.Y+2)*(R.Max-R.Min)/4; C:=ColorToRGB(FColorMapper(V));
        N.ShapeLines[J].Colors[K].R:=C and $FF; N.ShapeLines[J].Colors[K].G:=(C shr 8) and $FF;
        N.ShapeLines[J].Colors[K].B:=(C shr 16) and $FF;
        if K>0 then begin
          Q:=N.ShapeLines[J].Points[K-1]; V0:=R.Min+(Q.Y+2)*(R.Max-R.Min)/4; V1:=V;
          TCount:=0; SetLength(Fractions,Length(FColorBreakpoints));
          if V1<>V0 then for B:=0 to High(FColorBreakpoints) do begin
            T:=(FColorBreakpoints[B]-V0)/(V1-V0);
            if (T>0) and (T<1) then begin Fractions[TCount]:=T; Inc(TCount) end;
          end;
          for B:=1 to TCount-1 do begin L:=B; while (L>0) and (Fractions[L]<Fractions[L-1]) do begin Swap:=Fractions[L]; Fractions[L]:=Fractions[L-1]; Fractions[L-1]:=Swap; Dec(L) end end;
          for B:=0 to TCount-1 do begin
            T:=Fractions[B]; Mid.X:=Q.X+(P.X-Q.X)*T; Mid.Y:=Q.Y+(P.Y-Q.Y)*T; Mid.Z:=Q.Z+(P.Z-Q.Z)*T; AddPoint(Mid);
          end;
        end;
        AddPoint(P);
      end;
    end;
  end;
  RebuildAdditionalPlots; ApplyPrimaryVisibility;
  MarkDirty;
end;

function T3dPlotWidget.CursorHit(X,Y: Integer): Integer;
var V:T3dViewport; Cam:T3dOrbitCamera; A,B:T3dPoint; DA,DB,DX,DY,L2,T,D,Best:Single;
    RX,RZ:TPlotRange; WX,WZ,Q:Single; I:Integer;
  function Coord(Value:Double; const R:TPlotRange):Single;
  begin if R.Max<=R.Min then Result:=0 else Result:=-2+4*(Value-R.Min)/(R.Max-R.Min) end;
  procedure Test(const P1,P2:T3dVector; Plane:Integer);
  begin
    if not ProjectWorldToScreen(P1,Cam,V,A,DA) or not ProjectWorldToScreen(P2,Cam,V,B,DB) then Exit;
    DX:=B.X-A.X; DY:=B.Y-A.Y; L2:=DX*DX+DY*DY;
    if L2>1e-12 then T:=EnsureRange(((X-A.X)*DX+(Y-A.Y)*DY)/L2,0,1) else T:=0;
    D:=Sqr(X-(A.X+T*DX))+Sqr(Y-(A.Y+T*DY));
    if D<Best then begin Best:=D; Result:=Plane end;
  end;
begin
  Result:=0; Best:=49;
  if (FData=nil) or (FData.XCount=0) then Exit;
  RX:=ViewXRange; RZ:=ViewZRange; WX:=Coord(FPlotCursor.X,RX); WZ:=Coord(FPlotCursor.Z,RZ);
  V.Width:=RenderWidth; V.Height:=RenderHeight;
  if (V.Width<=0) or (V.Height<=0) then Exit;
  Cam:=CurrentOrbitCamera;
  for I:=0 to 4 do begin
    Q:=-2+I;
    if (WX>=-2) and (WX<=2) then begin
      Test(Vector3d(WX,Q,-2),Vector3d(WX,Q,2),1);
      Test(Vector3d(WX,-2,Q),Vector3d(WX,2,Q),1);
    end;
    if (WZ>=-2) and (WZ<=2) then begin
      Test(Vector3d(Q,-2,WZ),Vector3d(Q,2,WZ),2);
      Test(Vector3d(-2,Q,WZ),Vector3d(2,Q,WZ),2);
    end;
  end;
end;

procedure T3dPlotWidget.WMGetDlgCode(var Msg:TLMNoParams);
begin
  Msg.Result:=DLGC_WANTARROWS;
end;

procedure T3dPlotWidget.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if Key=VK_ESCAPE then begin
    FSelectedPlane:=0; UpdateCursorGeometry;
    FCursorDrag:=False; FCursorDragStarted:=False;
    if MouseCapture then MouseCapture:=False;
    FShiftPan:=False; FCtrlRotate:=False;
    if FRightPan then FSuppressContextPopup:=True;
    FRightPan:=False; SetInputMode(imSelect);
    Key:=0; Exit;
  end;
  if (Key in [VK_LEFT,VK_RIGHT]) and (Shift=[]) and (FSelectedPlane<>0) and
     (FData<>nil) and (FData.XCount>0) and (FData.ZCount>0) then begin
    if FSelectedPlane=1 then begin
      if Key=VK_LEFT then SetPlotCursorByIndex(Max(0,FPlotCursor.XIndex-1),FPlotCursor.ZIndex)
      else SetPlotCursorByIndex(Min(FData.XCount-1,FPlotCursor.XIndex+1),FPlotCursor.ZIndex);
    end else begin
      if Key=VK_LEFT then SetPlotCursorByIndex(FPlotCursor.XIndex,Max(0,FPlotCursor.ZIndex-1))
      else SetPlotCursorByIndex(FPlotCursor.XIndex,Min(FData.ZCount-1,FPlotCursor.ZIndex+1));
    end;
    Key:=0; Exit;
  end;
  if (Key=VK_CONTROL) and not FCtrlRotate and not FRightPan then begin
    FCtrlPreviousMode:=InputMode; FCtrlRotate:=True; SetInputMode(imRotate);
  end;
  if (Key=VK_SHIFT) and not FCursorDrag and not FRightPan and not FShiftPan and not (ssCtrl in Shift) then begin
    FPreviousInputMode:=InputMode; FShiftPan:=True; SetInputMode(imPan);
  end;
  inherited KeyDown(Key,Shift);
end;

procedure T3dPlotWidget.KeyUp(var Key: Word; Shift: TShiftState);
begin
  if (Key=VK_CONTROL) and FCtrlRotate then begin
    inherited KeyUp(Key,Shift);
    FCtrlRotate:=False; SetInputMode(FCtrlPreviousMode);
    Exit;
  end;
  if (Key=VK_SHIFT) and FShiftPan and not FRightPan then begin
    FShiftPan:=False; SetInputMode(FPreviousInputMode);
  end;
  inherited KeyUp(Key,Shift);
end;

procedure T3dPlotWidget.DoExit;
begin
  FCursorDrag:=False; FCursorDragStarted:=False;
  if FCtrlRotate then begin FCtrlRotate:=False; SetInputMode(FCtrlPreviousMode) end;
  if FRightPan then begin FRightPan:=False; SetInputMode(FRightPanPreviousMode) end;
  if FShiftPan then begin FShiftPan:=False; SetInputMode(FPreviousInputMode) end;
  inherited DoExit;
end;

procedure T3dPlotWidget.DoContextPopup(MousePos:TPoint; var Handled:Boolean);
begin
  if FSuppressContextPopup or (FRightPan and FRightPanMoved) then begin
    FSuppressContextPopup:=False; Handled:=True; Exit;
  end;
  inherited DoContextPopup(MousePos,Handled);
end;

procedure T3dPlotWidget.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  if Button=mbRight then begin
    FSuppressContextPopup:=False;
    if not FCursorDrag and not FRightPan then begin
      FRightPanPreviousMode:=InputMode; FRightPan:=True; FRightPanMoved:=False;
      FRightPanX:=X; FRightPanY:=Y; SetInputMode(imPan);
      inherited MouseDown(Button,Shift-[ssCtrl],X,Y);
    end;
    Exit;
  end;
  FCursorPlane:=0;
  if (Button=mbLeft) and ((InputMode=imSelect) or (FShiftPan and (FPreviousInputMode=imSelect))) and (Shift*[ssCtrl,ssAlt]=[]) then FCursorPlane:=CursorHit(X,Y);
  if FCursorPlane<>0 then begin
    FSelectedPlane:=FCursorPlane; UpdateCursorGeometry;
    if CanFocus then SetFocus;
    if FShiftPan then begin FShiftPan:=False; SetInputMode(FPreviousInputMode) end;
    FCursorDrag:=True; FCursorDragStarted:=False;
    FClickX:=X; FClickY:=Y;
    if FCursorPlane=1 then FDragStartIndex:=FPlotCursor.XIndex else FDragStartIndex:=FPlotCursor.ZIndex;
    MouseCapture:=True;
    Exit;
  end;
  if (Button=mbLeft) and (ssShift in Shift) and not (ssCtrl in Shift) and not FShiftPan then begin
    FPreviousInputMode:=InputMode; FShiftPan:=True; SetInputMode(imPan);
  end;
  inherited MouseDown(Button,Shift,X,Y);
end;

procedure T3dPlotWidget.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  if FRightPan and (Button=mbRight) then begin
    if (Abs(X-FRightPanX)>3) or (Abs(Y-FRightPanY)>3) then FRightPanMoved:=True;
    inherited MouseUp(Button,Shift-[ssCtrl],X,Y);
    FSuppressContextPopup:=FRightPanMoved; FRightPan:=False;
    if FShiftPan and not (ssShift in Shift) then begin
      FShiftPan:=False; SetInputMode(FPreviousInputMode);
    end else SetInputMode(FRightPanPreviousMode);
    Exit;
  end;
  if FCursorDrag and (Button=mbLeft) then begin
    FCursorDrag:=False; FCursorDragStarted:=False; MouseCapture:=False; Exit;
  end;
  inherited MouseUp(Button,Shift,X,Y);
  if FShiftPan and not (ssShift in Shift) then begin
    FShiftPan:=False; SetInputMode(FPreviousInputMode);
  end;
end;

procedure T3dPlotWidget.MouseMove(Shift: TShiftState; X, Y: Integer);
var IX, IZ, K: Integer; V:T3dViewport; Cam:T3dOrbitCamera; A,B:T3dPoint;
    DA,DB,DX,DY,L2,Value,Best,Dist:Single; R:TPlotRange;
    CachedL,CachedH:Integer; CachedExtreme:Boolean;
  function Extreme(Index,Count:Integer):Boolean;
  var L,H:Integer; Cur,LV,HV:Double;
    function Sample(AIndex:Integer):Double;
    begin
      if FCursorPlane=1 then Result:=FData.Values[AIndex,FPlotCursor.ZIndex]
      else Result:=FData.Values[FPlotCursor.XIndex,AIndex];
    end;
  begin
    if (Index>=CachedL) and (Index<=CachedH) then Exit(CachedExtreme);
    Cur:=Sample(Index); L:=Index-1; H:=Index+1;
    while (L>=0) and (Sample(L)=Cur) do Dec(L);
    while (H<Count) and (Sample(H)=Cur) do Inc(H);
    CachedL:=L+1; CachedH:=H-1;
    if (L<0) and (H>=Count) then Result:=False
    else if L<0 then Result:=Cur<>Sample(H)
    else if H>=Count then Result:=Cur<>Sample(L)
    else begin
      LV:=Sample(L); HV:=Sample(H);
      Result:=((Cur>LV) and (Cur>HV)) or ((Cur<LV) and (Cur<HV));
    end;
    CachedExtreme:=Result;
  end;
begin
  if FRightPan then begin
    if (Abs(X-FRightPanX)>3) or (Abs(Y-FRightPanY)>3) then FRightPanMoved:=True;
    inherited MouseMove(Shift-[ssCtrl],X,Y); Exit;
  end;
  if FCursorDrag then begin
    if (Abs(X-FClickX)>4) or (Abs(Y-FClickY)>4) then FCursorDragStarted:=True;
    if FCursorDragStarted then begin
      V.Width:=RenderWidth; V.Height:=RenderHeight; Cam:=CurrentOrbitCamera;
      if FCursorPlane=1 then begin
        R:=ViewXRange;
        if not ProjectWorldToScreen(Vector3d(-2,0,0),Cam,V,A,DA) or
           not ProjectWorldToScreen(Vector3d(2,0,0),Cam,V,B,DB) then Exit;
        Value:=FData.X[FDragStartIndex];
      end else begin
        R:=ViewZRange;
        if not ProjectWorldToScreen(Vector3d(0,0,-2),Cam,V,A,DA) or
           not ProjectWorldToScreen(Vector3d(0,0,2),Cam,V,B,DB) then Exit;
        Value:=FData.Z[FDragStartIndex];
      end;
      DX:=B.X-A.X; DY:=B.Y-A.Y; L2:=DX*DX+DY*DY;
      if L2>1e-12 then Value:=Value+((X-FClickX)*DX+(Y-FClickY)*DY)/L2*(R.Max-R.Min);
      Best:=MaxSingle; IX:=FPlotCursor.XIndex; IZ:=FPlotCursor.ZIndex;
      CachedL:=-1; CachedH:=-1; CachedExtreme:=False;
      if FCursorPlane=1 then begin
        for K:=0 to FData.XCount-1 do begin
          if (ssShift in Shift) and not Extreme(K,FData.XCount) then Continue;
          Dist:=Abs(FData.X[K]-Value); if Dist<Best then begin Best:=Dist; IX:=K end;
        end;
      end else begin
        for K:=0 to FData.ZCount-1 do begin
          if (ssShift in Shift) and not Extreme(K,FData.ZCount) then Continue;
          Dist:=Abs(FData.Z[K]-Value); if Dist<Best then begin Best:=Dist; IZ:=K end;
        end;
      end;
      if (IX<>FPlotCursor.XIndex) or (IZ<>FPlotCursor.ZIndex) then SetPlotCursorByIndex(IX,IZ);
    end;
    Exit;
  end;
  inherited MouseMove(Shift,X,Y);
  if (InputMode=imSelect) and (Shift*[ssLeft,ssRight,ssMiddle,ssCtrl,ssAlt,ssShift]=[]) then
    case CursorHit(X,Y) of
      1: Cursor:=crSizeWE;
      2: Cursor:=crSizeNS;
    else Cursor:=crDefault end;
end;

function T3dPlotWidget.PickSample(X, Y: Integer; out AXIndex, AZIndex: Integer; MaxDistance: Single): Boolean;
var
  V: T3dViewport; C: T3dOrbitCamera; N: T3dNode;
  A, B: T3dPoint; DA, DB, DX, DY, L2, T, D2, Depth, BestD2, BestDepth: Single;
  Row, I, LineIndex, IndexOffset, BestVertex: Integer; PrevValid, Valid: Boolean;
begin
  Result:=False; AXIndex:=-1; AZIndex:=-1;
  V.Width:=RenderWidth; V.Height:=RenderHeight;
  if (V.Width<=0) or (V.Height<=0) then Exit;
  C:=CurrentOrbitCamera; BestD2:=Sqr(MaxDistance); BestDepth:=MaxSingle;
  for Row:=0 to High(FVertexIndices) do begin
    if Row+1>High(Scene.Nodes) then Break;
    N:=Scene.Nodes[Row+1];
    if (N=nil) or (Length(N.ShapeLines)=0) then Continue;
    IndexOffset:=0;
    for LineIndex:=0 to High(N.ShapeLines) do begin
    PrevValid:=False;
    for I:=0 to High(N.ShapeLines[LineIndex].Points) do begin
      if IndexOffset+I>High(FVertexIndices[Row]) then Break;
      Valid:=ProjectWorldToScreen(N.ShapeLines[LineIndex].Points[I],C,V,B,DB);
      if Valid then begin
        if PrevValid then begin
          DX:=B.X-A.X; DY:=B.Y-A.Y; L2:=DX*DX+DY*DY;
          if L2>1e-12 then T:=EnsureRange(((X-A.X)*DX+(Y-A.Y)*DY)/L2,0,1)
          else T:=0;
          D2:=Sqr(X-(A.X+DX*T))+Sqr(Y-(A.Y+DY*T));
          Depth:=DA+(DB-DA)*T;
          if T<0.5 then BestVertex:=I-1 else BestVertex:=I;
        end else begin
          D2:=Sqr(X-B.X)+Sqr(Y-B.Y); Depth:=DB; BestVertex:=I;
        end;
        if (D2<BestD2-0.01) or ((Abs(D2-BestD2)<=0.01) and (Depth<BestDepth)) then begin
          BestD2:=D2; BestDepth:=Depth; AXIndex:=FVertexIndices[Row][IndexOffset+BestVertex];
          AZIndex:=Row; Result:=True;
        end;
      end;
      PrevValid:=Valid; A:=B; DA:=DB;
    end;
    Inc(IndexOffset,Length(N.ShapeLines[LineIndex].Points));
    end;
  end;
end;

procedure T3dPlotWidget.SetPlotCursor(AX, AZ: Double);
begin
  FPlotCursor:=FData.CursorAt(AX,AZ);
  UpdateCursorGeometry;
  if Assigned(FOnCursorChanged) then FOnCursorChanged(Self);
end;

procedure T3dPlotWidget.SetPlotCursorByIndex(AXIndex, AZIndex: Integer);
begin
  FPlotCursor:=FData.CursorByIndex(AXIndex,AZIndex);
  UpdateCursorGeometry;
  if Assigned(FOnCursorChanged) then FOnCursorChanged(Self);
end;

procedure T3dPlotWidget.SetGradientLevelPreview(AValue:Double; AVisible:Boolean);
var N,Old:T3dNode; R:TPlotRange; Y,T:Single; I,L:Integer;
  procedure Line(const A,B:T3dVector);
  begin
    L:=Length(N.ShapeLines); SetLength(N.ShapeLines,L+1);
    SetLength(N.ShapeLines[L].Points,2);
    N.ShapeLines[L].Points[0]:=A; N.ShapeLines[L].Points[1]:=B;
    IncludePoint(N.Bounds,A); IncludePoint(N.Bounds,B);
  end;
begin
  Old:=Scene.FindNode('Gradient level preview');
  if Old<>nil then Scene.RemoveNode(Old.Id);
  if AVisible and (FData<>nil) and (FData.XCount>0) and not IsNan(AValue) and not IsInfinite(AValue) then begin
    R:=ViewYRange;
    if R.Max>R.Min then begin
      Y:=-2+4*(AValue-R.Min)/(R.Max-R.Min);
      if (Y>=-2) and (Y<=2) then begin
        N:=T3dNode.Create;
        try
          N.Id:=Scene.NextNodeId; N.Name:='Gradient level preview'; N.Kind:=nkShape;
          N.HasColorOverride:=True; N.HasRenderOverride:=True;
          N.ColorOverride.R:=220; N.ColorOverride.G:=120; N.ColorOverride.B:=0;
          SetIdentity(N.LocalTransform); SetIdentity(N.WorldTransform);
          for I:=0 to 4 do begin
            T:=-2+I;
            Line(Vector3d(T,Y,-2),Vector3d(T,Y,2));
            Line(Vector3d(-2,Y,T),Vector3d(2,Y,T));
          end;
          Scene.AddNode(N); N:=nil;
        finally N.Free end;
      end;
    end;
  end;
  MarkDirty;
end;

procedure T3dPlotWidget.UpdateCursorGeometry;
var N, Previous: T3dNode; X,Z: Single; R,RX,RY,RZ: TPlotRange; I,L: Integer; T: Single;
  function Scale(V: Double; const ARange: TPlotRange): Single;
  var Span: Double;
  begin
    Span:=ARange.Max-ARange.Min;
    if (Span<=0) or IsInfinite(Span) then Exit(0);
    Result:=-2+4*((V-ARange.Min)/Span);
  end;
  procedure Line(const A, B: T3dVector);
  begin
    L:=Length(N.ShapeLines); SetLength(N.ShapeLines,L+1);
    SetLength(N.ShapeLines[L].Points,2);
    N.ShapeLines[L].Points[0]:=A;
    N.ShapeLines[L].Points[1]:=B;
    IncludePoint(N.Bounds,A); IncludePoint(N.Bounds,B);
  end;
  procedure AddClipped(A,B:T3dVector);
  var T0,T1,P,Q,U:Double; A0,B0:T3dVector;
    function Edge(AP,AQ:Double):Boolean;
    begin
      if Abs(AP)<1e-30 then Exit(AQ>=0);
      U:=AQ/AP;
      if AP<0 then begin if U>T1 then Exit(False); if U>T0 then T0:=U end
      else begin if U<T0 then Exit(False); if U<T1 then T1:=U end;
      Result:=True;
    end;
  begin
    T0:=0; T1:=1;
    if not (Edge(A.X-B.X,A.X+2) and Edge(B.X-A.X,2-A.X) and
      Edge(A.Y-B.Y,A.Y+2) and Edge(B.Y-A.Y,2-A.Y) and
      Edge(A.Z-B.Z,A.Z+2) and Edge(B.Z-A.Z,2-A.Z)) then Exit;
    A0:=Vector3d(A.X+(B.X-A.X)*T0,A.Y+(B.Y-A.Y)*T0,A.Z+(B.Z-A.Z)*T0);
    B0:=Vector3d(A.X+(B.X-A.X)*T1,A.Y+(B.Y-A.Y)*T1,A.Z+(B.Z-A.Z)*T1);
    Line(A0,B0);
  end;
  procedure AddFill(A,B:T3dVector);
  var T0,T1,U,V,Swap:Double; Cuts:array[0..3] of Double; Count,J,K:Integer; P,Q:T3dVector;
    function Edge(AP,AQ:Double):Boolean;
    begin
      if Abs(AP)<1e-30 then Exit(AQ>=0);
      U:=AQ/AP;
      if AP<0 then begin if U>T1 then Exit(False); if U>T0 then T0:=U end
      else begin if U<T0 then Exit(False); if U<T1 then T1:=U end;
      Result:=True;
    end;
    function PointAt(TValue:Double):T3dVector;
    begin Result:=Vector3d(A.X+(B.X-A.X)*TValue,EnsureRange(A.Y+(B.Y-A.Y)*TValue,-2.0,2.0),A.Z+(B.Z-A.Z)*TValue) end;
  begin
    T0:=0; T1:=1;
    if not (Edge(A.X-B.X,A.X+2) and Edge(B.X-A.X,2-A.X) and
      Edge(A.Z-B.Z,A.Z+2) and Edge(B.Z-A.Z,2-A.Z)) then Exit;
    Count:=2; Cuts[0]:=T0; Cuts[1]:=T1;
    if Abs(B.Y-A.Y)>1e-30 then begin
      U:=(-2-A.Y)/(B.Y-A.Y); if (U>T0) and (U<T1) then begin Cuts[Count]:=U; Inc(Count) end;
      U:=(2-A.Y)/(B.Y-A.Y); if (U>T0) and (U<T1) then begin Cuts[Count]:=U; Inc(Count) end;
    end;
    for J:=1 to Count-1 do begin K:=J; while (K>0) and (Cuts[K]<Cuts[K-1]) do begin Swap:=Cuts[K]; Cuts[K]:=Cuts[K-1]; Cuts[K-1]:=Swap; Dec(K) end end;
    for J:=0 to Count-2 do begin
      V:=(Cuts[J]+Cuts[J+1])/2;
      if A.Y+(B.Y-A.Y)*V<=-2 then Continue;
      P:=PointAt(Cuts[J]); Q:=PointAt(Cuts[J+1]); Line(P,Q);
    end;
  end;
  function At(AX,AZ:Integer):T3dVector;
  begin Result:=Vector3d(Scale(FData.X[AX],RX),Scale(FData.Values[AX,AZ],RY),Scale(FData.Z[AZ],RZ)) end;
begin
  if (FData=nil) or (FData.XCount=0) then Exit;
  R:=ViewXRange; X:=Scale(FPlotCursor.X,R);
  R:=ViewZRange; Z:=Scale(FPlotCursor.Z,R);
  N:=T3dNode.Create;
  try
    N.Id:=Scene.NextNodeId; N.Name:='Plot cursor'; N.Kind:=nkShape;
    N.HasColorOverride:=True; N.HasRenderOverride:=True;
    N.ColorOverride.R:=200; N.ColorOverride.G:=0; N.ColorOverride.B:=0;
    SetIdentity(N.LocalTransform); SetIdentity(N.WorldTransform);
    { Draw the selected X and Z section planes as two transparent wire grids.
      A plane outside the current axis range is hidden, never clamped. }
    if (X>=-2) and (X<=2) then
      for I:=0 to 4 do begin
        T:=-2+I;
        Line(Vector3d(X,T,-2),Vector3d(X,T,2));
        Line(Vector3d(X,-2,T),Vector3d(X,2,T));
      end;
    if (Z>=-2) and (Z<=2) then
      for I:=0 to 4 do begin
        T:=-2+I;
        Line(Vector3d(T,-2,Z),Vector3d(T,2,Z));
        Line(Vector3d(-2,T,Z),Vector3d(2,T,Z));
      end;
    if FSelectedPlane<>0 then begin
      for I:=0 to High(N.ShapeLines) do begin
        SetLength(N.ShapeLines[I].Colors,2);
        if ((FSelectedPlane=1) and (I<10) and (X>=-2) and (X<=2)) or
           ((FSelectedPlane=2) and (I>=Ord((X>=-2) and (X<=2))*10)) then begin
          N.ShapeLines[I].Colors[0].R:=255; N.ShapeLines[I].Colors[0].G:=130;
        end else begin
          N.ShapeLines[I].Colors[0].R:=200; N.ShapeLines[I].Colors[0].G:=0;
        end;
        N.ShapeLines[I].Colors[0].B:=0;
        N.ShapeLines[I].Colors[1]:=N.ShapeLines[I].Colors[0];
      end;
    end;
    Previous:=Scene.FindNode('Plot cursor');
    if Previous<>nil then Scene.RemoveNode(Previous.Id);
    Scene.AddNode(N); N:=nil;
    Previous:=Scene.FindNode('Plot cursor fills');
    if Previous<>nil then Scene.RemoveNode(Previous.Id);
    Previous:=Scene.FindNode('Plot cursor intersections');
    if Previous<>nil then Scene.RemoveNode(Previous.Id);
    RX:=ViewXRange; RY:=ViewYRange; RZ:=ViewZRange;
    N:=T3dNode.Create;
    N.Id:=Scene.NextNodeId; N.Name:='Plot cursor fills'; N.Kind:=nkShape;
    N.HasRenderOverride:=True; SetIdentity(N.LocalTransform); SetIdentity(N.WorldTransform);
    if (Z>=-2) and (Z<=2) then
      for I:=0 to FData.XCount-2 do AddFill(At(I,FPlotCursor.ZIndex),At(I+1,FPlotCursor.ZIndex));
    if (X>=-2) and (X<=2) then
      for I:=0 to FData.ZCount-2 do AddFill(At(FPlotCursor.XIndex,I),At(FPlotCursor.XIndex,I+1));
    Scene.AddNode(N); N:=nil;
    N:=T3dNode.Create;
    N.Id:=Scene.NextNodeId; N.Name:='Plot cursor intersections'; N.Kind:=nkShape;
    N.HasColorOverride:=True; N.HasRenderOverride:=True;
    N.ColorOverride.R:=0; N.ColorOverride.G:=0; N.ColorOverride.B:=0;
    SetIdentity(N.LocalTransform); SetIdentity(N.WorldTransform);
    if (Z>=-2) and (Z<=2) then
      for I:=0 to FData.XCount-2 do AddClipped(At(I,FPlotCursor.ZIndex),At(I+1,FPlotCursor.ZIndex));
    if (X>=-2) and (X<=2) then
      for I:=0 to FData.ZCount-2 do AddClipped(At(FPlotCursor.XIndex,I),At(FPlotCursor.XIndex,I+1));
    Scene.AddNode(N); N:=nil;
    ApplyPrimaryVisibility; MarkDirty;
  finally N.Free end;
end;

end.
