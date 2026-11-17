unit uCoordinatorDbStatus;
{$mode objfpc}{$H+}{$codepage UTF8}
interface
uses Classes, SysUtils;
type
  TDbStatusCallback = procedure(const AHost, AError: string;
    AChannels, ABytes: Int64) of object;
  TDbStatusManager = class
  private
    FCallback: TDbStatusCallback;
    FReferences: Integer;
    FLock: TRTLCriticalSection;
    procedure AddRef;
    procedure Release;
  public
    constructor Create(ACallback: TDbStatusCallback);
    destructor Destroy; override;
    procedure Detach;
    procedure Start(const AHost: string; AAgentPort, ADbPort: Word;
      const AToken, AUser, APassword: string);
  end;
implementation
uses fpjson, jsonparser, DB, SQLDB, IBConnection, uCoordinatorHostAgentClient;
type
  TDbStatusWorker = class(TThread)
  private
    FManager: TDbStatusManager;
    FHost, FToken, FUser, FPassword, FError: string;
    FAgentPort, FDbPort: Word;
    FChannels, FBytes: Int64;
    procedure Deliver;
  protected
    procedure Execute; override;
  public
    constructor Create(AManager: TDbStatusManager; const AHost: string;
      AAgentPort, ADbPort: Word; const AToken, AUser, APassword: string);
    destructor Destroy; override;
  end;
constructor TDbStatusManager.Create(ACallback: TDbStatusCallback);
begin inherited Create; InitCriticalSection(FLock); FReferences:=1; FCallback:=ACallback end;
destructor TDbStatusManager.Destroy;
begin DoneCriticalSection(FLock); inherited Destroy end;
procedure TDbStatusManager.AddRef;
begin EnterCriticalSection(FLock); try Inc(FReferences) finally LeaveCriticalSection(FLock) end end;
procedure TDbStatusManager.Release;
var DoFree: Boolean;
begin EnterCriticalSection(FLock); try Dec(FReferences); DoFree:=FReferences=0 finally LeaveCriticalSection(FLock) end; if DoFree then Free end;
procedure TDbStatusManager.Detach;
begin FCallback:=nil; Release end;
procedure TDbStatusManager.Start(const AHost: string; AAgentPort, ADbPort: Word;
  const AToken, AUser, APassword: string);
var W: TDbStatusWorker;
begin W:=TDbStatusWorker.Create(Self,AHost,AAgentPort,ADbPort,AToken,AUser,APassword); try W.Start except W.Free; raise end end;
constructor TDbStatusWorker.Create(AManager: TDbStatusManager; const AHost: string;
  AAgentPort, ADbPort: Word; const AToken, AUser, APassword: string);
begin inherited Create(True); FreeOnTerminate:=True; FManager:=AManager; FManager.AddRef;
  FHost:=AHost; FAgentPort:=AAgentPort; FDbPort:=ADbPort; FToken:=AToken; FUser:=AUser; FPassword:=APassword end;
destructor TDbStatusWorker.Destroy;
begin FManager.Release; inherited Destroy end;
procedure TDbStatusWorker.Deliver;
begin if Assigned(FManager.FCallback) then FManager.FCallback(FHost,FError,FChannels,FBytes) end;
procedure TDbStatusWorker.Execute;
var Response, Err, Path: string; Code: Integer; Data: TJSONData;
    Conn: TIBConnection; Trans: TSQLTransaction; Query: TSQLQuery;
begin
  try
    if not HostAgentHttpRequest(FHost,FAgentPort,FToken,'/api/v1/status',False,1500,Response,Code,Err) then
      raise Exception.Create('HostAgent недоступен');
    if Code<>200 then raise Exception.Create('HostAgent: HTTP '+IntToStr(Code));
    Data:=GetJSON(Response);
    try if not (Data is TJSONObject) then raise Exception.Create('Неверный ответ HostAgent');
      Path:=Trim(TJSONObject(Data).Get('sql_local_database',''));
    finally Data.Free end;
    if not ((Path<>'') and ((Path[1]='/') or (Copy(Path,1,2)='\\') or
      ((Length(Path)>2) and (Path[2]=':') and (Path[3] in ['\','/'])))) then
      raise Exception.Create('Не получен путь базы');
    Conn:=TIBConnection.Create(nil); Trans:=TSQLTransaction.Create(nil); Query:=TSQLQuery.Create(nil);
    try
      Conn.HostName:=FHost; if FDbPort<>0 then Conn.Port:=FDbPort; Conn.DatabaseName:=Path;
      Conn.UserName:=FUser; Conn.Password:=FPassword; Conn.CharSet:='UTF8';
      Conn.Transaction:=Trans; Query.DataBase:=Conn; Query.Transaction:=Trans;
      Conn.Open;
      Query.SQL.Text:='select count(*) from signals'; Query.Open;
      FChannels:=Query.Fields[0].AsLargeInt; Query.Close;
      Query.SQL.Text:='select mon$pages, mon$page_size from mon$database'; Query.Open;
      FBytes:=Query.Fields[0].AsLargeInt * Query.Fields[1].AsLargeInt; Query.Close;
    finally Query.Free; Trans.Free; Conn.Free end;
  except on E:Exception do FError:='Ошибка чтения базы' end;
  FPassword:=''; FToken:=''; Synchronize(@Deliver);
end;
end.
