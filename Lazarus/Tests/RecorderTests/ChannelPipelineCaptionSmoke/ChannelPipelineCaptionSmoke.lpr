program ChannelPipelineCaptionSmoke;
{$mode objfpc}{$H+}{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Classes, SysUtils, StdCtrls,
  uRecorderTags, uTagSettingsDialog;

procedure Check(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then raise Exception.Create(AMessage);
end;

procedure Run;
var
  R: TRecorderTagRegistry;
  T, T2: TRecorderTag;
  C, C2: TRecorderCalibration;
  Tags: TList;
  D: TTagSettingsDialog;
  S: string;

  function CaptionText: string;
  begin
    D := TTagSettingsDialog.CreateDialog(nil, R, Tags);
    try Result := D.fChannelCurveEdit.Text;
    finally D.Free; end;
  end;

begin
  R := TRecorderTagRegistry.Create;
  Tags := TList.Create;
  try
    T := R.CreateTag('caption', 16);
    T.AutoUnit := True;
    T.ChannelCalibrationEnabled := True;
    Tags.Add(T);
    C := TRecorderCalibration.Create(rckScale);
    C.Name := 'first'; C.UnitIn := 'mV'; C.UnitOut := 'V'; C.Scale := 2;
    R.Calibrations.Add(C); T.CalibrationNames.Add(C.Name);
    C2 := TRecorderCalibration.Create(rckLinear);
    C2.Name := 'last'; C2.UnitIn := 'mV'; C2.UnitOut := 'N';
    C2.Scale := 3; C2.Offset := 4;
    R.Calibrations.Add(C2); T.CalibrationNames.Add(C2.Name);
    S := CaptionText;
    Check(Pos('K=6000 N/mV', S) > 0, 'Composed gain or interstep conversion: ' + S);
    Check(Pos('b=4 N', S) > 0, 'Composed offset: ' + S);
    D := TTagSettingsDialog.CreateDialog(nil, R, Tags);
    try
      D.fChannelCurveCheck.Checked := False;
      D.fChannelCurveCheck.OnClick(D.fChannelCurveCheck);
      Check(Pos('K=', D.fChannelCurveEdit.Text) = 0, 'Disabled checkbox kept gain');
      D.fChannelCurveCheck.Checked := True;
      D.fChannelCurveCheck.OnClick(D.fChannelCurveCheck);
      Check(Pos('K=6000', D.fChannelCurveEdit.Text) > 0, 'Enabled checkbox did not refresh');
    finally D.Free; end;
    Check(T.ChannelCalibrationEnabled, 'Presentation changed model enable flag');
    RecorderSetCalibrationStepEnabled(T.CalibrationNames, 0, False);
    S := CaptionText;
    Check(Pos('K=3 N/mV', S) > 0, 'Disabled step was included: ' + S);
    C2.Kind := rckStrain; C2.K1 := 5; C2.K2 := 0;
    Check(Pos('K=5 N/mV', CaptionText) > 0, 'Affine strain gain absent');
    C2.K2 := 1;
    Check(Pos('K=', CaptionText) = 0, 'Nonlinear strain got a constant gain');
    T.CalibrationNames.Add('missing');
    Check(Pos('K=', CaptionText) = 0, 'Missing step got a constant gain');
    T.CalibrationNames.Delete(T.CalibrationNames.Count - 1);
    C2.Kind := rckLinear;
    T2 := R.CreateTag('other', 16);
    T2.ChannelCalibrationEnabled := True;
    T2.CalibrationNames.Add(C.Name); Tags.Add(T2);
    Check(CaptionText = '<разные канальные ГХ>', 'Mixed tags show a single pipeline');
    Tags.Delete(1);
    T.ChannelCalibrationEnabled := False;
    Check(Pos('K=', CaptionText) = 0, 'Disabled channel pipeline got a gain');
  finally
    Tags.Free;
    R.Free;
  end;
end;

begin
  Application.Initialize;
  try
    Run;
    WriteLn('ChannelPipelineCaptionSmoke PASS');
  except
    on E: Exception do
    begin WriteLn(E.ClassName + ': ' + E.Message); Halt(1); end;
  end;
end.
