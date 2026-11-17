unit uRecorderSettingsDialog;

{
  Модуль uRecorderSettingsDialog

  Назначение:
    Диалог настройки параметров рекордера и конфигурации аппаратных каналов/устройств.
    Позволяет задавать параметры отображения, буферизации, записи, условия
    старта/останова сбора данных, а также импортировать сигналы из файлов формата Mera.

  Библиотеки и зависимости:
    - Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls: стандартные модули LCL.
    - ComCtrls, ImgList, Grids, Buttons: компоненты UI (дерево устройств, списки каналов).
    - uRecorderStateMachine, uRecorderRunControlSettings, uRecorderTags: бизнес-логика рекордера.

    - uMeraFile: парсинг файлов конфигурации сигналов Mera.
    - uRecorderCommandImages: константы индексов иконок UI.

  Ограничение для расширений:
    Не добавлять новые ветви, распознающие конкретный plugin по имени файла или
    класса (включая существующий переход к настройкам Lua). Настройки плагина
    должны открываться через общий SDK/UI контракт и принадлежать плагину.
}

{$mode objfpc}{$H+}
{$codepage UTF8}
interface
uses
  Classes, SysUtils, Math, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  ComCtrls, ImgList, Grids, Buttons, Menus, LCLType, LCLIntf, LMessages,
  uRecorderStateMachine, uRecorderRunControlSettings, uRecorderTags, uMeraFile,
  uRecorderCommandImages, uRcIconIds, uTagSettingsDialog, uComponentServices,
  uRecorderSpectrumEngine, uRecorderFrequencyBands, uRecorderFrequencyBandsDialog,
  uRecorderHardwareTree, uRecorderMeraSdbThermocouples, uRecorderMeraPaths,
  uRecorderTagBalance, uRecorder, uRecorderSettingsSourceProbe,
  uRecorderAlgorithmManager, uRecorderAlgorithmEditorFrame,
  uRecorderHardwareLiveDevices, uRecorderVirtualTagDialog,
  uRecorderNetworkBinding, uRecorderPluginInfo, uRecorderPluginConfig,
  uRecorderPluginRuntime, uRecorderPluginApi, uLuaCalcSettingsDialog,
  uRecorderCoordinatorClient,
  uRecorderWindowDragTrace;

type
  { TRecorderSettingsDialog }

  { Класс диалогового окна настроек рекордера }
  TRecorderSettingsDialog = class(TForm)
  published
    fPageControl: TPageControl;                 // Контейнер вкладок настроек
    fApplyButton: TButton;                     // Кнопка "Применить"
    fHardwareTree: TTreeView;                   // Дерево аппаратной конфигурации/устройств
    edHardwareSourceAddress: TEdit;
    btnHardwareSourceAddressApply: TButton;
    cbNetworkInterface: TComboBox;
    edNetworkTestHost: TEdit;
    edNetworkTestPort: TEdit;
    btnNetworkTest: TButton;
    lblNetworkTestResult: TLabel;
    btnDeviceAdd: TBitBtn;                      // Кнопка добавления устройства (Mera-файла)
    btnChannelAdd: TBitBtn;                     // Кнопка добавления выбранного канала в список активных
    btnChannelRemove: TBitBtn;                  // Кнопка удаления канала из списка активных
    btnChannelEdit: TBitBtn;                    // Кнопка настройки выбранного тега
    pnChannelMoveButtons: TPanel;               // Панель кнопок перемещения каналов
    spChannels: TSplitter;                      // Разделитель между сетками доступных и выбранных каналов
    fAvailableChannelsGrid: TStringGrid;        // Таблица доступных для выбора каналов
    fSelectedChannelsGrid: TStringGrid;         // Таблица выбранных (активных) каналов
    edSelectedChannelsFilter: TEdit;
    btnSelectedChannelsClear: TButton;
    cbHideInactiveSelectedChannels: TCheckBox;
    cbOnlyVirtualSelectedChannels: TCheckBox;
    cbFilterChannelUnits: TCheckBox;
    cbFilterSourceUnits: TCheckBox;
    cmbChannelUnitCategory: TComboBox;
    pnCreateVirtualTag: TPanel;
    btnCreateVirtualTag: TBitBtn;
    btnChannelImport: TButton;
    btnChannelExport: TButton;
    pnPluginToolbar: TPanel;
    btnPluginAdd: TButton;
    btnPluginDelete: TButton;
    lbPluginDirectory: TLabel;
    lvPlugins: TListView;
    spChannelAlgorithms: TSplitter;             // Разделитель между каналами и алгоритмами
    fAlgorithmsTree: TTreeView;                 // Дерево алгоритмов каналов
    fAlgorithmKindCombo: TComboBox;             // Тип создаваемого алгоритма
    btnAlgorithmAdd: TBitBtn;                   // Создать алгоритм по выбранным каналам
    btnAlgorithmRemove: TBitBtn;                // Удалить узел алгоритма
    btnAlgorithmConfig: TBitBtn;                // Применить параметры FFT-узла
    btnFrequencyBands: TBitBtn;                 // Настроить частотные полосы
    fAlgorithmFftSizeEdit: TEdit;               // Размер FFT
    fAlgorithmFftSizeUpDown: TUpDown;           // Стрелочки изменения размера FFT
    fAlgorithmSampleRateEdit: TEdit;            // Частота опроса
    fAlgorithmPortionLabel: TLabel;             // Размер порции в секундах
    fAlgorithmAverageBlocksEdit: TEdit;         // Количество блоков усреднения
    fAlgorithmOverlapEdit: TEdit;               // Перекрытие FFT
    fAlgorithmOverlapCombo: TComboBox;          // Режим перекрытия FFT
    fAlgorithmWindowCombo: TComboBox;           // Оконная функция
    fAlgorithmNormalizeCombo: TComboBox;        // Нормировка спектра
    fAlgorithmZeroPadCheck: TCheckBox;          // Дополнять нулями
    fAlgorithmAhCorrectionCheck: TCheckBox;     // Коррекция АЧХ
    fAlgorithmIntegrationGroup: TRadioGroup;    // Режим интегрирования
    fAlgorithmBandRmsCheck: TCheckBox;
    fAlgorithmBandMaxCheck: TCheckBox;
    fAlgorithmBandMaxFrequencyCheck: TCheckBox;
    fAlgorithmWriteEstimatesCheck: TCheckBox;
    fAlgorithmParallelChannelsCheck: TCheckBox;
    Cfg: TEdit;

    // Поля ввода общих настроек
    fScreenUpdateEdit: TEdit;                   // Период обновления экрана (сек)
    fBufferSecondsEdit: TEdit;                  // Длина отображаемого буфера (сек)
    fDataUpdateEdit: TEdit;                     // Период обновления данных (сек)
    fTestNameEdit: TEdit;                       // Имя текущего испытания
    fProductNameEdit: TEdit;                    // Имя исследуемого изделия
    fModifyNameCheck: TCheckBox;                // Флаг автоматической модификации имени испытания
    fPrehistoryCheck: TCheckBox;                // Флаг записи предыстории
    fPrehistoryEdit: TEdit;                     // Длина предыстории (сек)
    fResetTimeCheck: TCheckBox;                 // Флаг сброса времени при старте записи
    fWriteWithPausesCheck: TCheckBox;           // Флаг разрешения записи с паузами
    fSaveConfigWithDataCheck: TCheckBox;        // Флаг сохранения файла конфигурации вместе с данными
    fWorkDirEdit: TEdit;                        // Рабочий каталог сохранения файлов
    fRecordShareNameEdit: TEdit;                // Имя SMB-ресурса каталога замеров
    btnPublishRecordDir: TButton;               // Публикация каталога замеров в SMB
    btnPublishMeraFiles: TButton;
    fMeraFilesPathEdit: TEdit;                  // Каталог Mera Files (SDB, калибровки)
    fTemplateCheck: TCheckBox;                  // Флаг использования шаблона имени файла
    fTemplateButton: TButton;                   // Кнопка настройки шаблона
    fFrameDirEdit: TEdit;                       // Путь к текущему кадру данных

    // Условия старта записи
    fStartManualRadio: TRadioButton;            // Старт вручную (по кнопке)
    fStartLevelRadio: TRadioButton;             // Старт по достижению уровня сигнала
    fStartTriggerRadio: TRadioButton;           // Старт по внешнему триггеру
    fStartTriggerEdit: TEdit;                   // Номер триггера старта
    fStartChannelCombo: TComboBox;              // Канал-источник для условия старта
    fStartEdgeCombo: TComboBox;                 // Направление перехода (больше/меньше)
    fStartLevelEdit: TEdit;                     // Пороговый уровень для старта

    // Условия останова записи
    fStopManualRadio: TRadioButton;             // Останов вручную (по кнопке)
    fStopLevelRadio: TRadioButton;              // Останов по уровню сигнала
    fStopDurationRadio: TRadioButton;           // Останов по длительности (таймеру)
    fStopDurationEdit: TEdit;                   // Время записи до останова (сек)
    fStopChannelCombo: TComboBox;               // Канал-источник для условия останова
    fStopEdgeCombo: TComboBox;                  // Направление перехода для останова
    fStopLevelEdit: TEdit;                      // Пороговый уровень для останова
    fStopReturnToPreviewCheck: TCheckBox;       // Флаг возврата в режим просмотра после останова

    // Обработчики событий UI элементов диалога
    gbWorkstation: TGroupBox;
    edWorkstationName: TEdit;
    cbUseComputerName: TCheckBox;
    procedure WorkstationNameChanged(Sender: TObject);
    procedure UseComputerNameChanged(Sender: TObject);
    procedure ApplyButtonClick(Sender: TObject);
    procedure OkButtonClick(Sender: TObject);
    procedure ConditionChanged(Sender: TObject);
    procedure btnDeviceAddClick(Sender: TObject);
    procedure btnChannelAddClick(Sender: TObject);
    procedure btnChannelRemoveClick(Sender: TObject);
    procedure btnChannelEditClick(Sender: TObject);
    procedure btnChannelImportClick(Sender: TObject);
    procedure btnChannelExportClick(Sender: TObject);
    procedure btnCreateVirtualTagClick(Sender: TObject);
    procedure TagTreeDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure TagTreeDragOver(Sender, Source: TObject; X, Y: Integer;
      State: TDragState; var Accept: Boolean);
    procedure TagTreeDblClick(Sender: TObject);
    procedure TagTreeMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure TagTreeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TagTreeBeginMoveClick(Sender: TObject);
    procedure TagTreeMoveHereClick(Sender: TObject);
    procedure TagTreeCancelMoveClick(Sender: TObject);
    procedure TagTreeAddRootClick(Sender: TObject);
    procedure TagTreeAddChildClick(Sender: TObject);
    procedure TagTreeRenameClick(Sender: TObject);
    procedure TagTreeDeleteClick(Sender: TObject);
    procedure fAvailableChannelsGridDblClick(Sender: TObject);
    procedure fAvailableChannelsGridMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure fSelectedChannelsGridDrawCell(Sender: TObject; aCol,
      aRow: Integer; aRect: TRect; aState: TGridDrawState);
    procedure fSelectedChannelsGridDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure fSelectedChannelsGridDragOver(Sender, Source: TObject; X, Y: Integer;
      State: TDragState; var Accept: Boolean);
    procedure fSelectedChannelsGridDblClick(Sender: TObject);
    procedure fSelectedChannelsGridKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure fSelectedChannelsGridMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure fAlgorithmsTreeChange(Sender: TObject; Node: TTreeNode);
    procedure fAlgorithmsTreeDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure fAlgorithmsTreeDragOver(Sender, Source: TObject; X, Y: Integer;
      State: TDragState; var Accept: Boolean);
    procedure btnAlgorithmAddClick(Sender: TObject);
    procedure btnAlgorithmRemoveClick(Sender: TObject);
    procedure btnAlgorithmConfigClick(Sender: TObject);
    procedure btnFrequencyBandsClick(Sender: TObject);
    procedure fAlgorithmAhCorrectionCheckChange(Sender: TObject);
    procedure fAlgorithmFftParamChange(Sender: TObject);
    procedure fAlgorithmOverlapComboChange(Sender: TObject);
    procedure fHardwareTreeDblClick(Sender: TObject);
    procedure fHardwareTreeChange(Sender: TObject; Node: TTreeNode);
    procedure fHardwareTreeCustomDrawItem(Sender: TCustomTreeView;
      Node: TTreeNode; State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure HardwareSourceAddressApplyClick(Sender: TObject);
    procedure fHardwareTreeMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: Integer);
    procedure fHardwareTreeMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure fHardwareTreeContextPopup(Sender: TObject; MousePos: TPoint;
      var Handled: Boolean);
    procedure fHardwareTreeKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure fHardwareTreeEditing(Sender: TObject; Node: TTreeNode;
      var AllowEdit: Boolean);
    procedure fHardwareTreeEdited(Sender: TObject; Node: TTreeNode;
      var S: string);
    procedure HardwareRenameAliasClick(Sender: TObject);
    procedure HardwareAliasPopup(Sender: TObject);
    procedure fAlgorithmsTreeKeyDown(Sender: TObject; var Key: Word;
      Shift: TShiftState);
    procedure fCfgKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure fAlgorithmFftSizeUpDownClick(Sender: TObject; Button: TUDBtnType);
    procedure WorkDirBrowseClick(Sender: TObject);
    procedure PublishRecordDirClick(Sender: TObject);
    procedure MeraFilesPathBrowseClick(Sender: TObject);
    procedure NetworkTestClick(Sender: TObject);
  private
    fWindowDragTrace: TRecorderWindowDragTrace;
    fWindowDragRedrawDisabled: Boolean;
    fRecorder: TRecorder;
    fPluginCatalog: TRecorderPluginCatalog;
    fPluginList: TListView;
    fPluginConfigFileName: string;
    fPluginRuntime: TRecorderPluginRuntime;
    fSourceProbe: TRecorderSettingsSourceProbe;
    fDeviceImageList: TCustomImageList;
    fVirtualTagIcon: Graphics.TBitmap;
    fInactiveTagIcon: Graphics.TBitmap;
    fProtocolTagIcon: Graphics.TBitmap;
    fProtocolTagImageIndex: Integer;
    fTagDialogImageList: TCustomImageList;      // Список иконок диалога настройки тегов
    fSelectedChannelTags: TList;                // Row-map выбранных каналов на TRecorderTag
    fAvailableChannelSignals: TList;            // Row-map доступных каналов
    fSelectedChannelsPages: TPageControl;
    fSelectedChannelsTree: TTreeView;
    fSelectedChannelsPopup: TPopupMenu;
    fTagTreePendingMoveTags: TList;
    fTagTreeMoveTargetsOnly: Boolean;
    fUpdatingChannelUnitCategories: Boolean;
    fSpectrumConfigTree: TRecorderSpectrumConfigTree; // Черновая модель алгоритмов вкладки каналов
    fFrequencyBands: TRecorderFrequencyBandList; // Черновая модель частотных полос
    fAlgorithmDropMenu: TPopupMenu;
    fHardwareSearchPingCheck: TCheckBox;
    fCanDrag: Boolean;
    fDragStartPt: TPoint;
    fDragSelectActive: Boolean;
    fDragSelectStart: TPoint;
    fDragSelectEnd: TPoint;
    fSelectingGrid: TStringGrid;
    fSavedSelection: TGridRect;
    fDataSourcesChanged: Boolean;
    fRuntimeAlgorithmEditor: TRecorderAlgorithmEditorFrame;
    procedure fSelectedChannelsGridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure fSelectedChannelsGridMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure SelectedChannelsFilterChanged(Sender: TObject);
    procedure RefreshChannelUnitCategories;
    function ChannelPassesUnitFilter(ATag: TRecorderTag): Boolean;
    procedure ChannelFilterCategories(ATag: TRecorderTag; AItems: TStrings);
    procedure SelectedChannelsFilterClearClick(Sender: TObject);
    procedure GridPaint(Sender: TObject);
    procedure InitializeChannelExchangeButtons;
    procedure InitializeSelectedChannelsPopup;
    procedure InitializeSelectedChannelsPages;
    procedure PopulateSelectedChannelsTree;
    function DefaultTagGroupPath: string;
    function EffectiveTagGroupPath(ATag: TRecorderTag): string;
    function NormalizeTagGroupPath(const APath: string): string;
    function TagGroupNodePath(ANode: TTreeNode): string;
    function EnsureTagGroupNode(const APath: string): TTreeNode;
    function SelectedTagTreeGroupNode: TTreeNode;
    function TagTreeHasGroupPath(const APath: string): Boolean;
    function TagTreeHasNodeName(const AName: string;
      AExceptNode: TTreeNode = nil): Boolean;
    function TagTreeNodeHasTagChild(ANode: TTreeNode): Boolean;
    procedure MoveSelectedChannelTagsToTreeGroup(ATarget: TTreeNode);
    procedure MoveSelectedTreeTagsToTreeGroup(ATarget: TTreeNode);
    
    // Вспомогательные методы работы с Mera-сигналами
    procedure ApplyMeraSignalToTag(ATag: TRecorderTag; ASignal: TMeraSignalInfo);
    function CloneMeraSignalForTag(ASignal: TMeraSignalInfo;
      const ATagName: string): TMeraSignalInfo;
    function SignalSourceId(ASignal: TMeraSignalInfo): string;
    function MeraSourceId(const AFileName: string): string;
    function SignalSourceGroup(ASignal: TMeraSignalInfo): string;
    function FindTagBySourceAddress(const ASourceId, AAddress: string): TRecorderTag;
    function SignalHasLinkedTag(ASignal: TMeraSignalInfo): Boolean;
    function TagIsVirtual(ATag: TRecorderTag): Boolean;
    function TagLinkedToInactiveHardware(ATag: TRecorderTag): Boolean;
    function TagBelongsToDeletedSource(ATag: TRecorderTag): Boolean;
    function RemoveDeletedSourceTagByName(const ATagName: string): Boolean;
    function SelectedTagByGridRow(ARow: Integer): TRecorderTag;
    procedure CollectSelectedGridTags(ATags: TList);
    procedure SortSelectedChannelsByColumn(AColumn: Integer);
    procedure OpenChannelTagSettings(ATag: TRecorderTag);
    procedure OpenChannelTagsSettings(ATags: TList);
    procedure OpenSelectedChannelTagSettings;
    procedure SelectedChannelsPopupEditClick(Sender: TObject);
    procedure AddSpectrumAlgorithmsFromSelectedChannels;
    procedure AddSpectrumAlgorithmForTag(ATag: TRecorderTag;
      ATargetNode: TRecorderSpectrumConfigNode);
    function CreateSpectrumConfigNode(ATag: TRecorderTag): TRecorderSpectrumConfigNode;
    function SelectedSpectrumConfigNode: TRecorderSpectrumConfigNode;
    procedure ApplySpectrumSettingsToBindings(
      ANode: TRecorderSpectrumConfigNode;
      const ASettings: TRecorderSpectrumSettings);
    procedure SyncSpectrumSampleRatesFromTags;
    function SelectedSpectrumBinding: TRecorderSpectrumTagBinding;
    function SelectedRuntimeAlgorithm: TRecorderAlgorithm;
    procedure ShowRuntimeAlgorithmEditor(AAlgorithm: TRecorderAlgorithm);
    procedure SetSpectrumEditorVisible(AVisible: Boolean);
    procedure FillAvailableAlgorithmKinds(AItems: TStrings);
    procedure CreateSelectedAlgorithm(AType: TRecorderAlgorithmTypeRegistration);
    procedure ShowAlgorithmDropMenu(X, Y: Integer);
    procedure AlgorithmDropMenuClick(Sender: TObject);
    procedure CreateSelectedMeraTags;
    function FindMeraSignalByTagName(const ATagName: string): TMeraSignalInfo;
    function FindMic140SignalBySourceAddress(const ASourceId, AAddress: string): TMeraSignalInfo;
    function AvailableSignalByGridRow(ARow: Integer): TMeraSignalInfo;
    function SelectedSignalByGridRow(ARow: Integer): TMeraSignalInfo;
    procedure LoadMeraFile(const AFileName: string);
    procedure MarkSignalsFromRegistry;
    procedure DeleteCurrentMeraSource;
    procedure ReloadCurrentMeraSource;
    procedure HardwareAddSourceClick(Sender: TObject);
    procedure HardwareSearchClick(Sender: TObject);
    procedure AddMic140Source(const APresetHost: string = '');
    procedure EditMc032Source(const ASourceId: string = '');
    function SelectedHardwareSourceId: string;
    procedure ShowSelectedHardwareSourceAddress;
    function TryGetOpcUaNetworkEndpoint(const ASourceId: string;
      out AHost: string; out APort: Word): Boolean;
    procedure EditHardwareSource(const ASourceId: string;
      const AModuleTypeHint: string = '');
    procedure EditMeraFileSource(const ASourceId: string);
    procedure EditSqlDataSource;
    procedure ApplyConfiguredSourceChange(const AOldSourceId, ANewSourceId: string;
      ARefreshUi: Boolean = True);
    procedure DeleteMic185Source(const ASourceId: string);
    procedure TagHardwareSourceSetup(Sender: TObject; ATag: TRecorderTag);
    function TagCanZeroBalance(Sender: TObject; ARegistry: TRecorderTagRegistry;
      ATags: TList): Boolean;
    procedure TagZeroBalance(Sender: TObject; ARegistry: TRecorderTagRegistry;
      ATags: TList);

    procedure DeleteMic140Source(const ASourceId: string);
    procedure DeleteSelectedHardwareSources;
    procedure DeleteHardwareSourceNoRefresh(const ASourceId: string;
      ADeleteTags: Boolean);
    procedure HardwareDeleteSourceClick(Sender: TObject);
    procedure HardwareReloadSourceClick(Sender: TObject);
    procedure HardwareResetSourceClick(Sender: TObject);
    procedure HardwareResetAllSourcesClick(Sender: TObject);
    procedure HardwareToggleSourceClick(Sender: TObject);
    procedure HardwareEditSourceClick(Sender: TObject);
    
    // Методы инициализации и обновления интерфейса
    procedure PopulateChannelGrids;
    procedure PopulateHardwareTree;
    procedure PopulateAlgorithmsTree;
    procedure InitializeAlgorithmControls;
    procedure ArrangeAlgorithmControls;
    procedure AlgorithmSettingsResize(Sender: TObject);
    procedure LoadSelectedAlgorithmSettings;
    procedure StoreSelectedAlgorithmSettings;
    procedure UpdateAlgorithmDerivedControls;
    procedure DeleteSelectedAlgorithms;
    function GetSettingsFromControls(const ACurrent: TRecorderSpectrumSettings): TRecorderSpectrumSettings;
    procedure UpdateConfigStr;
    procedure SetGridHeaders;
    procedure SetRecorder(AValue: TRecorder);
    procedure InitializePluginPage;
    procedure RefreshPluginList(Sender: TObject);
    procedure AddPluginClick(Sender: TObject);
    procedure DeletePluginClick(Sender: TObject);
    procedure PluginDblClick(Sender: TObject);
    procedure ConfigureLuaCalcClick(Sender: TObject);
    procedure LoadPluginList;
    procedure SavePluginList;
    procedure SetDeviceImageList(AValue: TCustomImageList);
    procedure SetTagDialogImageList(AValue: TCustomImageList);
    procedure SetDialogButtonImages;
    procedure InitializeHardwareTree;
    
    // Динамическое построение UI (используется при отсутствии lfm-файла формы)
    procedure BuildUi;
    procedure BuildRecorderTab(ATab: TTabSheet);
    procedure BuildHardwareTab(ATab: TTabSheet);
    procedure BuildPlaceholderTab(const ACaption: string);
    
    // Чтение и сохранение настроек
    procedure SyncMeraFilesPathFromUi;
    procedure LoadFromSettings;
    procedure StoreToSettings;
    procedure ApplySpectrumConfiguration;
    procedure RemoveOrphanSpectrumEstimateTags;
    procedure RemoveTagsFromDeletedSources;
    procedure UpdateConditionControls;
    function ReadFloatEdit(AEdit: TEdit; ADefault: Double): Double;
    function ReadSecondsAsMs(AEdit: TEdit; ADefaultMs: Cardinal): Cardinal;
  protected
    procedure WndProc(var TheMessage: TLMessage); override;
  private
    fCoordinatorClient: TRecorderCoordinatorClient;
    fWorkstationUpdating, fWorkstationChanged: Boolean;
    procedure SetCoordinatorClient(AClient: TRecorderCoordinatorClient);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    
    // Свойства доступа к зависимостям
    property Recorder: TRecorder read fRecorder write SetRecorder;
    property PluginRuntime: TRecorderPluginRuntime read fPluginRuntime
      write fPluginRuntime;
    property DeviceImageList: TCustomImageList read fDeviceImageList write SetDeviceImageList;
    property TagDialogImageList: TCustomImageList read fTagDialogImageList
      write SetTagDialogImageList;
    property DataSourcesChanged: Boolean read fDataSourcesChanged;

    { Self-test / debug: same path as dblClick on MIC185 in hardware tree. }
    procedure DebugEditMic185Source(const ASourceId: string);
  end;

{ Отображает модальный диалог настроек }
function ShowRecorderSettingsDialog(AOwner: TComponent;
  ARecorder: TRecorder;
  ADeviceImageList: TCustomImageList = nil;
  ATagDialogImageList: TCustomImageList = nil): Boolean;
function ShowRecorderSettingsDialog(AOwner: TComponent;
  ARecorder: TRecorder;
  ADeviceImageList: TCustomImageList;
  ATagDialogImageList: TCustomImageList;
  out ADataSourcesChanged: Boolean;
  APluginRuntime: TRecorderPluginRuntime = nil;
  ACoordinatorClient: TRecorderCoordinatorClient = nil): Boolean;

{ Opens settings dialog internals and invokes MIC185 edit (no full settings modal). }
function RecorderSettingsDialogDebugEditMic185(AOwner: TComponent;
  ARecorder: TRecorder;
  ADeviceImageList, ATagDialogImageList: TCustomImageList;
  const ASourceId: string): Boolean;

implementation

uses
  StrUtils, ssockets, Process, uRecorderUnitManager, uRecorderDataSources,
  uRecorderCalibrationRange,
  uRecorderTachoAlgorithmFrame, uRecorderPhaseAlgorithmFrame,
  uRecorderCounterAlgorithmFrame, uRecorderArithmeticAlgorithmFrame,
  uSharedAsync, uRecorderSourceAliasDialog,
  uRecorderConfiguredDataSources, uRecorderConfiguredSourceEditor,
  uRecorderMic140DataSource, uRecorderMic140DeviceConfig,
  uRecorderMic140StreamTypes,
  uRecorderMic140LegacyTiming, uRecorderMic140Utils,
  uRecorderMic185DataSource, uRecorderMic185Runtime, uMic185Constants,
  uRecorderRuntimeSourceFactory,
  uRecorderDeviceConfigSignature,
  uRecorderMc032SettingsDialog, uRecorderMc201SlotSettingsDialog,
  uRecorderDeviceSearchDialog, uMc032Device, uMc201ProtocolTypes,
  uRecorderPxiMx248Types, uRecorderPxiMx248WindowsTransport,
  uRecorderPxiMx248ConfiguredEditor, uRecorderPxiMx248DiscoveryWorker,
  uRecorderDriverContractsV2,
  uRecorderDebugLog, uRecorderMachineStorage,
  uRecorderTagTableExchange, uRecorderOpcUaTypes, uModbusCoreTypes,
  uRecorderSqlDbSettingsDialog, uRecorderSqlDataSource
  {$IFDEF MSWINDOWS}, Windows, ShellApi{$ENDIF}, Types;

{$R *.lfm}

const
  CMeraSourcePrefix = 'Mera file: ';
  CShareFolderHelper = '/usr/local/sbin/recorderlnx-share-folder';

function AddMic185PowerCycleHint(const ASourceId, AErrorText: string): string; forward;

type
  { One independent device reset. The worker never touches LCL controls. }
  TRecorderHardwareResetTask = class
  private
    fSourceId: string;
    fTraceId: string;
    fStartDelayMs: Cardinal;
    fErrorText: string;
    fSucceeded: Boolean;
  public
    constructor Create(const ASourceId, ATraceId: string;
      AStartDelayMs: Cardinal);
    procedure Execute;
    property SourceId: string read fSourceId;
    property ErrorText: string read fErrorText;
    property Succeeded: Boolean read fSucceeded;
  end;

  TRecorderHardwareBroadcastSearchThread = class(TThread)
  private
    fFoundHosts: TStringList;
    fTimeoutMs: Cardinal;
    fErrorText: string;
  protected
    procedure Execute; override;
  public
    constructor Create(ATimeoutMs: Cardinal);
    destructor Destroy; override;
    property FoundHosts: TStringList read fFoundHosts;
    property ErrorText: string read fErrorText;
  end;

function AddMic185PowerCycleHint(const ASourceId, AErrorText: string): string;
begin
  Result := AErrorText;
  if RecorderIsHardwareMic185TagSource(ASourceId) and
    (Pos('IoControl timeout', AErrorText) > 0) then
    Result := Result + LineEnding + UTF8Encode(
      'TCP-порт отвечает, но Mebius-задача прибора не отвечает на команды. ' +
      'Нужна перезагрузка питания MIC-183/185.');
end;

constructor TRecorderHardwareResetTask.Create(const ASourceId, ATraceId: string;
  AStartDelayMs: Cardinal);
begin
  inherited Create;
  fSourceId := Trim(ASourceId);
  fTraceId := Trim(ATraceId);
  fStartDelayMs := AStartDelayMs;
end;

procedure TRecorderHardwareResetTask.Execute;
var
  lHost: string;
  lPort: Word;
begin
  fSucceeded := False;
  fErrorText := '';
  RecorderMic185LifecycleLog(fTraceId, fSourceId, 'reset', 'BEGIN', '');
  try
    if fStartDelayMs > 0 then
    begin
      RecorderMic185LifecycleLog(fTraceId, fSourceId, 'reset-stagger',
        'BEGIN', Format('delay_ms=%d', [fStartDelayMs]));
      Sleep(fStartDelayMs);
      RecorderMic185LifecycleLog(fTraceId, fSourceId, 'reset-stagger', 'OK',
        '', fStartDelayMs);
    end;
    RecorderHardwareRequestSourceReset(fSourceId);
    if RecorderIsHardwareMic185TagSource(fSourceId) then
    begin
      { RequestStop marks every endpoint as HoldBusy before source workers
        finish.  A source whose initialization failed has no registered live
        device, so RecorderHardwareRequestSourceReset cannot call Disconnect
        for it and the flag otherwise survives forever.  Reset owns this
        endpoint now: clear both session and hold state even when no live
        device exists. }
      if TryParseRecorderMic185SourceId(fSourceId, lHost, lPort) then
      begin
        RecorderMic185RuntimeDetach(lHost, lPort);
        RecorderMic185LifecycleLog(fTraceId, fSourceId, 'reset-release', 'OK',
          Format('endpoint=%s:%d', [lHost, lPort]));
      end;
    end;
    { Оригинальный ForceResetDevice после Disconnect не открывает отдельную
      cleanup-сессию: следующий Connect и Program выполняет тот же объект.
      Переподключение здесь выполняет штатный источник данных. }
    fSucceeded := True;
  except
    on E: Exception do
      fErrorText := E.ClassName + ': ' + E.Message;
  end;
  if fSucceeded then
    RecorderMic185LifecycleLog(fTraceId, fSourceId, 'reset', 'OK', '')
  else
    RecorderMic185LifecycleLog(fTraceId, fSourceId, 'reset', 'FAIL',
      fErrorText);
end;

constructor TRecorderHardwareBroadcastSearchThread.Create(ATimeoutMs: Cardinal);
begin
  inherited Create(True);
  FreeOnTerminate := False;
  fTimeoutMs := ATimeoutMs;
  fFoundHosts := TStringList.Create;
end;

destructor TRecorderHardwareBroadcastSearchThread.Destroy;
begin
  fFoundHosts.Free;
  inherited Destroy;
end;

procedure TRecorderHardwareBroadcastSearchThread.Execute;
begin
  try
    RecorderDiscoverMeraBroadcast(fFoundHosts, fTimeoutMs);
  except
    on E: Exception do
      fErrorText := E.ClassName + ': ' + E.Message;
  end;
end;

function IsChannelEnabled(AEnabledChannels: TStrings; const AAddress: string): Boolean;
var
  I: Integer;
  lChanNumSrc, lChanNumDest: Integer;
begin
  Result := False;
  if (AEnabledChannels = nil) or (AEnabledChannels.Count = 0) then
    Exit(True);

  if AEnabledChannels.IndexOf(AAddress) >= 0 then
    Exit(True);

  if ParseMic140ChannelNumber(AAddress, lChanNumDest) then
  begin
    for I := 0 to AEnabledChannels.Count - 1 do
    begin
      if ParseMic140ChannelNumber(AEnabledChannels[I], lChanNumSrc) and (lChanNumSrc = lChanNumDest) then
        Exit(True);
    end;
  end;
end;

{ Точка входа для запуска диалога настроек }
function ShowRecorderSettingsDialog(AOwner: TComponent;
  ARecorder: TRecorder;
  ADeviceImageList: TCustomImageList;
  ATagDialogImageList: TCustomImageList): Boolean;
var
  lDataSourcesChanged: Boolean;
begin
  Result := ShowRecorderSettingsDialog(AOwner, ARecorder, ADeviceImageList,
    ATagDialogImageList, lDataSourcesChanged);
end;

function ShowRecorderSettingsDialog(AOwner: TComponent;
  ARecorder: TRecorder;
  ADeviceImageList: TCustomImageList;
  ATagDialogImageList: TCustomImageList;
  out ADataSourcesChanged: Boolean;
  APluginRuntime: TRecorderPluginRuntime;
  ACoordinatorClient: TRecorderCoordinatorClient): Boolean;
var
  lDialog: TRecorderSettingsDialog;
begin
  ADataSourcesChanged := False;
  lDialog := TRecorderSettingsDialog.Create(AOwner);
  try
    lDialog.DeviceImageList := ADeviceImageList;
    lDialog.TagDialogImageList := ATagDialogImageList;
    lDialog.PluginRuntime := APluginRuntime;
    lDialog.SetCoordinatorClient(ACoordinatorClient);
    lDialog.Recorder := ARecorder;
    { Вход в конфигурацию проверяет существующие сессии, но не программирует приборы. }
    RecorderHardwareRefreshLiveSourceWarnings;
    { Создаём первый полный кадр до показа модального окна. Иначе Windows
      успевает показать прозрачный слой формы, пока LCL впервые рисует
      большую страницу настроек. DoubleBuffered убирает промежуточный кадр
      при последующих перестроениях страниц. }
    lDialog.DoubleBuffered := True;
    lDialog.HandleNeeded;
    lDialog.Show;
    lDialog.Update;
    lDialog.Hide;
    Result := lDialog.ShowModal = mrOk;
    ADataSourcesChanged := lDialog.DataSourcesChanged;
  finally
    lDialog.Free;
  end;
end;

function RecorderSettingsDialogDebugEditMic185(AOwner: TComponent;
  ARecorder: TRecorder;
  ADeviceImageList, ATagDialogImageList: TCustomImageList;
  const ASourceId: string): Boolean;
var
  lDialog: TRecorderSettingsDialog;
begin
  lDialog := TRecorderSettingsDialog.Create(AOwner);
  try
    lDialog.DeviceImageList := ADeviceImageList;
    lDialog.TagDialogImageList := ATagDialogImageList;
    lDialog.Recorder := ARecorder;
    lDialog.DebugEditMic185Source(ASourceId);
    Result := True;
  finally
    lDialog.Free;
  end;
end;

{ Вспомогательные функции динамического создания UI контролов }

function AddLabel(AOwner: TComponent; AParent: TWinControl; ALeft, ATop: Integer;
  const ACaption: string): TLabel;
begin
  Result := TLabel.Create(AOwner);
  Result.Parent := AParent;
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Caption := ACaption;
end;

function AddEdit(AOwner: TComponent; AParent: TWinControl; ALeft, ATop,
  AWidth: Integer; const AText: string): TEdit;
begin
  Result := TEdit.Create(AOwner);
  Result.Parent := AParent;
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Width := AWidth;
  Result.Text := AText;
end;

function AddGroup(AOwner: TComponent; AParent: TWinControl; ALeft, ATop,
  AWidth, AHeight: Integer; const ACaption: string): TGroupBox;
begin
  Result := TGroupBox.Create(AOwner);
  Result.Parent := AParent;
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Width := AWidth;
  Result.Height := AHeight;
  Result.Caption := ACaption;
end;

function AddRadio(AOwner: TComponent; AParent: TWinControl; ALeft, ATop: Integer;
  const ACaption: string; AOnChange: TNotifyEvent): TRadioButton;
begin
  Result := TRadioButton.Create(AOwner);
  Result.Parent := AParent;
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Caption := ACaption;
  Result.OnChange := AOnChange;
end;

function AddCheck(AOwner: TComponent; AParent: TWinControl; ALeft, ATop: Integer;
  const ACaption: string): TCheckBox;
begin
  Result := TCheckBox.Create(AOwner);
  Result.Parent := AParent;
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Caption := ACaption;
end;

function AddCombo(AOwner: TComponent; AParent: TWinControl; ALeft, ATop,
  AWidth: Integer): TComboBox;
begin
  Result := TComboBox.Create(AOwner);
  Result.Parent := AParent;
  Result.Left := ALeft;
  Result.Top := ATop;
  Result.Width := AWidth;
  Result.Style := csDropDownList;
end;

{ Назначение картинки кнопкам с глифом }
procedure AssignButtonImage(AButton: TBitBtn; AImages: TCustomImageList;
  AIndex: Integer);
var
  lBitmap: Graphics.TBitmap;
  lNative: Graphics.TBitmap;
  lW, lH: Integer;
begin
  if (AButton = nil) or (AImages = nil) or (AIndex < 0) or
    (AIndex >= AImages.Count) then
    Exit;

  lNative := Graphics.TBitmap.Create;
  lBitmap := Graphics.TBitmap.Create;
  try
    lNative.SetSize(AImages.Width, AImages.Height);
    AImages.GetBitmap(AIndex, lNative);
    
    lW := AButton.ClientWidth;
    if lW <= 0 then lW := AButton.Width;
    lH := AButton.ClientHeight;
    if lH <= 0 then lH := AButton.Height;
    
    // Add margin so it fits beautifully
    if lW > 6 then Dec(lW, 6);
    if lH > 6 then Dec(lH, 6);
    if lW <= 0 then lW := 16;
    if lH <= 0 then lH := 16;

    lBitmap.SetSize(lW, lH);
    lBitmap.Canvas.Brush.Color := clBtnFace;
    lBitmap.Canvas.FillRect(0, 0, lW, lH);
    lBitmap.Canvas.StretchDraw(Types.Rect(0, 0, lW, lH), lNative);
    
    AButton.Caption := '';
    AButton.Glyph.Assign(lBitmap);
    AButton.Layout := blGlyphTop;
    AButton.Margin := 0;
  finally
    lNative.Free;
    lBitmap.Free;
  end;
end;

{ TRecorderSettingsDialog }

const
  CDeviceRootImageIndex = CIconDeviceRoot;
  CDeviceControllerImageIndex = CIconDeviceControllerState;
  CDeviceDisabledImageIndex = CIconDeviceDisabled;
  CDeviceInactiveTagImageIndex = CIconInactiveTag;
  CDeviceVirtualTagImageIndex = CIconVirtualTag;
  CDeviceInactiveTagIconSize = 16;
  CDeviceModuleImageIndex = CIconDeviceModule;
  CDeviceTreeProbeTimeoutMs = 1000;
  CTagGroupFolderImageIndex = CIconFolderOpen;
  CTagGroupDefault = CRecorderDefaultTagGroupPath;
  CTagGroupAuxiliary = 'Вспомогательные каналы';
  CMeraSampleFile = 'D:\works\mera\mera files signals\shocks\signal0005\signal0005.mera';

var
  g_ProtocolTagImageList: TCustomImageList = nil;
  g_ProtocolTagImageIndex: Integer = -1;

function AddProtocolTagIcon(AImages: TCustomImageList): Integer;
var
  lBitmap: Graphics.TBitmap;
begin
  Result := -1;
  if AImages = nil then Exit;
  if (g_ProtocolTagImageList = AImages) and
    (g_ProtocolTagImageIndex >= 0) and
    (g_ProtocolTagImageIndex < AImages.Count) then
    Exit(g_ProtocolTagImageIndex);
  lBitmap := Graphics.TBitmap.Create;
  try
    lBitmap.SetSize(16, 16);
    lBitmap.Transparent := True;
    lBitmap.TransparentColor := clFuchsia;
    lBitmap.Canvas.Brush.Color := clFuchsia;
    lBitmap.Canvas.FillRect(0, 0, 16, 16);
    lBitmap.Canvas.Pen.Color := $00804000;
    lBitmap.Canvas.Brush.Color := $00C06020;
    lBitmap.Canvas.Rectangle(1, 5, 6, 11);
    lBitmap.Canvas.Rectangle(10, 5, 15, 11);
    lBitmap.Canvas.Pen.Color := $00D08000;
    lBitmap.Canvas.MoveTo(5, 8);
    lBitmap.Canvas.LineTo(7, 8);
    lBitmap.Canvas.LineTo(7, 4);
    lBitmap.Canvas.LineTo(9, 12);
    lBitmap.Canvas.LineTo(9, 8);
    lBitmap.Canvas.LineTo(11, 8);
    Result := AImages.AddMasked(lBitmap, clFuchsia);
    g_ProtocolTagImageList := AImages;
    g_ProtocolTagImageIndex := Result;
  finally
    lBitmap.Free;
  end;
end;

procedure TRecorderSettingsDialog.WndProc(var TheMessage: TLMessage);
const
  CWinWmEnterSizeMove = $0231;
  CWinWmExitSizeMove = $0232;
  CWinWmSetRedraw = $000B;
begin
  {$IFDEF MSWINDOWS}
  if TheMessage.msg = CWinWmEnterSizeMove then
  begin
    fWindowDragRedrawDisabled := True;
    LCLIntf.SendMessage(Self.Handle, CWinWmSetRedraw, 0, 0);
  end;
  {$ENDIF}
  if fWindowDragTrace <> nil then
    fWindowDragTrace.HandleMessage(Self, TheMessage);
  inherited WndProc(TheMessage);
  {$IFDEF MSWINDOWS}
  if (TheMessage.msg = CWinWmExitSizeMove) and fWindowDragRedrawDisabled then
  begin
    fWindowDragRedrawDisabled := False;
    LCLIntf.SendMessage(Self.Handle, CWinWmSetRedraw, 1, 0);
    Invalidate;
    Update;
  end;
  {$ENDIF}
end;

constructor TRecorderSettingsDialog.Create(AOwner: TComponent);
var
  lSearchButton: TBitBtn;
begin
  inherited Create(AOwner);
  fWindowDragTrace := TRecorderWindowDragTrace.Create('settings');
  fPluginCatalog := TRecorderPluginCatalog.Create;
  InitializePluginPage;
  fDataSourcesChanged := False;
  fSelectedChannelTags := TList.Create;
  fAvailableChannelSignals := TList.Create;
  fTagTreePendingMoveTags := TList.Create;
  fSpectrumConfigTree := TRecorderSpectrumConfigTree.Create;
  fFrequencyBands := TRecorderFrequencyBandList.Create;

  if (btnChannelEdit = nil) and (pnChannelMoveButtons <> nil) then
  begin
    btnChannelEdit := TBitBtn.Create(Self);
    btnChannelEdit.Parent := pnChannelMoveButtons;
    btnChannelEdit.Left := 6;
    btnChannelEdit.Top := 276;
    btnChannelEdit.Width := 30;
    btnChannelEdit.Height := 30;
    btnChannelEdit.Caption := '...';
    btnChannelEdit.Hint := 'Настроить выбранный канал';
    btnChannelEdit.ShowHint := True;
    btnChannelEdit.OnClick := @btnChannelEditClick;
  end;
  InitializeChannelExchangeButtons;
  InitializeSelectedChannelsPages;
  InitializeSelectedChannelsPopup;

  if FindComponent('btnWorkDirBrowse') is TButton then
    TButton(FindComponent('btnWorkDirBrowse')).OnClick := @WorkDirBrowseClick;
  if FindComponent('btnMeraFilesPathBrowse') is TButton then
    TButton(FindComponent('btnMeraFilesPathBrowse')).OnClick := @MeraFilesPathBrowseClick;
  if btnDeviceAdd <> nil then
    btnDeviceAdd.OnClick := @HardwareAddSourceClick;
  if FindComponent('btnDeviceDelete') is TBitBtn then
    TBitBtn(FindComponent('btnDeviceDelete')).OnClick := @HardwareDeleteSourceClick;
  if FindComponent('btnDeviceSetup') is TBitBtn then
    TBitBtn(FindComponent('btnDeviceSetup')).OnClick := @HardwareEditSourceClick;
  if FindComponent('btnDeviceSearch') is TBitBtn then
  begin
    lSearchButton := TBitBtn(FindComponent('btnDeviceSearch'));
    lSearchButton.OnClick := @HardwareSearchClick;
    if fHardwareSearchPingCheck = nil then
    begin
      fHardwareSearchPingCheck := TCheckBox.Create(Self);
      fHardwareSearchPingCheck.Parent := lSearchButton.Parent;
      fHardwareSearchPingCheck.Left := lSearchButton.Left + lSearchButton.Width + 8;
      fHardwareSearchPingCheck.Top := lSearchButton.Top + 8;
      fHardwareSearchPingCheck.Width := 64;
      fHardwareSearchPingCheck.Height := 22;
      fHardwareSearchPingCheck.Caption := 'Ping';
      fHardwareSearchPingCheck.Hint := 'Enable slow TCP scan for MC-032';
      fHardwareSearchPingCheck.ParentShowHint := False;
      fHardwareSearchPingCheck.ShowHint := True;
      fHardwareSearchPingCheck.Checked := False;
      fHardwareSearchPingCheck.TabOrder := lSearchButton.TabOrder + 1;
    end;
  end;

  if fSelectedChannelsGrid <> nil then
  begin
    fSelectedChannelsGrid.OnDblClick := @fSelectedChannelsGridDblClick;
    fSelectedChannelsGrid.OnDrawCell := @fSelectedChannelsGridDrawCell;
    fSelectedChannelsGrid.OnKeyDown := @fSelectedChannelsGridKeyDown;
    fSelectedChannelsGrid.OnMouseDown := @fSelectedChannelsGridMouseDown;
    fSelectedChannelsGrid.OnMouseMove := @fSelectedChannelsGridMouseMove;
    fSelectedChannelsGrid.OnMouseUp := @fSelectedChannelsGridMouseUp;
    fSelectedChannelsGrid.OnPaint := @GridPaint;
    fSelectedChannelsGrid.PopupMenu := fSelectedChannelsPopup;
    fSelectedChannelsGrid.DragMode := dmManual;
  end;

  if edSelectedChannelsFilter <> nil then
    edSelectedChannelsFilter.OnChange := @SelectedChannelsFilterChanged;
  if btnSelectedChannelsClear <> nil then
    btnSelectedChannelsClear.OnClick := @SelectedChannelsFilterClearClick;
  if cbHideInactiveSelectedChannels <> nil then
    cbHideInactiveSelectedChannels.OnChange := @SelectedChannelsFilterChanged;
  if cbOnlyVirtualSelectedChannels <> nil then
    cbOnlyVirtualSelectedChannels.OnChange := @SelectedChannelsFilterChanged;
  cbFilterChannelUnits.OnChange := @SelectedChannelsFilterChanged;
  cbFilterSourceUnits.OnChange := @SelectedChannelsFilterChanged;
  cmbChannelUnitCategory.OnChange := @SelectedChannelsFilterChanged;
  if btnChannelImport <> nil then
    btnChannelImport.OnClick := @btnChannelImportClick;
  if btnChannelExport <> nil then
    btnChannelExport.OnClick := @btnChannelExportClick;

  if fAvailableChannelsGrid <> nil then
  begin
    fAvailableChannelsGrid.OnMouseMove := @fSelectedChannelsGridMouseMove;
    fAvailableChannelsGrid.OnMouseUp := @fSelectedChannelsGridMouseUp;
    fAvailableChannelsGrid.OnPaint := @GridPaint;
    fAvailableChannelsGrid.DragMode := dmManual;
  end;
  if fAlgorithmsTree <> nil then
  begin
    fAlgorithmsTree.Images := fDeviceImageList;
    fAlgorithmsTree.ImagesWidth := 16;
  end;
  if fAlgorithmsTree <> nil then
  begin
    fAlgorithmsTree.Options := fAlgorithmsTree.Options + [tvoAllowMultiselect];
    fAlgorithmsTree.OnKeyDown := @fAlgorithmsTreeKeyDown;
  end;
  if fAlgorithmWindowCombo <> nil then
    fAlgorithmWindowCombo.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmZeroPadCheck <> nil then
    fAlgorithmZeroPadCheck.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmBandRmsCheck <> nil then
    fAlgorithmBandRmsCheck.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmBandMaxCheck <> nil then
    fAlgorithmBandMaxCheck.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmBandMaxFrequencyCheck <> nil then
    fAlgorithmBandMaxFrequencyCheck.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmWriteEstimatesCheck <> nil then
    fAlgorithmWriteEstimatesCheck.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmParallelChannelsCheck <> nil then
    fAlgorithmParallelChannelsCheck.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmIntegrationGroup <> nil then
    fAlgorithmIntegrationGroup.OnClick := @fAlgorithmFftParamChange;
  if Cfg <> nil then
    Cfg.OnKeyDown := @fCfgKeyDown;
  if fAlgorithmFftSizeEdit <> nil then
    fAlgorithmFftSizeEdit.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmSampleRateEdit <> nil then
    fAlgorithmSampleRateEdit.OnChange := @fAlgorithmFftParamChange;
  if fAlgorithmOverlapCombo <> nil then
    fAlgorithmOverlapCombo.OnChange := @fAlgorithmOverlapComboChange;
  if fAlgorithmAhCorrectionCheck <> nil then
    fAlgorithmAhCorrectionCheck.OnChange := @fAlgorithmAhCorrectionCheckChange;

  if FindComponent('pnAlgorithmSettings') is TPanel then
    TPanel(FindComponent('pnAlgorithmSettings')).OnResize :=
      @AlgorithmSettingsResize;
  if FindComponent('pnAlgorithmTop') is TPanel then
    TPanel(FindComponent('pnAlgorithmTop')).OnResize :=
      @AlgorithmSettingsResize;

  SetGridHeaders;
  InitializeAlgorithmControls;
  ArrangeAlgorithmControls;
  InitializeHardwareTree;
  UpdateConditionControls;
  { Recorder tab geometry belongs to the designer resource, including the
    common input column. Do not reposition fields by measured label widths. }
end;

procedure TRecorderSettingsDialog.InitializeChannelExchangeButtons;
begin
  if pnCreateVirtualTag = nil then
    Exit;

  if btnChannelImport = nil then
  begin
    btnChannelImport := TButton.Create(Self);
    btnChannelImport.Name := 'btnChannelImport';
    btnChannelImport.Parent := pnCreateVirtualTag;
    btnChannelImport.Left := 44;
    btnChannelImport.Top := 2;
    btnChannelImport.Width := 78;
    btnChannelImport.Height := 30;
    btnChannelImport.Caption := 'Импорт...';
    btnChannelImport.Hint := 'Импорт списка тегов из таблицы LibreOffice/OpenOffice';
    btnChannelImport.ShowHint := True;
    btnChannelImport.TabOrder := pnCreateVirtualTag.ControlCount;
  end;

  if btnChannelExport = nil then
  begin
    btnChannelExport := TButton.Create(Self);
    btnChannelExport.Name := 'btnChannelExport';
    btnChannelExport.Parent := pnCreateVirtualTag;
    btnChannelExport.Left := 128;
    btnChannelExport.Top := 2;
    btnChannelExport.Width := 78;
    btnChannelExport.Height := 30;
    btnChannelExport.Caption := 'Экспорт...';
    btnChannelExport.Hint := 'Экспорт списка тегов в таблицу LibreOffice/OpenOffice';
    btnChannelExport.ShowHint := True;
    btnChannelExport.TabOrder := pnCreateVirtualTag.ControlCount;
  end;

  btnChannelImport.OnClick := @btnChannelImportClick;
  btnChannelExport.OnClick := @btnChannelExportClick;
end;

function TRecorderSettingsDialog.DefaultTagGroupPath: string;
begin
  Result := CTagGroupDefault;
end;

function TRecorderSettingsDialog.NormalizeTagGroupPath(const APath: string): string;
var
  I: Integer;
  lParts: TStringList;
  lText: string;
begin
  Result := '';
  lText := StringReplace(Trim(APath), '/', '\', [rfReplaceAll]);
  if lText = '' then
    Exit;

  lParts := TStringList.Create;
  try
    ExtractStrings(['\'], [], PChar(lText), lParts);
    for I := 0 to lParts.Count - 1 do
      if Trim(lParts[I]) <> '' then
      begin
        if Result <> '' then
          Result := Result + '\';
        Result := Result + Trim(lParts[I]);
      end;
  finally
    lParts.Free;
  end;
end;

function TRecorderSettingsDialog.EffectiveTagGroupPath(ATag: TRecorderTag): string;
begin
  Result := '';
  if ATag <> nil then
    Result := NormalizeTagGroupPath(ATag.GroupPath);
  if Result = '' then
    Result := DefaultTagGroupPath;
end;

function TRecorderSettingsDialog.TagGroupNodePath(ANode: TTreeNode): string;
begin
  Result := '';
  while ANode <> nil do
  begin
    if ANode.Data = nil then
    begin
      if Result = '' then
        Result := ANode.Text
      else
        Result := ANode.Text + '\' + Result;
    end;
    ANode := ANode.Parent;
  end;
  Result := NormalizeTagGroupPath(Result);
end;

function TRecorderSettingsDialog.TagTreeHasGroupPath(const APath: string): Boolean;
var
  lNode: TTreeNode;
  lPath: string;
begin
  Result := False;
  lPath := NormalizeTagGroupPath(APath);
  if (fSelectedChannelsTree = nil) or (lPath = '') then
    Exit;
  lNode := fSelectedChannelsTree.Items.GetFirstNode;
  while lNode <> nil do
  begin
    if (lNode.Data = nil) and SameText(TagGroupNodePath(lNode), lPath) then
      Exit(True);
    lNode := lNode.GetNext;
  end;
end;

function TRecorderSettingsDialog.TagTreeHasNodeName(const AName: string;
  AExceptNode: TTreeNode): Boolean;
var
  lNode: TTreeNode;
  lName: string;
begin
  Result := False;
  lName := Trim(AName);
  if (fSelectedChannelsTree = nil) or (lName = '') then
    Exit;
  lNode := fSelectedChannelsTree.Items.GetFirstNode;
  while lNode <> nil do
  begin
    if (lNode.Data = nil) and (lNode <> AExceptNode) and
      SameText(Trim(lNode.Text), lName) then
      Exit(True);
    lNode := lNode.GetNext;
  end;
end;

function TRecorderSettingsDialog.EnsureTagGroupNode(const APath: string): TTreeNode;
var
  I: Integer;
  lPart: string;
  lParts: TStringList;
  lParent: TTreeNode;
  lNode: TTreeNode;
  lPath: string;

  function FindChildByText(AParent: TTreeNode; const AText: string): TTreeNode;
  var
    lChild: TTreeNode;
  begin
    Result := nil;
    if AParent = nil then
      lChild := fSelectedChannelsTree.Items.GetFirstNode
    else
      lChild := AParent.GetFirstChild;
    while lChild <> nil do
    begin
      if (lChild.Data = nil) and SameText(lChild.Text, AText) then
        Exit(lChild);
      lChild := lChild.GetNextSibling;
    end;
  end;
begin
  Result := nil;
  if fSelectedChannelsTree = nil then
    Exit;

  lPath := NormalizeTagGroupPath(APath);
  if lPath = '' then
    lPath := DefaultTagGroupPath;

  lParts := TStringList.Create;
  try
    ExtractStrings(['\'], [], PChar(lPath), lParts);
    lParent := nil;
    for I := 0 to lParts.Count - 1 do
    begin
      lPart := Trim(lParts[I]);
      if lPart = '' then
        Continue;
      lNode := FindChildByText(lParent, lPart);
      if lNode = nil then
      begin
        if lParent = nil then
          lNode := fSelectedChannelsTree.Items.Add(nil, lPart)
        else
          lNode := fSelectedChannelsTree.Items.AddChild(lParent, lPart);
        lNode.Data := nil;
        lNode.ImageIndex := CTagGroupFolderImageIndex;
        lNode.SelectedIndex := CTagGroupFolderImageIndex;
      end;
      lParent := lNode;
      Result := lNode;
    end;
  finally
    lParts.Free;
  end;
end;

function TRecorderSettingsDialog.SelectedTagTreeGroupNode: TTreeNode;
begin
  Result := nil;
  if fSelectedChannelsTree <> nil then
    Result := fSelectedChannelsTree.Selected;
  if (Result <> nil) and (Result.Data <> nil) then
    Result := Result.Parent;
  if Result = nil then
    Result := EnsureTagGroupNode(DefaultTagGroupPath);
end;

function TRecorderSettingsDialog.TagTreeNodeHasTagChild(ANode: TTreeNode): Boolean;
begin
  Result := (ANode <> nil) and ANode.HasChildren;
end;

procedure TRecorderSettingsDialog.InitializeSelectedChannelsPopup;
var
  lItem: TMenuItem;
begin
  if fSelectedChannelsPopup <> nil then
    Exit;

  fSelectedChannelsPopup := TPopupMenu.Create(Self);
  lItem := TMenuItem.Create(fSelectedChannelsPopup);
  lItem.Caption := 'Редактировать';
  lItem.OnClick := @SelectedChannelsPopupEditClick;
  fSelectedChannelsPopup.Items.Add(lItem);
end;

procedure TRecorderSettingsDialog.InitializeSelectedChannelsPages;
var
  lGroup: TGroupBox;
  lTableTab: TTabSheet;
  lTreeTab: TTabSheet;
  lPopup: TPopupMenu;
  lItem: TMenuItem;
begin
  if (fSelectedChannelsGrid = nil) or (fSelectedChannelsPages <> nil) then
    Exit;
  if not (FindComponent('gbSelectedChannels') is TGroupBox) then
    Exit;

  lGroup := TGroupBox(FindComponent('gbSelectedChannels'));
  fSelectedChannelsPages := TPageControl.Create(Self);
  fSelectedChannelsPages.Name := 'pcSelectedChannels';
  fSelectedChannelsPages.Parent := lGroup;
  fSelectedChannelsPages.Align := alClient;
  fSelectedChannelsPages.TabOrder := fSelectedChannelsGrid.TabOrder;

  lTableTab := TTabSheet.Create(Self);
  lTableTab.PageControl := fSelectedChannelsPages;
  lTableTab.Caption := 'Таблица';

  lTreeTab := TTabSheet.Create(Self);
  lTreeTab.PageControl := fSelectedChannelsPages;
  lTreeTab.Caption := 'Дерево';

  fSelectedChannelsGrid.Parent := lTableTab;
  fSelectedChannelsGrid.Align := alClient;
  fSelectedChannelsGrid.Options := fSelectedChannelsGrid.Options + [goRangeSelect];

  fSelectedChannelsTree := TTreeView.Create(Self);
  fSelectedChannelsTree.Name := 'tvSelectedChannelGroups';
  fSelectedChannelsTree.Parent := lTreeTab;
  fSelectedChannelsTree.Align := alClient;
  fSelectedChannelsTree.ReadOnly := True;
  fSelectedChannelsTree.Images := fDeviceImageList;
  fSelectedChannelsTree.ImagesWidth := 16;
  fSelectedChannelsTree.Options := fSelectedChannelsTree.Options +
    [tvoShowButtons, tvoShowLines, tvoShowRoot, tvoAllowMultiselect];
  fSelectedChannelsTree.MultiSelect := True;
  fSelectedChannelsTree.MultiSelectStyle := [msControlSelect, msShiftSelect,
    msVisibleOnly];
  fSelectedChannelsTree.DragMode := dmAutomatic;
  fSelectedChannelsTree.OnDragOver := @TagTreeDragOver;
  fSelectedChannelsTree.OnDragDrop := @TagTreeDragDrop;
  fSelectedChannelsTree.OnDblClick := @TagTreeDblClick;
  fSelectedChannelsTree.OnMouseDown := @TagTreeMouseDown;
  fSelectedChannelsTree.OnKeyDown := @TagTreeKeyDown;

  lPopup := TPopupMenu.Create(Self);
  lItem := TMenuItem.Create(lPopup);
  lItem.Caption := 'Перенести';
  lItem.OnClick := @TagTreeBeginMoveClick;
  lPopup.Items.Add(lItem);
  lItem := TMenuItem.Create(lPopup);
  lItem.Caption := 'Перенести сюда';
  lItem.OnClick := @TagTreeMoveHereClick;
  lPopup.Items.Add(lItem);
  lItem := TMenuItem.Create(lPopup);
  lItem.Caption := 'Отменить перенос';
  lItem.OnClick := @TagTreeCancelMoveClick;
  lPopup.Items.Add(lItem);
  lItem := TMenuItem.Create(lPopup);
  lItem.Caption := '-';
  lPopup.Items.Add(lItem);
  lItem := TMenuItem.Create(lPopup);
  lItem.Caption := 'Добавить узел';
  lItem.OnClick := @TagTreeAddRootClick;
  lPopup.Items.Add(lItem);
  lItem := TMenuItem.Create(lPopup);
  lItem.Caption := 'Добавить подузел';
  lItem.OnClick := @TagTreeAddChildClick;
  lPopup.Items.Add(lItem);
  lItem := TMenuItem.Create(lPopup);
  lItem.Caption := 'Переименовать';
  lItem.OnClick := @TagTreeRenameClick;
  lPopup.Items.Add(lItem);
  lItem := TMenuItem.Create(lPopup);
  lItem.Caption := 'Удалить пустой узел';
  lItem.OnClick := @TagTreeDeleteClick;
  lPopup.Items.Add(lItem);
  fSelectedChannelsTree.PopupMenu := lPopup;

  fSelectedChannelsPages.ActivePage := lTableTab;
end;

procedure TRecorderSettingsDialog.PopulateSelectedChannelsTree;
var
  I: Integer;
  lTag: TRecorderTag;
  lFilterText: string;
  lPath: string;
  lParent: TTreeNode;
  lNode: TTreeNode;

  function TagPassesTreeFilter(ATag: TRecorderTag): Boolean;
  var
    lSearchText: string;
  begin
    Result := (ATag <> nil) and ChannelPassesUnitFilter(ATag);
    if not Result then
      Exit;
    if (cbHideInactiveSelectedChannels <> nil) and
      cbHideInactiveSelectedChannels.Checked and TagLinkedToInactiveHardware(ATag) then
      Exit(False);
    if (cbOnlyVirtualSelectedChannels <> nil) and
      cbOnlyVirtualSelectedChannels.Checked and
      (not TagIsVirtual(ATag)) then
      Exit(False);
    if lFilterText = '' then
      Exit(True);
    lSearchText := LowerCase(ATag.Name + ' ' + ATag.Address + ' ' +
      ATag.ModuleType + ' ' + ATag.SourceId + ' ' + ATag.Description + ' ' +
      EffectiveTagGroupPath(ATag));
    Result := Pos(lFilterText, lSearchText) > 0;
  end;
begin
  if (fSelectedChannelsTree = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then
    Exit;

  lFilterText := '';
  if edSelectedChannelsFilter <> nil then
  begin
    lFilterText := Trim(LowerCase(edSelectedChannelsFilter.Text));
    if SameText(lFilterText, 'filter') then
      lFilterText := '';
  end;
  if fTagTreeMoveTargetsOnly then
    lFilterText := '';

  fSelectedChannelsTree.Items.BeginUpdate;
  try
    fSelectedChannelsTree.Items.Clear;
    if (lFilterText = '') or fTagTreeMoveTargetsOnly then
    begin
      EnsureTagGroupNode(DefaultTagGroupPath);
      EnsureTagGroupNode(CTagGroupAuxiliary);
      for I := 0 to fRecorder.TagRegistry.TagGroupPaths.Count - 1 do
        EnsureTagGroupNode(fRecorder.TagRegistry.TagGroupPaths[I]);
    end;
    for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
    begin
      lTag := fRecorder.TagRegistry.Tags[I];
      if (not fTagTreeMoveTargetsOnly) and (not TagPassesTreeFilter(lTag)) then
        Continue;
      lPath := EffectiveTagGroupPath(lTag);
      lParent := EnsureTagGroupNode(lPath);
      if fTagTreeMoveTargetsOnly then
        Continue;
      if lParent <> nil then
      begin
        lNode := fSelectedChannelsTree.Items.AddChild(lParent, lTag.Name);
        lNode.Data := lTag;
        if TagIsVirtual(lTag) then
        begin
          lNode.ImageIndex := CDeviceVirtualTagImageIndex;
          lNode.SelectedIndex := CDeviceVirtualTagImageIndex;
        end
        else if TagLinkedToInactiveHardware(lTag) then
        begin
          lNode.ImageIndex := CDeviceInactiveTagImageIndex;
          lNode.SelectedIndex := CDeviceInactiveTagImageIndex;
        end
        else if SameText(lTag.ModuleType, CRecorderOpcUaModuleType) and
          (fProtocolTagImageIndex >= 0) then
        begin
          lNode.ImageIndex := fProtocolTagImageIndex;
          lNode.SelectedIndex := fProtocolTagImageIndex;
        end;
      end;
    end;
    for I := 0 to fSelectedChannelsTree.Items.Count - 1 do
    begin
      if fSelectedChannelsTree.Items[I].Data = nil then
      begin
        fSelectedChannelsTree.Items[I].ImageIndex := CTagGroupFolderImageIndex;
        fSelectedChannelsTree.Items[I].SelectedIndex := CTagGroupFolderImageIndex;
      end;
    end;
    fSelectedChannelsTree.FullExpand;
  finally
    fSelectedChannelsTree.Items.EndUpdate;
  end;
end;

procedure TRecorderSettingsDialog.TagTreeDragOver(Sender, Source: TObject; X,
  Y: Integer; State: TDragState; var Accept: Boolean);
var
  I: Integer;
  lTarget: TTreeNode;
begin
  Accept := False;
  if fSelectedChannelsTree = nil then
    Exit;
  lTarget := fSelectedChannelsTree.GetNodeAt(X, Y);
  if (lTarget <> nil) and (lTarget.Data <> nil) then
    lTarget := lTarget.Parent;
  if lTarget = nil then
    Exit;

  if Source = fSelectedChannelsGrid then
    Accept := True;
  if (Source = fSelectedChannelsTree) and (not fTagTreeMoveTargetsOnly) then
  begin
    if fSelectedChannelsTree.SelectionCount > 0 then
    begin
      for I := 0 to fSelectedChannelsTree.SelectionCount - 1 do
        if (fSelectedChannelsTree.Selections[I] <> nil) and
          (fSelectedChannelsTree.Selections[I].Data <> nil) then
        begin
          Accept := True;
          Exit;
        end;
    end
    else
      Accept := (fSelectedChannelsTree.Selected <> nil) and
        (fSelectedChannelsTree.Selected.Data <> nil);
  end;
end;

procedure TRecorderSettingsDialog.TagTreeDragDrop(Sender, Source: TObject; X,
  Y: Integer);
var
  lTarget: TTreeNode;
begin
  if Source = fSelectedChannelsGrid then
  begin
    lTarget := fSelectedChannelsTree.GetNodeAt(X, Y);
    if (lTarget <> nil) and (lTarget.Data <> nil) then
      lTarget := lTarget.Parent;
    MoveSelectedChannelTagsToTreeGroup(lTarget);
  end;
  if Source = fSelectedChannelsTree then
  begin
    lTarget := fSelectedChannelsTree.GetNodeAt(X, Y);
    if (lTarget <> nil) and (lTarget.Data <> nil) then
      lTarget := lTarget.Parent;
    MoveSelectedTreeTagsToTreeGroup(lTarget);
  end;
end;

procedure TRecorderSettingsDialog.MoveSelectedChannelTagsToTreeGroup(
  ATarget: TTreeNode);
var
  I: Integer;
  lRow: Integer;
  lPath: string;
  lStoredPath: string;
  lTag: TRecorderTag;
begin
  if (fSelectedChannelsTree = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then
    Exit;
  if ATarget = nil then
    Exit;

  lPath := TagGroupNodePath(ATarget);
  if lPath = '' then
    Exit;
  if SameText(lPath, DefaultTagGroupPath) then
    lStoredPath := ''
  else
    lStoredPath := lPath;
  if lStoredPath <> '' then
    fRecorder.TagRegistry.TagGroupPaths.Add(lStoredPath);

  for I := fSelectedChannelsGrid.Selection.Top to fSelectedChannelsGrid.Selection.Bottom do
  begin
    lRow := I - 1;
    if (lRow >= 0) and (lRow < fSelectedChannelTags.Count) then
    begin
      lTag := TRecorderTag(fSelectedChannelTags[lRow]);
      lTag.GroupPath := lStoredPath;
    end;
  end;
  fDataSourcesChanged := True;
  PopulateChannelGrids;
  if fSelectedChannelsPages <> nil then
    fSelectedChannelsPages.ActivePageIndex := 1;
end;

procedure TRecorderSettingsDialog.MoveSelectedTreeTagsToTreeGroup(
  ATarget: TTreeNode);
var
  I: Integer;
  lPath: string;
  lStoredPath: string;
  lTag: TRecorderTag;

  procedure MoveTagNode(ANode: TTreeNode);
  begin
    if (ANode = nil) or (ANode.Data = nil) then
      Exit;
    lTag := TRecorderTag(ANode.Data);
    lTag.GroupPath := lStoredPath;
  end;

begin
  if (fSelectedChannelsTree = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) or (ATarget = nil) then
    Exit;

  lPath := TagGroupNodePath(ATarget);
  if lPath = '' then
    Exit;
  if SameText(lPath, DefaultTagGroupPath) then
    lStoredPath := ''
  else
    lStoredPath := lPath;
  if lStoredPath <> '' then
    fRecorder.TagRegistry.TagGroupPaths.Add(lStoredPath);

  if fSelectedChannelsTree.SelectionCount > 0 then
  begin
    for I := 0 to fSelectedChannelsTree.SelectionCount - 1 do
      MoveTagNode(fSelectedChannelsTree.Selections[I]);
  end
  else
    MoveTagNode(fSelectedChannelsTree.Selected);

  fDataSourcesChanged := True;
  PopulateChannelGrids;
  if fSelectedChannelsPages <> nil then
    fSelectedChannelsPages.ActivePageIndex := 1;
end;

procedure TRecorderSettingsDialog.TagTreeDblClick(Sender: TObject);
var
  lNode: TTreeNode;
begin
  lNode := nil;
  if fSelectedChannelsTree <> nil then
    lNode := fSelectedChannelsTree.Selected;
  if (lNode <> nil) and (lNode.Data <> nil) then
    OpenChannelTagSettings(TRecorderTag(lNode.Data))
  else
    TagTreeRenameClick(Sender);
end;

procedure TRecorderSettingsDialog.TagTreeMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  lNode: TTreeNode;
begin
  if (Button <> mbRight) or (fSelectedChannelsTree = nil) then
    Exit;
  lNode := fSelectedChannelsTree.GetNodeAt(X, Y);
  if lNode = nil then
    Exit;
  if not lNode.Selected then
    fSelectedChannelsTree.Selected := lNode;
end;

procedure TRecorderSettingsDialog.TagTreeKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and fTagTreeMoveTargetsOnly and (Shift = []) then
  begin
    TagTreeMoveHereClick(Sender);
    Key := 0;
  end
  else if (Key = VK_ESCAPE) and fTagTreeMoveTargetsOnly and (Shift = []) then
  begin
    TagTreeCancelMoveClick(Sender);
    Key := 0;
  end;
end;

procedure TRecorderSettingsDialog.TagTreeBeginMoveClick(Sender: TObject);
var
  I: Integer;
  lNode: TTreeNode;

  procedure AddTagNode(ANode: TTreeNode);
  begin
    if (ANode = nil) or (ANode.Data = nil) then
      Exit;
    if fTagTreePendingMoveTags.IndexOf(ANode.Data) < 0 then
      fTagTreePendingMoveTags.Add(ANode.Data);
  end;

begin
  if (fSelectedChannelsTree = nil) or (fTagTreePendingMoveTags = nil) then
    Exit;
  fTagTreePendingMoveTags.Clear;
  if fSelectedChannelsTree.SelectionCount > 0 then
  begin
    for I := 0 to fSelectedChannelsTree.SelectionCount - 1 do
      AddTagNode(fSelectedChannelsTree.Selections[I]);
  end
  else
  begin
    lNode := fSelectedChannelsTree.Selected;
    AddTagNode(lNode);
  end;

  if fTagTreePendingMoveTags.Count = 0 then
  begin
    MessageDlg('Перенос тегов', 'Выделите один или несколько тегов для переноса.',
      mtInformation, [mbOK], 0);
    Exit;
  end;

  fTagTreeMoveTargetsOnly := True;
  PopulateSelectedChannelsTree;
  if fSelectedChannelsPages <> nil then
    fSelectedChannelsPages.ActivePageIndex := 1;
end;

procedure TRecorderSettingsDialog.TagTreeMoveHereClick(Sender: TObject);
var
  I: Integer;
  lPath: string;
  lStoredPath: string;
  lTarget: TTreeNode;
  lTag: TRecorderTag;
begin
  if (fSelectedChannelsTree = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) or (fTagTreePendingMoveTags = nil) then
    Exit;
  if fTagTreePendingMoveTags.Count = 0 then
    Exit;

  lTarget := SelectedTagTreeGroupNode;
  if lTarget = nil then
    Exit;
  lPath := TagGroupNodePath(lTarget);
  if lPath = '' then
    Exit;
  if SameText(lPath, DefaultTagGroupPath) then
    lStoredPath := ''
  else
    lStoredPath := lPath;
  if lStoredPath <> '' then
    fRecorder.TagRegistry.TagGroupPaths.Add(lStoredPath);

  for I := 0 to fTagTreePendingMoveTags.Count - 1 do
  begin
    lTag := TRecorderTag(fTagTreePendingMoveTags[I]);
    if lTag <> nil then
      lTag.GroupPath := lStoredPath;
  end;
  fTagTreePendingMoveTags.Clear;
  fTagTreeMoveTargetsOnly := False;
  fDataSourcesChanged := True;
  PopulateChannelGrids;
  if fSelectedChannelsPages <> nil then
    fSelectedChannelsPages.ActivePageIndex := 1;
end;

procedure TRecorderSettingsDialog.TagTreeCancelMoveClick(Sender: TObject);
begin
  if fTagTreePendingMoveTags <> nil then
    fTagTreePendingMoveTags.Clear;
  fTagTreeMoveTargetsOnly := False;
  PopulateSelectedChannelsTree;
end;

procedure TRecorderSettingsDialog.TagTreeAddRootClick(Sender: TObject);
var
  lName: string;
  lNode: TTreeNode;
begin
  if fSelectedChannelsTree = nil then
    Exit;
  lName := '';
  if not InputQuery('Группа тегов', 'Имя нового узла:', lName) then
    Exit;
  lName := Trim(lName);
  if (lName = '') or (Pos('\', lName) > 0) or (Pos('/', lName) > 0) then
  begin
    MessageDlg('Имя узла не должно быть пустым и не должно содержать "\" или "/".',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  if TagTreeHasNodeName(lName) then
  begin
    MessageDlg('Узел с таким именем уже существует.', mtWarning, [mbOK], 0);
    Exit;
  end;
  lNode := fSelectedChannelsTree.Items.Add(nil, lName);
  lNode.ImageIndex := CTagGroupFolderImageIndex;
  lNode.SelectedIndex := CTagGroupFolderImageIndex;
  if (fRecorder <> nil) and (fRecorder.TagRegistry <> nil) then
    fRecorder.TagRegistry.TagGroupPaths.Add(TagGroupNodePath(lNode));
  fSelectedChannelsTree.Selected := lNode;
  fDataSourcesChanged := True;
end;

procedure TRecorderSettingsDialog.TagTreeAddChildClick(Sender: TObject);
var
  lName: string;
  lParent: TTreeNode;
  lNode: TTreeNode;
begin
  if fSelectedChannelsTree = nil then
    Exit;
  lParent := SelectedTagTreeGroupNode;
  if lParent = nil then
    Exit;
  lName := '';
  if not InputQuery('Группа тегов', 'Имя нового подузла:', lName) then
    Exit;
  lName := Trim(lName);
  if (lName = '') or (Pos('\', lName) > 0) or (Pos('/', lName) > 0) then
  begin
    MessageDlg('Имя узла не должно быть пустым и не должно содержать "\" или "/".',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  if TagTreeHasNodeName(lName) then
  begin
    MessageDlg('Узел с таким именем уже существует.', mtWarning, [mbOK], 0);
    Exit;
  end;
  lNode := fSelectedChannelsTree.Items.AddChild(lParent, lName);
  lNode.ImageIndex := CTagGroupFolderImageIndex;
  lNode.SelectedIndex := CTagGroupFolderImageIndex;
  lParent.Expand(False);
  if (fRecorder <> nil) and (fRecorder.TagRegistry <> nil) then
    fRecorder.TagRegistry.TagGroupPaths.Add(TagGroupNodePath(lNode));
  fSelectedChannelsTree.Selected := lNode;
  fDataSourcesChanged := True;
end;

procedure TRecorderSettingsDialog.TagTreeRenameClick(Sender: TObject);
var
  I: Integer;
  lNode: TTreeNode;
  lOldPath: string;
  lNewName: string;
  lNewPath: string;
  lTag: TRecorderTag;

  procedure RenameStoredGroupPath(const AOldPath, ANewPath: string);
  var
    J: Integer;
    lPath: string;
  begin
    if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
      Exit;
    for J := fRecorder.TagRegistry.TagGroupPaths.Count - 1 downto 0 do
    begin
      lPath := fRecorder.TagRegistry.TagGroupPaths[J];
      if SameText(lPath, AOldPath) then
        fRecorder.TagRegistry.TagGroupPaths[J] := ANewPath
      else if SameText(Copy(lPath, 1, Length(AOldPath) + 1), AOldPath + '\') then
        fRecorder.TagRegistry.TagGroupPaths[J] := ANewPath + Copy(lPath, Length(AOldPath) + 1, MaxInt);
    end;
  end;
begin
  if (fSelectedChannelsTree = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then
    Exit;
  lNode := SelectedTagTreeGroupNode;
  if lNode = nil then
    Exit;
  lOldPath := TagGroupNodePath(lNode);
  lNewName := lNode.Text;
  if not InputQuery('Группа тегов', 'Новое имя узла:', lNewName) then
    Exit;
  lNewName := Trim(lNewName);
  if (lNewName = '') or (Pos('\', lNewName) > 0) or (Pos('/', lNewName) > 0) then
  begin
    MessageDlg('Имя узла не должно быть пустым и не должно содержать "\" или "/".',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  if TagTreeHasNodeName(lNewName, lNode) then
  begin
    MessageDlg('Узел с таким именем уже существует.', mtWarning, [mbOK], 0);
    Exit;
  end;

  lNode.Text := lNewName;
  lNewPath := TagGroupNodePath(lNode);
  RenameStoredGroupPath(lOldPath, lNewPath);
  for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
  begin
    lTag := fRecorder.TagRegistry.Tags[I];
    if SameText(EffectiveTagGroupPath(lTag), lOldPath) then
    begin
      if SameText(lNewPath, DefaultTagGroupPath) then
        lTag.GroupPath := ''
      else
        lTag.GroupPath := lNewPath;
    end
    else if SameText(Copy(EffectiveTagGroupPath(lTag), 1, Length(lOldPath) + 1),
      lOldPath + '\') then
      lTag.GroupPath := lNewPath + Copy(EffectiveTagGroupPath(lTag),
        Length(lOldPath) + 1, MaxInt);
  end;
  fDataSourcesChanged := True;
  PopulateChannelGrids;
  if fSelectedChannelsPages <> nil then
    fSelectedChannelsPages.ActivePageIndex := 1;
end;

procedure TRecorderSettingsDialog.TagTreeDeleteClick(Sender: TObject);
var
  lNode: TTreeNode;
  lPath: string;
  lIndex: Integer;
begin
  if (fSelectedChannelsTree = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then
    Exit;
  lNode := SelectedTagTreeGroupNode;
  if lNode = nil then
    Exit;
  lPath := TagGroupNodePath(lNode);
  if SameText(lPath, DefaultTagGroupPath) or SameText(lPath, CTagGroupAuxiliary) then
  begin
    MessageDlg('Базовые узлы удалить нельзя.', mtWarning, [mbOK], 0);
    Exit;
  end;
  if TagTreeNodeHasTagChild(lNode) then
  begin
    MessageDlg('Узел можно удалить только когда в нем нет тегов и подузлов с тегами.',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  lIndex := fRecorder.TagRegistry.TagGroupPaths.IndexOf(lPath);
  if lIndex >= 0 then
    fRecorder.TagRegistry.TagGroupPaths.Delete(lIndex);
  lNode.Delete;
  fDataSourcesChanged := True;
end;

destructor TRecorderSettingsDialog.Destroy;
begin
  FreeAndNil(fRuntimeAlgorithmEditor);
  FreeAndNil(fWindowDragTrace);
  fPluginCatalog.Free;
  fVirtualTagIcon.Free;
  fInactiveTagIcon.Free;
  fProtocolTagIcon.Free;
  if fHardwareTree <> nil then
    RecorderHardwareTreeClearNodes(fHardwareTree);
  fFrequencyBands.Free;
  fSpectrumConfigTree.Free;
  fTagTreePendingMoveTags.Free;
  fSelectedChannelTags.Free;
  fAvailableChannelSignals.Free;
  FreeAndNil(fSourceProbe);
  inherited Destroy;
end;

procedure TRecorderSettingsDialog.SetRecorder(AValue: TRecorder);
begin
  FreeAndNil(fSourceProbe);
  fRecorder := AValue;
  if fAlgorithmKindCombo <> nil then
  begin
    FillAvailableAlgorithmKinds(fAlgorithmKindCombo.Items);
    if fAlgorithmKindCombo.Items.Count > 0 then
      fAlgorithmKindCombo.ItemIndex := 0;
  end;
  if fRecorder <> nil then
  begin
    fSourceProbe := TRecorderSettingsSourceProbe.Create(fRecorder.TagRegistry);
    fSourceProbe.RestoreFromRegistry;
    fSpectrumConfigTree.Assign(fRecorder.TagRegistry.SpectrumConfigs);
    PopulateAlgorithmsTree;
    LoadFromSettings;
    LoadPluginList;
  end;
  PopulateHardwareTree;
  PopulateChannelGrids;
  if fSelectedChannelsGrid <> nil then
    fSelectedChannelsGrid.Invalidate;
end;

procedure TRecorderSettingsDialog.SetDeviceImageList(AValue: TCustomImageList);
begin
  fDeviceImageList := AValue;
  FreeAndNil(fVirtualTagIcon);
  FreeAndNil(fInactiveTagIcon);
  FreeAndNil(fProtocolTagIcon);
  fProtocolTagImageIndex := -1;
  if fDeviceImageList <> nil then
  begin
    if CDeviceVirtualTagImageIndex < fDeviceImageList.Count then
    begin
      fVirtualTagIcon := Graphics.TBitmap.Create;
      fDeviceImageList.GetBitmap(CDeviceVirtualTagImageIndex, fVirtualTagIcon);
    end;
    if CDeviceInactiveTagImageIndex < fDeviceImageList.Count then
    begin
      fInactiveTagIcon := Graphics.TBitmap.Create;
      fDeviceImageList.GetBitmap(CDeviceInactiveTagImageIndex, fInactiveTagIcon);
    end;
    fProtocolTagImageIndex := AddProtocolTagIcon(fDeviceImageList);
    if fProtocolTagImageIndex >= 0 then
    begin
      fProtocolTagIcon := Graphics.TBitmap.Create;
      fDeviceImageList.GetBitmap(fProtocolTagImageIndex, fProtocolTagIcon);
    end;
  end;
  if fHardwareTree <> nil then
  begin
    fHardwareTree.Images := fDeviceImageList;
    fHardwareTree.ImagesWidth := 16;
  end;
  if fAlgorithmsTree <> nil then
  begin
    fAlgorithmsTree.Images := fDeviceImageList;
    fAlgorithmsTree.ImagesWidth := 16;
  end;
  if fSelectedChannelsTree <> nil then
  begin
    fSelectedChannelsTree.Images := fDeviceImageList;
    fSelectedChannelsTree.ImagesWidth := 16;
  end;
  SetDialogButtonImages;
end;

procedure TRecorderSettingsDialog.SetTagDialogImageList(AValue: TCustomImageList);
begin
  fTagDialogImageList := AValue;
end;

{ Настройка иконок кнопок на панели дерева устройств }
procedure TRecorderSettingsDialog.SetDialogButtonImages;
var
  lButton: TComponent;
begin
  AssignButtonImage(btnDeviceAdd, fDeviceImageList, CIconAdd);
  AssignButtonImage(btnChannelAdd, fDeviceImageList, CIconRight);
  AssignButtonImage(btnChannelRemove, fDeviceImageList, CIconLeft);
  AssignButtonImage(btnChannelEdit, fDeviceImageList, CIconProperty);
  AssignButtonImage(btnCreateVirtualTag, fDeviceImageList,
    CDeviceVirtualTagImageIndex);

  lButton := FindComponent('btnDeviceDelete');
  if lButton is TBitBtn then
    AssignButtonImage(TBitBtn(lButton), fDeviceImageList, CIconRemove);

  lButton := FindComponent('btnDeviceSetup');
  if lButton is TBitBtn then
    AssignButtonImage(TBitBtn(lButton), fDeviceImageList, CIconProperty);

  lButton := FindComponent('btnDeviceSearch');
  if lButton is TBitBtn then
    AssignButtonImage(TBitBtn(lButton), fDeviceImageList, CIconSearch);
end;


function TRecorderSettingsDialog.CloneMeraSignalForTag(ASignal: TMeraSignalInfo;
  const ATagName: string): TMeraSignalInfo;
begin
  Result := TMeraSignalInfo.Create;
  Result.Name := ATagName;
  Result.Address := ASignal.Address;
  Result.ModuleName := ASignal.ModuleName;
  Result.DataTypeName := ASignal.DataTypeName;
  Result.DataType := ASignal.DataType;
  Result.FrequencyHz := ASignal.FrequencyHz;
  Result.StartSec := ASignal.StartSec;
  Result.UnitsName := ASignal.UnitsName;
  Result.Description := ASignal.Description;
  Result.SourceValueMode := ASignal.SourceValueMode;
  Result.FileName := ASignal.FileName;
  Result.XFileName := ASignal.XFileName;
  Result.HasXData := ASignal.HasXData;
  Result.Enabled := True;
  Result.Selected := True;
end;
function TRecorderSettingsDialog.MeraSourceId(const AFileName: string): string;
begin
  Result := RecorderMeraFileTagSourceId(AFileName);
end;

{ Copies MERA signal properties into a tag and binds it to the active source. }
procedure TRecorderSettingsDialog.ApplyMeraSignalToTag(ATag: TRecorderTag;
  ASignal: TMeraSignalInfo);
var
  lSourceId: string;
begin
  if (ATag = nil) or (ASignal = nil) then
    Exit;

  lSourceId := SignalSourceId(ASignal);
  ATag.Address := ASignal.Address;
  { Источник задаёт только свою единицу. Результирующую UnitName вычисляет
    общий pipeline ГХ; состояние пользовательских галок здесь не меняется. }
  ATag.SourceUnitName := ASignal.UnitsName;
  ATag.SourceId := lSourceId;
  ATag.IsVirtual := RecorderIsVirtualTagSource(lSourceId);
  ATag.ModuleType := ASignal.ModuleName;
  ATag.PollFrequencyHz := ASignal.FrequencyHz;
  ATag.SourceValueMode := ASignal.SourceValueMode;
  if Trim(ATag.Description) = '' then
    if SameText(ASignal.ModuleName, 'MIC-140') then
      ATag.Description := Format('%s; freq=%s Hz',
        [ASignal.Description, FormatFloat('0.######', ASignal.FrequencyHz)])
    else
      ATag.Description := Format('%s; type=%s; freq=%s; file=%s',
        [ASignal.Name, ASignal.DataTypeName,
        FormatFloat('0.######', ASignal.FrequencyHz),
        ExtractFileName(ASignal.FileName)]);
end;

function TRecorderSettingsDialog.SignalSourceId(ASignal: TMeraSignalInfo): string;
begin
  if fSourceProbe = nil then
    Exit('');
  Result := fSourceProbe.SignalSourceId(ASignal);
end;

function TRecorderSettingsDialog.SignalSourceGroup(ASignal: TMeraSignalInfo): string;
begin
  Result := '';
  if ASignal = nil then
    Exit;
  if SameText(ASignal.ModuleName, 'MIC-140') then
    Result := 'MIC-140'
  else if SameText(ASignal.ModuleName, 'MIC183/185') then
    Result := 'MIC183/185'
  else if SameText(ASignal.ModuleName, 'MC-201') then
    Result := 'MC-032 / MC-201'
  else
    Result := 'Mera File';
end;
function TRecorderSettingsDialog.FindTagBySourceAddress(const ASourceId,
  AAddress: string): TRecorderTag;
begin
  if fSourceProbe = nil then
    Exit(nil);
  Result := fSourceProbe.FindTagBySourceAddress(ASourceId, AAddress);
end;

function TRecorderSettingsDialog.SignalHasLinkedTag(
  ASignal: TMeraSignalInfo): Boolean;
begin
  if fSourceProbe = nil then
    Exit(False);
  Result := fSourceProbe.SignalHasLinkedTag(ASignal);
end;

function TRecorderSettingsDialog.TagIsVirtual(ATag: TRecorderTag): Boolean;
begin
  Result := (ATag <> nil) and ATag.IsVirtual;
end;

function TRecorderSettingsDialog.TagLinkedToInactiveHardware(
  ATag: TRecorderTag): Boolean;
var
  lSourceId: string;
begin
  Result := False;
  if (fRecorder.TagRegistry = nil) or (ATag = nil) then
    Exit;
  if RecorderIsDetachedTagSource(ATag.SourceId) then
    Exit(True);

  lSourceId := RecorderNormalizeTagSourceId(ATag.SourceId);
  if lSourceId = '' then
    Exit;
  if RecorderIsVirtualTagSource(lSourceId) then
    Exit(not RecorderTagSourceIsVisible(fRecorder.TagRegistry, ATag));
  if not RecorderIsHardwareTagSource(lSourceId) then
    Exit;

  Result := not fRecorder.TagRegistry.IsSourceActive(lSourceId);
end;

function TRecorderSettingsDialog.TagBelongsToDeletedSource(
  ATag: TRecorderTag): Boolean;
var
  lSourceId: string;
begin
  Result := False;
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) or (ATag = nil) then
    Exit;
  if fRecorder.TagRegistry.ConfiguredDataSources.Count = 0 then
    Exit;

  lSourceId := RecorderNormalizeTagSourceId(ATag.SourceId);
  if lSourceId = '' then
    Exit;
  if SameText(lSourceId, 'manual') or SameText(lSourceId, 'debug.diagnostics') then
    Exit;
  if Pos('spectrum:', LowerCase(lSourceId)) = 1 then
    Exit;
  if not (RecorderIsVirtualTagSource(lSourceId) or
    RecorderIsHardwareTagSource(lSourceId)) then
    Exit;

  Result := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry,
    lSourceId) = nil;
end;

function TRecorderSettingsDialog.RemoveDeletedSourceTagByName(
  const ATagName: string): Boolean;
var
  lTag: TRecorderTag;
  lSourceId: string;
begin
  Result := False;
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;
  lTag := fRecorder.TagRegistry.FindByName(Trim(ATagName));
  if not TagBelongsToDeletedSource(lTag) then
    Exit;

  lSourceId := RecorderNormalizeTagSourceId(lTag.SourceId);
  RecorderDebugLog(Format('[Settings] Releasing tag name "%s" from deleted source "%s"',
    [lTag.Name, lSourceId]));
  fRecorder.TagRegistry.RemoveTag(lTag);
  fDataSourcesChanged := True;
  Result := True;
end;

function TRecorderSettingsDialog.SelectedTagByGridRow(
  ARow: Integer): TRecorderTag;
begin
  Result := nil;
  if (fSelectedChannelTags = nil) or (ARow < 1) or
    (ARow > fSelectedChannelTags.Count) then
    Exit;
  if TObject(fSelectedChannelTags[ARow - 1]) is TRecorderTag then
    Result := TRecorderTag(fSelectedChannelTags[ARow - 1]);
end;

procedure TRecorderSettingsDialog.CollectSelectedGridTags(ATags: TList);
var
  lBottom: Integer;
  lRow: Integer;
  lSelection: TGridRect;
  lTag: TRecorderTag;
  lTop: Integer;
begin
  if (ATags = nil) or (fSelectedChannelsGrid = nil) then
    Exit;

  lSelection := fSelectedChannelsGrid.Selection;
  lTop := lSelection.Top;
  lBottom := lSelection.Bottom;
  if lTop > lBottom then
  begin
    lTop := lSelection.Bottom;
    lBottom := lSelection.Top;
  end;

  for lRow := lTop to lBottom do
  begin
    lTag := SelectedTagByGridRow(lRow);
    if (lTag <> nil) and (ATags.IndexOf(lTag) < 0) then
      ATags.Add(lTag);
  end;
end;

procedure TRecorderSettingsDialog.SortSelectedChannelsByColumn(AColumn: Integer);
var
  lAscending: Boolean;
begin
  if (fRecorder = nil) or (AColumn <= 0) or
    (AColumn > Ord(High(TRecorderTagSortField))) then Exit;
  lAscending := True;
  if Ord(fRecorder.TagRegistry.DisplaySortField) = AColumn then
    lAscending := not fRecorder.TagRegistry.DisplaySortAscending;
  fRecorder.TagRegistry.SetDisplaySort(TRecorderTagSortField(AColumn), lAscending);
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.OpenChannelTagSettings(ATag: TRecorderTag);
var
  lTags: TList;
begin
  if ATag = nil then
    Exit;

  lTags := TList.Create;
  try
    lTags.Add(ATag);
    OpenChannelTagsSettings(lTags);
  finally
    lTags.Free;
  end;
end;

procedure TRecorderSettingsDialog.OpenChannelTagsSettings(ATags: TList);
var
  lBeforeProgramming: string;
  lDialogOk: Boolean;
  I: Integer;

  function SelectedTagsProgrammingSignature: string;
  var
    J: Integer;
    lTag: TRecorderTag;
  begin
    Result := '';
    if ATags = nil then
      Exit;
    for J := 0 to ATags.Count - 1 do
    begin
      lTag := TRecorderTag(ATags[J]);
      Result := Result + IntToStr(lTag.Id) + '=' +
        RecorderSourceProgrammingSignature(fRecorder.TagRegistry, lTag) + #10;
    end;
  end;
begin
  if (ATags = nil) or (ATags.Count = 0) then
    Exit;

  for I := ATags.Count - 1 downto 0 do
    if ATags[I] = nil then
      ATags.Delete(I);
  if ATags.Count = 0 then
    Exit;

  lBeforeProgramming := SelectedTagsProgrammingSignature;
  lDialogOk := ShowTagSettingsDialog(Self, fRecorder.TagRegistry, ATags,
    fRecorder.DataSources, fTagDialogImageList,
      ReadSecondsAsMs(fDataUpdateEdit, 200), @TagHardwareSourceSetup,
      @TagCanZeroBalance, @TagZeroBalance, fDeviceImageList);
  if lDialogOk then
  begin
    { Имя, единицы, ГХ и оценки не требуют пересоздания источника.
      Dirty выставляется только по изменению программируемой конфигурации. }
    if lBeforeProgramming <> SelectedTagsProgrammingSignature then
      fDataSourcesChanged := True;
    MarkSignalsFromRegistry;
    PopulateHardwareTree;
    PopulateChannelGrids;
    SyncSpectrumSampleRatesFromTags;
    LoadSelectedAlgorithmSettings;
  end;
end;

procedure TRecorderSettingsDialog.OpenSelectedChannelTagSettings;
var
  lTags: TList;
begin
  lTags := TList.Create;
  try
    CollectSelectedGridTags(lTags);
    if lTags.Count = 0 then
      lTags.Add(SelectedTagByGridRow(fSelectedChannelsGrid.Row));
    OpenChannelTagsSettings(lTags);
  finally
    lTags.Free;
  end;
end;

procedure TRecorderSettingsDialog.SelectedChannelsPopupEditClick(Sender: TObject);
begin
  OpenSelectedChannelTagSettings;
end;

function TRecorderSettingsDialog.SelectedSpectrumConfigNode: TRecorderSpectrumConfigNode;
var
  lNode: TTreeNode;
begin
  Result := nil;
  if fAlgorithmsTree = nil then
    Exit;
  lNode := fAlgorithmsTree.Selected;
  while lNode <> nil do
  begin
    if TObject(lNode.Data) is TRecorderSpectrumConfigNode then
      Exit(TRecorderSpectrumConfigNode(lNode.Data));
    lNode := lNode.Parent;
  end;
end;

function TRecorderSettingsDialog.CreateSpectrumConfigNode(
  ATag: TRecorderTag): TRecorderSpectrumConfigNode;
var
  lSettings: TRecorderSpectrumSettings;
begin
  Result := fSpectrumConfigTree.AddNode('spectrum.' +
    IntToStr(fSpectrumConfigTree.NodeCount + 1),
    'Спектр ' + IntToStr(fSpectrumConfigTree.NodeCount + 1));
  lSettings := Result.Settings;
  if (ATag <> nil) and (ATag.PollFrequencyHz > 0) then
    lSettings.SampleRateHz := ATag.PollFrequencyHz;
  Result.Settings := lSettings;
end;

procedure TRecorderSettingsDialog.ApplySpectrumSettingsToBindings(
  ANode: TRecorderSpectrumConfigNode;
  const ASettings: TRecorderSpectrumSettings);
var
  I: Integer;
  lBinding: TRecorderSpectrumTagBinding;
  lSettings: TRecorderSpectrumSettings;
  lTag: TRecorderTag;
begin
  if ANode = nil then
    Exit;
  for I := 0 to ANode.BindingCount - 1 do
  begin
    lBinding := ANode.Bindings[I];
    lSettings := ASettings;
    lTag := nil;
    if (fRecorder <> nil) and (fRecorder.TagRegistry <> nil) then
      lTag := fRecorder.TagRegistry.FindByName(lBinding.SourceTagName);
    { Fs является свойством входного канала. Остальные параметры наследуем
      из изменённого родительского узла, но частоту всегда берём из тега. }
    if (lTag <> nil) and (lTag.PollFrequencyHz > 0.0) then
      lSettings.SampleRateHz := lTag.PollFrequencyHz;
    lBinding.Settings := lSettings;
    lBinding.UseOwnSettings := True;
  end;
end;

procedure TRecorderSettingsDialog.SyncSpectrumSampleRatesFromTags;
var
  I, J: Integer;
  lNode: TRecorderSpectrumConfigNode;
  lBinding: TRecorderSpectrumTagBinding;
  lSettings: TRecorderSpectrumSettings;
  lTag: TRecorderTag;
begin
  if (fSpectrumConfigTree = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then
    Exit;

  for I := 0 to fSpectrumConfigTree.NodeCount - 1 do
  begin
    lNode := fSpectrumConfigTree.Nodes[I];
    for J := 0 to lNode.BindingCount - 1 do
    begin
      lBinding := lNode.Bindings[J];
      lTag := fRecorder.TagRegistry.FindByName(lBinding.SourceTagName);
      if (lTag = nil) or (lTag.PollFrequencyHz <= 0.0) then
        Continue;
      lSettings := lBinding.ResolveSettings(lNode.Settings);
      if SameValue(lSettings.SampleRateHz, lTag.PollFrequencyHz) then
        Continue;
      lSettings.SampleRateHz := lTag.PollFrequencyHz;
      lBinding.Settings := lSettings;
      lBinding.UseOwnSettings := True;
    end;
  end;
end;

procedure TRecorderSettingsDialog.AddSpectrumAlgorithmForTag(ATag: TRecorderTag;
  ATargetNode: TRecorderSpectrumConfigNode);
var
  I: Integer;
  lNode: TRecorderSpectrumConfigNode;
  lBinding: TRecorderSpectrumTagBinding;
  lSettings: TRecorderSpectrumSettings;
begin
  if ATag = nil then
    Exit;

  lNode := ATargetNode;
  if lNode = nil then
    lNode := CreateSpectrumConfigNode(ATag);

  for I := 0 to lNode.BindingCount - 1 do
    if SameText(lNode.Bindings[I].SourceTagName, ATag.Name) then
      Exit;

  lBinding := lNode.AddBinding(ATag.Name);
  lBinding.OutputPrefix := ATag.Name + '_spm';
  lSettings := lNode.Settings;
  if ATag.PollFrequencyHz > 0.0 then
    lSettings.SampleRateHz := ATag.PollFrequencyHz;
  lBinding.Settings := lSettings;
  lBinding.UseOwnSettings := True;
end;

procedure TRecorderSettingsDialog.AddSpectrumAlgorithmsFromSelectedChannels;
var
  lSelection: TGridRect;
  lRow: Integer;
  lTop: Integer;
  lBottom: Integer;
  lTag: TRecorderTag;
  lTargetNode: TRecorderSpectrumConfigNode;
  lSettings: TRecorderSpectrumSettings;
begin
  if fSelectedChannelsGrid = nil then
    Exit;

  lSelection := fSelectedChannelsGrid.Selection;
  lTop := lSelection.Top;
  lBottom := lSelection.Bottom;
  if lTop > lBottom then
  begin
    lTop := lSelection.Bottom;
    lBottom := lSelection.Top;
  end;

  lTargetNode := SelectedSpectrumConfigNode;
  if lTargetNode = nil then
    lTargetNode := CreateSpectrumConfigNode(nil);

  for lRow := lTop to lBottom do
  begin
    lTag := SelectedTagByGridRow(lRow);
    if lTag <> nil then
    begin
      if (lTargetNode.Settings.SampleRateHz <= 0) and (lTag.PollFrequencyHz > 0) then
      begin
        lSettings := lTargetNode.Settings;
        lSettings.SampleRateHz := lTag.PollFrequencyHz;
        lTargetNode.Settings := lSettings;
      end;
      AddSpectrumAlgorithmForTag(lTag, lTargetNode);
    end;
  end;
  PopulateAlgorithmsTree;
  LoadSelectedAlgorithmSettings;
end;

procedure TRecorderSettingsDialog.InitializeAlgorithmControls;
begin
  if fAlgorithmKindCombo <> nil then
  begin
    FillAvailableAlgorithmKinds(fAlgorithmKindCombo.Items);
    if fAlgorithmKindCombo.Items.Count > 0 then
      fAlgorithmKindCombo.ItemIndex := 0;
  end;
  if fAlgorithmWindowCombo <> nil then
  begin
    fAlgorithmWindowCombo.Items.Clear;
    fAlgorithmWindowCombo.Items.Add('Rect');
    fAlgorithmWindowCombo.Items.Add('Hann');
    fAlgorithmWindowCombo.Items.Add('Hamming');
    fAlgorithmWindowCombo.Items.Add('Blackman');
    fAlgorithmWindowCombo.Items.Add('FlatTop');
    fAlgorithmWindowCombo.ItemIndex := Ord(swkHann);
  end;
  if fAlgorithmOverlapCombo <> nil then
  begin
    fAlgorithmOverlapCombo.Items.Clear;
    fAlgorithmOverlapCombo.Items.Add(RecorderSpectrumOverlapName(somNone));
    fAlgorithmOverlapCombo.Items.Add(RecorderSpectrumOverlapName(somHalf));
    fAlgorithmOverlapCombo.Items.Add(RecorderSpectrumOverlapName(somQuarter));
    fAlgorithmOverlapCombo.ItemIndex := Ord(somNone);
  end;
  if fAlgorithmIntegrationGroup <> nil then
  begin
    fAlgorithmIntegrationGroup.Items.Clear;
    fAlgorithmIntegrationGroup.Items.Add(RecorderSpectrumIntegrationName(simNone));
    fAlgorithmIntegrationGroup.Items.Add(RecorderSpectrumIntegrationName(simSingle));
    fAlgorithmIntegrationGroup.Items.Add(RecorderSpectrumIntegrationName(simDouble));
    fAlgorithmIntegrationGroup.ItemIndex := Ord(simNone);
  end;
  if fAlgorithmNormalizeCombo <> nil then
  begin
    fAlgorithmNormalizeCombo.Visible := False;
    fAlgorithmNormalizeCombo.ItemIndex := Ord(snmNone);
  end;
  PopulateAlgorithmsTree;
end;

function TRecorderSettingsDialog.SelectedRuntimeAlgorithm: TRecorderAlgorithm;
var
  I: Integer;
  lData: Pointer;
begin
  Result := nil;
  if (fAlgorithmsTree = nil) or (fAlgorithmsTree.Selected = nil) or
    (fRecorder = nil) or (fRecorder.AlgorithmManager = nil) then
    Exit;
  lData := fAlgorithmsTree.Selected.Data;
  for I := 0 to fRecorder.AlgorithmManager.AlgorithmCount - 1 do
    if Pointer(fRecorder.AlgorithmManager.Algorithms[I]) = lData then
      Exit(fRecorder.AlgorithmManager.Algorithms[I]);
end;

procedure TRecorderSettingsDialog.SetSpectrumEditorVisible(AVisible: Boolean);
var
  I: Integer;
  lPanel: TPanel;
  lControl: TControl;
begin
  if not (FindComponent('pnAlgorithmSettings') is TPanel) then
    Exit;
  lPanel := TPanel(FindComponent('pnAlgorithmSettings'));
  for I := 0 to lPanel.ControlCount - 1 do
  begin
    lControl := lPanel.Controls[I];
    if lControl = fRuntimeAlgorithmEditor then
      Continue;
    lControl.Visible := AVisible;
  end;
end;

procedure TRecorderSettingsDialog.ShowRuntimeAlgorithmEditor(
  AAlgorithm: TRecorderAlgorithm);
var
  lPanel: TPanel;
begin
  FreeAndNil(fRuntimeAlgorithmEditor);
  if AAlgorithm = nil then
  begin
    SetSpectrumEditorVisible(True);
    ArrangeAlgorithmControls;
    Exit;
  end;
  if not (FindComponent('pnAlgorithmSettings') is TPanel) then
    Exit;
  lPanel := TPanel(FindComponent('pnAlgorithmSettings'));
  SetSpectrumEditorVisible(False);
  fRuntimeAlgorithmEditor := CreateRecorderAlgorithmEditor(
    AAlgorithm.AlgorithmTypeName, Self);
  if fRuntimeAlgorithmEditor = nil then
  begin
    SetSpectrumEditorVisible(True);
    Exit;
  end;
  fRuntimeAlgorithmEditor.Parent := lPanel;
  fRuntimeAlgorithmEditor.Align := alClient;
  fRuntimeAlgorithmEditor.BorderSpacing.Around := 8;
  fRuntimeAlgorithmEditor.SetContext(AAlgorithm, fRecorder.TagRegistry);
  fRuntimeAlgorithmEditor.Visible := True;
  lPanel.Height := Max(300, fRuntimeAlgorithmEditor.Constraints.MinHeight + 16);
end;

procedure TRecorderSettingsDialog.FillAvailableAlgorithmKinds(AItems: TStrings);
var
  I: Integer;
  lType: TRecorderAlgorithmTypeRegistration;
begin
  if AItems = nil then
    Exit;
  AItems.BeginUpdate;
  try
    AItems.Clear;
    if (fRecorder = nil) or (fRecorder.AlgorithmManager = nil) then
      Exit;
    for I := 0 to fRecorder.AlgorithmManager.TypeCount - 1 do
    begin
      lType := fRecorder.AlgorithmManager.TypeDescriptors[I];
      AItems.AddObject(lType.DisplayName, lType);
    end;
  finally
    AItems.EndUpdate;
  end;
end;

procedure TRecorderSettingsDialog.CreateSelectedAlgorithm(
  AType: TRecorderAlgorithmTypeRegistration);
var
  lAlgorithm: TRecorderAlgorithm;
  lSelection: TGridRect;
  lRow: Integer;
  lTop: Integer;
  lBottom: Integer;
  lTag: TRecorderTag;
begin
  if AType = nil then
    Exit;
  if AType.AlgorithmClass.InheritsFrom(TRecorderSpectrumAlgorithm) then
  begin
    AddSpectrumAlgorithmsFromSelectedChannels;
    Exit;
  end;
  if (fRecorder = nil) or (fRecorder.AlgorithmManager = nil) then
    Exit;
  lAlgorithm := fRecorder.AlgorithmManager.CreateAlgorithm(AType.TypeName);
  if lAlgorithm = nil then
    Exit;
  lAlgorithm.DisplayName := AType.DisplayName + ' ' +
    IntToStr(fRecorder.AlgorithmManager.AlgorithmCount + 1);
  if fSelectedChannelsGrid <> nil then
  begin
    lSelection := fSelectedChannelsGrid.Selection;
    lTop := Min(lSelection.Top, lSelection.Bottom);
    lBottom := Max(lSelection.Top, lSelection.Bottom);
    for lRow := lTop to lBottom do
    begin
      lTag := SelectedTagByGridRow(lRow);
      if lTag <> nil then
        lAlgorithm.AddBinding(lTag);
    end;
  end;
  fRecorder.AlgorithmManager.AddAlgorithm(lAlgorithm);
  fRecorder.AlgorithmManager.SaveConfiguredAlgorithms;
  PopulateAlgorithmsTree;
  if fAlgorithmsTree.Items.Count > 0 then
    fAlgorithmsTree.Selected := fAlgorithmsTree.Items.Item[
      fAlgorithmsTree.Items.Count - 1];
  LoadSelectedAlgorithmSettings;
end;

procedure TRecorderSettingsDialog.AlgorithmDropMenuClick(Sender: TObject);
var
  lIndex: Integer;
begin
  if not (Sender is TMenuItem) or (fAlgorithmKindCombo = nil) then
    Exit;
  lIndex := TMenuItem(Sender).Tag;
  if (lIndex < 0) or (lIndex >= fAlgorithmKindCombo.Items.Count) then
    Exit;
  fAlgorithmKindCombo.ItemIndex := lIndex;
  CreateSelectedAlgorithm(TRecorderAlgorithmTypeRegistration(
    fAlgorithmKindCombo.Items.Objects[lIndex]));
end;

procedure TRecorderSettingsDialog.ShowAlgorithmDropMenu(X, Y: Integer);
var
  I: Integer;
  lItem: TMenuItem;
  lPoint: TPoint;
begin
  if fAlgorithmKindCombo = nil then
    Exit;
  if fAlgorithmDropMenu = nil then
    fAlgorithmDropMenu := TPopupMenu.Create(Self);
  fAlgorithmDropMenu.Items.Clear;
  for I := 0 to fAlgorithmKindCombo.Items.Count - 1 do
  begin
    lItem := TMenuItem.Create(fAlgorithmDropMenu);
    lItem.Caption := fAlgorithmKindCombo.Items[I];
    lItem.Tag := I;
    lItem.OnClick := @AlgorithmDropMenuClick;
    fAlgorithmDropMenu.Items.Add(lItem);
  end;
  lPoint := fAlgorithmsTree.ClientToScreen(Point(X, Y));
  fAlgorithmDropMenu.PopUp(lPoint.X, lPoint.Y);
end;

procedure TRecorderSettingsDialog.AlgorithmSettingsResize(Sender: TObject);
begin
  ArrangeAlgorithmControls;
end;

procedure TRecorderSettingsDialog.ArrangeAlgorithmControls;
const
  COuterGap = 8;
  CColumnGap = 16;
  CLabelGap = 4;
  CRowGap = 8;
var
  lPanel: TPanel;
  lTopPanel: TPanel;
  lLabelFft: TLabel;
  lLabelSampleRate: TLabel;
  lLabelOverlap: TLabel;
  lLabelWindow: TLabel;
  lLabelAverage: TLabel;
  lLabelHeight: Integer;
  lEditHeight: Integer;
  lRowTop: Integer;
  lColumn1: Integer;
  lColumn2: Integer;
  lColumn3: Integer;
  lColumn1Width: Integer;
  lColumn2Width: Integer;
  lBottomTop: Integer;
  lRightColumn: Integer;
  lCheckHeight: Integer;
  lRequiredHeight: Integer;
  lMaxPanelHeight: Integer;
begin
  if not (FindComponent('pnAlgorithmSettings') is TPanel) then
    Exit;
  lPanel := TPanel(FindComponent('pnAlgorithmSettings'));
  if lPanel.Tag = 1 then
    Exit;
  if fRuntimeAlgorithmEditor <> nil then
  begin
    fRuntimeAlgorithmEditor.Align := alClient;
    Exit;
  end;
  if FindComponent('pnAlgorithmTop') is TPanel then
    lTopPanel := TPanel(FindComponent('pnAlgorithmTop'))
  else
    lTopPanel := nil;

  lLabelFft := TLabel(FindComponent('lbAlgorithmFftSize'));
  lLabelSampleRate := TLabel(FindComponent('lbAlgorithmSampleRate'));
  lLabelOverlap := TLabel(FindComponent('lbAlgorithmOverlap'));
  lLabelWindow := TLabel(FindComponent('lbAlgorithmWindow'));
  lLabelAverage := TLabel(FindComponent('lbAlgorithmAverage'));
  if (lLabelFft = nil) or (lLabelSampleRate = nil) or
     (lLabelOverlap = nil) or (lLabelWindow = nil) or
     (lLabelAverage = nil) then
    Exit;

  lPanel.Tag := 1;
  try
    if lTopPanel <> nil then
    begin
      btnFrequencyBands.Left := lTopPanel.ClientWidth - COuterGap -
        btnFrequencyBands.Width;
      btnAlgorithmRemove.Left := btnFrequencyBands.Left - CLabelGap -
        btnAlgorithmRemove.Width;
      btnAlgorithmAdd.Left := btnAlgorithmRemove.Left - CLabelGap -
        btnAlgorithmAdd.Width;
      fAlgorithmKindCombo.Width := Max(80, btnAlgorithmAdd.Left -
        fAlgorithmKindCombo.Left - COuterGap);
      lTopPanel.Height := Max(fAlgorithmKindCombo.Height,
        btnAlgorithmAdd.Height) + 2 * CLabelGap;
      fAlgorithmKindCombo.Top := (lTopPanel.ClientHeight -
        fAlgorithmKindCombo.Height) div 2;
      btnAlgorithmAdd.Top := (lTopPanel.ClientHeight -
        btnAlgorithmAdd.Height) div 2;
      btnAlgorithmRemove.Top := btnAlgorithmAdd.Top;
      btnFrequencyBands.Top := btnAlgorithmAdd.Top;
    end;

    lLabelHeight := Max(lLabelFft.Height, lLabelSampleRate.Height);
    lLabelHeight := Max(lLabelHeight, lLabelAverage.Height);
    lEditHeight := Max(fAlgorithmFftSizeEdit.Height,
      fAlgorithmSampleRateEdit.Height);
    lEditHeight := Max(lEditHeight, fAlgorithmWindowCombo.Height);
    lCheckHeight := Max(fAlgorithmZeroPadCheck.Height,
      fAlgorithmBandMaxCheck.Height);

    lColumn1 := COuterGap;
    lColumn1Width := Max(fAlgorithmAverageBlocksEdit.Width,
      fAlgorithmWindowCombo.Width);
    lColumn2 := lColumn1 + lColumn1Width + CColumnGap;
    lColumn2Width := Max(fAlgorithmOverlapCombo.Width,
      fAlgorithmSampleRateEdit.Width);
    lColumn2Width := Max(lColumn2Width, lLabelSampleRate.Width);
    lColumn3 := lColumn2 + lColumn2Width + COuterGap;

    Cfg.SetBounds(COuterGap, COuterGap,
      Max(80, lPanel.ClientWidth - 2 * COuterGap), Cfg.Height);
    lRowTop := Cfg.Top + Cfg.Height + CRowGap;

    lLabelFft.SetBounds(lColumn1, lRowTop, lLabelFft.Width,
      lLabelFft.Height);
    lLabelSampleRate.SetBounds(lColumn2, lRowTop, lLabelSampleRate.Width,
      lLabelSampleRate.Height);
    fAlgorithmPortionLabel.Left := Max(lColumn3,
      lLabelSampleRate.Left + lLabelSampleRate.Width + CColumnGap);
    fAlgorithmPortionLabel.Top := lRowTop;
    Inc(lRowTop, lLabelHeight + CLabelGap);
    fAlgorithmFftSizeEdit.SetBounds(lColumn1, lRowTop,
      lColumn1Width - fAlgorithmFftSizeUpDown.Width, lEditHeight);
    fAlgorithmFftSizeUpDown.SetBounds(fAlgorithmFftSizeEdit.Left +
      fAlgorithmFftSizeEdit.Width, lRowTop,
      fAlgorithmFftSizeUpDown.Width, lEditHeight);
    fAlgorithmSampleRateEdit.SetBounds(lColumn2, lRowTop,
      lColumn2Width, lEditHeight);
    Inc(lRowTop, lEditHeight + CRowGap);

    lLabelAverage.SetBounds(lColumn1, lRowTop, lLabelAverage.Width,
      lLabelAverage.Height);
    lLabelOverlap.SetBounds(lColumn2, lRowTop, lLabelOverlap.Width,
      lLabelOverlap.Height);
    Inc(lRowTop, lLabelHeight + CLabelGap);
    fAlgorithmAverageBlocksEdit.SetBounds(lColumn1, lRowTop,
      lColumn1Width, lEditHeight);
    fAlgorithmOverlapCombo.SetBounds(lColumn2, lRowTop,
      lColumn2Width, lEditHeight);
    fAlgorithmOverlapEdit.SetBounds(lColumn3, lRowTop,
      Max(48, lPanel.ClientWidth - lColumn3 - COuterGap), lEditHeight);
    Inc(lRowTop, lEditHeight + CRowGap);

    lLabelWindow.SetBounds(lColumn1, lRowTop, lLabelWindow.Width,
      lLabelWindow.Height);
    Inc(lRowTop, lLabelHeight + CLabelGap);
    fAlgorithmWindowCombo.SetBounds(lColumn1, lRowTop,
      lColumn1Width, lEditHeight);
    fAlgorithmZeroPadCheck.SetBounds(lColumn2, lRowTop,
      Max(fAlgorithmZeroPadCheck.Width, lLabelSampleRate.Width), lCheckHeight);
    fAlgorithmAhCorrectionCheck.SetBounds(lColumn2,
      lRowTop + lCheckHeight + CLabelGap,
      Max(fAlgorithmAhCorrectionCheck.Width, lLabelSampleRate.Width),
      lCheckHeight);

    lBottomTop := lRowTop + Max(lEditHeight,
      2 * lCheckHeight + CLabelGap) + CRowGap;
    fAlgorithmIntegrationGroup.SetBounds(lColumn1, lBottomTop,
      Max(200, lColumn2 - lColumn1 + lColumn2Width - CColumnGap),
      Max(104, 3 * lCheckHeight + 40));
    lRightColumn := fAlgorithmIntegrationGroup.Left +
      fAlgorithmIntegrationGroup.Width + CColumnGap;
    fAlgorithmBandRmsCheck.SetBounds(lRightColumn, lBottomTop,
      Max(fAlgorithmBandRmsCheck.Width,
        lPanel.ClientWidth - lRightColumn - COuterGap), lCheckHeight);
    fAlgorithmBandMaxCheck.SetBounds(lRightColumn,
      lBottomTop + lCheckHeight + CLabelGap,
      Max(fAlgorithmBandMaxCheck.Width,
        lPanel.ClientWidth - lRightColumn - COuterGap), lCheckHeight);
    fAlgorithmBandMaxFrequencyCheck.SetBounds(lRightColumn,
      lBottomTop + 2 * (lCheckHeight + CLabelGap),
      Max(fAlgorithmBandMaxFrequencyCheck.Width,
        lPanel.ClientWidth - lRightColumn - COuterGap), lCheckHeight);
    fAlgorithmWriteEstimatesCheck.SetBounds(lRightColumn,
      lBottomTop + 3 * (lCheckHeight + CLabelGap),
      Max(fAlgorithmWriteEstimatesCheck.Width,
        lPanel.ClientWidth - lRightColumn - COuterGap), lCheckHeight);
    fAlgorithmParallelChannelsCheck.SetBounds(lRightColumn,
      lBottomTop + 4 * (lCheckHeight + CLabelGap),
      Max(fAlgorithmParallelChannelsCheck.Width,
        lPanel.ClientWidth - lRightColumn - COuterGap), lCheckHeight);
    btnAlgorithmConfig.SetBounds(lRightColumn,
      fAlgorithmParallelChannelsCheck.Top + lCheckHeight + CRowGap,
      Max(btnAlgorithmConfig.Width, 88), btnAlgorithmConfig.Height);

    lRequiredHeight := Max(fAlgorithmIntegrationGroup.Top +
      fAlgorithmIntegrationGroup.Height,
      btnAlgorithmConfig.Top + btnAlgorithmConfig.Height) + COuterGap;
    lMaxPanelHeight := lRequiredHeight;
    if lPanel.Parent <> nil then
    begin
      if lTopPanel <> nil then
        lMaxPanelHeight := Max(200, lPanel.Parent.ClientHeight -
          lTopPanel.Height - 100);
    end;
    lPanel.Height := Min(lRequiredHeight, lMaxPanelHeight);
  finally
    lPanel.Tag := 0;
  end;
end;

procedure TRecorderSettingsDialog.PopulateAlgorithmsTree;
var
  I: Integer;
  J: Integer;
  lRoot: TTreeNode;
  lNode: TRecorderSpectrumConfigNode;
  lConfigTreeNode: TTreeNode;
  lBinding: TRecorderSpectrumTagBinding;
  lAlgorithm: TRecorderAlgorithm;
  lAlgorithmNode: TTreeNode;
begin
  if fAlgorithmsTree = nil then
    Exit;

  fAlgorithmsTree.Items.BeginUpdate;
  try
    fAlgorithmsTree.Items.Clear;
    lRoot := fAlgorithmsTree.Items.Add(nil, 'Алгоритмы');
    lRoot.Data := nil;
    for I := 0 to fSpectrumConfigTree.NodeCount - 1 do
    begin
      lNode := fSpectrumConfigTree.Nodes[I];
      lConfigTreeNode := fAlgorithmsTree.Items.AddChild(lRoot,
        lNode.DisplayName);
      lConfigTreeNode.Data := lNode;
      lConfigTreeNode.ImageIndex := CIconSpectrum;
      lConfigTreeNode.SelectedIndex := CIconSpectrum;
      for J := 0 to lNode.BindingCount - 1 do
      begin
        lBinding := lNode.Bindings[J];
        with fAlgorithmsTree.Items.AddChild(lConfigTreeNode,
          lBinding.SourceTagName + ' -> ' + lBinding.OutputPrefix) do
          Data := lBinding;
      end;
      lConfigTreeNode.Expand(True);
    end;
    if (fRecorder <> nil) and (fRecorder.AlgorithmManager <> nil) then
      for I := 0 to fRecorder.AlgorithmManager.AlgorithmCount - 1 do
      begin
        lAlgorithm := fRecorder.AlgorithmManager.Algorithms[I];
        if lAlgorithm is TRecorderSpectrumAlgorithm then
          Continue;
        lAlgorithmNode := fAlgorithmsTree.Items.AddChild(lRoot,
          lAlgorithm.DisplayName);
        lAlgorithmNode.Data := lAlgorithm;
        for J := 0 to lAlgorithm.BindingCount - 1 do
          with fAlgorithmsTree.Items.AddChild(lAlgorithmNode,
            lAlgorithm.Binding(J).TagName) do
            Data := lAlgorithm;
        lAlgorithmNode.Expand(True);
      end;
    lRoot.Expand(True);
    if fAlgorithmsTree.Selected = nil then
      fAlgorithmsTree.Selected := lRoot;
  finally
    fAlgorithmsTree.Items.EndUpdate;
  end;
end;

procedure TRecorderSettingsDialog.LoadSelectedAlgorithmSettings;
var
  lNode: TRecorderSpectrumConfigNode;
  lBinding: TRecorderSpectrumTagBinding;
  lSettings: TRecorderSpectrumSettings;
  lAlgorithm: TRecorderAlgorithm;
  lTag: TRecorderTag;
begin
  lAlgorithm := SelectedRuntimeAlgorithm;
  if lAlgorithm <> nil then
  begin
    ShowRuntimeAlgorithmEditor(lAlgorithm);
    Exit;
  end;
  ShowRuntimeAlgorithmEditor(nil);
  lNode := SelectedSpectrumConfigNode;
  if lNode = nil then
    Exit;
  lBinding := SelectedSpectrumBinding;
  if lBinding <> nil then
  begin
    lSettings := lBinding.ResolveSettings(lNode.Settings);
    lTag := nil;
    if (fRecorder <> nil) and (fRecorder.TagRegistry <> nil) then
      lTag := fRecorder.TagRegistry.FindByName(lBinding.SourceTagName);
    if (lTag <> nil) and (lTag.PollFrequencyHz > 0.0) then
    begin
      lSettings.SampleRateHz := lTag.PollFrequencyHz;
      lBinding.Settings := lSettings;
      lBinding.UseOwnSettings := True;
    end;
  end
  else
    lSettings := lNode.Settings;
  if fAlgorithmFftSizeEdit <> nil then
    fAlgorithmFftSizeEdit.Text := IntToStr(lSettings.FFTSize);
  if fAlgorithmSampleRateEdit <> nil then
    fAlgorithmSampleRateEdit.Text := FormatFloat('0.###', lSettings.SampleRateHz);
  if fAlgorithmAverageBlocksEdit <> nil then
    fAlgorithmAverageBlocksEdit.Text := IntToStr(lSettings.AverageBlockCount);
  if fAlgorithmOverlapEdit <> nil then
    fAlgorithmOverlapEdit.Text := IntToStr(lSettings.Overlap);
  if fAlgorithmOverlapCombo <> nil then
    fAlgorithmOverlapCombo.ItemIndex := Ord(lSettings.OverlapMode);
  if fAlgorithmWindowCombo <> nil then
    fAlgorithmWindowCombo.ItemIndex := Ord(lSettings.WindowKind);
  if fAlgorithmZeroPadCheck <> nil then
    fAlgorithmZeroPadCheck.Checked := lSettings.ZeroPad;
  if fAlgorithmAhCorrectionCheck <> nil then
    fAlgorithmAhCorrectionCheck.Checked := lSettings.AhCorrectionEnabled;
  if fAlgorithmIntegrationGroup <> nil then
    fAlgorithmIntegrationGroup.ItemIndex := Ord(lSettings.IntegrationMode);
  fAlgorithmBandRmsCheck.Checked := lSettings.CalculateBandRms;
  fAlgorithmBandMaxCheck.Checked := lSettings.CalculateBandMaximum;
  fAlgorithmBandMaxFrequencyCheck.Checked := lSettings.CalculateBandMaximumFrequency;
  fAlgorithmWriteEstimatesCheck.Checked := lSettings.WriteEstimatesToTags;
  fAlgorithmParallelChannelsCheck.Checked := lSettings.ParallelChannels;
  if Cfg <> nil then
    Cfg.Text := lSettings.AsString;
  UpdateAlgorithmDerivedControls;
end;

procedure TRecorderSettingsDialog.StoreSelectedAlgorithmSettings;
var
  lNode: TRecorderSpectrumConfigNode;
  lBinding: TRecorderSpectrumTagBinding;
  lSettings: TRecorderSpectrumSettings;
  lAlgorithm: TRecorderAlgorithm;
begin
  lAlgorithm := SelectedRuntimeAlgorithm;
  if lAlgorithm <> nil then
  begin
    if fRuntimeAlgorithmEditor <> nil then
      fRuntimeAlgorithmEditor.Apply;
    if (fRecorder <> nil) and (fRecorder.AlgorithmManager <> nil) then
    begin
      fRecorder.AlgorithmManager.SaveConfiguredAlgorithms;
      fRecorder.AlgorithmManager.PrepareConfiguration;
    end;
    PopulateAlgorithmsTree;
    Exit;
  end;
  lNode := SelectedSpectrumConfigNode;
  if lNode = nil then
    Exit;

  lBinding := SelectedSpectrumBinding;
  if lBinding <> nil then
    lSettings := lBinding.ResolveSettings(lNode.Settings)
  else
    lSettings := lNode.Settings;
  if (Cfg <> nil) and (Cfg.Text <> '') then
  begin
    try
      lSettings.FromString(Cfg.Text);
      lSettings.Validate;
      if lBinding <> nil then
      begin
        lBinding.Settings := lSettings;
        lBinding.UseOwnSettings := True;
      end
      else
      begin
        lNode.Settings := lSettings;
        ApplySpectrumSettingsToBindings(lNode, lSettings);
      end;
      LoadSelectedAlgorithmSettings;
      Exit;
    except
      // Ignore parsing error and read from input controls
    end;
  end;

  lSettings := GetSettingsFromControls(lSettings);
  lSettings.Validate;
  if lBinding <> nil then
  begin
    lBinding.Settings := lSettings;
    lBinding.UseOwnSettings := True;
  end
  else
  begin
    lNode.Settings := lSettings;
    ApplySpectrumSettingsToBindings(lNode, lSettings);
  end;
  UpdateAlgorithmDerivedControls;
end;

procedure TRecorderSettingsDialog.UpdateAlgorithmDerivedControls;
var
  lFftSize: Integer;
  lEffectiveFftSize: Integer;
  lSampleRate: Double;
  lPortionSec: Double;
  lFrequencyStepHz: Double;
begin
  if fAlgorithmPortionLabel = nil then
    Exit;
  lFftSize := 0;
  lSampleRate := 0.0;
  if fAlgorithmFftSizeEdit <> nil then
    TryStrToInt(Trim(fAlgorithmFftSizeEdit.Text), lFftSize);
  if fAlgorithmSampleRateEdit <> nil then
    lSampleRate := ReadFloatEdit(fAlgorithmSampleRateEdit, 0.0);

  if (lFftSize > 0) and (lSampleRate > 0.0) then
  begin
    lPortionSec := lFftSize / lSampleRate;
    { ZeroPad is currently a compatibility setting: the spectrum evaluator
      still transforms exactly FFTSize samples.  Keep this explicit here so
      the displayed resolution follows the effective transform size if zero
      padding starts changing it later. }
    lEffectiveFftSize := lFftSize;
    lFrequencyStepHz := lSampleRate / lEffectiveFftSize;
    fAlgorithmPortionLabel.Caption := UTF8Encode('порция: ') +
      FormatFloat('0.###', lPortionSec) + UTF8Encode(' с;  Δf: ') +
      FormatFloat('0.######', lFrequencyStepHz) + UTF8Encode(' Гц');
  end
  else
    fAlgorithmPortionLabel.Caption := UTF8Encode('порция: - с;  Δf: - Гц');

  UpdateConfigStr;
end;

procedure TRecorderSettingsDialog.DeleteSelectedAlgorithms;
var
  lBindings: TList;
  lConfigNodes: TList;
  lSelectedNode: TTreeNode;
  lObj: TObject;
  lBinding: TRecorderSpectrumTagBinding;
  lParentNode: TRecorderSpectrumConfigNode;
  lRuntimeAlgorithms: TList;
  lAlgorithm: TRecorderAlgorithm;
  I, J: Integer;
begin
  if (fAlgorithmsTree = nil) or (fAlgorithmsTree.SelectionCount = 0) then
    Exit;

  { Snapshot model objects before changing the model. DeleteBinding/DeleteNode
    free those objects, therefore TTreeNode.Data must not be read afterwards. }
  lBindings := TList.Create;
  lConfigNodes := TList.Create;
  lRuntimeAlgorithms := TList.Create;
  try
    for I := 0 to fAlgorithmsTree.SelectionCount - 1 do
    begin
      lSelectedNode := fAlgorithmsTree.Selections[I];
      if lSelectedNode.Data = nil then
        Continue;
      lObj := TObject(lSelectedNode.Data);
      lAlgorithm := nil;
      if (fRecorder <> nil) and (fRecorder.AlgorithmManager <> nil) then
        for J := 0 to fRecorder.AlgorithmManager.AlgorithmCount - 1 do
          if fRecorder.AlgorithmManager.Algorithms[J] = lObj then
          begin
            lAlgorithm := fRecorder.AlgorithmManager.Algorithms[J];
            Break;
          end;
      if lAlgorithm <> nil then
      begin
        if lRuntimeAlgorithms.IndexOf(lAlgorithm) < 0 then
          lRuntimeAlgorithms.Add(lAlgorithm);
      end
      else if lObj is TRecorderSpectrumConfigNode then
        lConfigNodes.Add(lObj)
      else if lObj is TRecorderSpectrumTagBinding then
        lBindings.Add(lObj);
    end;

    fAlgorithmsTree.Items.BeginUpdate;
    try
      { Delete explicitly selected bindings only from algorithms which are not
        selected themselves. Deleting a parent already deletes all children. }
      for I := fSpectrumConfigTree.NodeCount - 1 downto 0 do
      begin
        lParentNode := fSpectrumConfigTree.Nodes[I];
        if lConfigNodes.IndexOf(lParentNode) >= 0 then
          Continue;
        for J := lParentNode.BindingCount - 1 downto 0 do
        begin
          lBinding := lParentNode.Bindings[J];
          if lBindings.IndexOf(lBinding) >= 0 then
            lParentNode.DeleteBinding(J);
        end;
      end;

      for I := fSpectrumConfigTree.NodeCount - 1 downto 0 do
        if lConfigNodes.IndexOf(fSpectrumConfigTree.Nodes[I]) >= 0 then
          fSpectrumConfigTree.DeleteNode(I);
      if (fRecorder <> nil) and (fRecorder.AlgorithmManager <> nil) then
      begin
        FreeAndNil(fRuntimeAlgorithmEditor);
        for I := lRuntimeAlgorithms.Count - 1 downto 0 do
          fRecorder.AlgorithmManager.RemoveAlgorithm(
            TRecorderAlgorithm(lRuntimeAlgorithms[I]));
        fRecorder.AlgorithmManager.SaveConfiguredAlgorithms;
      end;
    finally
      fAlgorithmsTree.Items.EndUpdate;
    end;
  finally
    lRuntimeAlgorithms.Free;
    lConfigNodes.Free;
    lBindings.Free;
  end;

  PopulateAlgorithmsTree;
end;

function TRecorderSettingsDialog.GetSettingsFromControls(
  const ACurrent: TRecorderSpectrumSettings): TRecorderSpectrumSettings;
var
  lInt: Integer;
begin
  Result := ACurrent;
  if (fAlgorithmFftSizeEdit <> nil) and
    TryStrToInt(Trim(fAlgorithmFftSizeEdit.Text), lInt) then
    Result.FFTSize := lInt;
  if (fAlgorithmOverlapEdit <> nil) and
    TryStrToInt(Trim(fAlgorithmOverlapEdit.Text), lInt) then
    Result.Overlap := lInt;
  if fAlgorithmSampleRateEdit <> nil then
    Result.SampleRateHz := ReadFloatEdit(fAlgorithmSampleRateEdit, Result.SampleRateHz);
  if (fAlgorithmAverageBlocksEdit <> nil) and
    TryStrToInt(Trim(fAlgorithmAverageBlocksEdit.Text), lInt) then
    Result.AverageBlockCount := lInt;
  if (fAlgorithmOverlapCombo <> nil) and (fAlgorithmOverlapCombo.ItemIndex >= 0) then
    Result.OverlapMode := TRecorderSpectrumOverlapMode(fAlgorithmOverlapCombo.ItemIndex);
  if (fAlgorithmWindowCombo <> nil) and (fAlgorithmWindowCombo.ItemIndex >= 0) then
    Result.WindowKind := TRecorderSpectrumWindowKind(fAlgorithmWindowCombo.ItemIndex);
  if fAlgorithmZeroPadCheck <> nil then
    Result.ZeroPad := fAlgorithmZeroPadCheck.Checked;
  if fAlgorithmAhCorrectionCheck <> nil then
    Result.AhCorrectionEnabled := fAlgorithmAhCorrectionCheck.Checked;
  if (fAlgorithmIntegrationGroup <> nil) and
    (fAlgorithmIntegrationGroup.ItemIndex >= 0) then
    Result.IntegrationMode := TRecorderSpectrumIntegrationMode(fAlgorithmIntegrationGroup.ItemIndex);
  Result.CalculateBandRms := fAlgorithmBandRmsCheck.Checked;
  Result.CalculateBandMaximum := fAlgorithmBandMaxCheck.Checked;
  Result.CalculateBandMaximumFrequency := fAlgorithmBandMaxFrequencyCheck.Checked;
  Result.WriteEstimatesToTags := fAlgorithmWriteEstimatesCheck.Checked;
  Result.ParallelChannels := fAlgorithmParallelChannelsCheck.Checked;
  Result.NormalizeMode := snmNone;
end;

procedure TRecorderSettingsDialog.UpdateConfigStr;
var
  lNode: TRecorderSpectrumConfigNode;
  lBinding: TRecorderSpectrumTagBinding;
  lSettings: TRecorderSpectrumSettings;
begin
  lNode := SelectedSpectrumConfigNode;
  if lNode = nil then
    Exit;
  lBinding := SelectedSpectrumBinding;
  if lBinding <> nil then
    lSettings := GetSettingsFromControls(lBinding.ResolveSettings(lNode.Settings))
  else
    lSettings := GetSettingsFromControls(lNode.Settings);
  if Cfg <> nil then
    Cfg.Text := lSettings.AsString;
end;

procedure TRecorderSettingsDialog.fAlgorithmsTreeKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_DELETE then
  begin
    DeleteSelectedAlgorithms;
    Key := 0;
  end;
end;

procedure TRecorderSettingsDialog.fCfgKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if Key = VK_RETURN then
  begin
    btnAlgorithmConfigClick(Sender);
    Key := 0;
  end;
end;

procedure TRecorderSettingsDialog.fAlgorithmFftSizeUpDownClick(Sender: TObject; Button: TUDBtnType);
  function NextPowerOfTwo(AValue: Integer): Integer;
  begin
    Result := 1;
    while Result <= AValue do
      Result := Result * 2;
  end;
  function PreviousPowerOfTwo(AValue: Integer): Integer;
  begin
    if AValue <= 2 then
    begin
      Result := 2;
      Exit;
    end;
    Result := 1;
    while Result < AValue do
      Result := Result * 2;
    Result := Result div 2;
  end;
  function IsPowerOfTwoVal(AValue: Integer): Boolean;
  begin
    Result := (AValue > 0) and ((AValue and (AValue - 1)) = 0);
  end;
var
  lVal: Integer;
begin
  if fAlgorithmFftSizeEdit = nil then
    Exit;

  if not TryStrToInt(Trim(fAlgorithmFftSizeEdit.Text), lVal) then
    lVal := 8192;

  if lVal < 2 then
    lVal := 2;

  if Button = btNext then
  begin
    if lVal < 1048576 then
    begin
      if not IsPowerOfTwoVal(lVal) then
        lVal := NextPowerOfTwo(lVal)
      else
        lVal := lVal * 2;
    end;
  end
  else
  begin
    if lVal > 2 then
    begin
      if not IsPowerOfTwoVal(lVal) then
        lVal := PreviousPowerOfTwo(lVal)
      else
        lVal := lVal div 2;
    end;
  end;

  fAlgorithmFftSizeEdit.Text := IntToStr(lVal);
  fAlgorithmFftParamChange(fAlgorithmFftSizeEdit);
end;

{ Marks signals already represented in registry. Name matches relink existing tags
  to the freshly reloaded source without creating duplicates. }
procedure TRecorderSettingsDialog.MarkSignalsFromRegistry;
begin
  if fSourceProbe <> nil then
    fSourceProbe.MarkSignalsFromRegistry;
end;


{ Создание или обновление каналов/тегов в реестре на основе выбранных сигналов Mera-файла }
procedure TRecorderSettingsDialog.CreateSelectedMeraTags;
var
  lSignal: TMeraSignalInfo;
  lTag: TRecorderTag;
  lSourceId: string;
  lTagName: string;
  I, J, lCount: Integer;

  function IsTagSelected(ATag: TRecorderTag): Boolean;
  var
    K: Integer;
    lSig: TMeraSignalInfo;
  begin
    Result := False;
    if ATag = nil then
      Exit;

    if (fRecorder <> nil) and SameText(ATag.SourceId, MeraSourceId(fSourceProbe.MeraFilePath)) then
    begin
      for K := 0 to fSourceProbe.GroupSignalCount(rsgMeraFile) - 1 do
      begin
        lSig := fSourceProbe.GroupSignal(rsgMeraFile, K);
        if (lSig <> nil) and SameText(lSig.Address, ATag.Address) then
        begin
          Result := lSig.Selected;
          Exit;
        end;
      end;
    end;

    if (fRecorder <> nil) and (Pos('MIC-140:', ATag.SourceId) = 1) then
    begin
      for K := 0 to fSourceProbe.GroupSignalCount(rsgMic140) - 1 do
      begin
        lSig := fSourceProbe.GroupSignal(rsgMic140, K);
        if (lSig <> nil) and SameText(lSig.FileName, ATag.SourceId) and SameMic140Address(lSig.Address, ATag.Address) then
        begin
          Result := lSig.Selected;
          Exit;
        end;
      end;
    end;

    if (fRecorder <> nil) and (Pos('MIC-185:', ATag.SourceId) = 1) then
    begin
      for K := 0 to fSourceProbe.GroupSignalCount(rsgMic185) - 1 do
      begin
        lSig := fSourceProbe.GroupSignal(rsgMic185, K);
        if (lSig <> nil) and SameText(lSig.FileName, ATag.SourceId) and
          RecorderMic185SameChannelAddress(lSig.Address, ATag.Address) then
        begin
          Result := lSig.Selected;
          Exit;
        end;
      end;
    end;

    if (fRecorder <> nil) and (Pos('MC-032:', ATag.SourceId) = 1) then
    begin
      for K := 0 to fSourceProbe.GroupSignalCount(rsgMcbus) - 1 do
      begin
        lSig := fSourceProbe.GroupSignal(rsgMcbus, K);
        if (lSig <> nil) and SameText(lSig.FileName, ATag.SourceId) and
          SameText(lSig.Address, ATag.Address) then
        begin
          Result := lSig.Selected;
          Exit;
        end;
      end;
    end;
  end;

  function UniqueTagName(const ABaseName: string): string;
  var
    lBase: string;
    lIndex: Integer;
  begin
    lBase := Trim(ABaseName);
    if lBase = '' then
      lBase := 'Tag';
    Result := lBase;
    lIndex := 2;
    while fRecorder.TagRegistry.FindByName(Result) <> nil do
    begin
      Result := Format('%s_%d', [lBase, lIndex]);
      Inc(lIndex);
    end;
  end;

  procedure CreateTagsFromGroup(AGroup: TRecorderSettingsSourceGroup);
  var
    J: Integer;
  begin
    if fRecorder = nil then
      Exit;
    for J := 0 to fSourceProbe.GroupSignalCount(AGroup) - 1 do
    begin
      lSignal := fSourceProbe.GroupSignal(AGroup, J);
      if (lSignal = nil) or (not lSignal.Selected) then
        Continue;

      lSourceId := SignalSourceId(lSignal);
      if lSourceId <> '' then
        fRecorder.TagRegistry.RegisterActiveSource(lSourceId);

      lTag := FindTagBySourceAddress(lSourceId, lSignal.Address);
      if lTag = nil then
      begin
        lTagName := MeraSignalToRecorderTagName(lSignal);
        lTag := fRecorder.TagRegistry.FindByName(lTagName);
        if (lTag <> nil) and (not SameText(lTag.SourceId, lSourceId)) then
        begin
          if RemoveDeletedSourceTagByName(lTagName) then
          begin
            lTag := nil;
          end
          else
          begin
            lTag := nil;
            lTagName := UniqueTagName(lTagName);
          end;
        end;
        if lTag = nil then
          lTag := fRecorder.TagRegistry.CreateTag(lTagName,
            Ceil(Math.Max(4096, lSignal.FrequencyHz)), AGroup = rsgMeraFile);
      end;

      ApplyMeraSignalToTag(lTag, lSignal);
      lTag.EnsureBufferCapacity(Ceil(Math.Max(4096, lSignal.FrequencyHz)));
    end;
  end;

begin
  if fRecorder.TagRegistry = nil then
    Exit;

  // Remove deselected tags
  for I := fRecorder.TagRegistry.TagCount - 1 downto 0 do
  begin
    lTag := fRecorder.TagRegistry.Tags[I];
    if SameText(lTag.SourceId, MeraSourceId(fSourceProbe.MeraFilePath)) or
      (Pos('MIC-140:', lTag.SourceId) = 1) or
      (Pos('MIC-185:', lTag.SourceId) = 1) or
      (Pos('MC-032:', lTag.SourceId) = 1) then
    begin
      if not IsTagSelected(lTag) then
        fRecorder.TagRegistry.RemoveTag(lTag);
    end;
  end;

  // Unregister active sources that have no tags left
  for I := fRecorder.TagRegistry.ActiveSourceCount - 1 downto 0 do
  begin
    lSourceId := fRecorder.TagRegistry.ActiveSourceIds[I];
    lCount := 0;
    for J := 0 to fRecorder.TagRegistry.TagCount - 1 do
      if SameText(fRecorder.TagRegistry.Tags[J].SourceId, lSourceId) then
        Inc(lCount);
    if lCount = 0 then
      fRecorder.TagRegistry.UnregisterActiveSource(lSourceId);
  end;

  if (fSourceProbe.MeraFilePath <> '') and (fRecorder <> nil) then
    fRecorder.TagRegistry.RegisterActiveSource(MeraSourceId(fSourceProbe.MeraFilePath));

  CreateTagsFromGroup(rsgMeraFile);
  CreateTagsFromGroup(rsgMic140);
  CreateTagsFromGroup(rsgMic185);
  CreateTagsFromGroup(rsgMcbus);
end;

function TRecorderSettingsDialog.FindMeraSignalByTagName(
  const ATagName: string): TMeraSignalInfo;
var
  I: Integer;
  lSignal: TMeraSignalInfo;
begin
  Result := nil;
  if fRecorder = nil then
    Exit;

  for I := 0 to fSourceProbe.GroupSignalCount(rsgMeraFile) - 1 do
  begin
    lSignal := fSourceProbe.GroupSignal(rsgMeraFile, I);
    if SameText(MeraSignalToRecorderTagName(lSignal), ATagName) then
      Exit(lSignal);
  end;
end;

function TRecorderSettingsDialog.FindMic140SignalBySourceAddress(
  const ASourceId, AAddress: string): TMeraSignalInfo;
var
  I: Integer;
  lSignal: TMeraSignalInfo;
begin
  Result := nil;
  if fRecorder = nil then
    Exit;
  for I := 0 to fSourceProbe.GroupSignalCount(rsgMic140) - 1 do
  begin
    lSignal := fSourceProbe.GroupSignal(rsgMic140, I);
    if SameText(lSignal.FileName, ASourceId) and SameText(lSignal.Address, AAddress) then
      Exit(lSignal);
  end;
end;

{ Возвращает Mera-сигнал по строке таблицы доступных каналов }
function TRecorderSettingsDialog.AvailableSignalByGridRow(ARow: Integer): TMeraSignalInfo;
begin
  Result := nil;
  if (fAvailableChannelSignals = nil) or (ARow < 1) or
    (ARow > fAvailableChannelSignals.Count) then
    Exit;
  Result := TMeraSignalInfo(fAvailableChannelSignals[ARow - 1]);
end;

{ Возвращает Mera-сигнал по строке таблицы доступных каналов }
function TRecorderSettingsDialog.SelectedSignalByGridRow(ARow: Integer): TMeraSignalInfo;
var
  I: Integer;
  lRow: Integer;
  lSignal: TMeraSignalInfo;
begin
  Result := nil;
  if (fRecorder = nil) or (ARow < 1) then
    Exit;

  lRow := 0;
  for I := 0 to fSourceProbe.GroupSignalCount(rsgMeraFile) - 1 do
  begin
    lSignal := fSourceProbe.GroupSignal(rsgMeraFile, I);
    if not SignalHasLinkedTag(lSignal) then
      Continue;
    Inc(lRow);
    if lRow = ARow then
      Exit(lSignal);
  end;
end;

{ Загрузка информации о сигналах из выбранного файла Mera }
procedure TRecorderSettingsDialog.LoadMeraFile(const AFileName: string);
begin
  if fRecorder = nil then
    Exit;
  fSourceProbe.LoadMeraFile(AFileName);
  fDataSourcesChanged := True;
  PopulateHardwareTree;
  PopulateChannelGrids;
end;


{ Обновление дерева аппаратной части при загрузке файлов Mera }
procedure TRecorderSettingsDialog.DeleteCurrentMeraSource;
var
  lSourceId: string;
begin
  if fSourceProbe.MeraFilePath = '' then
    Exit;

  if MessageDlg('Удаление источника данных',
    UTF8Encode('Удалить источник данных "') +
      ExtractFileName(fSourceProbe.MeraFilePath) + '"?',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;

  lSourceId := MeraSourceId(fSourceProbe.MeraFilePath);
  if fRecorder.TagRegistry <> nil then
  begin
    RecorderConfiguredDataSourcesRemove(fRecorder.TagRegistry, lSourceId);
    fRecorder.TagRegistry.UnregisterActiveSource(lSourceId);
    fRecorder.TagRegistry.DetachTagsBySourceId(lSourceId);
  end;

  fSourceProbe.MeraFilePath := '';
  fSourceProbe.MeraFolder := '';
  fSourceProbe.ClearGroup(rsgMeraFile);
  fDataSourcesChanged := True;
  PopulateHardwareTree;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.ReloadCurrentMeraSource;
begin
  if fRecorder = nil then
    Exit;
  if fSourceProbe.MeraFilePath = '' then
    Exit;
  if not FileExists(fSourceProbe.MeraFilePath) then
  begin
    MessageDlg('Перечитывание источника',
      UTF8Encode('Файл источника данных не найден: ') +
        fSourceProbe.MeraFilePath,
      mtWarning, [mbOK], 0);
    Exit;
  end;

  fSourceProbe.ReloadMeraFile;
  fDataSourcesChanged := True;
  PopulateHardwareTree;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.HardwareAddSourceClick(Sender: TObject);
var
  lButton: TButton;
  lCombo: TComboBox;
  lForm: TForm;
begin
  lForm := TForm.Create(Self);
  try
    lForm.Caption := 'Data source';
    lForm.Position := poOwnerFormCenter;
    lForm.BorderStyle := bsDialog;
    lForm.Width := 320;
    lForm.Height := 132;

    lCombo := TComboBox.Create(lForm);
    lCombo.Parent := lForm;
    lCombo.Left := 16;
    lCombo.Top := 16;
    lCombo.Width := 280;
    lCombo.Style := csDropDownList;
    lCombo.Items.Add('MIC-140');
    lCombo.Items.Add('MIC183/185');
    lCombo.Items.Add('MC-032');
    lCombo.Items.Add('PXI MX-248');
    lCombo.Items.Add('OPC UA');
    lCombo.Items.Add(CRecorderModbusModuleType);
    lCombo.Items.Add('SQL database');
    lCombo.Items.Add('Mera file');
    lCombo.ItemIndex := 0;

    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Left := 124;
    lButton.Top := 58;
    lButton.Width := 82;
    lButton.Height := 28;
    lButton.Caption := 'OK';
    lButton.Default := True;
    lButton.ModalResult := mrOk;

    lButton := TButton.Create(lForm);
    lButton.Parent := lForm;
    lButton.Left := 214;
    lButton.Top := 58;
    lButton.Width := 82;
    lButton.Height := 28;
    lButton.Caption := 'Cancel';
    lButton.Cancel := True;
    lButton.ModalResult := mrCancel;

    if lForm.ShowModal <> mrOk then
      Exit;
    if SameText(lCombo.Text, 'MIC-140') then
      AddMic140Source
    else if SameText(lCombo.Text, 'MIC183/185') then
      EditHardwareSource('', 'MIC183/185')
    else if SameText(lCombo.Text, 'MC-032') then
      EditMc032Source
    else if SameText(lCombo.Text, 'PXI MX-248') then
      EditHardwareSource('', 'PXI MX-248')
    else if SameText(lCombo.Text, 'OPC UA') then
      EditHardwareSource('', 'OPC UA')
    else if SameText(lCombo.Text, CRecorderModbusModuleType) then
      EditHardwareSource('', CRecorderModbusModuleType)
    else if SameText(lCombo.Text, 'SQL database') then
      EditSqlDataSource
    else
      btnDeviceAddClick(Sender);
  finally
    lForm.Free;
  end;
end;

procedure TRecorderSettingsDialog.NetworkTestClick(Sender: TObject);
var
  lElapsedMs: QWord;
  lErrorText: string;
  lHost: string;
  lPortValue: Integer;
  lSourcePort: Word;
  lStartedAt: QWord;
  lStream: TSocketStream;
  lTraceId: string;
  lSourceId: string;
  lUseLiveSession: Boolean;
begin
  if (cbNetworkInterface <> nil) and (cbNetworkInterface.ItemIndex >= 0) then
    SetRecorderNetworkBindAddress(RecorderNetworkAddressFromDisplay(
      cbNetworkInterface.Text));
  if not TryStrToInt(Trim(edNetworkTestPort.Text), lPortValue) or
     (lPortValue < 1) or (lPortValue > 65535) then
  begin
    lblNetworkTestResult.Caption := 'Некорректный порт';
    lblNetworkTestResult.Font.Color := clRed;
    Exit;
  end;
  Screen.Cursor := crHourGlass;
  lStartedAt := GetTickCount64;
  lSourceId := SelectedHardwareSourceId;
  if lSourceId = '' then
    lSourceId := Trim(edNetworkTestHost.Text) + ':' + IntToStr(lPortValue);
  lUseLiveSession :=
    (RecorderHardwareFindLiveDevice(lSourceId) <> nil) and
    (TryParseRecorderMic185SourceId(lSourceId, lHost, lSourcePort) or
     TryParseRecorderMic140SourceId(lSourceId, lHost, lSourcePort) or
     TryParseRecorderMc032SourceId(lSourceId, lHost, lSourcePort)) and
    SameText(Trim(lHost), Trim(edNetworkTestHost.Text)) and
    (lSourcePort = Word(lPortValue));
  lTraceId := RecorderMic185NewLifecycleTraceId('tcp-ping');
  RecorderMic185LifecycleLog(lTraceId, lSourceId, 'tcp-ping', 'BEGIN',
    Format('endpoint=%s:%d bind=%s timeout_ms=1500 live_session=%s',
      [Trim(edNetworkTestHost.Text), lPortValue, RecorderNetworkBindAddress,
       BoolToStr(lUseLiveSession, True)]));
  lStream := nil;
  try
    if (lUseLiveSession and
        RecorderHardwareTestSourceLink(lSourceId, lErrorText)) or
       ((not lUseLiveSession) and
        RecorderOpenBoundTcpStream(Trim(edNetworkTestHost.Text),
          Word(lPortValue), 1500, lStream, lErrorText)) then
    begin
      lElapsedMs := GetTickCount64 - lStartedAt;
      lblNetworkTestResult.Caption := Format('Связь есть, %d мс', [lElapsedMs]);
      lblNetworkTestResult.Font.Color := clGreen;
      RecorderMic185LifecycleLog(lTraceId, lSourceId, 'tcp-ping', 'OK', '',
        lElapsedMs);
    end
    else
    begin
      lblNetworkTestResult.Caption := UTF8Encode('Нет связи: ') + lErrorText;
      lblNetworkTestResult.Font.Color := clRed;
      RecorderMic185LifecycleLog(lTraceId, lSourceId, 'tcp-ping', 'FAIL',
        lErrorText, GetTickCount64 - lStartedAt);
    end;
  finally
    lStream.Free;
    Screen.Cursor := crDefault;
  end;
end;

procedure TRecorderSettingsDialog.HardwareSearchClick(Sender: TObject);
var
  lFoundHosts: TStringList;
  lBroadcastHosts: TStringList;
  lBroadcastIps: TStringList;
  lCandidateHosts: TStringList;
  lOpenHosts: TStringList;
  lConfiguredIds: TStringList;
  lSeenIds: TStringList;
  lDialog: TRecorderDeviceSearchDialog;
  lDevice: TRecorderDiscoveredDevice;
  lMc032: TMc032Device;
  lSourceId: string;
  lHost: string;
  lVersion: string;
  lError: string;
  lDisplay: string;
  lBroadcastValue: string;
  lBroadcastKind: string;
  lBroadcastSerial: string;
  lProbeKind: string;
  lProbeSerial: string;
  lMx248Devices: TPxiMx248DiscoveredDevices;
  lMx248Result: TRcOperationResult;
  lBroadcastThread: TRecorderHardwareBroadcastSearchThread;
  lSerial: LongWord;
  lPort: Word;
  lUsePingSearch: Boolean;
  lUseTcpRecovery: Boolean;
  I, lIndex: Integer;
  lSearchStartedAt, lStageStartedAt: QWord;

  function TrySourceHost(const ASourceId: string; out AHost: string): Boolean;
  var
    lHost: string;
    lSourcePort: Word;
  begin
    Result := TryParseRecorderMic140SourceId(ASourceId, lHost, lSourcePort) or
      TryParseRecorderMic185SourceId(ASourceId, lHost, lSourcePort) or
      TryParseRecorderMc032SourceId(ASourceId, lHost, lSourcePort);
    if Result then
      AHost := Trim(lHost)
    else
      AHost := '';
  end;

  function TryConfiguredSourceHost(const ASourceId: string;
    out AHost: string): Boolean;
  var
    lHost: string;
    lSourcePort: Word;
  begin
    Result := (fRecorder <> nil) and (fRecorder.TagRegistry <> nil) and
      RecorderMic140ResolveEndpoint(fRecorder.TagRegistry, ASourceId, lHost,
        lSourcePort);
    if not Result then
      Result := TrySourceHost(ASourceId, lHost);
    if Result then
      AHost := Trim(lHost)
    else
      AHost := '';
  end;

  function TryExtractIPv4Host(const AText: string; out AHost: string): Boolean;
  var
    I, lStart, lEnd, lDotCount: Integer;
    lToken: string;
    lParts: TStringList;
    lOctet: Integer;
  begin
    Result := False;
    AHost := '';
    I := 1;
    while I <= Length(AText) do
    begin
      while (I <= Length(AText)) and
        (not CharInSet(AText[I], ['0'..'9'])) do
        Inc(I);
      lStart := I;
      while (I <= Length(AText)) and
        CharInSet(AText[I], ['0'..'9', '.']) do
        Inc(I);
      lEnd := I - 1;
      if lEnd < lStart then
        Continue;
      lToken := Copy(AText, lStart, lEnd - lStart + 1);
      lDotCount := 0;
      for lStart := 1 to Length(lToken) do
        if lToken[lStart] = '.' then
          Inc(lDotCount);
      if lDotCount <> 3 then
        Continue;
      lParts := TStringList.Create;
      try
        lParts.StrictDelimiter := True;
        lParts.Delimiter := '.';
        lParts.DelimitedText := lToken;
        if lParts.Count <> 4 then
          Continue;
        for lStart := 0 to lParts.Count - 1 do
          if (Trim(lParts[lStart]) = '') or
            (not TryStrToInt(Trim(lParts[lStart]), lOctet)) or
            (lOctet < 0) or (lOctet > 255) then
            Exit(False);
        AHost := lToken;
        Exit(True);
      finally
        lParts.Free;
      end;
    end;
  end;

  function SourceHostMatches(const ASourceId, AHost: string): Boolean;
  var
    lConfiguredHost: string;
  begin
    Result := TryConfiguredSourceHost(ASourceId, lConfiguredHost) and
      SameText(lConfiguredHost, AHost);
  end;

  function HardwareTreeContainsHost(const AHost: string): Boolean;
  var
    I: Integer;
    lNodeHost: string;
    lNodeSourceId: string;
  begin
    Result := False;
    if fHardwareTree = nil then
      Exit;
    for I := 0 to fHardwareTree.Items.Count - 1 do
    begin
      lNodeSourceId := RecorderHardwareTreeSourceId(fHardwareTree.Items[I]);
      if SourceHostMatches(lNodeSourceId, AHost) then
        Exit(True);
      if TryExtractIPv4Host(fHardwareTree.Items[I].Text, lNodeHost) and
        SameText(lNodeHost, AHost) then
        Exit(True);
    end;
  end;

  function IsConfigured(const ASourceId: string): Boolean;
  var
    lFoundHost: string;
    J: Integer;
  begin
    Result := False;
    if (fRecorder = nil) or (fRecorder.TagRegistry = nil) or
      (Trim(ASourceId) = '') then
      Exit;
    if RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry, ASourceId) <> nil then
      Exit(True);
    if not TrySourceHost(ASourceId, lFoundHost) then
      Exit;
    for J := 0 to lConfiguredIds.Count - 1 do
      if SourceHostMatches(lConfiguredIds[J], lFoundHost) then
        Exit(True);
    Result := HardwareTreeContainsHost(lFoundHost);
  end;

  function SeenHost(const AHost: string): Boolean;
  var
    J: Integer;
    lSeenHost: string;
  begin
    Result := False;
    for J := 0 to lSeenIds.Count - 1 do
      if TrySourceHost(lSeenIds[J], lSeenHost) and
        SameText(lSeenHost, AHost) then
        Exit(True);
  end;

  procedure AddFound(const ADeviceType, ASourceId, ADisplayText: string;
    ASerialNumber: LongWord = 0);
  var
    lConfigured: Boolean;
  begin
    if (Trim(ASourceId) = '') or (lSeenIds.IndexOf(ASourceId) >= 0) then
      Exit;
    lSeenIds.Add(ASourceId);
    lConfigured := IsConfigured(ASourceId);
    lDisplay := ADisplayText;
    if lConfigured then
      lDisplay := lDisplay + UTF8Encode('  (уже добавлено)');
    lDialog.AddDevice(ADeviceType, ASourceId, lDisplay, lConfigured,
      ASerialNumber);
  end;

  procedure AddLiveConfiguredMic185;
  var
    J: Integer;
    lLiveHost: string;
    lLivePort: Word;
    lLiveSerial: LongWord;
    lLiveVersion: string;
    lAcquiring: Boolean;
    lLiveDisplay: string;
    lAddedBefore: Integer;
  begin
    lAddedBefore := lDialog.DeviceCount;
    for J := 0 to lConfiguredIds.Count - 1 do
    begin
      if not TryParseRecorderMic185SourceId(lConfiguredIds[J], lLiveHost,
        lLivePort) then
        Continue;
      if not RecorderMic185TryGetLiveDeviceInfo(lLiveHost, lLivePort,
        lLiveSerial, lLiveVersion, lAcquiring) then
        Continue;

      lLiveDisplay := Format('MIC183/185 - %s:%d',
        [lLiveHost, lLivePort]);
      if lLiveSerial <> 0 then
        lLiveDisplay := lLiveDisplay + Format(', SN=%d', [lLiveSerial]);
      if lLiveVersion <> '' then
        lLiveDisplay := lLiveDisplay + ', ' + lLiveVersion;
      AddFound('MIC183/185', lConfiguredIds[J], lLiveDisplay, lLiveSerial);
    end;
    RecorderDebugLog(Format(
      '[HardwareSearch] live configured MIC183/185: %d device(s)',
      [lDialog.DeviceCount - lAddedBefore]));
  end;

  function ProbeMic185(const AHost: string; APort: Word;
    ATimeoutMs: Cardinal): Boolean;
  begin
    Result := RecorderMic185ReadDeviceInfo(AHost, APort, lSerial, lVersion,
      lError, ATimeoutMs);
    if not Result then Exit;
    lSourceId := RecorderMic185SourceId(AHost, APort);
    lDisplay := Format('MIC183/185 — %s:%d', [AHost, APort]);
    if lSerial <> 0 then
      lDisplay := lDisplay + Format(', SN=%d', [lSerial]);
    if lVersion <> '' then
      lDisplay := lDisplay + ', ' + lVersion;
    AddFound('MIC183/185', lSourceId, lDisplay, lSerial);
  end;

  function ProbeMic140(const AHost: string; APort: Word;
    ATimeoutMs: Cardinal): Boolean;
  var
    lMic140Serial: Integer;
    lDevSubRev: Integer;
    lMic140Version: string;
  begin
    Result := RecorderMic140QueryDeviceInfoWithTimeout(AHost, APort,
      lMic140Serial, lMic140Version, lDevSubRev, ATimeoutMs);
    if not Result then
      Exit;

    lDisplay := Format('MIC-140 - %s:%d', [AHost, APort]);
    if lMic140Serial <> 0 then
      lDisplay := lDisplay + Format(', SN=%d', [lMic140Serial]);
    if lMic140Version <> '' then
      lDisplay := lDisplay + ', ' + lMic140Version;
    AddFound('MIC-140', RecorderMic140SourceId(AHost, APort), lDisplay,
      LongWord(lMic140Serial));
  end;

  function ProbeMc032(const AHost: string; APort: Word;
    ATimeoutMs: Cardinal): Boolean;
  var
    lMc032Serial: LongWord;
    lMc032Display: string;
  begin
    lMc032.Host := AHost;
    lMc032.Port := APort;
    lMc032.TimeoutMs := ATimeoutMs;
    { TryConnect reads the controller BIOS (CMD_REPLY), which identifies the
      MC-032 and provides its serial number.  TEST_LOAD is a load-path test and
      is unnecessary for discovery after a valid BIOS reply. }
    Result := lMc032.TryConnect(lError);
    try
      if not Result then
        Exit;
      lMc032Serial := lMc032.Bios.DevSerNo;
      lMc032Display := Format('MC-032 / MIC-200 - %s:%d', [AHost, APort]);
      if lMc032Serial <> 0 then
        lMc032Display := lMc032Display + Format(', SN=%d', [lMc032Serial]);
      AddFound('MC-032', RecorderMc032SourceId(AHost, APort),
        lMc032Display, lMc032Serial);
    finally
      lMc032.ForceDisconnect(False);
    end;
  end;
begin
  lSearchStartedAt := GetTickCount64;
  RecorderSetNetworkDebugLogFile(ExtractFilePath(ParamStr(0)) +
    'hardware-search-ui.log');
  lUsePingSearch := (fHardwareSearchPingCheck <> nil) and
    fHardwareSearchPingCheck.Checked;
  { Автопоиск должен использовать текущее значение списка, даже если
    пользователь ещё не нажал «Применить». }
  if (cbNetworkInterface <> nil) and (cbNetworkInterface.ItemIndex >= 0) then
    SetRecorderNetworkBindAddress(RecorderNetworkAddressFromDisplay(
      cbNetworkInterface.Text));
  RecorderClearDiscoveryHints;
  if edNetworkTestHost <> nil then
    RecorderAddDiscoveryHintIPv4(Trim(edNetworkTestHost.Text));
  lFoundHosts := TStringList.Create;
  lBroadcastHosts := TStringList.Create;
  lBroadcastIps := TStringList.Create;
  lCandidateHosts := TStringList.Create;
  lOpenHosts := TStringList.Create;
  lConfiguredIds := TStringList.Create;
  lSeenIds := TStringList.Create;
  lDialog := TRecorderDeviceSearchDialog.Create(Self);
  lMc032 := TMc032Device.Create;
  try
    lSeenIds.CaseSensitive := False;
    lSeenIds.Sorted := True;
    lSeenIds.Duplicates := dupIgnore;
    lCandidateHosts.CaseSensitive := False;
    lCandidateHosts.Sorted := True;
    lCandidateHosts.Duplicates := dupIgnore;
    if (fRecorder <> nil) and (fRecorder.TagRegistry <> nil) then
      RecorderEnumerateConfiguredSourceIds(fRecorder.TagRegistry,
        lConfiguredIds, True);

    { A single-client MIC-185 may stop answering discovery while RecorderLnx
      owns its working session. Reuse the confirmed live device so the search
      dialog does not lose hardware that is already connected. }
    AddLiveConfiguredMic185;

    Screen.Cursor := crHourGlass;
    try
      { PXI discovery is local to the Windows host and only enumerates DevAPI
        routes. It does not open, initialize, or configure a board. }
      lStageStartedAt := GetTickCount64;
      lMx248Result := RecorderDiscoverPxiMx248Responsive(lMx248Devices);
      if lMx248Result.IsSuccess then
      begin
        for I := 0 to High(lMx248Devices) do
        begin
          lDisplay := Format('MX-248 — %s, SN=%d, шасси=%d, слот=%d',
            [lMx248Devices[I].DeviceName, lMx248Devices[I].SerialNumber,
             lMx248Devices[I].Chassis, lMx248Devices[I].Slot]);
          AddFound(CRcMx248ModuleType,
            RcMx248SourceId(lMx248Devices[I].Chassis,
              lMx248Devices[I].Slot), lDisplay,
            lMx248Devices[I].SerialNumber);
        end;
        RecorderDebugLog(Format('[HardwareSearch] PXI MX-248: %d device(s), %d ms',
          [Length(lMx248Devices), GetTickCount64 - lStageStartedAt]));
      end
      else
        RecorderDebugLog(Format('[HardwareSearch] PXI MX-248 failed: %s: %s',
          [lMx248Result.Stage, lMx248Result.MessageText]));

      { Штатные broadcast-ответы уже содержат тип прибора. Такие устройства
        добавляем сразу и повторный TestLink для них не выполняем. }
      { Обычная кнопка должна оставаться быстрой: ищем MIC по broadcast.
        Медленный ARP/TCP-проход включается только галочкой Ping. }
      lStageStartedAt := GetTickCount64;
      lBroadcastThread := TRecorderHardwareBroadcastSearchThread.Create(1800);
      try
        lBroadcastThread.Start;
        lBroadcastThread.WaitFor;
        lBroadcastHosts.Assign(lBroadcastThread.FoundHosts);
        if lBroadcastThread.ErrorText <> '' then
          RecorderDebugLog('[HardwareSearch] broadcast thread error: ' +
            lBroadcastThread.ErrorText);
      finally
        lBroadcastThread.Free;
      end;
      RecorderDebugLog(Format('[HardwareSearch] broadcast: %d device(s), %d ms',
        [lBroadcastHosts.Count, GetTickCount64 - lStageStartedAt]));
      if lBroadcastHosts.Count = 0 then
        RecorderDebugLog('[HardwareSearch] broadcast found no MIC devices; external helper is not used by UI');
      for I := 0 to lBroadcastHosts.Count - 1 do
      begin
        lHost := lBroadcastHosts.Names[I];
        lBroadcastValue := lBroadcastHosts.ValueFromIndex[I];
        lBroadcastKind := Copy2SymbDel(lBroadcastValue, '|');
        lBroadcastSerial := lBroadcastValue;
        lBroadcastIps.Add(lHost);
        if SameText(lBroadcastKind, 'MIC183/185') and
          TryStrToInt(lBroadcastSerial, lIndex) and (lIndex > 0) then
          RecorderMic185RuntimeUpdateInfo(lHost, 4000, LongWord(lIndex), 0);
        lDisplay := Format('%s - %s:%d', [lBroadcastKind, lHost, 4000]);
        if lBroadcastSerial <> '' then
          lDisplay := lDisplay + ', SN=' + lBroadcastSerial;
        if SameText(lBroadcastKind, 'MIC-140') then
          AddFound('MIC-140', RecorderMic140SourceId(lHost, 4000), lDisplay,
            LongWord(StrToIntDef(lBroadcastSerial, 0)))
        else if SameText(lBroadcastKind, 'MIC183/185') then
          AddFound('MIC183/185', RecorderMic185SourceId(lHost, 4000), lDisplay,
            LongWord(StrToIntDef(lBroadcastSerial, 0)));
      end;

      if (edNetworkTestHost <> nil) and (Trim(edNetworkTestHost.Text) <> '') and
        (not SeenHost(Trim(edNetworkTestHost.Text))) and
        RecorderProbeMeraLegacyHost(Trim(edNetworkTestHost.Text), lProbeKind,
          lProbeSerial, 600) then
      begin
        lHost := Trim(edNetworkTestHost.Text);
        lDisplay := Format('%s - %s:%d', [lProbeKind, lHost, 4000]);
        if lProbeSerial <> '' then
          lDisplay := lDisplay + ', SN=' + lProbeSerial;
        RecorderDebugLog('[HardwareSearch] directed legacy probe found ' +
          lDisplay);
        if SameText(lProbeKind, 'MIC-140') then
          AddFound('MIC-140', RecorderMic140SourceId(lHost, 4000), lDisplay,
            LongWord(StrToIntDef(lProbeSerial, 0)))
        else if SameText(lProbeKind, 'MIC183/185') then
          AddFound('MIC183/185', RecorderMic185SourceId(lHost, 4000), lDisplay,
            LongWord(StrToIntDef(lProbeSerial, 0)));
      end;
      if (edNetworkTestHost <> nil) and (Trim(edNetworkTestHost.Text) <> '') and
        (not SeenHost(Trim(edNetworkTestHost.Text))) then
      begin
        lHost := Trim(edNetworkTestHost.Text);
        RecorderDebugLog('[HardwareSearch] directed TCP protocol probe for ' +
          lHost);
        if not ProbeMic140(lHost, MIC140DefaultPort, 700) then
          ProbeMic185(lHost, 4000, 700);
      end;

      lUseTcpRecovery := lUsePingSearch;
      if lUsePingSearch then
        RecorderDebugLog('[HardwareSearch] Ping scan enabled; ARP/TCP probes will run')
      else
        RecorderDebugLog('[HardwareSearch] ARP/TCP scan skipped: Ping is off');

      lCandidateHosts.Clear;
      lOpenHosts.Clear;
      if lUsePingSearch then
      begin
        for I := 0 to lConfiguredIds.Count - 1 do
          if TryParseRecorderMc032SourceId(lConfiguredIds[I], lHost, lPort) then
            lCandidateHosts.Add(lHost);
        { MIC-200 is an MC-032 controller with MC-201 modules.  It does not
          answer the MIC broadcast, and an unused address is absent from the
          ARP cache.  Ping mode therefore explicitly checks the production
          default MC-032 subnet before doing the protocol TEST_LOAD below. }
        for I := 1 to 254 do
          lCandidateHosts.Add(CMc201DefaultDiscoverySubnet + IntToStr(I));
      end;

      { Резервный поиск использует настоящую маску выбранного адаптера.
        TCP-порт проверяется пакетами потоков; тяжелый протокольный TestLink
        выполняется только для узлов, у которых порт 4000 действительно открыт. }
      if lUseTcpRecovery then
      begin
      RecorderEnumerateArpIPv4(lFoundHosts);
      lCandidateHosts.AddStrings(lFoundHosts);
      for I := 0 to lBroadcastIps.Count - 1 do
      begin
        lIndex := lCandidateHosts.IndexOf(lBroadcastIps[I]);
        if lIndex >= 0 then lCandidateHosts.Delete(lIndex);
      end;
      lStageStartedAt := GetTickCount64;
      RecorderFindOpenTcpHosts(lCandidateHosts, lOpenHosts, 4000, 35);
      RecorderDebugLog(Format('[HardwareSearch] TCP/MC-032 scan: %d candidate(s), '+
        '%d open, %d ms', [lCandidateHosts.Count, lOpenHosts.Count,
        GetTickCount64 - lStageStartedAt]));

      lStageStartedAt := GetTickCount64;
      for I := 0 to lOpenHosts.Count - 1 do
      begin
        lHost := lOpenHosts[I];
        if ProbeMic185(lHost, MIC185DefaultPort, 500) then
        begin
          Application.ProcessMessages;
          Continue;
        end;
        if ProbeMic140(lHost, MIC140DefaultPort, 500) then
        begin
          Application.ProcessMessages;
          Continue;
        end;
        if lUsePingSearch then
          ProbeMc032(lHost, 4000, 700);
        Application.ProcessMessages;
      end;
      RecorderDebugLog(Format('[HardwareSearch] TCP/Ping identification: '+
        '%d host(s), %d ms', [lOpenHosts.Count,
        GetTickCount64 - lStageStartedAt]));
      end
      else
        RecorderDebugLog('[HardwareSearch] ARP/TCP recovery skipped');
    finally
      Screen.Cursor := crDefault;
    end;

    if lDialog.DeviceCount = 0 then
    begin
      MessageDlg('Автопоиск', 'Поддерживаемые устройства не найдены.',
        mtWarning, [mbOK], 0);
      Exit;
    end;

    if lDialog.ShowModal <> mrOk then
      Exit;
    lStageStartedAt := GetTickCount64;
    for I := 0 to lDialog.DeviceCount - 1 do
    begin
      if not lDialog.DeviceChecked(I) then
        Continue;
      lDevice := lDialog.DeviceAt(I);
      { Подтверждение общего списка означает добавление выбранных источников.
        Настроечные диалоги здесь не открываем: их пользователь вызывает позже
        кнопкой свойств или двойным щелчком по конкретному устройству. }
      if SameText(lDevice.DeviceType, 'MIC-140') then
        RecorderConfiguredDataSourcesEnsure(fRecorder.TagRegistry,
          lDevice.SourceId, 'MIC-140', MIC140DefaultPollFrequencyHz)
      else if SameText(lDevice.DeviceType, 'MIC183/185') then
      begin
        RecorderConfiguredDataSourcesEnsure(fRecorder.TagRegistry,
          lDevice.SourceId, 'MIC183/185', MIC185DefaultPollFrequencyHz);
        RecorderMic185SetKnownIdentity(fRecorder.TagRegistry, lDevice.SourceId,
          lDevice.SerialNumber, 0);
      end
      else if SameText(lDevice.DeviceType, 'MC-032') then
        RecorderConfiguredDataSourcesEnsure(fRecorder.TagRegistry,
          lDevice.SourceId, 'MC-032', 0)
      else if SameText(lDevice.DeviceType, CRcMx248ModuleType) then
        RecorderConfiguredDataSourcesEnsure(fRecorder.TagRegistry,
          lDevice.SourceId, CRcMx248ModuleType, 0)
      else
        Continue;
      { Broadcast/protocol discovery already proved that this endpoint is alive.
        Do not immediately repeat TestLink while merely adding its config. }
      if SameText(lDevice.DeviceType, 'MIC-140') and
        (lDevice.SerialNumber <> 0) then
        RecorderMic140SetDeviceSerialForSource(fRecorder.TagRegistry,
          lDevice.SourceId, Integer(lDevice.SerialNumber));
      RecorderHardwareClearSourceOffline(lDevice.SourceId);
      ApplyConfiguredSourceChange('', lDevice.SourceId, False);
    end;
    PopulateHardwareTree;
    PopulateChannelGrids;
    if fSelectedChannelsGrid <> nil then
      fSelectedChannelsGrid.Invalidate;
    RecorderDebugLog(Format('[HardwareSearch] batch add/UI refresh: %d ms; '+
      'total search dialog cycle: %d ms', [GetTickCount64 - lStageStartedAt,
      GetTickCount64 - lSearchStartedAt]));
  finally
    lMc032.Free;
    lDialog.Free;
    lSeenIds.Free;
    lConfiguredIds.Free;
    lOpenHosts.Free;
    lCandidateHosts.Free;
    lBroadcastIps.Free;
    lBroadcastHosts.Free;
    lFoundHosts.Free;
  end;
end;

procedure TRecorderSettingsDialog.AddMic140Source(const APresetHost: string);
var
  lSourceId: string;
begin
  if APresetHost <> '' then
    lSourceId := RecorderMic140SourceId(APresetHost, MIC140DefaultPort)
  else
    lSourceId := '';
  EditHardwareSource(lSourceId, 'MIC-140');
end;

function TRecorderSettingsDialog.SelectedHardwareSourceId: string;
var
  lNode: TTreeNode;
begin
  Result := '';
  if fHardwareTree = nil then
    Exit;
  lNode := fHardwareTree.Selected;
  while lNode <> nil do
  begin
    Result := RecorderHardwareTreeSourceId(lNode);
    if Result <> '' then
      Exit;
    lNode := lNode.Parent;
  end;
end;

function TRecorderSettingsDialog.TryGetOpcUaNetworkEndpoint(
  const ASourceId: string; out AHost: string; out APort: Word): Boolean;
var
  lConfig: TRecorderConfiguredDataSource;
  lError, lEndpoint, lPortText: string;
  lOpcConfig: TRecorderOpcUaConfig;
  lPort: Integer;
  lSeparator, lSlash: Integer;
begin
  Result := False;
  AHost := '';
  APort := 0;
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then Exit;
  lConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry,
    ASourceId);
  if (lConfig = nil) or not RecorderIsOpcUaSource(ASourceId,
    lConfig.ModuleType) then Exit;
  lOpcConfig := TRecorderOpcUaConfig.Create;
  try
    if not lOpcConfig.LoadJson(lConfig.SpecificConfigText, lError) then Exit;
    lEndpoint := Trim(lOpcConfig.Endpoint);
  finally
    lOpcConfig.Free;
  end;
  if Pos('opc.tcp://', LowerCase(lEndpoint)) <> 1 then Exit;
  Delete(lEndpoint, 1, Length('opc.tcp://'));
  lSlash := Pos('/', lEndpoint);
  if lSlash > 0 then lEndpoint := Copy(lEndpoint, 1, lSlash - 1);
  lSeparator := LastDelimiter(':', lEndpoint);
  if lSeparator > 0 then
  begin
    AHost := Copy(lEndpoint, 1, lSeparator - 1);
    lPortText := Copy(lEndpoint, lSeparator + 1, MaxInt);
    if not TryStrToInt(lPortText, lPort) or (lPort < 1) or
      (lPort > 65535) then Exit;
    APort := Word(lPort);
  end
  else
  begin
    AHost := lEndpoint;
    APort := 4840;
  end;
  Result := Trim(AHost) <> '';
end;

procedure TRecorderSettingsDialog.EditHardwareSource(const ASourceId: string;
  const AModuleTypeHint: string);
var
  lNewSourceId: string;
begin
  if fRecorder = nil then
    Exit;
  if SameText(AModuleTypeHint, 'MC-032') or
    (Pos('MC-032: ', ASourceId) = 1) then
  begin
    EditMc032Source(ASourceId);
    Exit;
  end;
  if SameText(AModuleTypeHint, CRecorderSqlSourceModuleType) or
    SameText(ASourceId, CRecorderSqlSourceId) then
  begin
    EditSqlDataSource;
    Exit;
  end;
  if RecorderIsVirtualTagSource(ASourceId) then
  begin
    EditMeraFileSource(ASourceId);
    Exit;
  end;
  SyncMeraFilesPathFromUi;
  if not RecorderEditConfiguredDataSource(Self, fRecorder.TagRegistry, ASourceId,
    lNewSourceId, AModuleTypeHint, fRecorder.DataSources) then
    Exit;
  ApplyConfiguredSourceChange(ASourceId, lNewSourceId);
end;

procedure TRecorderSettingsDialog.EditSqlDataSource;
var
  lConnectionError: string;
  lConfigFileName: string;
  lDialogAccepted: Boolean;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) or
    (fRecorder.SqlDbManager = nil) then Exit;
  lConfigFileName := fRecorder.SqlDbManager.ConfigFileName;
  lDialogAccepted := ShowRecorderSqlDataSourceSettings(Self, lConfigFileName,
    fRecorder.TagRegistry, lConnectionError);
  if lConnectionError <> '' then
    RecorderHardwareMarkSourceOffline(CRecorderSqlSourceId, lConnectionError)
  else
    RecorderHardwareClearSourceOffline(CRecorderSqlSourceId);
  PopulateHardwareTree;
  if not lDialogAccepted then Exit;
  fRecorder.SqlDbManager.Configure(lConfigFileName);
  ApplyConfiguredSourceChange(CRecorderSqlSourceId, CRecorderSqlSourceId);
end;

function TRecorderSettingsDialog.SelectedSpectrumBinding:
  TRecorderSpectrumTagBinding;
begin
  Result := nil;
  if (fAlgorithmsTree <> nil) and (fAlgorithmsTree.Selected <> nil) and
    (TObject(fAlgorithmsTree.Selected.Data) is TRecorderSpectrumTagBinding) then
    Result := TRecorderSpectrumTagBinding(fAlgorithmsTree.Selected.Data);
end;

procedure TRecorderSettingsDialog.EditMc032Source(const ASourceId: string);
var
  lConfig: TRecorderConfiguredDataSource;
  lInitialConfigText: string;
  lModulesText: string;
  lNewSourceId: string;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;
  lInitialConfigText := '';
  lConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry, ASourceId);
  if lConfig <> nil then
    lInitialConfigText := lConfig.SpecificConfigText;
  if not ShowRecorderMc032SettingsDialog(Self, ASourceId, lInitialConfigText, lNewSourceId,
    lModulesText) then
    Exit;
  if (ASourceId <> '') and not SameText(ASourceId, lNewSourceId) then
    RecorderConfiguredDataSourcesRemove(fRecorder.TagRegistry, ASourceId);
  lConfig := RecorderConfiguredDataSourcesEnsure(fRecorder.TagRegistry,
    lNewSourceId, 'MC-032', 0);
  if lConfig <> nil then
    lConfig.SpecificConfigText := lModulesText;
  fRecorder.TagRegistry.RegisterActiveSource(lNewSourceId);
  ApplyConfiguredSourceChange(ASourceId, lNewSourceId);
end;

procedure TRecorderSettingsDialog.EditMeraFileSource(const ASourceId: string);
var
  lDialog: TOpenDialog;
  lOldSourceId, lNewSourceId: string;
  I: Integer;
  lPath: string;
  lTag: TRecorderTag;
begin
  lPath := RecorderMeraFileTagSourcePath(ASourceId);
  if lPath <> '' then
    fSourceProbe.MeraFilePath := lPath
  else if fSourceProbe.MeraFilePath = '' then
    Exit;

  lDialog := TOpenDialog.Create(Self);
  try
    lDialog.Title := 'Выберите файл Mera';
    lDialog.Filter := 'Mera file (*.mera)|*.mera|All files (*.*)|*.*';
    lDialog.InitialDir := ExtractFilePath(fSourceProbe.MeraFilePath);
    lDialog.FileName := ExtractFileName(fSourceProbe.MeraFilePath);
    if not lDialog.Execute then
      Exit;

    lOldSourceId := MeraSourceId(fSourceProbe.MeraFilePath);
    fSourceProbe.MeraFilePath := lDialog.FileName;
    fSourceProbe.MeraFolder := ExtractFilePath(lDialog.FileName);
    lNewSourceId := MeraSourceId(fSourceProbe.MeraFilePath);

    if fRecorder.TagRegistry <> nil then
    begin
      RecorderConfiguredDataSourcesRemove(fRecorder.TagRegistry, lOldSourceId);
      RecorderConfiguredDataSourcesEnsure(fRecorder.TagRegistry, lNewSourceId,
        'MC-201', 0);
      fRecorder.TagRegistry.RegisterActiveSource(lNewSourceId);
      for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
      begin
        lTag := fRecorder.TagRegistry.Tags[I];
        if SameText(lTag.SourceId, lOldSourceId) then
          lTag.SourceId := lNewSourceId;
      end;
    end;

    if FileExists(fSourceProbe.MeraFilePath) then
      fSourceProbe.LoadMeraFile(fSourceProbe.MeraFilePath)
    else
      fSourceProbe.ClearGroup(rsgMeraFile);
    fDataSourcesChanged := True;

    PopulateHardwareTree;
    PopulateChannelGrids;
  finally
    lDialog.Free;
  end;
end;

procedure TRecorderSettingsDialog.ApplyConfiguredSourceChange(
  const AOldSourceId, ANewSourceId: string; ARefreshUi: Boolean);
var
  I: Integer;
  lConfig: TRecorderMic140SourceConfig;
  lHost: string;
  lMxChassis: Integer;
  lMxSlot: Integer;
  lPort: Word;
  lSourceConfig: TRecorderConfiguredDataSource;
  lTag: TRecorderTag;
begin
  if fRecorder.TagRegistry = nil then
    Exit;
  fDataSourcesChanged := True;

  if TryParseRecorderMic140SourceId(ANewSourceId, lHost, lPort) then
  begin
    if (AOldSourceId <> '') and (not SameText(AOldSourceId, ANewSourceId)) then
      RecorderMic140RekeySourceId(fRecorder.TagRegistry, AOldSourceId, ANewSourceId);
    lConfig := FindRecorderMic140DeviceConfig(fRecorder.TagRegistry, ANewSourceId);
    if lConfig <> nil then
    begin
      if Trim(lConfig.Host) = '' then
        lConfig.Host := lHost;
      if lConfig.Port = 0 then
        lConfig.Port := lPort;
      fSourceProbe.BuildMic140(ANewSourceId, lConfig.ChannelCount,
        lConfig.SelectedChannels, lConfig.ChannelSettings, lConfig.DeviceSerial);
    end
    else
      fSourceProbe.BuildMic140(ANewSourceId, MIC140DefaultChannelCount, nil, []);
    RecorderConfiguredDataSourcesEnsure(fRecorder.TagRegistry, ANewSourceId,
      'MIC-140', 0);
  end
  else if TryParseRecorderMic185SourceId(ANewSourceId, lHost, lPort) then
  begin
    if (AOldSourceId <> '') and (not SameText(AOldSourceId, ANewSourceId)) then
    begin
      fRecorder.TagRegistry.UnregisterActiveSource(AOldSourceId);
      for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
      begin
        lTag := fRecorder.TagRegistry.Tags[I];
        if SameText(lTag.SourceId, AOldSourceId) then
          lTag.SourceId := ANewSourceId;
      end;
    end;
    fRecorder.TagRegistry.RegisterActiveSource(ANewSourceId);
    fSourceProbe.BuildMic185(ANewSourceId);
    RecorderConfiguredDataSourcesEnsure(fRecorder.TagRegistry, ANewSourceId,
      'MIC183/185', 0);
  end
  else if TryParseRecorderMc032SourceId(ANewSourceId, lHost, lPort) then
  begin
    { MC-032 хранится в общем RecorderConfiguredDataSources, а не в частном
      списке конкретного прибора. Это сохраняет контроллер, найденные слоты
      MC-201 и их настройки после Применить/OK и повторного открытия диалога. }
    if (AOldSourceId <> '') and not SameText(AOldSourceId, ANewSourceId) then
    begin
      fRecorder.TagRegistry.UnregisterActiveSource(AOldSourceId);
      for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
      begin
        lTag := fRecorder.TagRegistry.Tags[I];
        if SameText(lTag.SourceId, AOldSourceId) then
          lTag.SourceId := ANewSourceId;
      end;
    end;
    fRecorder.TagRegistry.RegisterActiveSource(ANewSourceId);
    lSourceConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry,
      ANewSourceId);
    if lSourceConfig <> nil then
      fSourceProbe.BuildMcbus(ANewSourceId,
        lSourceConfig.SpecificConfigText,
        lSourceConfig.DefaultPollFrequencyHz);
  end
  else if TryParseRcMx248SourceId(ANewSourceId, lMxChassis,
    lMxSlot) then
  begin
    if (AOldSourceId <> '') and not SameText(AOldSourceId, ANewSourceId) then
      fRecorder.TagRegistry.UnregisterActiveSource(AOldSourceId);
    fRecorder.TagRegistry.RegisterActiveSource(ANewSourceId);
  end
  else if RecorderIsOpcUaSource(ANewSourceId, '') then
  begin
    if (AOldSourceId <> '') and not SameText(AOldSourceId, ANewSourceId) then
      fRecorder.TagRegistry.UnregisterActiveSource(AOldSourceId);
    fRecorder.TagRegistry.RegisterActiveSource(ANewSourceId);
  end
  else if SameText(ANewSourceId, CRecorderSqlSourceId) then
  begin
    { SQL mirror tags are ordinary non-virtual source tags. Keep their source
      active so the main channel table does not filter them out. }
    fRecorder.TagRegistry.RegisterActiveSource(CRecorderSqlSourceId);
  end;

  if ARefreshUi then
  begin
    PopulateHardwareTree;
    { Tree reconstruction re-evaluates link state before the outer
      configuration service has replaced the runtime source. The settings
      transaction already linked this MX route, so keep its tags visible. }
    if TryParseRcMx248SourceId(ANewSourceId, lMxChassis, lMxSlot) then
      fRecorder.TagRegistry.RegisterActiveSource(ANewSourceId);
    if SameText(ANewSourceId, CRecorderSqlSourceId) then
      fRecorder.TagRegistry.RegisterActiveSource(CRecorderSqlSourceId);
    PopulateChannelGrids;
    if fSelectedChannelsGrid <> nil then
      fSelectedChannelsGrid.Invalidate;
  end;
end;

procedure TRecorderSettingsDialog.fHardwareTreeChange(Sender: TObject;
  Node: TTreeNode);
var
  lHost: string;
  lPort: Word;
  lSourceId: string;
begin
  ShowSelectedHardwareSourceAddress;
  if (Node = nil) or (edNetworkTestHost = nil) or
    (edNetworkTestPort = nil) then
    Exit;
  lSourceId := RecorderHardwareTreeSourceId(Node);
  while (lSourceId = '') and (Node.Parent <> nil) do
  begin
    Node := Node.Parent;
    lSourceId := RecorderHardwareTreeSourceId(Node);
  end;
  if TryParseRecorderMic185SourceId(lSourceId, lHost, lPort) or
     TryParseRecorderMic140SourceId(lSourceId, lHost, lPort) or
     TryParseRecorderMc032SourceId(lSourceId, lHost, lPort) or
     TryGetOpcUaNetworkEndpoint(lSourceId, lHost, lPort) then
  begin
    edNetworkTestHost.Text := lHost;
    edNetworkTestPort.Text := IntToStr(lPort);
    if lblNetworkTestResult <> nil then
      lblNetworkTestResult.Caption := '';
  end;
end;

procedure TRecorderSettingsDialog.TagHardwareSourceSetup(Sender: TObject;
  ATag: TRecorderTag);
var
  I, lSlot: Integer;
  lCaption: string;
  lConfig: TRecorderConfiguredDataSource;
  lConfigText: string;
  lLines: TStringList;
  lPath: string;
begin
  if ATag = nil then
    Exit;
  if Pos('MC-032: ', ATag.SourceId) = 1 then
  begin
    lConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry,
      ATag.SourceId);
    if lConfig = nil then
      Exit;
    lLines := TStringList.Create;
    try
      lLines.StrictDelimiter := True;
      lLines.Delimiter := '-';
      lLines.DelimitedText := ATag.Address;
      if (lLines.Count < 2) or
        not TryStrToInt(lLines[lLines.Count - 2], lSlot) then
        Exit;
      lLines.Text := lConfig.SpecificConfigText;
      lCaption := '';
      for I := 0 to lLines.Count - 1 do
        if Pos(UTF8Encode('Слот ') + IntToStr(lSlot) + ':',
          Trim(lLines[I])) = 1 then
        begin
          lCaption := Trim(lLines[I]);
          Break;
        end;
      if lCaption <> '' then
      begin
        lConfigText := lConfig.SpecificConfigText;
        if ShowRecorderMc201SlotSettingsDialog(Self,
          lCaption, lConfigText, ATag.SourceId,
          fRecorder.DataSources, fRecorder.TagRegistry) then
        begin
          lConfig.SpecificConfigText := lConfigText;
          fDataSourcesChanged := True;
          PopulateHardwareTree;
          PopulateChannelGrids;
        end;
      end;
    finally
      lLines.Free;
    end;
    Exit;
  end;
  if Pos(CMeraSourcePrefix, ATag.SourceId) = 1 then
  begin
    lPath := Trim(Copy(ATag.SourceId, Length(CMeraSourcePrefix) + 1, MaxInt));
    if lPath <> '' then
      fSourceProbe.MeraFilePath := lPath;
  end;
  EditHardwareSource(RecorderNormalizeTagSourceId(ATag.SourceId));
end;

procedure TRecorderSettingsDialog.TagZeroBalance(Sender: TObject;
  ARegistry: TRecorderTagRegistry; ATags: TList);
begin
  RecorderTryZeroBalanceTags(Self, ARegistry, ATags, fRecorder.DataSources);
end;

procedure TRecorderSettingsDialog.DebugEditMic185Source(const ASourceId: string);
begin
  EditHardwareSource(ASourceId);
end;

procedure TRecorderSettingsDialog.DeleteMic185Source(const ASourceId: string);
begin
  if (ASourceId = '') or (fRecorder.TagRegistry = nil) then
    Exit;
  if MessageDlg('MIC183/185', 'Remove source "' + ASourceId + '"?',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  RecorderConfiguredDataSourcesRemove(fRecorder.TagRegistry, ASourceId);
  fDataSourcesChanged := True;
  fRecorder.TagRegistry.UnregisterActiveSource(ASourceId);
  fRecorder.TagRegistry.DetachTagsBySourceId(ASourceId);
  fSourceProbe.RemoveSourceSignals(ASourceId);
  PopulateHardwareTree;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.DeleteMic140Source(const ASourceId: string);
var
  lIdx: Integer;
begin
  if (ASourceId = '') or (fRecorder.TagRegistry = nil) then
    Exit;
  if MessageDlg('MIC-140', 'Remove source "' + ASourceId + '"?',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  RecorderConfiguredDataSourcesRemove(fRecorder.TagRegistry, ASourceId);
  fDataSourcesChanged := True;
  lIdx := fRecorder.TagRegistry.SourceSpecificConfigs.IndexOf(ASourceId);
  if lIdx >= 0 then
    fRecorder.TagRegistry.SourceSpecificConfigs.Delete(lIdx);
  fRecorder.TagRegistry.UnregisterActiveSource(ASourceId);
  fRecorder.TagRegistry.DetachTagsBySourceId(ASourceId);
  fSourceProbe.RemoveSourceSignals(ASourceId);
  PopulateHardwareTree;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.HardwareDeleteSourceClick(Sender: TObject);
begin
  DeleteSelectedHardwareSources;
end;

procedure TRecorderSettingsDialog.DeleteHardwareSourceNoRefresh(
  const ASourceId: string; ADeleteTags: Boolean);
var
  lIdx: Integer;
  lMeraPath: string;
begin
  if (Trim(ASourceId) = '') or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then
    Exit;

  RecorderConfiguredDataSourcesRemove(fRecorder.TagRegistry, ASourceId);
  lIdx := fRecorder.TagRegistry.SourceSpecificConfigs.IndexOf(ASourceId);
  if lIdx >= 0 then
    fRecorder.TagRegistry.SourceSpecificConfigs.Delete(lIdx);
  fRecorder.TagRegistry.UnregisterActiveSource(ASourceId);
  RecorderHardwareClearSourceOffline(ASourceId);
  if ADeleteTags then
    fRecorder.TagRegistry.RemoveTagsBySourceId(ASourceId)
  else
    fRecorder.TagRegistry.DetachTagsBySourceId(ASourceId);
  fSourceProbe.RemoveSourceSignals(ASourceId);

  if RecorderIsVirtualTagSource(ASourceId) then
  begin
    lMeraPath := RecorderMeraFileTagSourcePath(ASourceId);
    if (lMeraPath <> '') and SameText(ExpandFileName(lMeraPath),
      ExpandFileName(fSourceProbe.MeraFilePath)) then
    begin
      fSourceProbe.MeraFilePath := '';
      fSourceProbe.MeraFolder := '';
      fSourceProbe.ClearGroup(rsgMeraFile);
    end;
  end;
end;

procedure TRecorderSettingsDialog.DeleteSelectedHardwareSources;
var
  I: Integer;
  lDeleteTags: Boolean;
  lNode: TTreeNode;
  lReply: TModalResult;
  lSourceId: string;
  lSourceIds: TStringList;
  lTag: TRecorderTag;
  lTagCount: Integer;
begin
  if (fHardwareTree = nil) or (fRecorder = nil) then
    Exit;
  lSourceIds := TStringList.Create;
  try
    lSourceIds.Sorted := True;
    lSourceIds.Duplicates := dupIgnore;
    if fHardwareTree.SelectionCount > 0 then
      for I := 0 to fHardwareTree.SelectionCount - 1 do
      begin
        lNode := fHardwareTree.Selections[I];
        lSourceId := RecorderHardwareTreeSourceId(lNode);
        if lSourceId <> '' then
          lSourceIds.Add(lSourceId);
      end
    else if fHardwareTree.Selected <> nil then
    begin
      lSourceId := RecorderHardwareTreeSourceId(fHardwareTree.Selected);
      if lSourceId <> '' then
        lSourceIds.Add(lSourceId);
    end;

    if lSourceIds.Count = 0 then
      Exit;
    if MessageDlg('Удаление устройств', Format(
      'Удалить выбранные источники данных: %d?', [lSourceIds.Count]),
      mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
      Exit;

    lTagCount := 0;
    for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
    begin
      lTag := fRecorder.TagRegistry.Tags[I];
      if lSourceIds.IndexOf(RecorderNormalizeTagSourceId(lTag.SourceId)) >= 0 then
        Inc(lTagCount);
    end;
    lDeleteTags := False;
    if lTagCount > 0 then
    begin
      lReply := MessageDlg('Удаление связанных тегов', Format(
        'У выбранных устройств есть связанные теги: %d.' + LineEnding +
        'Удалить эти теги вместе с устройствами?' + LineEnding + LineEnding +
        '«Нет» — оставить теги отвязанными.', [lTagCount]),
        mtConfirmation, [mbYes, mbNo, mbCancel], 0);
      if lReply = mrCancel then
        Exit;
      lDeleteTags := lReply = mrYes;
    end;

    for I := 0 to lSourceIds.Count - 1 do
      DeleteHardwareSourceNoRefresh(lSourceIds[I], lDeleteTags);
    fDataSourcesChanged := True;
    PopulateHardwareTree;
    PopulateChannelGrids;
  finally
    lSourceIds.Free;
  end;
end;

procedure TRecorderSettingsDialog.HardwareReloadSourceClick(Sender: TObject);
begin
  ReloadCurrentMeraSource;
end;

procedure TRecorderSettingsDialog.HardwareResetSourceClick(Sender: TObject);
var
  I: Integer;
  lDataSourceError: string;
  lErrors: TStringList;
  lFailedPrepareSourceIds: TStringList;
  lHost: string;
  lNode: TTreeNode;
  lPort: Word;
  lPrepareSourceIds: TStringList;
  lPrepareStartedAt: QWord;
  lProcedures: array of TThreadMethod;
  lRetryPrepareSourceIds: TStringList;
  lRetryProcedures: array of TThreadMethod;
  lRetryTasks: array of TRecorderHardwareResetTask;
  lResetSucceeded: Integer;
  lSourceId: string;
  lSourceIds: TStringList;
  lTasks: array of TRecorderHardwareResetTask;
  lBatchTraceId: string;
  function Mic185ResetStartDelayMs(const ASourceId: string): Cardinal;
  var
    lHost: string;
    lLastDot: Integer;
    lOctet: Integer;
    lPort: Word;
  begin
    Result := 0;
    if not TryParseRecorderMic185SourceId(ASourceId, lHost, lPort) then
      Exit;
    lLastDot := RPos('.', Trim(lHost));
    if (lLastDot > 0) and TryStrToInt(Copy(Trim(lHost), lLastDot + 1,
      MaxInt), lOctet) then
      Result := Cardinal((lOctet mod 10) * 150);
  end;
  procedure CollectPrepareFailures(ASourceIds, AFailedSourceIds: TStringList);
  var
    J: Integer;
  begin
    AFailedSourceIds.Clear;
    for J := 0 to ASourceIds.Count - 1 do
      if RecorderHardwareIsSourceOffline(ASourceIds[J]) then
        AFailedSourceIds.Add(ASourceIds[J]);
  end;
  procedure AddOfflineErrors(ASourceIds, AErrors: TStringList);
  var
    J: Integer;
    lReason: string;
  begin
    for J := 0 to ASourceIds.Count - 1 do
      if RecorderHardwareIsSourceOffline(ASourceIds[J]) then
      begin
        lReason := AddMic185PowerCycleHint(ASourceIds[J],
          RecorderHardwareSourceOfflineReason(ASourceIds[J]));
        AErrors.Add(ASourceIds[J] + ': ' + lReason);
      end;
  end;
begin
  if (fHardwareTree = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then
    Exit;
  lSourceIds := TStringList.Create;
  lPrepareSourceIds := TStringList.Create;
  lRetryPrepareSourceIds := TStringList.Create;
  lFailedPrepareSourceIds := TStringList.Create;
  lErrors := TStringList.Create;
  try
    lSourceIds.Sorted := True;
    lSourceIds.Duplicates := dupIgnore;
    lPrepareSourceIds.Sorted := True;
    lPrepareSourceIds.Duplicates := dupIgnore;
    lRetryPrepareSourceIds.Sorted := True;
    lRetryPrepareSourceIds.Duplicates := dupIgnore;
    lFailedPrepareSourceIds.Sorted := True;
    lFailedPrepareSourceIds.Duplicates := dupIgnore;
    { Sender=nil is the context-menu command "reset all devices".  Enumerate
      the model-backed tree instead of merely clearing offline markers: the
      original Recorder starts reset for every host device, waits for all
      resets, and only then leaves the configuration cycle. }
    if Sender = nil then
      for I := 0 to fHardwareTree.Items.Count - 1 do
      begin
        lNode := fHardwareTree.Items[I];
        lSourceId := RecorderHardwareTreeSourceId(lNode);
        if (lSourceId <> '') and RecorderIsHardwareTagSource(lSourceId) then
          lSourceIds.Add(lSourceId);
      end
    else if fHardwareTree.SelectionCount > 0 then
      for I := 0 to fHardwareTree.SelectionCount - 1 do
      begin
        lNode := fHardwareTree.Selections[I];
        lSourceId := RecorderHardwareTreeSourceId(lNode);
        if lSourceId <> '' then
          lSourceIds.Add(lSourceId);
      end;
    if lSourceIds.Count = 0 then
    begin
      lSourceId := SelectedHardwareSourceId;
      if lSourceId <> '' then
        lSourceIds.Add(lSourceId);
    end;
    if lSourceIds.Count = 0 then
      Exit;

    { Reset is a transport/lifecycle operation and must not restore frequency
      defaults kept by an older runtime object.  Rebuild MIC140/MIC185 sources
      from the current tag model before disconnect/program/prepare. }
    if not fRecorder.DataSources.Running then
      for I := 0 to lSourceIds.Count - 1 do
        if TryParseRecorderMic140SourceId(lSourceIds[I], lHost, lPort) or
          TryParseRecorderMic185SourceId(lSourceIds[I], lHost, lPort) then
          RecorderReplaceRuntimeSource(fRecorder, lSourceIds[I],
            fRecorder.RunSettings.DataUpdateMs, nil, False);

    lBatchTraceId := RecorderMic185NewLifecycleTraceId('reset-batch');
    RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-batch', 'BEGIN',
      Format('device_count=%d bind=%s', [lSourceIds.Count,
        RecorderNetworkBindAddress]));

    SetLength(lTasks, lSourceIds.Count);
    SetLength(lProcedures, lSourceIds.Count);
    for I := 0 to lSourceIds.Count - 1 do
    begin
      lTasks[I] := TRecorderHardwareResetTask.Create(lSourceIds[I],
        lBatchTraceId + '/' + IntToStr(I + 1),
        Mic185ResetStartDelayMs(lSourceIds[I]));
      lProcedures[I] := @lTasks[I].Execute;
    end;

    { Independent endpoints reset concurrently; only result publication and
      LCL refresh happen in the main thread after all workers have finished. }
    SharedRunParallel(lProcedures);
    lResetSucceeded := 0;
    for I := 0 to High(lTasks) do
      if lTasks[I].Succeeded then
      begin
        Inc(lResetSucceeded);
        lPrepareSourceIds.Add(lTasks[I].SourceId);
      end
      else
      begin
        if Trim(lTasks[I].ErrorText) = '' then
          lTasks[I].fErrorText := 'Сброс устройства не выполнен';
        lTasks[I].fErrorText := AddMic185PowerCycleHint(lTasks[I].SourceId,
          lTasks[I].ErrorText);
        RecorderHardwareMarkSourceOffline(lTasks[I].SourceId,
          lTasks[I].ErrorText);
        lErrors.Add(lTasks[I].SourceId + ': ' + lTasks[I].ErrorText);
      end;

    if lPrepareSourceIds.Count > 0 then
    begin
      lPrepareStartedAt := GetTickCount64;
      RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-prepare',
        'BEGIN', Format('device_count=%d', [lPrepareSourceIds.Count]));
      try
        fRecorder.DataSources.PrepareHardwareSources(lPrepareSourceIds);
        CollectPrepareFailures(lPrepareSourceIds, lFailedPrepareSourceIds);
        if lFailedPrepareSourceIds.Count = 0 then
          RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-prepare',
            'OK', Format('device_count=%d', [lPrepareSourceIds.Count]),
            GetTickCount64 - lPrepareStartedAt)
        else
          RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-prepare',
            'FAIL', Format('failed=%d of %d',
              [lFailedPrepareSourceIds.Count, lPrepareSourceIds.Count]),
            GetTickCount64 - lPrepareStartedAt);
      except
        on E: Exception do
        begin
          lDataSourceError := E.ClassName + ': ' + E.Message;
          lErrors.Add(lDataSourceError);
          RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-prepare',
            'FAIL', lDataSourceError, GetTickCount64 - lPrepareStartedAt);
        end;
      end;
    end;

    if lFailedPrepareSourceIds.Count > 0 then
    begin
      RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-retry', 'BEGIN',
        Format('device_count=%d', [lFailedPrepareSourceIds.Count]));
      SetLength(lRetryTasks, lFailedPrepareSourceIds.Count);
      SetLength(lRetryProcedures, lFailedPrepareSourceIds.Count);
      for I := 0 to lFailedPrepareSourceIds.Count - 1 do
      begin
        lRetryTasks[I] := TRecorderHardwareResetTask.Create(
          lFailedPrepareSourceIds[I],
          lBatchTraceId + '/retry/' + IntToStr(I + 1),
          500 + Mic185ResetStartDelayMs(lFailedPrepareSourceIds[I]));
        lRetryProcedures[I] := @lRetryTasks[I].Execute;
      end;

      SharedRunParallel(lRetryProcedures);
      for I := 0 to High(lRetryTasks) do
        if lRetryTasks[I].Succeeded then
          lRetryPrepareSourceIds.Add(lRetryTasks[I].SourceId)
        else
        begin
          if Trim(lRetryTasks[I].ErrorText) = '' then
            lRetryTasks[I].fErrorText := 'Повторный сброс устройства не выполнен';
          lRetryTasks[I].fErrorText := AddMic185PowerCycleHint(
            lRetryTasks[I].SourceId, lRetryTasks[I].ErrorText);
          RecorderHardwareMarkSourceOffline(lRetryTasks[I].SourceId,
            lRetryTasks[I].ErrorText);
          lErrors.Add(lRetryTasks[I].SourceId + ': ' +
            lRetryTasks[I].ErrorText);
        end;

      if lRetryPrepareSourceIds.Count > 0 then
      begin
        lPrepareStartedAt := GetTickCount64;
        RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-retry-prepare',
          'BEGIN', Format('device_count=%d',
            [lRetryPrepareSourceIds.Count]));
        try
          fRecorder.DataSources.PrepareHardwareSources(lRetryPrepareSourceIds);
          CollectPrepareFailures(lRetryPrepareSourceIds,
            lFailedPrepareSourceIds);
          if lFailedPrepareSourceIds.Count = 0 then
            RecorderMic185LifecycleLog(lBatchTraceId, '*',
              'reset-retry-prepare', 'OK',
              Format('device_count=%d', [lRetryPrepareSourceIds.Count]),
              GetTickCount64 - lPrepareStartedAt)
          else
            RecorderMic185LifecycleLog(lBatchTraceId, '*',
              'reset-retry-prepare', 'FAIL',
              Format('failed=%d of %d', [lFailedPrepareSourceIds.Count,
                lRetryPrepareSourceIds.Count]),
              GetTickCount64 - lPrepareStartedAt);
        except
          on E: Exception do
          begin
            lDataSourceError := E.ClassName + ': ' + E.Message;
            lErrors.Add(lDataSourceError);
            RecorderMic185LifecycleLog(lBatchTraceId, '*',
              'reset-retry-prepare', 'FAIL', lDataSourceError,
              GetTickCount64 - lPrepareStartedAt);
          end;
        end;
      end;
      AddOfflineErrors(lFailedPrepareSourceIds, lErrors);
      RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-retry', 'OK',
        Format('remaining_failed=%d', [lFailedPrepareSourceIds.Count]));
    end;

    if lErrors.Count = 0 then
      RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-batch', 'OK',
        Format('device_count=%d prepared=%d',
          [lSourceIds.Count, lResetSucceeded]))
    else
      RecorderMic185LifecycleLog(lBatchTraceId, '*', 'reset-batch', 'FAIL',
        Format('failed=%d of %d', [lErrors.Count, lSourceIds.Count]));

    PopulateHardwareTree;
    PopulateChannelGrids;
    if lErrors.Count > 0 then
      MessageDlg('Сброс устройств',
        UTF8Encode('Не удалось сбросить:') + LineEnding + lErrors.Text,
        mtWarning, [mbOK], 0);
  finally
    for I := 0 to High(lRetryTasks) do
      lRetryTasks[I].Free;
    for I := 0 to High(lTasks) do
      lTasks[I].Free;
    lErrors.Free;
    lFailedPrepareSourceIds.Free;
    lRetryPrepareSourceIds.Free;
    lPrepareSourceIds.Free;
    lSourceIds.Free;
  end;
end;

procedure TRecorderSettingsDialog.HardwareResetAllSourcesClick(Sender: TObject);
begin
  HardwareResetSourceClick(nil);
end;

procedure TRecorderSettingsDialog.HardwareToggleSourceClick(Sender: TObject);
var
  lConfig: TRecorderConfiguredDataSource;
  lSourceId: string;
begin
  lSourceId := SelectedHardwareSourceId;
  if lSourceId = '' then
    Exit;
  lConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry, lSourceId);
  if lConfig = nil then
    Exit;
  lConfig.Enabled := not lConfig.Enabled;
  { Это изменение состава сбора, а не аппаратной конфигурации. }
  PopulateHardwareTree;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.fHardwareTreeCustomDrawItem(
  Sender: TCustomTreeView; Node: TTreeNode; State: TCustomDrawState;
  var DefaultDraw: Boolean);
var lSourceId: string;
begin
  { Module/channel descendants inherit the source's disabled appearance. }
  if (fRecorder = nil) or (Node = nil) then Exit;
  lSourceId := '';
  while Node <> nil do
  begin
    lSourceId := RecorderHardwareTreeSourceId(Node);
    if lSourceId <> '' then Break;
    Node := Node.Parent;
  end;
  if (lSourceId <> '') and not RecorderConfiguredDataSourceEnabled(
    fRecorder.TagRegistry,lSourceId) then
    Sender.Canvas.Font.Color := clGrayText
  else if cdsSelected in State then
    Sender.Canvas.Font.Color := clHighlightText
  else
    Sender.Canvas.Font.Color := fHardwareTree.Font.Color;
end;

procedure TRecorderSettingsDialog.HardwareEditSourceClick(Sender: TObject);
var
  lSourceId: string;
begin
  lSourceId := SelectedHardwareSourceId;
  if lSourceId = '' then
    Exit;
  EditHardwareSource(lSourceId);
end;

procedure TRecorderSettingsDialog.fHardwareTreeMouseMove(Sender: TObject;
  Shift: TShiftState; X, Y: Integer);
var
  lNode: TTreeNode;
  lReason: string;
  lSourceId: string;
begin
  if fHardwareTree = nil then
    Exit;
  lNode := fHardwareTree.GetNodeAt(X, Y);
  lSourceId := '';
  while lNode <> nil do
  begin
    lSourceId := RecorderHardwareTreeSourceId(lNode);
    if lSourceId <> '' then
      Break;
    lNode := lNode.Parent;
  end;
  if lSourceId = '' then
  begin
    fHardwareTree.Hint := '';
    Exit;
  end;
  lReason := RecorderHardwareSourceOfflineReason(lSourceId);
  if not RecorderConfiguredDataSourceEnabled(fRecorder.TagRegistry,
    lSourceId) then
    fHardwareTree.Hint := 'Источник отключён пользователем'
  else if not RecorderHardwareSourceHasLinkedTags(fRecorder.TagRegistry,
    lSourceId) then
    fHardwareTree.Hint := 'Сбой datasource: источник не привязан к каналам'
  else if lReason <> '' then
    fHardwareTree.Hint := UTF8Encode('Ошибка устройства: ') + lReason
  else if (lNode <> nil) and (lNode.ImageIndex = CDeviceControllerImageIndex) then
    fHardwareTree.Hint := 'Устройство доступно'
  else
    fHardwareTree.Hint := 'Ошибка устройства: TEST не выполнен';
end;

procedure TRecorderSettingsDialog.PopulateHardwareTree;
var
  lRootNode: TTreeNode;
  lSourceNode: TTreeNode;
  lModuleNode: TTreeNode;
  I, J: Integer;
  lConfig: TRecorderConfiguredDataSource;
  lModuleCaptions: TStringList;
  lEntries: TRecorderHardwareTreeEntries;
  lEntry: TRecorderHardwareTreeEntry;
  lAcquiring: Boolean;
  lIsOpcUa: Boolean;
  lHost: string;
  lNodeCaption: string;
  lSerialNumber: LongWord;
  lVersionText: string;
  lKnownVersion: LongWord;
  lPort: Word;
begin
  if fHardwareTree = nil then
    Exit;
  if fRecorder = nil then
    Exit;

  fHardwareTree.Items.BeginUpdate;
  try
    if fRecorder.TagRegistry <> nil then
      fRecorder.TagRegistry.RefreshActiveSourcesFromTags;

    RecorderHardwareTreeClearNodes(fHardwareTree);
    fHardwareTree.Items.Clear;
    lRootNode := fHardwareTree.Items.Add(nil, 'Устройства');
    lRootNode.ImageIndex := CDeviceRootImageIndex;
    lRootNode.SelectedIndex := CDeviceRootImageIndex;

    RecorderCollectHardwareTreeEntries(fRecorder.TagRegistry, lEntries);

    lModuleCaptions := TStringList.Create;
    try
      for I := 0 to High(lEntries) do
      begin
        lEntry := lEntries[I];
        lConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry,
          lEntry.SourceId);
        lIsOpcUa := RecorderIsOpcUaSource(lEntry.SourceId, '');
        if (lConfig <> nil) and SameText(lConfig.ModuleType, 'PXI MX-248') then
          { MX-248 source identity remains in node data. The editable caption
            is intentionally only the operator alias. }
          lNodeCaption := RecorderConfiguredSourceAddress(
            fRecorder.TagRegistry, lEntry.SourceId)
        else
          lNodeCaption := lEntry.NodeCaption;
        if not RecorderIsVirtualTagSource(lEntry.SourceId) and
          not ((lConfig <> nil) and SameText(lConfig.ModuleType,
            'PXI MX-248')) then
          lNodeCaption := lNodeCaption + UTF8Encode(' [адрес: ') +
            RecorderConfiguredSourceAddress(fRecorder.TagRegistry,
              lEntry.SourceId) + ']';
        if lEntry.Enabled and lEntry.LinkOk and not lEntry.HasLinkedTags then
          lNodeCaption := lNodeCaption + UTF8Encode(' [каналы не привязаны]');
        if TryParseRecorderMic185SourceId(lEntry.SourceId, lHost, lPort) then
        begin
          if not (RecorderMic185TryGetLiveDeviceInfo(lHost, lPort,
            lSerialNumber, lVersionText, lAcquiring) and
            (lSerialNumber <> 0)) then
            RecorderMic185GetKnownIdentity(fRecorder.TagRegistry,
              lEntry.SourceId, lSerialNumber, lKnownVersion);
          if lSerialNumber <> 0 then
            lNodeCaption := Format('%s, SN=%d', [lNodeCaption, lSerialNumber]);
        end;
        if lEntry.Enabled then
          lSourceNode := fHardwareTree.Items.AddChild(lRootNode,
            lNodeCaption)
        else
          lSourceNode := fHardwareTree.Items.AddChild(lRootNode,
            UTF8Encode('[ВЫКЛ] ') + lNodeCaption);
        RecorderHardwareTreeBindSourceId(lSourceNode, lEntry.SourceId);
      if fRecorder.TagRegistry <> nil then
        if lEntry.Enabled and lEntry.HasLinkedTags and lEntry.LinkOk then
          fRecorder.TagRegistry.RegisterActiveSource(lEntry.SourceId)
        else
          fRecorder.TagRegistry.UnregisterActiveSource(lEntry.SourceId);
      { A configured node without channel bindings is not a usable datasource. }
      if lEntry.Enabled and lEntry.LinkOk then
      begin
        if lIsOpcUa or lEntry.HasLinkedTags then
        begin
          lSourceNode.ImageIndex := CDeviceControllerImageIndex;
          lSourceNode.SelectedIndex := CDeviceControllerImageIndex;
        end
        else
        begin
          { The protocol can be reachable even before any Recorder channels
            have been linked. Keep this draft state visually distinct from an
            offline/disabled source. }
          lSourceNode.ImageIndex := CDeviceModuleImageIndex;
          lSourceNode.SelectedIndex := CDeviceModuleImageIndex;
        end;
      end
      else
      begin
        lSourceNode.ImageIndex := CDeviceDisabledImageIndex;
        lSourceNode.SelectedIndex := CDeviceDisabledImageIndex;
        end;

        if (lConfig <> nil) and SameText(lConfig.ModuleType, 'MC-032') then
        begin
          RecorderMc032ModuleCaptions(lConfig.SpecificConfigText,
            lModuleCaptions);
          for J := 0 to lModuleCaptions.Count - 1 do
          begin
            lModuleNode := fHardwareTree.Items.AddChild(lSourceNode,
              lModuleCaptions[J]);
            lModuleNode.ImageIndex := CDeviceControllerImageIndex;
            lModuleNode.SelectedIndex := CDeviceControllerImageIndex;
          end;
          lSourceNode.Expand(False);
        end;
      end;
    finally
      lModuleCaptions.Free;
    end;

    lRootNode.Expand(True);
  finally
    fHardwareTree.Items.EndUpdate;
  end;
end;

{ Установка заголовков сеток каналов }
procedure TRecorderSettingsDialog.SetGridHeaders;
begin
  if fAvailableChannelsGrid <> nil then
  begin
    fAvailableChannelsGrid.ColCount := 3;
    fAvailableChannelsGrid.FixedRows := 1;
    fAvailableChannelsGrid.RowCount := 2;
    fAvailableChannelsGrid.Cells[0, 0] := 'Адрес';
    fAvailableChannelsGrid.Cells[1, 0] := 'Тип';
    fAvailableChannelsGrid.Cells[2, 0] := 'Имя';
    fAvailableChannelsGrid.Cells[0, 1] := '';
    fAvailableChannelsGrid.Cells[1, 1] := '';
    fAvailableChannelsGrid.Cells[2, 1] := '';
  end;

  if fSelectedChannelsGrid <> nil then
  begin
    fSelectedChannelsGrid.ColCount := 11;
    fSelectedChannelsGrid.FixedRows := 1;
    fSelectedChannelsGrid.RowCount := 2;
    fSelectedChannelsGrid.ColWidths[0] := 20;
    fSelectedChannelsGrid.Cells[0, 0] := '';
    fSelectedChannelsGrid.Cells[1, 0] := 'Имя';
    fSelectedChannelsGrid.Cells[2, 0] := 'Адрес';
    fSelectedChannelsGrid.Cells[3, 0] := 'Тип';
    fSelectedChannelsGrid.Cells[4, 0] := 'Частота';
    fSelectedChannelsGrid.Cells[5, 0] := 'Ед.';
    fSelectedChannelsGrid.Cells[6, 0] := 'ГХ';
    fSelectedChannelsGrid.Cells[7, 0] := 'Группа';
    fSelectedChannelsGrid.Cells[8, 0] := 'Информация';
    fSelectedChannelsGrid.Cells[9, 0] := 'ID';
    fSelectedChannelsGrid.ColWidths[10] := 150;
    fSelectedChannelsGrid.Cells[10, 0] := 'Диапазон измерения';
    fSelectedChannelsGrid.Cells[0, 1] := '';
    fSelectedChannelsGrid.Cells[1, 1] := '';
    fSelectedChannelsGrid.Cells[2, 1] := '';
    fSelectedChannelsGrid.Cells[3, 1] := '';
    fSelectedChannelsGrid.Cells[4, 1] := '';
    fSelectedChannelsGrid.Cells[5, 1] := '';
    fSelectedChannelsGrid.Cells[6, 1] := '';
    fSelectedChannelsGrid.Cells[7, 1] := '';
    fSelectedChannelsGrid.Cells[8, 1] := '';
    fSelectedChannelsGrid.Cells[9, 1] := '';
    fSelectedChannelsGrid.Cells[10, 1] := '';
  end;
end;

{ Заполнение сеток доступных и выбранных каналов на основе fMeraSignals }
procedure TRecorderSettingsDialog.PopulateChannelGrids;
var
  I: Integer;
  lRow: Integer;
  lEnabledCount: Integer;
  lSelectedTags: TList;
  lSignal: TMeraSignalInfo;
  lTag: TRecorderTag;
  lFilterText: string;
  lRangeMin, lRangeMax: Double;

  function ChannelCalibrationText(ATag: TRecorderTag): string;
  var
    J: Integer;
    lStep: string;
  begin
    Result := '';
    for J := 0 to ATag.CalibrationNames.Count - 1 do
    begin
      lStep := ATag.CalibrationNames[J];
      if not RecorderCalibrationStepEnabled(ATag.CalibrationNames, J) then
        lStep := lStep + ' (выкл.)';
      if Result <> '' then Result := Result + ' → ';
      Result := Result + lStep;
    end;
    if Result = '' then Result := '-'
    else if not ATag.ChannelCalibrationEnabled then
      Result := Result + ' (цепочка выкл.)';
  end;

  function SelectedTagPassesFilter(ATag: TRecorderTag): Boolean;
  var
    lSearchText: string;
  begin
    Result := (ATag <> nil) and ChannelPassesUnitFilter(ATag);
    if not Result then
      Exit;
    if (cbHideInactiveSelectedChannels <> nil) and
      cbHideInactiveSelectedChannels.Checked and TagLinkedToInactiveHardware(ATag) then
      Exit(False);
    if (cbOnlyVirtualSelectedChannels <> nil) and
      cbOnlyVirtualSelectedChannels.Checked and
      (not TagIsVirtual(ATag)) then
      Exit(False);
    if lFilterText = '' then
      Exit(True);
    lSearchText := LowerCase(ATag.Name + ' ' + ATag.Address + ' ' +
      ATag.ModuleType + ' ' + ATag.SourceId + ' ' + ATag.Description);
    Result := Pos(lFilterText, lSearchText) > 0;
  end;

  procedure CountAvailableSignals(AGroup: TRecorderSettingsSourceGroup);
  var
    J: Integer;
  begin
    if fRecorder = nil then
      Exit;
    for J := 0 to fSourceProbe.GroupSignalCount(AGroup) - 1 do
      if not SignalHasLinkedTag(fSourceProbe.GroupSignal(AGroup, J)) then
        Inc(lEnabledCount);
  end;

  procedure FillAvailableSignals(AGroup: TRecorderSettingsSourceGroup);
  var
    J: Integer;
  begin
    if fRecorder = nil then
      Exit;
    for J := 0 to fSourceProbe.GroupSignalCount(AGroup) - 1 do
    begin
      lSignal := fSourceProbe.GroupSignal(AGroup, J);
      if SignalHasLinkedTag(lSignal) then
        Continue;
      fAvailableChannelsGrid.Cells[0, lRow] := lSignal.Address;
      fAvailableChannelsGrid.Cells[1, lRow] := lSignal.ModuleName;
      fAvailableChannelsGrid.Cells[2, lRow] := lSignal.Name;
      fAvailableChannelSignals.Add(lSignal);
      Inc(lRow);
    end;
  end;
begin
  SetGridHeaders;
  RefreshChannelUnitCategories;

  lFilterText := '';
  if edSelectedChannelsFilter <> nil then
  begin
    lFilterText := Trim(LowerCase(edSelectedChannelsFilter.Text));
    if SameText(lFilterText, 'filter') then
      lFilterText := '';
  end;

  if fRecorder = nil then
    Exit;

  if fAvailableChannelsGrid <> nil then
  begin
    fAvailableChannelSignals.Clear;
    lEnabledCount := 0;
    CountAvailableSignals(rsgMeraFile);
    CountAvailableSignals(rsgMic140);
    CountAvailableSignals(rsgMic185);
    CountAvailableSignals(rsgMcbus);

    if lEnabledCount = 0 then
      fAvailableChannelsGrid.RowCount := 2
    else
      fAvailableChannelsGrid.RowCount := lEnabledCount + 1;
    lRow := 1;
    FillAvailableSignals(rsgMeraFile);
    FillAvailableSignals(rsgMic140);
    FillAvailableSignals(rsgMic185);
    FillAvailableSignals(rsgMcbus);
  end;

  if fSelectedChannelsGrid <> nil then
  begin
    fSelectedChannelTags.Clear;
    lSelectedTags := TList.Create;
    try
      if fRecorder.TagRegistry <> nil then
        fRecorder.TagRegistry.GetDisplayTags(lSelectedTags);
      for I := lSelectedTags.Count - 1 downto 0 do
        if not SelectedTagPassesFilter(TRecorderTag(lSelectedTags[I])) then
          lSelectedTags.Delete(I);

      if FindComponent('gbSelectedChannels') is TGroupBox then
        TGroupBox(FindComponent('gbSelectedChannels')).Caption :=
          Format('Выбранные каналы (%d)', [fRecorder.TagRegistry.TagCount]);

      if lSelectedTags.Count = 0 then
        fSelectedChannelsGrid.RowCount := 2
      else
        fSelectedChannelsGrid.RowCount := lSelectedTags.Count + 1;

      lRow := 1;
      for I := 0 to lSelectedTags.Count - 1 do
      begin
        lTag := TRecorderTag(lSelectedTags[I]);
        fSelectedChannelTags.Add(lTag);
        fSelectedChannelsGrid.Cells[0, lRow] := '';
        fSelectedChannelsGrid.Cells[1, lRow] := lTag.Name;
        fSelectedChannelsGrid.Cells[2, lRow] := lTag.Address;
        fSelectedChannelsGrid.Cells[3, lRow] := lTag.ModuleType;
        fSelectedChannelsGrid.Cells[4, lRow] := FormatFloat('0.######', lTag.PollFrequencyHz);
        fSelectedChannelsGrid.Cells[5, lRow] := lTag.GetUnits;
        fSelectedChannelsGrid.Cells[6, lRow] := ChannelCalibrationText(lTag);
        fSelectedChannelsGrid.Cells[7, lRow] := EffectiveTagGroupPath(lTag);
        fSelectedChannelsGrid.Cells[8, lRow] := lTag.Description;
        fSelectedChannelsGrid.Cells[9, lRow] := IntToStr(lTag.Id);
        if RecorderTryMeasurementRange(fRecorder.TagRegistry, lTag,
          lRangeMin, lRangeMax) then
          fSelectedChannelsGrid.Cells[10, lRow] :=
            FloatToStrF(lRangeMin, ffGeneral, 8, 0) + ' ... ' +
            FloatToStrF(lRangeMax, ffGeneral, 8, 0)
        else
          fSelectedChannelsGrid.Cells[10, lRow] := '-';
        Inc(lRow);
      end;
    finally
      lSelectedTags.Free;
    end;
  end;

  SGChange(fAvailableChannelsGrid);
  SGChange(fSelectedChannelsGrid);
  PopulateSelectedChannelsTree;
end;

procedure TRecorderSettingsDialog.InitializeHardwareTree;
var
  lPopup: TPopupMenu;
  lItem: TMenuItem;
begin
  if fHardwareTree = nil then
    Exit;

  fHardwareTree.OnDblClick := @fHardwareTreeDblClick;
  fHardwareTree.OnChange := @fHardwareTreeChange;
  fHardwareTree.OnKeyDown := @fHardwareTreeKeyDown;
  fHardwareTree.OnChange := @fHardwareTreeChange;
  fHardwareTree.OnMouseMove := @fHardwareTreeMouseMove;
  fHardwareTree.OnMouseDown := @fHardwareTreeMouseDown;
  fHardwareTree.OnContextPopup := @fHardwareTreeContextPopup;
  fHardwareTree.OnEditing := @fHardwareTreeEditing;
  fHardwareTree.OnEdited := @fHardwareTreeEdited;
  fHardwareTree.ShowHint := True;
  fHardwareTree.ParentShowHint := False;
  if fHardwareTree.PopupMenu = nil then
  begin
    lPopup := TPopupMenu.Create(Self);
    lPopup.OnPopup := @HardwareAliasPopup;

    lItem := TMenuItem.Create(lPopup);
    lItem.Caption := 'Включить / выключить источник';
    lItem.OnClick := @HardwareToggleSourceClick;
    lPopup.Items.Add(lItem);

    lItem := TMenuItem.Create(lPopup);
    lItem.Caption := 'Перечитать теги источника';
    lItem.OnClick := @HardwareReloadSourceClick;
    lPopup.Items.Add(lItem);

    lItem := TMenuItem.Create(lPopup);
    lItem.Caption := 'Настройка источника...';
    lItem.OnClick := @HardwareEditSourceClick;
    lPopup.Items.Add(lItem);

    lItem := TMenuItem.Create(lPopup);
    lItem.Caption := 'Переименовать алиас';
    lItem.OnClick := @HardwareRenameAliasClick;
    lPopup.Items.Add(lItem);

    lItem := TMenuItem.Create(lPopup);
    lItem.Caption := 'Сбросить состояние устройства';
    lItem.OnClick := @HardwareResetSourceClick;
    lPopup.Items.Add(lItem);

    lItem := TMenuItem.Create(lPopup);
    lItem.Caption := 'Сбросить состояние всех устройств';
    lItem.OnClick := @HardwareResetAllSourcesClick;
    lPopup.Items.Add(lItem);

    lItem := TMenuItem.Create(lPopup);
    lItem.Caption := 'Удалить источник данных';
    lItem.OnClick := @HardwareDeleteSourceClick;
    lPopup.Items.Add(lItem);

    fHardwareTree.PopupMenu := lPopup;
  end;

  fHardwareTree.Items.BeginUpdate;
  try
    fHardwareTree.ReadOnly := False;
    fHardwareTree.Options := (fHardwareTree.Options - [tvoReadOnly]) +
      [tvoAllowMultiselect,
      tvoShowButtons, tvoShowLines, tvoShowRoot];
    fHardwareTree.MultiSelectStyle := [msControlSelect, msShiftSelect,
      msVisibleOnly];
    fHardwareTree.ImagesWidth := 16;
  finally
    fHardwareTree.Items.EndUpdate;
  end;
end;

procedure TRecorderSettingsDialog.fHardwareTreeMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  lNode: TTreeNode;
begin
  if (Button <> mbRight) or (fHardwareTree = nil) then
    Exit;
  lNode := fHardwareTree.GetNodeAt(X, Y);
  { Keep a Ctrl/Shift multi-selection when its context menu is opened. }
  if (lNode <> nil) and (not lNode.Selected) then
    fHardwareTree.Selected := lNode;
end;

procedure TRecorderSettingsDialog.fHardwareTreeContextPopup(Sender: TObject;
  MousePos: TPoint; var Handled: Boolean);
var
  lNode: TTreeNode;
  lPopupPoint: TPoint;
  lRect: TRect;
begin
  Handled := False;
  if (fHardwareTree = nil) or (fHardwareTree.PopupMenu = nil) then
    Exit;

  { Explicitly open the LCL popup instead of relying on the platform's
    implicit Gtk context-menu dispatch.  The latter is intermittently lost
    in an RDP session, although the right-button event reaches the tree. }
  if (MousePos.X >= 0) and (MousePos.Y >= 0) then
  begin
    lNode := fHardwareTree.GetNodeAt(MousePos.X, MousePos.Y);
    if (lNode <> nil) and (not lNode.Selected) then
      fHardwareTree.Selected := lNode;
    lPopupPoint := fHardwareTree.ClientToScreen(MousePos);
  end
  else
  begin
    lNode := fHardwareTree.Selected;
    if lNode <> nil then
    begin
      lRect := lNode.DisplayRect(True);
      lPopupPoint := Point(lRect.Left, lRect.Bottom);
      lPopupPoint := fHardwareTree.ClientToScreen(lPopupPoint);
    end
    else
      lPopupPoint := fHardwareTree.ClientToScreen(Point(8, 8));
  end;
  fHardwareTree.PopupMenu.PopUp(lPopupPoint.X, lPopupPoint.Y);
  Handled := True;
end;

{ Динамическое создание пользовательского интерфейса }
procedure TRecorderSettingsDialog.BuildUi;
var
  lButtonPanel: TPanel;
  lButton: TButton;
  lTab: TTabSheet;
begin
  Caption := 'Настройка';
  Position := poOwnerFormCenter;
  BorderStyle := bsSizeable;
  Width := 890;
  Height := 660;
  Constraints.MinWidth := 760;
  Constraints.MinHeight := 520;

  fPageControl := TPageControl.Create(Self);
  fPageControl.Parent := Self;
  fPageControl.Align := alClient;

  lTab := TTabSheet.Create(Self);
  lTab.PageControl := fPageControl;
  lTab.Caption := 'Рекордер';
  BuildRecorderTab(lTab);

  lTab := TTabSheet.Create(Self);
  lTab.PageControl := fPageControl;
  lTab.Caption := 'Аппаратные свойства';
  BuildHardwareTab(lTab);

  BuildPlaceholderTab('Каналы');
  BuildPlaceholderTab('Плагины');

  lButtonPanel := TPanel.Create(Self);
  lButtonPanel.Parent := Self;
  lButtonPanel.Align := alBottom;
  lButtonPanel.Height := 42;
  lButtonPanel.BevelOuter := bvNone;

  lButton := TButton.Create(Self);
  lButton.Parent := lButtonPanel;
  lButton.Width := 82;
  lButton.Height := 28;
  lButton.Left := Width - 270;
  lButton.Top := 7;
  lButton.AnchorSideRight.Control := lButtonPanel;
  lButton.AnchorSideRight.Side := asrRight;
  lButton.Anchors := [akTop, akRight];
  lButton.Caption := 'OK';
  lButton.Default := True;
  lButton.OnClick := @OkButtonClick;

  lButton := TButton.Create(Self);
  lButton.Parent := lButtonPanel;
  lButton.Width := 82;
  lButton.Height := 28;
  lButton.Left := Width - 182;
  lButton.Top := 7;
  lButton.AnchorSideRight.Control := lButtonPanel;
  lButton.AnchorSideRight.Side := asrRight;
  lButton.Anchors := [akTop, akRight];
  lButton.Caption := 'Закрыть';
  lButton.Cancel := True;
  lButton.ModalResult := mrCancel;

  fApplyButton := TButton.Create(Self);
  fApplyButton.Parent := lButtonPanel;
  fApplyButton.Width := 82;
  fApplyButton.Height := 28;
  fApplyButton.Left := Width - 94;
  fApplyButton.Top := 7;
  fApplyButton.AnchorSideRight.Control := lButtonPanel;
  fApplyButton.AnchorSideRight.Side := asrRight;
  fApplyButton.Anchors := [akTop, akRight];
  fApplyButton.Caption := 'Применить';
  fApplyButton.OnClick := @ApplyButtonClick;
end;

{ Конструирование вкладки общих настроек }
procedure TRecorderSettingsDialog.BuildRecorderTab(ATab: TTabSheet);
var
  lLeftPanel: TPanel;
  lRightPanel: TPanel;
  lGroup: TGroupBox;
  lButton: TButton;
begin
  lLeftPanel := TPanel.Create(Self);
  lLeftPanel.Parent := ATab;
  lLeftPanel.Align := alClient;
  lLeftPanel.BevelOuter := bvNone;

  lRightPanel := TPanel.Create(Self);
  lRightPanel.Parent := ATab;
  lRightPanel.Align := alRight;
  lRightPanel.Width := 280;
  lRightPanel.BevelOuter := bvNone;

  lGroup := AddGroup(Self, lLeftPanel, 8, 8, 230, 98, 'Отображение');
  AddLabel(Self, lGroup, 10, 26, 'Период обновления');
  fScreenUpdateEdit := AddEdit(Self, lGroup, 126, 20, 56, '0.5');
  AddLabel(Self, lGroup, 186, 26, 'с');

  lGroup := AddGroup(Self, lLeftPanel, 248, 8, 380, 98, 'Сигналы');
  AddLabel(Self, lGroup, 10, 26, 'Длина отображаемых данных');
  fBufferSecondsEdit := AddEdit(Self, lGroup, 190, 20, 64, '1');
  AddLabel(Self, lGroup, 260, 26, 'с');
  AddLabel(Self, lGroup, 10, 58, 'Период обновления данных');
  fDataUpdateEdit := AddEdit(Self, lGroup, 190, 52, 64, '0.3');
  AddLabel(Self, lGroup, 260, 58, 'с');

  lGroup := AddGroup(Self, lLeftPanel, 8, 118, 620, 78, '');
  AddLabel(Self, lGroup, 10, 18, 'Испытание');
  fTestNameEdit := AddEdit(Self, lGroup, 130, 14, 470, 'Испытание');
  AddLabel(Self, lGroup, 10, 42, 'Изделие');
  fProductNameEdit := AddEdit(Self, lGroup, 130, 42, 470, 'Изделие');

  lGroup := AddGroup(Self, lLeftPanel, 8, 206, 620, 284, 'Запись');
  fModifyNameCheck := AddCheck(Self, lGroup, 12, 22,
    'Модифицировать имя по каждому испытанию');
  fModifyNameCheck.Enabled := False;
  fPrehistoryCheck := AddCheck(Self, lGroup, 12, 48, 'Предыстория');
  fPrehistoryEdit := AddEdit(Self, lGroup, 130, 44, 68, '10');
  AddLabel(Self, lGroup, 206, 48, 'сек');
  fResetTimeCheck := AddCheck(Self, lGroup, 12, 74,
    'Сброс времени при начале записи');
  fWriteWithPausesCheck := AddCheck(Self, lGroup, 12, 100, 'Запись с паузами');
  fSaveConfigWithDataCheck := AddCheck(Self, lGroup, 12, 126,
    'Сохранять файл конфигурации вместе с записью данных');
  AddLabel(Self, lGroup, 10, 154, 'Каталог замеров');
  fWorkDirEdit := AddEdit(Self, lGroup, 10, 172, 486, 'C:\USML\');
  btnPublishRecordDir := TButton.Create(Self);
  btnPublishRecordDir.Parent := lGroup;
  btnPublishRecordDir.SetBounds(502, 170, 34, 26);
  btnPublishRecordDir.Caption := '⇧';
  btnPublishRecordDir.Hint := 'Опубликовать каталог замеров в сети';
  btnPublishRecordDir.ShowHint := True;
  btnPublishRecordDir.OnClick := @PublishRecordDirClick;
  lButton := TButton.Create(Self);
  lButton.Parent := lGroup;
  lButton.Left := 548;
  lButton.Top := 170;
  lButton.Width := 54;
  lButton.Height := 26;
  lButton.Caption := '...';
  lButton.OnClick := @WorkDirBrowseClick;
  AddLabel(Self, lGroup, 10, 204, 'Сетевое имя');
  fRecordShareNameEdit := AddEdit(Self, lGroup, 100, 200, 180, 'USML');
  fTemplateCheck := AddCheck(Self, lGroup, 310, 204, 'Шаблон');
  fTemplateButton := TButton.Create(Self);
  fTemplateButton.Parent := lGroup;
  fTemplateButton.Left := 382;
  fTemplateButton.Top := 200;
  fTemplateButton.Width := 86;
  fTemplateButton.Height := 26;
  fTemplateButton.Caption := 'Настроить';
  fTemplateButton.Enabled := False;
  fFrameDirEdit := AddEdit(Self, lGroup, 10, 232, 470, 'C:\USML\signal0000');

  lGroup := AddGroup(Self, lLeftPanel, 8, 498, 620, 66, 'База градуировочных характеристик');
  AddLabel(Self, lGroup, 10, 18, 'Каталог Mera Files');
  fMeraFilesPathEdit := AddEdit(Self, lGroup, 10, 36, 480, '');
  lButton := TButton.Create(Self);
  lButton.Parent := lGroup;
  lButton.Left := 494;
  lButton.Top := 34;
  lButton.Width := 46;
  lButton.Height := 26;
  lButton.Caption := '⇧';
  lButton.Hint := 'Опубликовать Mera Files как сетевой ресурс MeraFiles';
  lButton.ShowHint := True;
  lButton.Tag := 1;
  lButton.OnClick := @PublishRecordDirClick;
  lButton := TButton.Create(Self);
  lButton.Parent := lGroup;
  lButton.Left := 548;
  lButton.Top := 34;
  lButton.Width := 54;
  lButton.Height := 26;
  lButton.Caption := '...';
  lButton.OnClick := @MeraFilesPathBrowseClick;

  lGroup := AddGroup(Self, lRightPanel, 8, 8, 264, 170, 'Условия старта записи');
  lGroup.AnchorSideRight.Control := lRightPanel;
  lGroup.AnchorSideRight.Side := asrRight;
  lGroup.Anchors := [akLeft, akTop, akRight];
  fStartManualRadio := AddRadio(Self, lGroup, 10, 26, 'По клавише', @ConditionChanged);
  fStartLevelRadio := AddRadio(Self, lGroup, 132, 26, 'По уровню', @ConditionChanged);
  fStartTriggerRadio := AddRadio(Self, lGroup, 10, 58, 'Триггерный старт', @ConditionChanged);
  fStartTriggerEdit := AddEdit(Self, lGroup, 196, 52, 48, '1');
  AddLabel(Self, lGroup, 10, 90, 'Канал');
  fStartChannelCombo := AddCombo(Self, lGroup, 52, 84, 196);
  fStartEdgeCombo := AddCombo(Self, lGroup, 10, 116, 92);
  fStartEdgeCombo.Items.Add('меньше');
  fStartEdgeCombo.Items.Add('меньше');
  fStartLevelEdit := AddEdit(Self, lGroup, 110, 116, 138, '0.0');

  lGroup := AddGroup(Self, lRightPanel, 8, 188, 264, 202, 'Условия останова записи');
  lGroup.AnchorSideRight.Control := lRightPanel;
  lGroup.AnchorSideRight.Side := asrRight;
  lGroup.Anchors := [akLeft, akTop, akRight];
  fStopManualRadio := AddRadio(Self, lGroup, 10, 26, 'По клавише', @ConditionChanged);
  fStopLevelRadio := AddRadio(Self, lGroup, 132, 26, 'По уровню', @ConditionChanged);
  fStopDurationRadio := AddRadio(Self, lGroup, 10, 58, 'Через', @ConditionChanged);
  fStopDurationEdit := AddEdit(Self, lGroup, 70, 52, 100, '1.000000');
  AddLabel(Self, lGroup, 178, 58, 'сек');
  AddLabel(Self, lGroup, 10, 90, 'Канал');
  fStopChannelCombo := AddCombo(Self, lGroup, 52, 84, 196);
  fStopEdgeCombo := AddCombo(Self, lGroup, 10, 116, 92);
  fStopEdgeCombo.Items.Add('меньше');
  fStopEdgeCombo.Items.Add('меньше');
  fStopLevelEdit := AddEdit(Self, lGroup, 110, 116, 138, '0.0');
  fStopReturnToPreviewCheck := AddCheck(Self, lGroup, 10, 152, 'Переход в просмотр');
  fStopReturnToPreviewCheck.Enabled := False;

  lButton := TButton.Create(Self);
  lButton.Parent := lRightPanel;
  lButton.Left := 8;
  lButton.Top := 402;
  lButton.Width := 122;
  lButton.Height := 28;
  lButton.Caption := 'Системное время';

  fStartChannelCombo.Items.Add('MemTag');
  fStartChannelCombo.Items.Add('SineTag');
  fStopChannelCombo.Items.Add('MemTag');
  fStopChannelCombo.Items.Add('SineTag');
end;

{ Конструирование вкладки дерева оборудования и устройств }
procedure TRecorderSettingsDialog.BuildHardwareTab(ATab: TTabSheet);
var
  lGroup: TGroupBox;
  lAddressPanel: TPanel;
  lAddressLabel: TLabel;
  lRootNode: TTreeNode;
  lControllerNode: TTreeNode;
  lButtonPanel: TPanel;
  lButton: TButton;
begin
  lGroup := AddGroup(Self, ATab, 8, 8, 858, 560, 'Устройства');
  lGroup.AnchorSideRight.Control := ATab;
  lGroup.AnchorSideRight.Side := asrRight;
  lGroup.AnchorSideBottom.Control := ATab;
  lGroup.AnchorSideBottom.Side := asrBottom;
  lGroup.Anchors := [akLeft, akTop, akRight, akBottom];

  lButtonPanel := TPanel.Create(Self);
  lButtonPanel.Parent := lGroup;
  lButtonPanel.Align := alBottom;
  lButtonPanel.Height := 52;
  lButtonPanel.BevelOuter := bvNone;

  lAddressPanel := TPanel.Create(Self);
  lAddressPanel.Parent := lGroup;
  lAddressPanel.Align := alTop;
  lAddressPanel.Height := 36;
  lAddressPanel.BevelOuter := bvNone;

  lAddressLabel := TLabel.Create(Self);
  lAddressLabel.Parent := lAddressPanel;
  lAddressLabel.Left := 8;
  lAddressLabel.Top := 10;
  lAddressLabel.Caption := 'Адрес источника:';

  edHardwareSourceAddress := TEdit.Create(Self);
  edHardwareSourceAddress.Parent := lAddressPanel;
  edHardwareSourceAddress.Left := 122;
  edHardwareSourceAddress.Top := 6;
  edHardwareSourceAddress.Width := 180;
  edHardwareSourceAddress.Enabled := False;

  btnHardwareSourceAddressApply := TButton.Create(Self);
  btnHardwareSourceAddressApply.Parent := lAddressPanel;
  btnHardwareSourceAddressApply.Left := 310;
  btnHardwareSourceAddressApply.Top := 5;
  btnHardwareSourceAddressApply.Width := 90;
  btnHardwareSourceAddressApply.Height := 25;
  btnHardwareSourceAddressApply.Caption := 'Применить';
  btnHardwareSourceAddressApply.Enabled := False;
  btnHardwareSourceAddressApply.OnClick := @HardwareSourceAddressApplyClick;

  fHardwareTree := TTreeView.Create(Self);
  fHardwareTree.Parent := lGroup;
  fHardwareTree.Align := alClient;
  fHardwareTree.ReadOnly := True;
  fHardwareTree.Images := fDeviceImageList;
  fHardwareTree.OnKeyDown := @fHardwareTreeKeyDown;
  fHardwareTree.Options := fHardwareTree.Options + [tvoAllowMultiselect,
    tvoShowButtons, tvoShowLines, tvoShowRoot];
  fHardwareTree.MultiSelectStyle := [msControlSelect, msShiftSelect,
    msVisibleOnly];

  lRootNode := fHardwareTree.Items.Add(nil, 'Устройства');
  lRootNode.ImageIndex := CDeviceRootImageIndex;
  lRootNode.SelectedIndex := CDeviceRootImageIndex;
  lControllerNode := fHardwareTree.Items.AddChild(lRootNode,
    '[1] МС-Крейт - ISA Крейт-контроллер s/n: 0000');
  lControllerNode.ImageIndex := CDeviceControllerImageIndex;
  lControllerNode.SelectedIndex := CDeviceControllerImageIndex;
  with fHardwareTree.Items.AddChild(lControllerNode,
    'Слот 1 - MC-212 с/н:00000 - Тензомодуль 4 канала v4.0-v5.0') do
  begin
    ImageIndex := CDeviceModuleImageIndex;
    SelectedIndex := CDeviceModuleImageIndex;
  end;
  lRootNode.Expand(True);
  lControllerNode.Expand(True);

  lButton := TButton.Create(Self);
  lButton.Parent := lButtonPanel;
  lButton.Left := 8;
  lButton.Top := 8;
  lButton.Width := 42;
  lButton.Height := 36;
  lButton.Caption := '+';
  lButton.Hint := 'Добавить устройство вручную';
  lButton.ShowHint := True;

  lButton := TButton.Create(Self);
  lButton.Parent := lButtonPanel;
  lButton.Left := 62;
  lButton.Top := 8;
  lButton.Width := 42;
  lButton.Height := 36;
  lButton.Caption := '-';
  lButton.Hint := 'Удалить устройство вручную';
  lButton.ShowHint := True;

  lButton := TButton.Create(Self);
  lButton.Parent := lButtonPanel;
  lButton.Left := 116;
  lButton.Top := 8;
  lButton.Width := 42;
  lButton.Height := 36;
  lButton.Caption := '...';
  lButton.Hint := 'Настроить выбранное устройство';
  lButton.ShowHint := True;

  lButton := TButton.Create(Self);
  lButton.Parent := lButtonPanel;
  lButton.Left := 170;
  lButton.Top := 8;
  lButton.Width := 42;
  lButton.Height := 36;
  lButton.Caption := '?';
  lButton.Hint := 'Автопоиск подключенных устройств';
  lButton.ShowHint := True;
end;

{ Вспомогательная заглушка вкладки для ещё не разработанных компонентов }
procedure TRecorderSettingsDialog.BuildPlaceholderTab(const ACaption: string);
var
  lTab: TTabSheet;
  lLabel: TLabel;
begin
  lTab := TTabSheet.Create(Self);
  lTab.PageControl := fPageControl;
  lTab.Caption := ACaption;

  lLabel := TLabel.Create(Self);
  lLabel.Parent := lTab;
  lLabel.Left := 16;
  lLabel.Top := 16;
  lLabel.Caption := 'Раздел будет заполнен после появления соответствующей модели.';
end;

{ Чтение конфигурации из объекта TRecorderRunControlSettings в UI элементы диалога }
procedure TRecorderSettingsDialog.SyncMeraFilesPathFromUi;
var
  lPath: string;
begin
  lPath := '';
  if fMeraFilesPathEdit <> nil then
    lPath := Trim(fMeraFilesPathEdit.Text);
  if (lPath = '') and (fRecorder.RunSettings <> nil) then
    lPath := Trim(fRecorder.RunSettings.MeraFilesPath);
  if lPath <> '' then
    SetRecorderMeraFilesPath(lPath);
end;

function NativeRecordRootOrMeraFiles(const APath: string): string;
var
  lPath: string;
begin
  lPath := Trim(APath);
  {$IFDEF UNIX}
  if Length(lPath) >= 2 then
    if lPath[2] = ':' then
      lPath := '';
  if (lPath <> '') and (Pos('\', lPath) > 0) then
    lPath := '';
  {$ELSE}
  if lPath <> '' then
    if lPath[1] = '/' then
      lPath := '';
  {$ENDIF}
  if lPath = '' then
    lPath := RecorderMeraFilesPath;
  Result := IncludeTrailingPathDelimiter(lPath);
end;

procedure TRecorderSettingsDialog.LoadFromSettings;
var
  I: Integer;
  lBindAddress: string;
  lRecordRootDir: string;
begin
  if fRecorder.RunSettings = nil then
    Exit;

  fStartManualRadio.Checked := fRecorder.RunSettings.StartCondition = rscManual;
  fStartLevelRadio.Checked := fRecorder.RunSettings.StartCondition = rscSignalLevel;
  fStartTriggerRadio.Checked := fRecorder.RunSettings.StartCondition = rscExternalTrigger;
  fStartChannelCombo.Text := fRecorder.RunSettings.StartChannelName;
  fStartEdgeCombo.ItemIndex := Ord(fRecorder.RunSettings.StartEdge);
  fStartLevelEdit.Text := FloatToStr(fRecorder.RunSettings.StartLevel);

  fStopManualRadio.Checked := fRecorder.RunSettings.StopCondition = rstopManual;
  fStopLevelRadio.Checked := fRecorder.RunSettings.StopCondition = rstopSignalLevel;
  fStopDurationRadio.Checked := fRecorder.RunSettings.StopCondition = rstopDuration;
  fStopDurationEdit.Text := FormatFloat('0.000000', fRecorder.RunSettings.StopDelayMs / 1000);
  fStopChannelCombo.Text := fRecorder.RunSettings.StopChannelName;
  fStopEdgeCombo.ItemIndex := Ord(fRecorder.RunSettings.StopEdge);
  fStopLevelEdit.Text := FloatToStr(fRecorder.RunSettings.StopLevel);

  if fStartChannelCombo.Text = '' then
    fStartChannelCombo.Text := 'MemTag';
  if fStopChannelCombo.Text = '' then
    fStopChannelCombo.Text := 'MemTag';

  fScreenUpdateEdit.Text := FormatFloat('0.###', fRecorder.RunSettings.ScreenUpdateMs / 1000);
  fBufferSecondsEdit.Text := FormatFloat('0.###', fRecorder.RunSettings.DisplayBufferMs / 1000);
  fDataUpdateEdit.Text := FormatFloat('0.###', fRecorder.RunSettings.DataUpdateMs / 1000);
  lRecordRootDir := NativeRecordRootOrMeraFiles(fRecorder.RunSettings.RecordRootDir);
  fWorkDirEdit.Text := lRecordRootDir;
  if fRecordShareNameEdit <> nil then
    fRecordShareNameEdit.Text := fRecorder.RunSettings.RecordShareName;
  if fMeraFilesPathEdit <> nil then
  begin
    if Trim(fRecorder.RunSettings.MeraFilesPath) <> '' then
      fMeraFilesPathEdit.Text := fRecorder.RunSettings.MeraFilesPath
    else
      fMeraFilesPathEdit.Text := RecorderMeraFilesPath;
  end;
  SyncMeraFilesPathFromUi;
  fFrameDirEdit.Text := lRecordRootDir + '0001';
  fResetTimeCheck.Checked := True;
  if cbNetworkInterface <> nil then
  begin
    RecorderEnumerateLocalIPv4(cbNetworkInterface.Items);
    lBindAddress := RecorderNetworkConfiguredBindAddress;
    if lBindAddress = '' then
      cbNetworkInterface.ItemIndex := 0
    else
    begin
      cbNetworkInterface.ItemIndex := -1;
      for I := 1 to cbNetworkInterface.Items.Count - 1 do
        if SameText(RecorderNetworkAddressFromDisplay(
          cbNetworkInterface.Items[I]), lBindAddress) then
        begin
          cbNetworkInterface.ItemIndex := I;
          Break;
        end;
      if cbNetworkInterface.ItemIndex < 0 then
      begin
        cbNetworkInterface.Items.Add(lBindAddress);
        cbNetworkInterface.ItemIndex := cbNetworkInterface.Items.Count - 1;
      end;
    end;
  end;

  UpdateConditionControls;
  if fRecorder.TagRegistry <> nil then
    fFrequencyBands.Assign(fRecorder.TagRegistry.FrequencyBands);
end;

{ Перенос настроек из UI в объект fRecorder.RunSettings }
procedure TRecorderSettingsDialog.StoreToSettings;
var
  lPreviousBindAddress, lPreviousMeraPath: string;
begin
  if fRecorder.RunSettings = nil then
    Exit;
  if fWorkstationChanged and (fCoordinatorClient <> nil) then
  begin
    fCoordinatorClient.SetWorkstationName(edWorkstationName.Text,
      cbUseComputerName.Checked);
    SetCoordinatorClient(fCoordinatorClient);
  end;

  { Внешние кнопки «Применить» и OK также должны сохранить текущую строку
    алгоритма, даже если внутренняя кнопка спектра не была нажата. }
  if (SelectedSpectrumConfigNode <> nil) or
    (SelectedRuntimeAlgorithm <> nil) then
    StoreSelectedAlgorithmSettings;
  SyncSpectrumSampleRatesFromTags;

  if fStartLevelRadio.Checked then
    fRecorder.RunSettings.StartCondition := rscSignalLevel
  else if fStartTriggerRadio.Checked then
    fRecorder.RunSettings.StartCondition := rscExternalTrigger
  else
    fRecorder.RunSettings.StartCondition := rscManual;

  fRecorder.RunSettings.StartChannelName := fStartChannelCombo.Text;
  fRecorder.RunSettings.StartEdge := TRecorderSignalEdge(fStartEdgeCombo.ItemIndex);
  fRecorder.RunSettings.StartLevel := ReadFloatEdit(fStartLevelEdit, fRecorder.RunSettings.StartLevel);

  if fStopLevelRadio.Checked then
    fRecorder.RunSettings.StopCondition := rstopSignalLevel
  else if fStopDurationRadio.Checked then
    fRecorder.RunSettings.StopCondition := rstopDuration
  else
    fRecorder.RunSettings.StopCondition := rstopManual;

  fRecorder.RunSettings.StopChannelName := fStopChannelCombo.Text;
  fRecorder.RunSettings.StopEdge := TRecorderSignalEdge(fStopEdgeCombo.ItemIndex);
  fRecorder.RunSettings.StopLevel := ReadFloatEdit(fStopLevelEdit, fRecorder.RunSettings.StopLevel);
  fRecorder.RunSettings.StopDelayMs := ReadSecondsAsMs(fStopDurationEdit, fRecorder.RunSettings.StopDelayMs);
  fRecorder.RunSettings.ScreenUpdateMs := ReadSecondsAsMs(fScreenUpdateEdit,
    fRecorder.RunSettings.ScreenUpdateMs);
  fRecorder.RunSettings.DisplayBufferMs := ReadSecondsAsMs(fBufferSecondsEdit,
    fRecorder.RunSettings.DisplayBufferMs);
  fRecorder.RunSettings.DataUpdateMs := ReadSecondsAsMs(fDataUpdateEdit,
    fRecorder.RunSettings.DataUpdateMs);
  fRecorder.RunSettings.RecordRootDir := IncludeTrailingPathDelimiter(Trim(fWorkDirEdit.Text));
  if fRecordShareNameEdit <> nil then
    fRecorder.RunSettings.RecordShareName := Trim(fRecordShareNameEdit.Text);
  if RecorderMachineStorageInitialized then
    lPreviousMeraPath := RecorderMachineMeraPath
  else
    lPreviousMeraPath := fRecorder.RunSettings.MeraFilesPath;
  try
    if fMeraFilesPathEdit <> nil then
    begin
      SetRecorderMeraFilesPath(fMeraFilesPathEdit.Text);
      fRecorder.RunSettings.MeraFilesPath := RecorderMeraFilesPath;
      fMeraFilesPathEdit.Text := fRecorder.RunSettings.MeraFilesPath;
    end
    else
      SetRecorderMeraFilesPath(fRecorder.RunSettings.MeraFilesPath);
    fRecorder.RunSettings.RequireValid;
    if fRecorder.TagRegistry <> nil then
    begin
      fRecorder.TagRegistry.SpectrumConfigs.Assign(fSpectrumConfigTree);
      fRecorder.TagRegistry.FrequencyBands.Assign(fFrequencyBands);
    end;
    if cbNetworkInterface <> nil then
    begin
      lPreviousBindAddress := RecorderNetworkConfiguredBindAddress;
      try
        if cbNetworkInterface.ItemIndex <= 0 then
          SetRecorderNetworkBindAddress('')
        else
          SetRecorderNetworkBindAddress(
            RecorderNetworkAddressFromDisplay(cbNetworkInterface.Text));
        RecorderSaveNetworkBindAddress;
      except
        SetRecorderNetworkBindAddress(lPreviousBindAddress);
        raise;
      end;
    end;
    { Commit the machine path only after earlier Apply steps succeed. }
    if RecorderMachineStorageInitialized and
      (fRecorder.RunSettings.MeraFilesPath <> RecorderMachineMeraPath) then
      try
        SaveRecorderMachineStorage(fRecorder.RunSettings.MeraFilesPath);
      except
        on E: ERecorderMachineStorageCommitUncertain do
          raise ERecorderMachineStorageCommitUncertain.Create(
            E.Message + ' Earlier settings, including network interface, may already be applied.');
        on E: Exception do
          raise Exception.Create(E.Message +
            ' Earlier settings, including network interface, may already be applied.');
      end;
  except
    on E: ERecorderMachineStorageCommitUncertain do
    begin
      if RecorderMachineStorageCommitUncertain then
      begin
        { The persisted value cannot be verified. Keep the last known safe
          runtime path; the storage remains locked for writes until restart. }
        SetRecorderMeraFilesPath(lPreviousMeraPath);
        fRecorder.RunSettings.MeraFilesPath := lPreviousMeraPath;
      end
      else
      begin
        SetRecorderMeraFilesPath(RecorderMachineMeraPath);
        fRecorder.RunSettings.MeraFilesPath := RecorderMachineMeraPath;
      end;
      raise;
    end;
    else
    begin
      SetRecorderMeraFilesPath(lPreviousMeraPath);
      fRecorder.RunSettings.MeraFilesPath := lPreviousMeraPath;
      raise;
    end;
  end;
end;

{ Включение/выключение контроллеров в зависимости от выбранных триггеров старта/останова }
procedure TRecorderSettingsDialog.UpdateConditionControls;
var
  lStartLevel: Boolean;
  lStopLevel: Boolean;
  lStopDuration: Boolean;
begin
  lStartLevel := fStartLevelRadio.Checked;
  fStartChannelCombo.Enabled := lStartLevel;
  fStartEdgeCombo.Enabled := lStartLevel;
  fStartLevelEdit.Enabled := lStartLevel;
  fStartTriggerEdit.Enabled := fStartTriggerRadio.Checked;

  lStopLevel := fStopLevelRadio.Checked;
  lStopDuration := fStopDurationRadio.Checked;
  fStopChannelCombo.Enabled := lStopLevel;
  fStopEdgeCombo.Enabled := lStopLevel;
  fStopLevelEdit.Enabled := lStopLevel;
  fStopDurationEdit.Enabled := lStopDuration;
end;

{ Безопасное чтение вещественного числа из TEdit с учётом локали }
function TRecorderSettingsDialog.ReadFloatEdit(AEdit: TEdit; ADefault: Double): Double;
var
  lText: string;
begin
  lText := Trim(AEdit.Text);
  lText := StringReplace(lText, '.', DefaultFormatSettings.DecimalSeparator,
    [rfReplaceAll]);
  lText := StringReplace(lText, ',', DefaultFormatSettings.DecimalSeparator,
    [rfReplaceAll]);
  if not TryStrToFloat(lText, Result) then
    Result := ADefault;
end;

{ Чтение секунд из UI и перевод в миллисекунды }
function TRecorderSettingsDialog.ReadSecondsAsMs(AEdit: TEdit;
  ADefaultMs: Cardinal): Cardinal;
var
  lSeconds: Double;
begin
  lSeconds := ReadFloatEdit(AEdit, ADefaultMs / 1000);
  if lSeconds < 0 then
    lSeconds := 0;
  Result := Round(lSeconds * 1000);
end;


procedure TRecorderSettingsDialog.WorkDirBrowseClick(Sender: TObject);
var
  lDir: string;
begin
  lDir := NativeRecordRootOrMeraFiles(fWorkDirEdit.Text);
  if not SelectDirectory('Выберите рабочий каталог для записи MERA-файлов', '', lDir) then
    Exit;
  fWorkDirEdit.Text := IncludeTrailingPathDelimiter(lDir);
  fFrameDirEdit.Text := IncludeTrailingPathDelimiter(lDir) + '0001';
end;

procedure TRecorderSettingsDialog.MeraFilesPathBrowseClick(Sender: TObject);
var
  lDir: string;
begin
  if fMeraFilesPathEdit = nil then
    Exit;
  lDir := Trim(fMeraFilesPathEdit.Text);
  if lDir = '' then
    lDir := RecorderMeraFilesPath;
  if SelectDirectory('Каталог Mera Files', '', lDir) then
    fMeraFilesPathEdit.Text := ExcludeTrailingPathDelimiter(lDir);
end;
procedure TRecorderSettingsDialog.SetCoordinatorClient(
  AClient: TRecorderCoordinatorClient);
var
  lName: string;
  lUseComputerName: Boolean;
begin
  fCoordinatorClient := AClient;
  gbWorkstation.Enabled := AClient <> nil;
  if AClient = nil then Exit;
  AClient.GetWorkstationName(lName, lUseComputerName);
  fWorkstationUpdating := True;
  try
    edWorkstationName.Text := lName;
    cbUseComputerName.Checked := lUseComputerName;
    fWorkstationChanged := False;
  finally
    fWorkstationUpdating := False;
  end;
end;

procedure TRecorderSettingsDialog.WorkstationNameChanged(Sender: TObject);
begin
  if fWorkstationUpdating then Exit;
  fWorkstationUpdating := True;
  try
    cbUseComputerName.Checked := False;
    fWorkstationChanged := True;
  finally
    fWorkstationUpdating := False;
  end;
end;

procedure TRecorderSettingsDialog.UseComputerNameChanged(Sender: TObject);
begin
  if fWorkstationUpdating then Exit;
  fWorkstationUpdating := True;
  try
    if cbUseComputerName.Checked then
      edWorkstationName.Text := RecorderComputerName;
    fWorkstationChanged := True;
  finally
    fWorkstationUpdating := False;
  end;
end;

procedure TRecorderSettingsDialog.ApplyButtonClick(Sender: TObject);
begin
  StoreToSettings;
  ApplySpectrumConfiguration;
end;

function TRecorderSettingsDialog.TagCanZeroBalance(Sender: TObject;
  ARegistry: TRecorderTagRegistry; ATags: TList): Boolean;
begin
  Result := RecorderCanZeroBalanceTags(ATags, fRecorder.DataSources);
end;

procedure TRecorderSettingsDialog.ShowSelectedHardwareSourceAddress;
var
  lSourceId: string;
  lCanEdit: Boolean;
begin
  if (edHardwareSourceAddress = nil) or
    (btnHardwareSourceAddressApply = nil) then
    Exit;
  lSourceId := SelectedHardwareSourceId;
  lCanEdit := (lSourceId <> '') and
    (not RecorderIsVirtualTagSource(lSourceId)) and
    (fRecorder <> nil) and (fRecorder.TagRegistry <> nil);
  edHardwareSourceAddress.Enabled := lCanEdit;
  btnHardwareSourceAddressApply.Enabled := lCanEdit;
  if not lCanEdit then
    edHardwareSourceAddress.Text := ''
  else
    edHardwareSourceAddress.Text := RecorderConfiguredSourceAddress(
      fRecorder.TagRegistry, lSourceId);
end;

procedure TRecorderSettingsDialog.HardwareSourceAddressApplyClick(
  Sender: TObject);
var
  I: Integer;
  lSourceId: string;
  lError: string;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) or
    (edHardwareSourceAddress = nil) then
    Exit;
  lSourceId := SelectedHardwareSourceId;
  if lSourceId = '' then
    Exit;
  if not RecorderSetConfiguredSourceAddress(fRecorder.TagRegistry, lSourceId,
    Trim(edHardwareSourceAddress.Text), lError) then
  begin
    MessageDlg('Адрес источника', lError, mtError, [mbOK], 0);
    Exit;
  end;
  fDataSourcesChanged := True;
  PopulateHardwareTree;
  for I := 0 to fHardwareTree.Items.Count - 1 do
    if SameText(RecorderHardwareTreeSourceId(fHardwareTree.Items[I]),
      lSourceId) then
    begin
      fHardwareTree.Selected := fHardwareTree.Items[I];
      Break;
    end;
  PopulateChannelGrids;
  ShowSelectedHardwareSourceAddress;
end;



procedure TRecorderSettingsDialog.OkButtonClick(Sender: TObject);
begin
  StoreToSettings;
  RemoveTagsFromDeletedSources;
  RemoveOrphanSpectrumEstimateTags;
  if fSourceProbe <> nil then
    fSourceProbe.SyncToRegistry;
  RemoveTagsFromDeletedSources;
  CreateSelectedMeraTags;
  ModalResult := mrOk;
end;

procedure TRecorderSettingsDialog.ConditionChanged(Sender: TObject);
begin
  UpdateConditionControls;
end;

{ Добавление нового устройства путём импорта сигналов из файла Mera }
procedure TRecorderSettingsDialog.btnDeviceAddClick(Sender: TObject);
var
  lDialog: TOpenDialog;
begin
  if MessageDlg('Добавление устройства', 'Mera file', mtConfirmation,
    [mbOK, mbCancel], 0) <> mrOk then
    Exit;

  lDialog := TOpenDialog.Create(Self);
  try
    lDialog.Title := 'Mera file';
    lDialog.Filter := 'Mera file (*.mera)|*.mera|All files (*.*)|*.*';
    lDialog.InitialDir := ExtractFilePath(CMeraSampleFile);
    lDialog.FileName := ExtractFileName(CMeraSampleFile);
    if lDialog.Execute then
    begin
      LoadMeraFile(lDialog.FileName);
      if fPageControl <> nil then
        fPageControl.ActivePageIndex := 1;
    end;
  finally
    lDialog.Free;
  end;
end;

{ Назначение картинки кнопкам с глифом }
procedure TRecorderSettingsDialog.btnChannelAddClick(Sender: TObject);
var
  lSignal: TMeraSignalInfo;
  lSelection: TGridRect;
  lRow: Integer;
  lTop: Integer;
  lBottom: Integer;
begin
  if fAvailableChannelsGrid = nil then
    Exit;

  lSelection := fAvailableChannelsGrid.Selection;
  lTop := lSelection.Top;
  lBottom := lSelection.Bottom;
  if lTop > lBottom then
  begin
    lTop := lSelection.Bottom;
    lBottom := lSelection.Top;
  end;

  for lRow := lBottom downto lTop do
  begin
    lSignal := AvailableSignalByGridRow(lRow);
    if lSignal <> nil then
      lSignal.Selected := True;
  end;
  CreateSelectedMeraTags;
  fDataSourcesChanged := True;
  MarkSignalsFromRegistry;
  PopulateChannelGrids;
end;

{ Исключение каналов из активного списка }
procedure TRecorderSettingsDialog.btnChannelRemoveClick(Sender: TObject);
var
  lSelection: TGridRect;
  lRow: Integer;
  lTop: Integer;
  lBottom: Integer;
  lTag: TRecorderTag;
begin
  if fSelectedChannelsGrid = nil then
    Exit;

  lSelection := fSelectedChannelsGrid.Selection;
  lTop := lSelection.Top;
  lBottom := lSelection.Bottom;
  if lTop > lBottom then
  begin
    lTop := lSelection.Bottom;
    lBottom := lSelection.Top;
  end;

  for lRow := lBottom downto lTop do
  begin
    lTag := SelectedTagByGridRow(lRow);
    if (lTag <> nil) and (fRecorder.TagRegistry <> nil) then
      fRecorder.TagRegistry.RemoveTag(lTag);
  end;
  MarkSignalsFromRegistry;
  fDataSourcesChanged := True;
  PopulateHardwareTree;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.fSelectedChannelsGridKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key <> VK_DELETE then
    Exit;
  btnChannelRemoveClick(Sender);
  Key := 0;
end;

procedure TRecorderSettingsDialog.fAvailableChannelsGridDblClick(Sender: TObject);
var
  lSignal: TMeraSignalInfo;
begin
  if fAvailableChannelsGrid = nil then
    Exit;

  lSignal := AvailableSignalByGridRow(fAvailableChannelsGrid.Row);
  if lSignal = nil then
    Exit;

  lSignal.Selected := True;
  CreateSelectedMeraTags;
  fDataSourcesChanged := True;
  MarkSignalsFromRegistry;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.btnChannelEditClick(Sender: TObject);
begin
  OpenSelectedChannelTagSettings;
end;

function TagTableDialogInitialDir(ARecorder: TRecorder): string;
var
  lProjectDir: string;
begin
  Result := '';
  if (ARecorder <> nil) and (ARecorder.SqlDbManager <> nil) then
  begin
    lProjectDir := ExtractFileDir(
      ARecorder.SqlDbManager.ConfigFileName);
    Result := ExtractFileDir(ExcludeTrailingPathDelimiter(lProjectDir));
  end;
  if (Result <> '') and DirectoryExists(Result) then
    Exit;

  Result := ExcludeTrailingPathDelimiter(RecorderMeraFilesPath);
  if (Result = '') or (not DirectoryExists(Result)) then
    Result := ExcludeTrailingPathDelimiter(GetUserDir);
end;

procedure TRecorderSettingsDialog.InitializePluginPage;
begin
  fPluginList := lvPlugins;
  btnPluginAdd.OnClick := @AddPluginClick;
  btnPluginDelete.OnClick := @DeletePluginClick;
  fPluginList.OnDblClick := @PluginDblClick;
  fPluginList.Hint := 'Двойной щелчок по LuaCalcPlugin открывает расчётные скрипты';
  fPluginList.ShowHint := True;
  lbPluginDirectory.Caption := UTF8Encode('Каталог: ') +
    RecorderPluginDirectory;
end;

procedure TRecorderSettingsDialog.PluginDblClick(Sender: TObject);
var
  lFileName: string;
begin
  if (fPluginList.Selected = nil) or
    (fPluginList.Selected.Index >= fPluginCatalog.Count) then Exit;
  lFileName := ChangeFileExt(ExtractFileName(
    fPluginCatalog.Entries[fPluginList.Selected.Index].FileName), '');
  if SameText(lFileName, 'LuaCalcPlugin') then
    ConfigureLuaCalcClick(Sender);
end;

procedure TRecorderSettingsDialog.ConfigureLuaCalcClick(Sender: TObject);
var
  lOldTagCount: Integer;
begin
  if (fPluginRuntime = nil) or (fPluginRuntime.ProjectDirectory = '') then
  begin
    MessageDlg('Сначала сохраните проект.', mtInformation, [mbOK], 0);
    Exit;
  end;
  lOldTagCount := fRecorder.TagRegistry.TagCount;
  ShowLuaCalcSettings(Self, fPluginRuntime.ProjectDirectory,
    fRecorder.TagRegistry);
  if fRecorder.TagRegistry.TagCount <> lOldTagCount then
  begin
    fDataSourcesChanged := True;
    PopulateChannelGrids;
  end;
  fPluginRuntime.NotifyAll(PN_RCLOADCONFIG);
end;

procedure TRecorderSettingsDialog.RefreshPluginList(Sender: TObject);
var
  I: Integer;
  lEntry: TRecorderPluginEntry;
  lItem: TListItem;
  lLoadedPath: string;
  lLoadedVersion: string;
  lExpectedPath: string;
begin
  if (fPluginCatalog = nil) or (fPluginList = nil) then
    Exit;
  fPluginList.Items.BeginUpdate;
  try
    fPluginList.Items.Clear;
    for I := 0 to fPluginCatalog.Count - 1 do
    begin
      lEntry := fPluginCatalog.Entries[I];
      lItem := fPluginList.Items.Add;
      lItem.Caption := ExtractFileName(lEntry.FileName);
      if SameText(ChangeFileExt(ExtractFileName(lEntry.FileName), ''),
        'SampleInfoPlugin') then
        lItem.SubItems.Add('Осциллограмма')
      else
        lItem.SubItems.Add(lEntry.Name);
      if lEntry.IsValid then
        lItem.SubItems.Add(lEntry.Description)
      else
        lItem.SubItems.Add(lEntry.ErrorText);
      lItem.SubItems.Add(lEntry.Vendor);
      if lEntry.IsValid then
        lItem.SubItems.Add(Format('%d.%d.%d.%d', [lEntry.Version,
          lEntry.SubVersion, lEntry.BugFix, lEntry.BuildNumber]))
      else
        lItem.SubItems.Add('—');
      lExpectedPath := ExpandFileName(IncludeTrailingPathDelimiter(
        RecorderPluginDirectory) + ExtractFileName(lEntry.FileName));
      if (fPluginRuntime <> nil) and
        fPluginRuntime.LoadedPluginDetails(lEntry.FileName,
          lLoadedPath, lLoadedVersion) then
      begin
        lItem.SubItems.Add(lLoadedVersion);
        lItem.SubItems.Add(lLoadedPath);
      end
      else
      begin
        lItem.SubItems.Add('не загружен');
        lItem.SubItems.Add(lExpectedPath);
      end;
    end;
  finally
    fPluginList.Items.EndUpdate;
  end;
end;

procedure TRecorderSettingsDialog.LoadPluginList;
var
  lProjectDir: string;
begin
  fPluginConfigFileName := RecorderPluginConfigFileName;
  if (fRecorder <> nil) and (fRecorder.SqlDbManager <> nil) then
  begin
    lProjectDir := ExtractFileDir(fRecorder.SqlDbManager.ConfigFileName);
    if lProjectDir <> '' then
      MigrateRecorderPluginConfig(lProjectDir);
  end;
  LoadRecorderPluginConfig(fPluginConfigFileName, fPluginCatalog);
  RefreshPluginList(nil);
end;

procedure TRecorderSettingsDialog.SavePluginList;
begin
  if fPluginConfigFileName <> '' then
    SaveRecorderPluginConfig(fPluginConfigFileName, fPluginCatalog);
end;

procedure TRecorderSettingsDialog.AddPluginClick(Sender: TObject);
var
  lDialog: TOpenDialog;
  lEntry: TRecorderPluginEntry;
  lInfo, lFileName: string;
  I: Integer;
begin
  if fPluginConfigFileName = '' then
  begin
    MessageDlg('Файл настроек RecorderLnx недоступен.', mtError, [mbOK], 0);
    Exit;
  end;
  lDialog := TOpenDialog.Create(Self);
  try
    lDialog.Title := 'Выбор библиотеки плагина';
    lDialog.InitialDir := RecorderPluginDirectory;
    {$IFDEF WINDOWS}
    lDialog.Filter := 'Плагины (*.dll)|*.dll';
    {$ELSE}
    lDialog.Filter := 'Плагины (*.so)|*.so';
    {$ENDIF}
    if not lDialog.Execute then
      Exit;
    lEntry := RecorderReadPluginInfoFile(lDialog.FileName);
    try
      if not lEntry.IsValid then
      begin
        MessageDlg(UTF8Encode('Плагин не добавлен: ') + lEntry.ErrorText,
          mtError, [mbOK], 0);
        Exit;
      end;
      lFileName := ExtractFileName(lEntry.FileName);
      for I := 0 to fPluginCatalog.Count - 1 do
        if SameText(ExtractFileName(fPluginCatalog.Entries[I].FileName),
          lFileName) then
        begin
          MessageDlg(UTF8Encode('Плагин уже добавлен: ') + lFileName,
            mtInformation, [mbOK], 0);
          Exit;
        end;
      lInfo := UTF8Encode('Выбранный файл: ') + lEntry.FileName + LineEnding +
        UTF8Encode('Путь после добавления: ') + ExpandFileName(
          IncludeTrailingPathDelimiter(RecorderPluginDirectory) +
          lFileName) + LineEnding +
        UTF8Encode('Название: ') + lEntry.Name + LineEnding +
        UTF8Encode('Описание: ') + lEntry.Description + LineEnding +
        UTF8Encode('Разработчик: ') + lEntry.Vendor + LineEnding +
        UTF8Encode('Версия: ') + Format('%d.%d.%d.%d', [lEntry.Version,
          lEntry.SubVersion, lEntry.BugFix, lEntry.BuildNumber]) +
        LineEnding + LineEnding + UTF8Encode('Добавить этот плагин?');
      if MessageDlg('Сведения о плагине', lInfo,
        mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
        Exit;
      try
        lEntry.FileName := RecorderInstallPluginFile(lEntry.FileName);
      except
        on E: Exception do
        begin
          MessageDlg(UTF8Encode('Не удалось добавить плагин: ') + E.Message,
            mtError, [mbOK], 0);
          Exit;
        end;
      end;
      fPluginCatalog.Add(lEntry);
      lEntry := nil;
      try
        SavePluginList;
      except
        on E: Exception do
        begin
          fPluginCatalog.Delete(fPluginCatalog.Count - 1);
          MessageDlg(UTF8Encode('Не удалось сохранить список плагинов: ') +
            E.Message,
            mtError, [mbOK], 0);
          Exit;
        end;
      end;
      RefreshPluginList(nil);
    finally
      lEntry.Free;
    end;
  finally
    lDialog.Free;
  end;
end;

procedure TRecorderSettingsDialog.DeletePluginClick(Sender: TObject);
var
  lIndex: Integer;
begin
  if (fPluginList = nil) or (fPluginList.Selected = nil) then
    Exit;
  lIndex := fPluginList.Selected.Index;
  if MessageDlg('Удалить плагин из конфигурации?' + LineEnding +
    'После перезапуска компоненты этого плагина не будут загружены,' +
    ' пока плагин не будет добавлен снова.',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  fPluginCatalog.Delete(lIndex);
  try
    SavePluginList;
  except
    on E: Exception do
    begin
      LoadRecorderPluginConfig(fPluginConfigFileName, fPluginCatalog);
      RefreshPluginList(nil);
      MessageDlg(UTF8Encode('Не удалось сохранить список плагинов: ') +
        E.Message,
        mtError, [mbOK], 0);
      Exit;
    end;
  end;
  RefreshPluginList(nil);
end;

procedure TRecorderSettingsDialog.PublishRecordDirClick(Sender: TObject);
var
  lDirectory, lShareName: string;
  lOutput: TStringList;
  lProcess: TProcess;
  lIsMeraFiles: Boolean;
  {$IFDEF MSWINDOWS}
  lExec: TShellExecuteInfoW;
  lArgs, lExe: UnicodeString;
  lExitCode: DWORD;
  {$ENDIF}
begin
  lIsMeraFiles := (Sender is TButton) and (TButton(Sender).Tag = 1);
  if lIsMeraFiles then
  begin
    lDirectory := ExcludeTrailingPathDelimiter(Trim(fMeraFilesPathEdit.Text));
    lShareName := 'MeraFiles';
  end
  else begin
  lDirectory := ExcludeTrailingPathDelimiter(Trim(fWorkDirEdit.Text));
  if fRecordShareNameEdit <> nil then
    lShareName := Trim(fRecordShareNameEdit.Text)
  else
    lShareName := Trim(fRecorder.RunSettings.RecordShareName);
  end;
  if not DirectoryExists(lDirectory) then
  begin
    MessageDlg('Публикация каталога',
      UTF8Encode('Каталог не существует: ') +
      lDirectory, mtError, [mbOK], 0);
    Exit;
  end;
  if lShareName = '' then
  begin
    MessageDlg('Публикация каталога', 'Введите сетевое имя ресурса.',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  {$IFDEF UNIX}
  if not FileExists(CShareFolderHelper) then
  begin
    MessageDlg('Публикация каталога', 'Не установлена системная утилита ' +
      CShareFolderHelper, mtError, [mbOK], 0);
    Exit;
  end;
  lProcess := TProcess.Create(nil);
  lOutput := TStringList.Create;
  try
    try
      lProcess.Executable := 'pkexec';
      lProcess.Parameters.Add(CShareFolderHelper);
      lProcess.Parameters.Add(lDirectory);
      lProcess.Parameters.Add(lShareName);
      lProcess.Options := [poUsePipes, poStderrToOutput, poWaitOnExit];
      lProcess.Execute;
      lOutput.LoadFromStream(lProcess.Output);
      if lProcess.ExitStatus = 0 then
      begin
        if not lIsMeraFiles then
          fRecorder.RunSettings.RecordShareName := lShareName;
        MessageDlg('Публикация каталога',
          'Каталог доступен как сетевой ресурс ' + lShareName + '.',
          mtInformation, [mbOK], 0);
      end
      else
        MessageDlg('Публикация каталога',
          'Не удалось опубликовать каталог. Код ошибки: ' +
          IntToStr(lProcess.ExitStatus) + LineEnding + Trim(lOutput.Text),
          mtError, [mbOK], 0);
    except
      on E: Exception do MessageDlg('Публикация каталога',
        'Не удалось запустить публикацию: ' + E.Message,
        mtError, [mbOK], 0);
    end;
  finally
    lOutput.Free;
    lProcess.Free;
  end;
  {$ELSE}
  {$IFDEF MSWINDOWS}
  if (Pos('"', lDirectory) > 0) or (Pos('"', lShareName) > 0) then
  begin
    MessageDlg('Публикация каталога', 'Недопустимые символы в пути или имени ресурса.',
      mtError, [mbOK], 0);
    Exit;
  end;
  lExe := UTF8Decode(SysUtils.GetEnvironmentVariable('SystemRoot') + '\System32\net.exe');
  lArgs := UTF8Decode('share "' + lShareName + '=' + lDirectory + '"');
  FillChar(lExec, SizeOf(lExec), 0);
  lExec.cbSize := SizeOf(lExec);
  lExec.fMask := SEE_MASK_NOCLOSEPROCESS;
  lExec.lpVerb := 'runas';
  lExec.lpFile := PWideChar(lExe);
  lExec.lpParameters := PWideChar(lArgs);
  lExec.nShow := SW_HIDE;
  if not ShellExecuteExW(@lExec) then
  begin
    MessageDlg('Публикация каталога', 'Не удалось запустить публикацию с правами администратора.',
      mtError, [mbOK], 0);
    Exit;
  end;
  try
    WaitForSingleObject(lExec.hProcess, INFINITE);
    if GetExitCodeProcess(lExec.hProcess, lExitCode) and (lExitCode = 0) then
      MessageDlg('Публикация каталога', 'Каталог опубликован как ' + lShareName + '.',
        mtInformation, [mbOK], 0)
    else
      MessageDlg('Публикация каталога', 'Не удалось создать ресурс. Проверьте права и наличие ресурса с таким именем.',
        mtError, [mbOK], 0);
  finally
    CloseHandle(lExec.hProcess);
  end;
  {$ELSE}
  MessageDlg('Публикация каталога', 'Публикация не поддерживается на этой системе.',
    mtInformation, [mbOK], 0);
  {$ENDIF}
  {$ENDIF}
end;

function TagTableImportSummary(
  const AResult: TRecorderTagTableExchangeResult): string;
const
  CVisibleWarningCount = 5;
var
  I, lCount: Integer;
begin
  Result := Format(
    'Обновлено тегов: %d'#13#10 +
    'Пропущено строк: %d (нет на этом Recorder: %d)',
    [AResult.UpdatedTags, AResult.SkippedRows, AResult.MissingTags]);
  if AResult.Warnings.Count = 0 then
    Exit;

  Result := Result + #13#10#13#10 + UTF8Encode('Предупреждения:');
  lCount := Min(AResult.Warnings.Count, CVisibleWarningCount);
  for I := 0 to lCount - 1 do
    Result := Result + #13#10 + AResult.Warnings[I];
  if AResult.Warnings.Count > lCount then
    Result := Result + #13#10 + Format('Ещё предупреждений: %d',
      [AResult.Warnings.Count - lCount]);
end;

{ Applies an imported MIC-185 frequency through the device-wide configuration.
  MIC-185 cannot use independent measurement rates for separate channels. }
procedure ApplyImportedMic185Frequencies(ARecorder: TRecorder;
  ASourceProbe: TRecorderSettingsSourceProbe;
  var AResult: TRecorderTagTableExchangeResult);
var
  I: Integer;
  lFormat: TFormatSettings;
  lFrequencyHz: Double;
  lHost: string;
  lPort: Word;
  lSourceId: string;
  lValue: string;
begin
  if (ARecorder = nil) or (ARecorder.TagRegistry = nil) or
    (AResult.ImportedPollFrequencies = nil) then
    Exit;
  lFormat := DefaultFormatSettings;
  lFormat.DecimalSeparator := '.';
  for I := 0 to AResult.ImportedPollFrequencies.Count - 1 do
  begin
    lSourceId := AResult.ImportedPollFrequencies.Names[I];
    if not TryParseRecorderMic185SourceId(lSourceId, lHost, lPort) then
      Continue;
    lValue := AResult.ImportedPollFrequencies.ValueFromIndex[I];
    if lValue = '*' then
    begin
      AResult.Warnings.Add(Format(
        'MIC-185 %s: в таблице указаны разные частоты; частота прибора не изменена.',
        [lSourceId]));
      Continue;
    end;
    if not TryStrToFloat(lValue, lFrequencyHz, lFormat) then
      Continue;
    RecorderMic185ApplySourceFrequency(ARecorder.TagRegistry, lSourceId,
      lFrequencyHz, ARecorder.RunSettings.DataUpdateMs);
    { The probe also supplies frequencies when OK synchronizes sources.
      Refresh its cached signals so they cannot restore the old rate. }
    if ASourceProbe <> nil then
      ASourceProbe.BuildMic185(lSourceId);
  end;
end;

procedure TRecorderSettingsDialog.btnChannelImportClick(Sender: TObject);
var
  lDialog: TOpenDialog;
  lResult: TRecorderTagTableExchangeResult;
  lMessage: string;
  lBeforeProgramming: string;

  function ProgrammingState: string;
  var
    I: Integer;
    lIds: TStringList;
  begin
    Result := '';
    lIds := TStringList.Create;
    try
      lIds.CaseSensitive := False;
      lIds.Sorted := True;
      lIds.Duplicates := dupIgnore;
      for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
        lIds.Add(RecorderNormalizeTagSourceId(
          fRecorder.TagRegistry.Tags[I].SourceId));
      for I := 0 to lIds.Count - 1 do
        Result := Result + lIds[I] + '=' +
          RecorderSourceProgrammingSignatureById(fRecorder.TagRegistry,
            lIds[I]) + #10;
    finally
      lIds.Free;
    end;
  end;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;

  lDialog := TOpenDialog.Create(Self);
  try
    try
      lDialog.Title := 'Импорт списка тегов';
      lDialog.Filter := 'Таблицы LibreOffice/OpenOffice (*.ods;*.csv)|*.ods;*.csv|Все файлы|*.*';
      lDialog.DefaultExt := 'ods';
      lDialog.InitialDir := TagTableDialogInitialDir(fRecorder);
      if not lDialog.Execute then
        Exit;

      RecorderTagTableExchangeResultInit(lResult);
      try
        lBeforeProgramming := ProgrammingState;
        ImportRecorderTagsFromTable(fRecorder.TagRegistry,
          fRecorder.SqlDbManager.Config, lDialog.FileName, lResult);
        ApplyImportedMic185Frequencies(fRecorder, fSourceProbe, lResult);
        fRecorder.SqlDbManager.SaveConfig;
        MarkSignalsFromRegistry;
        PopulateHardwareTree;
        PopulateChannelGrids;
        SyncSpectrumSampleRatesFromTags;
        LoadSelectedAlgorithmSettings;
        PopulateAlgorithmsTree;
        fDataSourcesChanged := fDataSourcesChanged or
          (lBeforeProgramming <> ProgrammingState);
        lMessage := TagTableImportSummary(lResult);
        MessageDlg('Импорт списка тегов', lMessage, mtInformation, [mbOK], 0);
      finally
        RecorderTagTableExchangeResultDone(lResult);
      end;
    except
      on E: Exception do
        MessageDlg('Импорт списка тегов', E.Message, mtError, [mbOK], 0);
    end;
  finally
    lDialog.Free;
  end;
end;

procedure TRecorderSettingsDialog.btnChannelExportClick(Sender: TObject);
var
  lDialog: TSaveDialog;
  lResult: TRecorderTagTableExchangeResult;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;

  lDialog := TSaveDialog.Create(Self);
  try
    try
      lDialog.Title := 'Экспорт списка тегов';
      lDialog.Filter := 'OpenDocument Calc (*.ods)|*.ods|CSV (*.csv)|*.csv|Все файлы|*.*';
      lDialog.DefaultExt := 'ods';
      lDialog.FileName := 'recorder_tags.ods';
      lDialog.InitialDir := TagTableDialogInitialDir(fRecorder);
      if not lDialog.Execute then
        Exit;

      RecorderTagTableExchangeResultInit(lResult);
      try
        ExportRecorderTagsToTable(fRecorder.TagRegistry,
          fRecorder.SqlDbManager.Config, lDialog.FileName, lResult);
        MessageDlg('Экспорт списка тегов',
          Format('Экспортировано тегов: %d', [lResult.ExportedTags]),
          mtInformation, [mbOK], 0);
      finally
        RecorderTagTableExchangeResultDone(lResult);
      end;
    except
      on E: Exception do
        MessageDlg('Экспорт списка тегов', E.Message, mtError, [mbOK], 0);
    end;
  finally
    lDialog.Free;
  end;
end;

procedure TRecorderSettingsDialog.btnCreateVirtualTagClick(Sender: TObject);
var
  lName: string;
  lTag: TRecorderTag;
  lIsVector: Boolean;
  lFrequencyHz: Double;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;
  if not ShowRecorderVirtualTagDialog(Self, lName, lIsVector,
    lFrequencyHz) then
    Exit;
  lName := Trim(lName);
  if lName = '' then
  begin
    MessageDlg('Создание виртуального тега', 'Имя тега не может быть пустым.',
      mtWarning, [mbOK], 0);
    Exit;
  end;
  RemoveTagsFromDeletedSources;
  if fRecorder.TagRegistry.FindByName(lName) <> nil then
  begin
    MessageDlg('Создание виртуального тега',
      UTF8Encode('Тег с именем "') + lName +
        UTF8Encode('" уже существует.'), mtWarning, [mbOK], 0);
    Exit;
  end;
  lTag := fRecorder.TagRegistry.CreateTag(lName, 4096, True);
  lTag.PollFrequencyHz := lFrequencyHz;
  lTag.SourceId := 'manual';
  if lIsVector then
    lTag.SourceValueMode := 'vector'
  else
    lTag.SourceValueMode := 'scalar';
  lTag.Address := 'virtual.' + lName;
  lTag.ModuleType := 'Virtual';
  if lIsVector then
    lTag.Description := 'Пользовательский виртуальный векторный тег'
  else
    lTag.Description := 'Пользовательский виртуальный скалярный тег';
  lTag.UnitName := '-';
  lTag.AutoUnit := False;
  fDataSourcesChanged := True;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.fSelectedChannelsGridDblClick(Sender: TObject);
begin
  OpenSelectedChannelTagSettings;
end;

procedure TRecorderSettingsDialog.fSelectedChannelsGridMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  lGrid: TStringGrid;
  lCol: LongInt;
  lRow: LongInt;

  function HeaderResizeHit(AGrid: TStringGrid; AX, ACol: Integer): Boolean;
  var
    lBounds: TRect;
  begin
    Result := False;
    if (AGrid = nil) or (ACol < 0) then
      Exit;

    lBounds := AGrid.CellRect(ACol, 0);
    Result := (Abs(AX - lBounds.Left) <= 4) or
      (Abs(AX - lBounds.Right) <= 4);
  end;
begin
  lGrid := TStringGrid(Sender);
  if (Button <> mbLeft) or (lGrid = nil) then
    Exit;

  lGrid.MouseToCell(X, Y, lCol, lRow);
  if lRow = 0 then
  begin
    if (lGrid = fSelectedChannelsGrid) and (lCol >= 1) and (lCol <= 9) and
      (lCol <> 6) and
      (not HeaderResizeHit(lGrid, X, lCol)) then
      SortSelectedChannelsByColumn(lCol);
    Exit;
  end;

  { Leave modifier clicks to TStringGrid: it uses the previous pivot to
    extend the range. Resetting Selection here destroys Shift selection. }
  if (ssShift in Shift) or (ssCtrl in Shift) then
  begin
    fCanDrag := False;
    fDragSelectActive := False;
    fSelectingGrid := nil;
    Exit;
  end;

  if (lRow >= lGrid.Selection.Top) and (lRow <= lGrid.Selection.Bottom) then
  begin
    fCanDrag := True;
    fDragStartPt := Point(X, Y);
    fDragSelectActive := False;
    fSavedSelection := lGrid.Selection;
  end
  else
  begin
    fDragSelectActive := True;
    fDragSelectStart := Point(X, Y);
    fDragSelectEnd := Point(X, Y);
    fSelectingGrid := lGrid;
    fCanDrag := False;
    lGrid.Selection := TGridRect(Rect(0, lRow, lGrid.ColCount - 1, lRow));
  end;
end;

procedure TRecorderSettingsDialog.fSelectedChannelsGridMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  lGrid: TStringGrid;
  lColStart, lRowStart, lColEnd, lRowEnd: LongInt;
  lTemp: LongInt;
begin
  lGrid := TStringGrid(Sender);
  if fCanDrag and (ssLeft in Shift) then
  begin
    if (Abs(X - fDragStartPt.X) > 5) or (Abs(Y - fDragStartPt.Y) > 5) then
    begin
      fCanDrag := False;
      lGrid.Selection := fSavedSelection;
      lGrid.BeginDrag(False);
    end;
    Exit;
  end;

  if fDragSelectActive and (fSelectingGrid = lGrid) and (ssLeft in Shift) then
  begin
    fDragSelectEnd := Point(X, Y);
    lGrid.Invalidate;

    lGrid.MouseToCell(fDragSelectStart.X, fDragSelectStart.Y, lColStart, lRowStart);
    lGrid.MouseToCell(fDragSelectEnd.X, fDragSelectEnd.Y, lColEnd, lRowEnd);

    if (lRowStart > 0) and (lRowEnd > 0) then
    begin
      if lRowStart > lRowEnd then
      begin
        lTemp := lRowStart;
        lRowStart := lRowEnd;
        lRowEnd := lTemp;
      end;
      if lRowStart < 1 then
        lRowStart := 1;

      lGrid.Selection := TGridRect(Rect(0, lRowStart, lGrid.ColCount - 1, lRowEnd));
    end;
  end;
end;

procedure TRecorderSettingsDialog.fSelectedChannelsGridMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  lGrid: TStringGrid;
begin
  lGrid := TStringGrid(Sender);
  fCanDrag := False;
  if fDragSelectActive and (fSelectingGrid = lGrid) then
  begin
    fDragSelectActive := False;
    lGrid.Invalidate;
  end;
end;

procedure TRecorderSettingsDialog.fSelectedChannelsGridDrawCell(Sender: TObject;
  aCol, aRow: Integer; aRect: TRect; aState: TGridDrawState);
var
  lBitmap: Graphics.TBitmap;
  lIconLeft: Integer;
  lIconTop: Integer;
  lIconRect: TRect;
  lImageIndex: Integer;
  lTag: TRecorderTag;
begin
  if (Sender <> fSelectedChannelsGrid) or (aCol <> 0) or (aRow < 1) or
    (fDeviceImageList = nil) then
    Exit;

  lTag := SelectedTagByGridRow(aRow);
  if TagIsVirtual(lTag) then
    lImageIndex := CDeviceVirtualTagImageIndex
  else if TagLinkedToInactiveHardware(lTag) then
    lImageIndex := CDeviceInactiveTagImageIndex
  else if (lTag <> nil) and SameText(lTag.ModuleType,
    CRecorderOpcUaModuleType) then
    lImageIndex := fProtocolTagImageIndex
  else
    Exit;

  if lImageIndex = CDeviceVirtualTagImageIndex then
    lBitmap := fVirtualTagIcon
  else if lImageIndex = CDeviceInactiveTagImageIndex then
    lBitmap := fInactiveTagIcon
  else
    lBitmap := fProtocolTagIcon;
  if lBitmap = nil then
    Exit;

  if gdSelected in aState then
  begin
    fSelectedChannelsGrid.Canvas.Brush.Color := clHighlight;
    fSelectedChannelsGrid.Canvas.Font.Color := clHighlightText;
  end
  else
  begin
    fSelectedChannelsGrid.Canvas.Brush.Color := fSelectedChannelsGrid.Color;
    fSelectedChannelsGrid.Canvas.Font.Color := fSelectedChannelsGrid.Font.Color;
  end;
  fSelectedChannelsGrid.Canvas.FillRect(aRect);

  lIconLeft := aRect.Left + ((aRect.Right - aRect.Left) - CDeviceInactiveTagIconSize) div 2;
  lIconTop := aRect.Top + ((aRect.Bottom - aRect.Top) - CDeviceInactiveTagIconSize) div 2;
  if lIconLeft < aRect.Left then
    lIconLeft := aRect.Left;
  if lIconTop < aRect.Top then
    lIconTop := aRect.Top;
  lIconRect := Rect(lIconLeft, lIconTop, lIconLeft + CDeviceInactiveTagIconSize,
    lIconTop + CDeviceInactiveTagIconSize);

  fSelectedChannelsGrid.Canvas.StretchDraw(lIconRect, lBitmap);

  if gdFocused in aState then
    fSelectedChannelsGrid.Canvas.DrawFocusRect(aRect);
end;

procedure TRecorderSettingsDialog.GridPaint(Sender: TObject);
var
  lGrid: TStringGrid;
  lRect: TRect;
begin
  lGrid := TStringGrid(Sender);
  if fDragSelectActive and (fSelectingGrid = lGrid) then
  begin
    lRect.Left := Min(fDragSelectStart.X, fDragSelectEnd.X);
    lRect.Top := Min(fDragSelectStart.Y, fDragSelectEnd.Y);
    lRect.Right := Max(fDragSelectStart.X, fDragSelectEnd.X);
    lRect.Bottom := Max(fDragSelectStart.Y, fDragSelectEnd.Y);

    lGrid.Canvas.Brush.Style := bsClear;
    lGrid.Canvas.Pen.Color := clHighlight;
    lGrid.Canvas.Pen.Style := psDash;
    lGrid.Canvas.Pen.Width := 1;
    lGrid.Canvas.Rectangle(lRect);
  end;
end;

procedure TRecorderSettingsDialog.fAlgorithmsTreeChange(Sender: TObject;
  Node: TTreeNode);
begin
  LoadSelectedAlgorithmSettings;
end;

procedure TRecorderSettingsDialog.fAlgorithmsTreeDragDrop(Sender,
  Source: TObject; X, Y: Integer);
var
  lDropNode: TTreeNode;
begin
  if Source <> fSelectedChannelsGrid then
    Exit;
  lDropNode := fAlgorithmsTree.GetNodeAt(X, Y);
  if lDropNode <> nil then
    fAlgorithmsTree.Selected := lDropNode;
  if (lDropNode <> nil) and (SelectedSpectrumConfigNode <> nil) then
    AddSpectrumAlgorithmsFromSelectedChannels
  else
    ShowAlgorithmDropMenu(X, Y);
end;

procedure TRecorderSettingsDialog.fAlgorithmsTreeDragOver(Sender,
  Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
begin
  Accept := Source = fSelectedChannelsGrid;
end;

procedure TRecorderSettingsDialog.btnAlgorithmAddClick(Sender: TObject);
begin
  if (fAlgorithmKindCombo <> nil) and
    (fAlgorithmKindCombo.ItemIndex >= 0) then
    CreateSelectedAlgorithm(TRecorderAlgorithmTypeRegistration(
      fAlgorithmKindCombo.Items.Objects[fAlgorithmKindCombo.ItemIndex]));
end;

procedure TRecorderSettingsDialog.btnAlgorithmRemoveClick(Sender: TObject);
begin
  DeleteSelectedAlgorithms;
end;

procedure TRecorderSettingsDialog.btnAlgorithmConfigClick(Sender: TObject);
begin
  try
    StoreToSettings;
    ApplySpectrumConfiguration;
  except
    on E: Exception do
      MessageDlg('Настройка алгоритма', E.Message, mtError, [mbOK], 0);
  end;
end;

procedure TRecorderSettingsDialog.btnFrequencyBandsClick(Sender: TObject);
begin
  ShowRecorderFrequencyBandsDialog(Self, fFrequencyBands);
end;

procedure TRecorderSettingsDialog.fAlgorithmAhCorrectionCheckChange(
  Sender: TObject);
var
  lNode: TRecorderSpectrumConfigNode;
  lSettings: TRecorderSpectrumSettings;
  lProfile: string;
begin
  if (fAlgorithmAhCorrectionCheck = nil) or
    (not fAlgorithmAhCorrectionCheck.Checked) then
    Exit;

  lNode := SelectedSpectrumConfigNode;
  if lNode = nil then
    Exit;

  lSettings := lNode.Settings;
  lProfile := lSettings.AhCorrectionProfileName;
  if lProfile = '' then
    lProfile := 'default';
  if InputQuery('Коррекция АЧХ', 'Профиль коэффициентов спектра', lProfile) then
  begin
    lSettings.AhCorrectionEnabled := True;
    lSettings.AhCorrectionProfileName := lProfile;
    lNode.Settings := lSettings;
  end
  else
    fAlgorithmAhCorrectionCheck.Checked := lSettings.AhCorrectionEnabled;
end;

procedure TRecorderSettingsDialog.fAlgorithmFftParamChange(Sender: TObject);
begin
  UpdateAlgorithmDerivedControls;
end;

procedure TRecorderSettingsDialog.fAlgorithmOverlapComboChange(Sender: TObject);
var
  lFftSize: Integer;
  lOverlap: Integer;
begin
  if (fAlgorithmOverlapCombo = nil) or (fAlgorithmFftSizeEdit = nil) or
    (fAlgorithmOverlapEdit = nil) then
    Exit;
  if fAlgorithmOverlapCombo.ItemIndex < 0 then
    Exit;
  if not TryStrToInt(Trim(fAlgorithmFftSizeEdit.Text), lFftSize) then
    Exit;

  case TRecorderSpectrumOverlapMode(fAlgorithmOverlapCombo.ItemIndex) of
    somHalf:
      lOverlap := lFftSize div 2;
    somQuarter:
      lOverlap := lFftSize div 4;
  else
    lOverlap := 0;
  end;
  fAlgorithmOverlapEdit.Text := IntToStr(lOverlap);
  UpdateAlgorithmDerivedControls;
end;

procedure TRecorderSettingsDialog.fAvailableChannelsGridMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  fSelectedChannelsGridMouseDown(Sender, Button, Shift, X, Y);
end;

{ Drag and Drop доступного канала в активную сетку }
procedure TRecorderSettingsDialog.fSelectedChannelsGridDragDrop(Sender,
  Source: TObject; X, Y: Integer);
var
  lSignal: TMeraSignalInfo;
  lSelection: TGridRect;
  lRow: Integer;
  lTop: Integer;
  lBottom: Integer;
begin
  if Source <> fAvailableChannelsGrid then
    Exit;

  lSelection := fAvailableChannelsGrid.Selection;
  lTop := lSelection.Top;
  lBottom := lSelection.Bottom;
  if lTop > lBottom then
  begin
    lTop := lSelection.Bottom;
    lBottom := lSelection.Top;
  end;

  for lRow := lBottom downto lTop do
  begin
    lSignal := AvailableSignalByGridRow(lRow);
    if lSignal <> nil then
      lSignal.Selected := True;
  end;
  CreateSelectedMeraTags;
  MarkSignalsFromRegistry;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.fSelectedChannelsGridDragOver(Sender,
  Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
begin
  Accept := Source = fAvailableChannelsGrid;
end;

{ Двойной клик по дочернему узлу MC-201 открывает свойства именно модуля.
  Проверка Parent + разбор номера слота обязательны: fallback ниже предназначен
  для родительского MC-032 и иначе снова откроет диалог контроллера. }
procedure TRecorderSettingsDialog.fHardwareTreeDblClick(Sender: TObject);
var
  lConfig: TRecorderConfiguredDataSource;
  lConfigText: string;
  lSerial: string;
  lSlot: Integer;
  lSourceId: string;
  lVersion: string;
begin
  lSourceId := SelectedHardwareSourceId;
  if lSourceId = '' then
    Exit;
  if (fHardwareTree.Selected <> nil) and
    (fHardwareTree.Selected.Parent <> nil) and
    TryParseRecorderMc201ModuleCaption(fHardwareTree.Selected.Text, lSlot,
      lSerial, lVersion) then
  begin
    lConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry, lSourceId);
    if (lConfig <> nil) and SameText(lConfig.ModuleType, 'MC-032') then
    begin
      lConfigText := lConfig.SpecificConfigText;
      if ShowRecorderMc201SlotSettingsDialog(Self, fHardwareTree.Selected.Text,
        lConfigText, lSourceId, fRecorder.DataSources,
        fRecorder.TagRegistry) then
      begin
        lConfig.SpecificConfigText := lConfigText;
        fHardwareTree.Invalidate;
      end;
    end;
    Exit;
  end;
  EditHardwareSource(lSourceId);
end;

procedure TRecorderSettingsDialog.ApplySpectrumConfiguration;
begin
  if (fRecorder = nil) or (fRecorder.AlgorithmManager = nil) then
    Exit;
  RemoveOrphanSpectrumEstimateTags;
  { Производные теги являются частью применённой конфигурации. Создаём их
    сразу, чтобы результат «Создать теги» был виден в этом же диалоге. }
  fRecorder.AlgorithmManager.PrepareConfiguration;
  PopulateChannelGrids;
end;

procedure TRecorderSettingsDialog.RemoveOrphanSpectrumEstimateTags;
var
  I, J, K: Integer;
  lTag: TRecorderTag;
  lSourceTagName: string;
  lReferenced: Boolean;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;

  { Estimate tag names are user-editable. SourceId is the stable ownership key
    used by the spectrum runtime: "spectrum:<source tag>". }
  for I := fRecorder.TagRegistry.TagCount - 1 downto 0 do
  begin
    lTag := fRecorder.TagRegistry.Tags[I];
    if not SameText(lTag.ModuleType, 'Spectrum estimate') then
      Continue;
    if Pos('spectrum:', LowerCase(lTag.SourceId)) <> 1 then
      Continue;
    lSourceTagName := Copy(lTag.SourceId, Length('spectrum:') + 1, MaxInt);
    lReferenced := False;
    for J := 0 to fRecorder.TagRegistry.SpectrumConfigs.NodeCount - 1 do
    begin
      for K := 0 to fRecorder.TagRegistry.SpectrumConfigs.Nodes[J].BindingCount - 1 do
        if SameText(fRecorder.TagRegistry.SpectrumConfigs.Nodes[J].Bindings[K].SourceTagName,
          lSourceTagName) then
        begin
          lReferenced := True;
          Break;
        end;
      if lReferenced then
        Break;
    end;
    if not lReferenced then
      fRecorder.TagRegistry.RemoveTag(lTag);
  end;
end;

procedure TRecorderSettingsDialog.RemoveTagsFromDeletedSources;
var
  I: Integer;
  lDetached: Integer;
  lSourceId: string;
  lTag: TRecorderTag;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then
    Exit;
  if fRecorder.TagRegistry.ConfiguredDataSources.Count = 0 then
    Exit;

  lDetached := 0;
  for I := fRecorder.TagRegistry.TagCount - 1 downto 0 do
  begin
    lTag := fRecorder.TagRegistry.Tags[I];
    lSourceId := RecorderNormalizeTagSourceId(lTag.SourceId);
    if not TagBelongsToDeletedSource(lTag) then
      Continue;

    RecorderDebugLog(Format('[Settings] Detaching tag "%s" from deleted source "%s"',
      [lTag.Name, lSourceId]));
    lTag.SourceId := CDetachedTagSourcePrefix + ' ' + lSourceId;
    Inc(lDetached);
  end;

  if lDetached > 0 then
  begin
    fDataSourcesChanged := True;
    RecorderDebugLog(Format('[Settings] Detached %d tag(s) from deleted sources',
      [lDetached]));
  end;
end;

function ChannelUnitCategory(const AUnit: string): string;
var
  lInfo: TRecorderUnitInfo;
begin
  Result := Trim(AUnit);
  if (Result = '') or (Result = '-') then
    Exit('Без единиц');
  if RecorderUnitManager.TryGetUnitInfo(Result, lInfo) then
  begin
    Result := RecorderUnitManager.QuantityCaption(lInfo.QuantityId);
    if Result = lInfo.QuantityId then
      Result := lInfo.BaseUnitName;
  end;
end;

procedure TRecorderSettingsDialog.RefreshChannelUnitCategories;
var
  lCategories, lTagCategories: TStringList;
  lPrevious: string;
  I, lIndex: Integer;
begin
  if (fRecorder = nil) or (fRecorder.TagRegistry = nil) then Exit;
  lPrevious := cmbChannelUnitCategory.Text;
  lCategories := TStringList.Create;
  lTagCategories := TStringList.Create;
  fUpdatingChannelUnitCategories := True;
  try
    lCategories.Sorted := True;
    lCategories.Duplicates := dupIgnore;
    for I := 0 to fRecorder.TagRegistry.TagCount - 1 do
    begin
      ChannelFilterCategories(fRecorder.TagRegistry.Tags[I], lTagCategories);
      lCategories.AddStrings(lTagCategories);
    end;
    if cmbChannelUnitCategory.Items.Text <> lCategories.Text then
    begin
      cmbChannelUnitCategory.Items.Assign(lCategories);
      lIndex := lCategories.IndexOf(lPrevious);
      if lIndex < 0 then
      begin
        cbFilterChannelUnits.Checked := False;
        if lCategories.Count > 0 then lIndex := 0;
      end;
      cmbChannelUnitCategory.ItemIndex := lIndex;
    end;
    cbFilterChannelUnits.Enabled := lCategories.Count > 0;
    cmbChannelUnitCategory.Enabled := cbFilterChannelUnits.Enabled;
  finally
    fUpdatingChannelUnitCategories := False;
    lTagCategories.Free;
    lCategories.Free;
  end;
end;

procedure TRecorderSettingsDialog.ChannelFilterCategories(ATag: TRecorderTag;
  AItems: TStrings);
var
  lSource: IRecorderDataSource;
  lNames: TStringList;
  lUnit, lCategory: string;
  I: Integer;
begin
  AItems.Clear;
  if not cbFilterSourceUnits.Checked then
  begin
    AItems.Add(ChannelUnitCategory(ATag.GetUnits));
    Exit;
  end;
  { Match source capabilities, not just its current mode or channel-GX output.
    Reading this list must never switch the measurement mode. }
  lNames := TStringList.Create;
  try
    lUnit := '';
    if Supports(ATag.GetSource, IRecorderDataSource, lSource) then
    begin
      lSource.GetUnitNames(ATag, lNames);
      if lNames.Count = 0 then lUnit := lSource.GetUnits(ATag);
    end;
    if lNames.Count = 0 then
    begin
      if Trim(lUnit) = '' then lUnit := ATag.SourceHardwareOutputUnitName;
      if Trim(lUnit) = '' then lUnit := ATag.SourceUnitName;
      if Trim(lUnit) = '' then lUnit := 'б.р.';
      lNames.Add(lUnit);
    end;
    for I := 0 to lNames.Count - 1 do
    begin
      if Trim(lNames[I]) = '' then Continue;
      lCategory := ChannelUnitCategory(lNames[I]);
      if AItems.IndexOf(lCategory) < 0 then AItems.Add(lCategory);
    end;
  finally
    lNames.Free;
  end;
end;

function TRecorderSettingsDialog.ChannelPassesUnitFilter(ATag: TRecorderTag): Boolean;
var
  lCategories: TStringList;
begin
  if not cbFilterChannelUnits.Checked or
    (cmbChannelUnitCategory.ItemIndex < 0) then Exit(True);
  lCategories := TStringList.Create;
  try
    ChannelFilterCategories(ATag, lCategories);
    Result := lCategories.IndexOf(cmbChannelUnitCategory.Text) >= 0;
  finally
    lCategories.Free;
  end;
end;

procedure TRecorderSettingsDialog.SelectedChannelsFilterChanged(Sender: TObject);
var
  lSelected: TRecorderTag;
  lIndex: Integer;
begin
  if fUpdatingChannelUnitCategories then Exit;
  lSelected := SelectedTagByGridRow(fSelectedChannelsGrid.Row);
  PopulateChannelGrids;
  lIndex := fSelectedChannelTags.IndexOf(lSelected);
  if lIndex >= 0 then fSelectedChannelsGrid.Row := lIndex + 1;
end;

procedure TRecorderSettingsDialog.SelectedChannelsFilterClearClick(Sender: TObject);
begin
  if edSelectedChannelsFilter <> nil then
    edSelectedChannelsFilter.Clear;
end;

procedure TRecorderSettingsDialog.fHardwareTreeKeyDown(Sender: TObject;
  var Key: Word; Shift: TShiftState);
begin
  if Key = VK_F2 then
  begin
    HardwareRenameAliasClick(Sender);
    Key := 0;
  end
  else if Key = VK_DELETE then
  begin
    DeleteSelectedHardwareSources;
    Key := 0;
  end;
end;

procedure TRecorderSettingsDialog.fHardwareTreeEditing(Sender: TObject;
  Node: TTreeNode; var AllowEdit: Boolean);
var
  lConfig: TRecorderConfiguredDataSource;
  lSourceId: string;
begin
  AllowEdit := False;
  if (Node = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then Exit;
  lSourceId := RecorderHardwareTreeSourceId(Node);
  if lSourceId = '' then Exit;
  lConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry,
    lSourceId);
  { The address API supports configured sources except MIC-140, whose
    address still belongs to its hardware driver. }
  AllowEdit := (lConfig <> nil) and
    (Pos('MIC-140', UpperCase(lConfig.ModuleType)) = 0);
end;

procedure TRecorderSettingsDialog.fHardwareTreeEdited(Sender: TObject;
  Node: TTreeNode; var S: string);
var
  lError, lOldAlias, lSourceId: string;
begin
  if (Node = nil) or (fRecorder = nil) or
    (fRecorder.TagRegistry = nil) then Exit;
  lSourceId := RecorderHardwareTreeSourceId(Node);
  if lSourceId = '' then Exit;
  lOldAlias := RecorderConfiguredSourceAddress(fRecorder.TagRegistry,
    lSourceId);
  if not RecorderSetConfiguredSourceAddress(fRecorder.TagRegistry, lSourceId,
    Trim(S), lError) then
  begin
    S := lOldAlias;
    MessageDlg('Алиас источника данных', lError, mtError, [mbOK], 0);
    Exit;
  end;
  S := RecorderConfiguredSourceAddress(fRecorder.TagRegistry, lSourceId);
  fDataSourcesChanged := True;
  PopulateChannelGrids;
  ShowSelectedHardwareSourceAddress;
end;

procedure TRecorderSettingsDialog.HardwareRenameAliasClick(Sender: TObject);
var
  lAllowEdit: Boolean;
  lNode: TTreeNode;
  lConfig: TRecorderConfiguredDataSource;
  lAlias, lError, lSourceId: string;
begin
  if fHardwareTree = nil then Exit;
  lNode := fHardwareTree.Selected;
  lAllowEdit := False;
  fHardwareTreeEditing(fHardwareTree, lNode, lAllowEdit);
  if not lAllowEdit then Exit;
  lSourceId := RecorderHardwareTreeSourceId(lNode);
  lConfig := RecorderConfiguredDataSourcesFind(fRecorder.TagRegistry, lSourceId);
  if lConfig = nil then Exit;
  if not ShowRecorderSourceAliasDialog(Self, lSourceId,
    lConfig.SourceAddress, lAlias) then Exit;
  if lAlias = Trim(lConfig.SourceAddress) then Exit;
  if not RecorderSetConfiguredSourceAddress(fRecorder.TagRegistry,
    lSourceId, lAlias, lError) then
  begin
    MessageDlg('Алиас источника данных', lError, mtError, [mbOK], 0);
    Exit;
  end;
  fDataSourcesChanged := True;
  PopulateHardwareTree;
  lNode := fHardwareTree.Items.GetFirstNode;
  while lNode <> nil do
  begin
    if SameText(RecorderHardwareTreeSourceId(lNode), lSourceId) then
    begin
      fHardwareTree.Selected := lNode;
      Break;
    end;
    lNode := lNode.GetNext;
  end;
  PopulateChannelGrids;
  ShowSelectedHardwareSourceAddress;
end;

procedure TRecorderSettingsDialog.HardwareAliasPopup(Sender: TObject);
var
  lAllowEdit: Boolean;
  lItem: TMenuItem;
begin
  if (fHardwareTree = nil) or not (Sender is TPopupMenu) then Exit;
  lItem := TPopupMenu(Sender).Items.Find('Переименовать алиас');
  if lItem = nil then Exit;
  lAllowEdit := False;
  fHardwareTreeEditing(fHardwareTree, fHardwareTree.Selected, lAllowEdit);
  lItem.Visible := lAllowEdit;
end;

initialization
  RegisterClasses([
    TPageControl, TTabSheet, TPanel, TScrollBox, TGroupBox, TLabel, TEdit, TCheckBox,
    TRadioButton, TRadioGroup, TComboBox, TButton, TTreeView, TStringGrid,
    TSplitter
  ]);

end.

