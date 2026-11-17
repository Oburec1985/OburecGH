{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit Shared3dPlot;

{$warn 5023 off : no warning about unused units}
interface

uses
  u3dPlotWidget, u3dPlotData, u3dPlotTicks, u3dPlotSections, u3dPlotSliceCharts, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('u3dPlotWidget', @u3dPlotWidget.Register);
  RegisterUnit('u3dPlotSliceCharts', @u3dPlotSliceCharts.Register);
end;

initialization
  RegisterPackage('Shared3dPlot', @Register);
end.
