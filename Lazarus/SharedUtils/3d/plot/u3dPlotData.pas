unit u3dPlotData;

{$mode objfpc}{$H+}

interface

uses Classes, SysUtils, Math;

type
  TPlotDoubleArray = array of Double;
  TPlotRange = record
    Min, Max: Double;
  end;
  TPlotCursor = record
    XIndex, ZIndex: Integer;
    X, Y, Z: Double;
  end;

  { A rectangular sampled surface. Values are row-major: Z row, then X.
    The arrays are owned copies; X is strictly increasing and Z is
    nondecreasing. A repeated Z is selected at its first index. }
  T3dPlotData = class
  private
    FX, FZ, FValues: TPlotDoubleArray;
    FYRange: TPlotRange;
    function GetXCount: Integer;
    function GetZCount: Integer;
    function GetX(AIndex: Integer): Double;
    function GetZ(AIndex: Integer): Double;
    function GetValue(AXIndex, AZIndex: Integer): Double;
    procedure CheckIndices(AXIndex, AZIndex: Integer);
  public
    procedure Clear;
    procedure SetData(const AX, AZ, AValues: array of Double);
    function XRange: TPlotRange;
    function YRange: TPlotRange;
    function ZRange: TPlotRange;
    function CursorAt(AX, AZ: Double): TPlotCursor;
    function CursorByIndex(AXIndex, AZIndex: Integer): TPlotCursor;
    function SliceAtZ(AZIndex: Integer): TPlotDoubleArray;
    function SliceAtX(AXIndex: Integer): TPlotDoubleArray;
    property XCount: Integer read GetXCount;
    property ZCount: Integer read GetZCount;
    property X[AIndex: Integer]: Double read GetX;
    property Z[AIndex: Integer]: Double read GetZ;
    property Values[AXIndex, AZIndex: Integer]: Double read GetValue;
  end;

implementation

function Finite(AValue: Double): Boolean; inline;
begin
  Result := not IsNan(AValue) and not IsInfinite(AValue);
end;

function Nearest(const A: TPlotDoubleArray; AValue: Double): Integer;
var L, H, M, Selected: Integer;
begin
  L := 0;
  H := High(A);
  while L < H do
  begin
    M := L + (H-L) div 2;
    if A[M] < AValue then L := M+1 else H := M;
  end;
  if (L > 0) and (AValue-A[L-1] <= A[L]-AValue) then Dec(L);
  Selected := L;
  L := 0; H := Selected;
  while L < H do
  begin
    M := L + (H-L) div 2;
    if A[M] < A[Selected] then L := M+1 else H := M;
  end;
  Result := L;
end;

procedure T3dPlotData.Clear;
begin
  FX := nil;
  FZ := nil;
  FValues := nil;
  FYRange.Min := 0;
  FYRange.Max := 0;
end;

procedure T3dPlotData.SetData(const AX, AZ, AValues: array of Double);
var I: Integer; NX, NZ: TPlotDoubleArray; NV: TPlotDoubleArray; R: TPlotRange;
begin
  if (Length(AX) = 0) or (Length(AZ) = 0) then
    raise EArgumentException.Create('Plot axes must not be empty');
  if (Int64(Length(AX))*Length(AZ) <> Length(AValues)) then
    raise EArgumentException.Create('Plot values do not match axis sizes');
  for I := 0 to High(AX) do
    if not Finite(AX[I]) or ((I > 0) and (AX[I] <= AX[I-1])) then
      raise EArgumentException.Create('X coordinates must be finite and increasing');
  for I := 0 to High(AZ) do
    if not Finite(AZ[I]) or ((I > 0) and (AZ[I] < AZ[I-1])) then
      raise EArgumentException.Create('Z coordinates must be finite and nondecreasing');
  R.Min := AValues[0]; R.Max := R.Min;
  for I := 0 to High(AValues) do
  begin
    if not Finite(AValues[I]) then
      raise EArgumentException.Create('Plot values must be finite');
    if AValues[I] < R.Min then R.Min := AValues[I];
    if AValues[I] > R.Max then R.Max := AValues[I];
  end;
  SetLength(NX, Length(AX)); SetLength(NZ, Length(AZ));
  SetLength(NV, Length(AValues));
  for I := 0 to High(AX) do NX[I] := AX[I];
  for I := 0 to High(AZ) do NZ[I] := AZ[I];
  for I := 0 to High(AValues) do NV[I] := AValues[I];
  FX := NX; FZ := NZ; FValues := NV; FYRange := R;
end;

function T3dPlotData.GetXCount: Integer; begin Result := Length(FX); end;
function T3dPlotData.GetZCount: Integer; begin Result := Length(FZ); end;

function T3dPlotData.GetX(AIndex: Integer): Double;
begin
  if (AIndex < 0) or (AIndex >= XCount) then raise ERangeError.Create('X index');
  Result := FX[AIndex];
end;

function T3dPlotData.GetZ(AIndex: Integer): Double;
begin
  if (AIndex < 0) or (AIndex >= ZCount) then raise ERangeError.Create('Z index');
  Result := FZ[AIndex];
end;

procedure T3dPlotData.CheckIndices(AXIndex, AZIndex: Integer);
begin
  if (AXIndex < 0) or (AXIndex >= XCount) or
     (AZIndex < 0) or (AZIndex >= ZCount) then
    raise ERangeError.Create('Plot index out of range');
end;

function T3dPlotData.GetValue(AXIndex, AZIndex: Integer): Double;
begin
  CheckIndices(AXIndex, AZIndex);
  Result := FValues[AZIndex * XCount + AXIndex];
end;

function T3dPlotData.XRange: TPlotRange;
begin
  if XCount = 0 then raise EInvalidOpException.Create('Plot is empty');
  Result.Min := FX[0]; Result.Max := FX[High(FX)];
end;

function T3dPlotData.YRange: TPlotRange;
begin
  if XCount = 0 then raise EInvalidOpException.Create('Plot is empty');
  Result := FYRange;
end;

function T3dPlotData.ZRange: TPlotRange;
begin
  if ZCount = 0 then raise EInvalidOpException.Create('Plot is empty');
  Result.Min := FZ[0]; Result.Max := FZ[High(FZ)];
end;

function T3dPlotData.CursorByIndex(AXIndex, AZIndex: Integer): TPlotCursor;
begin
  CheckIndices(AXIndex, AZIndex);
  Result.XIndex := AXIndex; Result.ZIndex := AZIndex;
  Result.X := FX[AXIndex]; Result.Z := FZ[AZIndex];
  Result.Y := FValues[AZIndex*XCount+AXIndex];
end;

function T3dPlotData.CursorAt(AX, AZ: Double): TPlotCursor;
begin
  if (XCount = 0) or (ZCount = 0) then
    raise EInvalidOpException.Create('Plot is empty');
  if not Finite(AX) or not Finite(AZ) then
    raise EArgumentException.Create('Cursor coordinates must be finite');
  Result := CursorByIndex(Nearest(FX, AX), Nearest(FZ, AZ));
end;

function T3dPlotData.SliceAtZ(AZIndex: Integer): TPlotDoubleArray;
var I: Integer;
begin
  CheckIndices(0, AZIndex);
  Result := nil;
  SetLength(Result, XCount);
  for I := 0 to XCount-1 do Result[I] := FValues[AZIndex*XCount+I];
end;

function T3dPlotData.SliceAtX(AXIndex: Integer): TPlotDoubleArray;
var I: Integer;
begin
  CheckIndices(AXIndex, 0);
  Result := nil;
  SetLength(Result, ZCount);
  for I := 0 to ZCount-1 do Result[I] := FValues[I*XCount+AXIndex];
end;

end.
