program Mic185BalanceUiSmoke;
{$mode objfpc}{$H+}{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Controls, Classes, SysUtils, Math, Grids, Types, ExtCtrls, StdCtrls,
  uRecorderTags, uRecorderDataSources, uRecorderMeraPaths, uTagSettingsDialog,
  uRecorderTagBalance, uRecorderMic185DataSource, uMic185MebiusTypes,
  uMic185Constants, uMic185MebiusTcpProtocol, uRecorderMic185ChannelDialog, uRecorderMic185SettingsDialog;

procedure Check(C:Boolean; const S:string);
begin if not C then raise Exception.Create(S); end;
procedure Near(A,B:Double; const S:string);
begin Check(Abs(A-B)<1E-7*Max(1,Abs(B)),S+Format(' %.9g <> %.9g',[A,B])); end;

const SourceId='MIC-185: 127.0.0.1:1';
type
  TMockSource=class(TRecorderDataSourceBase,IRecorderZeroBalanceSupport)
  public
    Calls, LastCount:Integer;
    FirstId:Int64;
    procedure DoCreateTags(ARegistry:TRecorderTagRegistry); override;
    procedure DoTick; override;
    function ZeroBalanceTags(AOwner:TComponent; ATags:TList; AMessages:TStrings):Boolean;
  end;
  TBinding=class
    Timer:TTimer;
    Source:IRecorderDataSource;
    Manager:TRecorderDataSourceManager;
    function Resolve(const AId:string):IInterface;
    function CanBalance(Sender:TObject; R:TRecorderTagRegistry; Tags:TList):Boolean;
    procedure Balance(Sender:TObject; R:TRecorderTagRegistry; Tags:TList);
    procedure CloseProgress(Sender:TObject);
    constructor Create;
    destructor Destroy; override;
  end;
procedure TMockSource.DoCreateTags(ARegistry:TRecorderTagRegistry); begin end;
procedure TMockSource.DoTick; begin end;
function TMockSource.ZeroBalanceTags(AOwner:TComponent; ATags:TList; AMessages:TStrings):Boolean;
begin Inc(Calls); LastCount:=ATags.Count;
  if LastCount>0 then FirstId:=TRecorderTag(ATags[0]).Id; Result:=True; end;
function TBinding.Resolve(const AId:string):IInterface;
begin if AId=SourceId then Result:=Source else Result:=nil; end;
function TBinding.CanBalance(Sender:TObject; R:TRecorderTagRegistry; Tags:TList):Boolean;
begin Result:=RecorderCanZeroBalanceTags(Tags,Manager); end;
procedure TBinding.Balance(Sender:TObject; R:TRecorderTagRegistry; Tags:TList);
begin Check(RecorderTryZeroBalanceTags(nil,R,Tags,Manager),'Tag balance failed'); end;
constructor TBinding.Create;
begin inherited Create; Timer:=TTimer.Create(nil); Timer.Interval:=30;
  Timer.OnTimer:=@CloseProgress; Timer.Enabled:=True; end;
destructor TBinding.Destroy;
begin Timer.Free; inherited Destroy; end;
procedure TBinding.CloseProgress(Sender:TObject);
var I,J:Integer; F:TForm; C:TComponent;
begin
  for I:=0 to Screen.FormCount-1 do begin
    F:=Screen.Forms[I];
    if F.Visible and (F.ClassName='TRecorderZeroBalanceProgressForm') then
      for J:=0 to F.ComponentCount-1 do begin
        C:=F.Components[J];
        if (C is TButton) and TButton(C).Visible and (TButton(C).Caption='Закрыть') then
        begin TButton(C).Click; Exit; end;
      end;
  end;
end;

procedure Fits(C:TControl);
begin Check((C.Left>=0) and (C.Top>=0) and
  (C.Left+C.Width<=C.Parent.ClientWidth) and (C.Top+C.Height<=C.Parent.ClientHeight),
  Format('Clipped runtime control %s: left=%d top=%d width=%d height=%d right=%d bottom=%d parent=%s client=%dx%d',
    [C.Name,C.Left,C.Top,C.Width,C.Height,C.Left+C.Width,C.Top+C.Height,
     C.Parent.Name,C.Parent.ClientWidth,C.Parent.ClientHeight])); end;

procedure TestPackets;
var Channels:TMic185ChannelProgramSettingsArray; Groups:TMic185GroupAdditionArray;
  M:TMic185ModuleProgramSettings; Wire:TMic185BaseSettings; Bytes:TRecorderByteArray;
  I,J:Integer;
begin
  Mic185DefaultChannelProgramSettingsArray(100,Channels);
  Mic185DefaultGroupAdditionSettings(Groups);
  Groups[0]:=4; Groups[1]:=2;
  Mic185DefaultModuleProgramSettings(M); M.HardBalance:=10000;
  Channels[0].SoftBalance:=123; Channels[1].SoftBalance:=-456;
  Channels[1].SoftBalanceFine:=0.25;
  for I:=0 to 1 do begin
    M.HardwareBalanceOn:=I=1;
    Bytes:=Mic185BuildSettingsEx(100,10,False,171,2006006,Channels,Groups,False,M);
    Check(Length(Bytes)=SizeOf(Wire),'Unexpected production PROGRAM binary size');
    Move(Bytes[0],Wire,SizeOf(Wire));
    if I=0 then Check((Wire.HardBalance=8192) and not Wire.HardwareBalanceOn,'OFF wire is not neutral')
    else Check((Wire.HardBalance=10000) and Wire.HardwareBalanceOn,'ON wire lost stored DAC');
    Check(M.HardBalance=10000,'Builder mutated stored manual DAC');
    Check((Channels[0].SoftBalance=123) and (Channels[1].SoftBalance=-456) and
      (Channels[1].SoftBalanceFine=0.25),'Builder changed balance inputs');
    Check((Wire.Channels[0].SoftBalance=123) and (Wire.Channels[1].SoftBalance=-456),
      'PROGRAM lost independent soft balances');
    for J:=0 to High(Groups) do Check(Wire.GroupAddition[J]=Groups[J],'PROGRAM changed group compensation');
  end;
  WriteLn('PASS: real PROGRAM binary OFF neutral8192/false, ON stored10000/true, inputs and other channel balances/group selectors preserved');
end;

var R:TRecorderTagRegistry; B:TBinding; Mock:TMockSource; Source:IRecorderDataSource;
  Manager:TRecorderDataSourceManager; Tag,Other:TRecorderTag; Ah,Current:TRecorderCalibration;
  Settings,AfterSettings:TMic185ChannelProgramSettings; M,AfterM:TMic185ModuleProgramSettings;
  F:TRecorderMic185ChannelForm; H:TRecorderMic185SettingsForm; D:TTagSettingsDialog;
  Selected:TList; Code:LongWord; Value,Nominal,SoftCode:Double; Config,Root:string; I:Integer; Overlap:TRect;
begin
  Application.Initialize;
  try
    Check((ParamCount=1) and (Copy(ParamStr(1),1,5)='/cfg:'),'Require isolated /cfg');
    Config:=ExpandFileName(Copy(ParamStr(1),6,MaxInt));
    Check(ExpandFileName(RecorderAppConfigFileName)=Config,'Config mismatch');
    Check(Pos(ExpandFileName(GetTempDir(False)),Config)=1,'Config outside TEMP');
    Check(not FileExists(Config),'Fresh config required');
    Root:=ExtractFileDir(Config); Check(ForceDirectories(Root),'Create own TEMP');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath))=Root,'MERA mismatch');
    TestPackets;
    R:=TRecorderTagRegistry.Create; Manager:=TRecorderDataSourceManager.Create;
    B:=TBinding.Create; Selected:=TList.Create;
    Mock:=TMockSource.Create(SourceId,'isolated mock',100); Source:=Mock;
    B.Source:=Source; B.Manager:=Manager;
    try
      R.ConfigureTagSources(@B.Resolve); Manager.AddSource(Source);
      Tag:=R.AddTag(TRecorderTag.Create(101,'Selected',32,True));
      Other:=R.AddTag(TRecorderTag.Create(102,'Unselected',32,True));
      Tag.SourceId:=SourceId; Tag.Address:='1-01'; Tag.UnitName:='Ohm';
      Tag.SourceUnitName:='Ohm'; Tag.SourceHardwareOutputUnitName:='Ohm';
      Other.SourceId:=SourceId; Other.Address:='1-02';
      RecorderMic185ReadChannelMode('',100,Settings); Settings.MeasRangeIndex:=0;
      Settings.PowerMaCode:=Mic185PowerMaToCode(4); Settings.SoftBalance:=37;
      Settings.SoftBalanceFine:=0.25;
      Tag.SourceValueMode:=RecorderMic185FormatChannelMode(Settings);
      RecorderMic185SetSourceChannelMode(R,SourceId,Tag.Address,100,Settings);
      RecorderMic185SetSourcePowerMaCode(R,SourceId,100,Settings.PowerMaCode);
      RecorderMic185SetSourceChannelUnitName(R,SourceId,Tag.Address,100,'Ом');
      Ah:=TRecorderCalibration.Create(rckLinear); Ah.Name:='MIC185 sn0171 range1 ch01';
      Ah.UnitIn:='code'; Ah.UnitOut:='mV'; Ah.Scale:=0.0306; Ah.Offset:=73;
      R.Calibrations.Add(Ah); Tag.HardwareCalibrationName:=Ah.Name; Tag.HardwareCalibrationEnabled:=True;
      Nominal:=Abs(Mic185PowerCodeToMa(Settings.PowerMaCode));
      Current:=TRecorderCalibration.Create(rckLinear); Current.Name:='MIC185 sn0171 current ch01';
      Current.UnitIn:='mA'; Current.UnitOut:='mA'; Current.Scale:=1; Current.Offset:=3.9-Nominal;
      R.Calibrations.Add(Current);
      Value:=RecorderMic185HardwareBalanceValueForTag(R,Tag,10000,Settings,'Ом');
      Near(Value,(10000-8192)*4*0.0306/3.9,'AH/current calibration delta');
      Near(RecorderMic185HardwareBalanceValueForTag(R,Tag,8192,Settings,'Ом'),0,'Neutral has offset');
      Check(RecorderMic185TryHardwareBalanceCodeForTag(R,Tag,Value,Settings,'Ом',Code) and (Code=10000),'Inverse delta');
      Check(RecorderMic185TryHardwareBalanceCodeForTag(R,Tag,0,Settings,'Ом',Code) and (Code=8192),'Zero Ohm is not8192');
      Value:=RecorderMic185SoftwareBalanceValueForTag(R,Tag,37.25,Settings,'Ом');
      Near(Value,37.25*0.0306/3.9,'Soft ADC fraction physical');
      Check(RecorderMic185TrySoftwareBalanceCodeForTag(R,Tag,Value,Settings,'Ом',SoftCode),'Soft inverse rejected');
      Near(SoftCode,37.25,'Soft inverse fraction lost');
      Check(not RecorderMic185TrySoftwareBalanceCodeForTag(R,Tag,NaN,Settings,'Ом',SoftCode),'Soft NaN accepted');
      Check(not RecorderMic185TrySoftwareBalanceCodeForTag(R,Tag,1E10,Settings,'Ом',SoftCode),'Soft overrange accepted');
      Check(not RecorderMic185TryHardwareBalanceCodeForTag(R,Tag,1E10,Settings,'Ом',Code),'DAC overrange accepted');
      Tag.HardwareCalibrationEnabled:=False;
      Near(RecorderMic185HardwareBalanceValueForTag(R,Tag,10000,Settings,'mV'),
        (10000-8192)*4*500/32768,'500mV nominal fallback');
      Tag.HardwareCalibrationEnabled:=True;
      Mic185DefaultModuleProgramSettings(M); M.HardBalance:=10000; M.HardwareBalanceOn:=True;
      F:=TRecorderMic185ChannelForm.Create(nil);
      try
        { Empty per-tag mode is valid legacy configuration: runtime reads the
          source JSON. A nonempty tag mode explicitly overrides that baseline. }
        Tag.SourceValueMode:=''; F.LoadTag(R,Tag,M); AfterM:=M; F.SaveTag(Tag,AfterM);
        RecorderMic185ReadChannelMode(Tag.SourceValueMode,100,AfterSettings);
        Check((AfterSettings.SoftBalance=37) and (AfterSettings.SoftBalanceFine=0.25),
          'Empty tag mode lost source JSON soft37/.25');
        Settings.SoftBalance:=44; Settings.SoftBalanceFine:=0.125;
        Tag.SourceValueMode:=RecorderMic185FormatChannelMode(Settings);
        F.LoadTag(R,Tag,M); AfterM:=M; F.SaveTag(Tag,AfterM);
        RecorderMic185ReadChannelMode(Tag.SourceValueMode,100,AfterSettings);
        Check((AfterSettings.SoftBalance=44) and (AfterSettings.SoftBalanceFine=0.125),
          'Explicit tag mode failed to override source JSON');
        Settings.SoftBalance:=37; Settings.SoftBalanceFine:=0.25;
        Tag.SourceValueMode:=RecorderMic185FormatChannelMode(Settings);
        F.LoadTag(R,Tag,M); Check(F.edHardBalanceCode.ReadOnly,'DAC code is editable');
        F.Show; Application.ProcessMessages;
        Check(F.lblModuleCurrent.Caption='ГХ: '+FormatFloat('0.0000',3.9)+' мА',
          'Current label does not show per-channel calibrated3.9mA: '+F.lblModuleCurrent.Caption);
        Check(Assigned(F.cbModulePower.OnChange),'Module current change event missing');
        F.cbModulePower.ItemIndex:=F.cbModulePower.Items.IndexOf('5');
        F.cbModulePower.OnChange(F.cbModulePower); Application.ProcessMessages;
        Check(F.lblModuleCurrent.Caption='ГХ: '+FormatFloat('0.0000',
          Abs(Mic185PowerCodeToMa(Mic185PowerMaToCode(5)))+Current.Offset)+' мА',
          'Current label did not update after nominal5mA: '+F.lblModuleCurrent.Caption);
        F.cbModulePower.ItemIndex:=F.cbModulePower.Items.IndexOf('4');
        F.cbModulePower.OnChange(F.cbModulePower);
        Current.Name:='temporary missing current GX';
        F.cbModulePower.OnChange(F.cbModulePower); Application.ProcessMessages;
        Check(F.lblModuleCurrent.Caption='ГХ не найдена',
          'Missing current GX is not identified: '+F.lblModuleCurrent.Caption);
        Current.Name:='MIC185 sn0171 current ch01';
        F.cbModulePower.OnChange(F.cbModulePower); Application.ProcessMessages;
        Check(F.lblModuleCurrent.Caption='ГХ: '+FormatFloat('0.0000',3.9)+' мА',
          'Current label did not restore calibrated current');
        Fits(F.lblModuleCurrent);
        Check(not IntersectRect(Overlap,F.lblModuleCurrent.BoundsRect,F.cbModulePower.BoundsRect),
          'Calibrated current label overlaps nominal current combo');
        Fits(F.edHardBalance); Fits(F.edHardBalanceCode); Fits(F.edSoftBalance); Fits(F.edSoftBalanceCode);
        Fits(F.gbModule); Fits(F.gbChannel);
        Check(not IntersectRect(Overlap,F.Label13.BoundsRect,F.edHardBalance.BoundsRect),
          'Physical hardware unit label covers edit');
        Check(not IntersectRect(Overlap,F.Label13.BoundsRect,F.edHardBalanceCode.BoundsRect),
          'Hardware unit label covers DAC code');
        Check(not IntersectRect(Overlap,F.edSoftBalanceUnit.BoundsRect,F.edSoftBalance.BoundsRect),
          'Soft unit covers physical edit');
        Check(not IntersectRect(Overlap,F.edSoftBalanceUnit.BoundsRect,F.edSoftBalanceCode.BoundsRect),
          'Soft unit covers ADC code');
        Check(F.edSoftBalanceCode.ReadOnly and F.edSoftBalance.Enabled,'Soft code editable or physical disabled');
        F.SaveTag(Tag,AfterM);
        RecorderMic185ReadChannelMode(Tag.SourceValueMode,100,AfterSettings);
        Check((AfterSettings.SoftBalance=37) and (AfterSettings.SoftBalanceFine=0.25),
          'Unedited UI lost original soft integer/fraction split');
        F.edSoftBalance.Text:='0';
        F.SaveTag(Tag,AfterM);
        RecorderMic185ReadChannelMode(Tag.SourceValueMode,100,AfterSettings);
        Check((AfterSettings.SoftBalance=0) and (AfterSettings.SoftBalanceFine=0),'Soft physical zero did not save code0');
        Check(F.edHardBalance.Enabled and not F.edHardBalance.ReadOnly,'Physical balance not editable');
        Check(Assigned(F.edHardBalance.OnChange),'Physical edit event missing');
        F.edHardBalance.Text:='0';
        F.SaveTag(Tag,AfterM); Check(AfterM.HardBalance=8192,'UI zero Ohm did not save neutral');
        M.HardwareBalanceOn:=False; F.LoadTag(R,Tag,M);
        Check((F.edHardBalance.Text='0') and not F.edHardBalance.Enabled,'OFF physical UI not zero/disabled');
        Check(F.edHardBalanceCode.Text='8192','OFF UI code is not effective neutral');
        AfterM:=M; F.SaveTag(Tag,AfterM); Check(AfterM.HardBalance=10000,'OFF UI overwrote manual code');
        Ah.Kind:=rckPolynomial; Ah.K2:=0.01; M.HardwareBalanceOn:=True;
        Check(not RecorderMic185TrySoftwareBalanceCodeForTag(R,Tag,1,Settings,'Ом',SoftCode),
          'Nonlinear soft inverse accepted');
        Check(not RecorderMic185TryHardwareBalanceCodeForTag(R,Tag,1,Settings,'Ом',Code),
          'Nonlinear DAC inverse accepted');
        F.LoadTag(R,Tag,M);
        Check(not F.edHardBalance.Enabled and not F.edSoftBalance.Enabled,
          'Nonlinear physical balance edit is enabled');
        Ah.Kind:=rckLinear; Ah.K2:=0;
      finally F.Free; end;
      WriteLn('PASS: physical forward/inverse, AH offset/currentGX, calibrated current label3.9mA/nominal change/missingGX, nominal fallback, soft37+.25 unchanged and editedzero->0; DACzero->8192/OFFeffective0+8192 preservesstored10000; nonlinear disabled; runtime bounds/labels');
      Selected.Add(Tag);
      D:=TTagSettingsDialog.CreateDialog(nil,R,Selected,Manager,nil,200,nil,@B.CanBalance,@B.Balance);
      try D.fZeroBalanceBtn.Click; finally D.Free; end;
      Check((Mock.Calls=1) and (Mock.LastCount=1) and (Mock.FirstId=Tag.Id),'Tag entry did not use source support');
      H:=TRecorderMic185SettingsForm.Create(nil);
      try
        { Loopback port1 is deliberately closed. LoadSource only probes identity;
          balance below is bound to the mock interface, never a physical device. }
        H.LoadSource(R,SourceId);
        H.gridChannels.Selection:=Rect(0,1,H.gridChannels.ColCount-1,1);
        H.btnBalance.Click;
      finally H.Free; end;
      Check((Mock.Calls=2) and (Mock.LastCount=1) and (Mock.FirstId=Tag.Id),'Hardware entry bypassed same source support');
      Check(not FileExists(Config),'Test wrote app config');
      WriteLn('PASS: tag and hardware dialog buttons reach same mock IRecorderZeroBalanceSupport with same selected tag; no physical balance executed');
    finally Selected.Free; Manager.Free; B.Source:=nil; B.Free; Source:=nil; R.Free; end;
  except on E:Exception do begin WriteLn(StdErr,'FAIL: ',E.Message); Halt(1); end; end;
end.
