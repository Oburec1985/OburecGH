unit uRecorderMic185ChannelDialog;

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, StdCtrls, ExtCtrls, Dialogs,
  uRecorderTags, uMic185MebiusTypes;

type

  { TRecorderMic185ChannelForm }

  TRecorderMic185ChannelForm = class(TForm)
    btnApply: TButton;
    btnCancel: TButton;
    cbActualRangeUnit: TComboBox;
    cbCommutation: TComboBox;
    cbModulePower: TComboBox;
    cbNominalRange: TComboBox;
    cbSensorScheme: TComboBox;
    cbShuntValue: TComboBox;
    cbThermoChannel: TComboBox;
    chkChannelShunt: TCheckBox;
    edActualRange: TEdit;
    edHardBalance: TEdit;
    edHardBalanceCode: TEdit;
    edInnerResistance: TEdit;
    edNominalRangeUnit: TEdit;
    edOuterResistance: TEdit;
    edSoftBalance: TEdit;
    edSoftBalanceCode: TEdit;
    edSoftBalanceUnit: TEdit;
    edStrainSensitivity: TEdit;
    gbChannel: TGroupBox;
    gbModule: TGroupBox;
    gbSensor: TGroupBox;
    Label1: TLabel;
    Label10: TLabel;
    Label11: TLabel;
    Label12: TLabel;
    Label13: TLabel;
    lblActualRangeUnit: TLabel;
    lblModuleCurrent: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    procedure btnApplyClick(Sender: TObject);
    procedure SettingsChanged(Sender: TObject);
    procedure HardBalanceChanged(Sender: TObject);
    procedure SoftBalanceChanged(Sender: TObject);
  private
    fGuideTag: TRecorderTag;
    fRegistry: TRecorderTagRegistry;
    fTag: TRecorderTag;
    fModuleSettings: TMic185ModuleProgramSettings;
    fUpdatingBalance: Boolean;
    fSoftBalance: LongInt;
    fSoftBalanceFine: Double;
    procedure UpdateHardwareBalance;
    procedure ReadSettingsFromUi(var ASettings: TMic185ChannelProgramSettings);
    procedure ReadModuleSettingsFromUi(var ASettings: TMic185ModuleProgramSettings);
    procedure UpdateActualRange;
    procedure UpdateModuleCurrent(ACachedOnly: Boolean = True);
  public
    destructor Destroy; override;
    procedure LoadTag(ARegistry: TRecorderTagRegistry; ATag: TRecorderTag;
      const AModuleSettings: TMic185ModuleProgramSettings);
    procedure SaveTag(ATag: TRecorderTag;
      var AModuleSettings: TMic185ModuleProgramSettings);
  end;

function ShowRecorderMic185ChannelDialog(AOwner: TComponent;
  ARegistry: TRecorderTagRegistry; ATag: TRecorderTag;
  var AModuleSettings: TMic185ModuleProgramSettings): Boolean;
function CreateRecorderMic185ChannelGuideForm(AOwner: TComponent): TForm;

implementation

{$R *.lfm}

uses
  uRecorderMic185DataSource, uRecorderMic185Calibration, uMic185Constants;

function CreateRecorderMic185ChannelGuideForm(AOwner: TComponent): TForm;
var
  lForm: TRecorderMic185ChannelForm;
  lModule: TMic185ModuleProgramSettings;
begin
  lForm := TRecorderMic185ChannelForm.Create(AOwner);
  lForm.fGuideTag := TRecorderTag.Create(18501, '185-{156-1}', 4096, False);
  lForm.fGuideTag.Address := '156-1';
  lForm.fGuideTag.SourceId := 'MIC-185: 192.168.9.156:4000';
  lForm.fGuideTag.UnitName := 'Ом';
  lForm.fGuideTag.PollFrequencyHz := 100;
  lForm.fGuideTag.HardwareCalibrationEnabled := True;
  Mic185DefaultModuleProgramSettings(lModule);
  lForm.LoadTag(nil, lForm.fGuideTag, lModule);
  lForm.cbActualRangeUnit.Text := 'Ом';
  lForm.edActualRange.Text := '±350.000';
  lForm.edSoftBalance.Text := '0.738';
  lForm.edSoftBalanceUnit.Text := 'Ом';
  lForm.edHardBalance.Text := '0.125';
  Result := lForm;
end;

destructor TRecorderMic185ChannelForm.Destroy;
begin
  fGuideTag.Free;
  inherited Destroy;
end;

procedure FillCombo(ACombo: TComboBox; const AValues: array of string;
  AIndex: Integer);
var
  I: Integer;
begin
  ACombo.Items.Clear;
  for I := Low(AValues) to High(AValues) do
    ACombo.Items.Add(AValues[I]);
  if (AIndex >= 0) and (AIndex < ACombo.Items.Count) then
    ACombo.ItemIndex := AIndex
  else if ACombo.Items.Count > 0 then
    ACombo.ItemIndex := 0;
end;

function TextToFloatDef(const AText: string; ADefault: Double): Double;
var
  lText: string;
begin
  lText := Trim(AText);
  if TryStrToFloat(lText, Result) then
    Exit;
  lText := StringReplace(lText, '.', DefaultFormatSettings.DecimalSeparator, []);
  lText := StringReplace(lText, ',', DefaultFormatSettings.DecimalSeparator, []);
  if not TryStrToFloat(lText, Result) then
    Result := ADefault;
end;

function Mic185UnitIsRawCode(const AUnitName: string): Boolean;
var
  lUnit: string;
begin
  lUnit := Trim(AUnitName);
  Result := SameText(lUnit, 'код') or SameText(lUnit, 'code');
end;

procedure ApplyMic185HardwareModeFromUnit(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag);
begin
  if ATag = nil then
    Exit;
  { Unit selection and hardware calibration are independent settings.  The
    selected source unit must survive even when the calibration curve is off. }
  if ATag.HardwareCalibrationEnabled then
    RecorderMic185LoadHardwareCalibrationForTag(ARegistry, ATag, True);
end;

procedure TRecorderMic185ChannelForm.btnApplyClick(Sender: TObject);
var
  lSettings: TMic185ChannelProgramSettings;
  lHardCode: LongWord;
  lSoftCode: Double;
begin
  RecorderMic185ReadChannelMode('', MIC185DefaultPollFrequencyHz, lSettings);
  ReadSettingsFromUi(lSettings);
  if edHardBalance.Enabled and not RecorderMic185TryHardwareBalanceCodeForTag(
    fRegistry, fTag, TextToFloatDef(edHardBalance.Text, NaN), lSettings,
    cbActualRangeUnit.Text, lHardCode) then
  begin
    ModalResult := mrNone;
    ShowMessage('Аппаратный баланс: введите число в пределах диапазона ЦАП.');
    edHardBalance.SetFocus;
    Exit;
  end;
  if edSoftBalance.Enabled and not RecorderMic185TrySoftwareBalanceCodeForTag(
    fRegistry, fTag, TextToFloatDef(edSoftBalance.Text, NaN), lSettings,
    cbActualRangeUnit.Text, lSoftCode) then
  begin
    ModalResult := mrNone;
    ShowMessage('Программный баланс: введите число в пределах диапазона АЦП.');
    edSoftBalance.SetFocus;
    Exit;
  end;
  HardBalanceChanged(nil);
  SoftBalanceChanged(nil);
end;

procedure TRecorderMic185ChannelForm.SettingsChanged(Sender: TObject);
begin
  UpdateActualRange;
  UpdateHardwareBalance;
  UpdateModuleCurrent;
end;

procedure TRecorderMic185ChannelForm.UpdateModuleCurrent(ACachedOnly: Boolean);
var
  lSettings: TMic185ChannelProgramSettings;
  lCurrent: Double;
  lHasCalibration: Boolean;
begin
  RecorderMic185ReadChannelMode('', MIC185DefaultPollFrequencyHz, lSettings);
  ReadSettingsFromUi(lSettings);
  lCurrent := RecorderMic185EffectiveCalibratedCurrent(fRegistry, fTag,
    Abs(Mic185PowerCodeToMa(lSettings.PowerMaCode)), ACachedOnly, lHasCalibration);
  if lHasCalibration then
    lblModuleCurrent.Caption := 'ГХ: ' + FormatFloat('0.0000', lCurrent) + ' мА'
  else
    lblModuleCurrent.Caption := 'ГХ не найдена';
  lblModuleCurrent.Hint := lblModuleCurrent.Caption;
end;

procedure TRecorderMic185ChannelForm.UpdateHardwareBalance;
var
  lSettings: TMic185ChannelProgramSettings;
  lCode: LongWord;
  lSoftCode: Double;
  lConversionHint: string;
begin
  if fUpdatingBalance then Exit;
  fUpdatingBalance := True;
  try
    RecorderMic185ReadChannelMode('', MIC185DefaultPollFrequencyHz, lSettings);
    ReadSettingsFromUi(lSettings);
    if RecorderMic185FindRegisteredHardwareCalibrationForRange(fRegistry,
      fTag, lSettings.MeasRangeIndex) = nil then
      lConversionHint := 'Номинальный пересчет диапазона: аппаратная ГХ выключена или отсутствует. '
    else
      lConversionHint := 'Пересчет по аппаратной ГХ канала. ';
    Label13.Caption := cbActualRangeUnit.Text;
    edHardBalanceCode.Text := IntToStr(fModuleSettings.HardBalance);
    if not fModuleSettings.HardwareBalanceOn then
      edHardBalanceCode.Text := IntToStr(CMic185DefaultHardBalance);
    edSoftBalanceCode.Text := FloatToStr(fSoftBalance + fSoftBalanceFine);
    edSoftBalanceUnit.Text := cbActualRangeUnit.Text;
    edSoftBalance.Text := FloatToStr(RecorderMic185SoftwareBalanceValueForTag(
      fRegistry, fTag, fSoftBalance + fSoftBalanceFine, lSettings,
      cbActualRangeUnit.Text));
    edSoftBalance.Enabled := RecorderMic185TrySoftwareBalanceCodeForTag(
      fRegistry, fTag, 0, lSettings, cbActualRangeUnit.Text, lSoftCode);
    edSoftBalance.ShowHint := True;
    if edSoftBalance.Enabled then
      edSoftBalance.Hint := lConversionHint +
        'Баланс в единицах выхода DataSource, до канальных ГХ'
    else
      edSoftBalance.Hint := 'Редактирование недоступно: аппаратная ГХ нелинейна или коэффициент равен нулю.';
    edHardBalance.Enabled := fModuleSettings.HardwareBalanceOn and
      RecorderMic185TryHardwareBalanceCodeForTag(fRegistry, fTag, 0,
        lSettings, cbActualRangeUnit.Text, lCode);
    edHardBalance.ShowHint := True;
    if not fModuleSettings.HardwareBalanceOn then
    begin
      edHardBalance.Text := '0';
      edHardBalance.Hint := 'Аппаратная балансировка выключена. Сохраненный код ЦАП не изменяется.';
    end
    else
    begin
      edHardBalance.Text := FloatToStr(RecorderMic185HardwareBalanceValueForTag(
        fRegistry, fTag, fModuleSettings.HardBalance, lSettings,
        cbActualRangeUnit.Text));
      if edHardBalance.Enabled then
        edHardBalance.Hint := lConversionHint +
          'Баланс в единицах выхода DataSource, до канальных ГХ'
      else
        edHardBalance.Hint := 'Редактирование недоступно: аппаратная ГХ нелинейна или коэффициент равен нулю.';
    end;
  finally
    fUpdatingBalance := False;
  end;
end;

procedure TRecorderMic185ChannelForm.SoftBalanceChanged(Sender: TObject);
var
  lSettings: TMic185ChannelProgramSettings;
  lCode: Double;
begin
  if fUpdatingBalance or (not edSoftBalance.Enabled) then Exit;
  RecorderMic185ReadChannelMode('', MIC185DefaultPollFrequencyHz, lSettings);
  ReadSettingsFromUi(lSettings);
  if RecorderMic185TrySoftwareBalanceCodeForTag(fRegistry, fTag,
    TextToFloatDef(edSoftBalance.Text, NaN), lSettings, cbActualRangeUnit.Text,
    lCode) then
  begin
    if SameValue(lCode, fSoftBalance + fSoftBalanceFine, 1E-10) then Exit;
    fSoftBalance := Round(lCode);
    fSoftBalanceFine := lCode - fSoftBalance;
    edSoftBalanceCode.Text := FloatToStr(lCode);
  end;
end;

procedure TRecorderMic185ChannelForm.HardBalanceChanged(Sender: TObject);
var
  lSettings: TMic185ChannelProgramSettings;
  lValue: Double;
  lCode: LongWord;
begin
  if fUpdatingBalance or (not edHardBalance.Enabled) then Exit;
  lValue := TextToFloatDef(edHardBalance.Text, NaN);
  RecorderMic185ReadChannelMode('', MIC185DefaultPollFrequencyHz, lSettings);
  ReadSettingsFromUi(lSettings);
  if RecorderMic185TryHardwareBalanceCodeForTag(fRegistry, fTag, lValue,
    lSettings, cbActualRangeUnit.Text, lCode) then
  begin
    fModuleSettings.HardBalance := lCode;
    edHardBalanceCode.Text := IntToStr(lCode);
  end;
end;

procedure TRecorderMic185ChannelForm.ReadSettingsFromUi(
  var ASettings: TMic185ChannelProgramSettings);
var
  lPowerMa: Double;
begin
  if cbNominalRange.ItemIndex >= 0 then
    ASettings.MeasRangeIndex := cbNominalRange.ItemIndex;
  if cbCommutation.ItemIndex >= 0 then
    ASettings.CommutIndex := cbCommutation.ItemIndex;
  if cbSensorScheme.ItemIndex >= 0 then
    ASettings.SensorScheme := cbSensorScheme.ItemIndex;
  if cbModulePower.ItemIndex >= 0 then
  begin
    lPowerMa := TextToFloatDef(cbModulePower.Text, cbModulePower.ItemIndex);
    ASettings.PowerMaCode := Mic185PowerMaToCode(lPowerMa);
  end;
  ASettings.SoftBalance := fSoftBalance;
  ASettings.SoftBalanceFine := fSoftBalanceFine;
  if chkChannelShunt.Checked then
    ASettings.ShuntOn := 1
  else
    ASettings.ShuntOn := 0;
  ASettings.TensoSensitivity := TextToFloatDef(edStrainSensitivity.Text, 2);
  ASettings.Resistance := TextToFloatDef(edOuterResistance.Text, 200);
  ASettings.BlockSize := 1;
end;

procedure TRecorderMic185ChannelForm.ReadModuleSettingsFromUi(
  var ASettings: TMic185ModuleProgramSettings);
begin
  if fModuleSettings.HardwareBalanceOn and edHardBalance.Enabled then
    ASettings.HardBalance := fModuleSettings.HardBalance;
end;

procedure TRecorderMic185ChannelForm.UpdateActualRange;
var
  lSettings: TMic185ChannelProgramSettings;
begin
  RecorderMic185ReadChannelMode('', MIC185DefaultPollFrequencyHz, lSettings);
  ReadSettingsFromUi(lSettings);
  edActualRange.Text := RecorderMic185EffectiveRangeTextForTag(fRegistry, fTag,
    lSettings, cbActualRangeUnit.Text);
end;

procedure TRecorderMic185ChannelForm.LoadTag(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag; const AModuleSettings: TMic185ModuleProgramSettings);
var
  lChannelIndex: Integer;
  lGroup: Integer;
  lGroupAddition: TMic185GroupAdditionArray;
  lSettings: TMic185ChannelProgramSettings;
begin
  fRegistry := ARegistry;
  fTag := ATag;
  fModuleSettings := AModuleSettings;
  FillCombo(cbNominalRange, ['±500', '±50', '±5', '±0.5'], 2);
  FillCombo(cbActualRangeUnit, ['мВ', 'Ом', 'мкстрн', 'мВ(тензо)'], 0);
  FillCombo(cbCommutation, ['Вход', 'Земля', '49 мВ'], 0);
  FillCombo(cbThermoChannel, ['1', '2', '3', '4', 'выкл'], 0);
  FillCombo(cbSensorScheme, ['Тензометр', 'Полумост', 'Мост'], 0);
  FillCombo(cbModulePower, ['0', '1', '2', '3', '4', '5', '6'], 4);
  FillCombo(cbShuntValue, ['откл', '0', '1', '2', '3'], 0);
  edNominalRangeUnit.Text := 'мВ';
  edActualRange.Text := '±5.000';
  edSoftBalance.Text := '0';
  edSoftBalanceUnit.Text := 'код АЦП';
  edStrainSensitivity.Text := '2.000';
  edOuterResistance.Text := '200.000';
  edInnerResistance.Text := '10000';
  edHardBalanceCode.Text := IntToStr(fModuleSettings.HardBalance);
  chkChannelShunt.Checked := False;
  cbNominalRange.OnChange := @SettingsChanged;
  cbActualRangeUnit.OnChange := @SettingsChanged;
  cbModulePower.OnChange := @SettingsChanged;
  cbSensorScheme.OnChange := @SettingsChanged;
  edStrainSensitivity.OnChange := @SettingsChanged;
  edOuterResistance.OnChange := @SettingsChanged;
  if ATag <> nil then
  begin
    Caption := 'Свойства канала ' + ATag.Address;
    RecorderMic185GetSourceChannelMode(fRegistry, ATag.SourceId, ATag.Address,
      ATag.PollFrequencyHz, lSettings);
    if Trim(ATag.SourceValueMode) <> '' then
      RecorderMic185ReadChannelMode(ATag.SourceValueMode, ATag.PollFrequencyHz,
        lSettings);
    edSoftBalance.Text := IntToStr(lSettings.SoftBalance);
    fSoftBalance := lSettings.SoftBalance;
    fSoftBalanceFine := lSettings.SoftBalanceFine;
    if lSettings.MeasRangeIndex <= CMic185Range05mV then
      cbNominalRange.ItemIndex := lSettings.MeasRangeIndex;
    if lSettings.CommutIndex <= CMic185CommutCalibr then
      cbCommutation.ItemIndex := lSettings.CommutIndex;
    if lSettings.SensorScheme <= CMic185SensorSchemeBridge then
      cbSensorScheme.ItemIndex := lSettings.SensorScheme;
    cbModulePower.ItemIndex := Round(Mic185PowerCodeToMa(
      lSettings.PowerMaCode));
    if cbModulePower.ItemIndex < 0 then
      cbModulePower.ItemIndex := 0
    else if cbModulePower.ItemIndex >= cbModulePower.Items.Count then
      cbModulePower.ItemIndex := cbModulePower.Items.Count - 1;
    if lSettings.ShuntOn = 0 then
      cbShuntValue.ItemIndex := 0
    else if lSettings.ShuntOn < LongWord(cbShuntValue.Items.Count) then
      cbShuntValue.ItemIndex := lSettings.ShuntOn + 1;
    chkChannelShunt.Checked := lSettings.ShuntOn <> 0;
    edActualRange.Text := RecorderMic185RangeText(lSettings.MeasRangeIndex);
    cbActualRangeUnit.Text := RecorderMic185RangeUnitText(lSettings.MeasRangeIndex);
    edStrainSensitivity.Text := FloatToStr(lSettings.TensoSensitivity);
    edOuterResistance.Text := FloatToStr(lSettings.Resistance);
    cbActualRangeUnit.Text := RecorderMic185GetSourceChannelUnitName(
      fRegistry, ATag.SourceId, ATag.Address);
    if SameText(cbActualRangeUnit.Text, 'мкм/м') then
      cbActualRangeUnit.ItemIndex := cbActualRangeUnit.Items.IndexOf('мкстрн');
    if cbActualRangeUnit.Text = '' then
    begin
      if not Mic185UnitIsRawCode(ATag.UnitName) then
        cbActualRangeUnit.Text := ATag.UnitName;
      if cbActualRangeUnit.Text = '' then
        cbActualRangeUnit.Text := RecorderMic185RangeUnitText(
          lSettings.MeasRangeIndex);
    end;
    lChannelIndex := RecorderMic185ChannelAddressToIndex(ATag.Address);
    if lChannelIndex >= 0 then
    begin
      lGroup := lChannelIndex div 16;
      RecorderMic185GetSourceGroupAddition(fRegistry, ATag.SourceId,
        lGroupAddition);
      if lGroupAddition[lGroup] <= CMic185ModAddOff then
        cbThermoChannel.ItemIndex := Integer(lGroupAddition[lGroup]);
    end;
  end;
  UpdateActualRange;
  UpdateHardwareBalance;
  edHardBalance.OnChange := @HardBalanceChanged;
  edSoftBalance.OnChange := @SoftBalanceChanged;
  UpdateModuleCurrent(False);
end;

procedure TRecorderMic185ChannelForm.SaveTag(ATag: TRecorderTag;
  var AModuleSettings: TMic185ModuleProgramSettings);
var
  lChannelIndex: Integer;
  lSettings: TMic185ChannelProgramSettings;
begin
  if ATag = nil then
    Exit;
  RecorderMic185ReadChannelMode(ATag.SourceValueMode, ATag.PollFrequencyHz,
    lSettings);
  ReadSettingsFromUi(lSettings);
  ReadModuleSettingsFromUi(AModuleSettings);
  { Явно выбранная пользователем единица MIC-185 не должна затем заменяться
    выходной единицей аппаратной ГХ при перестроении шкал. }
  ATag.AutoUnit := False;
  ATag.SourceUnitName := cbActualRangeUnit.Text;
  ATag.UnitName := cbActualRangeUnit.Text;
  ATag.SourceValueMode := RecorderMic185FormatChannelMode(lSettings);
  RecorderMic185SetSourceChannelUnitName(fRegistry, ATag.SourceId,
    ATag.Address, ATag.PollFrequencyHz, ATag.UnitName);
  lChannelIndex := RecorderMic185ChannelAddressToIndex(ATag.Address);
  if (lChannelIndex >= 0) and
    (cbThermoChannel.ItemIndex >= Integer(CMic185ModAdd1)) and
    (cbThermoChannel.ItemIndex <= Integer(CMic185ModAddOff)) then
    RecorderMic185SetSourceChannelAddition(fRegistry, ATag.SourceId,
      ATag.PollFrequencyHz, lChannelIndex, cbThermoChannel.ItemIndex);
  ApplyMic185HardwareModeFromUnit(fRegistry, ATag);
  ATag.RangeMax := RecorderMic185EffectiveRangeMaxForTag(fRegistry, ATag,
    lSettings, ATag.UnitName);
  ATag.RangeMin := -ATag.RangeMax;
end;

function ShowRecorderMic185ChannelDialog(AOwner: TComponent;
  ARegistry: TRecorderTagRegistry; ATag: TRecorderTag;
  var AModuleSettings: TMic185ModuleProgramSettings): Boolean;
var
  lForm: TRecorderMic185ChannelForm;
begin
  lForm := TRecorderMic185ChannelForm.Create(AOwner);
  try
    lForm.LoadTag(ARegistry, ATag, AModuleSettings);
    Result := lForm.ShowModal = mrOk;
    if Result then
      lForm.SaveTag(ATag, AModuleSettings);
  finally
    lForm.Free;
  end;
end;

end.
