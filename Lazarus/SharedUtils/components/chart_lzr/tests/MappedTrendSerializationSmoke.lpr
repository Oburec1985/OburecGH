program MappedTrendSerializationSmoke;
{$mode objfpc}{$H+}{$codepage UTF8}
uses SysUtils, Classes, Math, uOglChartPage,uOglChartAxis,uOglChartMappedTrend,uOglChartSerializer;
procedure Check(B:Boolean; const Msg:string);
begin if not B then raise Exception.Create(Msg) end;
procedure RunCase(IsRegular:Boolean);
var Path,Json:string; S:TFileStream; P,Q:TChartPage; A:TChartAxis;
    T,U:cMappedTrend; Ser:TJsonChartSerializer; X,Y:Double; V:Single; Header:Integer;
    Fail:Boolean;
begin
 Path:=SysUtils.GetTempFileName(GetTempDir(False),'mts');
 P:=nil; Q:=nil; Ser:=nil;
 try
  S:=TFileStream.Create(Path,fmCreate);
  try
   Header:=123; S.WriteBuffer(Header,SizeOf(Header));
   if IsRegular then begin V:=2.5; S.WriteBuffer(V,SizeOf(V)); V:=7.5; S.WriteBuffer(V,SizeOf(V)) end
   else begin X:=1; Y:=2.5; S.WriteBuffer(X,8); S.WriteBuffer(Y,8);
     X:=4; Y:=7.5; S.WriteBuffer(X,8); S.WriteBuffer(Y,8) end;
  finally S.Free end;
  P:=TChartPage.Create; A:=TChartAxis.Create; P.AddChild(A);
  T:=cMappedTrend.Create; A.AddChild(T);
  if IsRegular then T.OpenYFloat32(Path,1,3,4) else T.OpenXYFloat64(Path,4);
  T.Caption:='mapped'; T.LineWidth:=2.5; T.StipplePattern:=$AAAA; T.Color:=$FFA1B2C3; T.Visible:=False;
  Ser:=TJsonChartSerializer.Create; Json:=Ser.SaveObject(P);
  Q:=TChartPage.Create; Ser.LoadObject(Q,Json);
  Check((Q.ChildCount=1) and (Q.Children[0] is TChartAxis),'axis');
  A:=TChartAxis(Q.Children[0]); Check((A.ChildCount=1) and (A.Children[0] is cMappedTrend),'mapped type');
  U:=cMappedTrend(A.Children[0]);
  Check((U.Count=2) and (U.IsRegular=IsRegular),'format/count');
  Check((U.PointAt(0).X=1) and (U.PointAt(1).X=4) and (U.PointAt(1).Y=7.5),'offset/axis/data');
  Check((U.LineWidth=2.5) and (U.StipplePattern=$AAAA) and (U.Color=$FFA1B2C3) and not U.Visible,'style');
  Check(SameText(U.FileName,ExpandFileName(Path)),'source path');
  FreeAndNil(Q); FreeAndNil(P);
  Check(SysUtils.DeleteFile(Path),'delete source');
  Q:=TChartPage.Create; Fail:=False;
  try Ser.LoadObject(Q,Json); except on E:Exception do begin
   Fail:=Pos('Cannot open mapped line source',E.Message)>0;
  end end;
  Check(Fail,'missing file must report source error');
 finally
  Q.Free; P.Free; Ser.Free;
  if FileExists(Path) then SysUtils.DeleteFile(Path);
 end;
end;
begin
 RunCase(True); RunCase(False);
 WriteLn('PASS mapped JSON 1D/2D paths, offsets, axes, styles, missing file');
end.
