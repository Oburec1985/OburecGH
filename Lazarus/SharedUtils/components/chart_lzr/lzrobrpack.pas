{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit LzrObrPack;

{$warn 5023 off : no warning about unused units}
interface

uses
  uSharedColorCheckTable, uOglChart, uOglChartBaseObj, uOglChartDrawObj, 
  uOglChartPage, uOglChartAxis, uOglChartTrend, uOglChartMappedTrend, 
  uOglChartTextLabel, uOglChartTextLabelTests, uOglChartChart, uOglChartMng, 
  uOglChartModel, uOglChartRenderer, uOglChartFontMng, uOglChartLog, 
  uOglChartSerializer, uOglChartTypes, uOglChartColors, 
  uOglChartFrameListener, uOglChartSelectListener, uOglChartPanZoomListener, 
  uOglChartPageGeometryListener, uOglChartVertexEditListener, 
  uOglChartLabelEditListener, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('uSharedColorCheckTable', @uSharedColorCheckTable.Register);
  RegisterUnit('uOglChart', @uOglChart.Register);
end;

initialization
  RegisterPackage('LzrObrPack', @Register);
end.
