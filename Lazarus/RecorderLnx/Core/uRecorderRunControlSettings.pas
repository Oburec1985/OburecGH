unit uRecorderRunControlSettings;

{
  Модуль uRecorderRunControlSettings

  Назначение:
    Настройки запуска и остановки одного сеанса Preview/Record. Модель описывает
    пользовательские условия из руководства Recorder: ручной старт, старт по
    уровню, внешний trigger/TTL и старт по задержке; остановку вручную, по уровню
    или по длительности. Модуль также умеет сохранять и загружать эти настройки
    в читаемый INI-файл.

  Место в архитектуре:
    Core/domain. Модуль не зависит от UI, устройств, каналов и файловой записи.
    Он хранит только выбранные пользователем параметры и проверяет их полноту.

  Ограничения первой версии:
    Канал задается строковым именем. Проверка существования канала, привязка к
    дереву устройств, фактический анализ уровня и таймеры будут реализованы
    отдельными ядровыми сервисами поверх этой модели.
}

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, IniFiles,
  uRecorderStateMachine, uRecorderMeraPaths;

type
  { TRecorderSignalEdge
    Направление прохождения порога сигнала. }
  TRecorderSignalEdge = (
    rseRising,   { По нарастающему фронту (снизу вверх) }
    rseFalling   { По спадающему фронту (сверху вниз) }
  );

  { TRecorderStopCondition
    Условие автоматической остановки записи.
    
    rstopManual      - остановка по команде пользователя (вручную).
    rstopSignalLevel - остановка по прохождению уровня сигнала.
    rstopDuration    - остановка через заданную длительность. }
  TRecorderStopCondition = (
    rstopManual,
    rstopSignalLevel,
    rstopDuration
  );

  TRecorderWinposButtonAction = (
    rwbaOpenDirectory,
    rwbaRunWinpos,
    rwbaRunSignalStudio
  );

  { Исключение при некорректных настройках запуска/останова }
  ERecorderRunControlSettingsError = class(Exception);

  { TRecorderRunControlSettings
    Один объект хранит настройки старта и остановки. Это упрощает дальнейшую
    сериализацию конфигурации и передачу параметров в сервис запуска сеанса. }
  TRecorderRunControlSettings = class
  private
    fStartCondition: TRecorderStartCondition;      { Условие старта }
    fStartChannelName: string;                     { Имя канала для условия старта }
    fStartLevel: Double;                           { Пороговый уровень для старта }
    fStartEdge: TRecorderSignalEdge;               { Фронт сигнала для старта }
    fStartDelayMs: Cardinal;                       { Задержка старта в мс }
    fStopCondition: TRecorderStopCondition;        { Условие останова }
    fStopChannelName: string;                      { Имя канала для условия останова }
    fStopLevel: Double;                            { Пороговый уровень для останова }
    fStopEdge: TRecorderSignalEdge;                { Фронт сигнала для останова }
    fStopDelayMs: Cardinal;                        { Задержка останова (длительность) в мс }
    fScreenUpdateMs: Cardinal;                     { Период обновления экрана в мс }
    fDisplayBufferMs: Cardinal;                    { Длина отображаемого окна данных в мс }
    fDataUpdateMs: Cardinal;                       { Период обновления источников данных в мс }
    fRecordRootDir: string;                        { Корневой каталог записи MERA-кадров }
    fRecordShareName: string;                      { Имя SMB-ресурса каталога замеров }
    fMeraFilesPath: string;                        { Корень Mera Files: SDB и calibr }
    fWinposButtonAction: TRecorderWinposButtonAction;
    fWinposProgram: string;
    fSignalStudioProgram: string;

    function ValidateStart(out AMessage: string): Boolean;
    function ValidateStop(out AMessage: string): Boolean;
    function ValidateTiming(out AMessage: string): Boolean;
    function ReadStartCondition(AIni: TCustomIniFile;
      const ASection, AName: string; ADefault: TRecorderStartCondition): TRecorderStartCondition;
    function ReadStopCondition(AIni: TCustomIniFile;
      const ASection, AName: string; ADefault: TRecorderStopCondition): TRecorderStopCondition;
    function ReadSignalEdge(AIni: TCustomIniFile;
      const ASection, AName: string; ADefault: TRecorderSignalEdge): TRecorderSignalEdge;
  public
    { Создает настройки с ручным стартом и ручной остановкой. }
    constructor Create;

    { Возвращает настройки к безопасному состоянию по умолчанию:
      ручной старт, ручная остановка, пустые имена каналов, нулевые уровни и
      задержки. }
    procedure ResetDefaults;

    { Проверяет полноту настроек старта и остановки.
      AMessage - текст первой найденной ошибки. Если ошибок нет, возвращается
        пустая строка. }
    function Validate(out AMessage: string): Boolean;

    { То же, что Validate, но при ошибке выбрасывает
      ERecorderRunControlSettingsError. }
    procedure RequireValid;

    { Сохраняет настройки в INI-файл.
      AFileName - полный путь к файлу конфигурации. Каталог должен существовать.
      Метод сначала проверяет настройки через RequireValid, чтобы не сохранить
      неполную конфигурацию. }
    procedure SaveToFile(const AFileName: string);

    { Загружает настройки из INI-файла.
      AFileName - полный путь к файлу конфигурации. Отсутствующие поля получают
      значения по умолчанию. После чтения выполняется RequireValid. }
    procedure LoadFromFile(const AFileName: string);

    { Возвращает True, если старт должен перейти в Armed-состояние. }
    function StartNeedsArming: Boolean;

    { Возвращает True, если остановка должна произойти автоматически. }
    function StopIsAutomatic: Boolean;

    { Текстовые имена для логов, тестов и будущего UI. }
    class function SignalEdgeToString(AEdge: TRecorderSignalEdge): string; static;
    class function StringToSignalEdge(const AValue: string;
      ADefault: TRecorderSignalEdge): TRecorderSignalEdge; static;
    class function StopConditionToString(ACondition: TRecorderStopCondition): string; static;
    class function StringToStopCondition(const AValue: string;
      ADefault: TRecorderStopCondition): TRecorderStopCondition; static;
    class function StringToStartCondition(const AValue: string;
      ADefault: TRecorderStartCondition): TRecorderStartCondition; static;
    class function WinposButtonActionToString(
      AAction: TRecorderWinposButtonAction): string; static;
    class function StringToWinposButtonAction(const AValue: string;
      ADefault: TRecorderWinposButtonAction): TRecorderWinposButtonAction; static;

    property StartCondition: TRecorderStartCondition read fStartCondition write fStartCondition;
    property StartChannelName: string read fStartChannelName write fStartChannelName;
    property StartLevel: Double read fStartLevel write fStartLevel;
    property StartEdge: TRecorderSignalEdge read fStartEdge write fStartEdge;
    property StartDelayMs: Cardinal read fStartDelayMs write fStartDelayMs;

    property StopCondition: TRecorderStopCondition read fStopCondition write fStopCondition;
    property StopChannelName: string read fStopChannelName write fStopChannelName;
    property StopLevel: Double read fStopLevel write fStopLevel;
    property StopEdge: TRecorderSignalEdge read fStopEdge write fStopEdge;
    property StopDelayMs: Cardinal read fStopDelayMs write fStopDelayMs;

    property ScreenUpdateMs: Cardinal read fScreenUpdateMs write fScreenUpdateMs;
    property DisplayBufferMs: Cardinal read fDisplayBufferMs write fDisplayBufferMs;
    property DataUpdateMs: Cardinal read fDataUpdateMs write fDataUpdateMs;
    property RecordRootDir: string read fRecordRootDir write fRecordRootDir;
    property RecordShareName: string read fRecordShareName write fRecordShareName;
    property MeraFilesPath: string read fMeraFilesPath write fMeraFilesPath;
    property WinposButtonAction: TRecorderWinposButtonAction
      read fWinposButtonAction write fWinposButtonAction;
    property WinposProgram: string read fWinposProgram write fWinposProgram;
    property SignalStudioProgram: string read fSignalStudioProgram write fSignalStudioProgram;
  end;

implementation

uses uRecorderMachineStorage;

{ TRecorderRunControlSettings }

constructor TRecorderRunControlSettings.Create;
begin
  inherited Create;
  ResetDefaults;
end;

procedure TRecorderRunControlSettings.ResetDefaults;
begin
  fStartCondition := rscManual;
  fStartChannelName := '';
  fStartLevel := 0.0;
  fStartEdge := rseRising;
  fStartDelayMs := 0;

  fStopCondition := rstopManual;
  fStopChannelName := '';
  fStopLevel := 0.0;
  fStopEdge := rseRising;
  fStopDelayMs := 0;

  fScreenUpdateMs := 500;
  fDisplayBufferMs := 1000;
  fDataUpdateMs := 300;
  fRecordRootDir := 'C:\USML\';
  fRecordShareName := 'USML';
  fMeraFilesPath := RecorderMeraFilesPath;
  fWinposButtonAction := rwbaOpenDirectory;
  fWinposProgram := '';
  fSignalStudioProgram := '';
end;

function TRecorderRunControlSettings.ValidateStart(out AMessage: string): Boolean;
begin
  Result := False;
  AMessage := '';

  case fStartCondition of
    rscManual,
    rscExternalTrigger:
      Result := True;

    rscSignalLevel:
      begin
        if Trim(fStartChannelName) = '' then
        begin
          AMessage := 'Start signal level condition requires StartChannelName';
          Exit;
        end;
        Result := True;
      end;

    rscTime:
      begin
        if fStartDelayMs = 0 then
        begin
          AMessage := 'Start time condition requires StartDelayMs > 0';
          Exit;
        end;
        Result := True;
      end;
  else
    AMessage := 'Unknown start condition';
  end;
end;

function TRecorderRunControlSettings.ValidateStop(out AMessage: string): Boolean;
begin
  Result := False;
  AMessage := '';

  case fStopCondition of
    rstopManual:
      Result := True;

    rstopSignalLevel:
      begin
        if Trim(fStopChannelName) = '' then
        begin
          AMessage := 'Stop signal level condition requires StopChannelName';
          Exit;
        end;
        Result := True;
      end;

    rstopDuration:
      begin
        if fStopDelayMs = 0 then
        begin
          AMessage := 'Stop duration condition requires StopDelayMs > 0';
          Exit;
        end;
        Result := True;
      end;
  else
    AMessage := 'Unknown stop condition';
  end;
end;

function TRecorderRunControlSettings.Validate(out AMessage: string): Boolean;
begin
  Result := ValidateStart(AMessage);
  if not Result then
    Exit;

  Result := ValidateStop(AMessage);
  if not Result then
    Exit;

  Result := ValidateTiming(AMessage);
end;

function TRecorderRunControlSettings.ValidateTiming(out AMessage: string): Boolean;
begin
  Result := False;
  AMessage := '';

  if fScreenUpdateMs = 0 then
  begin
    AMessage := 'ScreenUpdateMs must be positive';
    Exit;
  end;

  if fDisplayBufferMs = 0 then
  begin
    AMessage := 'DisplayBufferMs must be positive';
    Exit;
  end;

  if fDataUpdateMs = 0 then
  begin
    AMessage := 'DataUpdateMs must be positive';
    Exit;
  end;

  Result := True;
end;

function TRecorderRunControlSettings.ReadStartCondition(AIni: TCustomIniFile;
  const ASection, AName: string; ADefault: TRecorderStartCondition): TRecorderStartCondition;
begin
  Result := StringToStartCondition(
    AIni.ReadString(ASection, AName, TRecorderStateMachine.StartConditionToString(ADefault)),
    ADefault);
end;

function TRecorderRunControlSettings.ReadStopCondition(AIni: TCustomIniFile;
  const ASection, AName: string; ADefault: TRecorderStopCondition): TRecorderStopCondition;
begin
  Result := StringToStopCondition(
    AIni.ReadString(ASection, AName, StopConditionToString(ADefault)),
    ADefault);
end;

function TRecorderRunControlSettings.ReadSignalEdge(AIni: TCustomIniFile;
  const ASection, AName: string; ADefault: TRecorderSignalEdge): TRecorderSignalEdge;
begin
  Result := StringToSignalEdge(
    AIni.ReadString(ASection, AName, SignalEdgeToString(ADefault)),
    ADefault);
end;

procedure TRecorderRunControlSettings.RequireValid;
var
  lMessage: string;
begin
  if not Validate(lMessage) then
    raise ERecorderRunControlSettingsError.Create(lMessage);
end;

procedure TRecorderRunControlSettings.SaveToFile(const AFileName: string);
var
  lIni: TIniFile;
begin
  RequireValid;
  ForceDirectories(ExtractFileDir(AFileName));

  lIni := TIniFile.Create(AFileName);
  try
    lIni.WriteString('Start', 'Condition',
      TRecorderStateMachine.StartConditionToString(fStartCondition));
    lIni.WriteString('Start', 'ChannelName', fStartChannelName);
    lIni.WriteFloat('Start', 'Level', fStartLevel);
    lIni.WriteString('Start', 'Edge', SignalEdgeToString(fStartEdge));
    lIni.WriteInteger('Start', 'DelayMs', fStartDelayMs);

    lIni.WriteString('Stop', 'Condition', StopConditionToString(fStopCondition));
    lIni.WriteString('Stop', 'ChannelName', fStopChannelName);
    lIni.WriteFloat('Stop', 'Level', fStopLevel);
    lIni.WriteString('Stop', 'Edge', SignalEdgeToString(fStopEdge));
    lIni.WriteInteger('Stop', 'DelayMs', fStopDelayMs);

    lIni.WriteInteger('Display', 'ScreenUpdateMs', fScreenUpdateMs);
    lIni.WriteInteger('Display', 'DisplayBufferMs', fDisplayBufferMs);
    lIni.WriteInteger('Display', 'DataUpdateMs', fDataUpdateMs);
    lIni.WriteString('Record', 'RootDir', fRecordRootDir);
    lIni.WriteString('Record', 'ShareName', fRecordShareName);
    if RecorderMachineStorageInitialized then
      lIni.DeleteKey('Mera', 'FilesPath')
    else
    begin
      { Standalone tools that have not selected an active project retain the
        legacy serialization contract. RecorderLnx initializes machine
        storage before saving its selected project. }
      lIni.WriteString('Mera', 'FilesPath', fMeraFilesPath);
    end;
    lIni.WriteString('Winpos', 'ButtonAction',
      WinposButtonActionToString(fWinposButtonAction));
    lIni.WriteString('Winpos', 'WinposProgram', fWinposProgram);
    lIni.WriteString('Winpos', 'SignalStudioProgram', fSignalStudioProgram);
  finally
    lIni.Free;
  end;
end;

procedure TRecorderRunControlSettings.LoadFromFile(const AFileName: string);
var
  lIni: TIniFile;
begin
  ResetDefaults;

  lIni := TIniFile.Create(AFileName);
  try
    fStartCondition := ReadStartCondition(lIni, 'Start', 'Condition', fStartCondition);
    fStartChannelName := lIni.ReadString('Start', 'ChannelName', fStartChannelName);
    fStartLevel := lIni.ReadFloat('Start', 'Level', fStartLevel);
    fStartEdge := ReadSignalEdge(lIni, 'Start', 'Edge', fStartEdge);
    fStartDelayMs := lIni.ReadInteger('Start', 'DelayMs', fStartDelayMs);

    fStopCondition := ReadStopCondition(lIni, 'Stop', 'Condition', fStopCondition);
    fStopChannelName := lIni.ReadString('Stop', 'ChannelName', fStopChannelName);
    fStopLevel := lIni.ReadFloat('Stop', 'Level', fStopLevel);
    fStopEdge := ReadSignalEdge(lIni, 'Stop', 'Edge', fStopEdge);
    fStopDelayMs := lIni.ReadInteger('Stop', 'DelayMs', fStopDelayMs);

    fScreenUpdateMs := lIni.ReadInteger('Display', 'ScreenUpdateMs',
      fScreenUpdateMs);
    fDisplayBufferMs := lIni.ReadInteger('Display', 'DisplayBufferMs',
      fDisplayBufferMs);
    fDataUpdateMs := lIni.ReadInteger('Display', 'DataUpdateMs',
      fDataUpdateMs);
    fRecordRootDir := lIni.ReadString('Record', 'RootDir', fRecordRootDir);
    fRecordShareName := lIni.ReadString('Record', 'ShareName', fRecordShareName);
    if RecorderMachineStorageInitialized then
      fMeraFilesPath := RecorderMachineMeraPath
    else
      fMeraFilesPath := lIni.ReadString('Mera', 'FilesPath', fMeraFilesPath);
    fWinposButtonAction := StringToWinposButtonAction(
      lIni.ReadString('Winpos', 'ButtonAction', ''), fWinposButtonAction);
    fWinposProgram := lIni.ReadString('Winpos', 'WinposProgram', fWinposProgram);
    fSignalStudioProgram := lIni.ReadString('Winpos', 'SignalStudioProgram', fSignalStudioProgram);
    SetRecorderMeraFilesPath(fMeraFilesPath);
    fMeraFilesPath := RecorderMeraFilesPath;
  finally
    lIni.Free;
  end;

  RequireValid;
end;

class function TRecorderRunControlSettings.WinposButtonActionToString(
  AAction: TRecorderWinposButtonAction): string;
begin
  case AAction of
    rwbaRunWinpos: Result := 'RunWinpos';
    rwbaRunSignalStudio: Result := 'RunSignalStudio';
  else
    Result := 'OpenDirectory';
  end;
end;

class function TRecorderRunControlSettings.StringToWinposButtonAction(
  const AValue: string; ADefault: TRecorderWinposButtonAction):
  TRecorderWinposButtonAction;
begin
  if SameText(Trim(AValue), 'OpenDirectory') then
    Result := rwbaOpenDirectory
  else if SameText(Trim(AValue), 'RunWinpos') then
    Result := rwbaRunWinpos
  else if SameText(Trim(AValue), 'RunSignalStudio') then
    Result := rwbaRunSignalStudio
  else
    Result := ADefault;
end;

function TRecorderRunControlSettings.StartNeedsArming: Boolean;
begin
  Result := fStartCondition <> rscManual;
end;

function TRecorderRunControlSettings.StopIsAutomatic: Boolean;
begin
  Result := fStopCondition <> rstopManual;
end;

class function TRecorderRunControlSettings.SignalEdgeToString(
  AEdge: TRecorderSignalEdge): string;
begin
  case AEdge of
    rseRising:
      Result := 'Rising';
    rseFalling:
      Result := 'Falling';
  else
    Result := 'Unknown';
  end;
end;

class function TRecorderRunControlSettings.StringToSignalEdge(const AValue: string;
  ADefault: TRecorderSignalEdge): TRecorderSignalEdge;
begin
  if SameText(AValue, 'Rising') then
    Result := rseRising
  else if SameText(AValue, 'Falling') then
    Result := rseFalling
  else
    Result := ADefault;
end;

class function TRecorderRunControlSettings.StopConditionToString(
  ACondition: TRecorderStopCondition): string;
begin
  case ACondition of
    rstopManual:
      Result := 'Manual';
    rstopSignalLevel:
      Result := 'SignalLevel';
    rstopDuration:
      Result := 'Duration';
  else
    Result := 'Unknown';
  end;
end;

class function TRecorderRunControlSettings.StringToStopCondition(const AValue: string;
  ADefault: TRecorderStopCondition): TRecorderStopCondition;
begin
  if SameText(AValue, 'Manual') then
    Result := rstopManual
  else if SameText(AValue, 'SignalLevel') then
    Result := rstopSignalLevel
  else if SameText(AValue, 'Duration') then
    Result := rstopDuration
  else
    Result := ADefault;
end;

class function TRecorderRunControlSettings.StringToStartCondition(const AValue: string;
  ADefault: TRecorderStartCondition): TRecorderStartCondition;
begin
  if SameText(AValue, 'Manual') then
    Result := rscManual
  else if SameText(AValue, 'SignalLevel') then
    Result := rscSignalLevel
  else if SameText(AValue, 'ExternalTrigger') then
    Result := rscExternalTrigger
  else if SameText(AValue, 'Time') then
    Result := rscTime
  else
    Result := ADefault;
end;

end.
