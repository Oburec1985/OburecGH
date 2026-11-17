program MappedTrendDataSmoke;
{$mode objfpc}{$H+}
uses SysUtils, Classes, Math, uOglChartDrawObj, uOglChartMappedTrend;
procedure Check(AValue:Boolean; const Msg:string);
begin if not AValue then raise Exception.Create(Msg) end;
var T:cMappedTrend; F:TFileStream; FileName:string; I:Integer;
    V:Single; X,Y,MinX,MaxX,MinY,MaxY:Double; P:TChartPoint; First,Last:Int64;
    Failed:Boolean; Marker:array[0..2] of Byte;
begin
 FileName:=GetTempFileName(GetTempDir(False),'mtr');
 try
  F:=TFileStream.Create(FileName,fmCreate);
  try
   Marker[0]:=1; Marker[1]:=2; Marker[2]:=3; F.WriteBuffer(Marker,3);
   for I:=0 to 100 do begin V:=I; if I=50 then V:=1000; F.WriteBuffer(V,4) end;
  finally F.Free end;
  T:=cMappedTrend.Create;
  try
   T.OpenYFloat32(FileName,10,0.5,3);
   Check((T.Count=101) and T.IsRegular,'regular count');
   P:=T.PointAt(50); Check((P.X=35) and (P.Y=1000),'regular point');
   Check(T.VisibleIndices(34.9,35.1,First,Last) and (First=49) and (Last=51),'visible neighbors');
   Check(T.Bounds(MinX,MaxX,MinY,MaxY) and (MaxY=1000) and (MinX=10) and (MaxX=60),'bounds preserve spike');
   Check(T.ValueAtX(10.25,Y) and (Y=0.5),'interpolation');
   Check(not T.VisibleIndices(-10,0,First,Last),'range outside'); T.Close;
   F:=TFileStream.Create(FileName,fmCreate);
   try for I:=0 to 4 do begin X:=I*2; Y:=I*3; F.WriteBuffer(X,8); F.WriteBuffer(Y,8) end finally F.Free end;
   T.OpenXYFloat64(FileName); P:=T.PointAt(3);
   Check((not T.IsRegular) and (P.X=6) and (P.Y=9),'xy point');
   Check(T.VisibleIndices(3,5,First,Last) and (First=1) and (Last=3),'xy binary range');
   Check(T.ValueAtX(3,Y) and (Y=4.5),'xy interpolation'); T.Close;
   F:=TFileStream.Create(FileName,fmCreate);
   try X:=2; Y:=1; F.WriteBuffer(X,8); F.WriteBuffer(Y,8); X:=1; F.WriteBuffer(X,8); F.WriteBuffer(Y,8) finally F.Free end;
   Failed:=False; try T.OpenXYFloat64(FileName) except on E:EReadError do Failed:=True end;
   Check(Failed,'unsorted X rejected'); T.Close;
   F:=TFileStream.Create(FileName,fmCreate);
   try F.WriteBuffer(Marker,3) finally F.Free end;
   Failed:=False; try T.OpenYFloat32(FileName,0,1) except on E:EReadError do Failed:=True end;
   Check(Failed,'truncated record rejected');
   F:=TFileStream.Create(FileName,fmCreate);
   try
    V:=42; F.Position:=4*1048575; F.WriteBuffer(V,4);
    V:=84; F.WriteBuffer(V,4);
   finally F.Free end;
   T.OpenYFloat32(FileName,0,1);
   Check(T.Count=1048577,'large count');
   Check(T.PointAt(1048575).Y=42,'before mapping boundary');
   Check(T.PointAt(1048576).Y=84,'after mapping boundary');
   Check(T.PointAt(0).Y=0,'backward remapping');
   T.Close;
  finally T.Free end;
  WriteLn('PASS mapped trend data');
 finally DeleteFile(FileName) end;
end.
