unit uMainForm;

{
  Модуль uMainForm

  Назначение:
    Главная форма приложения RecorderLnx. Реализует графический интерфейс (UI shell)
    рабочего окна рекордера в соответствии с оригинальным дизайном Recorder:
    - Вкладки формуляров отображения в верхней части экрана.
    - Центральная область отображения активного формуляра (таблица или полотно мнемосхемы).
    - Правая панель состояния и команд сбора данных/записи.
    - Боковая панель поиска и быстрого выбора каналов (тегов).
    - Нижнее текстовое окно для ведения логов событий.

  Связь с архитектурой:
    Служит оболочкой (View/Controller уровня приложения), которая координирует работу
    и реагирует на события ядра рекордера:
    - TRecorderStateMachine (автомат состояний сбора данных).
    - TRecorderRunControlSettings (настройки условий старта/останова записи).
    - TRecorderFormManager (управление конфигурацией мнемосхем и экранов).
    - TRecorderTagRegistry (реестр сигналов/тегов).
    - TRecorderDataSourceManager (управление источниками и потоками данных).
    - TRecorderTimeSystem (ведение системного времени и времени записи).
    - TRecorderEventSnapshotQueue (потокобезопасная очередь доставки событий UI).

  Ограничения:
    Центральные графические формуляры мнемосхем редактируются во встроенном режиме конструктора
    посредством TFormEditorController. Изменения сохраняются в файлы проекта (.gui, .ini, .tags).

  Кодировка (2026-06): файл в UTF-8. См. Docs/source-encoding.md.
}

{$mode objfpc}{$H+}
{$codepage UTF8}

interface

uses
  Classes, SysUtils, Types, Contnrs, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  Grids, Buttons, ImgList, ComCtrls, Math, Menus, LConvEncoding, LCLIntf, Process,
  StrUtils, DateUtils, fpjson, jsonparser, LMessages,
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  uRecorderAppVersion, uRecorderStateMachine, uRecorderRunControlSettings,
  uRecorderFormModel, uRecorderDacComponentModel, uRecorderPluginRuntime, uRecorderPluginConfig,
  uRecorderPluginApi,
  uRecorderCoreServices, uRecorderTags, uRecorderDataSources, uRecorder,
  uRecorderEventQueue, uRecorderTimeSystem, uRecorderBlockClock, uRecorderUiTestData, uFormPagesDialog,
  uFormEditorController, uDetachedMnemonicForm, uRecorderSettingsDialog, uTagSettingsDialog,
  uRecorderTagRefs,
  uRecorderCommandImages, uRcIconIds, uRecorderProjectFiles,
  uRecorderDebugLog, uRecorderAlarms, uRecorderDataStorage,
  uRecorderRuntimeSourceFactory, uRecorderTagDeviceServices,
  uRecorderDeviceConfigSignature, uRecorderConfiguredDataSources,
  uRecorderHardwareTree, uRecorderHardwareLiveDevices,
  uRecorderRecordChannelMetadata, uRecorderDeviceRecordChannelMetadata,
  uRecorderRecordTimebase,
  uRecorderMeraPaths, uRecorderNetworkBinding, uOglChart, uRecorderSqlDbSettingsDialog,
  uRecorderSqlDbTypes, uRecorderSqlDbRuntime, uRecorderSqlDataSource,
  uRecorderSqlDbProjectManager,
  uRecorderImpactSessionCommands,
  uRecorderApplicationController, uRecorderConfigurationService,
  uRecorderComponentToolGroup,
  uRecorderCoordinatorProtocol, uRecorderCoordinatorClient,
  uRecorderMeraPackageManifest,
  uRecorderWindowDragTrace, uRecorderProjectConfiguration,
  uRecorderBuiltInFormsUI, uRecorderComponentManager;

type
  TRecorderLogKind = (rlkSystem, rlkData, rlkAlarm);

  { TMainForm }

  { Класс главной формы приложения RecorderLnx }
  TMainForm = class(TForm, IRecorderApplicationLifecycle,
    IRecorderConfigurationRuntime)
    btnAddPage: TButton;                         // Кнопка вызова диалога страниц/формуляров
    btnClearSearch: TButton;                     // Кнопка очистки фильтра поиска тегов
    btnPreview: TSpeedButton;                    // Кнопка запуска просмотра (без записи)
    btnRecord: TSpeedButton;                     // Кнопка запуска записи данных
    btnRunWinpos: TSpeedButton;                  // Кнопка запуска Winpos для последнего MERA-файла
    btnSaveConfig: TSpeedButton;
    btnSqlDb: TSpeedButton;
    cbSqlDbRecording: TCheckBox;
    btnSaveConfigAs: TSpeedButton;               // Кнопка сохранения текущей конфигурации проекта
    btnSettings: TSpeedButton;                   // Кнопка вызова общего диалога настроек
    btnStop: TSpeedButton;                       // Кнопка останова сбора/записи
    btnViewMessages: TSpeedButton;
    btnViewTags: TSpeedButton;
    edTagSearch: TEdit;                          // Поле поиска (фильтрации) тегов
    ilCommandButtons: TImageList;                // Список картинок для кнопок управления
    lbState: TLabel;                             // Текстовый индикатор текущего состояния автомата
    lbTags: TListView;                           // Список тегов проекта с их текущими значениями
    lbTime: TLabel;                              // Индикатор времени (системного или длительности записи)
    mmLog: TMemo;                                // Поле вывода протокола (лога) работы программы
    pnMain: TPanel;                              // Главная центральная панель (область формуляров)
    pnDataView: TPanel;
    cbShowRawCodes: TCheckBox;
    pnRight: TPanel;                             // Правая боковая панель
    pnRightCommands: TPanel;                     // Панель кнопок управления сбором
    pnRightStatus: TPanel;                       // Панель индикатора состояния
    pnTagSearch: TPanel;                         // Панель поиска тегов
    pnToolbar: TPanel;                           // Верхняя панель вкладок формуляров
    sgFormular: TStringGrid;                     // Таблица отображения цифровых значений (Digital Form)
    SplitterLog: TSplitter;                      // Разделитель лога
    SplitterRight: TSplitter;                    // Разделитель правой панели управления

    // Обработчики стандартных действий и событий UI элементов формы
    procedure btnClearSearchClick(Sender: TObject);
    procedure btnDeleteComponentClick(Sender: TObject);
    procedure BringForwardClick(Sender: TObject);
    procedure SendBackwardClick(Sender: TObject);
    procedure BringToFrontClick(Sender: TObject);
    procedure SendToBackClick(Sender: TObject);
    procedure btnFormPagesClick(Sender: TObject);
    procedure btnPreviewClick(Sender: TObject);
    procedure btnRecordClick(Sender: TObject);
    procedure btnRunWinposClick(Sender: TObject);
    procedure btnSaveConfigClick(Sender: TObject);
    procedure btnSaveConfigAsClick(Sender: TObject);
    procedure btnSettingsClick(Sender: TObject);
    procedure btnSqlDbClick(Sender: TObject);
    procedure cbSqlDbRecordingChange(Sender: TObject);
    procedure btnStopClick(Sender: TObject);
    procedure btnViewModeClick(Sender: TObject);
    procedure cbShowRawCodesChange(Sender: TObject);
    procedure edTagSearchChange(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormKeyDown({%H-}Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure lbTagsClick(Sender: TObject);
    procedure lbTagsDblClick(Sender: TObject);
    procedure pnRightCommandsClick(Sender: TObject);
    procedure sgFormularPrepareCanvas({%H-}sender: TObject; aCol, aRow: Integer;
      aState: TGridDrawState);
    procedure sgFormularMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure sgFormularSelectCell({%H-}Sender: TObject;
      {%H-}aCol, aRow: Integer; var {%H-}CanSelect: Boolean);
    procedure SplitterRightMoved(Sender: TObject);
  private
    fWindowDragTrace: TRecorderWindowDragTrace;
    {$IFDEF MSWINDOWS}
    fWindowDragPausedTimers: Boolean;
    fWindowDragHiddenCharts: Boolean;
    fWindowDragRedrawDisabled: Boolean;
    {$ENDIF}
    // Фабрики и менеджеры управления графическими элементами мнемосхем
    fComponentFactory: TRecorderComponentFactory; // Фабрика регистрации и создания визуальных компонентов
    fComponentManager: TRecorderComponentManager;
    fPluginRuntime: TRecorderPluginRuntime;
    fFormFactory: TRecorderFormFactory;           // Фабрика создания шаблонов страниц
    fFormManager: TRecorderFormManager;           // Менеджер набора страниц/формуляров проекта
    fDetachedForms: TStringList;                  // Отдельные окна пользовательских формуляров
    fNextComponentNo: Integer;                    // Автоинкрементный счетчик для уникальных имен компонентов
    fNextPageNo: Integer;                         // Автоинкрементный счетчик для уникальных имен страниц
    
    // Элементы редактора мнемосхем на форме
    fEditorCanvas: TPanel;                        // Полотно/холст отрисовки компонентов мнемосхемы
    fEditorShell: TPanel;                         // Контейнер редактора (полотно + тулбар)
    fEditorToolbar: TPanel;                       // Панель инструментов редактора
    fFormEditor: TFormEditorController;           // Контроллер логики перетаскивания и редактирования
    fEditModeButton: TSpeedButton;                // Кнопка включения режима конструктора
    fComponentPalette: TRecorderComponentPalette;
    fDeleteComponentButton: TSpeedButton;         // Кнопка удаления выбранного компонента мнемосхемы
    fPendingFactory: TRecorderComponentFactoryBase;
    fTagListPollRates: array of Double;
    
    // Элементы базового формуляра графиков (Base Page)
    fBuiltInForms: TRecorderBuiltInFormsFrame;    // UI-контроллер встроенных формуляров
    fLogPanel: TPanel;                            // Контейнер нижнего журнала и фильтров
    fLogFilterPanel: TPanel;                      // Панель фильтров нижнего журнала
    fLogToggleButton: TSpeedButton;               // Свернуть/показать нижний журнал
    fLogExpandedHeight: Integer;
    fLogShowSystemCheck: TCheckBox;               // Показывать системные события
    fLogShowDataCheck: TCheckBox;                 // Показывать диагностические/data события
    fLogShowAlarmsCheck: TCheckBox;               // Показывать события тревог
    fDeviceLogCheck: TCheckBox;                   // Подробный журнал обмена с устройствами
    fPageControl: TPageControl;                   // Визуальный контейнер вкладок формуляров
    fSelectedComponentRow: Integer;               // Номер выбранной строки в таблице формуляра
    fSyncingPages: Boolean;                       // Флаг предотвращения рекурсивного вызова при обновлении вкладок
    
    // Ядро системы рекордера
    fRecorder: TRecorder;                         // Корневой объект ядра (теги, источники, runtime)
    fApplicationController: TRecorderApplicationController;
    fCoordinatorClient: TRecorderCoordinatorClient;
    fCoordinatorTimer: TTimer;
    fScheduledCoordinatorCommand: TRecorderCoordinatorCommand;
    fCoordinatorRecordingId: string;
    fCoordinatorCorrelationId: string;
    fCoordinatorRecordingStartedUtc: TDateTime;
    fConfigurationService: TRecorderConfigurationService;
    fLatestTagValues: TStringList;                // Буфер последних текстовых значений тегов для отображения
    fLogLines: TStringList;                       // Полная история нижнего журнала с категориями
    fHardwareStatusSourceIds: TStringList;        // Переиспользуемый список источников для UI health snapshot
    fStatusBorderColor: TColor;
    fUiUpdateTimer: TTimer;                       // Таймер периодического обновления UI из очереди событий
    fCloseRetryTimer: TTimer;
    fCloseCommitted: Boolean;
    fDataConsumeTimer: TTimer;                    // Настраиваемый цикл чтения новых данных из колец тегов
    fLastUiDataRevisionSignature: QWord;          // Сводная ревизия колец тегов для защиты UI от холостого repaint
    fLastPluginInputRevision: QWord;              // Только входы источников; выходы расчётов не запускают Lua повторно
    fRuntimeViewDirty: Boolean;                   // Данные активной страницы изменились после последнего render
    fUpdatingSqlDbRecording: Boolean;
    fLastSqlDbError: string;                      // Последняя уже показанная ошибка необязательной SQLdb
    fDataSourcesConfigured: Boolean;              // Флаг готовности источников данных
    fStartupOfflineRecoveryDone: Boolean;
    fProjectConfigDir: string;                    // Каталог конфигурационных файлов проекта
    fRunControlFileName: string;                  // Путь к файлу настроек сбора/записи
    fMainMenu: TMainMenu;                         // Главное меню приложения
    fConfigPopupMenu: TPopupMenu;                 // Меню операций сохранения/загрузки конфигурации
    fWinposPopupMenu: TPopupMenu;
    fWinposOpenDirItem: TMenuItem;
    fWinposRunItem: TMenuItem;
    fSignalStudioRunItem: TMenuItem;
    fRecordFrameManager: TRecorderRecordFrameManager; // Менеджер каталогов кадров записи
    fLastRecordFrameDir: string;                  // Последний фактически открытый каталог замера
    fMeraWriter: TRecorderMeraTagWriter;          // Writer MERA files of current record
    fRecordTagCursors: array of QWord;            // Независимые позиции writer-а в отсчётах тегов
    fRecordTagBlocks: array of TRecorderSignalSnapshot; // Переиспользуемая порция MERA на тег
    fRecordTagMetadata: array of TRecorderRecordChannelMetadata;
    fRecordTagTimeDomains: array of Integer;
    fRecordTimebase: TRecorderRecordTimebase;
    fDiagLastLogTickMs: QWord;                    // Время последнего диагностического лога
    fDiagUiTicks: Integer;                        // Количество тиков UI за период диагностики
    fDiagDataEvents: Integer;                     // Количество событий данных за период диагностики
    fDiagRenderCount: Integer;                    // Количество отрисовок активной страницы
    fDiagDataConsumeMs: QWord;                    // Время общего цикла чтения ревизий/записи
    fDiagEventQueueMs: QWord;                     // Время обработки общей очереди событий
    fDiagRenderMs: QWord;                         // Время подготовки видимой страницы
    fDiagServiceUiMs: QWord;                      // Время служебного обновления UI
    fAutoPreviewSeconds: Integer;                 // CLI: --preview-seconds=N headless preview run
    fAutoPreviewCycles: Integer;                  // CLI: --preview-cycles=N lifecycle acceptance
    fAutoPreviewCompletedCycles: Integer;
    fAutoPreviewExtraTicks: Integer;              // extra 500 ms ticks for MIC-140 warmup
    fAutoPreviewTicks: Integer;
    fAutoPreviewTimer: TTimer;
    fRenderActivePageQueued: Boolean;
    fOnStartupReady: TNotifyEvent;

    { Создает и настраивает кнопку тулбара редактора мнемосхем. }
    function AddEditMnemoToolBarButton(ALeft, AImageIndex: Integer;
      const AHint: string; AOnClick: TNotifyEvent; AGroupIndex: Integer = 0;
      AAllowAllUp: Boolean = False; AEnabled: Boolean = True;
      const ACaption: string = ''; AImageWidth: Integer = 25): TSpeedButton;
    { Добавляет строку в журнал с локальным временем. }
    procedure AddLog(const AMessage: string; AKind: TRecorderLogKind = rlkSystem);
    procedure AddPluginLog(const AMessage: string);
    /// OnClick пункта «О программе» показывает версию и артикул ПО.
    procedure AboutMenuClick(Sender: TObject);
    /// Создаёт главное меню «Файл» и его общие команды.
    procedure EnsureMainMenu;
    procedure LogStartupPaths;
    procedure ReportSqlDbError;
    procedure SqlDbSignalsDeleted(ASignalNames: TStrings);
    { Возвращает текущий корневой каталог MERA-записи. }
    function CurrentRecordRootDir: string;
    { Обновляет менеджер каталогов записи из текущих настроек. }
    procedure UpdateRecordFrameManager;
    { Возвращает каталог текущего или следующего MERA-замера. }
    function CurrentMeasureDir: string;
    { Обновляет заголовок главного окна. }
    procedure UpdateMainCaption;
    { Возвращает путь к последнему записанному record.mera. }
    function LastRecordedMeraFileName: string;
    { Возвращает фактический каталог последнего записанного замера. }
    function LastRecordedMeasureDir: string;
    { Создает галочки фильтрации нижнего журнала. }
    procedure EnsureLogFilterPanel;
    procedure EnsureLogPanel;
    procedure EnsureLogToggleButton;
    procedure LogToggleClick(Sender: TObject);
    procedure LogSplitterMoved(Sender: TObject);
    { Обработчик изменения фильтров нижнего журнала. }
    procedure LogFilterChanged(Sender: TObject);
    { Перестраивает видимый журнал по текущим галочкам. }
    procedure RefreshLogView;
    { Возвращает True, если категория журнала сейчас видима. }
    function LogKindVisible(AKind: TRecorderLogKind): Boolean;
    { Создает начальную модель формуляров, которой управляет главный экран. }
    procedure InitializeFormPages;
    { Добавляет страницу в модель и делает ее активной, если нужно. }
    function AddPageToModel(const AName, ATitle: string): TRecorderFormPage;
    { Обновляет верхние вкладки формуляров по текущему менеджеру. }
    procedure RefreshPageButtons;
    { Создает верхний PageControl формуляров. }
    procedure EnsurePageControl;
    { Реагирует на выбор вкладки формуляра пользователем. }
    procedure PageControlChange(Sender: TObject);
    { Отображает активную страницу: встроенную таблицу или пользовательскую мнемосхему. }
    procedure RenderActivePage;
    { Обновляет данные активной страницы после настроек без перестройки UI. }
    procedure RefreshActivePageAfterSettings;
    { Выполняет отложенную перерисовку после возврата из текущего LCL-события. }
    procedure DeferredRenderActivePage(Data: PtrInt);
    procedure SyncDetachedForms;
    procedure ClearDetachedForms;
    function FindDetachedForm(const APageId: string): TDetachedMnemonicForm;
    procedure DetachedFormAttach(Sender: TObject);
    procedure DetachedFormChanged(Sender: TObject);
    procedure SaveDetachedFormPlacements;
    procedure ResetTrendSessions;
    { Создает раннюю область редактора мнемосхемы с тулбаром и пустым полотном. }
    procedure EnsureEditorSurface;
    { Создает тулбар базовой страницы с количеством осциллограмм. }
    procedure EnsureBaseToolbar;
    { Переключает центральную область между таблицей и редактором. }
    procedure ShowEditorSurface(AVisible: Boolean);
    { Показывает или прячет тулбар встроенной базовой страницы. }
    procedure ShowBaseToolbar(AVisible: Boolean);
    { Возвращает True для встроенных страниц, которые не редактируются как мнемосхемы. }
    function IsBuiltInPage(APage: TRecorderFormPage): Boolean;
    { Возвращает True для пользовательских мнемосхем. }
    function IsUserMnemonicPage(APage: TRecorderFormPage): Boolean;
    { Рисует встроенный цифровой формуляр. }
    procedure RenderDigitalPage(ARebuild: Boolean = True);
    { Рисует встроенную базовую страницу с осциллограммами. }
    procedure RenderBasePage;
    { Перестраивает набор осциллограмм на базовой странице. }
    { Рисует пользовательскую мнемосхему и включает допустимые команды редактора. }
    procedure RenderMnemonicPage({%H-}APage: TRecorderFormPage);
    { Рисует прочую встроенную страницу без тулбара компонентов. }
    procedure RenderBuiltInPage({%H-}APage: TRecorderFormPage);
    { Обновляет доступность редактора и его кнопок для текущей страницы. }
    procedure UpdateEditorAvailability(APage: TRecorderFormPage);
    { Обновляет таблицу осциллограмм при изменении спинбатона. }
    function PaletteIconIndex(const AIconId: string): Integer;
    procedure PaletteFactorySelected(AFactory: TRecorderComponentFactoryBase;
      AButton: TSpeedButton);
    procedure PaletteGroupOpening(Sender: TObject);
    procedure SelectAddFactory(AFactory: TRecorderComponentFactoryBase;
      AButton: TSpeedButton);
    procedure PlaceSelectedTool(const APoint: TPoint);
    procedure ReleaseAddTool;
    { Переключает режим редактирования мнемосхемы. }
    procedure EditModeClick(Sender: TObject);
    { Создает dev-структуру config/projects/default и дефолтный run-control.ini. }
    procedure EnsureDevConfig;
    { Возвращает базовый каталог проекта для dev-конфигурации. }
    function GetDevProjectDir: string;
    { Возвращает активную страницу для контроллера редактора мнемосхем. }
    function GetActiveEditorPage: TRecorderFormPage;
    { Вызывается контроллером после изменения layout активной мнемосхемы. }
    procedure FormEditorChanged;
    { Загружает настройки запуска/остановки из проектного каталога. }
    procedure LoadRunSettings;
    procedure ConfigureOptionalSqlDb;
    { Сохраняет настройки запуска/остановки в проектный каталог. }
    procedure SaveRunSettings;
    { Применяет периоды обновления отображения из настроек запуска. }
    procedure ApplyDisplayTimingSettings;
    // Загрузка/сохранение конфигураций проекта
    procedure LoadProjectPackage(AMigrateNetworkSetting: Boolean = False);
    procedure SaveProjectPackage;
    { Переназначает текущий каталог пакета конфигурации проекта. }
    procedure SetProjectConfigDir(const ADirectoryName: string);
    function GetAppConfigDir: string;
    function GetAppConfigFileName: string;
    procedure LoadMainWindowLayout;
    procedure SaveMainWindowLayout;
    function LoadDefaultProjectConfigDir: string;
    procedure SaveDefaultProjectConfigDir;
    { Создает popup-меню кнопки конфигурации с Save As/Load. }
    procedure EnsureConfigPopupMenu;
    procedure EnsureWinposPopupMenu;
    procedure UpdateWinposButtonAction;
    procedure WinposActionClick(Sender: TObject);
    procedure ConfigureMeraViewer(Sender: TObject);
    function SelectMeraViewerProgram: Boolean;
    procedure LaunchMeraViewer(const AFileName: string);
    { Показывает popup-меню операций конфигурации. }
    procedure ShowConfigPopupMenu;
    { Команды popup-меню конфигурации. }
    procedure SaveCurrentConfigClick(Sender: TObject);
    procedure SaveConfigAsClick(Sender: TObject);
    procedure LoadConfigFromClick(Sender: TObject);
    { Открывает/закрывает MERA-запись текущего сеанса Record. }
    procedure OpenRecordFrame;
    procedure CloseRecordFrame;
    { Пересчитывает автоинкрементные счетчики на основе загруженной структуры gui }
    procedure ResetProjectCounters;
    { Применяет фильтр поиска к списку тегов. }
    function TagListItemName(const AItemText: string): string;
    function FindRegistryTagForListObject(AObj: TObject): TRecorderTag;
    function CurrentTagListSelectionName: string;
    // отобразить список тегов
    procedure RebuildTagList(const AFilter: string);
    procedure RefreshTagListFrequencies;
    function TagFrequencyText(ATag: TRecorderTag): string;
    procedure FocusTagInList(const ATagName: string);
    procedure FormEditorTagActivated(const ATagName: string);
    { Собирает выбранные в списке TListBox теги }
    procedure CollectSelectedTags(ATags: TList);
    { Синхронизирует выбранный в UI тег с ядром Recorder. }
    procedure UpdateSelectedTagFromList;
    { Открывает диалог настройки выбранных тегов }
    procedure OpenSelectedTagSettings;
    { Создает отладочный источник MemTag и подключает его к общему registry. }
    procedure EnsureRuntimeDataSources;
    { Расширяет кольцевые буферы тегов под отображаемое окно истории. }
    procedure EnsureTagSignalBufferCapacities;
    procedure EnsureSqlDbControlTag;
    procedure PublishSqlDbControlState(AEnabled: Boolean);
    { Запускает worker-thread источников данных для режимов View/Record. }
    procedure StartDataSources;
    { Останавливает worker-thread источников данных и дочитывает очередь. }
    procedure StopDataSources;
    { Вычитывает очередь снимков событий в UI thread и обновляет отображение. }
    procedure DrainUiEventQueue(Sender: TObject);
    procedure CoordinatorTimerTimer(Sender: TObject);
    procedure ConfigureCoordinatorClient;
    procedure UpdateCoordinatorSnapshot;
    procedure ExecuteCoordinatorCommand(ACommand: TRecorderCoordinatorCommand);
    function CoordinatorRuntimeState: string;
    function CoordinatorStateJson: string;
    function CoordinatorRecordingJson(ACompleted: Boolean = False): string;
    { По периоду DataUpdateMs читает только новые данные тегов; EventBus массивы не переносит. }
    procedure ConsumeTagDataCycle(Sender: TObject);
    { Выполняет визуальную часть display-цикла только для видимой страницы. }
    function DoRepaintVisiblePage: Boolean;
    procedure ResetRecordTagCursors;
    { Пишет агрегированную диагностику частот UI/data/render. }
    procedure LogUpdateDiagnostics;
    procedure UpdateMeasurementSectionTags;
    { Применяет один снимок события обновления тега к UI-модели значений. }
    procedure ApplyTagEventSnapshot(ASnapshot: TRecorderEventSnapshot);
    { Настраивает командные кнопки правого пульта как кнопки-символы. }
    procedure SetupCommandButtons;
    procedure SetupStatusBanner;
    { Обновляет текстовый индикатор состояния из fRecorder.StateMachine.State. }
    procedure UpdateStateView;
    procedure UpdateHardwareErrorView;
    procedure PaintStatusBorder(Sender: TObject);
    procedure SetStatusBorderColor(AColor: TColor);
    { Обновляет текстовый индикатор времени из подсистемы. }
    procedure UpdateTimeView;
    { Единая обработка ошибок команд UI. }
    procedure LogCommandError(const ACommand: string; E: Exception);
    { CLI automation: start preview, stop and quit after N seconds. }
    procedure AutoPreviewTimer(Sender: TObject);
    procedure ParseAutoPreviewCommandLine;
    procedure ScheduleCommandLineDeviceTests;
    function DeviceTestDataSourcesRunning: Boolean;
    procedure DeviceTestStartPreview;
    procedure DeviceTestLog(const AMessage: string);
    procedure DeviceTestFinished(Sender: TObject);
    procedure ScheduleCloseRetry;
    procedure CloseRetryTimerTick(Sender: TObject);
    procedure PrepareRuntimeForConfiguration;
    procedure PrepareAlgorithmsForFormConfiguration;
    procedure PrepareHardwareForConfiguration;
    procedure RecoverOfflineSourcesAfterLoadOnce;
    procedure WarmupHardwareNetwork;
    procedure DeferredPrepareRuntime({%H-}Data: PtrInt);
    procedure OnMenuEditSelectedTags(Sender: TObject);
    procedure TagHardwareSourceSetup(Sender: TObject; ATag: TRecorderTag);
    function TagCanZeroBalance(Sender: TObject; ARegistry: TRecorderTagRegistry;
      ATags: TList): Boolean;
    procedure TagZeroBalance(Sender: TObject; ARegistry: TRecorderTagRegistry;
      ATags: TList);
    { Callback registry: обеспечивает штатный Preview перед сбором градуировки. }
    function EnsureTagCalibrationData(ATag: TRecorderTag;
      out AStartedByCalibration: Boolean; out AError: string): Boolean;
    procedure ReleaseTagCalibrationData(ATag: TRecorderTag);
    procedure UpdateActiveSourceIds;
    procedure LogConfigurationResult(AResult: TRecorderConfigurationResult);
  protected
    procedure DoClose(var CloseAction: TCloseAction); override;
    procedure WndProc(var TheMessage: TLMessage); override;
  public
    function CloseQuery: Boolean; override;
    {$IFDEF RECORDER_CLOSE_TEST}
    procedure CloseTestSetRuntime(ARuntime: TRecorderPluginRuntime);
    function CloseTestCommitted: Boolean;
    {$ENDIF}
    property OnStartupReady: TNotifyEvent read fOnStartupReady write fOnStartupReady;
    procedure OpenRecordSession;
    procedure CloseRecordSession;
    procedure ResetDisplaySessions;
    procedure StartAcquisition;
    procedure StopAcquisition;
    procedure RunStateChanged(AOldState, ANewState: TRecorderState;
      ATransition: TRecorderStateTransition);
    procedure LifecycleMessage(const AMessage: string);
    procedure CaptureProgrammingState(AState: TRecorderSourceProgrammingState);
    function SourceProgrammingApplied(const ASourceId, ASignature: string): Boolean;
    function AcquisitionRunning: Boolean;
    procedure StopAcquisitionForConfiguration;
    procedure ReplaceRuntimeSource(const ASourceId: string);
    procedure EnsureRuntimeSources;
    procedure PrepareAlgorithms;
    procedure PrepareHardware;
    procedure StartAcquisitionAfterConfiguration;
    procedure SyncEnabledSourceStates;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

const
  CProjectBaseName = 'default';
  CRightPanelMinWidth = 160;
  CMainContentMinWidth = 200;

{ TMainForm }

procedure TMainForm.WndProc(var TheMessage: TLMessage);
begin
  {$IFDEF MSWINDOWS}
  if TheMessage.msg = WM_ENTERSIZEMOVE then
  begin
    { Windows enters a nested move loop while the form is dragged. Do not let
      periodic rendering and plugin work compete with that loop: stale frames
      are what appear as a second, slowly following window. Data acquisition
      threads continue; only GUI timers are paused. }
    fWindowDragPausedTimers := True;
    fWindowDragRedrawDisabled := True;
    SendMessage(Self.Handle, WM_SETREDRAW, 0, 0);
    fWindowDragHiddenCharts := (fBuiltInForms <> nil) and
      fBuiltInForms.BaseVisible;
    if fWindowDragHiddenCharts then
      fBuiltInForms.SetChartsVisible(False);
    if fUiUpdateTimer <> nil then fUiUpdateTimer.Enabled := False;
    if fDataConsumeTimer <> nil then fDataConsumeTimer.Enabled := False;
    if fCoordinatorTimer <> nil then fCoordinatorTimer.Enabled := False;
    if fAutoPreviewTimer <> nil then fAutoPreviewTimer.Enabled := False;
  end;
  {$ENDIF}
  if fWindowDragTrace <> nil then
    fWindowDragTrace.HandleMessage(Self, TheMessage);
  inherited WndProc(TheMessage);
  {$IFDEF MSWINDOWS}
  if (TheMessage.msg = WM_EXITSIZEMOVE) and fWindowDragPausedTimers then
  begin
    fWindowDragPausedTimers := False;
    if (fRecorder <> nil) and (fRecorder.DataSources <> nil) and
      fRecorder.DataSources.Running then
    begin
      if fDataConsumeTimer <> nil then fDataConsumeTimer.Enabled := True;
      if fUiUpdateTimer <> nil then fUiUpdateTimer.Enabled := True;
    end;
    if fCoordinatorTimer <> nil then fCoordinatorTimer.Enabled := True;
    if fAutoPreviewTimer <> nil then fAutoPreviewTimer.Enabled := True;
    if fWindowDragHiddenCharts and (fBuiltInForms <> nil) then
    begin
      fBuiltInForms.SetChartsVisible(True);
      fBuiltInForms.InvalidateBase;
      fWindowDragHiddenCharts := False;
    end;
    if fWindowDragRedrawDisabled then
    begin
      fWindowDragRedrawDisabled := False;
      SendMessage(Self.Handle, WM_SETREDRAW, 1, 0);
      RedrawWindow(Self.Handle, nil, 0,
        RDW_INVALIDATE or RDW_ERASE or RDW_ALLCHILDREN or RDW_UPDATENOW);
    end;
  end;
  {$ENDIF}
end;

procedure TMainForm.FormCreate(Sender: TObject);
var
  lPopupMenu: TPopupMenu;
  lMenuItem: TMenuItem;
  lStageStartedAt: QWord;
begin
  fWindowDragTrace := TRecorderWindowDragTrace.Create('main');
  RegisterThreadName(GetThreadID, 'UIThread');
  Caption := CRecorderLnxCaption;
  EnsureMainMenu;
  KeyPreview := True;
  OnKeyDown := @FormKeyDown;

  fSelectedComponentRow := -1;
  fRecorder := TRecorder.Create;
  SetRecorderImpactDefaultSavePathProvider(@CurrentMeasureDir);
  fApplicationController := TRecorderApplicationController.Create(fRecorder, Self);
  fRecorder.TagRegistry.OnEnsureCalibrationData := @EnsureTagCalibrationData;
  fRecorder.TagRegistry.OnReleaseCalibrationData := @ReleaseTagCalibrationData;
  fConfigurationService := TRecorderConfigurationService.Create(Self);

  fLatestTagValues := TStringList.Create;
  fLogLines := TStringList.Create;
  fHardwareStatusSourceIds := TStringList.Create;
  fLatestTagValues.CaseSensitive := False;
  fLatestTagValues.Sorted := False;
  fLatestTagValues.Duplicates := dupAccept;
  fDiagLastLogTickMs := GetTickCount64;
  fUiUpdateTimer := TTimer.Create(Self);
  fUiUpdateTimer.Enabled := False;
  fUiUpdateTimer.Interval := fRecorder.TimeSystem.DisplayUpdateMs;
  fUiUpdateTimer.OnTimer := @DrainUiEventQueue;
  fDataConsumeTimer := TTimer.Create(Self);
  fDataConsumeTimer.Enabled := False;
  fDataConsumeTimer.Interval := fRecorder.RunSettings.DataUpdateMs;
  fDataConsumeTimer.OnTimer := @ConsumeTagDataCycle;

  fComponentManager := TRecorderComponentManager.CreateComponents;
  fComponentFactory := fComponentManager.Factory;
  fPluginRuntime := TRecorderPluginRuntime.Create(fComponentFactory,
    fRecorder.TagRegistry, fRecorder.AlarmEngine);
  fPluginRuntime.OnLogMessage := @AddPluginLog;
  fFormFactory := TRecorderFormFactory.Create(fComponentFactory);
  fFormManager := TRecorderFormManager.Create;
  fDetachedForms := TStringList.Create;
  fDetachedForms.Sorted := True;
  fDetachedForms.Duplicates := dupError;
  SetProjectConfigDir(LoadDefaultProjectConfigDir);
  EnsureDevConfig;
  LoadMainWindowLayout;
  MigrateRecorderPluginConfig(fProjectConfigDir);
  fPluginRuntime.LoadConfigured(RecorderPluginConfigFileName);
  ConfigureCoordinatorClient;

  { ilCommandButtons is the authoritative designer resource. Its complete
    image count is validated before any command uses an ImageIndex. }
  ValidateRecorderCommandImages(ilCommandButtons);
  SetupStatusBanner;
  SetupCommandButtons;
  EnsureWinposPopupMenu;
  EnsureLogPanel;
  EnsureLogFilterPanel;
  EnsureLogToggleButton;
  EnsurePageControl;
  EnsureEditorSurface;
  EnsureBaseToolbar;
  fFormEditor := TFormEditorController.Create(fEditorCanvas, @GetActiveEditorPage,
    fComponentFactory);
  fFormEditor.CommandImages := ilCommandButtons;
  fFormEditor.OnChanged := @FormEditorChanged;
  fFormEditor.OnPlaceComponent := @PlaceSelectedTool;
  fFormEditor.OnTagActivate := @FormEditorTagActivated;
  fFormEditor.SetDataContext(fRecorder.TagRegistry, fRecorder.AlarmEngine, fRecorder.RunSettings.DisplayBufferMs / 1000);
  lbTags.OnClick := @lbTagsClick;
  UpdateActiveSourceIds;
  
  // Создание контекстного меню для настройки каналов
  lPopupMenu := TPopupMenu.Create(Self);
  lMenuItem := TMenuItem.Create(lPopupMenu);
  lMenuItem.Caption := 'Настроить выделенные каналы...';
  lMenuItem.OnClick := @OnMenuEditSelectedTags;
  lPopupMenu.Items.Add(lMenuItem);
  lbTags.PopupMenu := lPopupMenu;

  InitializeFormPages;
  InitializeRecorderMachineStorageForActiveProject(fProjectConfigDir,
    fRecorder.RunSettings);
  LoadRunSettings;
  UpdateWinposButtonAction;
  ApplyDisplayTimingSettings;
  lStageStartedAt := GetTickCount64;
  LoadProjectPackage(True);
  RecorderDebugLog(Format('[Startup] LoadProjectPackage elapsed=%dms',
    [GetTickCount64 - lStageStartedAt]));
  ConfigureOptionalSqlDb;
  EnsureSqlDbControlTag;
  SyncDetachedForms;
  { Источники создаются сразу при загрузке проекта; подготовка оборудования не
    должна откладываться до первого нажатия Preview. }
  lStageStartedAt := GetTickCount64;
  EnsureRuntimeDataSources;
  RecorderDebugLog(Format('[Startup] EnsureRuntimeDataSources elapsed=%dms',
    [GetTickCount64 - lStageStartedAt]));
  { rstInit — только начальная отметка автомата состояний. Явная нотификация
    отправляется после загрузки проекта, создания форм и источников, а также
    конфигурирования доступного оборудования. }
  if fRecorder.EventBus <> nil then
    fRecorder.EventBus.Publish(TRecorderEventBus.MakeEvent(rceInitialized,
      Self, 'Initialized'));
  UpdateActiveSourceIds;
  lStageStartedAt := GetTickCount64;
  RebuildTagList('');
  RecorderDebugLog(Format('[Startup] RebuildTagList elapsed=%dms',
    [GetTickCount64 - lStageStartedAt]));
  UpdateStateView;
  lStageStartedAt := GetTickCount64;
  RenderActivePage;
  RecorderDebugLog(Format('[Startup] RenderActivePage elapsed=%dms',
    [GetTickCount64 - lStageStartedAt]));
  AddLog('RecorderLnx started.');
  LogStartupPaths;
  Application.QueueAsyncCall(@DeferredPrepareRuntime, 0);
  ParseAutoPreviewCommandLine;
  ScheduleCommandLineDeviceTests;

end;

procedure TMainForm.ParseAutoPreviewCommandLine;
var
  I: Integer;
  lArg: string;
  lValue: string;
  lSeconds: Integer;
begin
  fAutoPreviewSeconds := 0;
  fAutoPreviewCycles := 1;
  fAutoPreviewCompletedCycles := 0;
  for I := 1 to ParamCount do
  begin
    lArg := ParamStr(I);
    if SameText(lArg, '--preview-seconds') then
    begin
      if I < ParamCount then
        TryStrToInt(ParamStr(I + 1), fAutoPreviewSeconds);
    end;
    if Pos('--preview-seconds=', LowerCase(lArg)) = 1 then
    begin
      lValue := Copy(lArg, Length('--preview-seconds=') + 1, MaxInt);
      if TryStrToInt(lValue, lSeconds) then
        fAutoPreviewSeconds := lSeconds;
    end;
    if Pos('--preview-cycles=', LowerCase(lArg)) = 1 then
    begin
      lValue := Copy(lArg, Length('--preview-cycles=') + 1, MaxInt);
      if TryStrToInt(lValue, lSeconds) and (lSeconds > 0) then
        fAutoPreviewCycles := lSeconds;
    end;
  end;
  if fAutoPreviewSeconds <= 0 then
    Exit;

  fAutoPreviewTicks := 0;
  // The CLI acceptance run measures published acquisition blocks, while MIC-140
  // starts producing data a little after the UI enters preview state.
  fAutoPreviewExtraTicks := 2;
  fAutoPreviewTimer := TTimer.Create(Self);
  fAutoPreviewTimer.Interval := 500;
  fAutoPreviewTimer.OnTimer := @AutoPreviewTimer;
  fAutoPreviewTimer.Enabled := True;
  AddLog(Format('Auto preview: %d s, cycles=%d (MIC-140 lifecycle test).',
    [fAutoPreviewSeconds, fAutoPreviewCycles]));
end;

procedure TMainForm.AutoPreviewTimer(Sender: TObject);
begin
  if fAutoPreviewTimer = nil then
    Exit;
  if fRecorder.StateMachine.State = rsStop then
  begin
    btnPreviewClick(nil);
    Exit;
  end;
  if fRecorder.StateMachine.State <> rsPreview then
    Exit;
  Inc(fAutoPreviewTicks);
  if fAutoPreviewTicks < fAutoPreviewSeconds * 2 + fAutoPreviewExtraTicks then
    Exit;
  AddLog(Format('Auto preview finished after %d s, stopping.', [fAutoPreviewSeconds]));
  btnStopClick(nil);
  Inc(fAutoPreviewCompletedCycles);
  if fAutoPreviewCompletedCycles < fAutoPreviewCycles then
  begin
    fAutoPreviewTicks := 0;
    AddLog(Format('Auto preview: starting cycle %d/%d.',
      [fAutoPreviewCompletedCycles + 1, fAutoPreviewCycles]));
    Exit;
  end;
  fAutoPreviewTimer.Enabled := False;
  Close;
end;

procedure TMainForm.ScheduleCommandLineDeviceTests;
begin
  RecorderScheduleCommandLineDeviceTests(Self, fRecorder, ilCommandButtons,
    ilCommandButtons, @DeviceTestStartPreview, @DeviceTestDataSourcesRunning,
    @DeviceTestLog, @DeviceTestFinished);
end;

function TMainForm.DeviceTestDataSourcesRunning: Boolean;
begin
  Result := (fRecorder <> nil) and fRecorder.DataSources.Running;
end;

procedure TMainForm.DeviceTestStartPreview;
begin
  btnPreviewClick(nil);
end;

function TMainForm.EnsureTagCalibrationData(ATag: TRecorderTag;
  out AStartedByCalibration: Boolean; out AError: string): Boolean;
begin
  AStartedByCalibration := False;
  AError := '';
  if (ATag = nil) or (fRecorder = nil) or
    (fApplicationController = nil) then
  begin
    AError := 'Recorder не готов к запуску просмотра.';
    Exit(False);
  end;
  try
    if not AcquisitionRunning then
    begin
      fApplicationController.StartPreview;
      AStartedByCalibration := AcquisitionRunning;
    end;
    Result := AcquisitionRunning;
    if not Result then
      AError := 'Просмотр запрошен, но источники данных не запустились.';
  except
    on E: Exception do
    begin
      AError := E.Message;
      Result := False;
    end;
  end;
end;

procedure TMainForm.ReleaseTagCalibrationData(ATag: TRecorderTag);
begin
  if (fApplicationController <> nil) and (fRecorder <> nil) and
    (fRecorder.StateMachine.State = rsPreview) then
    fApplicationController.Stop;
end;

procedure TMainForm.DeviceTestLog(const AMessage: string);
begin
  AddLog(AMessage);
end;

procedure TMainForm.DeviceTestFinished(Sender: TObject);
begin
  RecorderReleaseDeviceTest(Sender);
  Close;
end;

{$IFDEF RECORDER_CLOSE_TEST}
{ Только для изолированного теста CreateNew без запуска источников данных. }
procedure TMainForm.CloseTestSetRuntime(ARuntime: TRecorderPluginRuntime);
begin
  fPluginRuntime := ARuntime;
end;

function TMainForm.CloseTestCommitted: Boolean;
begin
  Result := fCloseCommitted;
end;
{$ENDIF}

function TMainForm.CloseQuery: Boolean;
begin
  if fCloseCommitted then Result := True
  else Result := inherited CloseQuery;
  if not Result then Exit;
  if (fPluginRuntime <> nil) and not fPluginRuntime.CanShutdown then
  begin
    Result := False;
    ScheduleCloseRetry;
  end;
end;

procedure TMainForm.DoClose(var CloseAction: TCloseAction);
begin
  if fCloseCommitted then CloseAction := caFree
  else inherited DoClose(CloseAction);
  { LCL позволяет обработчикам отменить закрытие после CloseQuery; не
    останавливаем плагины, пока окончательное действие не стало caFree. }
  if (CloseAction = caFree) and (fPluginRuntime <> nil) and
    not fPluginRuntime.TryBeginShutdown then
  begin
    if fPluginRuntime.ShutdownStarted then
    begin
      if not fCloseCommitted then
      begin
        Caption := 'Завершение: ожидание остановки плагинов…';
        AddLog('Ожидание завершения плагинов перед закрытием.', rlkSystem);
      end;
      fCloseCommitted := True;
      Enabled := False;
      if fUiUpdateTimer <> nil then fUiUpdateTimer.Enabled := False;
      if fDataConsumeTimer <> nil then fDataConsumeTimer.Enabled := False;
      if fCoordinatorTimer <> nil then fCoordinatorTimer.Enabled := False;
    end;
    CloseAction := caNone;
    ScheduleCloseRetry;
  end;
end;

procedure TMainForm.ScheduleCloseRetry;
begin
  if fCloseRetryTimer = nil then
  begin
    fCloseRetryTimer := TTimer.Create(Self);
    fCloseRetryTimer.Interval := 100;
    fCloseRetryTimer.OnTimer := @CloseRetryTimerTick;
  end;
  fCloseRetryTimer.Enabled := True;
end;

procedure TMainForm.CloseRetryTimerTick(Sender: TObject);
begin
  fCloseRetryTimer.Enabled := False;
  Close;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  if (fPluginRuntime <> nil) and not fPluginRuntime.TryBeginShutdown then
    raise Exception.Create('Закрытие Recorder из callback плагина запрещено');
  SetRecorderImpactDefaultSavePathProvider(nil);
  SaveMainWindowLayout;
  FreeAndNil(fWindowDragTrace);
  if fCoordinatorTimer <> nil then
    fCoordinatorTimer.Enabled := False;
  FreeAndNil(fScheduledCoordinatorCommand);
  FreeAndNil(fCoordinatorClient);
  FreeAndNil(fConfigurationService);
  FreeAndNil(fApplicationController);
  if fDataConsumeTimer <> nil then
    fDataConsumeTimer.Enabled := False;
  if fUiUpdateTimer <> nil then
    fUiUpdateTimer.Enabled := False;
  StopDataSources;
  SaveDetachedFormPlacements;
  ClearDetachedForms;
  FreeAndNil(fDetachedForms);
  FreeAndNil(fFormEditor);
  FreeAndNil(fBuiltInForms);
  FreeAndNil(fFormManager);
  FreeAndNil(fFormFactory);
  fComponentFactory := nil;
  FreeAndNil(fPluginRuntime);
  FreeAndNil(fComponentManager);
  CloseRecordFrame;
  FreeAndNil(fMeraWriter);
  FreeAndNil(fRecordFrameManager);
  FreeAndNil(fLatestTagValues);
  FreeAndNil(fLogLines);
  FreeAndNil(fHardwareStatusSourceIds);
  FreeAndNil(fRecorder);
end;

procedure TMainForm.FormKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if fFormEditor <> nil then
    fFormEditor.HandleKeyDown(Key, Shift);
end;

procedure TMainForm.sgFormularSelectCell(Sender: TObject; aCol, aRow: Integer;
  var CanSelect: Boolean);
begin
  if aRow > 0 then
    fSelectedComponentRow := aRow
  else
    fSelectedComponentRow := -1;
end;

procedure TMainForm.sgFormularPrepareCanvas(sender: TObject; aCol, aRow: Integer;
  aState: TGridDrawState);
begin
  if fBuiltInForms <> nil then
    fBuiltInForms.PrepareDigitalCanvas(aCol, aRow, aState);
end;

procedure TMainForm.lbTagsClick(Sender: TObject);
begin
  UpdateSelectedTagFromList;
  if (fFormManager <> nil) and (fFormManager.ActivePage <> nil) and
    (fFormManager.ActivePage.Id = CRecorderBaseFormPageId) then
    fBuiltInForms.RefreshBase
  else if (fFormEditor <> nil) and fFormEditor.Enabled then
    fFormEditor.Render;
end;

procedure TMainForm.lbTagsDblClick(Sender: TObject);
begin
  UpdateSelectedTagFromList;
  if ((fRecorder <> nil) and (fRecorder.StateMachine.State = rsStop)) or
    ((fFormEditor <> nil) and fFormEditor.Enabled) then
    OpenSelectedTagSettings
  else if (fBuiltInForms <> nil) and (fRecorder <> nil) and
    (fRecorder.TagRegistry <> nil) then
    fBuiltInForms.FocusDigitalTag(fRecorder.TagRegistry.SelectedTag);
end;

procedure TMainForm.pnRightCommandsClick(Sender: TObject);
begin

end;

procedure TMainForm.UpdateActiveSourceIds;
var
  I: Integer;
  lSourceId: string;
  lSources: TStringList;
  lTag: TRecorderTag;
begin
  if fRecorder.TagRegistry = nil then
    Exit;

  fRecorder.TagRegistry.RefreshActiveSourcesFromTags;

  lSources := TStringList.Create;
  try
    lSources.CaseSensitive := False;
    lSources.Sorted := False;
    for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
    begin
      lTag := fRecorder.TagRegistry.Tags[I];
      if (lTag = nil) or RecorderIsDetachedTagSource(lTag.SourceId) then
        Continue;
      lSourceId := RecorderNormalizeTagSourceId(lTag.SourceId);
      if lSourceId = '' then
        Continue;
      if not (RecorderIsHardwareTagSource(lSourceId) or
        RecorderIsVirtualTagSource(lSourceId)) then
        Continue;
      if lSources.IndexOf(lSourceId) < 0 then
        lSources.Add(lSourceId);
    end;

    for I := 0 to lSources.Count - 1 do
    begin
      lSourceId := lSources[I];
      { SQL mirrors remain selectable while the database is offline. Their
        values may be stale, but hiding every imported tag makes it impossible
        to configure forms before connectivity is restored. SQL availability
        is shown by the source status instead of controlling tag visibility. }
      if RecorderConfiguredDataSourceEnabled(fRecorder.TagRegistry,lSourceId) and
        (SameText(lSourceId, CRecorderSqlSourceId) or
         RecorderHardwareSourceLinkOk(fRecorder.TagRegistry, lSourceId)) then
        fRecorder.TagRegistry.RegisterActiveSource(lSourceId)
      else
        fRecorder.TagRegistry.UnregisterActiveSource(lSourceId);
    end;
  finally
    lSources.Free;
  end;
end;

procedure TMainForm.OnMenuEditSelectedTags(Sender: TObject);
begin
  OpenSelectedTagSettings;
end;

procedure TMainForm.PageControlChange(Sender: TObject);
var
  lPageIndex: Integer;
  lStarted: QWord;
begin
  if fSyncingPages or (fPageControl = nil) then
    Exit;

  if fPageControl.ActivePage = nil then
    Exit;
  lPageIndex := fPageControl.ActivePage.Tag;
  if (lPageIndex < 0) or (lPageIndex >= fFormManager.PageCount) then
    Exit;

  lStarted := GetTickCount64;
  fFormManager.SetActivePageById(fFormManager.Pages[lPageIndex].Id);
  if fFormEditor <> nil then
  begin
    fFormEditor.ClearSelection;
    fFormEditor.ClearUndoHistory;
  end;
  RenderActivePage;
  RecorderDebugLog(Format('[MNEMO-PERF] tab-change page=%s total=%dms',
    [fFormManager.Pages[lPageIndex].Id, GetTickCount64 - lStarted]));
end;

procedure TMainForm.btnFormPagesClick(Sender: TObject);
var
  lDialog: TFormPagesDialog;
begin
  try
    lDialog := TFormPagesDialog.CreateDialog(Self, fFormManager, fFormFactory,
      fNextPageNo, ilCommandButtons);
    try
      if lDialog.ShowModal in [mrOk, mrCancel] then
      begin
        fNextPageNo := lDialog.NextPageNo;
        if fFormEditor <> nil then
        begin
          fFormEditor.ClearSelection;
          fFormEditor.ClearUndoHistory;
        end;
        RefreshPageButtons;
        SyncDetachedForms;
        RenderActivePage;
        AddLog('Form pages dialog closed.');
      end;
    finally
      lDialog.Free;
    end;
  except
    on E: Exception do
      LogCommandError('Form pages', E);
  end;
end;

procedure TMainForm.btnDeleteComponentClick(Sender: TObject);
begin
  try
    if fFormEditor <> nil then
      fFormEditor.DeleteSelected
    else
      RenderActivePage;
  except
    on E: Exception do
      LogCommandError('Delete component', E);
  end;
end;

procedure TMainForm.btnPreviewClick(Sender: TObject);
begin
  try
    fApplicationController.StartPreview;
  except
    on E: Exception do
      LogCommandError('Preview', E);
  end;
end;

procedure TMainForm.btnRecordClick(Sender: TObject);
begin
  try
    fApplicationController.StartRecord;
  except
    on E: Exception do
      LogCommandError('Record', E);
  end;
end;

procedure TMainForm.btnStopClick(Sender: TObject);
begin
  try
    fApplicationController.Stop;
  except
    on E: Exception do
      LogCommandError('Stop', E);
  end;
end;

procedure TMainForm.btnSaveConfigAsClick(Sender: TObject);
begin
  try
    ShowConfigPopupMenu;
  except
    on E: Exception do
      LogCommandError('Config menu', E);
  end;
end;


procedure TMainForm.btnRunWinposClick(Sender: TObject);
var
  lMeasureDir: string;
  lMeraFileName: string;
begin
  try
    case fRecorder.RunSettings.WinposButtonAction of
      rwbaRunWinpos, rwbaRunSignalStudio:
        begin
          lMeraFileName := LastRecordedMeraFileName;
          if lMeraFileName = '' then
          begin
            AddLog('Нет записанного MERA-файла для открытия.');
            Exit;
          end;
          LaunchMeraViewer(lMeraFileName);
        end;
    else
      lMeasureDir := LastRecordedMeasureDir;
      if lMeasureDir = '' then
      begin
        AddLog('Нет записанного MERA-замера для открытия.');
        Exit;
      end;
        AddLog(UTF8Encode('Открываю каталог записанного замера: ') +
          lMeasureDir);
      if not OpenDocument(lMeasureDir) then
        AddLog('Не удалось открыть каталог замера.');
    end;
  except
    on E: Exception do
      LogCommandError('Winpos button', E);
  end;
end;

function JsonQuoted(const AValue: string): string;
var
  lValue: string;
begin
  lValue := StringReplace(AValue, '\', '\\', [rfReplaceAll]);
  lValue := StringReplace(lValue, '"', '\"', [rfReplaceAll]);
  lValue := StringReplace(lValue, #13, '\r', [rfReplaceAll]);
  lValue := StringReplace(lValue, #10, '\n', [rfReplaceAll]);
  Result := '"' + lValue + '"';
end;

procedure TMainForm.ConfigureCoordinatorClient;
var
  lConfig: TRecorderCoordinatorClientConfig;
  lFileName: string;
begin
  FreeAndNil(fCoordinatorClient);
  lFileName := GetAppConfigDir + 'coordinator-client.ini';
  lConfig := TRecorderCoordinatorClientConfig.Create;
  lConfig.LoadFromFile(lFileName);
  fCoordinatorClient := TRecorderCoordinatorClient.Create(lConfig);
  fCoordinatorTimer := TTimer.Create(Self);
  fCoordinatorTimer.Interval := 250;
  fCoordinatorTimer.OnTimer := @CoordinatorTimerTimer;
  fCoordinatorTimer.Enabled := True;
  UpdateCoordinatorSnapshot;
  fCoordinatorClient.Start;
end;

function TMainForm.CoordinatorRuntimeState: string;
begin
  case fRecorder.StateMachine.State of
    rsStop:
      Result := 'stopped';
    rsPreviewArmed, rsPreview:
      Result := 'preview';
    rsRecordArmed, rsRecord:
      Result := 'recording';
  else
    Result := 'offline';
  end;
end;

function TMainForm.CoordinatorStateJson: string;
var
  lName: string;
  lUseComputerName: Boolean;
begin
  fCoordinatorClient.GetWorkstationName(lName, lUseComputerName);
  Result := Format('{"state":%s,"run_state":%s,"project_dir":%s,"sql_local_database":%s,' +
    '"workstation_name":%s,"use_computer_name":%s}',
    [JsonQuoted(CoordinatorRuntimeState),
     JsonQuoted(TRecorderStateMachine.StateToString(
       fRecorder.StateMachine.State)), JsonQuoted(fProjectConfigDir),
     JsonQuoted(fRecorder.SqlDbManager.Config.LocalDatabaseFileName),
     JsonQuoted(lName), LowerCase(BoolToStr(lUseComputerName, True))]);
end;

function TMainForm.CoordinatorRecordingJson(ACompleted: Boolean): string;
var
  lDir, lMera, lMeasureName, lStarted, lFinished, lProject, lHost,
  lShareName: string;
  lActive: Boolean;
  lLocalMera: string;
  lPayload: TJSONObject;
begin
  lActive := (fRecorder <> nil) and
    (fRecorder.StateMachine.State = rsRecord);
  if lActive and (fRecordFrameManager <> nil) then
    lDir := fRecordFrameManager.CurrentFrameDir
  else
    lDir := LastRecordedMeasureDir;
  lMeasureName := ExtractFileName(ExcludeTrailingPathDelimiter(lDir));
  if lMeasureName <> '' then
    lMera := RecorderMeraFileName(lDir)
  else
  begin
    lMera := '';
    lMeasureName := 'Запись RecorderLnx';
  end;
  lShareName := Trim(fRecorder.RunSettings.RecordShareName);
  lLocalMera := lMera;
  lHost := Trim(RecorderComputerName);
  if (lMera <> '') and (lHost <> '') and (lShareName <> '') then
    lMera := 'smb://' + lHost + '/' + lShareName + '/' +
      RecorderMeraRelativeFileName(lMeasureName);
  if fCoordinatorRecordingStartedUtc > 0 then
    lStarted := DateToISO8601(fCoordinatorRecordingStartedUtc, True)
  else
    lStarted := '';
  if ACompleted then
    lFinished := DateToISO8601(RecorderCoordinatorUtcNow, True)
  else
    lFinished := '';
  lProject := ExtractFileName(ExcludeTrailingPathDelimiter(fProjectConfigDir));
  Result := Format(
    '{"recording_id":%s,"active":%s,"state":%s,"local_path":%s,"entry_file":%s,' +
    '"available":%s,"started_utc":%s,"finished_utc":%s,"display_name":%s,"project_name":%s}',
    [JsonQuoted(fCoordinatorRecordingId), LowerCase(BoolToStr(lActive, True)),
     JsonQuoted(CoordinatorRuntimeState),
     JsonQuoted(lDir), JsonQuoted(lMera),
     LowerCase(BoolToStr((lDir <> '') and DirectoryExists(lDir), True)),
     JsonQuoted(lStarted), JsonQuoted(lFinished),
     JsonQuoted(lMeasureName), JsonQuoted(lProject)]);
  if ACompleted then
  begin
    { CloseRecordFrame closes the writer before constructing this payload. }
    lPayload := TJSONObject(GetJSON(Result));
    try
      lPayload.Add('package_manifest', RecorderBuildMeraManifest(lDir, lLocalMera));
      Result := lPayload.AsJSON;
    finally
      lPayload.Free;
    end;
  end;
end;

procedure TMainForm.UpdateCoordinatorSnapshot;
begin
  if fCoordinatorClient <> nil then
    fCoordinatorClient.UpdateSnapshot(CoordinatorStateJson,
      CoordinatorRecordingJson);
end;

procedure TMainForm.ExecuteCoordinatorCommand(
  ACommand: TRecorderCoordinatorCommand);
var
  lCode: TRecorderCoordinatorResultCode;
  lText, lPayload: string;
  lCommandPayload: TJSONData;
  lAllowedData: TJSONData;
  lAllowedArray: TJSONArray;
  lAllowedNames: TStringList;
  lAllowedResult: TJSONObject;
  lIndex: Integer;
  lFirebirdHost, lWorkstationName: string;
  lSqlRecordingEnabled, lUseComputerName: Boolean;
begin
  if (ACommand.ExecuteAtUtc > 0) and
    (ACommand.ExecuteAtUtc > RecorderCoordinatorUtcNow) then
  begin
    if fScheduledCoordinatorCommand <> nil then
    begin
      fCoordinatorClient.CompleteCommand(ACommand, rcrcNotReady,
        'Another scheduled command is pending', '{}');
      Exit;
    end;
    fScheduledCoordinatorCommand := ACommand;
    Exit;
  end;

  lCode := rcrcNoError;
  lText := 'OK';
  lPayload := '{}';
  try
    if (ACommand.DeadlineUtc > 0) and
      (ACommand.DeadlineUtc < RecorderCoordinatorUtcNow) then
    begin
      lCode := rcrcTimeout;
      lText := 'Command deadline expired';
    end
    else if SameText(ACommand.CommandType, 'state.get') then
      lPayload := CoordinatorStateJson
    else if SameText(ACommand.CommandType, 'workstation.name.get') or
      SameText(ACommand.CommandType, 'workstation.name.set') then
    begin
      if SameText(ACommand.CommandType, 'workstation.name.set') then
      begin
        if not fCoordinatorClient.AllowRemoteControl then
        begin
          lCode := rcrcAccessDenied;
          lText := 'Remote managed actions are disabled';
        end
        else
        begin
          lCommandPayload := GetJSON(ACommand.PayloadJson);
          try
            if not (lCommandPayload is TJSONObject) then
              raise Exception.Create('Command payload must be a JSON object');
            fCoordinatorClient.SetWorkstationName(
              TJSONObject(lCommandPayload).Get('name', ''),
              TJSONObject(lCommandPayload).Get('use_computer_name', False));
          finally
            lCommandPayload.Free;
          end;
        end;
      end;
      if lCode = rcrcNoError then
      begin
        fCoordinatorClient.GetWorkstationName(lWorkstationName, lUseComputerName);
        lPayload := Format('{"name":%s,"workstation_name":%s,"use_computer_name":%s}',
          [JsonQuoted(lWorkstationName), JsonQuoted(lWorkstationName),
           LowerCase(BoolToStr(lUseComputerName, True))]);
      end;
    end
    else if SameText(ACommand.CommandType, 'recording.current.get') or
      SameText(ACommand.CommandType, 'recording.get') or
      SameText(ACommand.CommandType, 'recording.location.resolve') then
      lPayload := CoordinatorRecordingJson
    else if SameText(ACommand.CommandType, 'recording.prepare') then
    begin
      if fRecorder.StateMachine.State <> rsStop then
      begin
        lCode := rcrcNotReady;
        lText := 'Recorder must be stopped before prepare';
      end;
    end
    else if SameText(ACommand.CommandType, 'recording.preview') then
    begin
      if not fCoordinatorClient.AllowRemoteControl then
      begin
        lCode := rcrcAccessDenied;
        lText := 'Remote recording control is disabled';
      end
      else if fRecorder.StateMachine.State <> rsPreview then
        fApplicationController.StartPreview;
    end
    else if SameText(ACommand.CommandType, 'recording.start_at') or
      SameText(ACommand.CommandType, 'recording.start') then
    begin
      if not fCoordinatorClient.AllowRemoteControl then
      begin
        lCode := rcrcAccessDenied;
        lText := 'Remote recording control is disabled';
      end
      else if fRecorder.StateMachine.State = rsRecord then
      begin
        lCode := rcrcAlreadyRecording;
        lText := 'Recorder is already recording';
      end
      else
      begin
        fCoordinatorCorrelationId := ACommand.CorrelationId;
        fApplicationController.StartRecord;
      end;
    end
    else if SameText(ACommand.CommandType, 'recording.stop') then
    begin
      if not fCoordinatorClient.AllowRemoteControl then
      begin
        lCode := rcrcAccessDenied;
        lText := 'Remote recording control is disabled';
      end
      else if fRecorder.StateMachine.State <> rsStop then
        fApplicationController.Stop;
    end
    else if SameText(ACommand.CommandType, 'config.get') then
      lPayload := Format('{"project_dir":%s,"mera_files_path":%s}',
        [JsonQuoted(fProjectConfigDir), JsonQuoted(RecorderMeraFilesPath)])
    else if SameText(ACommand.CommandType, 'config.sql_database.set') then
    begin
      { This is a deliberately narrow managed action: it changes only the
        Firebird endpoint. General remote project/config editing remains
        protected by AllowRemoteConfig. }
      if not fCoordinatorClient.AllowRemoteControl then
      begin
        lCode := rcrcAccessDenied;
        lText := 'Remote managed actions are disabled';
      end
      else
      begin
        lCommandPayload := GetJSON(ACommand.PayloadJson);
        try
          if not (lCommandPayload is TJSONObject) then
            raise Exception.Create('Command payload must be a JSON object');
          lFirebirdHost := Trim(TJSONObject(lCommandPayload).Get('host', ''));
          if lFirebirdHost = '' then
            raise Exception.Create('Firebird host is empty');
          fRecorder.SqlDbManager.Config.ApplyRemoteServerAddress(lFirebirdHost,
            TJSONObject(lCommandPayload).Get('port', 3050),
            TJSONObject(lCommandPayload).Get('server_database', ''));
          fRecorder.SqlDbManager.SaveConfig;
          fRecorder.SqlDbManager.Reload;
          lPayload := Format('{"host":%s}', [JsonQuoted(lFirebirdHost)]);
          AddLog(UTF8Encode('Настройки SQL БД изменены координатором: ') +
            lFirebirdHost + ':' + IntToStr(fRecorder.SqlDbManager.Config.Port));
        finally
          lCommandPayload.Free;
        end;
      end;
    end
    else if SameText(ACommand.CommandType, 'config.sql_recording.set') then
    begin
      if not fCoordinatorClient.AllowRemoteControl then
      begin
        lCode := rcrcAccessDenied;
        lText := 'Remote managed actions are disabled';
      end
      else
      begin
        lCommandPayload := GetJSON(ACommand.PayloadJson);
        try
          if not (lCommandPayload is TJSONObject) then
            raise Exception.Create('Command payload must be a JSON object');
          lSqlRecordingEnabled := TJSONObject(lCommandPayload).Get(
            'enabled', False);
          fRecorder.SqlDbManager.ApplyRemoteRecordingSettings(
            lSqlRecordingEnabled,
            TJSONObject(lCommandPayload).Get('record_period_ms', 0));
          fUpdatingSqlDbRecording := True;
          try
            cbSqlDbRecording.Checked := lSqlRecordingEnabled;
          finally
            fUpdatingSqlDbRecording := False;
          end;
          PublishSqlDbControlState(lSqlRecordingEnabled);
          lPayload := Format('{"enabled":%s,"record_period_ms":%d}',
            [LowerCase(BoolToStr(lSqlRecordingEnabled, True)),
             fRecorder.SqlDbManager.Config.RecordPeriodMs]);
          if lSqlRecordingEnabled then
            AddLog(UTF8Encode('SQL-запись включена координатором'))
          else
            AddLog(UTF8Encode('SQL-запись выключена координатором'));
        finally
          lCommandPayload.Free;
        end;
      end;
    end
    else if SameText(ACommand.CommandType,
      'config.sql_allowed_channels.get') then
    begin
      lAllowedResult := TJSONObject.Create;
      try
        lAllowedArray := TJSONArray.Create;
        for lIndex := 0 to
          fRecorder.SqlDbManager.Config.AllowedSignalNames.Count - 1 do
          lAllowedArray.Add(
            fRecorder.SqlDbManager.Config.AllowedSignalNames[lIndex]);
        lAllowedResult.Add('configured',
          fRecorder.SqlDbManager.Config.AllowedSignalSelectionConfigured);
        lAllowedResult.Add('allowed_channels', lAllowedArray);
        lPayload := lAllowedResult.AsJSON;
      finally
        lAllowedResult.Free;
      end;
    end
    else if SameText(ACommand.CommandType,
      'config.sql_allowed_channels.set') then
    begin
      if not fCoordinatorClient.AllowRemoteControl then
      begin
        lCode := rcrcAccessDenied;
        lText := 'Remote managed actions are disabled';
      end
      else if fRecorder.StateMachine.State <> rsStop then
      begin
        lCode := rcrcNotReady;
        lText := 'Recorder must be stopped before SQL channel selection';
      end
      else
      begin
        lCommandPayload := GetJSON(ACommand.PayloadJson);
        lAllowedNames := TStringList.Create;
        try
          if not (lCommandPayload is TJSONObject) then
            raise Exception.Create('Command payload must be a JSON object');
          lAllowedData := TJSONObject(lCommandPayload).Find(
            'allowed_channels');
          if not (lAllowedData is TJSONArray) then
            raise Exception.Create('allowed_channels array is required');
          lAllowedNames.CaseSensitive := False;
          lAllowedNames.Sorted := True;
          lAllowedNames.Duplicates := dupIgnore;
          for lIndex := 0 to TJSONArray(lAllowedData).Count - 1 do
            lAllowedNames.Add(TJSONArray(lAllowedData).Strings[lIndex]);
          fRecorder.SqlDbManager.ApplyAllowedSignals(lAllowedNames,
            fRecorder.TagRegistry);
          lPayload := Format('{"allowed_count":%d,"local_count":%d}',
            [lAllowedNames.Count,
             fRecorder.SqlDbManager.Config.SignalNames.Count]);
          AddLog(Format(
            'Координатор применил разрешённые SQL-каналы: всего %d, локально %d',
            [lAllowedNames.Count,
             fRecorder.SqlDbManager.Config.SignalNames.Count]));
        finally
          lAllowedNames.Free;
          lCommandPayload.Free;
        end;
      end;
    end
    else
    begin
      lCode := rcrcInvalidCommand;
      lText := 'Unsupported command: ' + ACommand.CommandType;
    end;
  except
    on E: Exception do
    begin
      lCode := rcrcInternalError;
      lText := E.Message;
    end;
  end;
  UpdateCoordinatorSnapshot;
  fCoordinatorClient.CompleteCommand(ACommand, lCode, lText, lPayload);
end;

procedure TMainForm.CoordinatorTimerTimer(Sender: TObject);
var
  lCommand: TRecorderCoordinatorCommand;
begin
  UpdateCoordinatorSnapshot;
  ReportSqlDbError;
  if (fScheduledCoordinatorCommand <> nil) and
    (fScheduledCoordinatorCommand.ExecuteAtUtc <= RecorderCoordinatorUtcNow) then
  begin
    lCommand := fScheduledCoordinatorCommand;
    fScheduledCoordinatorCommand := nil;
    ExecuteCoordinatorCommand(lCommand);
  end;
  if (fCoordinatorClient = nil) or
    (fScheduledCoordinatorCommand <> nil) then Exit;
  lCommand := fCoordinatorClient.PopCommand;
  if lCommand <> nil then
    ExecuteCoordinatorCommand(lCommand);
end;
procedure TMainForm.btnSaveConfigClick(Sender: TObject);
begin
  SaveCurrentConfigClick(Sender);
end;

function TMainForm.LastRecordedMeasureDir: string;
var
  lFrameNo: Integer;
begin
  Result := '';
  if fRecordFrameManager = nil then
    Exit;

  if fRecordFrameManager.Recording and
    (fRecordFrameManager.CurrentFrameDir <> '') and
    DirectoryExists(fRecordFrameManager.CurrentFrameDir) then
    Exit(IncludeTrailingPathDelimiter(fRecordFrameManager.CurrentFrameDir));

  if (fLastRecordFrameDir <> '') and DirectoryExists(fLastRecordFrameDir) then
    Exit(IncludeTrailingPathDelimiter(fLastRecordFrameDir));

  lFrameNo := fRecordFrameManager.FindLastFrameNo;
  if lFrameNo <= 0 then
    Exit;

  Result := IncludeTrailingPathDelimiter(fRecordFrameManager.RootDir) +
    TRecorderRecordFrameManager.FormatFrameName(lFrameNo);
  if DirectoryExists(Result) then
    Result := IncludeTrailingPathDelimiter(Result)
  else
    Result := '';
end;

procedure TMainForm.btnSettingsClick(Sender: TObject);
var
  I: Integer;
  lChanges: TRecorderConfigurationChangeSet;
  lDataSourcesChanged: Boolean;
  lDataUpdateChanged: Boolean;
  lOldDataUpdateMs: Cardinal;
  lReconfigureErrors: TStringList;
  lResult: TRecorderConfigurationResult;
  lSourcesWereRunning: Boolean;
  lSettingsAccepted: Boolean;
  lPluginConfigEntered: Boolean;
  lExitStarted: QWord;
  lStepStarted: QWord;
begin
  lPluginConfigEntered := False;
  lOldDataUpdateMs := fRecorder.RunSettings.DataUpdateMs;
  lSourcesWereRunning := False;
  lChanges := TRecorderConfigurationChangeSet.Create(
    fConfigurationService.CaptureState, nil);
  try
    try
      if fRecorder.StateMachine.State = rsRecord then
      begin
        fApplicationController.Stop;
        AddLog('Configuration mode requested: recording stopped before settings.');
      end;
      AddLog('Configuration mode: settings dialog opened.');
      fPluginRuntime.NotifyAll(PN_ENTERRCCONFIG);
      lPluginConfigEntered := True;
      lSourcesWereRunning := fRecorder.DataSources.Running;
      lDataSourcesChanged := False;
      lSettingsAccepted := ShowRecorderSettingsDialog(Self, fRecorder,
        ilCommandButtons, ilCommandButtons, lDataSourcesChanged,
        fPluginRuntime, fCoordinatorClient);
      lExitStarted := GetTickCount64;
      if lSettingsAccepted then
      begin
        lDataUpdateChanged := lOldDataUpdateMs <>
          fRecorder.RunSettings.DataUpdateMs;
        if lDataUpdateChanged then
          for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
            RecorderTagUpdateAutoEstimatePortion(
              fRecorder.TagRegistry.Tags[I],
              fRecorder.TagRegistry.Tags[I].PollFrequencyHz,
              lOldDataUpdateMs, fRecorder.RunSettings.DataUpdateMs);
        ApplyDisplayTimingSettings;
        UpdateRecordFrameManager;
        lChanges.AfterState := fConfigurationService.CaptureState;
        lChanges.SourcesChanged := lDataSourcesChanged;
        lChanges.PrepareAlgorithmRuntime := True;
        lChanges.SyncEnabledStates := True;
        lStepStarted := GetTickCount64;
        lResult := fConfigurationService.Apply(lChanges);
        try
          LogConfigurationResult(lResult);
          if lResult.ErrorMessage <> '' then
            raise Exception.Create(lResult.ErrorMessage);
        finally
          lResult.Free;
        end;
        RecorderDebugLog(Format('[SETTINGS-PERF] apply=%dms',
          [GetTickCount64 - lStepStarted]));
        UpdateActiveSourceIds;
        if lDataUpdateChanged then
        begin
          StopDataSources;
          lReconfigureErrors := TStringList.Create;
          try
            if not fRecorder.DataSources.ReconfigureAll(
              fRecorder.RunSettings.DataUpdateMs, lReconfigureErrors) then
              raise ERecorderDataSourceError.Create(
                Trim(lReconfigureErrors.Text));
            EnsureTagSignalBufferCapacities;
          finally
            lReconfigureErrors.Free;
          end;
          if lSourcesWereRunning then
            StartDataSources;
        end
        else
          EnsureTagSignalBufferCapacities;
        AddLog('Project settings applied.');
      end
      else
        AddLog('Configuration mode: settings dialog closed without applying OK.');

      { Apply inside the dialog may update registry even before it closes. }
      lStepStarted := GetTickCount64;
      RebuildTagList(edTagSearch.Text);
      RefreshActivePageAfterSettings;
      RecorderDebugLog(Format(
        '[SETTINGS-PERF] refresh-list-and-page=%dms accepted=%s total-exit=%dms',
        [GetTickCount64 - lStepStarted, BoolToStr(lSettingsAccepted, True),
         GetTickCount64 - lExitStarted]));
    except
      on E: Exception do
        LogCommandError('Settings', E);
    end;
  finally
    if lPluginConfigEntered then
      try
        fPluginRuntime.NotifyAll(PN_LEAVERCCONFIG);
      except
        on E: Exception do
          LogCommandError('Leave settings plugin notification', E);
      end;
    lChanges.Free;
  end;
end;

procedure TMainForm.sgFormularMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
var
  lCol: Integer;
  lRow: Integer;
  lTagName: string;
begin
  if (Button <> mbLeft) or not (ssDouble in Shift) or
    (fBuiltInForms = nil) then
    Exit;
  sgFormular.MouseToCell(X, Y, lCol, lRow);
  lTagName := fBuiltInForms.DigitalTagNameAtRow(lRow);
  if lTagName = '' then Exit;
  FocusTagInList(lTagName);
end;

procedure TMainForm.btnViewModeClick(Sender: TObject);
begin
  EnsureBaseToolbar;
  if Sender = btnViewMessages then
    fBuiltInForms.SetDigitalViewMode(rdvmMessages)
  else
    fBuiltInForms.SetDigitalViewMode(rdvmTags);
  RenderDigitalPage(True);
end;

procedure TMainForm.cbShowRawCodesChange(Sender: TObject);
begin
  EnsureBaseToolbar;
  fBuiltInForms.SetShowRawCodes(cbShowRawCodes.Checked);
end;

procedure TMainForm.btnSqlDbClick(Sender: TObject);
var
  lFileName: string;
begin
  lFileName := RecorderProjectSqlConfigFileName(fProjectConfigDir);
  try
    if ShowRecorderSqlDbSettings(Self, lFileName, fRecorder.TagRegistry,
      @SqlDbSignalsDeleted) then
    begin
      fRecorder.SqlDbManager.Configure(lFileName);
      ReplaceRuntimeSource(CRecorderSqlSourceId);
      fUpdatingSqlDbRecording := True;
      try
        cbSqlDbRecording.Checked := fRecorder.SqlDbManager.RecordingEnabled;
      finally
        fUpdatingSqlDbRecording := False;
      end;
      AddLog('SQL database settings applied.');
    end;
  except
    on E: Exception do LogCommandError('SQL database settings', E);
  end;
end;

procedure TMainForm.SqlDbSignalsDeleted(ASignalNames: TStrings);
var
  lResult: TRecorderSqlDbProjectSyncResult;
begin
  if (ASignalNames = nil) or (ASignalNames.Count = 0) or
     (fRecorder = nil) or (fRecorder.SqlDbManager = nil) then
    Exit;

  lResult := TRecorderSqlDbProjectManager.RemoveSignals(
    fRecorder.SqlDbManager.Config, fFormManager, ASignalNames);
  if lResult.ConfigSignalCount > 0 then
    fRecorder.SqlDbManager.SaveConfig;
  if lResult.TrendLineCount > 0 then
  begin
    SaveDetachedFormPlacements;
    SaveRecorderProjectGui(fProjectConfigDir, fFormManager);
    RenderActivePage;
  end;
  if (lResult.ConfigSignalCount > 0) or (lResult.TrendLineCount > 0) then
    AddLog(Format('SQLdb deleted channels synchronized: write flags=%d, SQL trend lines=%d.',
      [lResult.ConfigSignalCount, lResult.TrendLineCount]));
end;

procedure TMainForm.cbSqlDbRecordingChange(Sender: TObject);
begin
  if fUpdatingSqlDbRecording or (fRecorder = nil) then Exit;
  try
    fRecorder.SqlDbManager.SetRecordingEnabled(cbSqlDbRecording.Checked);
    PublishSqlDbControlState(fRecorder.SqlDbManager.RecordingEnabled);
  except
    on E: Exception do
    begin
      fUpdatingSqlDbRecording := True;
      try
        cbSqlDbRecording.Checked := fRecorder.SqlDbManager.RecordingEnabled;
      finally
        fUpdatingSqlDbRecording := False;
      end;
      LogCommandError('SQL database switch', E);
    end;
  end;
end;

procedure TMainForm.PublishSqlDbControlState(AEnabled: Boolean);
var
  lTime: TRecorderTimeSnapshot;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) or
    (fRecorder.TimeSystem = nil) then Exit;
  if fRecorder.TagRegistry.FindByName(CRecorderSqlDbControlTagName) = nil then Exit;
  lTime := fRecorder.TimeSystem.Snapshot;
  fRecorder.TagRegistry.PublishValue(CRecorderSqlDbControlTagName,
    lTime.ElapsedSec, Ord(AEnabled));
end;

procedure TMainForm.btnClearSearchClick(Sender: TObject);
begin
  edTagSearch.Text := '';
end;

procedure TMainForm.edTagSearchChange(Sender: TObject);
begin
  RebuildTagList(edTagSearch.Text);
end;


function TMainForm.CurrentRecordRootDir: string;
begin
  Result := '';
  if fRecorder.RunSettings <> nil then
    Result := Trim(fRecorder.RunSettings.RecordRootDir);
  Result := RecorderProjectRecordsDir(fProjectConfigDir, Result);
end;

procedure TMainForm.UpdateRecordFrameManager;
var
  lRootDir: string;
begin
  lRootDir := CurrentRecordRootDir;
  if (fRecordFrameManager <> nil) and SameText(fRecordFrameManager.RootDir, lRootDir) then
  begin
    UpdateMainCaption;
    Exit;
  end;

  FreeAndNil(fRecordFrameManager);
  fRecordFrameManager := TRecorderRecordFrameManager.Create(lRootDir);
  UpdateMainCaption;
end;

procedure TMainForm.LogStartupPaths;
begin
  AddLog('Mera Files: ' + RecorderMeraFilesPath);
  AddLog('Program directory: ' + RecorderProgramDir);
  AddLog('USML directory: ' + CurrentRecordRootDir);
  AddLog('Log file: ' + RecorderDebugLogFileName);
end;

function TMainForm.CurrentMeasureDir: string;
var
  lFrameNo: Integer;
begin
  Result := '';
  if fRecordFrameManager = nil then
    Exit;

  if fRecordFrameManager.Recording and
    (fRecordFrameManager.CurrentFrameDir <> '') then
  begin
    Result := IncludeTrailingPathDelimiter(fRecordFrameManager.CurrentFrameDir);
    Exit;
  end;

  lFrameNo := fRecordFrameManager.FindLastFrameNo + 1;
  Result := RecorderMeasureDir(fRecordFrameManager.RootDir,
    TRecorderRecordFrameManager.FormatFrameName(lFrameNo));
end;
procedure TMainForm.UpdateMainCaption;
var
  lCaption: string;
begin
  lCaption := CRecorderLnxCaption + ' - ' + fProjectConfigDir +
    ' - MERA: ' + CurrentMeasureDir;
  if (fFormManager <> nil) and (fFormManager.ActivePage <> nil) then
    lCaption := lCaption + ' - ' + fFormManager.ActivePage.Title;
  Caption := lCaption;
end;

function TMainForm.LastRecordedMeraFileName: string;
var
  lFrameDir: string;
begin
  Result := '';
  lFrameDir := LastRecordedMeasureDir;
  if lFrameDir = '' then
    Exit;
  Result := RecorderMeraFileName(lFrameDir);
  if not FileExists(Result) then
    Result := '';
end;
procedure TMainForm.AddLog(const AMessage: string; AKind: TRecorderLogKind);
var
  lLine: string;
begin
  lLine := FormatDateTime('hh:nn:ss.zzz', Now) + ' ' + AMessage;
  if fLogLines <> nil then
    fLogLines.AddObject(lLine, TObject(PtrInt(Ord(AKind))));
  if (mmLog <> nil) and LogKindVisible(AKind) then
    mmLog.Lines.Insert(0, lLine);
  RecorderDebugLog(lLine);
end;

procedure TMainForm.BringForwardClick(Sender: TObject);
begin
  if fFormEditor <> nil then
    fFormEditor.BringSelectedForward;
end;

procedure TMainForm.SendBackwardClick(Sender: TObject);
begin
  if fFormEditor <> nil then
    fFormEditor.SendSelectedBackward;
end;

procedure TMainForm.BringToFrontClick(Sender: TObject);
begin
  if fFormEditor <> nil then
    fFormEditor.BringSelectedToFront;
end;

procedure TMainForm.SendToBackClick(Sender: TObject);
begin
  if fFormEditor <> nil then
    fFormEditor.SendSelectedToBack;
end;

procedure TMainForm.SplitterRightMoved(Sender: TObject);
begin
  SaveMainWindowLayout;
end;

procedure TMainForm.EnsureLogPanel;
begin
  if (fLogPanel <> nil) or (pnMain = nil) or (mmLog = nil) or
    (SplitterLog = nil) then
    Exit;

  fLogPanel := TPanel.Create(Self);
  fLogPanel.Parent := pnMain;
  fLogPanel.Align := alBottom;
  fLogPanel.BevelOuter := bvNone;
  fLogPanel.Height := mmLog.Height + 26;
  mmLog.Parent := fLogPanel;
  mmLog.Align := alClient;
  SplitterLog.ResizeControl := fLogPanel;
  SplitterLog.MinSize := 40;
  SplitterLog.AutoSnap := True;
  SplitterLog.OnMoved := @LogSplitterMoved;
  fLogExpandedHeight := fLogPanel.Height;
end;

procedure TMainForm.EnsureLogToggleButton;
begin
  if (fLogToggleButton <> nil) or (pnDataView = nil) then
    Exit;
  fLogToggleButton := TSpeedButton.Create(Self);
  fLogToggleButton.Parent := pnDataView;
  fLogToggleButton.Align := alRight;
  fLogToggleButton.Width := 126;
  fLogToggleButton.Caption := 'Свернуть журнал';
  fLogToggleButton.Hint := 'Свернуть или показать нижний журнал';
  fLogToggleButton.ShowHint := True;
  fLogToggleButton.OnClick := @LogToggleClick;
end;

procedure TMainForm.LogToggleClick(Sender: TObject);
var
  lShowLog: Boolean;
begin
  if (fLogPanel = nil) or (SplitterLog = nil) then
    Exit;
  lShowLog := not fLogPanel.Visible;
  if lShowLog then
  begin
    fLogPanel.Visible := True;
    SplitterLog.Visible := True;
    fLogPanel.Height := Max(66, fLogExpandedHeight);
    fLogToggleButton.Caption := 'Свернуть журнал';
  end
  else
  begin
    fLogExpandedHeight := fLogPanel.Height;
    fLogPanel.Visible := False;
    SplitterLog.Visible := False;
    fLogToggleButton.Caption := 'Показать журнал';
  end;
end;

procedure TMainForm.LogSplitterMoved(Sender: TObject);
begin
  if fLogPanel <> nil then
    fLogExpandedHeight := fLogPanel.Height;
end;

procedure TMainForm.AddPluginLog(const AMessage: string);
begin
  AddLog(AMessage, rlkSystem);
end;

procedure TMainForm.AboutMenuClick(Sender: TObject);
begin
  MessageDlg('О программе',
    'RecorderLnx' + LineEnding +
    'Версия: ' + CRecorderLnxVersion + LineEnding +
    'Артикул ПО: ' + RecorderSoftwareArticle,
    mtInformation, [mbOK], 0);
end;

procedure TMainForm.EnsureMainMenu;
var
  lAboutItem: TMenuItem;
  lFileItem: TMenuItem;
begin
  if fMainMenu <> nil then
    Exit;
  fMainMenu := TMainMenu.Create(Self);
  lFileItem := TMenuItem.Create(fMainMenu);
  lFileItem.Caption := 'Файл';
  fMainMenu.Items.Add(lFileItem);
  lAboutItem := TMenuItem.Create(fMainMenu);
  lAboutItem.Caption := 'О программе...';
  lAboutItem.OnClick := @AboutMenuClick;
  lFileItem.Add(lAboutItem);
  Menu := fMainMenu;
end;

procedure TMainForm.EnsureLogFilterPanel;
begin
  if fLogFilterPanel <> nil then
    Exit;

  fLogFilterPanel := TPanel.Create(Self);
  if fLogPanel <> nil then
    fLogFilterPanel.Parent := fLogPanel
  else
    fLogFilterPanel.Parent := pnMain;
  fLogFilterPanel.Align := alBottom;
  fLogFilterPanel.Height := 26;
  fLogFilterPanel.BevelOuter := bvNone;

  fLogShowSystemCheck := TCheckBox.Create(Self);
  fLogShowSystemCheck.Parent := fLogFilterPanel;
  fLogShowSystemCheck.SetBounds(8, 3, 86, 20);
  fLogShowSystemCheck.Caption := #$D0#$A1#$D0#$B8#$D1#$81#$D1#$82#$D0#$B5#$D0#$BC#$D0#$B0;
  fLogShowSystemCheck.Checked := True;
  fLogShowSystemCheck.OnChange := @LogFilterChanged;

  fLogShowDataCheck := TCheckBox.Create(Self);
  fLogShowDataCheck.Parent := fLogFilterPanel;
  fLogShowDataCheck.SetBounds(102, 3, 74, 20);
  fLogShowDataCheck.Caption := #$D0#$94#$D0#$B0#$D0#$BD#$D0#$BD#$D1#$8B#$D0#$B5;
  fLogShowDataCheck.Checked := True;
  fLogShowDataCheck.OnChange := @LogFilterChanged;

  fLogShowAlarmsCheck := TCheckBox.Create(Self);
  fLogShowAlarmsCheck.Parent := fLogFilterPanel;
  fLogShowAlarmsCheck.SetBounds(184, 3, 82, 20);
  fLogShowAlarmsCheck.Caption := #$D0#$A2#$D1#$80#$D0#$B5#$D0#$B2#$D0#$BE#$D0#$B3#$D0#$B8;
  fLogShowAlarmsCheck.Checked := True;
  fLogShowAlarmsCheck.OnChange := @LogFilterChanged;

  fDeviceLogCheck := TCheckBox.Create(Self);
  fDeviceLogCheck.Parent := fLogFilterPanel;
  fDeviceLogCheck.SetBounds(274, 3, 190, 20);
  fDeviceLogCheck.Caption := 'Подробный лог устройств';
  fDeviceLogCheck.Checked := DeviceLogEnabled;
  fDeviceLogCheck.OnChange := @LogFilterChanged;
end;

procedure TMainForm.LogFilterChanged(Sender: TObject);
begin
  if fDeviceLogCheck <> nil then
    SetDeviceLogEnabled(fDeviceLogCheck.Checked);
  RefreshLogView;
end;

procedure TMainForm.RefreshLogView;
var
  I: Integer;
  lKind: TRecorderLogKind;
begin
  if (mmLog = nil) or (fLogLines = nil) then
    Exit;

  mmLog.Lines.BeginUpdate;
  try
    mmLog.Lines.Clear;
    for I := fLogLines.Count - 1 downto 0 do
    begin
      lKind := TRecorderLogKind(PtrInt(fLogLines.Objects[I]));
      if LogKindVisible(lKind) then
        mmLog.Lines.Add(fLogLines[I]);
    end;
  finally
    mmLog.Lines.EndUpdate;
  end;
end;

function TMainForm.LogKindVisible(AKind: TRecorderLogKind): Boolean;
begin
  case AKind of
    rlkSystem:
      Result := (fLogShowSystemCheck = nil) or fLogShowSystemCheck.Checked;
    rlkData:
      Result := (fLogShowDataCheck = nil) or fLogShowDataCheck.Checked;
    rlkAlarm:
      Result := (fLogShowAlarmsCheck = nil) or fLogShowAlarmsCheck.Checked;
  else
    Result := True;
  end;
end;

procedure TMainForm.InitializeFormPages;
var
  lPage: TRecorderFormPage;
begin
  fNextPageNo := 0;
  fNextComponentNo := 0;

  Inc(fNextPageNo);
  lPage := AddPageToModel(CRecorderDigitalFormPageId, 'Digital form');
  fFormManager.SetActivePageById(lPage.Id);

  Inc(fNextPageNo);
  AddPageToModel(CRecorderBaseFormPageId, 'Base page');

  RefreshPageButtons;
  RenderActivePage;
end;

function TMainForm.AddPageToModel(const AName,
  ATitle: string): TRecorderFormPage;
begin
  Result := fFormFactory.CreateBlankPage(AName, AName, ATitle);
  try
    fFormManager.AddPage(Result);
  except
    Result.Free;
    raise;
  end;
end;

procedure TMainForm.EnsurePageControl;
begin
  if fPageControl <> nil then
    Exit;

  fPageControl := TPageControl.Create(Self);
  fPageControl.Parent := pnToolbar;
  fPageControl.Left := btnAddPage.Left + btnAddPage.Width + 8;
  fPageControl.Top := 4;
  fPageControl.Width := pnToolbar.ClientWidth - fPageControl.Left - 8;
  fPageControl.Height := pnToolbar.ClientHeight - 8;
  fPageControl.Anchors := [akLeft, akTop, akRight];
  fPageControl.TabOrder := 0;
  fPageControl.OnChange := @PageControlChange;
end;

procedure TMainForm.RefreshPageButtons;
var
  I: Integer;
  lTabIndex: Integer;
  lVisiblePageCount: Integer;
  lPage: TRecorderFormPage;
  lTab: TTabSheet;
  lActiveIndex: Integer;
begin
  EnsurePageControl;

  fSyncingPages := True;
  try
    lVisiblePageCount := 0;
    for I := 0 to fFormManager.PageCount - 1 do
      if not fFormManager.Pages[I].Detached then
        Inc(lVisiblePageCount);

    while fPageControl.PageCount < lVisiblePageCount do
    begin
      lTab := TTabSheet.Create(fPageControl);
      lTab.PageControl := fPageControl;
    end;

    while fPageControl.PageCount > lVisiblePageCount do
      fPageControl.Pages[fPageControl.PageCount - 1].Free;

    lActiveIndex := -1;
    lTabIndex := 0;
    for I := 0 to fFormManager.PageCount - 1 do
    begin
      lPage := fFormManager.Pages[I];
      if lPage.Detached then
        Continue;
      fPageControl.Pages[lTabIndex].Caption := lPage.Title;
      fPageControl.Pages[lTabIndex].Tag := I;

      if lPage = fFormManager.ActivePage then
        lActiveIndex := lTabIndex;
      Inc(lTabIndex);
    end;

    if lActiveIndex >= 0 then
      fPageControl.ActivePageIndex := lActiveIndex
    else if fPageControl.PageCount > 0 then
      fPageControl.ActivePageIndex := 0;
  finally
    fSyncingPages := False;
  end;
end;

procedure TMainForm.RenderActivePage;
var
  lPage: TRecorderFormPage;
  lDetachedForm: TDetachedMnemonicForm;
begin
  lPage := fFormManager.ActivePage;

  if lPage = nil then
  begin
    ShowEditorSurface(False);
    ShowBaseToolbar(False);
    UpdateEditorAvailability(nil);
    UpdateMainCaption;
    Exit;
  end;

  UpdateMainCaption;
  UpdateEditorAvailability(lPage);

  if lPage.Id = CRecorderDigitalFormPageId then
    RenderDigitalPage
  else if lPage.Id = CRecorderBaseFormPageId then
    RenderBasePage
  else if IsUserMnemonicPage(lPage) then
  begin
    if lPage.Detached then
    begin
      SyncDetachedForms;
      lDetachedForm := FindDetachedForm(lPage.Id);
      if lDetachedForm <> nil then
      begin
        lDetachedForm.Show;
        lDetachedForm.BringToFront;
      end;
      ShowBaseToolbar(False);
      ShowEditorSurface(False);
      sgFormular.Visible := False;
    end
    else
      RenderMnemonicPage(lPage);
  end
  else
    RenderBuiltInPage(lPage);

  RefreshPageButtons;
end;

procedure TMainForm.RefreshActivePageAfterSettings;
var
  lPage: TRecorderFormPage;
begin
  lPage := fFormManager.ActivePage;
  if lPage = nil then
    Exit;

  if lPage.Id = CRecorderDigitalFormPageId then
    RenderDigitalPage(True)
  else if lPage.Id = CRecorderBaseFormPageId then
  begin
    fBuiltInForms.RefreshBase;
    fBuiltInForms.InvalidateBase;
  end
  else if IsUserMnemonicPage(lPage) and (fFormEditor <> nil) then
  begin
    fFormEditor.SetDataContext(fRecorder.TagRegistry, fRecorder.AlarmEngine,
      fRecorder.RunSettings.DisplayBufferMs / 1000);
    fFormEditor.RefreshLive;
  end;
end;

procedure TMainForm.DeferredRenderActivePage(Data: PtrInt);
begin
  fRenderActivePageQueued := False;
  if csDestroying in ComponentState then
    Exit;
  RenderActivePage;
end;

function TMainForm.FindDetachedForm(
  const APageId: string): TDetachedMnemonicForm;
var
  lIndex: Integer;
begin
  Result := nil;
  if fDetachedForms = nil then
    Exit;
  lIndex := fDetachedForms.IndexOf(APageId);
  if lIndex >= 0 then
    Result := TDetachedMnemonicForm(fDetachedForms.Objects[lIndex]);
end;

procedure TMainForm.SyncDetachedForms;
var
  I: Integer;
  lForm: TDetachedMnemonicForm;
  lPage: TRecorderFormPage;
begin
  if (fDetachedForms = nil) or (fFormManager = nil) then
    Exit;

  { Сначала скрываем окна страниц, которые вернули во вкладку или удалили. }
  for I := fDetachedForms.Count - 1 downto 0 do
  begin
    lForm := TDetachedMnemonicForm(fDetachedForms.Objects[I]);
    lPage := fFormManager.FindPageById(fDetachedForms[I]);
    if lPage = nil then
    begin
      lForm.DiscardDeletedPage;
      lForm.Free;
      fDetachedForms.Delete(I);
    end
    else if not lPage.Detached then
      lForm.Hide;
  end;

  for I := 0 to fFormManager.PageCount - 1 do
  begin
    lPage := fFormManager.Pages[I];
    if (not IsUserMnemonicPage(lPage)) or (not lPage.Detached) then
      Continue;
    lForm := FindDetachedForm(lPage.Id);
    if lForm = nil then
    begin
      lForm := TDetachedMnemonicForm.CreateForPage(Self, lPage,
        fComponentFactory, fRecorder.TagRegistry, fRecorder.AlarmEngine,
        fRecorder.RunSettings.DisplayBufferMs / 1000,
        ilCommandButtons, fProjectConfigDir,
        @DetachedFormAttach, @DetachedFormChanged);
      fDetachedForms.AddObject(lPage.Id, lForm);
    end;
    lForm.Caption := lPage.Title;
    lForm.Show;
  end;
end;

procedure TMainForm.ClearDetachedForms;
var
  I: Integer;
  lForm: TDetachedMnemonicForm;
begin
  if fDetachedForms = nil then
    Exit;
  for I := fDetachedForms.Count - 1 downto 0 do
  begin
    lForm := TDetachedMnemonicForm(fDetachedForms.Objects[I]);
    lForm.CloseForApplication;
    lForm.Free;
  end;
  fDetachedForms.Clear;
end;

procedure TMainForm.DetachedFormAttach(Sender: TObject);
begin
  RefreshPageButtons;
  RenderActivePage;
end;

procedure TMainForm.DetachedFormChanged(Sender: TObject);
begin
  FormEditorChanged;
end;

procedure TMainForm.SaveDetachedFormPlacements;
var
  I: Integer;
begin
  if fDetachedForms = nil then
    Exit;
  for I := 0 to fDetachedForms.Count - 1 do
    TDetachedMnemonicForm(fDetachedForms.Objects[I]).SavePlacement;
end;

procedure TMainForm.EditModeClick(Sender: TObject);
begin
  if fFormEditor <> nil then
    fFormEditor.Enabled := (fEditModeButton <> nil) and fEditModeButton.Down and
      IsUserMnemonicPage(fFormManager.ActivePage);
end;

function TMainForm.AddEditMnemoToolBarButton(ALeft, AImageIndex: Integer;
  const AHint: string; AOnClick: TNotifyEvent; AGroupIndex: Integer;
  AAllowAllUp: Boolean; AEnabled: Boolean; const ACaption: string;
  AImageWidth: Integer): TSpeedButton;
begin
  Result := TSpeedButton.Create(Self);
  Result.Parent := fEditorToolbar;
  Result.Left := ALeft;
  Result.Top := 4;
  if AImageIndex >= 0 then
  begin
    Result.Width := 30;
    Result.Height := 24;
    Result.Caption := '';
    Result.Images := ilCommandButtons;
    Result.ImageIndex := AImageIndex;
    Result.ImageWidth := AImageWidth;
  end
  else
  begin
    Result.Width := 24;
    Result.Height := 24;
    Result.Caption := ACaption;
  end;
  Result.Hint := AHint;
  Result.ShowHint := True;
  Result.GroupIndex := AGroupIndex;
  Result.AllowAllUp := AAllowAllUp;
  Result.Enabled := AEnabled;
  Result.OnClick := AOnClick;
end;

procedure TMainForm.EnsureEditorSurface;
var
  I: Integer;
  lNextLeft: Integer;
  lButton: TSpeedButton;
begin
  if fEditorShell <> nil then
    Exit;

  fEditorShell := TPanel.Create(Self);
  fEditorShell.Parent := pnMain;
  fEditorShell.Align := alClient;
  fEditorShell.BevelOuter := bvNone;
  fEditorShell.Visible := False;

  fEditorToolbar := TPanel.Create(Self);
  fEditorToolbar.Parent := fEditorShell;
  fEditorToolbar.Align := alTop;
  fEditorToolbar.Height := 32;
  fEditorToolbar.BevelOuter := bvLowered;

  fEditModeButton := AddEditMnemoToolBarButton(4, CIconEditForm, 'Edit mnemonic', @EditModeClick, 1, True);
  fComponentPalette := TRecorderComponentPalette.Create(Self,
    fComponentFactory, fEditorToolbar, ilCommandButtons, @PaletteIconIndex,
    @PaletteFactorySelected);
  fComponentPalette.GroupIndex := 2;
  fComponentPalette.AllowAllUp := True;
  fComponentPalette.ConfigureGroup(CRecorderPaletteGroupCharts, 'Графики',
    'Графики', 'trend');
  fComponentPalette.ConfigureGroup(CRecorderPaletteGroupIndicators,
    'Индикаторы', 'Индикаторы', 'digital-indicator');
  fComponentPalette.ConfigureGroup(CRecorderPaletteGroupImages,
    'Изображения', 'Изображения и 3D-сцены', '3d-view');
  fComponentPalette.ConfigureGroup(CRecorderPaletteGroupSignals,
    'Сигналы', 'Генератор сигналов и ЦАП', 'digital-indicator');
  lNextLeft := fComponentPalette.Build(38);
  for I := 0 to fEditorToolbar.ControlCount - 1 do
    if fEditorToolbar.Controls[I] is TSpeedButton then
    begin
      lButton := TSpeedButton(fEditorToolbar.Controls[I]);
      if lButton.PopupMenu <> nil then
        lButton.PopupMenu.OnPopup := @PaletteGroupOpening;
    end;
  fDeleteComponentButton := AddEditMnemoToolBarButton(lNextLeft, -1,
    'Удалить выбранное (Delete)', @btnDeleteComponentClick, 0, False, True, '-');
  Inc(lNextLeft, 28);
  AddEditMnemoToolBarButton(lNextLeft, -1,
    'На задний план (Ctrl+Shift+B)', @SendToBackClick, 0, False, True, '≪');
  Inc(lNextLeft, 28);
  AddEditMnemoToolBarButton(lNextLeft, -1,
    'На один слой назад (Ctrl+B)', @SendBackwardClick, 0, False, True, '<');
  Inc(lNextLeft, 28);
  AddEditMnemoToolBarButton(lNextLeft, -1,
    'На один слой вперёд (Ctrl+F)', @BringForwardClick, 0, False, True, '>');
  Inc(lNextLeft, 28);
  AddEditMnemoToolBarButton(lNextLeft, -1,
    'На передний план (Ctrl+Shift+F)', @BringToFrontClick, 0, False, True, '≫');

  fEditorCanvas := TPanel.Create(Self);
  fEditorCanvas.Parent := fEditorShell;
  fEditorCanvas.Align := alClient;
  fEditorCanvas.BevelOuter := bvNone;
  fEditorCanvas.Color := clWhite;
  fEditorCanvas.ParentBackground := False;
end;

procedure TMainForm.EnsureBaseToolbar;
begin
  if fBuiltInForms <> nil then Exit;
  fBuiltInForms := TRecorderBuiltInFormsFrame.Create(Self);
  fBuiltInForms.Parent := pnMain;
  fBuiltInForms.Align := alClient;
  fBuiltInForms.Visible := False;
  fBuiltInForms.Configure(fRecorder, fFormManager, sgFormular);
end;

procedure TMainForm.ShowEditorSurface(AVisible: Boolean);
begin
  EnsureEditorSurface;
  fEditorShell.Visible := AVisible;
  pnDataView.Visible := False;

  { The editor shell and the built-in digital grid share pnMain with the base
    oscillogram surface. When the editor is hidden we send it back explicitly so
    stale child-window pixels cannot stay above OpenGL charts until the next
    external repaint message. }
  if AVisible then
  begin
    sgFormular.Visible := False;
    fEditorShell.BringToFront;
  end
  else
  begin
    fEditorShell.SendToBack;
    sgFormular.Visible := True;
    sgFormular.BringToFront;
  end;
end;

procedure TMainForm.ShowBaseToolbar(AVisible: Boolean);
begin
  EnsureBaseToolbar;
  fBuiltInForms.SetBaseVisible(AVisible);
end;

function TMainForm.IsBuiltInPage(APage: TRecorderFormPage): Boolean;
begin
  EnsureBaseToolbar;
  Result := fBuiltInForms.IsBuiltInPage(APage);
end;

function TMainForm.IsUserMnemonicPage(APage: TRecorderFormPage): Boolean;
begin
  Result := (APage <> nil) and (not IsBuiltInPage(APage));
end;

{ Отрисовка цифрового формуляра со списком рассчитанных оценок }
procedure TMainForm.RenderDigitalPage(ARebuild: Boolean);
begin
  if not ARebuild then
  begin
    if fBuiltInForms <> nil then
      fBuiltInForms.RenderDigital(False);
    Exit;
  end;

  EnsureBaseToolbar;
  ShowBaseToolbar(False);
  fBuiltInForms.Visible := False;
  ShowEditorSurface(False);
  pnDataView.Visible := True;
  pnDataView.BringToFront;
  sgFormular.Visible := True;
  sgFormular.Align := alClient;
  fBuiltInForms.RenderDigital(ARebuild);
end;

procedure TMainForm.RenderBasePage;
begin
  EnsureBaseToolbar;
  ShowEditorSurface(False);
  sgFormular.Visible := False;
  ShowBaseToolbar(True);
  fBuiltInForms.Visible := True;
  fBuiltInForms.BringToFront;
  fBuiltInForms.RenderBase;
end;

procedure TMainForm.RenderMnemonicPage(APage: TRecorderFormPage);
begin
  ShowBaseToolbar(False);
  if fBuiltInForms <> nil then fBuiltInForms.Visible := False;
  ShowEditorSurface(True);
  if fFormEditor <> nil then
  begin
    fFormEditor.SetDataContext(fRecorder.TagRegistry, fRecorder.AlarmEngine, fRecorder.RunSettings.DisplayBufferMs / 1000);
    fFormEditor.Render;
  end;
end;

procedure TMainForm.RenderBuiltInPage(APage: TRecorderFormPage);
begin
  ShowBaseToolbar(False);
  ShowEditorSurface(False);
  sgFormular.Visible := True;
  sgFormular.Align := alClient;
  FillPlaceholderFormular(sgFormular);
end;

{ Контроль доступности действий редактирования в зависимости от типа активного формуляра }
procedure TMainForm.UpdateEditorAvailability(APage: TRecorderFormPage);
var
  lCanEdit: Boolean;
begin
  lCanEdit := IsUserMnemonicPage(APage);

  if fEditModeButton <> nil then
  begin
    fEditModeButton.Visible := lCanEdit;
    if not lCanEdit then
      fEditModeButton.Down := False;
  end;

  if fDeleteComponentButton <> nil then
    fDeleteComponentButton.Visible := lCanEdit;

  if fEditorToolbar <> nil then
    fEditorToolbar.Visible := lCanEdit;
  if fFormEditor <> nil then
    fFormEditor.Enabled := lCanEdit and (fEditModeButton <> nil) and
      fEditModeButton.Down;
end;

{ Автогенерация базовой директории и дефолтных ini-файлов конфигурации }
procedure TMainForm.EnsureDevConfig;
begin
  EnsureRecorderProjectConfiguration(fProjectConfigDir, fRecorder.RunSettings);
end;

function TMainForm.GetDevProjectDir: string;
begin
  Result := IncludeTrailingPathDelimiter(GetCurrentDir);

  if FileExists(Result + 'RecorderLnx.lpi') then
    Exit;

  Result := ExpandFileName(IncludeTrailingPathDelimiter(ExtractFilePath(Application.ExeName)) +
    '..' + DirectorySeparator + '..');
  Result := IncludeTrailingPathDelimiter(Result);
end;

function TMainForm.GetActiveEditorPage: TRecorderFormPage;
begin
  if IsUserMnemonicPage(fFormManager.ActivePage) then
    Result := fFormManager.ActivePage
  else
    Result := nil;
end;

procedure TMainForm.FormEditorChanged;
begin
  { UI-only mnemonic edits update TRecorderFormPage directly. Heavy runtime and
    algorithm preparation is done by explicit settings/apply/start paths. }
end;

{ Чтение условий запуска/останова записи из ini }
procedure TMainForm.LoadRunSettings;
var
  lLoadedFileName: string;
begin
  lLoadedFileName := LoadRecorderProjectRunSettings(fProjectConfigDir,
    fRecorder.RunSettings);
  if lLoadedFileName <> '' then
    AddLog('Project run-control config loaded: ' + lLoadedFileName);
  SetRecorderMeraFilesPath(fRecorder.RunSettings.MeraFilesPath);
  UpdateRecordFrameManager;
  UpdateWinposButtonAction;
end;

procedure TMainForm.SaveRunSettings;
begin
  SaveRecorderProjectRunSettings(fProjectConfigDir, fRecorder.RunSettings);
end;

procedure TMainForm.ApplyDisplayTimingSettings;
begin
  if (fRecorder.RunSettings = nil) or (fRecorder.TimeSystem = nil) then
    Exit;

  fRecorder.TimeSystem.DisplayUpdateMs := fRecorder.RunSettings.ScreenUpdateMs;
  if fUiUpdateTimer <> nil then
    fUiUpdateTimer.Interval := fRecorder.TimeSystem.DisplayUpdateMs;
  if fDataConsumeTimer <> nil then
    fDataConsumeTimer.Interval := fRecorder.RunSettings.DataUpdateMs;
  AddLog(Format('Update settings applied: screenUpdate=%d ms dataUpdate=%d ms historyWindow=%d ms',
    [fRecorder.RunSettings.ScreenUpdateMs, fRecorder.RunSettings.DataUpdateMs,
    fRecorder.RunSettings.DisplayBufferMs]));
end;

{ Комплексная загрузка всего пакета настроек проекта (теги, формы, gui, ini) }
procedure TMainForm.LoadProjectPackage(AMigrateNetworkSetting: Boolean);
var
  lFiles: TRecorderProjectFileSet;
begin
  ClearDetachedForms;
  lFiles := LoadRecorderProjectPackage(fProjectConfigDir,
    fRecorder.TagRegistry, fFormManager, fComponentFactory, AMigrateNetworkSetting);
  if fRecorder.AlarmEngine <> nil then
    fRecorder.AlarmEngine.Reset;
  if FileExists(lFiles.MainConfigFileName) then
    AddLog('Project main config loaded: ' + lFiles.MainConfigFileName);

  fPluginRuntime.NotifyAll(PN_RCLOADCONFIG);
  RecorderResolveTagIdsInManager(fRecorder.TagRegistry, fFormManager);
  RecorderSyncTagNamesInManager(fRecorder.TagRegistry, fFormManager);
  if FileExists(lFiles.GuiFileName) then
  begin
    ResetProjectCounters;
    if fFormEditor <> nil then
    begin
      fFormEditor.ClearSelection;
      fFormEditor.ClearUndoHistory;
    end;
    RefreshPageButtons;
    SyncDetachedForms;
    RenderActivePage;
    AddLog('Project GUI config loaded: ' + lFiles.GuiFileName);
  end;
end;

{ Сохранение всего пакета файлов текущего проекта }
procedure TMainForm.SaveProjectPackage;
var
  lFiles: TRecorderProjectFileSet;
begin
  SaveDetachedFormPlacements;
  lFiles := SaveRecorderProjectPackage(fProjectConfigDir,
    fRecorder.TagRegistry, fFormManager, fRecorder.RunSettings);
  fPluginRuntime.NotifyAll(PN_RCSAVECONFIG);

  AddLog('Project package saved: ' + lFiles.BaseName);
  AddLog('  main config: ' + lFiles.MainConfigFileName);
  AddLog('  GUI config: ' + lFiles.GuiFileName);
  AddLog('  run-control: ' + lFiles.RunControlFileName);
end;

function TMainForm.GetAppConfigDir: string;
begin
  Result := RecorderAppConfigDir;
end;

function TMainForm.GetAppConfigFileName: string;
begin
  RecorderEnsureMeraDirectories;
  Result := RecorderAppConfigFileName;
end;

procedure TMainForm.LoadMainWindowLayout;
var
  lWidth: Integer;
  lMaxWidth: Integer;
begin
  if pnRight = nil then
    Exit;

  lWidth := LoadRecorderMainWindowWidth(pnRight.Width);

  lMaxWidth := Max(CRightPanelMinWidth, ClientWidth - CMainContentMinWidth);
  pnRight.Width := EnsureRange(lWidth, CRightPanelMinWidth, lMaxWidth);
end;

procedure TMainForm.SaveMainWindowLayout;
begin
  if pnRight = nil then
    Exit;
  SaveRecorderMainWindowWidth(pnRight.Width);
end;

function TMainForm.LoadDefaultProjectConfigDir: string;
begin
  Result := LoadRecorderDefaultProjectDir;
end;

procedure TMainForm.SaveDefaultProjectConfigDir;
begin
  SaveRecorderDefaultProjectDir(fProjectConfigDir);
end;

procedure TMainForm.SetProjectConfigDir(const ADirectoryName: string);
var
  lFiles: TRecorderProjectFileSet;
begin
  fProjectConfigDir := RecorderNormalizeProjectDir(ADirectoryName);
  RecorderSetProjectConfigurationDirectory(fProjectConfigDir);
  if fPluginRuntime <> nil then
    fPluginRuntime.ProjectDirectory := fProjectConfigDir;
  lFiles := RecorderProjectFileSet(fProjectConfigDir, CProjectBaseName);
  fRunControlFileName := lFiles.RunControlFileName;

  UpdateRecordFrameManager;
end;

procedure TMainForm.EnsureConfigPopupMenu;
var
  lMenuItem: TMenuItem;
begin
  if fConfigPopupMenu <> nil then
    Exit;

  fConfigPopupMenu := TPopupMenu.Create(Self);

  lMenuItem := TMenuItem.Create(fConfigPopupMenu);
  lMenuItem.Caption := 'Сохранить как...';
  lMenuItem.OnClick := @SaveConfigAsClick;
  fConfigPopupMenu.Items.Add(lMenuItem);

  lMenuItem := TMenuItem.Create(fConfigPopupMenu);
  lMenuItem.Caption := 'Загрузить конфиг...';
  lMenuItem.OnClick := @LoadConfigFromClick;
  fConfigPopupMenu.Items.Add(lMenuItem);
end;

procedure TMainForm.EnsureWinposPopupMenu;
var
  lItem: TMenuItem;
begin
  if fWinposPopupMenu <> nil then
    Exit;

  fWinposPopupMenu := TPopupMenu.Create(Self);

  fWinposOpenDirItem := TMenuItem.Create(fWinposPopupMenu);
  fWinposOpenDirItem.Caption := 'Открыть каталог';
  fWinposOpenDirItem.RadioItem := True;
  fWinposOpenDirItem.GroupIndex := 1;
  fWinposOpenDirItem.OnClick := @WinposActionClick;
  fWinposPopupMenu.Items.Add(fWinposOpenDirItem);

  fWinposRunItem := TMenuItem.Create(fWinposPopupMenu);
  fWinposRunItem.Caption := 'Запустить Winpos';
  fWinposRunItem.RadioItem := True;
  fWinposRunItem.GroupIndex := 1;
  fWinposRunItem.OnClick := @WinposActionClick;
  fWinposPopupMenu.Items.Add(fWinposRunItem);

  fSignalStudioRunItem := TMenuItem.Create(fWinposPopupMenu);
  fSignalStudioRunItem.Caption := 'Запустить SignalStudio';
  fSignalStudioRunItem.RadioItem := True;
  fSignalStudioRunItem.GroupIndex := 1;
  fSignalStudioRunItem.OnClick := @WinposActionClick;
  fWinposPopupMenu.Items.Add(fSignalStudioRunItem);
  lItem := TMenuItem.Create(fWinposPopupMenu);
  lItem.Caption := '-';
  fWinposPopupMenu.Items.Add(lItem);
  lItem := TMenuItem.Create(fWinposPopupMenu);
  lItem.Caption := 'Путь к выбранной программе...';
  lItem.OnClick := @ConfigureMeraViewer;
  fWinposPopupMenu.Items.Add(lItem);

  btnRunWinpos.PopupMenu := fWinposPopupMenu;
  UpdateWinposButtonAction;
end;

procedure TMainForm.UpdateWinposButtonAction;
var
  lRunWinpos: Boolean;
begin
  if (fRecorder = nil) or (fRecorder.RunSettings = nil) then
    Exit;

  lRunWinpos := fRecorder.RunSettings.WinposButtonAction = rwbaRunWinpos;
  if fWinposOpenDirItem <> nil then
    fWinposOpenDirItem.Checked := fRecorder.RunSettings.WinposButtonAction = rwbaOpenDirectory;
  if fWinposRunItem <> nil then
    fWinposRunItem.Checked := lRunWinpos;
  if fSignalStudioRunItem <> nil then
    fSignalStudioRunItem.Checked := fRecorder.RunSettings.WinposButtonAction = rwbaRunSignalStudio;

  if lRunWinpos then
    btnRunWinpos.Hint := 'Запустить Winpos для последнего замера'
  else if fRecorder.RunSettings.WinposButtonAction = rwbaRunSignalStudio then
    btnRunWinpos.Hint := 'Открыть последний замер в SignalStudio'
  else
    btnRunWinpos.Hint := 'Открыть каталог последнего замера';
end;

procedure TMainForm.WinposActionClick(Sender: TObject);
var
  lOldAction: TRecorderWinposButtonAction;
begin
  lOldAction := fRecorder.RunSettings.WinposButtonAction;
  if Sender = fWinposRunItem then
    fRecorder.RunSettings.WinposButtonAction := rwbaRunWinpos
  else if Sender = fSignalStudioRunItem then
    fRecorder.RunSettings.WinposButtonAction := rwbaRunSignalStudio
  else
    fRecorder.RunSettings.WinposButtonAction := rwbaOpenDirectory;

  try
    SaveRunSettings;
    UpdateWinposButtonAction;
    if fRecorder.RunSettings.WinposButtonAction = rwbaRunWinpos then
      AddLog('Действие кнопки Winpos: запустить Winpos.')
    else if fRecorder.RunSettings.WinposButtonAction = rwbaRunSignalStudio then
      AddLog('Действие кнопки: открыть запись в SignalStudio.')
    else
      AddLog('Действие кнопки Winpos: открыть каталог.');
  except
    fRecorder.RunSettings.WinposButtonAction := lOldAction;
    UpdateWinposButtonAction;
    raise;
  end;
end;

function TMainForm.SelectMeraViewerProgram: Boolean;
var
  lDialog: TOpenDialog;
  lProgram: string;
  lSignalStudio: Boolean;
begin
  Result := False;
  lSignalStudio := fRecorder.RunSettings.WinposButtonAction = rwbaRunSignalStudio;
  if lSignalStudio then lProgram := fRecorder.RunSettings.SignalStudioProgram
  else lProgram := fRecorder.RunSettings.WinposProgram;
  lDialog := TOpenDialog.Create(Self);
  try
    if lSignalStudio then lDialog.Title := 'Программа SignalStudio'
    else lDialog.Title := 'Программа WinПОС';
    lDialog.FileName := lProgram;
    lDialog.Filter := 'Программа|*';
    lDialog.Options := [ofFileMustExist, ofEnableSizing];
    if not lDialog.Execute then Exit;
    if lSignalStudio then fRecorder.RunSettings.SignalStudioProgram := lDialog.FileName
    else fRecorder.RunSettings.WinposProgram := lDialog.FileName;
    try
      SaveRunSettings;
    except
      if lSignalStudio then fRecorder.RunSettings.SignalStudioProgram := lProgram
      else fRecorder.RunSettings.WinposProgram := lProgram;
      raise;
    end;
    Result := True;
  finally
    lDialog.Free;
  end;
end;

procedure TMainForm.ConfigureMeraViewer(Sender: TObject);
begin
  if fRecorder.RunSettings.WinposButtonAction = rwbaOpenDirectory then
  begin
    ShowMessage('Сначала выберите WinПОС или SignalStudio в меню кнопки.');
    Exit;
  end;
  SelectMeraViewerProgram;
end;

procedure TMainForm.LaunchMeraViewer(const AFileName: string);
var
  lProgram, lPrefix, lArgument, lChunk: string;
  lProcess, lPathProcess: TProcess;
  lSignalStudio: Boolean;
  lIndex, lRead: Integer;
  lBuffer: array[0..1023] of Char;
begin
  lSignalStudio := fRecorder.RunSettings.WinposButtonAction = rwbaRunSignalStudio;
  if lSignalStudio then lProgram := fRecorder.RunSettings.SignalStudioProgram
  else lProgram := fRecorder.RunSettings.WinposProgram;
  if (lProgram = '') and lSignalStudio then
  begin
    {$IFDEF MSWINDOWS}
    lProgram := IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('ProgramFiles')) +
      'Mera\SignalStudio\SignalStudio.exe';
    {$ELSE}
    lProgram := '/opt/mera/SignalStudio/SignalStudio';
    {$ENDIF}
  end;
  if not FileExists(lProgram) then
  begin
    if not SelectMeraViewerProgram then Exit;
    if lSignalStudio then lProgram := fRecorder.RunSettings.SignalStudioProgram
    else lProgram := fRecorder.RunSettings.WinposProgram;
  end;
  if not FileExists(AFileName) then
    raise Exception.Create('MERA-файл не найден: ' + AFileName);
  lProcess := TProcess.Create(nil);
  try
    lProcess.Executable := lProgram;
    lArgument := AFileName;
    {$IFNDEF MSWINDOWS}
    if SameText(ExtractFileExt(lProgram), '.desktop') then
    begin
      lProcess.Executable := 'gio';
      lProcess.Parameters.Add('launch');
      lProcess.Parameters.Add(lProgram);
    end
    else if SameText(ExtractFileExt(lProgram), '.exe') then
    begin
      lProcess.Executable := 'wine';
      lProcess.Parameters.Add(lProgram);
      lIndex := Pos('/drive_c/', lProgram);
      if lIndex > 0 then
      begin
        lPrefix := Copy(lProgram, 1, lIndex - 1);
        for lIndex := 1 to GetEnvironmentVariableCount do
          if Copy(GetEnvironmentString(lIndex), 1, 11) <> 'WINEPREFIX=' then
            lProcess.Environment.Add(GetEnvironmentString(lIndex));
        lProcess.Environment.Add('WINEPREFIX=' + lPrefix);
      end;
      lPathProcess := TProcess.Create(nil);
      try
        lPathProcess.Executable := 'winepath';
        lPathProcess.Environment.Assign(lProcess.Environment);
        lPathProcess.Parameters.Add('-w');
        lPathProcess.Parameters.Add(AFileName);
        lPathProcess.Options := [poUsePipes, poWaitOnExit];
        lPathProcess.Execute;
        lArgument := '';
        repeat
          lRead := lPathProcess.Output.Read(lBuffer, SizeOf(lBuffer));
          if lRead > 0 then
          begin
            SetString(lChunk, PChar(@lBuffer[0]), lRead);
            lArgument := lArgument + lChunk;
          end;
        until lRead = 0;
        lArgument := Trim(lArgument);
        if (lPathProcess.ExitStatus <> 0) or (lArgument = '') then
          raise Exception.Create('Не удалось преобразовать путь MERA-файла для Wine.');
      finally
        lPathProcess.Free;
      end;
    end;
    {$ENDIF}
    lProcess.Parameters.Add(lArgument);
    lProcess.Execute;
    AddLog('Открыт MERA-файл: ' + AFileName + ' — ' + lProgram);
  finally
    lProcess.Free;
  end;
end;

procedure TMainForm.ShowConfigPopupMenu;
var
  lPoint: TPoint;
begin
  EnsureConfigPopupMenu;
  lPoint := btnSaveConfigAs.ClientToScreen(Types.Point(0, btnSaveConfigAs.Height));
  fConfigPopupMenu.PopUp(lPoint.X, lPoint.Y);
end;

procedure TMainForm.SaveCurrentConfigClick(Sender: TObject);
begin
  try
    SaveProjectPackage;
  except
    on E: Exception do
      LogCommandError('Save config', E);
  end;
end;

procedure TMainForm.ConfigureOptionalSqlDb;
var
  lMessage, lErrorLower: string;
  lAttempt: Integer;
begin
  for lAttempt := 1 to 4 do
  begin
    try
      fRecorder.SqlDbManager.Configure(
        RecorderProjectSqlConfigFileName(fProjectConfigDir));
      Exit;
    except
      on E: Exception do
      begin
        lErrorLower := LowerCase(E.Message);
        { Several recorders can register their signals in the common Firebird
          database at the same time after a fleet update.  Firebird then may
          abort one metadata transaction with a transient update conflict.
          Do not disable SQL for the whole process after that first collision. }
        if (lAttempt < 4) and
          ((Pos('deadlock', lErrorLower) > 0) or
           (Pos('update conflict', lErrorLower) > 0) or
           (Pos('concurrent transaction', lErrorLower) > 0)) then
        begin
          Sleep(250 * lAttempt);
          Continue;
        end;
        fRecorder.SqlDbManager.DisableRuntimeAfterConfigurationError;
        lMessage := 'SQL database unavailable: ' + E.ClassName + ': ' +
          E.Message;
        RecorderDebugLog(lMessage);
        AddLog(lMessage, rlkSystem);
        Exit;
      end;
    end;
  end;
end;

procedure TMainForm.SaveConfigAsClick(Sender: TObject);
var
  lDir: string;
begin
  lDir := fProjectConfigDir;
  if not SelectDirectory('Выберите каталог для сохранения конфигурации', '', lDir) then
    Exit;

  SetProjectConfigDir(lDir);
  SaveDefaultProjectConfigDir;
  SaveProjectPackage;
  AddLog('Project config directory changed: ' + fProjectConfigDir);
end;

procedure TMainForm.LoadConfigFromClick(Sender: TObject);
var
  lDir: string;
begin
  lDir := fProjectConfigDir;
  if not SelectDirectory('Выберите каталог конфигурации для загрузки', '', lDir) then
    Exit;

  if fRecorder.StateMachine.State <> rsStop then
    fApplicationController.Stop;
  SetProjectConfigDir(lDir);
  SaveDefaultProjectConfigDir;
  LoadRunSettings;
  ApplyDisplayTimingSettings;
  LoadProjectPackage;
  ConfigureOptionalSqlDb;
  fRecorder.DataSources.Clear;
  fDataSourcesConfigured := False;
  fStartupOfflineRecoveryDone := False;
  EnsureRuntimeDataSources;
  PrepareRuntimeForConfiguration;
  RebuildTagList(edTagSearch.Text);
  RenderActivePage;
  AddLog('Project config loaded from directory: ' + fProjectConfigDir);
end;

procedure TMainForm.OpenRecordFrame;
var
  lFrameDir: string;
begin
  if fMeraWriter = nil then
    fMeraWriter := TRecorderMeraTagWriter.Create;
  if fMeraWriter.FileOpen then
    Exit;
  if fRecordFrameManager = nil then
    SetProjectConfigDir(fProjectConfigDir);

  lFrameDir := fRecordFrameManager.OpenNextFrame;
  fLastRecordFrameDir := IncludeTrailingPathDelimiter(lFrameDir);
  fCoordinatorRecordingId := RecorderCoordinatorNewId;
  if fCoordinatorCorrelationId = '' then
    fCoordinatorCorrelationId := RecorderCoordinatorNewId;
  fCoordinatorRecordingStartedUtc := RecorderCoordinatorUtcNow;
  fRecordFrameManager.WriteFrameInfo(
    ExtractFileName(ExcludeTrailingPathDelimiter(fProjectConfigDir)),
    'RecorderLnx MERA record');
  fMeraWriter.Open(lFrameDir);
  ResetRecordTagCursors;
  UpdateMainCaption;
  AddLog('MERA recording opened: ' + lFrameDir);
  if fCoordinatorClient <> nil then
    fCoordinatorClient.PublishEvent('recording.started', fCoordinatorCorrelationId,
      CoordinatorRecordingJson);
end;

procedure TMainForm.ResetRecordTagCursors;
var
  I: Integer;
  lDomainKey: string;
  lMetadataService: IRecorderRecordChannelMetadataService;
  lTag: TRecorderTag;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
  begin
    SetLength(fRecordTagCursors, 0);
    SetLength(fRecordTagBlocks, 0);
    SetLength(fRecordTagMetadata, 0);
    SetLength(fRecordTagTimeDomains, 0);
    Exit;
  end;
  if fRecordTimebase = nil then
    fRecordTimebase := TRecorderRecordTimebase.Create;
  fRecordTimebase.Reset;
  lMetadataService := RecorderRecordChannelMetadataService;
  SetLength(fRecordTagCursors, fRecorder.TagRegistry.TagCount);
  SetLength(fRecordTagBlocks, fRecorder.TagRegistry.TagCount);
  SetLength(fRecordTagMetadata, fRecorder.TagRegistry.TagCount);
  SetLength(fRecordTagTimeDomains, fRecorder.TagRegistry.TagCount);
  for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
  begin
    lTag := fRecorder.TagRegistry.Tags[I];
    { Запись стартует с нового отсчёта. Курсор отсчётов работает
      одинаково для аппаратных блоков, Mera File и редких OPC-событий. }
    fRecordTagCursors[I] := lTag.RecordingSignalBuffer.CurrentCursor;
    fRecordTagBlocks[I].Count := 0;
    fRecordTagMetadata[I] := lMetadataService.Resolve(
      fRecorder.TagRegistry, lTag);
    if lTag.BlockTimeDomain = btRecorderMonotonic then
      lDomainKey := 'recorder-monotonic'
    else if fRecordTagMetadata[I].IsUts then
      lDomainKey := 'uts:' + lTag.Name
    else if fRecordTagMetadata[I].UtsChannelName <> '' then
      lDomainKey := 'uts:' + fRecordTagMetadata[I].UtsChannelName
    else if Trim(lTag.SourceId) <> '' then
      lDomainKey := 'source:' + Trim(lTag.SourceId)
    else
      lDomainKey := 'tag:' + lTag.Name;
    fRecordTagTimeDomains[I] := fRecordTimebase.RequireDomain(lDomainKey);
  end;
end;

procedure TMainForm.CloseRecordFrame;
var
  lPayload: string;
begin
  if fMeraWriter <> nil then
    fMeraWriter.Close;
  if (fCoordinatorClient <> nil) and (fCoordinatorRecordingId <> '') then
  begin
    lPayload := CoordinatorRecordingJson(True);
    fCoordinatorClient.PublishEvent('recording.completed',
      fCoordinatorCorrelationId, lPayload);
  end;
  if fRecordFrameManager <> nil then
    fRecordFrameManager.CloseFrame;
  fCoordinatorRecordingStartedUtc := 0;
  fCoordinatorCorrelationId := '';
  UpdateMainCaption;
end;
procedure TMainForm.ResetProjectCounters;
var
  I: Integer;
  J: Integer;
  lNumber: Integer;
  lPage: TRecorderFormPage;

  function TrailingNumber(const AText: string): Integer;
  var
    K: Integer;
    lDigits: string;
  begin
    lDigits := '';
    for K := Length(AText) downto 1 do
      if AText[K] in ['0'..'9'] then
        lDigits := AText[K] + lDigits
      else if lDigits <> '' then
        Break;
    Result := StrToIntDef(lDigits, 0);
  end;
begin
  fNextPageNo := fFormManager.PageCount;
  fNextComponentNo := 0;
  for I := 0 to fFormManager.PageCount - 1 do
  begin
    lPage := fFormManager.Pages[I];
    lNumber := TrailingNumber(lPage.Id);
    if lNumber > fNextPageNo then
      fNextPageNo := lNumber;

    for J := 0 to lPage.ComponentCount - 1 do
    begin
      lNumber := TrailingNumber(lPage.Components[J].Id);
      if lNumber > fNextComponentNo then
        fNextComponentNo := lNumber;
    end;
  end;
end;

{ Фильтрация отображаемых в боковой панели тегов }
function TMainForm.TagListItemName(const AItemText: string): string;
var
  lSepPos: Integer;
begin
  // New format: "<name><TAB><freq>"
  lSepPos := Pos(#9, AItemText);
  if lSepPos > 0 then
    Exit(Copy(AItemText, 1, lSepPos - 1));

  // Backward compatible fallback (old format used fixed spaces).
  lSepPos := Pos('     ', AItemText);
  if lSepPos > 0 then
    Result := Copy(AItemText, 1, lSepPos - 1)
  else
    Result := Trim(AItemText);
end;

function TMainForm.FindRegistryTagForListObject(AObj: TObject): TRecorderTag;
var
  I: Integer;
begin
  Result := nil;
  if (AObj = nil) or (fRecorder.TagRegistry = nil) then
    Exit;
  for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
    if fRecorder.TagRegistry.Tags[I] = AObj then
      Exit(fRecorder.TagRegistry.Tags[I]);
end;

function TMainForm.CurrentTagListSelectionName: string;
var
  lItem: TListItem;
  lTag: TRecorderTag;
begin
  Result := '';
  if (fRecorder.TagRegistry = nil) or (lbTags = nil) then
    Exit;

  { Выделенная пользователем строка имеет приоритет над прежним состоянием
    реестра. Иначе старый SelectedTagName не даёт клику выбрать новый канал. }
  lItem := lbTags.Selected;
  if lItem <> nil then
  begin
    lTag := FindRegistryTagForListObject(TObject(lItem.Data));
    if lTag <> nil then
      Exit(lTag.Name);
    Result := Trim(lItem.Caption);
    if fRecorder.TagRegistry.FindByName(Result) <> nil then
      Exit;
  end;

  Result := Trim(fRecorder.TagRegistry.SelectedTagName);
  if fRecorder.TagRegistry.FindByName(Result) = nil then
    Result := '';
end;

function TMainForm.TagFrequencyText(ATag: TRecorderTag): string;
begin
  if ATag.PollFrequencyHz <= 0 then Exit('-');
  Result := FormatFloat('0.######', ATag.PollFrequencyHz);
  if SameText(ATag.ModuleType, 'OPC UA') then
    Result := 'до ' + Result + ' Гц'
  else
    Result := Result + ' Hz';
end;

procedure TMainForm.RefreshTagListFrequencies;
var
  I: Integer;
  lItem: TListItem;
  lTag: TRecorderTag;
  lRate: Double;
begin
  if not lbTags.Visible or not Visible or (WindowState = wsMinimized) then Exit;
  for I := 0 to Min(lbTags.Items.Count, Length(fTagListPollRates)) - 1 do
  begin
    lItem := lbTags.Items[I];
    lTag := TRecorderTag(lItem.Data);
    if lTag = nil then Continue;
    lRate := lTag.PollFrequencyHz;
    if fTagListPollRates[I] = lRate then Continue;
    fTagListPollRates[I] := lRate;
    lItem.SubItems[0] := TagFrequencyText(lTag);
  end;
end;

procedure TMainForm.RebuildTagList(const AFilter: string);
var
  I: Integer;
  lFilter: string;
  lFrequencyText: string;
  lItem: TListItem;
  lSelectedName: string;
  lSelectedTag: TRecorderTag;
  lTag: TRecorderTag;
  lTopIndex: Integer;
  lDisplayTags: TList;
begin
  lTopIndex := 0;
  if lbTags.TopItem <> nil then
    lTopIndex := lbTags.TopItem.Index;
  lSelectedName := CurrentTagListSelectionName;
  lSelectedTag := nil;
  if lSelectedName <> '' then
    lSelectedTag := fRecorder.TagRegistry.FindByName(lSelectedName);

  lDisplayTags := TList.Create;
  lbTags.Items.BeginUpdate;
  try
    fRecorder.TagRegistry.GetDisplayTags(lDisplayTags);
    lbTags.Items.Clear;
    SetLength(fTagListPollRates, fRecorder.TagRegistry.TagCount);
    lFilter := LowerCase(Trim(AFilter));

    for I := 0 to lDisplayTags.Count - 1 do
    begin
      lTag := TRecorderTag(lDisplayTags[I]);
      if not RecorderTagSourceIsVisible(fRecorder.TagRegistry, lTag) then
        Continue;
      if (lFilter <> '') and
        (Pos(lFilter, LowerCase(lTag.Name + ' ' + lTag.Address + ' ' +
        lTag.Description)) = 0) then
        Continue;

      lFrequencyText := TagFrequencyText(lTag);

      lItem := lbTags.Items.Add;
      lItem.Caption := lTag.Name;
      lItem.SubItems.Add(lFrequencyText);
      lItem.Data := lTag;
      fTagListPollRates[lItem.Index] := lTag.PollFrequencyHz;
    end;

    if lSelectedTag <> nil then
      for I := 0 to lbTags.Items.Count - 1 do
        if TObject(lbTags.Items[I].Data) = lSelectedTag then
        begin
          lbTags.Items[I].Selected := True;
          lbTags.Items[I].Focused := True;
          Break;
        end;
    if (lbTags.Items.Count > 0) and (lTopIndex >= 0) and (lTopIndex < lbTags.Items.Count) then
      lbTags.Items[lTopIndex].MakeVisible(False);
  finally
    lbTags.Items.EndUpdate;
    lDisplayTags.Free;
  end;
end;

procedure TMainForm.CollectSelectedTags(ATags: TList);
var
  I: Integer;
  lItem: TListItem;
  lTag: TRecorderTag;
begin
  if ATags = nil then
    Exit;
  ATags.Clear;

  for I := 0 to lbTags.Items.Count - 1 do
  begin
    lItem := lbTags.Items[I];
    if (lItem = nil) or not lItem.Selected then
      Continue;
    lTag := FindRegistryTagForListObject(TObject(lItem.Data));
    if lTag = nil then
      lTag := fRecorder.TagRegistry.FindByName(Trim(lItem.Caption));
    if lTag <> nil then
      ATags.Add(lTag);
  end;

  if ATags.Count = 0 then
  begin
    lTag := fRecorder.TagRegistry.FindByName(CurrentTagListSelectionName);
    if lTag <> nil then
      ATags.Add(lTag);
  end;
end;

procedure TMainForm.UpdateSelectedTagFromList;
var
  lTag: TRecorderTag;
begin
  if (fRecorder.TagRegistry = nil) or (lbTags = nil) then
    Exit;

  lTag := fRecorder.TagRegistry.FindByName(CurrentTagListSelectionName);
  if lTag <> nil then
    fRecorder.TagRegistry.SelectedTagName := lTag.Name;
end;
procedure TMainForm.OpenSelectedTagSettings;
var
  lChanges: TRecorderConfigurationChangeSet;
  lResult: TRecorderConfigurationResult;
  lTag: TRecorderTag;
  lTags: TList;
begin
  lTags := TList.Create;
  lChanges := nil;
  try
    CollectSelectedTags(lTags);
    if lTags.Count = 0 then
    begin
      lTags.Free;
      Exit;
    end;
    lChanges := TRecorderConfigurationChangeSet.Create(
      fConfigurationService.CaptureState, nil);
    lTag := TRecorderTag(lTags[0]);
    lChanges.SingleSourceEdit := True;
    lChanges.BeforePrimarySourceId := lTag.SourceId;
    if ShowTagSettingsDialog(Self, fRecorder.TagRegistry, lTags,
      fRecorder.DataSources, ilCommandButtons,
      fRecorder.RunSettings.DataUpdateMs, @TagHardwareSourceSetup,
      @TagCanZeroBalance, @TagZeroBalance, ilCommandButtons) then
    begin
      if fRecorder.AlarmEngine <> nil then
        fRecorder.AlarmEngine.Reset;
      lChanges.AfterState := fConfigurationService.CaptureState;
      lChanges.AfterPrimarySourceId := lTag.SourceId;
      lChanges.SourcesChanged :=
        lChanges.BeforeState.Signature(lChanges.BeforePrimarySourceId) <>
        lChanges.AfterState.Signature(lChanges.AfterPrimarySourceId);
      lChanges.EnsureRuntimeSources := True;
      lResult := fConfigurationService.Apply(lChanges);
      try
        LogConfigurationResult(lResult);
        if lResult.ErrorMessage <> '' then
          raise Exception.Create(lResult.ErrorMessage);
      finally
        lResult.Free;
      end;

      RecorderSyncTagNamesInManager(fRecorder.TagRegistry, fFormManager);
      fPluginRuntime.NotifyCatalogChanged;
      RebuildTagList(edTagSearch.Text);
      if (fFormManager <> nil) and (fFormManager.ActivePage <> nil) and
        (fFormManager.ActivePage.Id = CRecorderDigitalFormPageId) then
        RenderDigitalPage(True);
      if (fFormEditor <> nil) and (fFormManager <> nil) and
        IsUserMnemonicPage(fFormManager.ActivePage) then
        fFormEditor.RefreshLive;
      if (fFormManager <> nil) and (fFormManager.ActivePage <> nil) and
        (fFormManager.ActivePage.Id = CRecorderBaseFormPageId) and
        (fBuiltInForms <> nil) and fBuiltInForms.BaseVisible then
        fBuiltInForms.RefreshBase;
      AddLog(Format('Tag settings updated: %d channel(s).', [lTags.Count]));
    end;
  except
    on E: Exception do
      LogCommandError('Tag settings', E);
  end;
  lChanges.Free;
  lTags.Free;
end;

procedure TMainForm.TagHardwareSourceSetup(Sender: TObject; ATag: TRecorderTag);
begin
  RecorderEditTagDevice(Self, fRecorder, ATag, ilCommandButtons,
    ilCommandButtons, @DeviceTestLog);
end;

procedure TMainForm.FocusTagInList(const ATagName: string);
var
  I: Integer;
  lItem: TListItem;
  lTag: TRecorderTag;
begin
  if (lbTags = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then
    Exit;
  lTag := fRecorder.TagRegistry.FindByName(Trim(ATagName));
  if lTag = nil then
    Exit;

  if Trim(edTagSearch.Text) <> '' then
    edTagSearch.Text := '';
  { Переход из цифрового компонента выбирает ровно один тег. Ручное
    множественное выделение в правой таблице при этом остаётся доступным. }
  for I := 0 to lbTags.Items.Count - 1 do
  begin
    lbTags.Items[I].Selected := False;
    lbTags.Items[I].Focused := False;
  end;
  for I := 0 to lbTags.Items.Count - 1 do
  begin
    lItem := lbTags.Items[I];
    if (TObject(lItem.Data) <> lTag) and
      not SameText(Trim(lItem.Caption), lTag.Name) then
      Continue;
    lbTags.Selected := lItem;
    lItem.Selected := True;
    lItem.Focused := True;
    lItem.MakeVisible(False);
    fRecorder.TagRegistry.SelectedTagName := lTag.Name;
    lbTags.SetFocus;
    Exit;
  end;
end;

procedure TMainForm.FormEditorTagActivated(const ATagName: string);
begin
  FocusTagInList(ATagName);
end;

function TMainForm.TagCanZeroBalance(Sender: TObject;
  ARegistry: TRecorderTagRegistry; ATags: TList): Boolean;
begin
  Result := RecorderCanBalanceTagDevices(fRecorder, ATags);
end;

procedure TMainForm.TagZeroBalance(Sender: TObject; ARegistry: TRecorderTagRegistry;
  ATags: TList);
begin
  RecorderBalanceTagDevices(Self, fRecorder, ARegistry, ATags);
end;

{ Инициализация демонстрационных отладочных источников данных (MemTag и Mera-файлы) }
procedure TMainForm.EnsureRuntimeDataSources;
begin
  if fDataSourcesConfigured then
    Exit;
  RecorderBuildRuntimeSources(fRecorder, fRecorder.RunSettings.DataUpdateMs,
    @DeviceTestLog, fFormManager);
  EnsureTagSignalBufferCapacities;
  fDataSourcesConfigured := True;
  AddLog('Diagnostics data source configured: MemTag, CpuUsage.');
  UpdateActiveSourceIds;
end;

procedure TMainForm.EnsureTagSignalBufferCapacities;
var
  I: Integer;
  lBlockSamples: Integer;
  lBlockCount: Integer;
  lCapacity: Integer;
  lDisplaySeconds: Double;
  lPortionLength: Integer;
  lRequired: Integer;
  lEstimateSettings: TRecorderTagEstimateSettings;
  lTag: TRecorderTag;
begin
  if (fRecorder.TagRegistry = nil) or (fRecorder.RunSettings = nil) then
    Exit;

  lDisplaySeconds := fRecorder.RunSettings.DisplayBufferMs / 1000.0;
  if lDisplaySeconds <= 0 then
    lDisplaySeconds := 1.0;

  for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
  begin
    lTag := fRecorder.TagRegistry.Tags[I];
    lBlockSamples := 0;
    lPortionLength := lTag.EstimateSettings.PortionLength;
    if RecorderTagEstimatePortionLengthIsAuto(lPortionLength,
      lTag.PollFrequencyHz, fRecorder.RunSettings.DataUpdateMs) then
    begin
      lPortionLength := RecorderTagDefaultEstimatePortionLength(
        lTag.PollFrequencyHz, fRecorder.RunSettings.DataUpdateMs);
      lEstimateSettings := lTag.EstimateSettings;
      lEstimateSettings.PortionLength := lPortionLength;
      lTag.EstimateSettings := lEstimateSettings;
    end;
    if lPortionLength < 1 then
      lPortionLength := 1;

    lCapacity := lPortionLength + 1;
    if lTag.PollFrequencyHz > 0 then
    begin
      lBlockSamples := Max(1, Ceil(lTag.PollFrequencyHz *
        fRecorder.RunSettings.DataUpdateMs / 1000.0));
      lBlockCount := Max(1, Ceil(fRecorder.RunSettings.DisplayBufferMs /
        Max(1, fRecorder.RunSettings.DataUpdateMs)));
      lRequired := lBlockSamples * lBlockCount;
      if lRequired > lCapacity then
        lCapacity := lRequired;
    end;
    if lPortionLength + 1 > lCapacity then
      lCapacity := lPortionLength + 1;
    lTag.EnsureBufferCapacity(lCapacity);
    if (lTag.PollFrequencyHz > 0) and (lBlockSamples > 1) then
    begin
      lTag.ConfigureBlockBuffer(lBlockSamples, lBlockCount);
    end;
  end;
end;
procedure TMainForm.StartDataSources;
var
  lStartedAt: QWord;
begin
  lStartedAt := GetTickCount64;
  EnsureRuntimeDataSources;
  if not fRecorder.DataSources.Running then
  begin
    fRecorder.DataSources.StartAll;
    fDataConsumeTimer.Enabled := True;
    fUiUpdateTimer.Enabled := True;
    AddLog(Format('Data sources started in %d ms.',
      [GetTickCount64 - lStartedAt]));
  end;
end;

procedure TMainForm.StopDataSources;
begin
  if fDataConsumeTimer <> nil then
    fDataConsumeTimer.Enabled := False;
  if fUiUpdateTimer <> nil then
    fUiUpdateTimer.Enabled := False;

  if (fRecorder.DataSources <> nil) and fRecorder.DataSources.Running then
  begin
    fRecorder.DataSources.StopAll;
    ConsumeTagDataCycle(nil);
    DrainUiEventQueue(nil);
    fComponentManager.EndAcquisitionSession;
    AddLog('Data sources stopped.');
  end;
end;

{ Разбор приходящей из worker-thread очереди снимков значений тегов в UI-поток }
procedure TMainForm.ConsumeTagDataCycle(Sender: TObject);
var
  I: Integer;
  lLatestTime: Double;
  lRevisionSignature: QWord;
  lInputRevision: QWord;
  lStartMs: QWord;
  lTag: TRecorderTag;
  lPass: Integer;
begin
  lStartMs := GetTickCount64;
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;

  fRecorder.TagRegistry.GetRuntimeDataState(lRevisionSignature, lLatestTime);
  if lRevisionSignature <> fLastUiDataRevisionSignature then
  begin
    fLastUiDataRevisionSignature := lRevisionSignature;
    fRuntimeViewDirty := True;
  end;
  fRecorder.TagRegistry.GetInputDataRevision(lInputRevision);
  if lInputRevision <> fLastPluginInputRevision then
  begin
    fLastPluginInputRevision := lInputRevision;
    fComponentManager.DoUpdateData;
    fPluginRuntime.NotifyAll(PN_UPDATEDATA);
    UpdateMeasurementSectionTags;
  end;

  { Полный обход колец нужен только при открытой записи. В Preview UI читает
    один сводный счётчик реестра и не блокирует каждый тег каждые 200 мс. }
  if (fMeraWriter <> nil) and fMeraWriter.FileOpen then
  begin
    { UTS is consumed first: its first recorded X defines the origin for the
      whole MIC clock domain. Linked channels keep their cursor until then. }
    for lPass := 0 to 1 do
      for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
      begin
        if (I >= Length(fRecordTagCursors)) or
          ((lPass = 0) <> fRecordTagMetadata[I].IsUts) then
          Continue;
        lTag := fRecorder.TagRegistry.Tags[I];
        if (not fRecordTagMetadata[I].IsUts) and
          (fRecordTagMetadata[I].UtsChannelName <> '') and
          not fRecordTimebase.OriginReady(fRecordTagTimeDomains[I]) then
          Continue;
        lTag.RecordingSignalBuffer.SnapshotSinceInto(fRecordTagCursors[I],
          fRecordTagBlocks[I].Times, fRecordTagBlocks[I].Values,
          fRecordTagBlocks[I].Count);
        if fRecordTagBlocks[I].Count > 0 then
        begin
          if (fRecordTagBlocks[I].Count > 0) and
            not fRecordTimebase.OriginReady(fRecordTagTimeDomains[I]) then
            fRecordTimebase.SetOrigin(fRecordTagTimeDomains[I],
              fRecordTagBlocks[I].Times[0]);
          if not fRecordTimebase.Normalize(fRecordTagTimeDomains[I],
            fRecordTagBlocks[I].Times, fRecordTagBlocks[I].Count) then
            Continue;
          fMeraWriter.WriteBlock(lTag.Name, lTag.UnitName, lTag.Description,
            lTag.SensorCalibrationName, lTag.AmplifierCalibrationName,
            fRecordTagBlocks[I].Times, fRecordTagBlocks[I].Values,
            fRecordTagBlocks[I].Count, lTag.RecordingPollFrequencyHz,
            fRecordTagMetadata[I].IsUts,
            fRecordTagMetadata[I].UtsChannelName);
        end;
      end;
  end;
  if lLatestTime > 0 then
    fRecorder.TimeSystem.UpdateFromTagSample(lLatestTime);
  Inc(fDiagDataConsumeMs, GetTickCount64 - lStartMs);
end;

function TMainForm.DoRepaintVisiblePage: Boolean;
var
  I: Integer;
  lDetachedForm: TDetachedMnemonicForm;
  lPage: TRecorderFormPage;
  lStartMs: QWord;
begin
  Result := False;
  { Расчёты алгоритмов и обновление тегов не зависят от видимости UI.
    Здесь выполняется только подготовка изображения действительно видимой
    страницы. Скрытые страницы не получают RefreshLive и не перестраивают
    геометрию графиков. }
  if fFormManager = nil then
    Exit;
  lStartMs := GetTickCount64;

  { Каждое видимое отдельное окно является самостоятельной видимой страницей.
    Оно обновляется даже если главное окно свёрнуто на другом мониторе. }
  if fDetachedForms <> nil then
    for I := 0 to fDetachedForms.Count - 1 do
    begin
      lDetachedForm := TDetachedMnemonicForm(fDetachedForms.Objects[I]);
      if lDetachedForm.Visible and (lDetachedForm.WindowState <> wsMinimized) then
      begin
        lDetachedForm.RefreshLive;
        Result := True;
      end;
    end;

  if (not Visible) or (WindowState = wsMinimized) then
  begin
    if Result then
    begin
      Inc(fDiagRenderCount);
      Inc(fDiagRenderMs, GetTickCount64 - lStartMs);
    end;
    Exit;
  end;
  lPage := fFormManager.ActivePage;
  if lPage = nil then
    Exit;

  if (lPage.Id = CRecorderDigitalFormPageId) and (sgFormular <> nil) and
    sgFormular.Visible then
    RenderDigitalPage(False)
  else if (lPage.Id = CRecorderBaseFormPageId) and
    (fBuiltInForms <> nil) and fBuiltInForms.BaseVisible then
    fBuiltInForms.RefreshBase
  else if IsUserMnemonicPage(lPage) and (fEditorShell <> nil) and
    (not lPage.Detached) and fEditorShell.Visible and (fFormEditor <> nil) then
    fFormEditor.RefreshLive
  else
  begin
    if Result then
    begin
      Inc(fDiagRenderCount);
      Inc(fDiagRenderMs, GetTickCount64 - lStartMs);
    end;
    Exit;
  end;

  Inc(fDiagRenderCount);
  Inc(fDiagRenderMs, GetTickCount64 - lStartMs);
  Result := True;
end;

procedure TMainForm.DrainUiEventQueue(Sender: TObject);
var
  lSnapshot: TRecorderEventSnapshot;
  lEventStartMs: QWord;
  lServiceStartMs: QWord;
  lStart: QWord;
  lCount: Integer;
begin
  lStart := GetTickCount64;
  lEventStartMs := lStart;
  lCount := 0;
  Inc(fDiagUiTicks);
  repeat
    lSnapshot := fRecorder.EventQueue.Pop;
    if lSnapshot = nil then
      Break;
    try
      ApplyTagEventSnapshot(lSnapshot);
      Inc(fDiagDataEvents);
      Inc(lCount);
    finally
      lSnapshot.Free;
    end;
  until False;
  Inc(fDiagEventQueueMs, GetTickCount64 - lEventStartMs);

  { Таймер доставки событий может срабатывать чаще периода данных. Полная
    перерисовка таблицы, мнемосхемы или OpenGL-страницы разрешена только после
    изменения ревизии хотя бы одного кольца. Смена страницы вызывает Render
    явно и в этом флаге не нуждается. }
  { Пока открыт модальный диалог, перерисовка расположенного под ним главного
    окна конкурирует с системным перемещением диалога и создаёт заметное
    отставание от курсора. Данные продолжают приниматься; накопленный dirty
    будет отрисован первым таймером после закрытия диалога. }
  if fRuntimeViewDirty and (Application.ModalLevel = 0) then
    if DoRepaintVisiblePage then
      fRuntimeViewDirty := False;

  lServiceStartMs := GetTickCount64;
  if Application.ModalLevel = 0 then RefreshTagListFrequencies;
  UpdateTimeView;
  Inc(fDiagServiceUiMs, GetTickCount64 - lServiceStartMs);
  LogUpdateDiagnostics;
  if GetTickCount64 - lStart > 10 then
    { MIC-140 stream debug: UI queue drain timing suppressed.
    RecorderDebugLog(Format('[UI] DrainUiEventQueue: Count=%d, Time=%d ms, ThreadID=%d',
      [lCount, GetTickCount64 - lStart, PtrUInt(GetThreadID)])); }
end;

procedure TMainForm.LogUpdateDiagnostics;
var
  lElapsedMs: QWord;
  lNowMs: QWord;
  lOglFrames: QWord;
  lOglPaintMs: Double;
begin
  lNowMs := GetTickCount64;
  if fDiagLastLogTickMs = 0 then
    fDiagLastLogTickMs := lNowMs;
  lElapsedMs := lNowMs - fDiagLastLogTickMs;
  if lElapsedMs < 5000 then
    Exit;

  TakeOglChartPaintStats(lOglFrames, lOglPaintMs);
  {$IFDEF RECORDER_RUNTIME_DIAGNOSTICS}
  RecorderDebugLog(Format(
    '[RUNTIME-STAGE] elapsed=%d ticks=%d events=%d prepares=%d consume=%dms queue=%dms prepare=%dms serviceUI=%dms oglFrames=%d oglPaint=%.1fms',
    [lElapsedMs, fDiagUiTicks, fDiagDataEvents, fDiagRenderCount,
     fDiagDataConsumeMs, fDiagEventQueueMs, fDiagRenderMs, fDiagServiceUiMs,
     lOglFrames, lOglPaintMs]));
  {$ENDIF}
  fDiagLastLogTickMs := lNowMs;
  fDiagUiTicks := 0;
  fDiagDataEvents := 0;
  fDiagRenderCount := 0;
  fDiagDataConsumeMs := 0;
  fDiagEventQueueMs := 0;
  fDiagRenderMs := 0;
  fDiagServiceUiMs := 0;
end;

procedure TMainForm.ApplyTagEventSnapshot(ASnapshot: TRecorderEventSnapshot);
begin
  if ASnapshot = nil then
    Exit;

  if ASnapshot.HasAlarmData then
    { Tag setpoints/ranges still publish alarm notifications, but neither
      activation nor reset belongs in the application system journal. }
    Exit;

  if not ASnapshot.HasTagData then
    Exit;

  fLatestTagValues.Values[ASnapshot.TagName] :=
    FormatFloat('0.000', ASnapshot.Value);
  fRecorder.TimeSystem.UpdateFromTagSample(
    fRecorder.TimeSystem.SampleTimeToSession(ASnapshot.TimeSec,
      ASnapshot.BlockTimeDomain));
end;

{ Настройка шрифтов баннера состояния/времени под высоту pnRightStatus }
procedure TMainForm.SetupStatusBanner;
var
  lHalf, lStateSize, lTimeSize: Integer;
begin
  fStatusBorderColor := clNone;
  pnRightStatus.OnPaint := @PaintStatusBorder;
  lHalf := Max(0, pnRightStatus.ClientHeight -
    2 * pnRightStatus.BorderWidth) div 2;
  if lHalf < 24 then
    lHalf := 24;

  lStateSize := Max(12, pnRightStatus.ClientHeight div 5);
  lTimeSize := Max(14, pnRightStatus.ClientHeight div 4);

  lbState.AutoSize := False;
  lbState.Align := alTop;
  lbState.Height := lHalf;
  lbState.Layout := tlCenter;
  lbState.Font.Name := Font.Name;
  lbState.Font.Size := lStateSize;
  lbState.Font.Style := [fsBold];

  lbTime.AutoSize := False;
  lbTime.Align := alClient;
  lbTime.Layout := tlCenter;
  lbTime.Font.Name := Font.Name;
  lbTime.Font.Size := lTimeSize;
  lbTime.Font.Style := [fsBold];
end;

procedure TMainForm.SetupCommandButtons;
begin
  btnAddPage.Caption := '[]';
  btnAddPage.Hint := 'Formulars';
  btnAddPage.ShowHint := True;

  btnSettings.SetBounds(8, 8, 40, 42);
  btnSaveConfig.SetBounds(54, 8, 40, 42);
  btnSaveConfigAs.SetBounds(100, 8, 40, 42);
  btnRunWinpos.SetBounds(146, 8, 40, 42);
  btnStop.SetBounds(16, 58, 42, 42);
  btnPreview.SetBounds(66, 58, 42, 42);
  btnRecord.SetBounds(116, 58, 42, 42);
  cbSqlDbRecording.SetBounds(12, 112, 72, 23);
  btnSqlDb.SetBounds(86, 107, 72, 32);

  btnSettings.Caption := '';
  btnSettings.Images := ilCommandButtons;
  btnSettings.ImageIndex := CIconSettings;
  btnSettings.ImageWidth := 32;
  btnSettings.Hint := 'Settings';
  btnSettings.ShowHint := True;

  btnSaveConfig.Caption := '';
  btnSaveConfig.Images := ilCommandButtons;
  btnSaveConfig.ImageIndex := CIconSaveConfig;
  btnSaveConfig.ImageWidth := 32;
  btnSaveConfig.Hint := 'Save current config';
  
  btnSaveConfigAs.Caption := '';
  btnSaveConfigAs.Images := ilCommandButtons;
  btnSaveConfigAs.ImageIndex := CIconSaveConfigAs;
  btnSaveConfigAs.ImageWidth := 32;
  btnSaveConfigAs.Hint := 'Save as / load config';
  btnSaveConfigAs.Visible := True;
  btnSaveConfigAs.ShowHint := True;
  btnSaveConfig.ShowHint := True;

  btnRunWinpos.Caption := '';
  btnRunWinpos.Images := ilCommandButtons;
  btnRunWinpos.ImageIndex := CIconRunWp;
  btnRunWinpos.ImageWidth := 32;
  btnRunWinpos.Hint := 'Открыть каталог последнего замера';
  btnRunWinpos.ShowHint := True;

  btnStop.Caption := '';
  btnStop.Images := ilCommandButtons;
  btnStop.ImageIndex := CIconStop;
  btnStop.ImageWidth := 32;
  btnStop.Hint := 'Stop';
  btnStop.ShowHint := True;

  btnPreview.Caption := '';
  btnPreview.Images := ilCommandButtons;
  btnPreview.ImageIndex := CIconView;
  btnPreview.ImageWidth := 32;
  btnPreview.Hint := 'View';
  btnPreview.ShowHint := True;

  btnRecord.Caption := '';
  btnRecord.Images := ilCommandButtons;
  btnRecord.ImageIndex := CIconRecord;
  btnRecord.ImageWidth := 32;
  btnRecord.Hint := 'Record';
  btnRecord.ShowHint := True;

  btnClearSearch.Caption := 'X';
  btnClearSearch.Hint := ' Очистка поиска тегов';
  btnClearSearch.ShowHint := True;
end;

{ Обновление индикатора автомата состояний и цвета панели статуса }
procedure TMainForm.UpdateStateView;
begin
  lbState.Caption := TRecorderStateMachine.StateToString(fRecorder.StateMachine.State);
  UpdateTimeView;
  ReportSqlDbError;
  if (fRecorder.SqlDbManager <> nil) and
     (cbSqlDbRecording.Checked <> fRecorder.SqlDbManager.RecordingEnabled) then
  begin
    fUpdatingSqlDbRecording := True;
    try
      cbSqlDbRecording.Checked := fRecorder.SqlDbManager.RecordingEnabled;
    finally
      fUpdatingSqlDbRecording := False;
    end;
  end;

  case fRecorder.StateMachine.State of
    rsStop:
      pnRightStatus.Color := clSilver;
    rsPreviewArmed, rsPreview, rsRecordArmed:
      pnRightStatus.Color := clYellow;
    rsRecord:
      pnRightStatus.Color := clLime;
  end;

  lbState.Font.Color := clBlack;
  lbState.ParentColor := True;
  lbTime.Font.Color := clBlack;
  lbTime.ParentColor := True;
end;

procedure TMainForm.UpdateHardwareErrorView;
var
  I: Integer;
  lCount: Integer;
  lWarningCount: Integer;
  lIds: TStringList;
  lReason: string;
  lSourceId: string;
  lStateText: string;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;
  lIds := fHardwareStatusSourceIds;
  if lIds = nil then
    Exit;
  lIds.Clear;
  RecorderEnumerateConfiguredSourceIds(fRecorder.TagRegistry, lIds, True);
    lCount := 0;
    lWarningCount := 0;
    lbState.Hint := '';
    for I := 0 to lIds.Count - 1 do
    begin
      lSourceId := lIds[I];
      if not RecorderConfiguredDataSourceEnabled(fRecorder.TagRegistry,
        lSourceId) then
        Continue;
      if RecorderHardwareIsSourceOffline(lSourceId) then
      begin
        Inc(lCount);
        lReason := RecorderHardwareSourceOfflineReason(lSourceId);
      end
      else
      begin
        lReason := RecorderHardwareSourceWarning(lSourceId);
        if lReason = '' then
          Continue;
        Inc(lWarningCount);
      end;
      if lbState.Hint <> '' then
        lbState.Hint := lbState.Hint + LineEnding;
      lbState.Hint := lbState.Hint + lSourceId + ': ' + lReason;
    end;
    lStateText := TRecorderStateMachine.StateToString(
      fRecorder.StateMachine.State);
    case fRecorder.StateMachine.State of
      rsStop: pnRightStatus.Color := clSilver;
      rsPreviewArmed, rsPreview, rsRecordArmed:
        pnRightStatus.Color := clYellow;
      rsRecord: pnRightStatus.Color := clLime;
    end;
    lbState.Font.Color := clBlack;
    lbTime.Font.Color := clBlack;
    if (lCount = 0) and (lWarningCount = 0) then
    begin
      lbState.Caption := lStateText;
      lbState.ShowHint := False;
      SetStatusBorderColor(clNone);
      Exit;
    end;
    lbState.Caption := Format('%s  ! %d',
      [lStateText, lCount + lWarningCount]);
    lbState.ShowHint := True;
    if lCount > 0 then
      SetStatusBorderColor(clRed)
    else
      SetStatusBorderColor($0080C0FF);
end;

procedure TMainForm.SetStatusBorderColor(AColor: TColor);
begin
  if fStatusBorderColor = AColor then Exit;
  fStatusBorderColor := AColor;
  pnRightStatus.Invalidate;
end;

procedure TMainForm.PaintStatusBorder(Sender: TObject);
var
  lPenColor: TColor;
  lPenWidth: Integer;
  lPenStyle: TPenStyle;
  lBrushStyle: TBrushStyle;
  I: Integer;
begin
  if fStatusBorderColor = clNone then Exit;
  with pnRightStatus.Canvas do
  begin
    lPenColor := Pen.Color;
    lPenWidth := Pen.Width;
    lPenStyle := Pen.Style;
    lBrushStyle := Brush.Style;
    try
      Pen.Color := fStatusBorderColor;
      Pen.Width := 1;
      Pen.Style := psSolid;
      Brush.Style := bsClear;
      for I := 0 to pnRightStatus.BorderWidth - 1 do
        Rectangle(I, I, pnRightStatus.Width - I, pnRightStatus.Height - I);
    finally
      Pen.Color := lPenColor;
      Pen.Width := lPenWidth;
      Pen.Style := lPenStyle;
      Brush.Style := lBrushStyle;
    end;
  end;
end;

procedure TMainForm.ReportSqlDbError;
var
  lError: string;
  lNotice: string;
begin
  lError := '';
  if (fRecorder.SqlDbManager <> nil) and
     (fRecorder.SqlDbManager.Runtime <> nil) then
    lError := fRecorder.SqlDbManager.Runtime.LastError;
  lNotice := RecorderSqlTakeConnectivityNotice;
  if lNotice <> '' then
  begin
    AddLog(lNotice);
    fLastSqlDbError := lError;
    Exit;
  end;
  if (lError = '') or (lError = fLastSqlDbError) then
    Exit;
  fLastSqlDbError := lError;
  RecorderDebugLog('SQL database unavailable: ' + lError);
  AddLog('SQL database unavailable: ' + lError);
end;

procedure TMainForm.UpdateMeasurementSectionTags;
begin
  if (fComponentManager <> nil) and (fRecorder <> nil) then
    fComponentManager.PublishGeneratedTags(fRecorder.TagRegistry);
end;

procedure TMainForm.UpdateTimeView;
begin
  if fRecorder.TimeSystem <> nil then
    lbTime.Caption := fRecorder.TimeSystem.Snapshot.DisplayText
  else
    lbTime.Caption := '00:00:00';
  UpdateHardwareErrorView;
end;

procedure TMainForm.LogCommandError(const ACommand: string; E: Exception);
begin
  AddLog(ACommand + ' failed: ' + E.Message);
end;

procedure TMainForm.RecoverOfflineSourcesAfterLoadOnce;
begin
  if fStartupOfflineRecoveryDone then
    Exit;
  fStartupOfflineRecoveryDone := True;
  { Ошибка одного прибора не должна запускать общий reset/reconnect. Источник
    остаётся offline до адресного сброса из дерева устройств. }
end;

{ Реакция на смену состояний сбора данных }
procedure TMainForm.PrepareRuntimeForConfiguration;
begin
  PrepareAlgorithmsForFormConfiguration;
  PrepareHardwareForConfiguration;
end;

procedure TMainForm.PrepareHardwareForConfiguration;
var
  I: Integer;
begin

  { Источники и теги к этому моменту уже созданы. Подключение, программирование
    модулей и выделение аппаратных буферов выполняются здесь, а не при Preview. }
  if (fRecorder.DataSources <> nil) and fDataSourcesConfigured then
    try
      WarmupHardwareNetwork;
      fRecorder.DataSources.PrepareHardwareAll;
      RecoverOfflineSourcesAfterLoadOnce;
      for I := 0 to fRecorder.DataSources.LastErrorCount - 1 do
        AddLog('Device connection error: ' +
          fRecorder.DataSources.LastErrors[I]);
    except
      on E: Exception do
        { Проект можно открыть без подключённого стенда. StartAll повторит
          подготовку оборудования при запуске просмотра. }
        AddLog('Hardware preparation deferred: ' + E.Message);
    end;

end;

procedure TMainForm.PrepareAlgorithmsForFormConfiguration;
begin
  if fRecorder.AlgorithmManager <> nil then
    fRecorder.AlgorithmManager.PrepareConfiguration;

  if fRecorder.EventBus <> nil then
    fRecorder.EventBus.Publish(TRecorderEventBus.MakeEvent(rceConfigurationPrepared,
      Self, 'ConfigurationPrepared'));
end;

procedure TMainForm.WarmupHardwareNetwork;
const
  CNetworkWarmupTimeoutMs = 3000;
var
  lFoundDevices: TStringList;
  lStartedAt: QWord;
begin
  { A single UDP discovery pass activates the selected adapter and resolves
    the local route before several device workers open TCP simultaneously.
    It does not occupy the single-client TCP service of MIC devices. }
  lFoundDevices := TStringList.Create;
  try
    lStartedAt := GetTickCount64;
    RecorderDiscoverMeraBroadcast(lFoundDevices, CNetworkWarmupTimeoutMs);
    RecorderDebugLog(Format('[HardwarePrepare] network warmup bind=%s '+
      'responses=%d elapsed=%dms devices="%s"', [RecorderNetworkBindAddress,
      lFoundDevices.Count, GetTickCount64 - lStartedAt,
      StringReplace(lFoundDevices.CommaText, '"', '''', [rfReplaceAll])]));
  finally
    lFoundDevices.Free;
  end;
end;

procedure TMainForm.EnsureSqlDbControlTag;
var
  lConfigFileName: string;
  lTag: TRecorderTag;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then Exit;
  lTag := fRecorder.TagRegistry.FindByName(CRecorderSqlDbControlTagName);
  if lTag = nil then
    lTag := fRecorder.TagRegistry.CreateTag(CRecorderSqlDbControlTagName, 256, True);
  lTag.IsVirtual := True;
  lTag.SourceId := 'system:sql-db';
  lTag.ModuleType := 'SQLdb';
  lTag.Description := 'Служебное управление записью SQL DB (>0.5 вкл., <0.5 выкл.)';
  lTag.UnitName := '';
  lTag.RangeMin := 0;
  lTag.RangeMax := 1;

  if not SameText(fRecorder.SqlDbManager.Config.ControlTagName,
    CRecorderSqlDbControlTagName) then
  begin
    fRecorder.SqlDbManager.Config.ControlTagName := CRecorderSqlDbControlTagName;
    lConfigFileName := RecorderProjectSqlConfigFileName(fProjectConfigDir);
    fRecorder.SqlDbManager.Config.SaveToFile(lConfigFileName);
  end;

  PublishSqlDbControlState(fRecorder.SqlDbManager.RecordingEnabled);
end;

function TMainForm.PaletteIconIndex(const AIconId: string): Integer;
begin
  Result := RcIconIndex(AIconId);
end;

procedure TMainForm.PaletteFactorySelected(
  AFactory: TRecorderComponentFactoryBase; AButton: TSpeedButton);
begin
  if (AFactory = nil) or (AButton = nil) then
  begin
    ReleaseAddTool;
    Exit;
  end;
  if (fPendingFactory = AFactory) and (not AButton.Down) then
  begin
    ReleaseAddTool;
    Exit;
  end;
  AButton.Down := True;
  SelectAddFactory(AFactory, AButton);
end;

procedure TMainForm.PaletteGroupOpening(Sender: TObject);
begin
  ReleaseAddTool;
end;

procedure TMainForm.SelectAddFactory(AFactory: TRecorderComponentFactoryBase;
  AButton: TSpeedButton);
begin
  if (AFactory = nil) or (AButton = nil) then
    Exit;
  fPendingFactory := AFactory;
  if fEditModeButton <> nil then fEditModeButton.Down := True;
  if fFormEditor <> nil then
  begin
    fFormEditor.Enabled := True;
    fFormEditor.ArmComponentPlacement;
  end;
end;

procedure TMainForm.ReleaseAddTool;
begin
  fPendingFactory := nil;
  if fFormEditor <> nil then fFormEditor.CancelComponentPlacement;
  if fComponentPalette <> nil then
    fComponentPalette.ResetSelection;
end;

procedure TMainForm.PlaceSelectedTool(const APoint: TPoint);
var
  lPage: TRecorderFormPage;
  lComponent: TRecorderVisualComponent;
  lContext: TRecorderComponentCreateContext;
  lStartedAt: QWord;
  lElapsedMs: QWord;
  lFactory: TRecorderComponentFactoryBase;
begin
  lPage := GetActiveEditorPage;
  if (lPage = nil) or (fPendingFactory = nil) then begin ReleaseAddTool; Exit; end;
  lFactory := fPendingFactory;
  lStartedAt := GetTickCount64;
  try
    if not IsUserMnemonicPage(lPage) then
      raise ERecorderFormError.Create(
        'Components can be added only to user mnemonic pages');
    if fFormEditor <> nil then
      fFormEditor.RememberUndoStep;
    Inc(fNextComponentNo);
    lContext := Default(TRecorderComponentCreateContext);
    lContext.Page := lPage;
    lContext.ProjectConfigDir := fProjectConfigDir;
    lContext.ComponentNo := fNextComponentNo;
    if fRecorder.TagRegistry <> nil then
    begin
      lContext.SelectedTag := fRecorder.TagRegistry.SelectedTag;
      if fRecorder.TagRegistry.TagCount > 0 then
        lContext.DefaultTag := fRecorder.TagRegistry.Tags[0];
    end;
    lComponent := lFactory.CreateComponentForPage(lContext);
    try
      if fComponentManager.AddToPage(lPage, lComponent) and
        (fFormEditor <> nil) then
        fFormEditor.ClearSelection;
    except
      lComponent.Free;
      raise;
    end;
    if fFormEditor <> nil then
      fFormEditor.PositionComponentAt(lComponent, APoint);
    AddLog('Form component added: ' + lComponent.Id);
    { PlaceSelectedTool вызывается из MouseDown панели/дочернего контрола.
      Синхронный rebuild уничтожил бы Sender до возврата из обработчика. }
    if not fRenderActivePageQueued then
    begin
      fRenderActivePageQueued := True;
      Application.QueueAsyncCall(@DeferredRenderActivePage, 0);
    end;
    lElapsedMs := GetTickCount64 - lStartedAt;
    if lElapsedMs >= 50 then
      RecorderDebugLog(Format('[MNEMO-PERF] place factory=%s components=%d elapsed=%dms',
        [lFactory.TypeId, lPage.ComponentCount, lElapsedMs]));
  except
    on E: Exception do LogCommandError('Add mnemonic component', E);
  end;
  ReleaseAddTool;
end;

procedure TMainForm.DeferredPrepareRuntime(Data: PtrInt);
var lIndex: Integer;
begin
  if csDestroying in ComponentState then Exit;
  try
    { Startup acceptance loads the real UI/config/plugin path without issuing
      hardware setup commands. The ordinary startup remains unchanged. }
    for lIndex := 1 to ParamCount do
      if SameText(ParamStr(lIndex), '--startup-ui-smoke') then
      begin
        RebuildTagList(edTagSearch.Text);
        RenderActivePage;
        fPluginRuntime.NotifyAll(PN_RCINITIALIZED);
        AddLog('RESULT Startup UI ready; hardware preparation skipped.');
        Exit;
      end;
    AddLog('Deferred hardware preparation started.');
    PrepareRuntimeForConfiguration;
    { One offline source must not keep the successfully prepared devices hidden
      until opening the settings dialog rebuilds the views. }
    UpdateActiveSourceIds;
    RebuildTagList(edTagSearch.Text);
    { Rebuild the currently visible page as well. In Stop mode the periodic
      display cycle is not guaranteed to repaint the digital table after the
      asynchronous device preparation has changed active source visibility. }
    RenderActivePage;
    { RCInit означает готовое приложение: GUI создан, проект и GUI-конфиг
      загружены, плагины созданы и уже получили RCLoadConfig, runtime
      источников подготовлен. }
    fPluginRuntime.NotifyAll(PN_RCINITIALIZED);
    AddLog('Deferred hardware preparation finished.');
  finally
    { Заставка закрывается только после загрузки проекта и отложенной
      подготовки runtime, а не сразу после создания главной формы. }
    if Assigned(fOnStartupReady) then
      fOnStartupReady(Self);
  end;
end;

procedure TMainForm.OpenRecordSession;
begin
  OpenRecordFrame;
end;

procedure TMainForm.CloseRecordSession;
begin
  CloseRecordFrame;
end;

procedure TMainForm.ResetDisplaySessions;
begin
  ResetTrendSessions;
end;

procedure TMainForm.StartAcquisition;
begin
  StartDataSources;
end;

procedure TMainForm.StopAcquisition;
begin
  StopDataSources;
end;

procedure TMainForm.RunStateChanged(AOldState, ANewState: TRecorderState;
  ATransition: TRecorderStateTransition);
var
  lDacFactory: TRecorderComponentFactoryBase;
begin
  { DAC stream lifetime follows acquisition, independently of file recording. }
  lDacFactory := fComponentFactory.FindFactory(TRecorderDacComponent.TypeId);
  if lDacFactory is TRecorderDacComponentFactory then
    if ANewState in [rsPreview, rsRecord] then
      TRecorderDacComponentFactory(lDacFactory).EnterPreview
    else if ANewState = rsStop then
      TRecorderDacComponentFactory(lDacFactory).LeavePreview;
  if (ANewState = rsRecord) and (AOldState <> rsRecord) then
    fComponentManager.DoStart
  else if (AOldState = rsRecord) and (ANewState <> rsRecord) then
    fComponentManager.DoStop;
  if fPluginRuntime <> nil then
    fPluginRuntime.NotifyRunTransition(ATransition);
  UpdateStateView;
  UpdateCoordinatorSnapshot;
end;

procedure TMainForm.LifecycleMessage(const AMessage: string);
begin
  AddLog(AMessage);
end;

procedure TMainForm.CaptureProgrammingState(
  AState: TRecorderSourceProgrammingState);
var
  I: Integer;
  lEntry: TRecorderConfiguredDataSource;
  lEntries: TObjectList;
begin
  if AState = nil then Exit;
  lEntries := RecorderConfiguredDataSourceList(fRecorder.TagRegistry);
  if lEntries = nil then Exit;
  for I := 0 to lEntries.Count - 1 do
  begin
    lEntry := TRecorderConfiguredDataSource(lEntries[I]);
    AState.Add(lEntry.SourceId, RecorderSourceProgrammingSignatureById(
      fRecorder.TagRegistry, lEntry.SourceId));
  end;
end;

function TMainForm.SourceProgrammingApplied(const ASourceId,
  ASignature: string): Boolean;
begin
  Result := RecorderSourceProgrammingAlreadyApplied(fRecorder.TagRegistry,
    ASourceId, ASignature);
end;

function TMainForm.AcquisitionRunning: Boolean;
begin
  Result := (fRecorder.DataSources <> nil) and fRecorder.DataSources.Running;
end;

procedure TMainForm.StopAcquisitionForConfiguration;
begin
  StopDataSources;
end;

procedure TMainForm.ReplaceRuntimeSource(const ASourceId: string);
begin
  RecorderReplaceRuntimeSource(fRecorder, ASourceId,
    fRecorder.RunSettings.DataUpdateMs, @DeviceTestLog, False);
end;

procedure TMainForm.EnsureRuntimeSources;
begin
  EnsureRuntimeDataSources;
end;

procedure TMainForm.PrepareAlgorithms;
begin
  if fRecorder.AlgorithmManager <> nil then
    fRecorder.AlgorithmManager.PrepareConfiguration;
end;

procedure TMainForm.PrepareHardware;
begin
  { ConfigurationService уже вызывает PrepareAlgorithms отдельным шагом. }
  PrepareHardwareForConfiguration;
end;

procedure TMainForm.StartAcquisitionAfterConfiguration;
begin
  StartDataSources;
end;

procedure TMainForm.SyncEnabledSourceStates;
var
  I: Integer;
  lConfigured: TRecorderConfiguredDataSource;
begin
  for I := 0 to fRecorder.DataSources.SourceCount - 1 do
  begin
    lConfigured := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry,
      fRecorder.DataSources.Sources[I].SourceId);
    if lConfigured <> nil then
      fRecorder.DataSources.SetSourceEnabled(
        fRecorder.DataSources.Sources[I].SourceId, lConfigured.Enabled);
  end;
end;

procedure TMainForm.LogConfigurationResult(
  AResult: TRecorderConfigurationResult);
var
  I: Integer;
begin
  if AResult = nil then Exit;
  for I := 0 to AResult.Messages.Count - 1 do
    AddLog(AResult.Messages[I]);
end;

procedure TMainForm.ResetTrendSessions;
var
  I: Integer;
begin
  fComponentManager.BeginAcquisitionSession(fRecorder.TagRegistry);
  if fFormEditor <> nil then
    fFormEditor.ResetTrendSessions;
  if fDetachedForms <> nil then
    for I := 0 to fDetachedForms.Count - 1 do
      TDetachedMnemonicForm(fDetachedForms.Objects[I]).ResetTrendSessions;
end;

end.
