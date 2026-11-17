program BatchHardwareCalibrationSmoke;
{$mode objfpc}{$H+}
{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Classes, SysUtils, LazFileUtils,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  uRecorderMeraPaths, uRecorderTags, uTagSettingsDialog, uRecorderDataSources,
  uRecorderMic185DataSource, uRecorderMic185Calibration, uMic185MebiusTypes;

procedure Check(C: Boolean; const S: string);
begin if not C then raise Exception.Create(S); end;

type
  TSourceBinding = class
  public
    Source: IInterface;
    function Resolve(const ASourceId: string): IInterface;
  end;
  TDialogWatch = class
  private
    Timer: TTimer;
    Seen: TList;
    procedure Tick(Sender: TObject);
  public
    Titles: TStringList;
    constructor Create;
    destructor Destroy; override;
  end;

function TSourceBinding.Resolve(const ASourceId: string): IInterface;
begin
  if ASourceId = 'MIC-185: 192.0.2.185:4000' then Result := Source
  else Result := nil;
end;

{$IFDEF MSWINDOWS}
function ObserveDialog(H: HWND; Data: LPARAM): BOOL; stdcall;
var
  W: TDialogWatch;
  ClassName, Caption: array[0..255] of WideChar;
begin
  Result := True;
  Windows.GetClassNameW(H, ClassName, Length(ClassName));
  if WideString(ClassName) <> '#32770' then Exit;
  W := TDialogWatch(Pointer(Data));
  if W.Seen.IndexOf(Pointer(H)) >= 0 then Exit;
  W.Seen.Add(Pointer(H));
  Windows.GetWindowTextW(H, Caption, Length(Caption));
  W.Titles.Add(UTF8Encode(WideString(Caption)));
  { Only message dialogs owned by this test's GUI thread are observed.
    Both legacy MessageBox and TaskDialog use #32770. }
  Windows.PostMessage(H, WM_COMMAND, IDOK, 0);
  Windows.PostMessage(H, WM_USER + 102, IDOK, 0); { TDM_CLICK_BUTTON }
end;
{$ENDIF}

constructor TDialogWatch.Create;
begin
  inherited Create;
  Titles := TStringList.Create;
  Seen := TList.Create;
  Timer := TTimer.Create(nil);
  Timer.Interval := 20;
  Timer.OnTimer := @Tick;
  Timer.Enabled := True;
end;

destructor TDialogWatch.Destroy;
begin Timer.Free; Seen.Free; Titles.Free; inherited Destroy; end;

procedure TDialogWatch.Tick(Sender: TObject);
var
  I: Integer;
  F: TCustomForm;
begin
  for I := 0 to Screen.CustomFormCount - 1 do
  begin
    F := Screen.CustomForms[I];
    if not (fsModal in F.FormState) or (Seen.IndexOf(F) >= 0) then Continue;
    Seen.Add(F);
    Titles.Add(F.Caption);
    F.ModalResult := mrOk;
  end;
  {$IFDEF MSWINDOWS}
  EnumThreadWindows(GetCurrentThreadId, @ObserveDialog, LPARAM(Self));
  {$ENDIF}
end;

procedure TestCase(AMissingIndex: Integer; AMissingWasEnabled: Boolean;
  AExtraMissingIndex: Integer = -1);
var
  R: TRecorderTagRegistry;
  Selected: TList;
  Binding: TSourceBinding;
  F: TTagSettingsDialog;
  Watch: TDialogWatch;
  T: TRecorderTag;
  C: TRecorderCalibration;
  Settings: TMic185ChannelProgramSettings;
  I, ExistingIndex: Integer;
  Names: array[0..2] of string;
begin
  R := TRecorderTagRegistry.Create;
  Selected := TList.Create;
  Binding := TSourceBinding.Create;
  Binding.Source := TRecorderMic185DataSource.Create(
    'MIC-185: 192.0.2.185:4000', '192.0.2.185', 4000, 100, 200);
  F := nil;
  Watch := nil;
  try
    WriteLn('CASE start missing=', AMissingIndex); Flush(Output);
    R.ConfigureTagSources(@Binding.Resolve);
    ExistingIndex := (AMissingIndex + 1) mod 3;
    for I := 0 to 2 do
    begin
      T := R.AddTag(TRecorderTag.Create(100 + I, 'Batch-' + IntToStr(I), 16));
      T.SourceId := 'MIC-185: 192.0.2.185:4000';
      T.Address := Format('185-%.2d', [I + 1]);
      T.PollFrequencyHz := 100;
      T.SourceUnitName := 'mV'; T.SourceHardwareOutputUnitName := 'mV';
      T.UnitName := 'mV'; T.AutoUnit := True;
      T.Description := 'original-' + IntToStr(I);
      RecorderMic185ReadChannelMode('', 100, Settings);
      Settings.MeasRangeIndex := 0;
      RecorderMic185SetSourceChannelMode(R, T.SourceId, T.Address, 100, Settings);
      RecorderMic185SetSourceChannelUnitName(R, T.SourceId, T.Address, 100, 'мВ');
      Names[I] := Format('MIC185 sn0171 range1 ch%.2d', [I + 1]);
      T.HardwareCalibrationName := Names[I];
      if (I <> AMissingIndex) and (I <> AExtraMissingIndex) then
      begin
        C := TRecorderCalibration.Create(rckPiecewiseLinear);
        C.Name := Names[I]; C.UnitIn := 'code'; C.UnitOut := 'mV';
        C.AddPoint(0, 0); C.AddPoint(100, 1);
        R.Calibrations.Add(C);
      end;
      T.HardwareCalibrationEnabled := (I = ExistingIndex) or
        (((I = AMissingIndex) or (I = AExtraMissingIndex)) and AMissingWasEnabled);
      Selected.Add(T);
    end;
    WriteLn('CASE fixture ready'); Flush(Output);
    Watch := TDialogWatch.Create;
    F := TTagSettingsDialog.CreateDialog(nil, R, Selected);
    WriteLn('CASE dialog created'); Flush(Output);
    F.Show;
    Application.ProcessMessages;
    F.fDescriptionEdit.Text := 'batch committed';
    F.fHardwareCurveCheck.State := cbChecked;
    F.fHardwareCurveCheck.OnClick(F.fHardwareCurveCheck);
    WriteLn('CASE checkbox set'); Flush(Output);
    F.fApplyButton.OnClick(F.fApplyButton);
    WriteLn('CASE apply returned'); Flush(Output);
    Application.ProcessMessages;
    Check(Watch.Titles.Count = 1, 'Expected exactly one aggregate message: ' + Watch.Titles.CommaText);
    Check(Watch.Titles[0] = 'Аппаратная ГХ', 'Unexpected fatal message: ' + Watch.Titles[0]);
    for I := 0 to 2 do
    begin
      T := TRecorderTag(Selected[I]);
      Check(T.HardwareCalibrationName = Names[I], 'Hardware assignment changed');
      if (I = AMissingIndex) or (I = AExtraMissingIndex) then
      begin
        Check(T.HardwareCalibrationEnabled = AMissingWasEnabled, 'Missing curve enable flag changed');
        Check(T.Description = 'original-' + IntToStr(I), 'Missing curve tag was partially edited');
      end
      else
      begin
        Check(T.HardwareCalibrationEnabled, 'Available curve not enabled after missing tag');
        Check(T.Description = 'batch committed', 'Available tag edit aborted');
      end;
    end;
    WriteLn('PASS: missing index=', AMissingIndex, '; extra missing=', AExtraMissingIndex,
      '; prior enabled=', AMissingWasEnabled,
      '; available committed; missing untouched; one warning, no abort');
  finally
    Watch.Free; F.Free; Selected.Free; R.Free; Binding.Free;
  end;
end;

var
  Root, ExpectedConfig: string;
  I: Integer;
begin
  try
    Application.Initialize;
    Check((ParamCount = 1) and (Copy(ParamStr(1), 1, 5) = '/cfg:'), 'Require exact isolated /cfg');
    ExpectedConfig := ExpandFileName(Copy(ParamStr(1), 6, MaxInt));
    Check(ExpandFileName(RecorderAppConfigFileName) = ExpectedConfig, 'Config path mismatch');
    Check(Pos(ExpandFileName(GetTempDir(False)), ExpectedConfig) = 1, 'Config must be beneath TEMP');
    Check(not FileExists(ExpectedConfig), 'Fresh config required');
    Root := ExtractFileDir(ExpectedConfig);
    Check(ForceDirectoriesUTF8(Root), 'Create test root');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath)) = Root,
      'MERA path mismatch');
    {$IFDEF MSWINDOWS}
    for I := 0 to 2 do TestCase(I, False);
    TestCase(1, True);
    TestCase(0, False, 2);
    WriteLn('PASS: BatchHardwareCalibrationSmoke; isolated artifacts: ', Root);
    {$ELSE}
    WriteLn('SKIP runtime: native dialog observer currently implemented for Windows only');
    {$ENDIF}
  except
    on E: Exception do begin WriteLn(StdErr, 'FAIL: ', E.Message); Halt(1); end;
  end;
end.
