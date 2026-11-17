unit uRecorderTags;

{
  Модуль uRecorderTags

  Назначение:
    Минимальная модель тегов RecorderLnx: метаданные канала, кольцевой буфер
    сигнала и реестр тегов с публикацией событий обновления.

  Место в архитектуре:
    Core/domain. Модуль не зависит от LCL и не обращается к устройствам напрямую.
    Источники данных публикуют значения, UI и запись читают снимки тегов.
    Явная смена единиц: SetUnits -> GetSource -> интерфейс самого источника.
    Registry владеет тегами/ГХ и при создании передаёт привязку источника;
    в запросе GetSource реестр не участвует. Привязка снимается менеджером до
    уничтожения источников. Внутреннее присваивание UnitName не вызывает SetUnits.
    Поиск источника относится к настройке; рабочий расчёт использует подготовленные
    ссылки и коэффициенты без вызовов GetSource и поиска по SourceId на отсчёте.
    Единицы источника читаются через общий IRecorderDataSource; отдельные
    интерфейсы для смены единиц или её проверки не добавлять. Последняя
    включённая канальная ГХ задаёт единицы результата. Несовместимость единиц
    ступеней создаёт предупреждение тега, но не отменяет математические ГХ
    и не является аппаратной ошибкой. Совместимые единицы пересчитываются.
}

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Math, Contnrs,
  uRecorderCoreServices, uRecorderSpectrumEngine, uRecorderFrequencyBands,
  uRecorderTimeSystem, uRecorderUnitManager, uRecorderBlockClock;

type
  { Идентификатор тега }
  TRecorderTagId = Int64;
  { Динамический массив вещественных чисел }
  TRecorderDoubleArray = array of Double;

  { TRecorderTagEstimateKind
    Типы расчетных оценок тега. }
  TRecorderTagEstimateKind = (
    tekMean,                       { Среднее арифметическое (МO) }
    tekRmsValue,                   { Среднеквадратичное значение (RMS) }
    tekRmsDeviation,               { Среднеквадратичное отклонение (СКО / RMSD) }
    tekPeak,                       { Пиковое значение (Амплитуда) }
    tekPeakToPeak,                 { Размах (P2P / Пик-пик) }
    tekMinimum,                    { Минимальное значение }
    tekMaximum,                    { Максимальное значение }
    tekPeakToPeakByRmsDeviation,   { Размах по СКО (2.828 * RMSD) }
    tekLastValue                   { Последнее значение }
  );

  { TRecorderTagEstimate
    Результат расчета оценки сигнала тега. }
  TRecorderTagEstimate = record
    Kind: TRecorderTagEstimateKind; { Тип оценки }
    Valid: Boolean;                 { Флаг валидности расчета }
    Count: Integer;                 { Количество точек, участвовавших в расчете }
    StartTimeSec: Double;           { Время начала интервала расчета }
    EndTimeSec: Double;             { Время окончания интервала расчета }
    Value: Double;                  { Рассчитанное значение }
  end;

  { TRecorderTagEstimateSettings
    Настройки вычисления оценок для тега.
    
    EnabledKinds     - массив флагов включенных видов оценок.
    DefaultKind      - тип оценки по умолчанию для отображения.
    PortionLength    - размер порции (в отсчетах) для вычисления.
    SmoothingEnabled - флаг сглаживания y'=kx+(1-k)y.
    SmoothingK       - коэффициент сглаживания k.
    ScadaEnabled     - флаг передачи тега в SCADA. }
  TRecorderTagEstimateSettings = record
    EnabledKinds: array[TRecorderTagEstimateKind] of Boolean;
    DefaultKind: TRecorderTagEstimateKind;
    PortionLength: Integer;
    SmoothingEnabled: Boolean;
    SmoothingK: Double;
    ScadaEnabled: Boolean;
  end;

  { TRecorderTagSetpointKind
    Категории порогов (уставок) }
  TRecorderTagSetpointKind = (
    tskHighAlarm,     { Верхний аварийный }
    tskHighWarning,   { Верхний предупредительный }
    tskLowWarning,    { Нижний предупредительный }
    tskLowAlarm       { Нижний аварийный }
  );

  { TRecorderTagSetpoint
    Настройки порога (уставки) для тега. }
  TRecorderTagSetpoint = record
    Enabled: Boolean;             { Флаг включения порога }
    Threshold: Double;            { Значение порога }
    AlarmInfoText: string;        { Пользовательский текст события срабатывания }
    Color: LongInt;               { Цвет отображения порога в UI }
    OutputEnabled: Boolean;       { Флаг вывода (реле/цифровой выход) }
    HysteresisPercent: Double;    { Гистерезис в процентах }
  end;

  { TRecorderSignalSnapshot
    Снимок сигнального буфера.
    
    Count  - число валидных точек.
    Times  - времена точек в секундах.
    Values - значения точек. Индексы совпадают с Times. }
  TRecorderSignalSnapshot = record
    Count: Integer;
    Times: TRecorderDoubleArray;
    Values: TRecorderDoubleArray;
  end;

  { Исключение при ошибках работы с тегами }
  ERecorderTagError = class(Exception);

  { TRecorderSignalBuffer
    Потокобезопасный кольцевой буфер значений одного тега. Буфер выделяет память
    при создании и дальше переиспользует ее при добавлении sample-ов. Снимок
    копирует данные в динамические массивы вызывающего кода. }
  TRecorderSignalBuffer = class
  private
    fCapacity: Integer;                       { Максимальная емкость буфера }
    fCount: Integer;                          { Текущее количество точек в буфере }
    fLock: TRTLCriticalSection;               { Критическая секция защиты буфера }
    fStart: Integer;                          { Индекс начала кольцевого буфера }
    fLastBlockCount: Integer;                 { Размер последнего добавленного блока }
    fLastBlockTimes: TRecorderDoubleArray;    { Времена последнего блока }
    fLastBlockValues: TRecorderDoubleArray;   { Значения последнего блока }
    fBlockSampleCapacity: Integer;
    fBlockBaseSample: QWord;                 { Первый отсчёт текущей серии логических блоков }
    fBlockBaseSequence: QWord;               { Номер первого блока текущей серии }
    fTotalSamples: QWord;                     { Монотонный номер следующего отсчёта для независимых потребителей }
    fTotalBlocks: QWord;                      { Монотонный номер следующего принятого блока }
    fPendingBlockStart: QWord;                { Начало собираемой логической порции }
    fPendingBlockCount: Integer;              { Уже набрано отсчётов в логическую порцию }
    fRevision: QWord;                         { Версия содержимого для UI }
    fTimes: array of Double;                  { Массив времен }
    fValues: array of Double;                 { Массив значений }
    function GetCount: Integer;
    function GetRevision: QWord;
    function GetLatestTime: Double;
    function GetLatestValue: Double;
    procedure CopyRangeLocked(AFromTimeSec: Double; AIncludePrevious: Boolean;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
      AToTimeSec: Double = MaxDouble);
    procedure AccumulateLogicalBlocks(AStartSample: QWord; ACount: Integer);
  public
    { ACapacity - максимальное число точек в кольцевом буфере. }
    constructor Create(ACapacity: Integer);
    { Деструктор корректно удаляет критическую секцию }
    destructor Destroy; override;

    { Очищает буфер без освобождения выделенных массивов. }
    procedure Clear;

    { Добавляет одну точку в буфер.
      ATimeSec - время точки в секундах.
      AValue   - значение точки. }
    procedure AddSample(ATimeSec, AValue: Double);
    { Добавляет массив точек в буфер. }
    procedure AddSamples(const ATimes, AValues: array of Double; ACount: Integer);
    { Выделяет кольцо порций до запуска сбора. В RunTime память не меняется. }
    procedure ConfigureBlockRing(ABlockSamples, ABlockCount: Integer);
    { Меняет емкость буфера, сохраняя последние доступные точки. }
    procedure SetCapacity(ACapacity: Integer);
    { Возвращает снимок от старой точки к новой. }
    function Snapshot: TRecorderSignalSnapshot;
    procedure SnapshotRangeInto(AFromTimeSec: Double; AIncludePrevious: Boolean;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer);
    procedure CopyRangeInto(AFromTimeSec, AToTimeSec: Double;
      AIncludePrevious: Boolean; var ATimes, AValues: TRecorderDoubleArray;
      out ACount: Integer; out ARevision: QWord; out ALatestTime: Double);
    procedure ReadSignalInfo(out ARevision, ABlockCounter: QWord;
      out ACount: Integer; out ALatestTime: Double);
    procedure CopyLatestInto(AWindowSeconds: Double;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
      out ADisplayStart: Double); overload;
    procedure CopyLatestInto(AWindowSeconds: Double;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
      out ADisplayStart: Double; out ARevision: QWord); overload;
    { Возвращает только ещё не прочитанные потребителем отсчёты и передвигает его курсор.
      Если потребитель отстал больше ёмкости кольца, возвращается вся доступная история. }
    function SnapshotSince(var ACursor: QWord): TRecorderSignalSnapshot;
    { Копирует непрочитанные отсчёты в переиспользуемые массивы потребителя. }
    procedure SnapshotSinceInto(var ACursor: QWord;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer);
    { Текущая позиция записи. Используется для инициализации нового потребителя без старой истории. }
    function CurrentCursor: QWord;
    { Возвращает следующий целый непрочитанный блок. В уведомления массивы не копируются. }
    function SnapshotNextBlock(var ABlockCursor: QWord;
      out ASnapshot: TRecorderSignalSnapshot): Boolean;
    { Копирует следующий логический блок в принадлежащие вызывающему массивы.
      Массивы растут только при нехватке емкости и затем переиспользуются. }
    function SnapshotNextBlockInto(var ABlockCursor: QWord;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer): Boolean;
    function CurrentBlockSampleCapacity: Integer;
    function CurrentBlockCursor: QWord;
    { Возвращает снимок последнего добавленного блока точек. }
    function LastBlockSnapshot: TRecorderSignalSnapshot;
    property Capacity: Integer read fCapacity;
    property Count: Integer read GetCount;
    property Revision: QWord read GetRevision;
    property LatestTime: Double read GetLatestTime;
    property LatestValue: Double read GetLatestValue;
  end;

  { TRecorderTag
    Доменная модель одного измерительного/служебного тега. Тег хранит метаданные
    и собственный буфер сигнала; запись значений идет через AddSample. }
  TRecorderCalibration = class;
  TRecorderTagRegistry = class;
  TRecorderTagSourceResolver = function(const ASourceId: string): IInterface of object;

  { Shared presentation order. Runtime storage and tag identities never move. }
  TRecorderTagSortField = (rtsNone, rtsName, rtsAddress, rtsModuleType,
    rtsFrequency, rtsUnit, rtsCalibration, rtsGroup, rtsDescription, rtsId);

  TRecorderTag = class
  private type
    TUnitRequest = record
      UnitName: string;
      Source: IInterface;
      ExternalDisplay: Boolean;
      Raw: Boolean;
    end;
  private
    fSourceResolver: TRecorderTagSourceResolver;
    fRawLock: TRTLCriticalSection;
    fRawValue: Double;
    fRawTimeSec: Double;
    fRawPending: Boolean;
    fRawValid: Boolean;
    fSourceInputIsRaw: Boolean;
    fRegistry: TRecorderTagRegistry;
    fBlockTimeDomain: TRecorderBlockTimeDomain;
    fAddress: string;                                          { Адрес тега (например, в модуле) }
    fDescription: string;                                      { Описание тега }
    fGroupPath: string;                                        { Пользовательский путь группы в дереве тегов }
    fAutoRange: Boolean;                                       { Автоматический диапазон шкалы }
    fAutoUnit: Boolean;                                        { Автоматические единицы измерения }
    fCalibrationNames: TStringList;                          { Цепочка имен канальных ГХ }
    fId: TRecorderTagId;                                       { Уникальный ID тега }
    fIsVirtual: Boolean;                                      { Тег создан программным, а не аппаратным источником }
    fExternalWriteAllowed: Boolean;                           { Значение разрешено задавать из UI/внешнего клиента }
    fExternalWriteLock: TRTLCriticalSection;
    fExternalWriteRevision: QWord;
    fExternalWriteValues: array[0..15] of Double;
    fEstimateSettings: TRecorderTagEstimateSettings;           { Настройки расчета оценок }
    fEstimateCache: array[TRecorderTagEstimateKind] of TRecorderTagEstimate;
    fEstimateLock: TRTLCriticalSection;                        { Кэш оценок читается UI-потоком }
    fEstimatePortionCount: Integer;
    fEstimatePortionStartTime: Double;
    fEstimatePortionEndTime: Double;
    fEstimatePortionLastValue: Double;
    fEstimatePortionMin: Double;
    fEstimatePortionMax: Double;
    fEstimatePortionSum: Extended;
    fEstimatePortionSquareSum: Extended;
    fModuleType: string;                                       { Тип модуля/устройства }
    fName: string;                                             { Уникальное имя тега }
    fPollFrequencyHz: Double;                                  { Частота опроса в Гц }
    fSensorCalibrationName: string;                            { Канальная датчиковая градуировка }
    fAmplifierCalibrationName: string;                         { Канальная усилительная градуировка }
    fRangeMax: Double;                                         { Максимум шкалы }
    fRangeMin: Double;                                         { Минимум шкалы }
    fSignalBuffer: TRecorderSignalBuffer;                      { Буфер сигнала }
    fRecordingSignalBuffer: TRecorderSignalBuffer;
    fRecordingPollFrequencyHz: Double;
    fSourceId: string;                                         { Идентификатор источника }
    fSetpointHysteresisEnabled: Boolean;                       { Разрешить гистерезис уставки }
    fSetpointSoundUntilEnd: Boolean;                           { Звук до сброса предупреждения }
    fSetpointStatusChannelEnabled: Boolean;                    { Формировать канал состояния }
    fSetpointStatusChannelName: string;                        { Имя формируемого канала состояния }
    fSetpointRangeControlEnabled: Boolean;                     { Контроль допустимого диапазона }
    fSetpointRangeAlarmInfoText: string;                       { Текст события выхода за диапазон }
    fSetpoints: array[TRecorderTagSetpointKind] of TRecorderTagSetpoint; { Уставки тега }
    fSourceValueMode: string;                                  { Режим значения, заданный источником }
    fHardwareCalibrationEnabled: Boolean;                      { Включена аппаратная ГХ с устройства }
    fHardwareCalibrationName: string;                          { Имя аппаратной ГХ в реестре калибровок }
    fChannelCalibrationEnabled: Boolean;                         { Включена канальная ГХ (термопарная/SDB) }
    fCalibrationScaleBuilt: Boolean;
    fCalibrationScaleLinear: Boolean;
    fHardwareScale: Double;
    fResultScale: Double;

    fTextValue: string;                                        { Текстовое представление последнего значения }
    fUnitName: string;                                         { Единица измерения }
    fSourceUnitName: string;                                   { Единица исходного значения до ГХ }
    fSourceHardwareOutputUnitName: string;
    fSourceSteps: array of record
      Calibration: TRecorderCalibration;
      InputScale: Double;
      PreparedNumeric: Boolean;
      PreparedScale, PreparedOffset, PreparedQuadratic: Double;
    end;
    fSourceStepCount: Integer;
    fSourceFinalScale: Double;
    fSourceTransformError: string;
    fPreparedHardwareCalibration: TRecorderCalibration;
    fPreparedHardwareInputScale: Double;
    fCalibrationWarning: string;
    procedure FinishRawPublication(ATimeSec: Double);
    function PrepareUnitRequest(const AValue: string): TUnitRequest;
    procedure SetSourceId(const AValue: string);
    procedure SetAddress(const AValue: string);
    function GetBlockCounter: QWord;
    function GetRecordingSignalBuffer: TRecorderSignalBuffer;
    function GetRecordingPollFrequencyHz: Double;
    function GetSignalRevision: QWord;
    function GetIsVector: Boolean;
    function GetSetpoint(AKind: TRecorderTagSetpointKind): TRecorderTagSetpoint;
    procedure UpdateEstimateCache(const ATimes, AValues: array of Double;
      ACount: Integer);
    procedure ClearEstimateCache;
    procedure SetSetpoint(AKind: TRecorderTagSetpointKind;
      const AValue: TRecorderTagSetpoint);
    procedure SetUnitName(const AValue: string);
    procedure SetSourceUnitName(const AValue: string);
    procedure SetSourceHardwareOutputUnitName(const AValue: string);
    procedure SetAutoUnit(AValue: Boolean);
    procedure SetHardwareCalibrationEnabled(AValue: Boolean);
    procedure SetHardwareCalibrationName(const AValue: string);
    procedure SetChannelCalibrationEnabled(AValue: Boolean);
    procedure SetEstimateSettings(const AValue: TRecorderTagEstimateSettings);
  public
    { Создает тег.
      AId       - стабильный числовой id в пределах registry.
      AName     - уникальное имя тега.
      ACapacity - размер кольцевого буфера значений. }
    constructor Create(AId: TRecorderTagId; const AName: string;
      ACapacity: Integer = 4096; AIsVirtual: Boolean = False);
    { Деструктор уничтожает внутренний буфер сигнала }
    destructor Destroy; override;

    { Explicit cold configuration command. Changes datasource mode through its
      standard interface; internal UnitName assignments never call it. }
    procedure SetUnits(const AValue: string);
    { Non-mutating preflight for an atomic batch of explicit unit commands. }
    { Cold binding supplied by the source manager. GetSource resolves the
      current SourceId; no registry query and no retained obsolete source. }
    procedure BindSourceResolver(AResolver: TRecorderTagSourceResolver);
    function GetSource: IInterface;
    function GetLastScale: TRecorderCalibration;
    function GetUnits: string;
    procedure AddCalibrationWarning(const AText: string);
    procedure ClearCalibrationWarning;
    property CalibrationWarning: string read fCalibrationWarning;
    property OwnerRegistry: TRecorderTagRegistry read fRegistry;
    procedure ValidateUnits(const AValue: string);
    { Source publishes the original last input sample before any balance/GX.
      It becomes visible only with the corresponding physical publication. }
    procedure StageRawValue(ATimeSec, AValue: Double);
    procedure ClearRawValue;
    function TryGetRawValue(out AValue: Double): Boolean;

    { Добавляет числовое значение в буфер тега. }
    procedure AddSample(ATimeSec, AValue: Double);
    { Добавляет блок значений в буфер тега. }
    procedure AddSamples(const ATimes, AValues: array of Double; ACount: Integer);
    { Расширяет кольцевой буфер тега без потери последних точек. }
    procedure EnsureBufferCapacity(ACapacity: Integer);
    { Configuration-thread opt-in. Live provisional samples remain separate
      from the persistent recording cursor; existing tags keep the same ring. }
    procedure EnsureRecordingBuffer(ACapacity, ABlockSamples: Integer);
    procedure ConfigureBlockBuffer(ABlockSamples, ABlockCount: Integer);
    { Очищает историю сигнала после смены режима/ГХ канала. }
    procedure ClearSignalHistory;
    procedure InvalidateCalibrationScale;
    { Сохраняет последнюю внешнюю команду отдельно от входящих данных
      источника. Один consumer считывает её по монотонной ревизии. }
    procedure QueueExternalWrite(AValue: Double);
    function ReadExternalWrite(var ARevision: QWord;
      out AValue: Double): Boolean;
    function ExternalWriteCursor: QWord;

    { Возвращает снимок сигнала тега. }
    function Snapshot: TRecorderSignalSnapshot;
    procedure SnapshotRangeInto(AFromTimeSec: Double; AIncludePrevious: Boolean;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer);
    procedure CopyRangeInto(AFromTimeSec, AToTimeSec: Double;
      AIncludePrevious: Boolean; var ATimes, AValues: TRecorderDoubleArray;
      out ACount: Integer; out ARevision: QWord; out ALatestTime: Double);
    procedure ReadSignalInfo(out ARevision, ABlockCounter: QWord;
      out ACount: Integer; out ALatestTime: Double);
    procedure CopyLatestInto(AWindowSeconds: Double;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
      out ADisplayStart: Double); overload;
    procedure CopyLatestInto(AWindowSeconds: Double;
      var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
      out ADisplayStart: Double; out ARevision: QWord); overload;
    { Возвращает снимок последнего записанного блока тега. }
    function LastBlockSnapshot: TRecorderSignalSnapshot;
    property BlockCounter: QWord read GetBlockCounter;
    property SignalRevision: QWord read GetSignalRevision;
    { Расчитывает указанную оценку по текущим данным }
    function Estimate(AKind: TRecorderTagEstimateKind): TRecorderTagEstimate;

    property Id: TRecorderTagId read fId;
    property IsVirtual: Boolean read fIsVirtual write fIsVirtual;
    property ExternalWriteAllowed: Boolean read fExternalWriteAllowed
      write fExternalWriteAllowed;
    property IsVector: Boolean read GetIsVector;
    property Name: string read fName write fName;
    property Address: string read fAddress write SetAddress;
    property UnitName: string read fUnitName write SetUnitName;
    property SourceUnitName: string read fSourceUnitName write SetSourceUnitName;
    { Set by the source during load/configure: a nonempty value declares that
      incoming physical samples already include its complete hardware stage.
      HardwareCalibrationEnabled=False selects raw code instead. }
    property SourceHardwareOutputUnitName: string read fSourceHardwareOutputUnitName
      write SetSourceHardwareOutputUnitName;
    property Description: string read fDescription write fDescription;
    property GroupPath: string read fGroupPath write fGroupPath;
    property PollFrequencyHz: Double read fPollFrequencyHz write fPollFrequencyHz;
    property SensorCalibrationName: string read fSensorCalibrationName write fSensorCalibrationName;
    property AmplifierCalibrationName: string read fAmplifierCalibrationName write fAmplifierCalibrationName;
    property ModuleType: string read fModuleType write fModuleType;
    property RangeMin: Double read fRangeMin write fRangeMin;
    property RangeMax: Double read fRangeMax write fRangeMax;
    property AutoRange: Boolean read fAutoRange write fAutoRange;
    property AutoUnit: Boolean read fAutoUnit write SetAutoUnit;
    property CalibrationNames: TStringList read fCalibrationNames;
    property EstimateSettings: TRecorderTagEstimateSettings read fEstimateSettings
      write SetEstimateSettings;
    property Setpoints[AKind: TRecorderTagSetpointKind]: TRecorderTagSetpoint
      read GetSetpoint write SetSetpoint;
    property SetpointHysteresisEnabled: Boolean read fSetpointHysteresisEnabled
      write fSetpointHysteresisEnabled;
    property SetpointSoundUntilEnd: Boolean read fSetpointSoundUntilEnd
      write fSetpointSoundUntilEnd;
    property SetpointStatusChannelEnabled: Boolean read fSetpointStatusChannelEnabled
      write fSetpointStatusChannelEnabled;
    property SetpointStatusChannelName: string read fSetpointStatusChannelName
      write fSetpointStatusChannelName;
    property SetpointRangeControlEnabled: Boolean
      read fSetpointRangeControlEnabled write fSetpointRangeControlEnabled;
    property SetpointRangeAlarmInfoText: string
      read fSetpointRangeAlarmInfoText write fSetpointRangeAlarmInfoText;
    property SourceId: string read fSourceId write SetSourceId;
    { Set by the producer during Configure, before publication starts. }
    property BlockTimeDomain: TRecorderBlockTimeDomain
      read fBlockTimeDomain write fBlockTimeDomain;
    property SourceValueMode: string read fSourceValueMode write fSourceValueMode;
    property HardwareCalibrationEnabled: Boolean read fHardwareCalibrationEnabled
      write SetHardwareCalibrationEnabled;
    property HardwareCalibrationName: string read fHardwareCalibrationName
      write SetHardwareCalibrationName;
    property ChannelCalibrationEnabled: Boolean read fChannelCalibrationEnabled
      write SetChannelCalibrationEnabled;
    property TextValue: string read fTextValue write fTextValue;
    property SignalBuffer: TRecorderSignalBuffer read fSignalBuffer;
    property RecordingSignalBuffer: TRecorderSignalBuffer read GetRecordingSignalBuffer;
    property RecordingPollFrequencyHz: Double read GetRecordingPollFrequencyHz
      write fRecordingPollFrequencyHz;
    property CalibrationScaleBuilt: Boolean read fCalibrationScaleBuilt;
    property CalibrationScaleLinear: Boolean read fCalibrationScaleLinear;
    property ResultScale: Double read fResultScale;
  end;

  { TRecorderTagUpdateEventData
    Данные события обновления тега.
    Объект передается через TRecorderEvent.Data. Владение объектом остается у
    TRecorderTagRegistry, поэтому обработчики события не должны его освобождать. }
  TRecorderTagUpdateEventData = class
  private
    fTag: TRecorderTag;
    fTimeSec: Double;
    fValue: Double;
    fSampleCount: Integer;
    fTimes: TRecorderDoubleArray;
    fValues: TRecorderDoubleArray;
    fBlockTailNotify: Boolean;
  public
    constructor Create(ATag: TRecorderTag; ATimeSec, AValue: Double); overload;
    constructor CreateBlock(ATag: TRecorderTag; const ATimes, AValues: array of Double; ACount: Integer);
    constructor CreateBlockTailNotify(ATag: TRecorderTag; ATimeSec, AValue: Double);
    property Tag: TRecorderTag read fTag;
    property TimeSec: Double read fTimeSec;
    property Value: Double read fValue;
    property SampleCount: Integer read fSampleCount;
    property Times: TRecorderDoubleArray read fTimes;
    property Values: TRecorderDoubleArray read fValues;
    property BlockTailNotify: Boolean read fBlockTailNotify;
  end;

  { TRecorderTagRegistry
    Реестр тегов RecorderLnx. Владеет тегами, обеспечивает уникальность id/name и
    публикует rceDataUpdated при записи значения. }

  TRecorderCalibrationKind = (rckScale, rckLinear, rckPiecewiseLinear,
    rckPolynomial, rckStrain);

  TRecorderCalibrationPoint = class
  public
    X: Double;
    Y: Double;
    constructor Create(AX, AY: Double);
  end;

  TRecorderCalibration = class
  private
    fName: string;
    fDescription: string;
    fUnitIn: string;
    fUnitOut: string;
    fExtrapolation: Boolean;
    fKind: TRecorderCalibrationKind;
    fScale: Double;
    fOffset: Double;
    fK1: Double;
    fK2: Double;
    fModuleData: string;
    fSdbKey: string;
    fSourceFileName: string;
    fPoints: TList; // List of TRecorderCalibrationPoint
    function GetPoint(AIndex: Integer): TRecorderCalibrationPoint;
    function GetPointCount: Integer;
  public
    constructor Create(AKind: TRecorderCalibrationKind);
    destructor Destroy; override;
    procedure AddPoint(AX, AY: Double);
    procedure Assign(ASource: TRecorderCalibration);
    function Clone: TRecorderCalibration;
    function ConvertInputUnit(const AUnitName: string): Boolean;
    function ConvertOutputUnit(const AUnitName: string): Boolean;
    function Transform(AValue: Double): Double;
    function GetUnits: string;
    function InverseTransform(AValue: Double; out AInputValue: Double): Boolean;
    procedure ClearPoints;
    function PointAt(AIndex: Integer): TRecorderCalibrationPoint;
    property Name: string read fName write fName;
    property Description: string read fDescription write fDescription;
    property UnitIn: string read fUnitIn write fUnitIn;
    property UnitOut: string read fUnitOut write fUnitOut;
    property Extrapolation: Boolean read fExtrapolation write fExtrapolation;
    property Kind: TRecorderCalibrationKind read fKind write fKind;
    property Scale: Double read fScale write fScale;
    property Offset: Double read fOffset write fOffset;
    property K1: Double read fK1 write fK1;
    property K2: Double read fK2 write fK2;
    property ModuleData: string read fModuleData write fModuleData;
    property SdbKey: string read fSdbKey write fSdbKey;
    property SourceFileName: string read fSourceFileName write fSourceFileName;
    property PointCount: Integer read GetPointCount;
  end;

  TRecorderCalibrationList = class
  private
    fList: TList; // List of TRecorderCalibration
    function GetCount: Integer;
    function GetItem(AIndex: Integer): TRecorderCalibration;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(ACalibration: TRecorderCalibration);
    procedure AddCopy(ACalibration: TRecorderCalibration);
    procedure Delete(AIndex: Integer);
    procedure Exchange(AIndex1, AIndex2: Integer);
    procedure Clear;
    property Count: Integer read GetCount;
    property Items[AIndex: Integer]: TRecorderCalibration read GetItem; default;
  end;

  TRecorderTagBlockPublishedEvent = procedure(Sender: TObject; const ATagName: string;
    const ATimes, AValues: array of Double; ACount: Integer) of object;
  TRecorderTagSqlBlockPublishedEvent = procedure(Sender: TObject;
    ATag: TRecorderTag; ATimeSec, AValue: Double) of object;
  TRecorderTagValuePublishedEvent = procedure(Sender: TObject; ATag: TRecorderTag;
    ATimeSec, AValue: Double) of object;
  TRecorderEnsureCalibrationDataEvent = function(ATag: TRecorderTag;
    out AStartedByCalibration: Boolean; out AError: string): Boolean of object;
  TRecorderReleaseCalibrationDataEvent = procedure(ATag: TRecorderTag) of object;

  TRecorderTagRegistry = class
  private
    fTagSourceResolver: TRecorderTagSourceResolver;
    fStructureRevision: QWord;
    fActiveSourceIds: TStringList;                     { Active data source ids for detached tag indication }
    fBlockPublishedTarget: TObject;
    fOnBlockPublished: TRecorderTagBlockPublishedEvent;
    fSqlBlockPublishedTarget: TObject;
    fOnSqlBlockPublished: TRecorderTagSqlBlockPublishedEvent;
    fValuePublishedTarget: TObject;
    fOnValuePublished: TRecorderTagValuePublishedEvent;
    fAlarmValuePublishedTarget: TObject;
    fOnAlarmValuePublished: TRecorderTagValuePublishedEvent;
    fFullBlockEventsEnabled: Boolean;                   { Полные UI-снимки нужны только при записи }
    fRuntimeDataLock: TRTLCriticalSection;
    fRuntimeDataRevision: QWord;
    fInputDataRevision: QWord;
    fRuntimeLatestTime: Double;
    fExternalWriteBatchLock: TRTLCriticalSection;
    fCalibrationCaptureLock: TRTLCriticalSection;
    fCalibrationCaptureTag: TRecorderTag;
    fCalibrationCaptureValues: TRecorderDoubleArray;
    fCalibrationCaptureCount: Integer;
    fOnEnsureCalibrationData: TRecorderEnsureCalibrationDataEvent;
    fOnReleaseCalibrationData: TRecorderReleaseCalibrationDataEvent;
    fFallbackStartTickMs: QWord;
    fTimeSystem: TRecorderTimeSystem;
    fEventBus: TRecorderEventBus;                     { Ссылка на шину событий }
    fSelectedTagName: string;                         { Имя текущего выбранного тега }
    fTagGroupPaths: TStringList;                      { Пользовательские группы дерева тегов }
    fTags: TList;                                     { Список тегов (TRecorderTag) }
    fDisplaySortField: TRecorderTagSortField;
    fDisplaySortAscending: Boolean;
    fLoadedTagIdAliases: TStringList;
    fLoadedTagNameAliases: TStringList;
    fCalibrations: TRecorderCalibrationList;
    fSpectrumConfigs: TRecorderSpectrumConfigTree;
    fAlgorithmConfigs: TStringList;
    fFrequencyBands: TRecorderFrequencyBandList;
    { Opaque per-source extension objects. Core owns them but does not know
      which device or plugin supplied their concrete types. }
    fSourceSpecificConfigs: TStringList;
    fConfiguredDataSources: TObjectList;
    function GetActiveSourceCount: Integer;
    function GetActiveSourceId(AIndex: Integer): string;
    function GetSelectedTag: TRecorderTag;
    function GetTag(AIndex: Integer): TRecorderTag;
    function GetTagCount: Integer;
    function CompareDisplayTags(ATagA, ATagB: TRecorderTag): Integer;
    procedure MarkRuntimeDataUpdated(ATag: TRecorderTag; ATimeSec: Double);
    procedure MarkInputDataUpdated;
    procedure PublishValueInternal(ATag: TRecorderTag; ATimeSec,
      AValue: Double; AIsInput: Boolean);
    procedure RemoveTagReferences(ATag: TRecorderTag);
    procedure RemoveLoadedTagAliases(ATag: TRecorderTag);
    function ResolvePublishTime(ATimeSec: Double): Double;
    function CalibrationCaptureActive(ATag: TRecorderTag): Boolean;
    procedure CaptureCalibrationValue(ATag: TRecorderTag; AValue: Double);
  public
    { AEventBus - шина событий. Владение не передается, может быть nil. }
    constructor Create(AEventBus: TRecorderEventBus = nil);
    { Деструктор очищает и удаляет все зарегистрированные теги }
    destructor Destroy; override;

    { Создает тег с автоматическим id и добавляет его в registry.
      AName     - уникальное имя тега.
      ACapacity - размер кольцевого буфера тега. }
    function CreateTag(const AName: string; ACapacity: Integer = 4096;
      AIsVirtual: Boolean = False): TRecorderTag;

    { Добавляет заранее созданный тег. Registry принимает владение. }
    function AddTag(ATag: TRecorderTag): TRecorderTag;

    { Ищет тег по id. Возвращает nil, если тег не найден. }
    function FindById(AId: TRecorderTagId): TRecorderTag;

    { Ищет тег по имени без учета регистра. Возвращает nil, если тег не найден. }
    function FindByName(const AName: string): TRecorderTag;
    { Resolves saved references to a duplicate omitted during project loading.
      Aliases are runtime-only and do not own the target tag. }
    procedure RegisterLoadedTagAlias(AOldId: TRecorderTagId;
      const AOldName: string; ATarget: TRecorderTag);
    function ContainsTag(ATag: TRecorderTag): Boolean;
    { Cold UI snapshots only; sorting must not mutate the acquisition list. }
    procedure SetDisplaySort(AField: TRecorderTagSortField; AAscending: Boolean);
    procedure GetDisplayTags(ATags: TList);
    property DisplaySortField: TRecorderTagSortField read fDisplaySortField;
    property DisplaySortAscending: Boolean read fDisplaySortAscending;
    function RenameTag(ATag: TRecorderTag; const ANewName: string): Boolean;
    function FindCalibrationByName(const AName: string): TRecorderCalibration;
    function FindCalibrationBySdbKey(const AKey: string): TRecorderCalibration;
    function RemoveUnusedCalibrations: Integer;
    function CommitCalibrationEdit(ATarget, ADraft: TRecorderCalibration): Boolean;
    function AddCalibrationCopyForTag(ATag: TRecorderTag;
      APipelineIndex: Integer; ADraft: TRecorderCalibration): TRecorderCalibration;
    { Creation-time dependency injection only; source lookup belongs to Tag. }
    procedure ConfigureTagSources(AResolver: TRecorderTagSourceResolver;
      AOwner: TObject = nil);
    function FindTagHardwareCalibration(ATag: TRecorderTag): TRecorderCalibration;
    function TryGetTagAutoUnit(ATag: TRecorderTag;
      out AUnitName: string): Boolean;
    procedure SyncTagAutoUnit(ATag: TRecorderTag; AForce: Boolean = False);
    procedure RebuildScales(ATag: TRecorderTag);
    procedure RebuildSourceScales(ATag: TRecorderTag);
    procedure ValidateTagSourceOutput(ATag: TRecorderTag);
    function TransformTagSourceOutput(ATag: TRecorderTag; AValue: Double): Double;
    procedure TransformTagSourceBlock(ATag: TRecorderTag;
      var AValues: TRecorderDoubleArray; ACount: Integer);
    function FindTagThermocoupleCalibration(ATag: TRecorderTag): TRecorderCalibration;
    function TransformTagHardwareValue(ATag: TRecorderTag; AValue: Double): Double;
    function TransformTagThermocoupleValue(ATag: TRecorderTag; AValue: Double): Double;
    function InvertTagThermocoupleValue(ATag: TRecorderTag; ATemperatureC: Double;
      out AMillivolts: Double): Boolean;
    function TransformTagValue(ATag: TRecorderTag; AValue: Double): Double;
    { Начинает кратковременный захват после аппаратной ГХ и до канальной.
      Буфер выделяется здесь, до входа acquisition в горячий цикл. }
    procedure BeginCalibrationCapture(ATag: TRecorderTag;
      ADurationSec: Double = 1.0);
    { Запускает штатный источник данных через callback composition root. }
    function EnsureCalibrationData(ATag: TRecorderTag;
      out AStartedByCalibration: Boolean; out AError: string): Boolean;
    { Останавливает Preview, только если мастер сам запустил его для градуировки. }
    procedure ReleaseCalibrationData(ATag: TRecorderTag);
    { Возвращает число уже записанных отсчётов без копирования capture-буфера. }
    function CalibrationCaptureSampleCount(ATag: TRecorderTag): Integer;
    { Завершает захват и возвращает накопленные значения одним снимком. }
    function FinishCalibrationCapture(ATag: TRecorderTag;
      out ASnapshot: TRecorderSignalSnapshot): Boolean;
    procedure CancelCalibrationCapture(ATag: TRecorderTag);
    property OnEnsureCalibrationData: TRecorderEnsureCalibrationDataEvent
      read fOnEnsureCalibrationData write fOnEnsureCalibrationData;
    property OnReleaseCalibrationData: TRecorderReleaseCalibrationDataEvent
      read fOnReleaseCalibrationData write fOnReleaseCalibrationData;

    procedure RegisterActiveSource(const ASourceId: string);
    procedure UnregisterActiveSource(const ASourceId: string);
    procedure ClearActiveSources;
    procedure RefreshActiveSourcesFromTags;
    function IsSourceActive(const ASourceId: string): Boolean;

    { Публикует новое значение тега и отправляет событие rceDataUpdated. }
    procedure PublishValue(const ATagName: string; ATimeSec, AValue: Double); overload;
    procedure PublishValue(ATag: TRecorderTag; ATimeSec, AValue: Double); overload;
    procedure PublishValue(const ATagName: string; AValue: Double); overload;
    procedure PublishValue(ATag: TRecorderTag; AValue: Double); overload;
    { Публикует введённое пользователем значение и ставит его в очередь
      аппаратному источнику, если запись для тега разрешена. }
    procedure PublishExternalValue(const ATagName: string;
      AValue: Double); overload;
    procedure PublishExternalValue(ATag: TRecorderTag;
      AValue: Double); overload;
    procedure BeginExternalWriteBatch;
    procedure EndExternalWriteBatch;
    { Добавляет блок в кольцевой буфер тега без публикации события. }
    procedure AddBlockSamples(const ATagName: string; const ATimes,
      AValues: array of Double; ACount: Integer;
      AValuesAlreadyTransformed: Boolean = False);
    procedure AddBlockSamples(ATag: TRecorderTag; const ATimes,
      AValues: array of Double; ACount: Integer;
      AValuesAlreadyTransformed: Boolean = False); overload;
    { Публикует хвостовое UI-событие после AddBlockSamples. }
    procedure NotifyBlockTail(const ATagName: string; ATimeSec, AValue: Double);
    { Публикует блок значений тега и отправляет событие rceDataUpdated. }
    procedure PublishBlock(const ATagName: string; const ATimes,
      AValues: array of Double; ACount: Integer;
      AValuesAlreadyTransformed: Boolean = False);
    procedure PublishBlock(ATag: TRecorderTag; const ATimes,
      AValues: array of Double; ACount: Integer;
      AValuesAlreadyTransformed: Boolean = False); overload;
    { Возвращает сводное состояние данных без обхода и блокировки всех тегов. }
    procedure GetRuntimeDataState(out ARevision: QWord; out ALatestTime: Double);
    procedure GetInputDataRevision(out ARevision: QWord);
    { Явный получатель полного блока до публикации легковесного динамического
      UI/extension-события. Назначается менеджером алгоритмов. }
    procedure SetBlockPublishedHandler(ATarget: TObject;
      AHandler: TRecorderTagBlockPublishedEvent);
    { Независимый маршрут блоков в SQL. Ошибка или замена обработчика
      алгоритмов не должна отключать запись измерений в базу. }
    procedure SetSqlBlockPublishedHandler(ATarget: TObject;
      AHandler: TRecorderTagSqlBlockPublishedEvent);
    { Прямой обработчик скалярного обновления для менеджера алгоритмов. }
    procedure SetValuePublishedHandler(ATarget: TObject;
      AHandler: TRecorderTagValuePublishedEvent);
    { Явный штатный маршрут значения в модель тревог. }
    procedure SetAlarmValuePublishedHandler(ATarget: TObject;
      AHandler: TRecorderTagValuePublishedEvent);
    { Публикует спектр/UI-уведомления после AddBlockSamples. }
    procedure PublishBlockNotifications(const ATagName: string);
    procedure PublishBlockNotifications(ATag: TRecorderTag); overload;
    procedure PublishBlockNotifications(ATag: TRecorderTag; const ATimes,
      AValues: array of Double; ACount: Integer); overload;

    { Удаляет все теги и очищает счетчик id. }
    procedure Clear;
    procedure RemoveTag(ATag: TRecorderTag);
    procedure RemoveTagsBySourceId(const ASourceId: string);
    procedure DetachTagsBySourceId(const ASourceId: string);

    property ActiveSourceCount: Integer read GetActiveSourceCount;
    property ActiveSourceIds[AIndex: Integer]: string read GetActiveSourceId;
    property EventBus: TRecorderEventBus read fEventBus write fEventBus;
    property FullBlockEventsEnabled: Boolean read fFullBlockEventsEnabled
      write fFullBlockEventsEnabled;
    { Не владеющая ссылка на общую систему времени Recorder. }
    property TimeSystem: TRecorderTimeSystem read fTimeSystem write fTimeSystem;
    property SelectedTag: TRecorderTag read GetSelectedTag;
    property SelectedTagName: string read fSelectedTagName write fSelectedTagName;
    property TagGroupPaths: TStringList read fTagGroupPaths;
    property TagCount: Integer read GetTagCount;
    property StructureRevision: QWord read fStructureRevision;
    property Calibrations: TRecorderCalibrationList read fCalibrations;
    property SpectrumConfigs: TRecorderSpectrumConfigTree read fSpectrumConfigs;
    { Serialized configurations of non-spectrum runtime algorithms. Spectrum
      keeps its structured tree for backward compatibility. }
    property AlgorithmConfigs: TStringList read fAlgorithmConfigs;
    property FrequencyBands: TRecorderFrequencyBandList read fFrequencyBands;
    property SourceSpecificConfigs: TStringList read fSourceSpecificConfigs;
    property ConfiguredDataSources: TObjectList read fConfiguredDataSources;
    property Tags[AIndex: Integer]: TRecorderTag read GetTag;
  end;

{ Возвращает короткое обозначение типа оценки (например 'MO') }
{ Returns a caller-owned, source-adapted draft. Shared library entries and
  CalibrationNames remain unchanged. Cold configuration/UI use only. }
function RecorderPrepareTagCalibration(ATag: TRecorderTag;
  ATemplate: TRecorderCalibration; const AInputUnit: string = ''): TRecorderCalibration;
function RecorderTagEstimateKindToShortName(AKind: TRecorderTagEstimateKind): string;
{ Возвращает полное имя типа оценки }
function RecorderTagEstimateKindToName(AKind: TRecorderTagEstimateKind): string;
{ Вычисляет оценку сигнала по переданному снимку }
function CalculateRecorderTagEstimate(const ASnapshot: TRecorderSignalSnapshot;
  AKind: TRecorderTagEstimateKind): TRecorderTagEstimate;
{ Вычисляет оценку по непрерывному диапазону точек снимка без копирования массива.
  AStartIndex - индекс первой точки диапазона.
  ACount      - количество точек диапазона. }
function CalculateRecorderTagEstimateRange(const ASnapshot: TRecorderSignalSnapshot;
  AStartIndex, ACount: Integer; AKind: TRecorderTagEstimateKind): TRecorderTagEstimate;
{ Возвращает расчетный размер порции оценки по частоте тега и периоду данных. }
function RecorderTagDefaultEstimatePortionLength(APollFrequencyHz: Double;
  ADataUpdateMs: Cardinal): Integer;
{ Проверяет, похож ли размер порции на автоматический дефолт, а не ручную настройку. }
function RecorderTagEstimatePortionLengthIsAuto(AValue: Integer;
  APollFrequencyHz: Double; ADataUpdateMs: Cardinal): Boolean;
procedure RecorderTagUpdateAutoEstimatePortion(ATag: TRecorderTag;
  AOldPollFrequencyHz: Double; AOldDataUpdateMs, ANewDataUpdateMs: Cardinal);

function RecorderTagsShareSourceId(ARegistry: TRecorderTagRegistry;
  const ATagNames: array of string): Boolean;
function RecorderTagsShareSourceIdList(ARegistry: TRecorderTagRegistry;
  ATagNames: TStrings): Boolean;
{ Строковое имя является постоянной ссылкой. Id используется только для
  совместимости со старыми конфигурациями без имени. }
function RecorderResolveTagReference(ARegistry:TRecorderTagRegistry;
  ATagId:TRecorderTagId; const ATagName:string):TRecorderTag;
{ Reads a tag through the scalar-visualization contract. Scalar tags keep
  their latest-value behaviour; vector tags are reduced with an estimate. }
function RecorderTryReadScalarValue(ATag:TRecorderTag;
  AUseDefaultEstimate:Boolean; AEstimateKind:TRecorderTagEstimateKind;
  out AValue:Double):Boolean;

{ Состояние отдельной ступени pipeline хранится вместе с её именем.
  Старые списки без маркера считаются полностью включёнными. }
function RecorderCalibrationStepEnabled(ANames: TStrings;
  AIndex: Integer): Boolean;
procedure RecorderSetCalibrationStepEnabled(ANames: TStrings;
  AIndex: Integer; AEnabled: Boolean);

const
  CRecorderDefaultTagGroupPath = 'Основные каналы';
  CDetachedTagSourcePrefix = 'Detached:';
  CMeraTagSourcePrefix = 'Mera file: ';

function RecorderNormalizeTagSourceId(const ASourceId: string): string;
function RecorderIsDetachedTagSource(const ASourceId: string): Boolean;
function RecorderIsVirtualTagSource(const ASourceId: string): Boolean;
function RecorderIsHardwareTagSource(const ASourceId: string): Boolean;
function RecorderHardwareTreeShowsSourceId(const ASourceId: string): Boolean;
// требуется ли отображать тег в таблицах
function RecorderTagSourceIsVisible(ARegistry: TRecorderTagRegistry; ATag: TRecorderTag): Boolean;

implementation

uses
  StrUtils, uRecorderDebugLog, uRecorderConfiguredDataSources,
  uRecorderDataSources;

const
  CTagThermocoupleInverseMinMv = -20.0;
  CTagThermocoupleInverseMaxMv = 100.0;
  CTagThermocoupleInverseIterations = 48;
  CTagAddTraceEnabled = True;
  CCalibrationStepDisabled = PtrInt(1);

function RecorderPrepareTagCalibration(ATag: TRecorderTag;
  ATemplate: TRecorderCalibration; const AInputUnit: string): TRecorderCalibration;
var
  lSource: IRecorderDataSource;
begin
  Result := nil;
  if ATemplate = nil then Exit;
  Result := ATemplate.Clone;
  try
    if (ATag <> nil) and Supports(ATag.GetSource, IRecorderDataSource, lSource) then
      lSource.PrepareCalibration(ATag, Result, AInputUnit);
  except
    Result.Free;
    raise;
  end;
end;

function RecorderCalibrationStepEnabled(ANames: TStrings;
  AIndex: Integer): Boolean;
begin
  Result := (ANames <> nil) and (AIndex >= 0) and (AIndex < ANames.Count) and
    (PtrInt(ANames.Objects[AIndex]) <> CCalibrationStepDisabled);
end;

procedure RecorderSetCalibrationStepEnabled(ANames: TStrings;
  AIndex: Integer; AEnabled: Boolean);
begin
  if (ANames = nil) or (AIndex < 0) or (AIndex >= ANames.Count) then
    Exit;
  if AEnabled then
    ANames.Objects[AIndex] := nil
  else
    ANames.Objects[AIndex] := TObject(CCalibrationStepDisabled);
end;

procedure RecorderLogTagAddTrace(const AAction: string; ATag: TRecorderTag);
begin
  if (not CTagAddTraceEnabled) or (ATag = nil) then
    Exit;
  RecorderDebugLog(Format(
    '[Tags.AddTag] %s: id=%d name="%s" source="%s" address="%s" module="%s"',
    [AAction, ATag.Id, ATag.Name, ATag.SourceId, ATag.Address,
    ATag.ModuleType]));
end;

function RecorderTagEstimateKindToShortName(AKind: TRecorderTagEstimateKind): string;
begin
  case AKind of
    tekMean: Result := 'MO';
    tekRmsValue: Result := 'RMS';
    tekRmsDeviation: Result := 'RMSD';
    tekPeak: Result := 'Peak';
    tekPeakToPeak: Result := 'P2P';
    tekMinimum: Result := 'Min';
    tekMaximum: Result := 'Max';
    tekPeakToPeakByRmsDeviation: Result := 'P2P/RMSD';
    tekLastValue: Result := 'Last';
  else
    Result := '';
  end;
end;

function RecorderTagEstimateKindToName(AKind: TRecorderTagEstimateKind): string;
begin
  case AKind of
    tekMean: Result := 'Mean';
    tekRmsValue: Result := 'RMS value';
    tekRmsDeviation: Result := 'RMS deviation';
    tekPeak: Result := 'Peak';
    tekPeakToPeak: Result := 'Peak-to-peak';
    tekMinimum: Result := 'Minimum';
    tekMaximum: Result := 'Maximum';
    tekPeakToPeakByRmsDeviation: Result := 'Peak-to-peak by RMSD';
    tekLastValue: Result := 'Last value';
  else
    Result := '';
  end;
end;

function CalculateRecorderTagEstimate(const ASnapshot: TRecorderSignalSnapshot;
  AKind: TRecorderTagEstimateKind): TRecorderTagEstimate;
begin
  Result := CalculateRecorderTagEstimateRange(ASnapshot, 0, ASnapshot.Count, AKind);
end;

function CalculateRecorderTagEstimateRange(const ASnapshot: TRecorderSignalSnapshot;
  AStartIndex, ACount: Integer; AKind: TRecorderTagEstimateKind): TRecorderTagEstimate;
var
  I: Integer;
  lIndex: Integer;
  lMean: Extended;
  lMin: Double;
  lMax: Double;
  lSum: Extended;
  lVarianceSum: Extended;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.Kind := AKind;
  Result.Count := ACount;
  if (ACount <= 0) or (AStartIndex < 0) or
    (AStartIndex + ACount > ASnapshot.Count) then
    Exit;

  Result.Valid := True;
  Result.StartTimeSec := ASnapshot.Times[AStartIndex];
  Result.EndTimeSec := ASnapshot.Times[AStartIndex + ACount - 1];

  lMin := ASnapshot.Values[AStartIndex];
  lMax := ASnapshot.Values[AStartIndex];
  lSum := 0.0;
  for I := 0 to ACount - 1 do
  begin
    lIndex := AStartIndex + I;
    lSum := lSum + ASnapshot.Values[lIndex];
    if ASnapshot.Values[lIndex] < lMin then
      lMin := ASnapshot.Values[lIndex];
    if ASnapshot.Values[lIndex] > lMax then
      lMax := ASnapshot.Values[lIndex];
  end;
  lMean := lSum / ACount;

  case AKind of
    tekMean:
      Result.Value := lMean;
    tekRmsValue:
      begin
        lSum := 0.0;
        for I := 0 to ACount - 1 do
        begin
          lIndex := AStartIndex + I;
          lSum := lSum + ASnapshot.Values[lIndex] * ASnapshot.Values[lIndex];
        end;
        Result.Value := Sqrt(lSum / ACount);
      end;
    tekRmsDeviation:
      begin
        if ACount = 1 then
          Result.Value := 0.0
        else
        begin
          lVarianceSum := 0.0;
          for I := 0 to ACount - 1 do
          begin
            lIndex := AStartIndex + I;
            lVarianceSum := lVarianceSum + Sqr(ASnapshot.Values[lIndex] - lMean);
          end;
          Result.Value := Sqrt(lVarianceSum / (ACount - 1));
        end;
      end;
    tekPeak:
      Result.Value := (lMax - lMin) / 2.0;
    tekPeakToPeak:
      Result.Value := lMax - lMin;
    tekMinimum:
      Result.Value := lMin;
    tekMaximum:
      Result.Value := lMax;
    tekPeakToPeakByRmsDeviation:
      begin
        if ACount = 1 then
          Result.Value := 0.0
        else
        begin
          lVarianceSum := 0.0;
          for I := 0 to ACount - 1 do
          begin
            lIndex := AStartIndex + I;
            lVarianceSum := lVarianceSum + Sqr(ASnapshot.Values[lIndex] - lMean);
          end;
          Result.Value := 2.0 * Sqrt(2.0) *
            Sqrt(lVarianceSum / (ACount - 1));
        end;
      end;
    tekLastValue:
      Result.Value := ASnapshot.Values[AStartIndex + ACount - 1];
  end;
end;

function RecorderTagDefaultEstimatePortionLength(APollFrequencyHz: Double;
  ADataUpdateMs: Cardinal): Integer;
begin
  if ADataUpdateMs = 0 then
    ADataUpdateMs := 300;
  if APollFrequencyHz <= 0 then
    Result := 1
  else
    Result := Ceil(APollFrequencyHz * ADataUpdateMs / 1000.0);
  if Result < 1 then
    Result := 1;
end;

function RecorderTagEstimatePortionLengthIsAuto(AValue: Integer;
  APollFrequencyHz: Double; ADataUpdateMs: Cardinal): Boolean;
const
  CRecorderLegacyDefaultPortionLength = 17280;
begin
  Result := (AValue = CRecorderLegacyDefaultPortionLength) or
    (AValue = RecorderTagDefaultEstimatePortionLength(APollFrequencyHz,
    ADataUpdateMs));
end;

procedure RecorderTagUpdateAutoEstimatePortion(ATag: TRecorderTag;
  AOldPollFrequencyHz: Double; AOldDataUpdateMs, ANewDataUpdateMs: Cardinal);
var
  lSettings: TRecorderTagEstimateSettings;
begin
  if (ATag = nil) or not RecorderTagEstimatePortionLengthIsAuto(
    ATag.EstimateSettings.PortionLength, AOldPollFrequencyHz,
    AOldDataUpdateMs) then
    Exit;
  lSettings := ATag.EstimateSettings;
  lSettings.PortionLength := RecorderTagDefaultEstimatePortionLength(
    ATag.PollFrequencyHz, ANewDataUpdateMs);
  ATag.EstimateSettings := lSettings;
end;

function RecorderTagsShareSourceId(ARegistry: TRecorderTagRegistry;
  const ATagNames: array of string): Boolean;
var
  I: Integer;
  lSourceId: string;
  lTag: TRecorderTag;
begin
  Result := False;
  if ARegistry = nil then
    Exit;
  lSourceId := '';
  for I := Low(ATagNames) to High(ATagNames) do
  begin
    if Trim(ATagNames[I]) = '' then
      Continue;
    lTag := ARegistry.FindByName(ATagNames[I]);
    if lTag = nil then
      Exit;
    if lSourceId = '' then
      lSourceId := lTag.SourceId
    else
    if not SameText(lTag.SourceId, lSourceId) then
      Exit;
  end;
  Result := lSourceId <> '';
end;

function RecorderTagsShareSourceIdList(ARegistry: TRecorderTagRegistry;
  ATagNames: TStrings): Boolean;
var
  I: Integer;
  lNames: array of string;
begin
  if (ATagNames = nil) or (ATagNames.Count = 0) then
    Exit(False);
  SetLength(lNames, ATagNames.Count);
  for I := 0 to ATagNames.Count - 1 do
    lNames[I] := ATagNames[I];
  Result := RecorderTagsShareSourceId(ARegistry, lNames);
end;

{ TRecorderSignalBuffer }
constructor TRecorderSignalBuffer.Create(ACapacity: Integer);
begin
  inherited Create;
  if ACapacity <= 0 then
    raise ERecorderTagError.Create('Signal buffer capacity must be positive');

  fCapacity := ACapacity;
  SetLength(fTimes, fCapacity);
  SetLength(fValues, fCapacity);
  fBlockSampleCapacity := 1;
  InitCriticalSection(fLock);
end;

destructor TRecorderSignalBuffer.Destroy;
begin
  DoneCriticalSection(fLock);
  inherited Destroy;
end;

function TRecorderSignalBuffer.GetCount: Integer;
begin
  EnterCriticalSection(fLock);
  try
    Result := fCount;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.GetRevision: QWord;
begin
  EnterCriticalSection(fLock);
  try
    Result := fRevision;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.GetLatestTime: Double;
var
  lIndex: Integer;
begin
  EnterCriticalSection(fLock);
  try
    if fCount = 0 then
      Exit(0);
    lIndex := (fStart + fCount - 1) mod fCapacity;
    Result := fTimes[lIndex];
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.GetLatestValue: Double;
var
  lIndex: Integer;
begin
  EnterCriticalSection(fLock);
  try
    if fCount = 0 then
      Exit(0);
    lIndex := (fStart + fCount - 1) mod fCapacity;
    Result := fValues[lIndex];
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.Clear;
begin
  EnterCriticalSection(fLock);
  try
    fStart := 0;
    fCount := 0;
    fLastBlockCount := 0;
    fPendingBlockCount := 0;
    fBlockBaseSample := fTotalSamples;
    fBlockBaseSequence := fTotalBlocks;
    Inc(fRevision);
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.AddSample(ATimeSec, AValue: Double);
var
  lIndex: Integer;
  lLastIndex: Integer;
begin
  EnterCriticalSection(fLock);
  try
    { Источник может начать новую временную эпоху после Stop/Start. Нельзя
      смешивать новые отсчёты от нуля со старой историей: Snapshot обязан
      оставаться отсортированным по времени для бинарного поиска в графиках. }
    if fCount > 0 then
    begin
      lLastIndex := (fStart + fCount - 1) mod fCapacity;
      if ATimeSec < fTimes[lLastIndex] then
      begin
        fStart := 0;
        fCount := 0;
        fLastBlockCount := 0;
        fPendingBlockCount := 0;
        fBlockBaseSample := fTotalSamples;
        fBlockBaseSequence := fTotalBlocks;
      end;
    end;
    if fCount < fCapacity then
    begin
      lIndex := (fStart + fCount) mod fCapacity;
      Inc(fCount);
    end
    else
    begin
      lIndex := fStart;
      fStart := (fStart + 1) mod fCapacity;
    end;

    fTimes[lIndex] := ATimeSec;
    fValues[lIndex] := AValue;
    fLastBlockCount := 1;
    if Length(fLastBlockTimes) < 1 then
      SetLength(fLastBlockTimes, 1);
    if Length(fLastBlockValues) < 1 then
      SetLength(fLastBlockValues, 1);
    fLastBlockTimes[0] := ATimeSec;
    fLastBlockValues[0] := AValue;
    AccumulateLogicalBlocks(fTotalSamples, 1);
    Inc(fTotalSamples);
    Inc(fRevision);
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.AddSamples(const ATimes, AValues: array of Double;
  ACount: Integer);
var
  lAppendIndex: Integer;
  lCopyCount: Integer;
  lFirstCount: Integer;
  lLastIndex: Integer;
  lOverflow: Integer;
  lSourceIndex: Integer;
begin
  if ACount < 0 then
    raise ERecorderTagError.Create('Sample block count cannot be negative');
  if (ACount > Length(ATimes)) or (ACount > Length(AValues)) then
    raise ERecorderTagError.Create('Sample block count exceeds data length');

  EnterCriticalSection(fLock);
  try
    { Очистка и добавление первого блока новой временной эпохи выполняются под
      одной блокировкой. UI поэтому не увидит промежуточный пустой буфер. }
    if (ACount > 0) and (fCount > 0) then
    begin
      lLastIndex := (fStart + fCount - 1) mod fCapacity;
      if ATimes[0] < fTimes[lLastIndex] then
      begin
        fStart := 0;
        fCount := 0;
        fLastBlockCount := 0;
        fPendingBlockCount := 0;
        fBlockBaseSample := fTotalSamples;
        fBlockBaseSequence := fTotalBlocks;
      end;
    end;
    fLastBlockCount := ACount;
    if Length(fLastBlockTimes) < ACount then
      SetLength(fLastBlockTimes, ACount);
    if Length(fLastBlockValues) < ACount then
      SetLength(fLastBlockValues, ACount);
    if ACount > 0 then
    begin
      Move(ATimes[0], fLastBlockTimes[0], ACount * SizeOf(Double));
      Move(AValues[0], fLastBlockValues[0], ACount * SizeOf(Double));
    end;

    { Кольцо измеряется отсчётами, а не транспортными пакетами. Поэтому несколько
      мелких пакетов MIC-140 за один период сохраняют то же окно, что один крупный блок. }
    lCopyCount := Min(ACount, fCapacity);
    if lCopyCount > 0 then
    begin
      lSourceIndex := ACount - lCopyCount;
      if ACount >= fCapacity then
      begin
        Move(ATimes[lSourceIndex], fTimes[0], lCopyCount * SizeOf(Double));
        Move(AValues[lSourceIndex], fValues[0], lCopyCount * SizeOf(Double));
        fStart := 0;
        fCount := lCopyCount;
      end
      else
      begin
        lAppendIndex := (fStart + fCount) mod fCapacity;
        lFirstCount := Min(lCopyCount, fCapacity - lAppendIndex);
        Move(ATimes[0], fTimes[lAppendIndex], lFirstCount * SizeOf(Double));
        Move(AValues[0], fValues[lAppendIndex], lFirstCount * SizeOf(Double));
        if lFirstCount < lCopyCount then
        begin
          Move(ATimes[lFirstCount], fTimes[0],
            (lCopyCount - lFirstCount) * SizeOf(Double));
          Move(AValues[lFirstCount], fValues[0],
            (lCopyCount - lFirstCount) * SizeOf(Double));
        end;
        lOverflow := Max(0, fCount + lCopyCount - fCapacity);
        if lOverflow > 0 then
          fStart := (fStart + lOverflow) mod fCapacity;
        fCount := Min(fCapacity, fCount + lCopyCount);
      end;
    end;
    if ACount > 0 then
    begin
      AccumulateLogicalBlocks(fTotalSamples, ACount);
      Inc(fTotalSamples, ACount);
    end;
    Inc(fRevision);
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.AccumulateLogicalBlocks(AStartSample: QWord;
  ACount: Integer);
var
  lOffset: Integer;
  lTake: Integer;
begin
  if (ACount <= 0) or (fBlockSampleCapacity <= 0) then
    Exit;
  lOffset := 0;
  while lOffset < ACount do
  begin
    if fPendingBlockCount = 0 then
      fPendingBlockStart := AStartSample + QWord(lOffset);
    lTake := Min(fBlockSampleCapacity - fPendingBlockCount, ACount - lOffset);
    Inc(fPendingBlockCount, lTake);
    Inc(lOffset, lTake);
    if fPendingBlockCount = fBlockSampleCapacity then
    begin
      Inc(fTotalBlocks);
      fPendingBlockCount := 0;
    end;
  end;
end;

procedure TRecorderSignalBuffer.ConfigureBlockRing(ABlockSamples,
  ABlockCount: Integer);
begin
  if (ABlockSamples < 1) or (ABlockCount < 1) then
    Exit;
  { Совместимый вызов конфигурации. История хранится единым кольцом отсчётов:
    границы сетевых пакетов не должны сокращать отображаемое временное окно. }
  EnterCriticalSection(fLock);
  try
    if Length(fLastBlockTimes) < ABlockSamples then
      SetLength(fLastBlockTimes, ABlockSamples);
    if Length(fLastBlockValues) < ABlockSamples then
      SetLength(fLastBlockValues, ABlockSamples);
    fBlockSampleCapacity := ABlockSamples;
    fPendingBlockCount := 0;
    fPendingBlockStart := fTotalSamples;
    fBlockBaseSample := fTotalSamples;
    fBlockBaseSequence := fTotalBlocks;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.SetCapacity(ACapacity: Integer);
var
  I: Integer;
  lKeepCount: Integer;
  lOldIndex: Integer;
  lTimes: array of Double;
  lValues: array of Double;
begin
  if ACapacity <= 0 then
    raise ERecorderTagError.Create('Signal buffer capacity must be positive');

  EnterCriticalSection(fLock);
  try
    if ACapacity = fCapacity then
      Exit;

    lKeepCount := fCount;
    if lKeepCount > ACapacity then
      lKeepCount := ACapacity;

    SetLength(lTimes, ACapacity);
    SetLength(lValues, ACapacity);
    for I := 0 to lKeepCount - 1 do
    begin
      lOldIndex := (fStart + fCount - lKeepCount + I) mod fCapacity;
      lTimes[I] := fTimes[lOldIndex];
      lValues[I] := fValues[lOldIndex];
    end;

    fTimes := lTimes;
    fValues := lValues;
    fCapacity := ACapacity;
    fCount := lKeepCount;
    fStart := 0;
    fPendingBlockCount := 0;
    fBlockBaseSample := fTotalSamples;
    fBlockBaseSequence := fTotalBlocks;
    Inc(fRevision);
  finally
    LeaveCriticalSection(fLock);
  end;
end;
function TRecorderSignalBuffer.Snapshot: TRecorderSignalSnapshot;
var
  lFirstCount: Integer;
begin
  EnterCriticalSection(fLock);
  try
    Result.Count := fCount;
    SetLength(Result.Times, fCount);
    SetLength(Result.Values, fCount);
    if fCount > 0 then
    begin
      lFirstCount := Min(fCount, fCapacity - fStart);
      Move(fTimes[fStart], Result.Times[0], lFirstCount * SizeOf(Double));
      Move(fValues[fStart], Result.Values[0], lFirstCount * SizeOf(Double));
      if lFirstCount < fCount then
      begin
        Move(fTimes[0], Result.Times[lFirstCount],
          (fCount - lFirstCount) * SizeOf(Double));
        Move(fValues[0], Result.Values[lFirstCount],
          (fCount - lFirstCount) * SizeOf(Double));
      end;
    end;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.CopyRangeLocked(AFromTimeSec: Double;
  AIncludePrevious: Boolean; var ATimes, AValues: TRecorderDoubleArray;
  out ACount: Integer; AToTimeSec: Double);
var
  lFirstCount: Integer;
  lHigh: Integer;
  lLow: Integer;
  lMiddle: Integer;
  lReadIndex: Integer;
  lRequired: Integer;
  lBegin: Integer;
begin
  ACount := 0;
  if fCount = 0 then
    Exit;
  lLow := 0;
  lHigh := fCount;
  while lLow < lHigh do
  begin
    lMiddle := lLow + (lHigh - lLow) div 2;
    if fTimes[(fStart + lMiddle) mod fCapacity] < AFromTimeSec then
      lLow := lMiddle + 1
    else
      lHigh := lMiddle;
  end;
  if AIncludePrevious and (lLow > 0) then
    Dec(lLow);
  lBegin := lLow;
  lHigh := fCount;
  while lLow < lHigh do
  begin
    lMiddle := lLow + (lHigh - lLow) div 2;
    if fTimes[(fStart + lMiddle) mod fCapacity] <= AToTimeSec then
      lLow := lMiddle + 1
    else
      lHigh := lMiddle;
  end;
  lRequired := lLow - lBegin;
  if lRequired <= 0 then
    Exit;
  if Length(ATimes) < lRequired then
    SetLength(ATimes, lRequired);
  if Length(AValues) < lRequired then
    SetLength(AValues, lRequired);
  lReadIndex := (fStart + lBegin) mod fCapacity;
  lFirstCount := Min(lRequired, fCapacity - lReadIndex);
  Move(fTimes[lReadIndex], ATimes[0], lFirstCount * SizeOf(Double));
  Move(fValues[lReadIndex], AValues[0], lFirstCount * SizeOf(Double));
  if lFirstCount < lRequired then
  begin
    Move(fTimes[0], ATimes[lFirstCount],
      (lRequired - lFirstCount) * SizeOf(Double));
    Move(fValues[0], AValues[lFirstCount],
      (lRequired - lFirstCount) * SizeOf(Double));
  end;
  ACount := lRequired;
end;

procedure TRecorderSignalBuffer.SnapshotRangeInto(AFromTimeSec: Double;
  AIncludePrevious: Boolean; var ATimes, AValues: TRecorderDoubleArray;
  out ACount: Integer);
begin
  EnterCriticalSection(fLock);
  try
    CopyRangeLocked(AFromTimeSec, AIncludePrevious, ATimes, AValues, ACount);
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.CopyRangeInto(AFromTimeSec, AToTimeSec: Double;
  AIncludePrevious: Boolean; var ATimes, AValues: TRecorderDoubleArray;
  out ACount: Integer; out ARevision: QWord; out ALatestTime: Double);
begin
  EnterCriticalSection(fLock);
  try
    ARevision := fRevision;
    ALatestTime := 0;
    if fCount > 0 then
      ALatestTime := fTimes[(fStart + fCount - 1) mod fCapacity];
    CopyRangeLocked(AFromTimeSec, AIncludePrevious, ATimes, AValues, ACount,
      AToTimeSec);
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.ReadSignalInfo(out ARevision,
  ABlockCounter: QWord; out ACount: Integer; out ALatestTime: Double);
begin
  EnterCriticalSection(fLock);
  try
    ARevision := fRevision;
    ABlockCounter := fTotalBlocks;
    ACount := fCount;
    ALatestTime := 0;
    if fCount > 0 then
      ALatestTime := fTimes[(fStart + fCount - 1) mod fCapacity];
  finally
    LeaveCriticalSection(fLock);
  end;
end;

procedure TRecorderSignalBuffer.CopyLatestInto(AWindowSeconds: Double;
  var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
  out ADisplayStart: Double);
var
  lRevision: QWord;
begin
  CopyLatestInto(AWindowSeconds, ATimes, AValues, ACount, ADisplayStart,
    lRevision);
end;

procedure TRecorderSignalBuffer.CopyLatestInto(AWindowSeconds: Double;
  var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
  out ADisplayStart: Double; out ARevision: QWord);
var
  lLatestTime: Double;
begin
  ACount := 0;
  ADisplayStart := 0;
  EnterCriticalSection(fLock);
  try
    ARevision := fRevision;
    if fCount = 0 then
      Exit;
    lLatestTime := fTimes[(fStart + fCount - 1) mod fCapacity];
    ADisplayStart := lLatestTime - Max(0, AWindowSeconds);
    CopyRangeLocked(ADisplayStart, False, ATimes, AValues, ACount);
    if ACount > 0 then
      ADisplayStart := Max(ADisplayStart, ATimes[0]);
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.SnapshotSince(
  var ACursor: QWord): TRecorderSignalSnapshot;
begin
  SnapshotSinceInto(ACursor, Result.Times, Result.Values, Result.Count);
end;

procedure TRecorderSignalBuffer.SnapshotSinceInto(var ACursor: QWord;
  var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer);
var
  lAvailableStart: QWord;
  lFirstCount: Integer;
  lOffset: Integer;
  lReadIndex: Integer;
begin
  EnterCriticalSection(fLock);
  try
    lAvailableStart := fTotalSamples - QWord(fCount);
    if (ACursor < lAvailableStart) or (ACursor > fTotalSamples) then
      ACursor := lAvailableStart;
    ACount := Integer(fTotalSamples - ACursor);
    if Length(ATimes) < ACount then
      SetLength(ATimes, ACount);
    if Length(AValues) < ACount then
      SetLength(AValues, ACount);
    if ACount > 0 then
    begin
      lOffset := Integer(ACursor - lAvailableStart);
      lReadIndex := (fStart + lOffset) mod fCapacity;
      lFirstCount := Min(ACount, fCapacity - lReadIndex);
      Move(fTimes[lReadIndex], ATimes[0], lFirstCount * SizeOf(Double));
      Move(fValues[lReadIndex], AValues[0], lFirstCount * SizeOf(Double));
      if lFirstCount < ACount then
      begin
        Move(fTimes[0], ATimes[lFirstCount],
          (ACount - lFirstCount) * SizeOf(Double));
        Move(fValues[0], AValues[lFirstCount],
          (ACount - lFirstCount) * SizeOf(Double));
      end;
    end;
    ACursor := fTotalSamples;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.CurrentCursor: QWord;
begin
  EnterCriticalSection(fLock);
  try
    Result := fTotalSamples;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.SnapshotNextBlock(var ABlockCursor: QWord;
  out ASnapshot: TRecorderSignalSnapshot): Boolean;
begin
  ASnapshot.Count := 0;
  SetLength(ASnapshot.Times, 0);
  SetLength(ASnapshot.Values, 0);
  Result := SnapshotNextBlockInto(ABlockCursor, ASnapshot.Times,
    ASnapshot.Values, ASnapshot.Count);
end;

function TRecorderSignalBuffer.SnapshotNextBlockInto(var ABlockCursor: QWord;
  var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer): Boolean;
var
  lAvailableStart: QWord;
  lBlockStart: QWord;
  lFirstCount: Integer;
  lOldestSequence: QWord;
  lReadIndex: Integer;
begin
  Result := False;
  ACount := 0;
  EnterCriticalSection(fLock);
  try
    if (fBlockSampleCapacity <= 0) or
      (fTotalBlocks <= fBlockBaseSequence) then
    begin
      ABlockCursor := fTotalBlocks;
      Exit;
    end;
    lAvailableStart := fTotalSamples - QWord(fCount);
    lOldestSequence := fBlockBaseSequence;
    if lAvailableStart > fBlockBaseSample then
      Inc(lOldestSequence, (lAvailableStart - fBlockBaseSample +
        QWord(fBlockSampleCapacity) - 1) div QWord(fBlockSampleCapacity));
    if (ABlockCursor < lOldestSequence) or (ABlockCursor > fTotalBlocks) then
      ABlockCursor := lOldestSequence;
    if ABlockCursor >= fTotalBlocks then
      Exit;

    lBlockStart := fBlockBaseSample +
      (ABlockCursor - fBlockBaseSequence) * QWord(fBlockSampleCapacity);
    ACount := fBlockSampleCapacity;
    if Length(ATimes) < ACount then
      SetLength(ATimes, ACount);
    if Length(AValues) < ACount then
      SetLength(AValues, ACount);
    lReadIndex := (fStart + Integer(lBlockStart - lAvailableStart)) mod fCapacity;
    lFirstCount := Min(ACount, fCapacity - lReadIndex);
    Move(fTimes[lReadIndex], ATimes[0], lFirstCount * SizeOf(Double));
    Move(fValues[lReadIndex], AValues[0], lFirstCount * SizeOf(Double));
    if lFirstCount < ACount then
    begin
      Move(fTimes[0], ATimes[lFirstCount],
        (ACount - lFirstCount) * SizeOf(Double));
      Move(fValues[0], AValues[lFirstCount],
        (ACount - lFirstCount) * SizeOf(Double));
    end;
    Inc(ABlockCursor);
    Result := True;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.CurrentBlockSampleCapacity: Integer;
begin
  EnterCriticalSection(fLock);
  try
    Result := fBlockSampleCapacity;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.CurrentBlockCursor: QWord;
begin
  EnterCriticalSection(fLock);
  try
    Result := fTotalBlocks;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

function TRecorderSignalBuffer.LastBlockSnapshot: TRecorderSignalSnapshot;
begin
  EnterCriticalSection(fLock);
  try
    Result.Count := fLastBlockCount;
    SetLength(Result.Times, fLastBlockCount);
    SetLength(Result.Values, fLastBlockCount);
    if fLastBlockCount > 0 then
    begin
      Move(fLastBlockTimes[0], Result.Times[0], fLastBlockCount * SizeOf(Double));
      Move(fLastBlockValues[0], Result.Values[0], fLastBlockCount * SizeOf(Double));
    end;
  finally
    LeaveCriticalSection(fLock);
  end;
end;

{ TRecorderTag }

constructor TRecorderTag.Create(AId: TRecorderTagId; const AName: string;
  ACapacity: Integer; AIsVirtual: Boolean);
var
  lKind: TRecorderTagEstimateKind;
begin
  inherited Create;
  if AName = '' then
    raise ERecorderTagError.Create('Tag name cannot be empty');

  fId := AId;
  fName := AName;
  fIsVirtual := AIsVirtual;
  fExternalWriteAllowed := AIsVirtual;
  fAutoRange := True;
  fAutoUnit := True;
  fPollFrequencyHz := 0;
  fRangeMin := -32000;
  fRangeMax := 32000;
  for lKind := Low(TRecorderTagEstimateKind) to High(TRecorderTagEstimateKind) do
    fEstimateSettings.EnabledKinds[lKind] := lKind = tekMean;
  fEstimateSettings.DefaultKind := tekMean;
  fEstimateSettings.PortionLength := 17280;
  fEstimateSettings.SmoothingEnabled := False;
  fEstimateSettings.SmoothingK := 1.0;
  fEstimateSettings.ScadaEnabled := False;
  fSetpoints[tskHighAlarm].Threshold := 10.0;
  fSetpoints[tskHighAlarm].Color := $0000FF;
  fSetpoints[tskHighWarning].Threshold := 5.0;
  fSetpoints[tskHighWarning].Color := $00FFFF;
  fSetpoints[tskLowWarning].Threshold := -5.0;
  fSetpoints[tskLowWarning].Color := $00FFFF;
  fSetpoints[tskLowAlarm].Threshold := -10.0;
  fSetpoints[tskLowAlarm].Color := $0000FF;
  fSetpointSoundUntilEnd := True;
  fSetpointRangeControlEnabled := True;
  { Применение ГХ по умолчанию выключено. Включать его вправе только
    пользователь либо загрузчик сохранённой конфигурации. }
  fChannelCalibrationEnabled := False;
  fCalibrationScaleBuilt := False;
  fCalibrationScaleLinear := False;
  fHardwareScale := 1.0;
  fResultScale := 1.0;
  fCalibrationNames := TStringList.Create;
  fCalibrationNames.CaseSensitive := False;
  fSignalBuffer := TRecorderSignalBuffer.Create(ACapacity);
  InitCriticalSection(fEstimateLock);
  InitCriticalSection(fExternalWriteLock);
  InitCriticalSection(fRawLock);
  ClearEstimateCache;
end;

destructor TRecorderTag.Destroy;
begin
  DoneCriticalSection(fRawLock);
  DoneCriticalSection(fExternalWriteLock);
  DoneCriticalSection(fEstimateLock);
  fSignalBuffer.Free;
  fRecordingSignalBuffer.Free;
  fCalibrationNames.Free;
  inherited Destroy;
end;

procedure TRecorderTag.StageRawValue(ATimeSec, AValue: Double);
begin
  EnterCriticalSection(fRawLock);
  try
    fRawTimeSec := ATimeSec;
    fRawValue := AValue;
    fRawPending := True;
    fRawValid := False;
  finally
    LeaveCriticalSection(fRawLock);
  end;
end;

procedure TRecorderTag.FinishRawPublication(ATimeSec: Double);
begin
  EnterCriticalSection(fRawLock);
  try
    fRawValid := fRawPending and (fRawTimeSec = ATimeSec);
    fRawPending := False;
  finally
    LeaveCriticalSection(fRawLock);
  end;
end;

procedure TRecorderTag.ClearRawValue;
begin
  EnterCriticalSection(fRawLock);
  try
    fRawValid := False;
    fRawPending := False;
  finally
    LeaveCriticalSection(fRawLock);
  end;
end;

function TRecorderTag.TryGetRawValue(out AValue: Double): Boolean;
begin
  EnterCriticalSection(fRawLock);
  try
    Result := fRawValid;
    if Result then AValue := fRawValue else AValue := 0;
  finally
    LeaveCriticalSection(fRawLock);
  end;
end;

procedure TRecorderTag.SetSourceId(const AValue: string);
begin
  if fSourceId = AValue then Exit;
  ClearRawValue;
  fSourceId := AValue;
end;

procedure TRecorderTag.SetAddress(const AValue: string);
begin
  if fAddress = AValue then Exit;
  ClearRawValue;
  fAddress := AValue;
end;

procedure TRecorderTag.AddSample(ATimeSec, AValue: Double);
var
  lTimes: array[0..0] of Double;
  lValues: array[0..0] of Double;
begin
  fSignalBuffer.AddSample(ATimeSec, AValue);
  lTimes[0] := ATimeSec;
  lValues[0] := AValue;
  UpdateEstimateCache(lTimes, lValues, 1);
  FinishRawPublication(ATimeSec);
  fTextValue := FloatToStr(AValue);
end;

procedure TRecorderTag.AddSamples(const ATimes, AValues: array of Double;
  ACount: Integer);
begin
  fSignalBuffer.AddSamples(ATimes, AValues, ACount);
  if ACount > 0 then
  begin
    UpdateEstimateCache(ATimes, AValues, ACount);
    FinishRawPublication(ATimes[ACount - 1]);
    fTextValue := FloatToStr(AValues[ACount - 1]);
  end;
end;

procedure TRecorderTag.EnsureBufferCapacity(ACapacity: Integer);
begin
  if ACapacity > fSignalBuffer.Capacity then
    fSignalBuffer.SetCapacity(ACapacity);
end;

function TRecorderTag.GetRecordingSignalBuffer: TRecorderSignalBuffer;
begin
  if fRecordingSignalBuffer <> nil then Result := fRecordingSignalBuffer
  else Result := fSignalBuffer;
end;

function TRecorderTag.GetRecordingPollFrequencyHz: Double;
begin
  if (fRecordingSignalBuffer <> nil) and (fRecordingPollFrequencyHz > 0) then
    Result := fRecordingPollFrequencyHz
  else Result := fPollFrequencyHz;
end;

procedure TRecorderTag.EnsureRecordingBuffer(ACapacity, ABlockSamples: Integer);
var
  lBuffer: TRecorderSignalBuffer;
begin
  if fRecordingSignalBuffer = nil then
  begin
    lBuffer := TRecorderSignalBuffer.Create(ACapacity);
    { Preserve cursors acquired before this opt-in; no provisional sample is
      copied into the recording history. These fields belong to this unit. }
    lBuffer.fTotalSamples := fSignalBuffer.CurrentCursor;
    lBuffer.ConfigureBlockRing(ABlockSamples, 8);
    fRecordingPollFrequencyHz := fPollFrequencyHz;
    fRecordingSignalBuffer := lBuffer;
    Exit;
  end
  else if ACapacity > fRecordingSignalBuffer.Capacity then
    fRecordingSignalBuffer.SetCapacity(ACapacity);
  fRecordingSignalBuffer.ConfigureBlockRing(ABlockSamples, 8);
end;

procedure TRecorderTag.ConfigureBlockBuffer(ABlockSamples, ABlockCount: Integer);
begin
  fSignalBuffer.ConfigureBlockRing(ABlockSamples, ABlockCount);
end;

procedure TRecorderTag.ClearSignalHistory;
begin
  ClearRawValue;
  fSignalBuffer.Clear;
  ClearEstimateCache;
  fTextValue := '';
end;

function TRecorderTag.Snapshot: TRecorderSignalSnapshot;
begin
  Result := fSignalBuffer.Snapshot;
end;

procedure TRecorderTag.SnapshotRangeInto(AFromTimeSec: Double;
  AIncludePrevious: Boolean; var ATimes, AValues: TRecorderDoubleArray;
  out ACount: Integer);
begin
  fSignalBuffer.SnapshotRangeInto(AFromTimeSec, AIncludePrevious, ATimes,
    AValues, ACount);
end;

procedure TRecorderTag.CopyRangeInto(AFromTimeSec, AToTimeSec: Double;
  AIncludePrevious: Boolean; var ATimes, AValues: TRecorderDoubleArray;
  out ACount: Integer; out ARevision: QWord; out ALatestTime: Double);
begin
  fSignalBuffer.CopyRangeInto(AFromTimeSec, AToTimeSec, AIncludePrevious,
    ATimes, AValues, ACount, ARevision, ALatestTime);
end;

procedure TRecorderTag.ReadSignalInfo(out ARevision, ABlockCounter: QWord;
  out ACount: Integer; out ALatestTime: Double);
begin
  fSignalBuffer.ReadSignalInfo(ARevision, ABlockCounter, ACount, ALatestTime);
end;

procedure TRecorderTag.CopyLatestInto(AWindowSeconds: Double;
  var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
  out ADisplayStart: Double);
begin
  fSignalBuffer.CopyLatestInto(AWindowSeconds, ATimes, AValues, ACount,
    ADisplayStart);
end;

procedure TRecorderTag.CopyLatestInto(AWindowSeconds: Double;
  var ATimes, AValues: TRecorderDoubleArray; out ACount: Integer;
  out ADisplayStart: Double; out ARevision: QWord);
begin
  fSignalBuffer.CopyLatestInto(AWindowSeconds, ATimes, AValues, ACount,
    ADisplayStart, ARevision);
end;

function TRecorderTag.LastBlockSnapshot: TRecorderSignalSnapshot;
begin
  Result := fSignalBuffer.LastBlockSnapshot;
end;

function TRecorderTag.GetIsVector: Boolean;
begin
  Result := fPollFrequencyHz > 0;
end;

function TRecorderTag.GetBlockCounter: QWord;
begin
  Result := fSignalBuffer.CurrentBlockCursor;
end;

function TRecorderTag.GetSignalRevision: QWord;
begin
  Result := fSignalBuffer.Revision;
end;

function TRecorderTag.Estimate(
  AKind: TRecorderTagEstimateKind): TRecorderTagEstimate;
begin
  EnterCriticalSection(fEstimateLock);
  try
    Result := fEstimateCache[AKind];
  finally
    LeaveCriticalSection(fEstimateLock);
  end;
end;

procedure TRecorderTag.ClearEstimateCache;
var
  lKind: TRecorderTagEstimateKind;
begin
  EnterCriticalSection(fEstimateLock);
  try
    for lKind := Low(TRecorderTagEstimateKind) to
      High(TRecorderTagEstimateKind) do
    begin
      FillChar(fEstimateCache[lKind], SizeOf(TRecorderTagEstimate), 0);
      fEstimateCache[lKind].Kind := lKind;
    end;
    fEstimatePortionCount := 0;
    fEstimatePortionStartTime := 0.0;
    fEstimatePortionEndTime := 0.0;
    fEstimatePortionLastValue := 0.0;
    fEstimatePortionMin := 0.0;
    fEstimatePortionMax := 0.0;
    fEstimatePortionSum := 0.0;
    fEstimatePortionSquareSum := 0.0;
  finally
    LeaveCriticalSection(fEstimateLock);
  end;
end;

procedure TRecorderTag.UpdateEstimateCache(const ATimes,
  AValues: array of Double; ACount: Integer);
var
  I: Integer;
  lKind: TRecorderTagEstimateKind;
  lMean: Extended;
  lPortionLength: Integer;
  lVariance: Extended;
begin
  if (ACount <= 0) or (ACount > Length(ATimes)) or
    (ACount > Length(AValues)) then
    Exit;

  EnterCriticalSection(fEstimateLock);
  try
    lPortionLength := fEstimateSettings.PortionLength;
    if lPortionLength < 1 then
      lPortionLength := 1;
    for I := 0 to ACount - 1 do
    begin
      if fEstimatePortionCount = 0 then
      begin
        fEstimatePortionStartTime := ATimes[I];
        fEstimatePortionMin := AValues[I];
        fEstimatePortionMax := AValues[I];
        fEstimatePortionSum := 0.0;
        fEstimatePortionSquareSum := 0.0;
      end;
      Inc(fEstimatePortionCount);
      fEstimatePortionEndTime := ATimes[I];
      fEstimatePortionLastValue := AValues[I];
      fEstimatePortionSum := fEstimatePortionSum + AValues[I];
      fEstimatePortionSquareSum := fEstimatePortionSquareSum +
        AValues[I] * AValues[I];
      if AValues[I] < fEstimatePortionMin then
        fEstimatePortionMin := AValues[I];
      if AValues[I] > fEstimatePortionMax then
        fEstimatePortionMax := AValues[I];
      if fEstimatePortionCount < lPortionLength then
        Continue;

      lMean := fEstimatePortionSum / fEstimatePortionCount;
      if fEstimatePortionCount > 1 then
      begin
        lVariance := (fEstimatePortionSquareSum - fEstimatePortionSum *
          fEstimatePortionSum / fEstimatePortionCount) /
          (fEstimatePortionCount - 1);
        if lVariance < 0 then
          lVariance := 0;
      end
      else
        lVariance := 0;
      for lKind := Low(TRecorderTagEstimateKind) to
        High(TRecorderTagEstimateKind) do
      begin
        fEstimateCache[lKind].Kind := lKind;
        fEstimateCache[lKind].Count := fEstimatePortionCount;
        fEstimateCache[lKind].Valid := True;
        fEstimateCache[lKind].StartTimeSec := fEstimatePortionStartTime;
        fEstimateCache[lKind].EndTimeSec := fEstimatePortionEndTime;
        case lKind of
          tekMean: fEstimateCache[lKind].Value := lMean;
          tekRmsValue: fEstimateCache[lKind].Value :=
            Sqrt(fEstimatePortionSquareSum / fEstimatePortionCount);
          tekRmsDeviation: fEstimateCache[lKind].Value := Sqrt(lVariance);
          tekPeak: fEstimateCache[lKind].Value :=
            (fEstimatePortionMax - fEstimatePortionMin) / 2.0;
          tekPeakToPeak: fEstimateCache[lKind].Value :=
            fEstimatePortionMax - fEstimatePortionMin;
          tekMinimum: fEstimateCache[lKind].Value := fEstimatePortionMin;
          tekMaximum: fEstimateCache[lKind].Value := fEstimatePortionMax;
          tekPeakToPeakByRmsDeviation: fEstimateCache[lKind].Value :=
            2.0 * Sqrt(2.0) * Sqrt(lVariance);
          tekLastValue: fEstimateCache[lKind].Value :=
            fEstimatePortionLastValue;
        end;
      end;
      fEstimatePortionCount := 0;
    end;
  finally
    LeaveCriticalSection(fEstimateLock);
  end;
end;

function TRecorderTag.GetSetpoint(
  AKind: TRecorderTagSetpointKind): TRecorderTagSetpoint;
begin
  Result := fSetpoints[AKind];
end;

procedure TRecorderTag.SetSetpoint(AKind: TRecorderTagSetpointKind;
  const AValue: TRecorderTagSetpoint);
begin
  fSetpoints[AKind] := AValue;
end;

{ TRecorderTagUpdateEventData }

constructor TRecorderTagUpdateEventData.Create(ATag: TRecorderTag; ATimeSec,
  AValue: Double);
begin
  inherited Create;
  fTag := ATag;
  fTimeSec := ATimeSec;
  fValue := AValue;
  fSampleCount := 1;
  fBlockTailNotify := False;
  SetLength(fTimes, 1);
  SetLength(fValues, 1);
  fTimes[0] := ATimeSec;
  fValues[0] := AValue;
end;

constructor TRecorderTagUpdateEventData.CreateBlockTailNotify(ATag: TRecorderTag;
  ATimeSec, AValue: Double);
begin
  inherited Create;
  fTag := ATag;
  fTimeSec := ATimeSec;
  fValue := AValue;
  fSampleCount := 1;
  fBlockTailNotify := True;
  SetLength(fTimes, 1);
  SetLength(fValues, 1);
  fTimes[0] := ATimeSec;
  fValues[0] := AValue;
end;

constructor TRecorderTagUpdateEventData.CreateBlock(ATag: TRecorderTag;
  const ATimes, AValues: array of Double; ACount: Integer);
begin
  inherited Create;
  if ACount <= 0 then
    raise ERecorderTagError.Create('Tag update block cannot be empty');
  if (ACount > Length(ATimes)) or (ACount > Length(AValues)) then
    raise ERecorderTagError.Create('Tag update block count exceeds data length');

  fTag := ATag;
  fSampleCount := ACount;
  fBlockTailNotify := False;
  SetLength(fTimes, ACount);
  SetLength(fValues, ACount);
  if ACount > 0 then
  begin
    Move(ATimes[0], fTimes[0], ACount * SizeOf(Double));
    Move(AValues[0], fValues[0], ACount * SizeOf(Double));
  end;
  fTimeSec := fTimes[ACount - 1];
  fValue := fValues[ACount - 1];
end;

{ TRecorderTagRegistry }

constructor TRecorderTagRegistry.Create(AEventBus: TRecorderEventBus);
begin
  inherited Create;
  InitCriticalSection(fRuntimeDataLock);
  InitCriticalSection(fExternalWriteBatchLock);
  InitCriticalSection(fCalibrationCaptureLock);
  fEventBus := AEventBus;
  fActiveSourceIds := TStringList.Create;
  fActiveSourceIds.CaseSensitive := False;
  fActiveSourceIds.Sorted := False;
  fTagGroupPaths := TStringList.Create;
  fTagGroupPaths.CaseSensitive := False;
  fTagGroupPaths.Sorted := True;
  fTagGroupPaths.Duplicates := dupIgnore;
  fTags := TList.Create;
  fDisplaySortField := rtsAddress;
  fDisplaySortAscending := True;
  fLoadedTagIdAliases := TStringList.Create;
  fLoadedTagNameAliases := TStringList.Create;
  fLoadedTagNameAliases.CaseSensitive := False;
  fCalibrations := TRecorderCalibrationList.Create;
  fSpectrumConfigs := TRecorderSpectrumConfigTree.Create;
  fAlgorithmConfigs := TStringList.Create;
  fFrequencyBands := TRecorderFrequencyBandList.Create;
  fSourceSpecificConfigs := TStringList.Create;
  fSourceSpecificConfigs.OwnsObjects := True;
  fSourceSpecificConfigs.CaseSensitive := False;
  fConfiguredDataSources := TObjectList.Create(True);
  fFallbackStartTickMs := GetTickCount64;
end;

destructor TRecorderTagRegistry.Destroy;
begin
  Clear;
  fConfiguredDataSources.Free;
  fSourceSpecificConfigs.Free;
  fFrequencyBands.Free;
  fAlgorithmConfigs.Free;
  fSpectrumConfigs.Free;
  fCalibrations.Free;
  fTagGroupPaths.Free;
  fActiveSourceIds.Free;
  fTags.Free;
  fLoadedTagNameAliases.Free;
  fLoadedTagIdAliases.Free;
  SetLength(fCalibrationCaptureValues, 0);
  DoneCriticalSection(fCalibrationCaptureLock);
  DoneCriticalSection(fExternalWriteBatchLock);
  DoneCriticalSection(fRuntimeDataLock);
  inherited Destroy;
end;

procedure TRecorderTagRegistry.MarkRuntimeDataUpdated(ATag: TRecorderTag;
  ATimeSec: Double);
begin
  if (fTimeSystem <> nil) and (ATag <> nil) then
    ATimeSec := fTimeSystem.SampleTimeToSession(ATimeSec, ATag.BlockTimeDomain);
  EnterCriticalSection(fRuntimeDataLock);
  try
    Inc(fRuntimeDataRevision);
    if ATimeSec > fRuntimeLatestTime then
      fRuntimeLatestTime := ATimeSec;
  finally
    LeaveCriticalSection(fRuntimeDataLock);
  end;
end;

procedure TRecorderTagRegistry.GetRuntimeDataState(out ARevision: QWord;
  out ALatestTime: Double);
begin
  EnterCriticalSection(fRuntimeDataLock);
  try
    ARevision := fRuntimeDataRevision;
    ALatestTime := fRuntimeLatestTime;
  finally
    LeaveCriticalSection(fRuntimeDataLock);
  end;
end;

function TRecorderTagRegistry.GetActiveSourceCount: Integer;
begin
  Result := fActiveSourceIds.Count;
end;

function TRecorderTagRegistry.GetActiveSourceId(AIndex: Integer): string;
begin
  Result := fActiveSourceIds[AIndex];
end;

function TRecorderTagRegistry.GetSelectedTag: TRecorderTag;
begin
  Result := FindByName(fSelectedTagName);
end;

function TRecorderTagRegistry.GetTag(AIndex: Integer): TRecorderTag;
begin
  Result := TRecorderTag(fTags[AIndex]);
end;

function TRecorderTagRegistry.GetTagCount: Integer;
begin
  Result := fTags.Count;
end;

function TRecorderTagRegistry.CreateTag(const AName: string;
  ACapacity: Integer; AIsVirtual: Boolean): TRecorderTag;
var
  lGuid: TGUID;
  lId: QWord;
  I: Integer;
begin
  repeat
    if CreateGUID(lGuid) <> 0 then
      raise ERecorderTagError.Create('Cannot generate tag id');
    lId := 0;
    for I := 0 to High(lGuid.Data4) do
      lId := (lId shl 8) or lGuid.Data4[I];
    lId := lId and QWord(High(TRecorderTagId));
  until (lId <> 0) and (FindById(TRecorderTagId(lId)) = nil);
  Result := TRecorderTag.Create(TRecorderTagId(lId), AName,
    ACapacity, AIsVirtual);
  try
    AddTag(Result);
  except
    Result.Free;
    raise;
  end;
end;

function TRecorderTagRegistry.AddTag(ATag: TRecorderTag): TRecorderTag;
var
  lExisting: TRecorderTag;
begin
  if ATag = nil then
    raise ERecorderTagError.Create('Tag cannot be nil');
  RecorderLogTagAddTrace('request', ATag);
  if FindById(ATag.Id) <> nil then
    raise ERecorderTagError.CreateFmt('Tag id already exists: %d', [ATag.Id]);
  lExisting := FindByName(ATag.Name);
  if lExisting <> nil then
  begin
    if RecorderIsDetachedTagSource(lExisting.SourceId) then
    begin
      RecorderLogTagAddTrace('remove-detached-existing', lExisting);
      RemoveTag(lExisting)
    end
    else
    begin
      RecorderLogTagAddTrace('duplicate-existing', lExisting);
      RecorderDebugLog(Format(
        '[Tags] Duplicate tag name "%s": existing id=%d source="%s" address="%s" module="%s"; new id=%d source="%s" address="%s" module="%s"',
        [ATag.Name, lExisting.Id, lExisting.SourceId, lExisting.Address,
        lExisting.ModuleType, ATag.Id, ATag.SourceId, ATag.Address,
        ATag.ModuleType]));
      raise ERecorderTagError.CreateFmt(
        'Tag name already exists: %s. Existing id=%d source="%s" address="%s" module="%s"; new id=%d source="%s" address="%s" module="%s"',
        [ATag.Name, lExisting.Id, lExisting.SourceId, lExisting.Address,
        lExisting.ModuleType, ATag.Id, ATag.SourceId, ATag.Address,
        ATag.ModuleType]);
    end;
  end;

  fTags.Add(ATag);
  ATag.fRegistry := Self;
  ATag.BindSourceResolver(fTagSourceResolver);
  Inc(fStructureRevision);
  RecorderLogTagAddTrace('added', ATag);
  Result := ATag;
end;

function TRecorderTagRegistry.FindById(AId: TRecorderTagId): TRecorderTag;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to fTags.Count - 1 do
    if GetTag(I).Id = AId then
      Exit(GetTag(I));
  I := fLoadedTagIdAliases.IndexOf(IntToStr(AId));
  if I >= 0 then
    Result := TRecorderTag(fLoadedTagIdAliases.Objects[I]);
end;

procedure TRecorderTag.QueueExternalWrite(AValue: Double);
begin
  EnterCriticalSection(fExternalWriteLock);
  try
    fExternalWriteValues[fExternalWriteRevision mod
      QWord(Length(fExternalWriteValues))] := AValue;
    Inc(fExternalWriteRevision);
  finally
    LeaveCriticalSection(fExternalWriteLock);
  end;
end;

procedure TRecorderTagRegistry.GetInputDataRevision(out ARevision: QWord);
begin
  EnterCriticalSection(fRuntimeDataLock);
  try
    ARevision := fInputDataRevision;
  finally
    LeaveCriticalSection(fRuntimeDataLock);
  end;
end;

procedure TRecorderTagRegistry.MarkInputDataUpdated;
begin
  EnterCriticalSection(fRuntimeDataLock);
  try
    Inc(fInputDataRevision);
  finally
    LeaveCriticalSection(fRuntimeDataLock);
  end;
end;

function TRecorderTag.ReadExternalWrite(var ARevision: QWord;
  out AValue: Double): Boolean;
begin
  EnterCriticalSection(fExternalWriteLock);
  try
    if ARevision > fExternalWriteRevision then
      ARevision := fExternalWriteRevision
    else if fExternalWriteRevision - ARevision >
      QWord(Length(fExternalWriteValues)) then
      ARevision := fExternalWriteRevision - QWord(Length(fExternalWriteValues));
    Result := ARevision < fExternalWriteRevision;
    if Result then
    begin
      AValue := fExternalWriteValues[ARevision mod
        QWord(Length(fExternalWriteValues))];
      Inc(ARevision);
    end;
  finally
    LeaveCriticalSection(fExternalWriteLock);
  end;
end;

function TRecorderTag.ExternalWriteCursor: QWord;
begin
  EnterCriticalSection(fExternalWriteLock);
  try
    Result := fExternalWriteRevision;
  finally
    LeaveCriticalSection(fExternalWriteLock);
  end;
end;

procedure TRecorderTag.InvalidateCalibrationScale;
begin
  fCalibrationScaleBuilt := False;
end;

function CompareTagAddress(const ALeft, ARight: string): Integer;
var
  lLeftNode, lRightNode, lLeftChannel, lRightChannel: Integer;
  lLeftNumeric, lRightNumeric: Boolean;

  function SplitAddress(const AText: string; out ANode, AChannel: Integer): Boolean;
  var
    lText, lTail: string;
    lDash, lStart: Integer;
  begin
    lText := Trim(AText);
    if Pos('185-', UpperCase(lText)) = 1 then Delete(lText, 1, 4);
    lStart := Pos('{', lText);
    if lStart > 0 then Delete(lText, lStart, 1);
    if (lText <> '') and (lText[Length(lText)] = '}') then
      Delete(lText, Length(lText), 1);
    lDash := Pos('-', lText);
    if lDash <= 0 then Exit(False);
    lTail := Copy(lText, lDash + 1, MaxInt);
    Result := TryStrToInt(Copy(lText, 1, lDash - 1), ANode) and
      TryStrToInt(lTail, AChannel);
  end;
begin
  lLeftNumeric := SplitAddress(ALeft, lLeftNode, lLeftChannel);
  lRightNumeric := SplitAddress(ARight, lRightNode, lRightChannel);
  if lLeftNumeric and lRightNumeric then
  begin
    Result := CompareValue(lLeftNode, lRightNode);
    if Result = 0 then Result := CompareValue(lLeftChannel, lRightChannel);
  end
  else if lLeftNumeric then Result := -1
  else if lRightNumeric then Result := 1
  else Result := CompareText(ALeft, ARight);
end;

function TRecorderTagRegistry.CompareDisplayTags(ATagA, ATagB: TRecorderTag): Integer;
var
  lGroupA, lGroupB: string;
begin
  case fDisplaySortField of
    rtsName: Result := CompareText(ATagA.Name, ATagB.Name);
    rtsAddress: Result := CompareTagAddress(ATagA.Address, ATagB.Address);
    rtsModuleType: Result := CompareText(ATagA.ModuleType, ATagB.ModuleType);
    rtsFrequency: Result := CompareValue(ATagA.PollFrequencyHz, ATagB.PollFrequencyHz);
    rtsUnit: Result := CompareText(ATagA.UnitName, ATagB.UnitName);
    rtsGroup:
      begin
        lGroupA := Trim(ATagA.GroupPath);
        lGroupB := Trim(ATagB.GroupPath);
        if lGroupA = '' then lGroupA := CRecorderDefaultTagGroupPath;
        if lGroupB = '' then lGroupB := CRecorderDefaultTagGroupPath;
        Result := CompareText(lGroupA, lGroupB);
      end;
    rtsDescription: Result := CompareText(ATagA.Description, ATagB.Description);
    rtsId: Result := CompareValue(ATagA.Id, ATagB.Id);
  else Result := 0;
  end;
  if Result = 0 then Result := CompareTagAddress(ATagA.Address, ATagB.Address);
  if Result = 0 then Result := CompareText(ATagA.Name, ATagB.Name);
  if Result = 0 then Result := CompareValue(ATagA.Id, ATagB.Id);
  if not fDisplaySortAscending then Result := -Result;
end;

function CompareDisplayTagPointers(AItemA, AItemB: Pointer): Integer;
begin
  Result := TRecorderTag(AItemA).OwnerRegistry.CompareDisplayTags(
    TRecorderTag(AItemA), TRecorderTag(AItemB));
end;

procedure TRecorderTagRegistry.SetDisplaySort(AField: TRecorderTagSortField;
  AAscending: Boolean);
begin
  if (fDisplaySortField = AField) and (fDisplaySortAscending = AAscending) then Exit;
  fDisplaySortField := AField;
  fDisplaySortAscending := AAscending;
  Inc(fStructureRevision);
end;

procedure TRecorderTagRegistry.GetDisplayTags(ATags: TList);
begin
  ATags.Assign(fTags);
  if fDisplaySortField <> rtsNone then ATags.Sort(@CompareDisplayTagPointers);
end;

procedure TRecorderTag.BindSourceResolver(AResolver: TRecorderTagSourceResolver);
begin
  fSourceResolver := AResolver;
end;

function TRecorderTag.GetSource: IInterface;
begin
  Result := nil;
  if Assigned(fSourceResolver) then Result := fSourceResolver(SourceId);
end;

function TRecorderTag.GetLastScale: TRecorderCalibration;
var
  I: Integer;
begin
  Result := nil;
  if (fRegistry = nil) or not ChannelCalibrationEnabled then Exit;
  for I := CalibrationNames.Count - 1 downto 0 do
    if RecorderCalibrationStepEnabled(CalibrationNames, I) then
    begin
      Result := fRegistry.FindCalibrationByName(CalibrationNames[I]);
      if Result <> nil then Exit;
    end;
end;

function TRecorderTag.GetUnits: string;
var
  lScale: TRecorderCalibration;
  lSource: IRecorderDataSource;
  lFactor: Double;
  lInfo: TRecorderUnitInfo;
begin
  lScale := GetLastScale;
  if lScale <> nil then Result := lScale.GetUnits
  else if Supports(GetSource, IRecorderDataSource, lSource) then Result := lSource.GetUnits(Self)
  else if (fRegistry <> nil) and fRegistry.TryGetTagAutoUnit(Self, Result) then
  begin
  end
  else Result := SourceUnitName;
  if Trim(Result) = '' then Result := 'б.р.';
  if not AutoUnit and (Trim(fUnitName) <> '') and
    (SameText(Result, fUnitName) or
     RecorderUnitManager.TryGetConversionFactor(Result, fUnitName, lFactor)) then
    Result := fUnitName;
  if RecorderUnitManager.TryGetUnitInfo(Result, lInfo) and
    SameText(lInfo.QuantityId, 'dimensionless') then Result := 'б.р.';
end;

procedure TRecorderTag.AddCalibrationWarning(const AText: string);
begin
  if (AText = '') or (Pos(AText, fCalibrationWarning) > 0) then Exit;
  if fCalibrationWarning <> '' then fCalibrationWarning := fCalibrationWarning + '; ';
  fCalibrationWarning := fCalibrationWarning + AText;
end;

procedure TRecorderTag.ClearCalibrationWarning;
begin
  fCalibrationWarning := '';
end;

procedure TRecorderTagRegistry.ConfigureTagSources(AResolver: TRecorderTagSourceResolver;
  AOwner: TObject);
var
  I: Integer;
begin
  { An old manager must not detach bindings installed by a replacement manager. }
  if (not Assigned(AResolver)) and (AOwner <> nil) and
    (TMethod(fTagSourceResolver).Data <> Pointer(AOwner)) then Exit;
  fTagSourceResolver := AResolver;
  for I := 0 to fTags.Count - 1 do GetTag(I).BindSourceResolver(AResolver);
end;

function TRecorderTag.PrepareUnitRequest(const AValue: string): TUnitRequest;
var
  lDataSource: IRecorderDataSource;
  lNames: TStringList;
  lSourceRequest: Boolean;
  lResolvedSource: IInterface;
  lOutput: string;
  lInfo: TRecorderUnitInfo;
  lFactor: Double;
  I: Integer;
begin
  { One selection policy for preflight and commit. This only reads metadata;
    datasource validation/setters perform the actual device-specific work. }
  Result := Default(TUnitRequest);
  Result.UnitName := Trim(AValue);
  if RecorderUnitManager.TryGetUnitInfo(Result.UnitName, lInfo) then
    Result.UnitName := lInfo.Name;
  if Result.UnitName = '' then Result.UnitName := 'б.р.';
  lResolvedSource := GetSource;
  if ChannelCalibrationEnabled then
    for I := 0 to CalibrationNames.Count - 1 do
      if RecorderCalibrationStepEnabled(CalibrationNames, I) then
        Result.ExternalDisplay := True;
  Result.ExternalDisplay := Result.ExternalDisplay and (fRegistry <> nil);
  Result.Raw := RecorderUnitManager.TryGetUnitInfo(Result.UnitName, lInfo) and
    SameText(lInfo.QuantityId, RECORDER_QUANTITY_RAW_CODE);
  lSourceRequest := not Result.ExternalDisplay or Result.Raw;
  if Supports(lResolvedSource, IRecorderDataSource, lDataSource) then
  begin
    lNames := TStringList.Create;
    try
      lDataSource.GetUnitNames(Self, lNames);
      for I := 0 to lNames.Count - 1 do
        if SameText(lNames[I], Result.UnitName) or
          RecorderUnitManager.TryGetConversionFactor(lNames[I], Result.UnitName, lFactor) then
          lSourceRequest := True;
    finally
      lNames.Free;
    end;
    if lSourceRequest then
    begin
      Result.Source := lDataSource;
      Exit;
    end;
  end;
  if Result.ExternalDisplay then
  begin
    if not fRegistry.TryGetTagAutoUnit(Self, lOutput) or
      (not SameText(lOutput, Result.UnitName) and
       not RecorderUnitManager.TryGetConversionFactor(lOutput, Result.UnitName, lFactor)) then
      raise ERecorderTagError.Create('Incompatible display unit: ' + Result.UnitName);
  end;
  if Result.ExternalDisplay or Result.Raw or (fRegistry = nil) then Exit;
  if (SourceHardwareOutputUnitName <> '') and
    not SameText(SourceHardwareOutputUnitName, Result.UnitName) and
    not RecorderUnitManager.TryGetConversionFactor(
      SourceHardwareOutputUnitName, Result.UnitName, lFactor) then
    raise ERecorderTagError.Create('Datasource cannot select unit: ' + Result.UnitName);
end;

procedure TRecorderTag.ValidateUnits(const AValue: string);
var
  lRequest: TUnitRequest;
  lSource: IRecorderDataSource;
  lError: string;
begin
  lRequest := PrepareUnitRequest(AValue);
  if not Supports(lRequest.Source, IRecorderDataSource, lSource) then Exit;
  if not lSource.CanSetUnits(Self, lRequest.UnitName, lError) then
    raise ERecorderTagError.Create(lError);
end;

procedure TRecorderTag.SetUnits(const AValue: string);
var
  lRequest: TUnitRequest;
  lSource: IRecorderDataSource;
  lError: string;
begin
  lRequest := PrepareUnitRequest(AValue);
  if Supports(lRequest.Source, IRecorderDataSource, lSource) then
  begin
    if not lSource.SetUnits(Self, lRequest.UnitName, lError) then
      raise ERecorderTagError.Create(lError);
    lSource.UpdateScales(Self);
    Exit;
  end;
  if not lRequest.ExternalDisplay and lRequest.Raw then
    HardwareCalibrationEnabled := False;
  AutoUnit := False;
  if not SameText(UnitName, lRequest.UnitName) then SetUnitName(lRequest.UnitName);
end;

procedure TRecorderTag.SetUnitName(const AValue: string);
begin
  fUnitName := Trim(AValue);
  { При активной ГХ UnitName является единицей результата, а исходная единица
    остаётся самостоятельной. Иначе ручной выбор V/mV затирал бы "код" и
    аппаратный масштаб начинал собираться от неверного входа. }
  if not ((fSourceHardwareOutputUnitName <> '') or (fHardwareCalibrationEnabled and
    (Trim(fHardwareCalibrationName) <> '')) or
    (fChannelCalibrationEnabled and (fCalibrationNames <> nil) and
    (fCalibrationNames.Count > 0))) then
    SetSourceUnitName(fUnitName);
  InvalidateCalibrationScale;
end;

procedure TRecorderTag.SetSourceUnitName(const AValue: string);
var
  lInfo: TRecorderUnitInfo;
begin
  fSourceUnitName := Trim(AValue);
  fSourceInputIsRaw := RecorderUnitManager.TryGetUnitInfo(fSourceUnitName, lInfo)
    and SameText(lInfo.QuantityId, RECORDER_QUANTITY_RAW_CODE);
  InvalidateCalibrationScale;
end;

procedure TRecorderTag.SetSourceHardwareOutputUnitName(const AValue: string);
begin
  if fSourceHardwareOutputUnitName = Trim(AValue) then Exit;
  fSourceHardwareOutputUnitName := Trim(AValue);
  InvalidateCalibrationScale;
end;

procedure TRecorderTag.SetAutoUnit(AValue: Boolean);
begin
  if fAutoUnit = AValue then
    Exit;
  fAutoUnit := AValue;
  InvalidateCalibrationScale;
end;

procedure TRecorderTag.SetEstimateSettings(
  const AValue: TRecorderTagEstimateSettings);
var
  lPortionChanged: Boolean;
begin
  EnterCriticalSection(fEstimateLock);
  try
    lPortionChanged := fEstimateSettings.PortionLength <>
      AValue.PortionLength;
    fEstimateSettings := AValue;
    if lPortionChanged then
    begin
      { Не смешиваем остаток старой порции с новым размером. Следующая оценка
        будет опубликована только после накопления полной новой порции. }
      fEstimatePortionCount := 0;
      fEstimatePortionSum := 0.0;
      fEstimatePortionSquareSum := 0.0;
    end;
  finally
    LeaveCriticalSection(fEstimateLock);
  end;
end;

procedure TRecorderTag.SetHardwareCalibrationEnabled(AValue: Boolean);
begin
  if fHardwareCalibrationEnabled = AValue then
    Exit;
  ClearRawValue;
  fHardwareCalibrationEnabled := AValue;
  InvalidateCalibrationScale;
end;

procedure TRecorderTag.SetHardwareCalibrationName(const AValue: string);
var
  lValue: string;
begin
  lValue := Trim(AValue);
  if fHardwareCalibrationName = lValue then
    Exit;
  fHardwareCalibrationName := lValue;
  InvalidateCalibrationScale;
end;

procedure TRecorderTag.SetChannelCalibrationEnabled(AValue: Boolean);
begin
  if fChannelCalibrationEnabled = AValue then
    Exit;
  fChannelCalibrationEnabled := AValue;
  InvalidateCalibrationScale;
end;

function TRecorderTagRegistry.FindByName(const AName: string): TRecorderTag;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to fTags.Count - 1 do
    if SameText(GetTag(I).Name, AName) then
      Exit(GetTag(I));
  I := fLoadedTagNameAliases.IndexOf(AName);
  if I >= 0 then
    Result := TRecorderTag(fLoadedTagNameAliases.Objects[I]);
end;

procedure TRecorderTagRegistry.RegisterLoadedTagAlias(
  AOldId: TRecorderTagId; const AOldName: string; ATarget: TRecorderTag);
var
  lIndex: Integer;
  lIdText: string;
  lName: string;
begin
  if not ContainsTag(ATarget) then
    raise ERecorderTagError.Create('Loaded tag alias target is not registered');

  if AOldId <> ATarget.Id then
  begin
    lIdText := IntToStr(AOldId);
    lIndex := fLoadedTagIdAliases.IndexOf(lIdText);
    if lIndex < 0 then
      fLoadedTagIdAliases.AddObject(lIdText, ATarget)
    else
      fLoadedTagIdAliases.Objects[lIndex] := ATarget;
  end;

  lName := Trim(AOldName);
  if (lName <> '') and not SameText(lName, ATarget.Name) then
  begin
    lIndex := fLoadedTagNameAliases.IndexOf(lName);
    if lIndex < 0 then
      fLoadedTagNameAliases.AddObject(lName, ATarget)
    else
      fLoadedTagNameAliases.Objects[lIndex] := ATarget;
  end;
end;

function TRecorderTagRegistry.ContainsTag(ATag: TRecorderTag): Boolean;
begin
  Result := (ATag <> nil) and (fTags.IndexOf(ATag) >= 0);
end;


function TRecorderTagRegistry.RenameTag(ATag: TRecorderTag; const ANewName: string): Boolean;
var
  lExisting: TRecorderTag;
  lNewName: string;
begin
  Result := False;
  if ATag = nil then
    Exit;
  lNewName := Trim(ANewName);
  if lNewName = '' then
    Exit;
  if SameText(lNewName, ATag.Name) then
    Exit(True);
  lExisting := FindByName(lNewName);
  if (lExisting <> nil) and (lExisting <> ATag) then
    raise ERecorderTagError.Create('Tag name already exists: ' + lNewName);
  if SameText(fSelectedTagName, ATag.Name) then
    fSelectedTagName := lNewName;
  ATag.Name := lNewName;
  Result := True;
end;


function TRecorderTagRegistry.FindCalibrationByName(const AName: string): TRecorderCalibration;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to fCalibrations.Count - 1 do
    if (fCalibrations[I] <> nil) and SameText(fCalibrations[I].Name, AName) then
      Exit(fCalibrations[I]);
end;

function TRecorderTagRegistry.FindCalibrationBySdbKey(
  const AKey: string): TRecorderCalibration;
var
  I: Integer;
  lKey: string;
begin
  Result := nil;
  lKey := Trim(AKey);
  if lKey = '' then
    Exit;
  for I := 0 to fCalibrations.Count - 1 do
    if (fCalibrations[I] <> nil) and
      SameText(Trim(fCalibrations[I].SdbKey), lKey) then
      Exit(fCalibrations[I]);
end;

function TRecorderTagRegistry.RemoveUnusedCalibrations: Integer;
var
  I: Integer;
  J: Integer;
  lName: string;
  lReferencedNames: TStringList;
  lTag: TRecorderTag;
begin
  Result := 0;
  lReferencedNames := TStringList.Create;
  try
    lReferencedNames.CaseSensitive := False;
    lReferencedNames.Sorted := True;
    lReferencedNames.Duplicates := dupIgnore;
    for I := 0 to TagCount - 1 do
    begin
      lTag := Tags[I];
      if lTag = nil then
        Continue;
      lName := Trim(lTag.HardwareCalibrationName);
      if lName <> '' then
        lReferencedNames.Add(lName);
      if lTag.CalibrationNames = nil then
        Continue;
      for J := 0 to lTag.CalibrationNames.Count - 1 do
      begin
        lName := Trim(lTag.CalibrationNames[J]);
        if lName <> '' then
          lReferencedNames.Add(lName);
      end;
    end;

    for I := fCalibrations.Count - 1 downto 0 do
      if (fCalibrations[I] = nil) or
        (lReferencedNames.IndexOf(Trim(fCalibrations[I].Name)) < 0) then
      begin
        fCalibrations.Delete(I);
        Inc(Result);
      end;
  finally
    lReferencedNames.Free;
  end;
end;

function TRecorderTagRegistry.CommitCalibrationEdit(ATarget,
  ADraft: TRecorderCalibration): Boolean;
var
  I: Integer;
  J: Integer;
  lExisting: TRecorderCalibration;
  lNewName: string;
  lOldName: string;
  lSdbKey: string;
  lSourceFileName: string;
  lTag: TRecorderTag;
  lSources: TInterfaceList;
  lSource: IRecorderDataSource;
begin
  Result := False;
  if (ATarget = nil) or (ADraft = nil) then
    Exit;
  lOldName := Trim(ATarget.Name);
  lSdbKey := ATarget.SdbKey;
  lSourceFileName := ATarget.SourceFileName;
  lNewName := Trim(ADraft.Name);
  if lNewName = '' then
    raise ERecorderTagError.Create('Calibration name cannot be empty');
  lExisting := FindCalibrationByName(lNewName);
  if (lExisting <> nil) and (lExisting <> ATarget) then
    raise ERecorderTagError.Create('Calibration name already exists: ' + lNewName);

  ATarget.Assign(ADraft);
  { A linked calibration remains the same source object after an in-place
    edit.  Explicit copy creation is the operation that clears this link. }
  if (ATarget.SdbKey = '') and (lSdbKey <> '') then
    ATarget.SdbKey := lSdbKey;
  if (ATarget.SourceFileName = '') and (lSourceFileName <> '') then
    ATarget.SourceFileName := lSourceFileName;
  ATarget.Name := lNewName;

  lSources := TInterfaceList.Create;
  try
  for I := 0 to TagCount - 1 do
  begin
    lTag := Tags[I];
    if lTag = nil then
      Continue;
    lTag.InvalidateCalibrationScale;
    for J := 0 to lTag.CalibrationNames.Count - 1 do
      if SameText(lTag.CalibrationNames[J], lOldName) then
        lTag.CalibrationNames[J] := lNewName;
    if SameText(lTag.HardwareCalibrationName, lOldName) then
      lTag.HardwareCalibrationName := lNewName;
    RebuildScales(lTag);
    if Supports(lTag.GetSource, IRecorderDataSource, lSource) and
      (lSources.IndexOf(lSource) < 0) then lSources.Add(lSource);
  end;
  { A current/excitation GX can affect sensor coefficients indirectly, without
    appearing in CalibrationNames. Publish one fresh plan per source only
    after every tag's cold scales have been rebuilt. }
  for I := 0 to lSources.Count - 1 do
    if Supports(lSources[I], IRecorderDataSource, lSource) then
      lSource.RefreshRuntimeTransforms;
  finally lSources.Free; end;
  Result := True;
end;

function TRecorderTagRegistry.AddCalibrationCopyForTag(ATag: TRecorderTag;
  APipelineIndex: Integer; ADraft: TRecorderCalibration): TRecorderCalibration;
var
  lBaseName: string;
  lName: string;
  lNumber: Integer;
begin
  Result := nil;
  if (ATag = nil) or (ADraft = nil) or
    (APipelineIndex < 0) or (APipelineIndex >= ATag.CalibrationNames.Count) then
    Exit;
  lBaseName := Trim(ADraft.Name);
  if lBaseName = '' then
    lBaseName := Trim(ATag.CalibrationNames[APipelineIndex]);
  if lBaseName = '' then
    lBaseName := 'ГХ';
  lName := lBaseName;
  lNumber := 2;
  while FindCalibrationByName(lName) <> nil do
  begin
    lName := lBaseName + ' (копия ' + IntToStr(lNumber) + ')';
    Inc(lNumber);
  end;

  Result := ADraft.Clone;
  Result.SdbKey := '';
  Result.Name := lName;
  fCalibrations.Add(Result);
  ATag.CalibrationNames[APipelineIndex] := lName;
end;

function TRecorderTagRegistry.FindTagHardwareCalibration(
  ATag: TRecorderTag): TRecorderCalibration;
begin
  Result := nil;
  if ATag = nil then
    Exit;
  if ATag.HardwareCalibrationEnabled and (Trim(ATag.HardwareCalibrationName) <> '') then
    Result := FindCalibrationByName(ATag.HardwareCalibrationName);
end;

function TRecorderTagRegistry.TryGetTagAutoUnit(ATag: TRecorderTag;
  out AUnitName: string): Boolean;
var
  lCalibration: TRecorderCalibration;
begin
  AUnitName := '';
  Result := False;
  if ATag = nil then
    Exit;
  lCalibration := ATag.GetLastScale;
  if (lCalibration <> nil) and (Trim(lCalibration.UnitOut) <> '') then
  begin
    AUnitName := lCalibration.GetUnits;
    Exit(True);
  end;
  if ATag.SourceHardwareOutputUnitName <> '' then
  begin
    if ATag.HardwareCalibrationEnabled then
      AUnitName := ATag.SourceHardwareOutputUnitName
    else AUnitName := 'code';
    Exit(True);
  end;
  lCalibration := FindTagHardwareCalibration(ATag);
  if (lCalibration <> nil) and (Trim(lCalibration.UnitOut) <> '') then
  begin
    AUnitName := lCalibration.GetUnits;
    Result := True;
  end;
end;

procedure TRecorderTagRegistry.SyncTagAutoUnit(ATag: TRecorderTag;
  AForce: Boolean);
var
  lUnitName: string;
begin
  if (ATag = nil) or not (ATag.AutoUnit or AForce) then
    Exit;
  if TryGetTagAutoUnit(ATag, lUnitName) then
    ATag.fUnitName := lUnitName
  else
    ATag.fUnitName := Trim(ATag.fSourceUnitName);
  ATag.InvalidateCalibrationScale;
end;

procedure TRecorderTagRegistry.RebuildSourceScales(ATag: TRecorderTag);
var
  I: Integer;
  lCalibration, lPrepared: TRecorderCalibration;
  lUnit, lResultUnit: string;
  lFactor: Double;
begin
  { Cold preparation only. Runtime follows direct calibration pointers and
    numeric conversion factors; no source/provider or calibration-name lookup. }
  ATag.fSourceStepCount := 0;
  ATag.fSourceTransformError := '';
  ATag.ClearCalibrationWarning;
  ATag.fResultScale := 1;
  ATag.fSourceFinalScale := 1;
  ATag.fCalibrationScaleLinear := True;
  if ATag.HardwareCalibrationEnabled then
    lUnit := ATag.SourceHardwareOutputUnitName
  else lUnit := 'code';
  SetLength(ATag.fSourceSteps, ATag.CalibrationNames.Count);
  if ATag.ChannelCalibrationEnabled then
    for I := 0 to ATag.CalibrationNames.Count - 1 do
    begin
      if not RecorderCalibrationStepEnabled(ATag.CalibrationNames, I) then Continue;
      lCalibration := FindCalibrationByName(ATag.CalibrationNames[I]);
      if lCalibration = nil then
      begin
        ATag.fSourceTransformError := 'Calibration not found: ' + ATag.CalibrationNames[I];
        Break;
      end;
      lPrepared := RecorderPrepareTagCalibration(ATag, lCalibration, lUnit);
      try
      lFactor := 1;
      if (Trim(lPrepared.UnitIn) <> '') and
        not SameText(lUnit, lPrepared.UnitIn) and
        not RecorderUnitManager.TryGetConversionFactor(lUnit, lPrepared.UnitIn, lFactor) then
      begin
        ATag.AddCalibrationWarning('Incompatible calibration units: ' +
          lUnit + ' -> ' + lPrepared.UnitIn);
        lFactor := 1;
      end;
      ATag.fSourceSteps[ATag.fSourceStepCount].Calibration := lCalibration;
      ATag.fSourceSteps[ATag.fSourceStepCount].InputScale := lFactor;
      ATag.fSourceSteps[ATag.fSourceStepCount].PreparedNumeric :=
        lPrepared.Kind in [rckScale, rckLinear, rckStrain];
      ATag.fSourceSteps[ATag.fSourceStepCount].PreparedScale := lPrepared.Scale;
      ATag.fSourceSteps[ATag.fSourceStepCount].PreparedOffset := 0;
      ATag.fSourceSteps[ATag.fSourceStepCount].PreparedQuadratic := 0;
      if lPrepared.Kind = rckLinear then
        ATag.fSourceSteps[ATag.fSourceStepCount].PreparedOffset := lPrepared.Offset;
      if lPrepared.Kind = rckStrain then
      begin
        ATag.fSourceSteps[ATag.fSourceStepCount].PreparedScale := lPrepared.K1;
        ATag.fSourceSteps[ATag.fSourceStepCount].PreparedOffset := lPrepared.Offset;
        ATag.fSourceSteps[ATag.fSourceStepCount].PreparedQuadratic := lPrepared.K2;
      end;
      Inc(ATag.fSourceStepCount);
      if lPrepared.Kind = rckScale then
        ATag.fResultScale := ATag.fResultScale * lFactor * lPrepared.Scale
      else ATag.fCalibrationScaleLinear := False;
      if Trim(lPrepared.UnitOut) <> '' then lUnit := Trim(lPrepared.UnitOut);
      finally lPrepared.Free; end;
    end;
  lResultUnit := lUnit;
  if ATag.AutoUnit then
    ATag.fUnitName := lResultUnit
  else if (Trim(ATag.UnitName) <> '') and not SameText(lResultUnit, ATag.UnitName) then
  begin
    lFactor := 1;
    if RecorderUnitManager.TryGetConversionFactor(lResultUnit, ATag.UnitName, lFactor) then
    begin
      ATag.fSourceFinalScale := lFactor;
      ATag.fResultScale := ATag.fResultScale * lFactor;
    end
    else
    begin
      ATag.AddCalibrationWarning('Incompatible output units: ' + lResultUnit +
        ' -> ' + ATag.UnitName);
      ATag.fUnitName := lResultUnit;
    end;
  end;
  ATag.fCalibrationScaleBuilt := True;
end;

procedure TRecorderTagRegistry.ValidateTagSourceOutput(ATag: TRecorderTag);
begin
  if ATag = nil then Exit;
  RebuildScales(ATag);
  if ATag.fSourceTransformError <> '' then
    raise ERecorderTagError.Create(ATag.fSourceTransformError);
end;

function TRecorderTagRegistry.TransformTagSourceOutput(ATag: TRecorderTag;
  AValue: Double): Double;
var
  I: Integer;
begin
  if ATag = nil then Exit(AValue);
  RebuildScales(ATag);
  if ATag.SourceHardwareOutputUnitName = '' then
    raise ERecorderTagError.Create('Source hardware-stage boundary is not configured');
  if ATag.fSourceTransformError <> '' then
    raise ERecorderTagError.Create(ATag.fSourceTransformError);
  if ATag.fCalibrationScaleLinear and not CalibrationCaptureActive(ATag) then
    Exit(AValue * ATag.fResultScale);
  Result := AValue;
  CaptureCalibrationValue(ATag, Result);
  for I := 0 to ATag.fSourceStepCount - 1 do
    if ATag.fSourceSteps[I].PreparedNumeric then
    begin
      Result := Result * ATag.fSourceSteps[I].InputScale;
      Result := ATag.fSourceSteps[I].PreparedOffset +
        Result * ATag.fSourceSteps[I].PreparedScale +
        ATag.fSourceSteps[I].PreparedQuadratic * Result * Result;
    end
    else
      Result := ATag.fSourceSteps[I].Calibration.Transform(
        Result * ATag.fSourceSteps[I].InputScale);
  Result := Result * ATag.fSourceFinalScale;
end;

procedure TRecorderTagRegistry.TransformTagSourceBlock(ATag: TRecorderTag;
  var AValues: TRecorderDoubleArray; ACount: Integer);
var
  I: Integer;
begin
  if (ATag = nil) or (ACount < 0) or (ACount > Length(AValues)) then
    raise ERecorderTagError.Create('Invalid source output block');
  RebuildScales(ATag);
  if ATag.SourceHardwareOutputUnitName = '' then
    raise ERecorderTagError.Create('Source hardware-stage boundary is not configured');
  if ATag.fSourceTransformError <> '' then
    raise ERecorderTagError.Create(ATag.fSourceTransformError);
  if ATag.fCalibrationScaleLinear and not CalibrationCaptureActive(ATag) then
    for I := 0 to ACount - 1 do AValues[I] := AValues[I] * ATag.fResultScale
  else
    for I := 0 to ACount - 1 do
      AValues[I] := TransformTagSourceOutput(ATag, AValues[I]);
end;

procedure TRecorderTagRegistry.RebuildScales(ATag: TRecorderTag);
var
  I: Integer;
  lCalibration, lPrepared: TRecorderCalibration;
  lConversion: Double;
  lCurrentUnit: string;
  lResultUnit: string;
  lAutoUnit: string;

  function TryInputConversion(ACalibration: TRecorderCalibration;
    out AFactor: Double): Boolean;
  begin
    AFactor := 1.0;
    Result := True;
    if (ACalibration = nil) or (lCurrentUnit = '') or
      (Trim(ACalibration.UnitIn) = '') or
      SameText(lCurrentUnit, Trim(ACalibration.UnitIn)) then
      Exit;
    Result := RecorderUnitManager.TryGetConversionFactor(lCurrentUnit,
      ACalibration.UnitIn, AFactor);
    if not Result then
    begin
      ATag.AddCalibrationWarning('Incompatible calibration units: ' +
        lCurrentUnit + ' -> ' + ACalibration.UnitIn);
      AFactor := 1;
      Result := True;
    end;
  end;
begin
  if (ATag = nil) or ATag.fCalibrationScaleBuilt then
    Exit;
  if ATag.fSourceHardwareOutputUnitName <> '' then
  begin
    RebuildSourceScales(ATag);
    Exit;
  end;
  ATag.fHardwareScale := 1.0;
  ATag.ClearCalibrationWarning;
  ATag.fSourceTransformError := '';
  ATag.fSourceStepCount := 0;
  ATag.fSourceFinalScale := 1;
  ATag.fPreparedHardwareCalibration := nil;
  ATag.fPreparedHardwareInputScale := 1;
  SetLength(ATag.fSourceSteps, ATag.CalibrationNames.Count);
  ATag.fResultScale := 1.0;
  ATag.fCalibrationScaleLinear := True;
  lCurrentUnit := Trim(ATag.fSourceUnitName);
  if lCurrentUnit = '' then
    lCurrentUnit := Trim(ATag.fUnitName);

  lCalibration := FindTagHardwareCalibration(ATag);
  if (lCalibration = nil) and ATag.HardwareCalibrationEnabled and
    (Trim(ATag.HardwareCalibrationName) <> '') then
    ATag.fSourceTransformError := 'Calibration not found: ' + ATag.HardwareCalibrationName;
  if lCalibration <> nil then
  begin
    TryInputConversion(lCalibration, lConversion);
    ATag.fPreparedHardwareCalibration := lCalibration;
    ATag.fPreparedHardwareInputScale := lConversion;
    if lCalibration.Kind <> rckScale then
      ATag.fCalibrationScaleLinear := False
    else
    begin
      ATag.fHardwareScale := lConversion * lCalibration.Scale;
      ATag.fResultScale := ATag.fResultScale * ATag.fHardwareScale;
    end;
    if Trim(lCalibration.UnitOut) <> '' then lCurrentUnit := Trim(lCalibration.UnitOut);
  end;

  if ATag.ChannelCalibrationEnabled and (ATag.CalibrationNames <> nil) then
    for I := 0 to ATag.CalibrationNames.Count - 1 do
    begin
      if not RecorderCalibrationStepEnabled(ATag.CalibrationNames, I) then
        Continue;
      lCalibration := FindCalibrationByName(ATag.CalibrationNames[I]);
      if lCalibration = nil then
      begin
        ATag.fSourceTransformError := 'Calibration not found: ' + ATag.CalibrationNames[I];
        Break;
      end;
      lPrepared := RecorderPrepareTagCalibration(ATag, lCalibration, lCurrentUnit);
      try
      TryInputConversion(lPrepared, lConversion);
      ATag.fSourceSteps[ATag.fSourceStepCount].Calibration := lCalibration;
      ATag.fSourceSteps[ATag.fSourceStepCount].InputScale := lConversion;
      ATag.fSourceSteps[ATag.fSourceStepCount].PreparedNumeric :=
        lPrepared.Kind in [rckScale, rckLinear, rckStrain];
      ATag.fSourceSteps[ATag.fSourceStepCount].PreparedScale := lPrepared.Scale;
      ATag.fSourceSteps[ATag.fSourceStepCount].PreparedOffset := 0;
      ATag.fSourceSteps[ATag.fSourceStepCount].PreparedQuadratic := 0;
      if lPrepared.Kind = rckLinear then
        ATag.fSourceSteps[ATag.fSourceStepCount].PreparedOffset := lPrepared.Offset;
      if lPrepared.Kind = rckStrain then
      begin
        ATag.fSourceSteps[ATag.fSourceStepCount].PreparedScale := lPrepared.K1;
        ATag.fSourceSteps[ATag.fSourceStepCount].PreparedOffset := lPrepared.Offset;
        ATag.fSourceSteps[ATag.fSourceStepCount].PreparedQuadratic := lPrepared.K2;
      end;
      Inc(ATag.fSourceStepCount);
      if lPrepared.Kind <> rckScale then ATag.fCalibrationScaleLinear := False
      else ATag.fResultScale := ATag.fResultScale * lConversion * lPrepared.Scale;
      if Trim(lPrepared.UnitOut) <> '' then lCurrentUnit := Trim(lPrepared.UnitOut);
      finally lPrepared.Free; end;
    end;

  { AutoUnit управляет только выбранной единицей результата. Сама цепочка ГХ
    определяется исключительно флагами Hardware/ChannelCalibrationEnabled.
    Для ручной совместимой единицы добавляем конечный переход в уже свёрнутый
    коэффициент (например, V -> mV), не пересчитывая pipeline в runtime. }
  lResultUnit := lCurrentUnit;
  { TryGetTagAutoUnit также возвращает UnitOut нелинейной последней ступени,
    которую линейный свёртыватель намеренно не обходит. }
  if TryGetTagAutoUnit(ATag, lAutoUnit) then
    lResultUnit := lAutoUnit;
  if ATag.AutoUnit then
    ATag.fUnitName := lResultUnit
  else if (lResultUnit <> '') and
    (Trim(ATag.fUnitName) <> '') and
    not SameText(lResultUnit, Trim(ATag.fUnitName)) then
  begin
    if RecorderUnitManager.TryGetConversionFactor(lResultUnit,
      ATag.fUnitName, lConversion) then
    begin
      ATag.fSourceFinalScale := lConversion;
      ATag.fResultScale := ATag.fResultScale * lConversion;
    end
    else
    begin
      ATag.AddCalibrationWarning('Incompatible output units: ' + lResultUnit +
        ' -> ' + ATag.UnitName);
      ATag.fUnitName := lResultUnit;
    end;
  end;
  ATag.fCalibrationScaleBuilt := True;
end;

function TRecorderTagRegistry.FindTagThermocoupleCalibration(
  ATag: TRecorderTag): TRecorderCalibration;
var
  I: Integer;
  lName: string;
begin
  Result := nil;
  if (ATag = nil) or (not ATag.ChannelCalibrationEnabled) or
    (ATag.CalibrationNames = nil) then
    Exit;
  for I := 0 to ATag.CalibrationNames.Count - 1 do
  begin
    if not RecorderCalibrationStepEnabled(ATag.CalibrationNames, I) then
      Continue;
    lName := Trim(ATag.CalibrationNames[I]);
    if StartsText('TC ', lName) then
      Exit(FindCalibrationByName(lName));
  end;
end;

function TRecorderTagRegistry.TransformTagHardwareValue(ATag: TRecorderTag;
  AValue: Double): Double;
var
  lCalibration: TRecorderCalibration;
begin
  Result := AValue;
  if ATag = nil then
    Exit;
  RebuildScales(ATag);
  if ATag.fSourceTransformError <> '' then
    raise ERecorderTagError.Create(ATag.fSourceTransformError);
  if ATag.fCalibrationScaleLinear and (ATag.SourceHardwareOutputUnitName = '') then
    Exit(AValue * ATag.fHardwareScale);
  if ATag.SourceHardwareOutputUnitName <> '' then
  begin
    { Source-owned hardware stage is not part of the generic prepared plan. }
    lCalibration := FindTagHardwareCalibration(ATag);
    if lCalibration <> nil then Result := lCalibration.Transform(Result);
    Exit(Result);
  end;
  if ATag.fPreparedHardwareCalibration <> nil then
    Result := ATag.fPreparedHardwareCalibration.Transform(
      Result * ATag.fPreparedHardwareInputScale);
end;

function TRecorderTagRegistry.TransformTagThermocoupleValue(ATag: TRecorderTag;
  AValue: Double): Double;
var
  lCalibration: TRecorderCalibration;
begin
  Result := AValue;
  if ATag = nil then
    Exit;
  lCalibration := FindTagThermocoupleCalibration(ATag);
  if lCalibration <> nil then
    Result := lCalibration.Transform(Result);
end;

function TRecorderTagRegistry.InvertTagThermocoupleValue(ATag: TRecorderTag;
  ATemperatureC: Double; out AMillivolts: Double): Boolean;
var
  I: Integer;
  lCalibration: TRecorderCalibration;
  lHi: Double;
  lLo: Double;
  lMid: Double;
  lMidValue: Double;
  lReverse: Boolean;
begin
  Result := False;
  AMillivolts := 0.0;
  lCalibration := FindTagThermocoupleCalibration(ATag);
  if lCalibration = nil then
    Exit;

  lLo := CTagThermocoupleInverseMinMv;
  lHi := CTagThermocoupleInverseMaxMv;
  lReverse := lCalibration.Transform(lLo) > lCalibration.Transform(lHi);
  for I := 0 to CTagThermocoupleInverseIterations - 1 do
  begin
    lMid := (lLo + lHi) * 0.5;
    lMidValue := lCalibration.Transform(lMid);
    if (lMidValue < ATemperatureC) xor lReverse then
      lLo := lMid
    else
      lHi := lMid;
  end;
  AMillivolts := (lLo + lHi) * 0.5;
  Result := True;
end;

function TRecorderTagRegistry.TransformTagValue(ATag: TRecorderTag; AValue: Double): Double;
var
  I: Integer;
begin
  if ATag <> nil then
  begin
    RebuildScales(ATag);
    if ATag.fSourceTransformError <> '' then
      raise ERecorderTagError.Create(ATag.fSourceTransformError);
    if ATag.SourceHardwareOutputUnitName <> '' then
      Exit(TransformTagSourceOutput(ATag, AValue));
    if ATag.fCalibrationScaleLinear and not CalibrationCaptureActive(ATag) then
      Exit(AValue * ATag.fResultScale);
  end;
  if ATag = nil then
    Exit(AValue);
  Result := AValue;
  if ATag.fPreparedHardwareCalibration <> nil then
    Result := ATag.fPreparedHardwareCalibration.Transform(
      Result * ATag.fPreparedHardwareInputScale);
  { Интерактивная градуировка видит только вход канальной цепочки. Обычный
    runtime не платит за снимки и вычисления; активен лишь короткий append в
    заранее выделенный буфер одной выбранной сессии. }
  CaptureCalibrationValue(ATag, Result);
  for I := 0 to ATag.fSourceStepCount - 1 do
    if ATag.fSourceSteps[I].PreparedNumeric then
    begin
      Result := Result * ATag.fSourceSteps[I].InputScale;
      Result := ATag.fSourceSteps[I].PreparedOffset +
        Result * ATag.fSourceSteps[I].PreparedScale +
        ATag.fSourceSteps[I].PreparedQuadratic * Result * Result;
    end
    else
      Result := ATag.fSourceSteps[I].Calibration.Transform(
        Result * ATag.fSourceSteps[I].InputScale);
  Result := Result * ATag.fSourceFinalScale;
end;

function TRecorderTagRegistry.CalibrationCaptureActive(
  ATag: TRecorderTag): Boolean;
begin
  Result := (ATag <> nil) and (fCalibrationCaptureTag = ATag);
end;

procedure TRecorderTagRegistry.CaptureCalibrationValue(ATag: TRecorderTag;
  AValue: Double);
begin
  if not CalibrationCaptureActive(ATag) then
    Exit;
  EnterCriticalSection(fCalibrationCaptureLock);
  try
    if (fCalibrationCaptureTag = ATag) and
      (fCalibrationCaptureCount < Length(fCalibrationCaptureValues)) then
    begin
      fCalibrationCaptureValues[fCalibrationCaptureCount] := AValue;
      Inc(fCalibrationCaptureCount);
    end;
  finally
    LeaveCriticalSection(fCalibrationCaptureLock);
  end;
end;

procedure TRecorderTagRegistry.BeginCalibrationCapture(ATag: TRecorderTag;
  ADurationSec: Double);
var
  lCapacity: Integer;
begin
  if (ATag = nil) or not ContainsTag(ATag) then
    raise ERecorderTagError.Create('Calibration capture tag is not registered');
  if ADurationSec <= 0 then
    ADurationSec := 1.0;
  lCapacity := Max(32, Ceil(Max(1.0, ATag.PollFrequencyHz) *
    ADurationSec * 1.25));
  EnterCriticalSection(fCalibrationCaptureLock);
  try
    fCalibrationCaptureTag := nil;
    SetLength(fCalibrationCaptureValues, lCapacity);
    fCalibrationCaptureCount := 0;
    fCalibrationCaptureTag := ATag;
  finally
    LeaveCriticalSection(fCalibrationCaptureLock);
  end;
end;

function TRecorderTagRegistry.EnsureCalibrationData(ATag: TRecorderTag;
  out AStartedByCalibration: Boolean; out AError: string): Boolean;
begin
  AStartedByCalibration := False;
  AError := '';
  if not ContainsTag(ATag) then
  begin
    AError := 'Выбранный тег больше не зарегистрирован.';
    Exit(False);
  end;
  if not Assigned(fOnEnsureCalibrationData) then
  begin
    AError := 'Запуск просмотра для градуировки недоступен.';
    Exit(False);
  end;
  Result := fOnEnsureCalibrationData(ATag, AStartedByCalibration, AError);
  if (not Result) and (Trim(AError) = '') then
    AError := 'Не удалось запустить просмотр данных.';
end;

procedure TRecorderTagRegistry.ReleaseCalibrationData(ATag: TRecorderTag);
begin
  if ContainsTag(ATag) and Assigned(fOnReleaseCalibrationData) then
    fOnReleaseCalibrationData(ATag);
end;

function TRecorderTagRegistry.CalibrationCaptureSampleCount(
  ATag: TRecorderTag): Integer;
begin
  Result := 0;
  EnterCriticalSection(fCalibrationCaptureLock);
  try
    if (ATag <> nil) and (fCalibrationCaptureTag = ATag) then
      Result := fCalibrationCaptureCount;
  finally
    LeaveCriticalSection(fCalibrationCaptureLock);
  end;
end;

function TRecorderTagRegistry.FinishCalibrationCapture(ATag: TRecorderTag;
  out ASnapshot: TRecorderSignalSnapshot): Boolean;
var
  I: Integer;
begin
  ASnapshot.Count := 0;
  SetLength(ASnapshot.Times, 0);
  SetLength(ASnapshot.Values, 0);
  EnterCriticalSection(fCalibrationCaptureLock);
  try
    Result := (ATag <> nil) and (fCalibrationCaptureTag = ATag) and
      (fCalibrationCaptureCount > 0);
    fCalibrationCaptureTag := nil;
    if Result then
    begin
      ASnapshot.Count := fCalibrationCaptureCount;
      SetLength(ASnapshot.Times, ASnapshot.Count);
      SetLength(ASnapshot.Values, ASnapshot.Count);
      for I := 0 to ASnapshot.Count - 1 do
      begin
        ASnapshot.Times[I] := I;
        ASnapshot.Values[I] := fCalibrationCaptureValues[I];
      end;
    end;
    fCalibrationCaptureCount := 0;
  finally
    LeaveCriticalSection(fCalibrationCaptureLock);
  end;
end;

procedure TRecorderTagRegistry.CancelCalibrationCapture(ATag: TRecorderTag);
begin
  EnterCriticalSection(fCalibrationCaptureLock);
  try
    if (ATag = nil) or (fCalibrationCaptureTag = ATag) then
    begin
      fCalibrationCaptureTag := nil;
      fCalibrationCaptureCount := 0;
    end;
  finally
    LeaveCriticalSection(fCalibrationCaptureLock);
  end;
end;
procedure TRecorderTagRegistry.RegisterActiveSource(const ASourceId: string);
var
  lSourceId: string;
begin
  lSourceId := Trim(ASourceId);
  if lSourceId = '' then
    Exit;
  if fActiveSourceIds.IndexOf(lSourceId) < 0 then
    fActiveSourceIds.Add(lSourceId);
end;

procedure TRecorderTagRegistry.UnregisterActiveSource(const ASourceId: string);
var
  lIndex: Integer;
begin
  lIndex := fActiveSourceIds.IndexOf(Trim(ASourceId));
  if lIndex >= 0 then
    fActiveSourceIds.Delete(lIndex);
end;

procedure TRecorderTagRegistry.ClearActiveSources;
begin
  fActiveSourceIds.Clear;
end;

function RecorderNormalizeTagSourceId(const ASourceId: string): string;
begin
  Result := Trim(ASourceId);
  if Pos(CDetachedTagSourcePrefix, Result) = 1 then
    Result := Trim(Copy(Result, Length(CDetachedTagSourcePrefix) + 1, MaxInt));
end;

function RecorderIsDetachedTagSource(const ASourceId: string): Boolean;
begin
  Result := Pos(CDetachedTagSourcePrefix, Trim(ASourceId)) = 1;
end;

function RecorderIsVirtualTagSource(const ASourceId: string): Boolean;
begin
  Result := Pos(CMeraTagSourcePrefix, RecorderNormalizeTagSourceId(ASourceId)) = 1;
end;

function RecorderIsHardwareTagSource(const ASourceId: string): Boolean;
var
  lSourceId: string;
begin
  lSourceId := RecorderNormalizeTagSourceId(ASourceId);
  Result := (lSourceId <> '') and
    (not RecorderIsDetachedTagSource(ASourceId)) and
    (not RecorderIsVirtualTagSource(lSourceId)) and
    (not SameText(lSourceId, 'manual')) and
    (not SameText(lSourceId, 'debug.diagnostics'));
end;

function RecorderHardwareTreeShowsSourceId(const ASourceId: string): Boolean;
var
  lNorm: string;
begin
  lNorm := RecorderNormalizeTagSourceId(ASourceId);
  if lNorm = '' then
    Exit(False);
  Result := RecorderIsVirtualTagSource(lNorm) or RecorderIsHardwareTagSource(lNorm);
end;

function RecorderTagSourceIsVisible(ARegistry: TRecorderTagRegistry;
  ATag: TRecorderTag): Boolean;
var
  lPath: string;
  lSourceId: string;
begin
  Result := ATag <> nil;
  if not Result then
    Exit;
  if RecorderIsDetachedTagSource(ATag.SourceId) then
    Exit(False);
  { Explicit operator disable overrides cached link/activity, virtual flags
    and an existing MERA file. Keep the tags/configuration, hide their views. }
  if (ARegistry <> nil) and not RecorderConfiguredDataSourceEnabled(ARegistry,
    ATag.SourceId) then Exit(False);
  { Виртуальность задаётся явно при создании тега. Такой тег не должен
    исчезать из представлений только потому, что его SourceId не является
    зарегистрированным аппаратным источником. }
  if ATag.IsVirtual then
    Exit(True);
  if ARegistry = nil then
    Exit;

  lSourceId := RecorderNormalizeTagSourceId(ATag.SourceId);
  if lSourceId = '' then
    Exit;
  if RecorderIsVirtualTagSource(lSourceId) then
  begin
    if ARegistry.IsSourceActive(lSourceId) then
      Exit(True);
    lPath := Trim(Copy(lSourceId, Length(CMeraTagSourcePrefix) + 1, MaxInt));
    Result := (lPath <> '') and
      (FileExists(lPath) or FileExists(ExpandFileName(lPath)));
    Exit;
  end;
  if RecorderIsHardwareTagSource(lSourceId) then
    Result := ARegistry.IsSourceActive(lSourceId);
end;

procedure TRecorderTagRegistry.RefreshActiveSourcesFromTags;
var
  I: Integer;
  lSourceId: string;
  lTag: TRecorderTag;
begin
  ClearActiveSources;
  RegisterActiveSource('manual');
  RegisterActiveSource('debug.diagnostics');
  for I := 0 to TagCount - 1 do
  begin
    lTag := Tags[I];
    if RecorderIsDetachedTagSource(lTag.SourceId) then
      Continue;
    lSourceId := Trim(lTag.SourceId);
    if lSourceId = '' then
      Continue;
    if Pos(CMeraTagSourcePrefix, lSourceId) = 1 then
      RegisterActiveSource(lSourceId);
  end;
end;

function TRecorderTagRegistry.IsSourceActive(const ASourceId: string): Boolean;
var
  lSourceId,s: string;
  ind:integer;
begin
  lSourceId := Trim(ASourceId);
  ind:=fActiveSourceIds.IndexOf(lSourceId);
  if ind>=0 then
    s:=fActiveSourceIds.Strings[ind];
  Result := (lSourceId = '') or (ind >= 0);
end;

procedure TRecorderTagRegistry.PublishValue(const ATagName: string; ATimeSec,
  AValue: Double);
var
  lTag: TRecorderTag;
begin
  lTag := FindByName(ATagName);
  if lTag = nil then
    raise ERecorderTagError.CreateFmt('Tag not found: %s', [ATagName]);
  PublishValue(lTag, ATimeSec, AValue);
end;

procedure TRecorderTagRegistry.PublishValue(ATag: TRecorderTag; ATimeSec,
  AValue: Double);
begin
  PublishValueInternal(ATag, ATimeSec, AValue, True);
end;

procedure TRecorderTagRegistry.PublishValueInternal(ATag: TRecorderTag;
  ATimeSec, AValue: Double; AIsInput: Boolean);
var
  lEvent: TRecorderEvent;
  lEventData: TRecorderTagUpdateEventData;
  lValue: Double;
begin
  if ATag = nil then
    raise ERecorderTagError.Create('Tag is nil');
  if not ContainsTag(ATag) then
    Exit;

  ATimeSec := ResolvePublishTime(ATimeSec);
  if (ATag.SourceHardwareOutputUnitName = '') and ATag.fSourceInputIsRaw then
    ATag.StageRawValue(ATimeSec, AValue);
  lValue := TransformTagValue(ATag, AValue);
  ATag.AddSample(ATimeSec, lValue);
  MarkRuntimeDataUpdated(ATag, ATimeSec);
  if AIsInput then MarkInputDataUpdated;

  if Assigned(fOnValuePublished) then
    fOnValuePublished(fValuePublishedTarget, ATag, ATimeSec, lValue);
  if Assigned(fOnAlarmValuePublished) then
    fOnAlarmValuePublished(fAlarmValuePublishedTarget, ATag, ATimeSec, lValue);

  if fEventBus <> nil then
  begin
    lEventData := TRecorderTagUpdateEventData.Create(ATag, ATimeSec, lValue);
    try
      lEvent := TRecorderEventBus.MakeEvent(rceDataUpdated, Self, ATag.Name,
        ATag.TextValue, 1, lEventData);
      fEventBus.Publish(lEvent);
    finally
      lEventData.Free;
    end;
  end;
end;

procedure TRecorderTagRegistry.SetBlockPublishedHandler(ATarget: TObject;
  AHandler: TRecorderTagBlockPublishedEvent);
begin
  fBlockPublishedTarget := ATarget;
  fOnBlockPublished := AHandler;
end;

procedure TRecorderTagRegistry.SetValuePublishedHandler(ATarget: TObject;
  AHandler: TRecorderTagValuePublishedEvent);
begin
  fValuePublishedTarget := ATarget;
  fOnValuePublished := AHandler;
end;

procedure TRecorderTagRegistry.SetAlarmValuePublishedHandler(ATarget: TObject;
  AHandler: TRecorderTagValuePublishedEvent);
begin
  fAlarmValuePublishedTarget := ATarget;
  fOnAlarmValuePublished := AHandler;
end;

procedure TRecorderTagRegistry.AddBlockSamples(const ATagName: string;
  const ATimes, AValues: array of Double; ACount: Integer;
  AValuesAlreadyTransformed: Boolean);
var
  lTag: TRecorderTag;
begin
  lTag := FindByName(ATagName);
  if lTag = nil then
    raise ERecorderTagError.CreateFmt('Tag not found: %s', [ATagName]);
  AddBlockSamples(lTag, ATimes, AValues, ACount, AValuesAlreadyTransformed);
end;

procedure TRecorderTagRegistry.AddBlockSamples(ATag: TRecorderTag;
  const ATimes, AValues: array of Double; ACount: Integer;
  AValuesAlreadyTransformed: Boolean);
var
  lValues: TRecorderDoubleArray;
  I: Integer;
begin
  if ACount <= 0 then
    Exit;
  if (ACount > Length(ATimes)) or (ACount > Length(AValues)) then
    raise ERecorderTagError.Create('Publish block count exceeds data length');

  if ATag = nil then
    raise ERecorderTagError.Create('Tag is nil');
  if not ContainsTag(ATag) then
    Exit;

  if AValuesAlreadyTransformed then
    ATag.AddSamples(ATimes, AValues, ACount)
  else
  begin
    if (ATag.SourceHardwareOutputUnitName = '') and ATag.fSourceInputIsRaw then
      ATag.StageRawValue(ATimes[ACount - 1], AValues[ACount - 1]);
    SetLength(lValues, ACount);
    for I := 0 to ACount - 1 do
      lValues[I] := TransformTagValue(ATag, AValues[I]);
    ATag.AddSamples(ATimes, lValues, ACount);
  end;
  MarkRuntimeDataUpdated(ATag, ATimes[ACount - 1]);
  MarkInputDataUpdated;
end;

procedure TRecorderTagRegistry.PublishValue(const ATagName: string;
  AValue: Double);
begin
  PublishValue(ATagName, 0.0, AValue);
end;

procedure TRecorderTagRegistry.PublishValue(ATag: TRecorderTag; AValue: Double);
begin
  PublishValue(ATag, 0.0, AValue);
end;

procedure TRecorderTagRegistry.SetSqlBlockPublishedHandler(ATarget: TObject;
  AHandler: TRecorderTagSqlBlockPublishedEvent);
begin
  fSqlBlockPublishedTarget := ATarget;
  fOnSqlBlockPublished := AHandler;
end;

procedure TRecorderTagRegistry.PublishExternalValue(const ATagName: string;
  AValue: Double);
var
  lTag: TRecorderTag;
begin
  lTag := FindByName(ATagName);
  if lTag = nil then
    raise ERecorderTagError.CreateFmt('Tag not found: %s', [ATagName]);
  PublishExternalValue(lTag, AValue);
end;

procedure TRecorderTagRegistry.PublishExternalValue(ATag: TRecorderTag;
  AValue: Double);
begin
  if (ATag = nil) or not ATag.ExternalWriteAllowed then Exit;
  BeginExternalWriteBatch;
  try
    PublishValueInternal(ATag, 0.0, AValue, False);
    ATag.QueueExternalWrite(AValue);
  finally
    EndExternalWriteBatch;
  end;
end;

procedure TRecorderTagRegistry.BeginExternalWriteBatch;
begin
  EnterCriticalSection(fExternalWriteBatchLock);
end;

procedure TRecorderTagRegistry.EndExternalWriteBatch;
begin
  LeaveCriticalSection(fExternalWriteBatchLock);
end;

function TRecorderTagRegistry.ResolvePublishTime(ATimeSec: Double): Double;
begin
  if ATimeSec > 0 then Exit(ATimeSec);
  if fTimeSystem <> nil then
    Result := fTimeSystem.Snapshot.ElapsedSec
  else
    Result := (GetTickCount64 - fFallbackStartTickMs) / 1000.0;
end;

procedure TRecorderTagRegistry.NotifyBlockTail(const ATagName: string;
  ATimeSec, AValue: Double);
var
  lTag: TRecorderTag;
begin
  lTag := FindByName(ATagName);
  if lTag = nil then
    raise ERecorderTagError.CreateFmt('Tag not found: %s', [ATagName]);
  if Assigned(fOnAlarmValuePublished) then
    fOnAlarmValuePublished(fAlarmValuePublishedTarget, lTag, ATimeSec, AValue);
end;

procedure TRecorderTagRegistry.PublishBlockNotifications(const ATagName: string);
var
  lTag: TRecorderTag;
begin
  lTag := FindByName(ATagName);
  PublishBlockNotifications(lTag);
end;

procedure TRecorderTagRegistry.PublishBlockNotifications(ATag: TRecorderTag);
var
  lSnapshot: TRecorderSignalSnapshot;
begin
  if ATag = nil then
    Exit;
  lSnapshot := ATag.LastBlockSnapshot;
  PublishBlockNotifications(ATag, lSnapshot.Times, lSnapshot.Values,
    lSnapshot.Count);
end;

procedure TRecorderTagRegistry.PublishBlockNotifications(ATag: TRecorderTag;
  const ATimes, AValues: array of Double; ACount: Integer);
var
  lEvent: TRecorderEvent;
  lEventData: TRecorderTagUpdateEventData;
begin
  if (ATag = nil) or (ACount <= 0) or (ACount > Length(ATimes)) or
    (ACount > Length(AValues)) then
    Exit;
  { SQL persistence is the first block consumer. Algorithm and alarm handlers
    are allowed to do substantially more work and must not delay or suppress
    the measurement that has already been accepted into the tag buffer. }
  if Assigned(fOnSqlBlockPublished) then
    try
      fOnSqlBlockPublished(fSqlBlockPublishedTarget, ATag,
        ATimes[ACount - 1], AValues[ACount - 1]);
    except
      on E: Exception do
        RecorderDebugLog(Format(
          '[Tags] SQL block consumer failed for %s: %s: %s',
          [ATag.Name, E.ClassName, E.Message]));
    end;
  if Assigned(fOnBlockPublished) then
    try
      fOnBlockPublished(fBlockPublishedTarget, ATag.Name, ATimes, AValues,
        ACount);
    except
      on E: Exception do
        RecorderDebugLog(Format(
          '[Tags] block consumer failed for %s: %s: %s',
          [ATag.Name, E.ClassName, E.Message]));
    end;
  if Assigned(fOnAlarmValuePublished) then
    try
      fOnAlarmValuePublished(fAlarmValuePublishedTarget, ATag,
        ATimes[ACount - 1], AValues[ACount - 1]);
    except
      on E: Exception do
        RecorderDebugLog(Format(
          '[Tags] alarm consumer failed for %s: %s: %s',
          [ATag.Name, E.ClassName, E.Message]));
    end;
  { Для медленных потребителей публикуется только хвост блока. Сами массивы
    остаются в буфере тега, поэтому acquisition-путь не получает лишнего копирования. }
  if fEventBus <> nil then
  begin
    lEventData := TRecorderTagUpdateEventData.CreateBlockTailNotify(ATag,
      ATimes[ACount - 1], AValues[ACount - 1]);
    try
      lEvent := TRecorderEventBus.MakeEvent(rceDataUpdated, Self, ATag.Name,
        ATag.TextValue, 1, lEventData);
      try
        fEventBus.Publish(lEvent);
      except
        on E: Exception do
          RecorderDebugLog(Format(
            '[Tags] event consumer failed for %s: %s: %s',
            [ATag.Name, E.ClassName, E.Message]));
      end;
    finally
      lEventData.Free;
    end;
  end;
  { Массивы измерений через EventBus не передаются. Потребители по своему
    настраиваемому периоду читают непрочитанный хвост кольца по курсору. }
end;

procedure TRecorderTagRegistry.PublishBlock(const ATagName: string; const ATimes,
  AValues: array of Double; ACount: Integer; AValuesAlreadyTransformed: Boolean);
var
  lTag: TRecorderTag;
begin
  lTag := FindByName(ATagName);
  if lTag = nil then
    raise ERecorderTagError.CreateFmt('Tag not found: %s', [ATagName]);
  PublishBlock(lTag, ATimes, AValues, ACount, AValuesAlreadyTransformed);
end;

procedure TRecorderTagRegistry.PublishBlock(ATag: TRecorderTag;
  const ATimes, AValues: array of Double; ACount: Integer;
  AValuesAlreadyTransformed: Boolean);
var
  I: Integer;
  lValues: TRecorderDoubleArray;
begin
  if ACount <= 0 then Exit;
  if ATag = nil then
    raise ERecorderTagError.Create('Tag is required for block publication');
  if AValuesAlreadyTransformed then
    ATag.AddSamples(ATimes, AValues, ACount)
  else
  begin
    SetLength(lValues, ACount);
    for I := 0 to ACount - 1 do
      lValues[I] := TransformTagValue(ATag, AValues[I]);
    ATag.AddSamples(ATimes, lValues, ACount);
  end;
  MarkRuntimeDataUpdated(ATag, ATimes[ACount - 1]);
  MarkInputDataUpdated;
  // This method is in the acquisition hot path. Per-tag disk logging turns a
  // 48-channel hardware block into dozens of synchronous writes and can delay
  // the next device read. Device-level diagnostics log block summaries.
  { Для уже преобразованных данных можно передать исходный массив напрямую.
    Иначе уведомление должно получить значения после ГХ из последнего блока. }
  if AValuesAlreadyTransformed then
    PublishBlockNotifications(ATag, ATimes, AValues, ACount)
  else
    PublishBlockNotifications(ATag, ATimes, lValues, ACount);
end;

procedure TRecorderTagRegistry.RemoveTagReferences(ATag: TRecorderTag);
var
  I, J: Integer;
  lBand: TRecorderFrequencyBand;
  lName: string;
  lNode: TRecorderSpectrumConfigNode;
begin
  if ATag = nil then
    Exit;

  lName := ATag.Name;
  if SameText(fSelectedTagName, lName) then
    fSelectedTagName := '';

  if fSpectrumConfigs <> nil then
    for I := 0 to fSpectrumConfigs.NodeCount - 1 do
    begin
      lNode := fSpectrumConfigs.Nodes[I];
      for J := lNode.BindingCount - 1 downto 0 do
        if SameText(lNode.Bindings[J].SourceTagName, lName) then
          lNode.DeleteBinding(J);
    end;

  if fFrequencyBands <> nil then
    for I := fFrequencyBands.BandCount - 1 downto 0 do
    begin
      lBand := fFrequencyBands.Bands[I];
      for J := lBand.TermCount - 1 downto 0 do
        if SameText(lBand.Terms[J].TagName, lName) then
          lBand.DeleteTerm(J);
      if (lBand.Kind = fbkFormula) and (lBand.TermCount = 0) then
        fFrequencyBands.DeleteBand(I);
    end;
end;

procedure TRecorderTagRegistry.RemoveTag(ATag: TRecorderTag);
begin
  if ATag <> nil then
  begin
    RemoveTagReferences(ATag);
    RemoveLoadedTagAliases(ATag);
    fTags.Remove(ATag);
    ATag.Free;
    Inc(fStructureRevision);
  end;
end;

procedure TRecorderTagRegistry.RemoveLoadedTagAliases(ATag: TRecorderTag);
var
  I: Integer;
begin
  for I := fLoadedTagIdAliases.Count - 1 downto 0 do
    if fLoadedTagIdAliases.Objects[I] = ATag then
      fLoadedTagIdAliases.Delete(I);
  for I := fLoadedTagNameAliases.Count - 1 downto 0 do
    if fLoadedTagNameAliases.Objects[I] = ATag then
      fLoadedTagNameAliases.Delete(I);
end;

procedure TRecorderTagRegistry.RemoveTagsBySourceId(const ASourceId: string);
var
  I: Integer;
  lSourceId: string;
  lTag: TRecorderTag;
begin
  lSourceId := RecorderNormalizeTagSourceId(ASourceId);
  if lSourceId = '' then
    Exit;
  for I := fTags.Count - 1 downto 0 do
  begin
    lTag := TRecorderTag(fTags[I]);
    if SameText(RecorderNormalizeTagSourceId(lTag.SourceId), lSourceId) then
      RemoveTag(lTag);
  end;
end;

procedure TRecorderTagRegistry.DetachTagsBySourceId(const ASourceId: string);
var
  I: Integer;
  lSourceId: string;
  lTag: TRecorderTag;
begin
  lSourceId := RecorderNormalizeTagSourceId(ASourceId);
  if lSourceId = '' then
    Exit;
  for I := 0 to fTags.Count - 1 do
  begin
    lTag := TRecorderTag(fTags[I]);
    if SameText(RecorderNormalizeTagSourceId(lTag.SourceId), lSourceId) then
      lTag.SourceId := CDetachedTagSourcePrefix + ' ' + lSourceId;
  end;
end;

procedure TRecorderTagRegistry.Clear;
var
  I: Integer;
begin
  fLoadedTagIdAliases.Clear;
  fLoadedTagNameAliases.Clear;
  for I := 0 to fTags.Count - 1 do
    TObject(fTags[I]).Free;
  fTags.Clear;
  Inc(fStructureRevision);
  fSourceSpecificConfigs.Clear;
  fConfiguredDataSources.Clear;
  fTagGroupPaths.Clear;
  fSelectedTagName := '';
end;


{ TRecorderCalibrationPoint }

constructor TRecorderCalibrationPoint.Create(AX, AY: Double);
begin
  X := AX;
  Y := AY;
end;

{ TRecorderCalibration }

constructor TRecorderCalibration.Create(AKind: TRecorderCalibrationKind);
begin
  inherited Create;
  fKind := AKind;
  fPoints := TList.Create;
  fScale := 1.0;
  fOffset := 0.0;
  fK1 := 1.0;
  fK2 := 0.0;
  fExtrapolation := True;
end;

destructor TRecorderCalibration.Destroy;
begin
  ClearPoints;
  fPoints.Free;
  inherited Destroy;
end;

procedure TRecorderCalibration.AddPoint(AX, AY: Double);
begin
  fPoints.Add(TRecorderCalibrationPoint.Create(AX, AY));
end;


procedure TRecorderCalibration.Assign(ASource: TRecorderCalibration);
var
  I: Integer;
  lPoint: TRecorderCalibrationPoint;
begin
  if ASource = nil then
    Exit;
  fName := ASource.Name;
  fDescription := ASource.Description;
  fUnitIn := ASource.UnitIn;
  fUnitOut := ASource.UnitOut;
  fExtrapolation := ASource.Extrapolation;
  fKind := ASource.Kind;
  fScale := ASource.Scale;
  fOffset := ASource.Offset;
  fK1 := ASource.K1;
  fK2 := ASource.K2;
  fModuleData := ASource.ModuleData;
  fSdbKey := ASource.SdbKey;
  fSourceFileName := ASource.SourceFileName;
  ClearPoints;
  for I := 0 to ASource.PointCount - 1 do
  begin
    lPoint := ASource.PointAt(I);
    if lPoint <> nil then
      AddPoint(lPoint.X, lPoint.Y);
  end;
end;

function TRecorderCalibration.Clone: TRecorderCalibration;
begin
  Result := TRecorderCalibration.Create(fKind);
  Result.Assign(Self);
end;

function RecorderResolveTagReference(ARegistry:TRecorderTagRegistry;
  ATagId:TRecorderTagId; const ATagName:string):TRecorderTag;
begin
  Result:=nil;
  if ARegistry=nil then
    Exit;
  if Trim(ATagName)<>'' then
    Result:=ARegistry.FindByName(Trim(ATagName))
  else if ATagId<>0 then
    Result:=ARegistry.FindById(ATagId);
end;

function RecorderTryReadScalarValue(ATag:TRecorderTag;
  AUseDefaultEstimate:Boolean; AEstimateKind:TRecorderTagEstimateKind;
  out AValue:Double):Boolean;
var
  lEstimate:TRecorderTagEstimate;
begin
  Result:=False;
  AValue:=NaN;
  if ATag=nil then
    Exit;
  if ATag.IsVector then
  begin
    if AUseDefaultEstimate then
      AEstimateKind:=ATag.EstimateSettings.DefaultKind;
    lEstimate:=ATag.Estimate(AEstimateKind);
    if not lEstimate.Valid then
      Exit;
    AValue:=lEstimate.Value;
  end
  else
  begin
    if ATag.SignalBuffer.Count=0 then
      Exit;
    AValue:=ATag.SignalBuffer.LatestValue;
  end;
  Result:=not IsNan(AValue) and not IsInfinite(AValue);
end;

function TRecorderCalibration.ConvertInputUnit(
  const AUnitName: string): Boolean;
var
  I: Integer;
  lDegree: Integer;
  lFactor: Double;
  lPoint: TRecorderCalibrationPoint;
begin
  Result := False;
  if (Trim(fUnitIn) = '') or (Trim(AUnitName) = '') then
    Exit;
  if SameText(Trim(fUnitIn), Trim(AUnitName)) then
    Exit(True);
  if not RecorderUnitManager.TryGetConversionFactor(fUnitIn, AUnitName,
    lFactor) then
    Exit;

  case fKind of
    rckScale:
      fScale := fScale / lFactor;
    rckLinear:
      fScale := fScale / lFactor;
    rckStrain:
      begin
        fK1 := fK1 / lFactor;
        fK2 := fK2 / Sqr(lFactor);
      end;
    rckPiecewiseLinear:
      for I := 0 to fPoints.Count - 1 do
      begin
        lPoint := PointAt(I);
        if lPoint <> nil then
          lPoint.X := lPoint.X * lFactor;
      end;
    rckPolynomial:
      for I := 0 to fPoints.Count - 1 do
      begin
        lPoint := PointAt(I);
        if lPoint <> nil then
        begin
          lDegree := Max(0, Round(lPoint.X));
          lPoint.Y := lPoint.Y / IntPower(lFactor, lDegree);
        end;
      end;
  end;
  fUnitIn := Trim(AUnitName);
  Result := True;
end;

function TRecorderCalibration.ConvertOutputUnit(
  const AUnitName: string): Boolean;
var
  I: Integer;
  lFactor: Double;
  lPoint: TRecorderCalibrationPoint;
begin
  Result := False;
  if (Trim(fUnitOut) = '') or (Trim(AUnitName) = '') then
    Exit;
  if SameText(Trim(fUnitOut), Trim(AUnitName)) then
    Exit(True);
  if not RecorderUnitManager.TryGetConversionFactor(fUnitOut, AUnitName,
    lFactor) then
    Exit;

  case fKind of
    rckScale:
      fScale := fScale * lFactor;
    rckLinear:
      begin
        fScale := fScale * lFactor;
        fOffset := fOffset * lFactor;
      end;
    rckStrain:
      begin
        fOffset := fOffset * lFactor;
        fK1 := fK1 * lFactor;
        fK2 := fK2 * lFactor;
      end;
    rckPiecewiseLinear, rckPolynomial:
      for I := 0 to fPoints.Count - 1 do
      begin
        lPoint := PointAt(I);
        if lPoint <> nil then
          lPoint.Y := lPoint.Y * lFactor;
      end;
  end;
  fUnitOut := Trim(AUnitName);
  Result := True;
end;

function TRecorderCalibration.GetUnits: string;
begin
  Result := UnitOut;
end;

function TRecorderCalibration.Transform(AValue: Double): Double;
var
  I: Integer;
  lA: TRecorderCalibrationPoint;
  lB: TRecorderCalibrationPoint;
  lX1: Double;
  lX2: Double;
begin
  Result := AValue;
  case fKind of
    rckScale:
      Result := AValue * fScale;
    rckLinear:
      Result := AValue * fScale + fOffset;
    rckStrain:
      Result := fOffset + fK1 * AValue + fK2 * AValue * AValue;
    rckPiecewiseLinear:
      begin
        if fPoints.Count = 0 then
          Exit;
        if fPoints.Count = 1 then
        begin
          lA := PointAt(0);
          if lA <> nil then
            Result := lA.Y;
          Exit;
        end;

        for I := 0 to fPoints.Count - 2 do
        begin
          lA := PointAt(I);
          lB := PointAt(I + 1);
          if (lA = nil) or (lB = nil) then
            Continue;
          lX1 := Min(lA.X, lB.X);
          lX2 := Max(lA.X, lB.X);
          if (AValue >= lX1) and (AValue <= lX2) then
          begin
            if SameValue(lA.X, lB.X) then
              Result := lB.Y
            else
              Result := lA.Y + (AValue - lA.X) * (lB.Y - lA.Y) / (lB.X - lA.X);
            Exit;
          end;
        end;

        if (not fExtrapolation) and (AValue < PointAt(0).X) then
        begin
          Result := PointAt(0).Y;
          Exit;
        end;
        if (not fExtrapolation) and (AValue > PointAt(fPoints.Count - 1).X) then
        begin
          Result := PointAt(fPoints.Count - 1).Y;
          Exit;
        end;

        if AValue < PointAt(0).X then
        begin
          lA := PointAt(0);
          lB := PointAt(1);
        end
        else
        begin
          lA := PointAt(fPoints.Count - 2);
          lB := PointAt(fPoints.Count - 1);
        end;
        if SameValue(lA.X, lB.X) then
          Result := lB.Y
        else
          Result := lA.Y + (AValue - lA.X) * (lB.Y - lA.Y) / (lB.X - lA.X);
      end;
    rckPolynomial:
      begin
        Result := 0.0;
        for I := 0 to fPoints.Count - 1 do
        begin
          lA := PointAt(I);
          if lA <> nil then
            Result := Result + lA.Y * IntPower(AValue,
              Max(0, Round(lA.X)));
        end;
      end;
  end;
end;

function TRecorderCalibration.InverseTransform(AValue: Double;
  out AInputValue: Double): Boolean;
var
  lAscending: Boolean;
  lA: TRecorderCalibrationPoint;
  lB: TRecorderCalibrationPoint;
  lFirst: TRecorderCalibrationPoint;
  lLast: TRecorderCalibrationPoint;
  lLeft: Integer;
  lMid: Integer;
  lRight: Integer;
  lDiscriminant: Double;
  lLinearEstimate: Double;
  lRoot1: Double;
  lRoot2: Double;
begin
  Result := False;
  AInputValue := 0.0;
  case fKind of
    rckScale:
      begin
        if SameValue(fScale, 0.0) then
          Exit;
        AInputValue := AValue / fScale;
        Exit(True);
      end;
    rckLinear:
      begin
        if SameValue(fScale, 0.0) then
          Exit;
        AInputValue := (AValue - fOffset) / fScale;
        Exit(True);
      end;
    rckStrain:
      begin
        if SameValue(fK2, 0.0) then
        begin
          if SameValue(fK1, 0.0) then Exit;
          AInputValue := (AValue - fOffset) / fK1;
          Exit(True);
        end;
        { Выбираем корень, ближайший к линейной оценке. }
        lDiscriminant := Sqr(fK1) - 4 * fK2 * (fOffset - AValue);
        if lDiscriminant < 0 then Exit;
        lRoot1 := (-fK1 + Sqrt(lDiscriminant)) / (2 * fK2);
        lRoot2 := (-fK1 - Sqrt(lDiscriminant)) / (2 * fK2);
        if not SameValue(fK1, 0.0) then
          lLinearEstimate := (AValue - fOffset) / fK1
        else
          lLinearEstimate := 0.0;
        if Abs(lRoot1 - lLinearEstimate) <= Abs(lRoot2 - lLinearEstimate) then
          AInputValue := lRoot1
        else
          AInputValue := lRoot2;
        Result := True;
      end;
    rckPiecewiseLinear:
      begin
        if fPoints.Count < 2 then
          Exit;
        lFirst := PointAt(0);
        lLast := PointAt(fPoints.Count - 1);
        if (lFirst = nil) or (lLast = nil) then
          Exit;
        lAscending := lFirst.Y <= lLast.Y;
        lLeft := 0;
        lRight := fPoints.Count - 1;
        while lRight - lLeft > 1 do
        begin
          lMid := (lLeft + lRight) div 2;
          lA := PointAt(lMid);
          if lA = nil then
            Exit;
          if (lA.Y < AValue) = lAscending then
            lLeft := lMid
          else
            lRight := lMid;
        end;

        if (AValue < Min(lFirst.Y, lLast.Y)) or
          (AValue > Max(lFirst.Y, lLast.Y)) then
        begin
          if not fExtrapolation then
          begin
            if Abs(AValue - lFirst.Y) <= Abs(AValue - lLast.Y) then
              AInputValue := lFirst.X
            else
              AInputValue := lLast.X;
            Exit(True);
          end;
          if ((AValue < lFirst.Y) = lAscending) then
          begin
            lLeft := 0;
            lRight := 1;
          end
          else
          begin
            lLeft := fPoints.Count - 2;
            lRight := fPoints.Count - 1;
          end;
        end;

        lA := PointAt(lLeft);
        lB := PointAt(lRight);
        if (lA = nil) or (lB = nil) then
          Exit;
        if SameValue(lA.Y, lB.Y) then
          AInputValue := lA.X
        else
          AInputValue := lA.X + (AValue - lA.Y) *
            (lB.X - lA.X) / (lB.Y - lA.Y);
        Result := True;
      end;
    rckPolynomial:
      Exit;
  end;
end;

procedure TRecorderCalibration.ClearPoints;
var
  I: Integer;
begin
  for I := 0 to fPoints.Count - 1 do
    TObject(fPoints[I]).Free;
  fPoints.Clear;
end;

function TRecorderCalibration.PointAt(AIndex: Integer): TRecorderCalibrationPoint;
begin
  Result := GetPoint(AIndex);
end;

function TRecorderCalibration.GetPoint(AIndex: Integer): TRecorderCalibrationPoint;
begin
  if (AIndex >= 0) and (AIndex < fPoints.Count) then
    Result := TRecorderCalibrationPoint(fPoints[AIndex])
  else
    Result := nil;
end;

function TRecorderCalibration.GetPointCount: Integer;
begin
  Result := fPoints.Count;
end;

{ TRecorderCalibrationList }

constructor TRecorderCalibrationList.Create;
begin
  inherited Create;
  fList := TList.Create;
end;

destructor TRecorderCalibrationList.Destroy;
begin
  Clear;
  fList.Free;
  inherited Destroy;
end;

procedure TRecorderCalibrationList.Add(ACalibration: TRecorderCalibration);
begin
  fList.Add(ACalibration);
end;

procedure TRecorderCalibrationList.AddCopy(ACalibration: TRecorderCalibration);
begin
  if ACalibration <> nil then
    Add(ACalibration.Clone);
end;

procedure TRecorderCalibrationList.Delete(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < fList.Count) then
  begin
    TObject(fList[AIndex]).Free;
    fList.Delete(AIndex);
  end;
end;

procedure TRecorderCalibrationList.Exchange(AIndex1, AIndex2: Integer);
begin
  fList.Exchange(AIndex1, AIndex2);
end;

procedure TRecorderCalibrationList.Clear;
var
  I: Integer;
begin
  for I := 0 to fList.Count - 1 do
    TObject(fList[I]).Free;
  fList.Clear;
end;

function TRecorderCalibrationList.GetCount: Integer;
begin
  Result := fList.Count;
end;

function TRecorderCalibrationList.GetItem(AIndex: Integer): TRecorderCalibration;
begin
  if (AIndex >= 0) and (AIndex < fList.Count) then
    Result := TRecorderCalibration(fList[AIndex])
  else
    Result := nil;
end;

end.
