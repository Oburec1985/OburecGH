program CoordinatorSqlBroadcastTest;
{$mode objfpc}{$H+}
uses SysUtils, fpjson, uCoordinatorModel;
procedure Check(B: Boolean; const S: string);
begin if not B then raise Exception.Create(S) end;
procedure Hello(M: TCoordinatorModel; const Id, Owner, Claim: string);
var J, R: TJSONObject;
begin
  J := TJSONObject.Create;
  try
    J.Add('instance_id', Id); J.Add('remote_address', '192.0.2.' + Id);
    J.Add('coordinator_instance_id', Owner); J.Add('coordinator_claim_id', Claim);
    R := M.RegisterHello(J); R.Free;
  finally J.Free end;
end;
var M: TCoordinatorModel; J, P, R, A, Status: TJSONObject;
    Correlation, CommandId: string;
begin
  M := TCoordinatorModel.Create;
  try
    M.ControlId := 'panel';
    Hello(M, '1', 'panel', 'claim1'); Hello(M, '2', 'other', 'claim2');
    J := TJSONObject.Create;
    try
      J.Add('instance_id', '*'); J.Add('command', 'config.sql_database.set');
      P := TJSONObject.Create; J.Add('payload', P);
      P.Add('host', '192.0.2.92'); P.Add('port', 3050);
      R := M.EnqueueCommand(J, '/srv/current.fdb');
      try
        Check(R.Get('queued_count', 0) = 1, 'wrong recipient count');
        Check(R.Arrays['skipped_hosts'].Count = 1, 'unclaimed host not reported');
        Correlation := R.Get('correlation_id', '');
      finally R.Free end;
    finally J.Free end;
    R := M.NextCommand('1');
    try
      CommandId := R.Get('command_id', '');
      Check(CommandId <> '', 'missing command');
      Check(R.Objects['payload'].Get('server_database', '') = '/srv/current.fdb', 'path missing');
    finally R.Free end;
    A := TJSONObject.Create;
    try
      A.Add('command_id', CommandId); A.Add('result_code', 'databaseError');
      A.Add('result_text', 'connection failed');
      R := M.CompleteCommand(A); R.Free;
    finally A.Free end;
    Status := M.CommandGroupStatus(Correlation);
    try
      Check(Status.Get('failed', 0) = 1, 'failure not counted');
      Check(Status.Arrays['details'].Objects[0].Get('result_code', '') = 'databaseError', 'failure not visible');
    finally Status.Free end;
  finally M.Free end;
  WriteLn('OK: SQL broadcast shows unclaimed hosts and failures');
end.
