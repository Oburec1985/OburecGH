program XDateTimeSmoke;
{$mode objfpc}{$H+}{$codepage UTF8}
uses SysUtils,DateUtils,Math,uOglChartPage;
var P:TChartPage; Expected:string; X:Double;
begin
 P:=TChartPage.Create;
 try
  if P.XDateTimeFormat or P.XDateTimeUserSet then Halt(1);
  X:=216400121; P.XMinValue:=X; P.XMaxValue:=X+3600;
  P.XDateTimeFormat:=True; P.XDateTimeOrigin:=43831;
  Expected:=FormatDateTime('dd.mm.yy hh:nn:ss',UniversalTimeToLocal(EncodeDate(2026,11,9)+EncodeTime(15,8,41,0)));
  if ChartFormatDateTimeX(X,P.XDateTimeOrigin)<>Expected then Halt(2);
  if (P.XMinValue<>X) or (P.XMaxValue<>X+3600) then Halt(3);
  if ChartFormatDateTimeX(Infinity,43831)='' then Halt(4);
  WriteLn('PASS date X formatting and untouched coordinates');
 finally P.Free end;
end.
