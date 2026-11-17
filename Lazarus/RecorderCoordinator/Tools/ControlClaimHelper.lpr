program ControlClaimHelper;
{$mode objfpc}{$H+}{$codepage UTF8}
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Classes, SysUtils, IniFiles, fphttpclient, fpjson, jsonparser,
  uRecorderLanDiscovery;

type
  THost = record
    Id, Owner, Claim: string;
    Managed, Reachable: Boolean;
  end;
  TTarget = record
    Address, Id, Claim: string;
    Complete: Boolean;
  end;
var
  Targets: array[0..3] of TTarget;
  Endpoint, CoordinatorId: string;

function ReadHosts: TJSONData;
var C: TFPHTTPClient;
begin
  C := TFPHTTPClient.Create(nil);
  try
    C.ConnectTimeout := 1000;
    C.IOTimeout := 1000;
    Result := GetJSON(C.Get(Endpoint));
    if not (Result is TJSONArray) then
    begin
      Result.Free;
      raise Exception.Create('Invalid hosts response');
    end;
  finally C.Free; end;
end;

function FindHost(AHosts: TJSONData; const AAddress: string; out H: THost): Boolean;
var I, Count: Integer; O: TJSONObject;
begin
  H := Default(THost);
  Count := 0;
  for I := 0 to AHosts.Count - 1 do
  begin
    if not (AHosts.Items[I] is TJSONObject) then Continue;
    O := TJSONObject(AHosts.Items[I]);
    if O.Get('address', '') <> AAddress then Continue;
    Inc(Count);
    H.Id := O.Get('instance_id', '');
    H.Owner := O.Get('control_owner', '');
    H.Claim := O.Get('control_claim', '');
    H.Managed := O.Get('managed', False);
    H.Reachable := O.Get('recorder_reachable', False);
  end;
  Result := (Count = 1) and (Trim(H.Id) <> '') and H.Managed;
end;

procedure Refuse(const AAddress, AReason: string);
begin
  WriteLn(AAddress, ': ', AReason);
  raise Exception.Create('Refused');
end;

function Run: Boolean;
var
  Ini: TIniFile;
  D: TRecorderLanDiscovery;
  Hosts: TJSONData;
  H: THost;
  Id: TGuid;
  Token, ArmAddress: string;
  Port, I, J, Remaining: Integer;
  Deadline, NextSend: QWord;
begin
  Result := False;
  if (ParamCount <> 6) or not FileExists(ParamStr(1)) then
    raise Exception.Create('Expected existing INI, ARM address and four target addresses');
  ArmAddress := ParamStr(2);
  if (ArmAddress = '') or (Pos(':', ArmAddress) > 0) then
    raise Exception.Create('Invalid ARM address');
  Ini := TIniFile.Create(ParamStr(1));
  try
    CoordinatorId := Trim(Ini.ReadString('coordinator', 'instance_id', ''));
    Token := Ini.ReadString('coordinator', 'auth_token', '');
    Port := Ini.ReadInteger('service', 'port', 0);
  finally Ini.Free; end;
  { An empty token is valid in the existing production configuration; use
    exactly the panel's setting rather than inventing new credentials. }
  if (CoordinatorId = '') or (Port < 1) or (Port > 65535) then
    raise Exception.Create('Incomplete coordinator configuration');
  Endpoint := 'http://127.0.0.1:' + IntToStr(Port) + '/api/v1/hosts';
  Hosts := ReadHosts;
  try
    for I := 0 to High(Targets) do
    begin
      Targets[I].Address := ParamStr(I + 3);
      if Targets[I].Address = ArmAddress then
        Refuse(Targets[I].Address, 'refused-local-target');
      for J := 0 to I - 1 do
        if Targets[J].Address = Targets[I].Address then
          Refuse(Targets[I].Address, 'refused-duplicate-target');
      if not FindHost(Hosts, Targets[I].Address, H) then
        Refuse(Targets[I].Address, 'refused-unknown-or-unmanaged-host');
      if (H.Owner <> '') and (H.Owner <> CoordinatorId) then
        Refuse(Targets[I].Address, 'refused-foreign-owner');
      Targets[I].Id := H.Id;
      CreateGUID(Id);
      Targets[I].Claim := GUIDToString(Id);
    end;
  finally Hosts.Free; end;
  D := TRecorderLanDiscovery.Create(rdrCoordinator, CoordinatorId,
    'Recorder Coordinator', Port, '', ArmAddress);
  try
    D.SetControlToken(Token);
    Token := '';
    D.Start;
    Deadline := GetTickCount64 + 14000;
    NextSend := 0;
    repeat
      Hosts := ReadHosts;
      try
        Remaining := 0;
        for I := 0 to High(Targets) do
        begin
          if not FindHost(Hosts, Targets[I].Address, H) or
            (H.Id <> Targets[I].Id) then
            Refuse(Targets[I].Address, 'refused-host-identity-changed');
          if (H.Owner <> '') and (H.Owner <> CoordinatorId) then
            Refuse(Targets[I].Address, 'refused-foreign-owner');
          Targets[I].Complete := (H.Owner = CoordinatorId) and
            (H.Claim = Targets[I].Claim) and H.Reachable;
          if not Targets[I].Complete then
          begin
            Inc(Remaining);
            if GetTickCount64 >= NextSend then
              D.RequestClaim(Targets[I].Address, Targets[I].Id,
                Targets[I].Claim, False);
          end;
        end;
        if GetTickCount64 >= NextSend then NextSend := GetTickCount64 + 1000;
      finally Hosts.Free; end;
      if Remaining = 0 then Break;
      Sleep(200);
    until GetTickCount64 >= Deadline;
    Result := Remaining = 0;
    for I := 0 to High(Targets) do
      if Targets[I].Complete then WriteLn(Targets[I].Address, ': claimed-reachable')
      else WriteLn(Targets[I].Address, ': not-confirmed');
  finally
    D.Stop;
    D.Free;
  end;
end;

begin
  try
    if not Run then Halt(1);
  except
    on E: Exception do
    begin WriteLn('helper: failed'); Halt(1); end;
  end;
end.
