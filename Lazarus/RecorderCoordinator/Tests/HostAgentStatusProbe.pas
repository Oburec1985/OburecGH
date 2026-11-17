program HostAgentStatusProbe;
{$mode objfpc}{$H+}
uses SysUtils, fpjson, jsonparser, uCoordinatorHostAgentClient;
var Response, ErrorText: string; Status: Integer; Data: TJSONData;
begin
  if ParamCount <> 1 then Halt(2);
  if not HostAgentHttpRequest(ParamStr(1), 8766, '', '/api/v1/status',
    False, 3000, Response, Status, ErrorText) then
    raise Exception.Create(ErrorText);
  if Status <> 200 then raise Exception.Create('HTTP ' + IntToStr(Status));
  Data := GetJSON(Response);
  try
    if not (Data is TJSONObject) or
      (TJSONObject(Data).Get('sql_local_database', '') = '') then
      raise Exception.Create('Missing sql_local_database');
    WriteLn('OK ', TJSONObject(Data).Get('sql_local_database', ''));
  finally Data.Free end;
end.
