unit uRecorderStrainCalibrationDialog;

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs,
  uRecorderTags, uRecorderStrainCalibration, uRecorderStrainCalibrationFrame;

type
  TRecorderStrainCalibrationDialog = class(TForm)
    btnCancel: TButton;
    btnOk: TButton;
    pnEditor: TPanel;
    procedure btnOkClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    fCalibration: TRecorderCalibration;
    fEditor: TRecorderStrainCalibrationFrame;
  public
    procedure EditCalibration(ACalibration: TRecorderCalibration;
      const ADeviceExcitation: string = ''; const AInputUnit: string = '';
      ASourceExcitation: Boolean = False; ASourceInput: Boolean = False);
  end;

function ShowRecorderStrainCalibrationDialog(AOwner: TComponent;
  ACalibration: TRecorderCalibration; const ADeviceExcitation: string = '';
  const AInputUnit: string = ''; ASourceExcitation: Boolean = False;
  ASourceInput: Boolean = False): Boolean;

{ All channel-editor entry points share source preparation and restoration
  of template-owned fallback context. The caller owns ADraft on success. }
function ShowRecorderTagStrainCalibrationDialog(AOwner: TComponent;
  ATag: TRecorderTag; ATemplate: TRecorderCalibration;
  const AInputUnit: string; out ADraft: TRecorderCalibration): Boolean;

implementation

uses uRecorderDataSources, uRecorderUnitManager;

{$R *.lfm}

function ShowRecorderTagStrainCalibrationDialog(AOwner: TComponent;
  ATag: TRecorderTag; ATemplate: TRecorderCalibration;
  const AInputUnit: string; out ADraft: TRecorderCalibration): Boolean;
var
  lSource: IRecorderDataSource;
  lSourceContext, lSourceInputChanged: Boolean;
  lTemplateConfig, lEditedConfig: TRecorderStrainConfig;
  lApproximationError: Double;
  lError: string;
  lBaselineModuleData: string;
  lInputInfo: TRecorderUnitInfo;
begin
  Result := False;
  ADraft := nil;
  if ATemplate = nil then Exit;
  ADraft := ATemplate.Clone;
  lTemplateConfig := nil;
  lEditedConfig := nil;
  try
    lBaselineModuleData := ATemplate.ModuleData;
    if (ATag <> nil) and (Trim(lBaselineModuleData) = '') then
    begin
      { New channel calibrations need a real private model before a source
        can prepare it. A voltage-input template can also serve a source
        already producing Ohm; the source then supplies that derived view. }
      lTemplateConfig := TRecorderStrainConfig.Create;
      if RecorderUnitManager.TryGetUnitInfo(AInputUnit, lInputInfo) and
        (SameText(lInputInfo.QuantityId, 'voltage') or
         SameText(lInputInfo.QuantityId, 'resistance')) then
        lTemplateConfig.InputUnit := rsiMilliVolt;
      ADraft.ModuleData := lTemplateConfig.Save;
      lBaselineModuleData := ADraft.ModuleData;
      FreeAndNil(lTemplateConfig);
    end;
    lSourceContext := (ATag <> nil) and
      Supports(ATag.GetSource, IRecorderDataSource, lSource) and
      lSource.PrepareCalibration(ATag, ADraft, AInputUnit);
    lSourceInputChanged := False;
    if lSourceContext then
    begin
      lTemplateConfig := TRecorderStrainConfig.Create;
      lEditedConfig := TRecorderStrainConfig.Create;
      lTemplateConfig.Load(lBaselineModuleData);
      lEditedConfig.Load(ADraft.ModuleData);
      lSourceInputChanged := lTemplateConfig.InputUnit <> lEditedConfig.InputUnit;
    end;
    { Source preparation has already selected physical input and excitation.
      Do not run the legacy text-based input/excitation overrides again. }
    if not ShowRecorderStrainCalibrationDialog(AOwner, ADraft, '', '',
      lSourceContext, lSourceInputChanged) then Exit;
    if lSourceContext then
    begin
      lEditedConfig.Load(ADraft.ModuleData);
      lEditedConfig.ExcitationKind := lTemplateConfig.ExcitationKind;
      lEditedConfig.ExcitationValue := lTemplateConfig.ExcitationValue;
      if lSourceInputChanged then lEditedConfig.InputUnit := lTemplateConfig.InputUnit;
      if not RecorderStrainBuildCalibration(lEditedConfig, ADraft,
        lApproximationError, lError) then
      begin
        MessageDlg('Канальная ГХ', lError, mtError, [mbOK], 0);
        Exit;
      end;
    end;
    Result := True;
  finally
    lEditedConfig.Free;
    lTemplateConfig.Free;
    if not Result then FreeAndNil(ADraft);
  end;
end;

function OverrideInputUnit(const AText: string;
  out AUnit: TRecorderStrainInputUnit): Boolean;
var
  lText: string;
begin
  Result := True;
  lText := LowerCase(StringReplace(Trim(AText), ' ', '', [rfReplaceAll]));
  if (lText = 'ом') or (lText = 'ohm') then AUnit := rsiOhm
  else if (lText = 'мв/ма') or (lText = 'мв/мa') or
    (lText = 'mv/ma') or (lText = 'mv/мa') then
    AUnit := rsiMilliVoltPerMilliAmp
  else if (lText = 'мв') or (lText = 'mv') then AUnit := rsiMilliVolt
  else if (lText = 'в') or (lText = 'v') then AUnit := rsiVolt
  else if (lText = 'мв/в') or (lText = 'mv/v') then AUnit := rsiMilliVoltPerVolt
  else Result := False;
end;

function OverrideExcitation(const AText: string;
  out AKind: TRecorderStrainExcitationKind; out AValue: Double): Boolean;
var
  I: Integer;
  lNumber: string;
  lText: string;
begin
  lText := LowerCase(StringReplace(Trim(AText), ' ', '', [rfReplaceAll]));
  lText := StringReplace(lText, '.', DefaultFormatSettings.DecimalSeparator,
    [rfReplaceAll]);
  lText := StringReplace(lText, ',', DefaultFormatSettings.DecimalSeparator,
    [rfReplaceAll]);
  lNumber := '';
  for I := 1 to Length(lText) do
    if lText[I] in ['0'..'9', '-', '+', DefaultFormatSettings.DecimalSeparator] then
      lNumber := lNumber + lText[I]
    else if lNumber <> '' then Break;
  Result := TryStrToFloat(lNumber, AValue);
  if not Result then Exit;
  if (Pos('ma', lText) > 0) or (Pos('ма', lText) > 0) then
    AKind := rsekCurrent
  else if (Pos('a', lText) > 0) or (Pos('а', lText) > 0) then
  begin
    AKind := rsekCurrent;
    AValue := AValue * 1000;
  end
  else
    AKind := rsekVoltage;
end;

procedure TRecorderStrainCalibrationDialog.FormCreate(Sender: TObject);
begin
  fEditor := TRecorderStrainCalibrationFrame.Create(Self);
  fEditor.Parent := pnEditor;
  fEditor.Align := alClient;
end;

procedure TRecorderStrainCalibrationDialog.EditCalibration(
  ACalibration: TRecorderCalibration; const ADeviceExcitation: string;
  const AInputUnit: string; ASourceExcitation: Boolean; ASourceInput: Boolean);
var
  lCfg: TRecorderStrainConfig;
  lKind: TRecorderStrainExcitationKind;
  lError: string;
  lEstimate: Double;
  lUnit: TRecorderStrainInputUnit;
  lValue: Double;
  lView: TRecorderCalibration;
begin
  fCalibration := ACalibration;
  if ACalibration <> nil then
  begin
    lCfg := TRecorderStrainConfig.Create;
    lView := ACalibration.Clone;
    try
      lCfg.Load(lView.ModuleData);
      if OverrideExcitation(ADeviceExcitation, lKind, lValue) then
      begin
        lCfg.ExcitationKind := lKind;
        lCfg.ExcitationValue := lValue;
        if (lKind = rsekCurrent) and
          (lCfg.InputUnit in [rsiRatio, rsiMilliVoltPerVolt, rsiVolt]) then
          lCfg.InputUnit := rsiMilliVoltPerMilliAmp
        else if (lKind = rsekVoltage) and
          (lCfg.InputUnit in [rsiMilliVoltPerMilliAmp, rsiOhm]) then
          lCfg.InputUnit := rsiMilliVoltPerVolt;
      end;
      if OverrideInputUnit(AInputUnit, lUnit) then
        lCfg.InputUnit := lUnit;
      lView.ModuleData := lCfg.Save;
      { K1/K2 в сохранённой ГХ могли быть рассчитаны старой версией модели.
        Для предпросмотра всегда строим формулу заново из показанных настроек,
        не меняя оригинал до нажатия OK. }
      RecorderStrainBuildCalibration(lCfg, lView, lEstimate, lError);
      fEditor.LoadCalibration(lView);
      fEditor.cbExcitationKind.Enabled := not ASourceExcitation;
      fEditor.edExcitation.Enabled := not ASourceExcitation;
      fEditor.cbInputUnit.Enabled := not ASourceInput;
    finally
      lView.Free;
      lCfg.Free;
    end;
  end;
end;

procedure TRecorderStrainCalibrationDialog.btnOkClick(Sender: TObject);
var
  lError: string;
begin
  if fEditor.TryApply(fCalibration, lError) then
    ModalResult := mrOk
  else if lError <> '' then
    MessageDlg(lError, mtError, [mbOK], 0);
end;

function ShowRecorderStrainCalibrationDialog(AOwner: TComponent;
  ACalibration: TRecorderCalibration; const ADeviceExcitation: string;
  const AInputUnit: string; ASourceExcitation: Boolean; ASourceInput: Boolean): Boolean;
var
  D: TRecorderStrainCalibrationDialog;
begin
  D := TRecorderStrainCalibrationDialog.Create(AOwner);
  try
    D.EditCalibration(ACalibration, ADeviceExcitation, AInputUnit,
      ASourceExcitation, ASourceInput);
    Result := D.ShowModal = mrOk;
  finally
    D.Free;
  end;
end;

end.
