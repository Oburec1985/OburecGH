program CoordinatorDbStatusSmoke;
{$mode objfpc}{$H+}{$codepage UTF8}
uses Classes, SysUtils, uCoordinatorDbStatus, uRecorderSqlDbTypes,
  uCoordinatorConfig, uCoordinatorHostStore;
type
  TReceiver = class
    Done: Boolean;
    Error: string;
    Channels, Bytes: Int64;
    procedure Completed(const AHost, AError: string; AChannels, ABytes: Int64);
  end;
procedure TReceiver.Completed(const AHost, AError: string; AChannels, ABytes: Int64);
begin Done:=True; Error:=AError; Channels:=AChannels; Bytes:=ABytes end;
var R:TReceiver; M:TDbStatusManager; C:TRecorderSqlDbConfig;
    Config:TCoordinatorConfig; Deadline:QWord; OutputFile:TStringList;
begin
  if ParamCount<>2 then Halt(2);
  R:=TReceiver.Create; Config:=TCoordinatorConfig.Create(DefaultCoordinatorHostStoreFile);
  C:=TRecorderSqlDbConfig.Create; M:=TDbStatusManager.Create(@R.Completed);
  try
    Config.Load; C.LoadFromFile(Config.SqlDbConfigFile);
    M.Start(ParamStr(1),Config.HostAgentPort,C.Port,Config.HostAgentToken,C.UserName,C.Password);
    Deadline:=GetTickCount64+30000;
    while (not R.Done) and (GetTickCount64<Deadline) do CheckSynchronize(50);
    if not R.Done then raise Exception.Create('Timeout');
    if ParamStr(1)='10.255.255.1' then begin
      if R.Error='' then raise Exception.Create('Expected unavailable status')
    end else begin
      if R.Error<>'' then raise Exception.Create(R.Error);
      if (R.Channels<=0) or (R.Bytes<=0) then raise Exception.Create('Empty result');
    end;
    OutputFile:=TStringList.Create;
    try OutputFile.Add('error='+R.Error); OutputFile.Add('channels='+IntToStr(R.Channels)); OutputFile.Add('bytes='+IntToStr(R.Bytes));
      OutputFile.SaveToFile(ParamStr(2)) finally OutputFile.Free end;
    Writeln('PASS channels=',R.Channels,' bytes=',R.Bytes);
    M.Start('10.255.255.1',Config.HostAgentPort,C.Port,Config.HostAgentToken,C.UserName,C.Password);
    M.Detach; M:=nil; R.Free; R:=nil;
    Deadline:=GetTickCount64+2500;
    while GetTickCount64<Deadline do CheckSynchronize(50);
  finally if M<>nil then M.Detach; C.Free; Config.Free; R.Free end;
end.
