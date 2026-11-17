unit uOglChartMappedTrend;
{$mode objfpc}{$H+}

{ Read-only, window-mapped chart series. The object owns its file and mapping;
  callers must keep the source file unchanged until Close. XY X values must be
  finite and nondecreasing. The format contract is little-endian R4 Y or R8 XY. }
interface
uses Classes, SysUtils, Math, fpjson, uOglChartTrend, uOglChartDrawObj;

type
  cMappedTrend = class(cBaseTrend)
  private
    FFile:TFileStream;
    FFileName:string;
    FCount,FOffset,FFileSize,FViewStart:Int64;
    FView:Pointer;
    FViewSize,FGranularity:SizeUInt;
    FX0,FDX:Double;
    FRegular:Boolean;
    FLineWidth:Single;
    FStipplePattern:Word;
    {$IFDEF WINDOWS} FMapping:THandle; {$ENDIF}
    procedure Unmap;
    function DataAt(AOffset:Int64; ABytes:SizeUInt):Pointer;
    procedure OpenRaw(const AFileName:string; AOffset, ARecordSize:Int64);
    function GetPoint(AIndex:Int64):TChartPoint;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Close;
    procedure SaveJsonAttributes(AJson:TJSONObject); override;
    procedure LoadJsonAttributes(AJson:TJSONObject); override;
    procedure OpenYFloat32(const AFileName:string; AX0,ADX:Double; AOffset:Int64=0);
    procedure OpenXYFloat64(const AFileName:string; AOffset:Int64=0);
    function PointAt(AIndex:Int64):TChartPoint;
    function ValueAtX(AX:Double; out AY:Double):Boolean;
    function Bounds(out AMinX,AMaxX,AMinY,AMaxY:Double):Boolean;
    function VisibleIndices(AMinX,AMaxX:Double; out AFirst,ALast:Int64):Boolean;
    property Count:Int64 read FCount;
    property X0:Double read FX0;
    property DX:Double read FDX;
    property IsRegular:Boolean read FRegular;
    property FileName:string read FFileName;
    property LineWidth:Single read FLineWidth write FLineWidth;
    property StipplePattern:Word read FStipplePattern write FStipplePattern;
  end;
implementation
{$IFDEF WINDOWS}
uses Windows;
{$ELSE}
uses BaseUnix, Unix;
function c_getpagesize:LongInt; cdecl; external 'c' name 'getpagesize';
{$ENDIF}
const CWindowSize = 4 * 1024 * 1024;
constructor cMappedTrend.Create;
{$IFDEF WINDOWS} var S:TSystemInfo; {$ENDIF}
begin
 inherited Create;
 FLineWidth:=1; FStipplePattern:=0;
 FViewStart:=-1;
 {$IFDEF WINDOWS}
 GetSystemInfo(S); FGranularity:=S.dwAllocationGranularity;
 {$ELSE}
 FGranularity:=c_getpagesize;
 {$ENDIF}
 if FGranularity=0 then FGranularity:=4096;
end;
destructor cMappedTrend.Destroy;
begin Close; inherited Destroy end;
procedure cMappedTrend.SaveJsonAttributes(AJson:TJSONObject);
begin
 inherited SaveJsonAttributes(AJson);
 if (AJson=nil) or (FFile=nil) or (FFileName='') then
  raise EWriteError.Create('Cannot save a mapped line without an open source file');
 AJson.Add('file_name',FFileName);
 if FRegular then AJson.Add('sample_format','y_float32')
 else AJson.Add('sample_format','xy_float64');
 AJson.Add('byte_offset',FOffset);
 if FRegular then begin AJson.Add('x0',FX0); AJson.Add('dx',FDX) end;
 AJson.Add('line_width',Double(FLineWidth));
 AJson.Add('stipple_pattern',Integer(FStipplePattern));
 AJson.Add('color',Int64(Color));
 AJson.Add('visible',Visible);
end;
procedure cMappedTrend.LoadJsonAttributes(AJson:TJSONObject);
var Path,FormatName:string; Offset:Int64; Start,Step,Width:Double; Pattern:Integer; C:Int64;
begin
 inherited LoadJsonAttributes(AJson);
 if AJson=nil then raise EReadError.Create('Mapped line attributes are missing');
 Path:=Trim(AJson.Get('file_name','')); FormatName:=AJson.Get('sample_format','');
 if Path='' then raise EReadError.Create('Mapped line source file name is missing');
 if AJson.IndexOfName('byte_offset')<0 then raise EReadError.Create('Mapped line source offset is missing');
 Offset:=AJson.Get('byte_offset',Int64(-1));
 Width:=AJson.Get('line_width',Double(1)); Pattern:=AJson.Get('stipple_pattern',0);
 C:=AJson.Get('color',Int64($FF000000));
 if IsNan(Width) or IsInfinite(Width) or (Width<=0) or (Width>1E6) or
    (Pattern<0) or (Pattern>High(Word)) or (C<0) or (C>High(Cardinal)) then
  raise EReadError.Create('Mapped line style is invalid');
 try
  if FormatName='y_float32' then begin
   if (AJson.IndexOfName('x0')<0) or (AJson.IndexOfName('dx')<0) then
    raise EReadError.Create('Mapped line regular axis is missing');
   Start:=AJson.Get('x0',Double(0)); Step:=AJson.Get('dx',Double(0));
   OpenYFloat32(Path,Start,Step,Offset);
  end else if FormatName='xy_float64' then OpenXYFloat64(Path,Offset)
  else raise EReadError.Create('Unknown mapped line sample format: '+FormatName);
 except
  on E:Exception do raise EReadError.Create('Cannot open mapped line source "'+Path+'": '+E.Message);
 end;
 FLineWidth:=Width; FStipplePattern:=Pattern; Color:=Cardinal(C);
 Visible:=AJson.Get('visible',True);
end;

procedure cMappedTrend.Unmap;
begin
 if FView=nil then Exit;
 {$IFDEF WINDOWS} UnmapViewOfFile(FView); {$ELSE} fpMunmap(FView,FViewSize); {$ENDIF}
 FView:=nil; FViewSize:=0; FViewStart:=-1;
end;
procedure cMappedTrend.Close;
begin
 Unmap;
 {$IFDEF WINDOWS} if FMapping<>0 then begin CloseHandle(FMapping); FMapping:=0 end; {$ENDIF}
 FreeAndNil(FFile); FFileName:=''; FCount:=0; FFileSize:=0; FOffset:=0;
end;
procedure cMappedTrend.OpenRaw(const AFileName:string; AOffset,ARecordSize:Int64);
var DataSize:Int64;
begin
 Close;
 {$IFDEF ENDIAN_BIG} raise EReadError.Create('Mapped trend requires little-endian CPU'); {$ENDIF}
 if AOffset<0 then raise ERangeError.Create('Negative file offset');
 FFile:=TFileStream.Create(AFileName,fmOpenRead or fmShareDenyWrite);
 try
  FFileSize:=FFile.Size;
  if AOffset>FFileSize then raise ERangeError.Create('Offset beyond file');
  DataSize:=FFileSize-AOffset;
  if DataSize mod ARecordSize<>0 then raise EReadError.Create('Incomplete mapped trend record');
  FOffset:=AOffset; FCount:=DataSize div ARecordSize; FFileName:=ExpandFileName(AFileName);
  {$IFDEF WINDOWS}
  if FFileSize>0 then begin
   FMapping:=CreateFileMapping(FFile.Handle,nil,PAGE_READONLY,0,0,nil);
   if FMapping=0 then RaiseLastOSError;
  end;
  {$ENDIF}
 except Close; raise end;
end;
function cMappedTrend.DataAt(AOffset:Int64; ABytes:SizeUInt):Pointer;
var Start,Remaining:Int64; N:SizeUInt;
begin
 if (FFile=nil) or (AOffset<0) or (AOffset>FFileSize) or
    (Int64(ABytes)>FFileSize-AOffset) then raise EReadError.Create('Mapped trend read outside file');
 if (FView<>nil) and (AOffset>=FViewStart) and
    (AOffset-FViewStart<=Int64(FViewSize)) and
    (Int64(ABytes)<=Int64(FViewSize)-(AOffset-FViewStart)) then
   Exit(PByte(FView)+SizeUInt(AOffset-FViewStart));
 { Detect a changed size when remapping; source must remain immutable. }
 if FFile.Size<>FFileSize then raise EReadError.Create('Mapped trend file changed while open');
 Unmap;
 Start:=(AOffset div Int64(FGranularity))*Int64(FGranularity);
 Remaining:=FFileSize-Start;
 N:=CWindowSize;
 if Int64(N)<AOffset-Start+Int64(ABytes) then N:=SizeUInt(AOffset-Start+Int64(ABytes));
 if Int64(N)>Remaining then N:=SizeUInt(Remaining);
 {$IFDEF WINDOWS}
 FView:=MapViewOfFile(FMapping,FILE_MAP_READ,LongWord(QWord(Start) shr 32),LongWord(Start),N);
 if FView=nil then RaiseLastOSError;
 {$ELSE}
 FView:=fpMMap(nil,N,PROT_READ,MAP_SHARED,FFile.Handle,Start);
 if FView=Pointer(-1) then begin FView:=nil; RaiseLastOSError end;
 {$ENDIF}
 FViewStart:=Start; FViewSize:=N;
 Result:=PByte(FView)+SizeUInt(AOffset-Start);
end;
procedure cMappedTrend.OpenYFloat32(const AFileName:string; AX0,ADX:Double; AOffset:Int64);
begin
 if IsNan(AX0) or IsInfinite(AX0) or IsNan(ADX) or IsInfinite(ADX) or (ADX<=0) then
   raise ERangeError.Create('Invalid regular axis');
 OpenRaw(AFileName,AOffset,4); FX0:=AX0; FDX:=ADX; FRegular:=True;
 if (FCount>0) and (IsInfinite(FX0+(FCount-1)*FDX) or IsNan(FX0+(FCount-1)*FDX)) then begin
  Close; raise ERangeError.Create('Regular axis exceeds finite range');
 end;
end;
procedure cMappedTrend.OpenXYFloat64(const AFileName:string; AOffset:Int64);
var I:Int64; P:TChartPoint; Previous:Double;
begin
 OpenRaw(AFileName,AOffset,16); FRegular:=False; FX0:=0; FDX:=0;
 try
  Previous:=0;
  for I:=0 to FCount-1 do begin
   P:=GetPoint(I);
   if IsNan(P.X) or IsInfinite(P.X) or ((I>0) and (P.X<Previous)) then
    raise EReadError.Create('XY X values must be finite and nondecreasing');
   Previous:=P.X;
  end;
 except Close; raise end;
end;
function cMappedTrend.GetPoint(AIndex:Int64):TChartPoint;
var V:Single; B:Pointer;
begin
 if (AIndex<0) or (AIndex>=FCount) then raise ERangeError.Create('Mapped trend index outside file');
 if FRegular then begin
  B:=DataAt(FOffset+AIndex*4,4); Move(B^,V,4);
  Result.X:=FX0+AIndex*FDX; Result.Y:=V;
 end else begin
  B:=DataAt(FOffset+AIndex*16,16); Move(B^,Result.X,8); Move((PByte(B)+8)^,Result.Y,8);
 end;
end;
function cMappedTrend.PointAt(AIndex:Int64):TChartPoint;
begin Result:=GetPoint(AIndex) end;
function cMappedTrend.ValueAtX(AX:Double; out AY:Double):Boolean;
var L,R,M:Int64; P,Q:TChartPoint; T:Double;
begin
 Result:=False; AY:=0;
 if (FCount=0) or IsNan(AX) or IsInfinite(AX) then Exit;
 P:=GetPoint(0); if AX<=P.X then begin AY:=P.Y; Exit(True) end;
 Q:=GetPoint(FCount-1); if AX>=Q.X then begin AY:=Q.Y; Exit(True) end;
 L:=0; R:=FCount-1;
 while L+1<R do begin M:=L+(R-L) div 2; if GetPoint(M).X<AX then L:=M else R:=M end;
 P:=GetPoint(L); Q:=GetPoint(R);
 if Q.X=P.X then AY:=P.Y else begin T:=(AX-P.X)/(Q.X-P.X); AY:=P.Y+(Q.Y-P.Y)*T end;
 Result:=True;
end;
function cMappedTrend.Bounds(out AMinX,AMaxX,AMinY,AMaxY:Double):Boolean;
var I:Int64; P:TChartPoint;
begin
 Result:=False; AMinX:=0; AMaxX:=0; AMinY:=0; AMaxY:=0;
 if FCount=0 then Exit;
 AMinX:=GetPoint(0).X; AMaxX:=GetPoint(FCount-1).X;
 for I:=0 to FCount-1 do begin
  P:=GetPoint(I);
  if IsNan(P.Y) or IsInfinite(P.Y) then Continue;
  if not Result then begin AMinY:=P.Y; AMaxY:=P.Y; Result:=True end
  else begin AMinY:=Math.Min(AMinY,P.Y); AMaxY:=Math.Max(AMaxY,P.Y) end;
 end;
end;
function cMappedTrend.VisibleIndices(AMinX,AMaxX:Double; out AFirst,ALast:Int64):Boolean;
var L,R,M:Int64; T:Double;
begin
 Result:=False; AFirst:=0; ALast:=-1;
 if (FCount=0) or IsNan(AMinX) or IsNan(AMaxX) or IsInfinite(AMinX) or IsInfinite(AMaxX) then Exit;
 if AMinX>AMaxX then begin T:=AMinX; AMinX:=AMaxX; AMaxX:=T end;
 if (AMaxX<GetPoint(0).X) or (AMinX>GetPoint(FCount-1).X) then Exit;
 L:=0; R:=FCount;
 while L<R do begin M:=L+(R-L) div 2; if GetPoint(M).X<AMinX then L:=M+1 else R:=M end;
 AFirst:=L; L:=0; R:=FCount;
 while L<R do begin M:=L+(R-L) div 2; if GetPoint(M).X<=AMaxX then L:=M+1 else R:=M end;
 ALast:=L-1;
 { Include one neighbour on each side to preserve clipped line segments. }
 if AFirst>0 then Dec(AFirst);
 if ALast<FCount-1 then Inc(ALast);
 Result:=AFirst<=ALast;
end;
end.

