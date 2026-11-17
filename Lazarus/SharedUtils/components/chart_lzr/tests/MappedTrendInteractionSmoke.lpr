program MappedTrendInteractionSmoke;
{$mode objfpc}{$H+}
uses Interfaces,Forms,Controls,Classes,SysUtils,Math,
  uOglChart,uOglChartPage,uOglChartAxis,uOglChartTrend,uOglChartMappedTrend,
  uOglChartCursorListener,uOglChartTextLabel,uOglChartPanZoomListener,uOglChartSerializer;
procedure Check(B:Boolean;const Msg:string);
begin if not B then raise Exception.Create(Msg) end;
var F:TForm; C:TOglChart; P:TChartPage; A:TChartAxis; T:cMappedTrend;
    D:TFileStream; FileName:string; X,Y:Double; I:Integer; V:Single;
    Serializer:TJsonChartSerializer; Json:string;
begin
 Application.Initialize;
 FileName:=SysUtils.GetTempFileName(GetTempDir(False),'mtd');
 F:=nil; Serializer:=nil;
 try
  D:=TFileStream.Create(FileName,fmCreate);
  try for I:=0 to 99 do begin V:=I; if I=41 then V:=500; D.WriteBuffer(V,SizeOf(V)) end;
  finally D.Free end;
  F:=TForm.CreateNew(nil); F.SetBounds(0,0,700,500);
  C:=TOglChart.Create(F); C.Parent:=F; C.Align:=alClient;
  P:=TChartPage.Create; P.SetFloatRect(0,0,1,1); C.Model.AddChild(P);
  A:=TChartAxis.Create; P.AddChild(A);
  T:=cMappedTrend.Create; T.OpenYFloat32(FileName,1,1); A.AddChild(T);
  Check(GetTrendValueAtX(T,2.5,Y) and (Abs(Y-1.5)<1e-8),'1D interpolation');
  Check(ChartSnapXToExtremum(T,42,40,44,False)=42,'1D peak snapping');
  FitPageZoom(P);
  Check((P.XMinValue<=1) and (P.XMaxValue>=100),'fit X bounds');
  Check((A.MinValue<=0) and (A.MaxValue>=500),'fit Y bounds');
  F.Show; Application.ProcessMessages; C.Redraw; Application.ProcessMessages;
  P.XScale:=casLog10; A.Scale:=casLog10; A.MinValue:=0.1; A.MaxValue:=1000;
  C.Redraw; Application.ProcessMessages;
  Serializer:=TJsonChartSerializer.Create;
  Json:=Serializer.SaveObject(P);
  Check(Pos('cMappedTrend',Json)>0,'mapped series missing from serialized page');
  F.Free; F:=nil; Serializer.Free; Serializer:=nil;
  { Equal adjacent X coordinates and non-finite Y must remain safe. }
  D:=TFileStream.Create(FileName,fmCreate);
  try for I:=0 to 4 do begin
    if I<2 then X:=1 else X:=I;
    if I=3 then Y:=NaN else Y:=I*2;
    D.WriteBuffer(X,SizeOf(X)); D.WriteBuffer(Y,SizeOf(Y));
  end; finally D.Free end;
  T:=cMappedTrend.Create;
  try
    T.OpenXYFloat64(FileName);
    Check(ChartSnapXToExtremum(T,1,1,1,False)=1,'2D duplicate X snap');
    Check(ChartSnapXToExtremum(T,3,2,4,False)=4,'2D NaN exclusion');
  finally T.Free end;
  WriteLn('PASS mapped cursor, flag interpolation, fit, redraw and serialization');
 finally
  Serializer.Free; F.Free; SysUtils.DeleteFile(FileName);
 end;
end.
