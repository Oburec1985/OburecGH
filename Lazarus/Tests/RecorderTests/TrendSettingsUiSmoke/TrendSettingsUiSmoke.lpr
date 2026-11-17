program TrendSettingsUiSmoke;
{$mode objfpc}{$H+}
{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces, Forms, Controls, StdCtrls, ExtCtrls, Classes, SysUtils,
  uRecorderTags, uRecorderFormModel, uRecorderTrendSettingsDialog,
  uRecorderMeraPaths;

procedure Check(C: Boolean; const S: string);
begin if not C then raise Exception.Create(S); end;

type
  TScript = class
    Timer: TTimer;
    Mode: Integer;
    Seen: Boolean;
    Failure: string;
    procedure Tick(Sender: TObject);
    constructor Create;
    destructor Destroy; override;
  end;

constructor TScript.Create;
begin inherited Create; Timer := TTimer.Create(nil); Timer.Interval := 30;
  Timer.Enabled := False; Timer.OnTimer := @Tick; end;
destructor TScript.Destroy;
begin Timer.Free; inherited Destroy; end;

procedure TScript.Tick(Sender: TObject);
var F: TForm; C: TComboBox; E: TEdit; L: TListBox; I: Integer;
  procedure Filter(const S: string; const Expected: string);
  begin
    E.Text := S;
    Check((C.Items.Count = 1) and (C.Items[0] = Expected), 'Substring filter: '+S);
  end;
  procedure SelectLine(N: Integer);
  begin L.ItemIndex := N; L.OnClick(L); end;
  procedure Pick(N: Integer);
  begin C.ItemIndex := N; Check(Assigned(C.OnSelect), 'Tag selection event absent'); C.OnSelect(C); end;
begin
  F := nil;
  for I := 0 to Screen.FormCount-1 do
    if Screen.Forms[I].Visible and
      (Screen.Forms[I].FindComponent('LineTagCombo') <> nil) then F := Screen.Forms[I];
  if F = nil then Exit;
  Timer.Enabled := False; Seen := True;
  try
    C := TComboBox(F.FindComponent('LineTagCombo'));
    E := TEdit(F.FindComponent('LineTagSearch'));
    L := TListBox(F.FindComponent('LineList'));
    Check((E <> nil) and (L <> nil), 'Visible search/list missing');
    Check(E.Text='', 'Initial search is not empty: '+E.Text);
    Check((C.Items.Count=3) and (C.Items[0]='ZuluNeedle') and
      (C.Items[1]='Mike') and (C.Items[2]='Alpha'), 'Not configuration display order: '+C.Items.CommaText);
    Check(TLabel(F.FindComponent('AxisMinLabel')).Caption <> 
      TLabel(F.FindComponent('AxisMaxLabel')).Caption, 'Axis bounds captions ambiguous');
    Check(TEdit(F.FindComponent('AxisMin')).Text <> TEdit(F.FindComponent('AxisMax')).Text,
      'Axis bound controls not populated');
    if Mode=0 then
    begin
      Check(C.Text='Alpha', 'Initial binding not loaded');
      Filter('nEeD','ZuluNeedle');
      SelectLine(1); SelectLine(0);
      E.Text := '';
      Check(C.Text='Alpha', 'Filtering silently rebound existing tag');
      Filter('-02','Mike');
      E.Text := '';
      Filter('dEsCrIpTiOn','Alpha');
      E.Text := '';
      Filter('NEED','ZuluNeedle'); Pick(0);
      E.Text := ''; SelectLine(1);
      Check(C.Text='Mike', 'Switch changed other line');
      SelectLine(0); Check(C.Text='ZuluNeedle', 'Filtered choice lost on line switch');
      TButton(F.FindComponent('OkButton')).Click;
    end
    else
    begin
      Check(C.Text='ZuluNeedle', 'Reopen lost selected tag');
      Filter('DESCRIPTION','Alpha'); Pick(0);
      TButton(F.FindComponent('CancelButton')).Click;
    end;
  except on X: Exception do begin Failure := X.Message; F.ModalResult := mrCancel; end; end;
end;

procedure CheckSame(A, B: TRecorderTrendComponent);
var I: Integer;
begin
  Check((A.LineCount=B.LineCount) and (A.AxisCount=B.AxisCount) and
    (A.DurationSec=B.DurationSec) and (A.UpdatePeriodSec=B.UpdatePeriodSec) and
    (A.YAxisMode=B.YAxisMode) and (A.LegendVisible=B.LegendVisible) and
    (A.ShowCurrentValues=B.ShowCurrentValues), 'Cancel changed trend options');
  for I:=0 to A.LineCount-1 do
    Check((A.Lines[I].TagId=B.Lines[I].TagId) and
      (A.Lines[I].TagName=B.Lines[I].TagName) and (A.Lines[I].Name=B.Lines[I].Name) and
      (A.Lines[I].AxisIndex=B.Lines[I].AxisIndex) and
      (A.Lines[I].Color=B.Lines[I].Color) and (A.Lines[I].Width=B.Lines[I].Width) and
      (A.Lines[I].Visible=B.Lines[I].Visible) and
      (A.Lines[I].EstimateKind=B.Lines[I].EstimateKind), 'Cancel changed line');
  for I:=0 to A.AxisCount-1 do
    Check((A.Axes[I].Name=B.Axes[I].Name) and (A.Axes[I].Color=B.Axes[I].Color) and
      (A.Axes[I].RangeMin=B.Axes[I].RangeMin) and (A.Axes[I].RangeMax=B.Axes[I].RangeMax),
      'Cancel changed axis');
end;

var R: TRecorderTagRegistry; T: TRecorderTag; C, Snapshot: TRecorderTrendComponent;
  S: TScript; I: Integer; Config, Root: string; Accepted: Boolean; DisplayTags: TList;
const Names: array[0..2] of string=('ZuluNeedle','Alpha','Mike');
  Addresses: array[0..2] of string=('20-01','20-03','20-02');
begin
  Application.Initialize;
  try
    Check((ParamCount=1) and (Copy(ParamStr(1),1,5)='/cfg:'), 'Require isolated /cfg');
    Config := ExpandFileName(Copy(ParamStr(1),6,MaxInt));
    Check(ExpandFileName(RecorderAppConfigFileName)=Config, 'Config mismatch');
    Check(Pos(ExpandFileName(GetTempDir(False)),Config)=1, 'Config outside TEMP');
    Check(not FileExists(Config), 'Fresh config required');
    Root := ExtractFileDir(Config); Check(ForceDirectories(Root), 'Create owned TEMP');
    SetRecorderMeraFilesPath(Root);
    Check(ExpandFileName(ExcludeTrailingPathDelimiter(RecorderMeraFilesPath))=Root,'MERA mismatch');
    R := TRecorderTagRegistry.Create; C := TRecorderTrendComponent.Create;
    Snapshot := TRecorderTrendComponent.Create;
    try
      for I := 0 to 2 do begin
        T := R.AddTag(TRecorderTag.Create(100+I,Names[I],32,True));
        T.Address := Addresses[I]; if I=1 then T.Description := 'middleDescriptionTail';
      end;
      R.SetDisplaySort(rtsAddress,True);
      DisplayTags := TList.Create;
      try R.GetDisplayTags(DisplayTags); Check(DisplayTags.Count=3,'Fixture display tags missing');
      finally DisplayTags.Free; end;
      C.Name := 'Isolated trend'; C.Axes[0].RangeMin := -5; C.Axes[0].RangeMax := 17;
      with C.AddLine do begin TagId:=101; TagName:='Alpha'; end;
      with C.AddLine do begin TagId:=102; TagName:='Mike'; end;
      for I := 0 to 1 do begin
        if I=1 then Snapshot.AssignTrend(C);
        S := TScript.Create;
        try
          S.Mode:=I; S.Timer.Enabled:=True;
          Accepted := ShowRecorderTrendSettingsDialog(nil,C,R);
          Check(S.Seen and (S.Failure=''),S.Failure);
          Check(Accepted=(I=0),'Modal result mismatch');
        finally S.Free; end;
        Check((C.Lines[0].TagId=100) and (C.Lines[0].TagName='ZuluNeedle'),
          'Commit/reopen/cancel changed stable identity');
        Check((C.Lines[1].TagId=102) and (C.Lines[1].TagName='Mike'), 'Other line changed');
        if I=1 then CheckSame(C,Snapshot);
      end;
      Check(not FileExists(Config),'UI wrote config');
      WriteLn('PASS: display order; immediate mixed-case name/address/description filter; hidden binding preserved; filtered choice ID/name; line switch/reopen; cancel; axis bound labels');
    finally Snapshot.Free; C.Free; R.Free; end;
  except on X: Exception do begin WriteLn(StdErr,'FAIL: ',X.Message); Halt(1); end; end;
end.
