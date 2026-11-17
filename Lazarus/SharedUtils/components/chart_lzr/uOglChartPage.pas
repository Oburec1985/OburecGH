unit uOglChartPage;

{$mode objfpc}{$H+}
{$codepage UTF8}

{
  Модуль uOglChartPage
  Описание: Содержит класс cBasePage (TChartPage), представляющий страницу внутри чарта.
            Каждая страница имеет рамку, цвет фона, параметры выравнивания (Align, AlignWeight)
            и пиксельные отступы (PixelTabSpace) для внутренней области графиков.
}

interface

uses
  uOglChartDrawObj, uOglChartAxis;

type
  { TChartPageAlign }
  // Способы выравнивания/размещения страницы на экране
  TChartPageAlign = (
    cpaNone,     // Ручное позиционирование по нормализованным координатам
    cpaAuto,     // Автоматическое размещение в сетке (по умолчанию)
    cpaClient,   // Растягивание на всю доступную область PageArea
    cpaTop,      // Прижатие к верхнему краю (для будущего расширения)
    cpaBottom,   // Прижатие к нижнему краю
    cpaLeft,     // Прижатие к левому краю
    cpaRight     // Прижатие к правому краю
  );

  { cBasePage }
  // Страница чарта: содержит рамку, фон и полезную область сетки.
  // PixelTabSpace задаёт пиксельные отступы от рамки до вьюпорта графиков (для размещения подписей шкал).
  cBasePage = class(cMoveObj)
  private
    fAlign: TChartPageAlign;             // Тип выравнивания страницы
    fAlignWeight: Integer;               // Вес для выравнивания (используется при расчете пропорций ячейки)
    fBorderColor: Cardinal;              // Цвет границы страницы в формате RGBA
    fFillColor: Cardinal;                // Цвет заливки фона страницы в формате RGBA
    fBorderWidth: Single;                // Толщина линии границы
    fPixelTabSpace: TChartPixelRect;     // Пиксельные отступы от рамки до вьюпорта графиков (лево, верх, право, низ)
    fXMinValue: Double;                  // Минимальное значение шкалы X для всей страницы
    fXMaxValue: Double;                  // Максимальное значение шкалы X для всей страницы
    fXDateTimeFormat:Boolean;
    fXDateTimeUserSet:Boolean;
    fXDateTimeOrigin:Double;
    fXScale: TChartAxisScale;            // Тип шкалы X страницы (линейная/логарифм)
    fPresetMinXValue: Double;            // Преднастроенный минимум шкалы X
    fPresetMaxXValue: Double;            // Преднастроенный максимум шкалы X
    fHasPresetXRange: Boolean;           // Признак заданного преднастроенного диапазона X
    fZoomedX: Boolean;                   // Признак активного зума по оси X
    fAutoScaleOnZoomReset: Boolean;      // При сбросе зума подгонять диапазон к данным или пресету (мин/макс)
    fResetZoomOnDoubleClick: Boolean;
    fReverseDragZoomOut: Boolean;
    fReverseDragZoomOutBothAxes: Boolean;
    fPreserveAutoFitZoomY: Boolean;
    fSelectedYAxisOnly: Boolean;
  public
    // Установка свойств страницы по умолчанию
    procedure AssignDefaultProperties; override;

    property Align: TChartPageAlign read fAlign write fAlign;
    property AlignWeight: Integer read fAlignWeight write fAlignWeight;
    property BorderColor: Cardinal read fBorderColor write fBorderColor;
    property FillColor: Cardinal read fFillColor write fFillColor;
    property BorderWidth: Single read fBorderWidth write fBorderWidth;
    property PixelTabSpace: TChartPixelRect read fPixelTabSpace write fPixelTabSpace;
    property XMinValue: Double read fXMinValue write fXMinValue;
    property XMaxValue: Double read fXMaxValue write fXMaxValue;
    { When set, X is seconds since XDateTimeOrigin (UTC TDateTime). }
    property XDateTimeFormat:Boolean read fXDateTimeFormat write fXDateTimeFormat;
    property XDateTimeOrigin:Double read fXDateTimeOrigin write fXDateTimeOrigin;
    property XDateTimeUserSet:Boolean read fXDateTimeUserSet write fXDateTimeUserSet;
    property XScale: TChartAxisScale read fXScale write fXScale;
    property PresetMinXValue: Double read fPresetMinXValue write fPresetMinXValue;
    property PresetMaxXValue: Double read fPresetMaxXValue write fPresetMaxXValue;
    property HasPresetXRange: Boolean read fHasPresetXRange write fHasPresetXRange;
    property ZoomedX: Boolean read fZoomedX write fZoomedX;
    property AutoScaleOnZoomReset: Boolean read fAutoScaleOnZoomReset write fAutoScaleOnZoomReset;
    property ResetZoomOnDoubleClick: Boolean read fResetZoomOnDoubleClick write fResetZoomOnDoubleClick;
    property ReverseDragZoomOut: Boolean read fReverseDragZoomOut write fReverseDragZoomOut;
    property ReverseDragZoomOutBothAxes: Boolean read fReverseDragZoomOutBothAxes write fReverseDragZoomOutBothAxes;
    property PreserveAutoFitZoomY: Boolean read fPreserveAutoFitZoomY write fPreserveAutoFitZoomY;
    { When enabled, generic pan/zoom falls back to the first Y axis instead of
      broadcasting Y changes to every axis. Select a series or axis to change it. }
    property SelectedYAxisOnly: Boolean read fSelectedYAxisOnly write fSelectedYAxisOnly;
  end;

  TChartPage = cBasePage;

procedure ChartPageApplyUserXValue(APage: TChartPage; AIsMin: Boolean; AValue: Double);
function ChartFormatDateTimeX(AValue,AOrigin:Double):string;

implementation
uses SysUtils, Math, DateUtils;

function ChartFormatDateTimeX(AValue,AOrigin:Double):string;
var D:Double;
begin
 D:=AOrigin+AValue/86400.0;
 if IsNan(D) or IsInfinite(D) or (D<1) or (D>2958465) then Exit('—');
 Result:=FormatDateTime('dd.mm.yy hh:nn:ss',UniversalTimeToLocal(D));
end;

{ cBasePage }

/// <summary>
/// Инициализация стандартных свойств страницы: серая рамка, белый фон, тип cpaAuto,
/// а также компактные стандартные отступы PixelTabSpace под подписи осей координат.
/// </summary>
procedure cBasePage.AssignDefaultProperties;
begin
  inherited AssignDefaultProperties;
  Name := 'Page';
  Caption := 'Page';
  fBorderColor := $FF606060;
  fFillColor := $FFFFFFFF;
  fBorderWidth := 2;
  fPixelTabSpace.Left := 38;
  fPixelTabSpace.Top := 24;
  fPixelTabSpace.Right := 6;
  fPixelTabSpace.Bottom := 20;
  fAlign := cpaAuto;
  fAlignWeight := 1;
  SetFloatRect(0.04, 0.06, 0.96, 0.94);
  fXMinValue := 0;
  fXMaxValue := 1;
  fXDateTimeFormat := False;
  fXDateTimeUserSet := False;
  fXDateTimeOrigin := 0;
  fXScale := casLinear;
  fPresetMinXValue := fXMinValue;
  fPresetMaxXValue := fXMaxValue;
  fHasPresetXRange := False;
  fZoomedX := False;
  fAutoScaleOnZoomReset := False;
  fResetZoomOnDoubleClick := True;
  fReverseDragZoomOut := False;
  fReverseDragZoomOutBothAxes := False;
  fPreserveAutoFitZoomY := False;
  fSelectedYAxisOnly := False;
end;

procedure ChartPageApplyUserXValue(APage: TChartPage; AIsMin: Boolean; AValue: Double);
begin
  if APage = nil then
    Exit;
  if AIsMin then
  begin
    APage.XMinValue := AValue;
    APage.PresetMinXValue := AValue;
  end
  else
  begin
    APage.XMaxValue := AValue;
    APage.PresetMaxXValue := AValue;
  end;
  if APage.PresetMaxXValue > APage.PresetMinXValue then
    APage.HasPresetXRange := True;
end;

end.
