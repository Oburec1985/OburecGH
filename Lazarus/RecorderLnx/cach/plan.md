# RecorderLnx221 / SignalStudio installers — 2026-11-13

- [x] Контекст кнопки: каталог/WinПОС/SignalStudio, отдельные сохранённые program paths; fileargv без shell, desktop/Wine поддержка.
- [x] Forced main/settings Win/Linux PASS, DEB221 готов.
- [x] SignalStudio Win/Linux installers собраны в отдельных папках, nativeIPC Win/Linux smoke PASS; GUI/MERA import вручную не проверялся, не установлено.

# RecorderLnx220 — 2026-11-12

- [x] Ток MIC185: подпись по поканальной ГХ, смена номинала, явное отсутствие ГХ; LFM-размещение.
- [x] Forced Windows main и actual UI smoke PASS.
- [x] Linux main/UI PASS; упаковка220.

# RecorderLnx219 — 2026-11-12

- [x] Установлена КИП1–4 и АРМ; реальные окна219/живые ELF/плагины5/5, конфиги/ГХ/RCPanel сохранены. Физический остаточный баланс ещё не проверен.

- [x] Единый путь балансировки, OFF нейтральный packet без изменения storedDAC.
- [x] Физический ввод hardware/software до канальной ГХ; readonly коды.
- [x] Выбранные каналы, fractional software, legacy/override; UI Win/Linux PASS.
- [x] Windows forced main219 PASS.
- [x] Окончательные forced Win/Linux сборки и DEB219 готовы, без установки на выключенные узлы.
- [ ] После включения узлов: установка и реальная проверка остаточного разбаланса; 4ADC/DAC аппаратно не доказано.

# RecorderLnx218 — 2026-11-11

- [x] Тренд: порядок GetDisplayTags, отдельный substring-поиск по имени/адресу/описанию, стабильная привязка ID/Name.
- [x] Подписи границ оси «Минимум»/«Максимум».
- [x] Actual UI Win/Linux PASS, final main Win/Linux218 PASS, пакет собран.
- [x] 218 установлена и запущена КИП1–4, версии/живые ELF/плагины совпали; installerconfig/GHdiff=[]4/4.
- [x] Пользователь подтвердил позднее сохранение3Е1 наКИП3 как собственные изменения; оставлены без отката. SDB/Calibr/INI неизменны.

# RecorderLnx217 — 2026-11-11

- [x] Воспроизведён пропущенный вложенный путь редактора цепочки; передан контекст тега, общий подготовленный редактор без дублирования математики.
- [x] Direct/nested мВ/Ом, Cancel и shared-save Win/Linux PASS; фактический снимок3Е1 с КИП3 Win/Linux показывает4,00183002мА/Ом/K1428,571.
- [x] Main Win/Linux217 forced builds PASS, пакет собран.
- [x] 217 установлена КИП1–4, config/project/SDB/Calibr hashdiff=[] после установки и старта; КИП1/2/4 в Stop, КИП3 закрыт как был.

# RecorderLnx216 — 2026-11-11

- [x] Тензо ГХ подготавливается на канал по току после токовой аппаратной ГХ MIC185; при входе Ом без повторного деления на ток.
- [x] Общий шаблон SDB неизменен; Core/runtime/диапазон/редактор согласованы; инвалидация после изменения ГХ/питания.
- [x] Расчёт и реальный UI путь Win/Linux PASS; main Win и полный Linux build PASS; пакет216 собран.
- [x] direct dpkg на КИП1–4, config/GH hashdiff=0, backups сохранены.
- [x] КИП1/2/4 работают в Stop, живые ELF216 совпали; КИП3 оставлен закрытым. После старта config/GH hashdiff=[] на4/4.

# RCPanel39 / RecorderLnx215 — 2026-11-11

- [x] Один постоянный пользовательский конфиг RCPanel, перенос legacy, атомарная запись и блокировка; Win/Linux тесты и сборки PASS.
- [x] RCPanel39 установлен на АРМ, значения сохранены, финальный API200; временный bind failure отдельно зафиксирован.
- [x] Форма алиаса MIC185/MX248/MCbus, JSON-reopen UItest PASS, Recorder215 Win/Linux сборки PASS; не установлен.
- [x] Тензо ГХ завершена в216, см. запись выше; для Ом без повторного учёта тока, общий шаблон не меняется.

# Версия 214 — 2026-11-11

- [x] Аппаратные ошибки меняют только рамку статуса; фон по режиму, счётчик/подсказка сохранены.
- [x] 3pxрамка вLFM, LCLreview, forced finalWin/Linux buildsPASS.
- [ ] Установка214 в этой итерации не выполнялась.

# Версия 213 — 2026-11-11

- [x] Source-фильтр использует поддерживаемые GetUnitNames для списка и matching вместо текущей GetUnits.
- [x] Настоящий offlineMIC185мВ/AHoff: Ohm/microstrain/Voltage доступны, состояние не меняется; Windows UItest PASS.
- [x] Forced main Win/Linux builds PASS.
- [ ] Установка213 не выполнялась (включает212AHskip).

# Версия 212 — 2026-11-11

- [x] Массовое включение АХ: каналы без назначенной найденной ГХ пропускаются до изменения; остальные применяются, одно предупреждение.
- [x] Реальный offline MIC185provider Windows UI smoke PASS, main Win/Linux builds PASS.
- [ ] Установка212 не выполнялась.

# Версия 211 — 2026-11-11

- [x] Галка «По единицам источника»: категории/фильтр до канальной ГХ через стандартный DataSource.GetUnits, offline fallback.
- [x] Отображение результата и расчёты не меняются; мВ/В одна категория, таблица/дерево общий фильтр.
- [x] Forced Win/Linux builds и Windows UI smoke PASS.
- [x] 211 установлен на КИП1–4, версии/живыеELFхеши/процессы4/4; АРМ не обновлялся (210).

# Версия 210 — 2026-11-11

- [x] Таблица настроек: реальные имена канальных ГХ/отключённые ступени вместо постоянного '-'.
- [x] Ед., категории и фильтр читают итоговый Tag.GetUnits.
- [x] Реальный исправленный ODS +276тегов КИП3: Win/Linux import PASS; Windows SettingsCalibrationGridSmoke PASS, main Win/Linux builds PASS.
- [x] Установка210 на КИП1–4 и АРМ, версии/хеши5/5; КИПзапущены, АРМзакрыт по центральной настройке.

# Версия 209 — 2026-11-11

- [x] БДГХ: удалить ГХ из контекстного меню, все форматы вместе, восстановимая копия вне SDB.
- [x] Тип «Тензометрическая ГХ» использует существующий редактор и rckStrain; JSON roundtrip.
- [x] Диалог канала: сквозной K и b включённой аффинной канальной цепочки с межступенчатыми единицами.
- [x] Forced Windows/Linux main builds, Windows SdbEditingSmoke/ChannelPipelineCaptionSmoke PASS; Linux tests compiled, UI-run ограничен отсутствием графического сеанса.
- [ ] Установка209 пока не выполнялась.

# Версия 208 / RCPanel35 — 2026-11-11

- [x] Общий порядок отображения тегов: настройки/sidebar/цифровой формуляр, project JSON, фильтрация после сортировки, сохранение выбранного тега/оценки; Win/Linux tests PASS.
- [x] MIC185: немедленный показ аппаратной ГХ после смены единиц, исходный диапазон и ADC неизменны; Win/Linux smoke PASS.
- [x] RCPanel: host-scoped пути, pending не ошибка, один пакет хоста на событие с поздними участниками/ретраями, полный SOURCE manifest и размеры; Win/Linux model/UI/SQL integration PASS.
- [x] Forced Windows RLNX208/RCPanel35 и Linux build-all PASS.
- [x] Установить RecorderLnx208 на КИП1–4 и АРМ; версия и хеши 5/5. RCPanel обновлена до36 с исправлением startup-сохранения (35 заменена).
- [ ] Историческое объединённое событие пока не разделено (подготовлен план/rollback, физические файлы целы).

# Развёртывание — 2026-11-11

- [x] RecorderLnx 0.1.207: полная Linux-сборка/DEB, установка на КИП1–4 и АРМ; версия, SHA256 и процессы проверены (5/5). КИП запущены, АРМ закрыт по центральной настройке.

# Плагинный фреймворк — сближение с оригиналом

- [x] Уточнены ограничения: JSON сохраняется; имена конкретных плагинов, форм и их классов не переименовываются.
- [x] Общие классы `TExtRecorderPack`, `cCompMng`, `cRecBasicFactory`; маршруты `_Create`, `Notify` → `ProcessNotify`, `doWriteSettings` → `SaveSettings`, `doReadSettings` → `LoadSettings`.
- [x] Каталог метаданных тегов вынесен в SDK; прежние имена адаптера осциллографа сохранены на время миграции.
- [x] В SDK выделен общий читающий `cTag` для уже используемых снимков истории; осциллограф наследует его, запись не переносится.
- [x] Общая фабрика учитывает экземпляры и раздаёт doStart/doStop/doUpdateData, не прекращая рассылку при ошибке другого получателя; переходы Preview/Record/Stop для плагинов следуют оригиналу и учитывают armed origin. Копирование истории только по запросу компонента.
- [x] ABI 2.8 передаёт режим просмотра/записи через безопасный контекст START; doRecorderInit вызывается после обновления каталога.
- [x] Close останавливает потоки до уничтожения объектов; gateway удерживает сервисы при pinned DLL, частично загруженные плагины с отказом Close остаются под управлением хоста для повтора. Отмена и retry закрытия проверены отдельным LCL smoke.
- [ ] Проверить видимость сообщения об ожидании закрытия на нативном снимке: тест проверяет заголовок окна, но скрытый фоновый запуск не предоставил окно для снимка.
- [ ] При появлении потребителя последовательных блоков дополнить читающий `cTag` независимым курсором и обнаружением потери: для этого ABI должен атомарно выдавать номера и эпоху. Текущему осциллографу доступны необходимые снимки истории; сохранять методы RLNX, когда они не уступают по функциональности. Не переносить запись и побочное переименование исходного тега из settagname.
- [ ] При следующих компонентах сопоставлять конкретные потребности остальных общих методов и событий конфигурации с оригиналом; не дублировать существующий маршрут обновления каталогов и JSON. Не выдавать ABI-буфер за оригинальный INI/COM интерфейс.

# FRF: логарифмический радиус — 2026-10-30

- [x] Уточнённая log-нормировка по minpositive/max текущих измеренных точек; поле 60 дБ удалено.
- [x] Полная передача display → route/live bindings → 3D, конфигурация/Assign/legacy defaults.
- [x] Forced Windows main build и модель/диалог roundtrip.
- [x] Adapter numeric/current-frequency/preset isolation/edgecases, controller и 3D codec regressions; снимок без поля диапазона.

# OPC UA — handoff с работами за 2026-10-28

# DAC feedback — 2026-10-28

- [x] 2026-10-29: nativeADC finalNCC сactualtimestamps, actualdiscreteDACtemplate, coarse256seedonly; minactualperiod/4, mismatched/jitteredgrids tests и main/lifecycle OK. Локальный пакет676B69B4.
- [ ] Передать676B69B4 на MIC315 после восстановления сети (ping/SMB недоступны), затем аппаратный retest.

- [x] 2026-10-29: NCC256-grid boundedsearch, firstideal/secondobserved, ρ/gain diagnostics; manualkspin withphase-preserving FIFO transition; MERA lastFreq. Main+focusedtests pass, staged0FF01720.
- [ ] Аппаратно проверить NCC и ручной k, затем реальный MERA Freq после нескольких поправок.

- [x] 2026-10-29: live Fs_eff в sidebar без rebuild, видимый Fs/k у кнопки калибровки, k_rate в логах и lifecycle assertions.

- [x] 2026-10-29: два гладких колокола и максимум зеркала/отклика; actual Fs11025, дробная вершина, latency250ms и запись проверены тестами; main build0, пакет284DE9D4 staged.
- [ ] Аппаратная приёмка калибровки именно колоколами на MIC315.

- [x] 2026-10-29 повторный отказ: ранний transient и граница окна, accepted-only diagnostics, DC Play без калибровки, diagnostics/ пакета.
- [ ] Подтвердить физически новую пару фронтов при задержке USB около 250 мс и DC Play.

- [x] 2026-10-29: AC-отклик по доминирующему лепестку, живое предварительное зеркало и отдельная исправленная история записи; постоянный уровень; MX248 same-owner sample rate. 16 бит сохранены.
- [ ] Аппаратно проверить новый пакет DD81473D: калибровку, DC и остановленное изменение MX248 на 512 кГц.

- [x] 2026-10-29: верхняя кнопка «Калибровка фазы», radio MeasurementStart/Play/Button, migration старых config.
- [x] ApplyOutputSettings не является Play; auto queuedPlay не отменяет калибровку; Manual сохраняет play/mute.
- [x] Missing endpoint не заменяется первым; верхний status реальной ошибки; Default.rdp MIC315 audiomode0→1 с backup.
- [x] Авто50% измеренной ступени вместо manualthreshold, signal duration default5с, streamstart Preview/Play option.
- [x] Persistent native stream: zeros/mute/Play/provider replacement, acquisitionStop shutdown, Record transitions no-op.
- [x] Effective Fs применяется к генератору и resampling, до готовности Fs_eff рабочий сигнал gated.
- [x] Lifecycle regression: native backend call counts, Stop/Disable pending, hidden config changes, error preservation.
- [x] Два фронта: offset + effective Fs, интервал в настройках, статус/ppm, защита первого блока и нескольких запусков MERA.
- [x] Без корреляции; аппаратная Fs неизменна, коррекция только часов зеркала.
- [x] Marker→PXI threshold anchor, pending mirror, common record domain, timeout/cancel/gap validation.
- [x] Component picker/settings/status, explicit physical endpoint and Play-only output.
- [x] Forced main build, core/feedback/production MERA tests, updater dryrun and stage hashes.
- [x] One-edge updater SUCCESS verified on MIC315; package moved out of screens.
- [ ] User launches `C:\Mera Files\DacCalibrationUpdate\Run-Mic315Updater.cmd` for the two-edge build; verify updater log.
- [ ] Real feedback `2 AIn1`, repeated starts and recorded MERA alignment.
- [ ] Raw mirror/AI comparison for analog sine distortion; hardware underrun/CPU measurements.

# Stale device connection warning after successful reconnect — 2026-10-28

- [x] Trace `Device connection test failed` warning registry separately from live datasource state.
- [x] Clear stale warning when a new live session is registered successfully.
- [x] Forced Win64 build `RecorderLnx-device-warning-reconnect.exe` (see build result in error journal).
- [ ] Verify warning disappears in the user's live Preview after OPC UA reconnects.

# OPC UA timestamp labels and Recorder time mapping — 2026-10-28

- [x] Confirm Read and Subscribe parse OPC UA `SourceTimestamp` / `ServerTimestamp` and pass selected time to the tag sample X coordinate.
- [x] Clarify timestamp mode names in the datasource editor and document fallback when timestamps are absent.
- [x] Forced Win64 build `RecorderLnx-opc-timestamp-labels.exe` (237589 lines, exit 0).
- [ ] OPC timestamp currently maps UTC to the session origin using PC UTC; it is not mapped through Recorder's global UTS mechanism. Design that separately before claiming cross-source UTS synchronization.

# OPC UA: состояние «Добавлять путь» для выбранной ветки — 2026-10-28

- [x] Сделать флажок доступным для папок, содержащих используемые дочерние каналы.
- [x] Вычислять состояние по BrowsePath всех каналов ветки и не сбрасывать его при выборе группы.
- [x] Forced Win64 build `RecorderLnx-opc-path-branch.exe` (237585 строк, exit 0).
- [ ] Проверить в GUI на живом дереве; убедиться, что путь добавляется/снимается у всех потомков.

# OPC UA arrays / complex values and digital form stability — 2026-10-28

# Digital form flicker: prevent timer-triggered page layout — 2026-10-28

- [x] Separate page activation/layout from timer-driven cell refresh.
- [x] Update changed value cells individually; invalidate tag rows only when alarm text changes.
- [x] Forced Win64 build `RecorderLnx-digital-no-flicker.exe` (237521 lines, exit 0).
- [ ] Visual verification in the user's active project remains pending.

# OPC UA Boolean display, tag log spam and nominal rate — 2026-10-28

- [x] Trace repeated `Tags_[1]` log entries to `logMessage(name_tag)` in the active project's Lua script; remove that debug call.
- [x] Configure OPC UA Boolean tags to use the latest value instead of averaging `0/1` to `0.5`.
- [x] Limit advertised OPC UA sampling rate by both the OPC interval and source runner interval; show it as an upper bound.
- [x] Forced Win64 build to a separate executable; live GUI verification remains pending.

# OPC UA `.130`: adaptive ReadRequest limit — 2026-10-28

- [x] Compare configured `blinkerplc` and `Tags_[1]` NodeIds and access roles.
- [x] Find active log response `BadTooManyOperations` at `maxNodesPerRead=1000`.
- [x] Retry Read with halved request sizes on this status; retain server limit per session and log fallback.
- [x] Forced Win64 build `RecorderLnx-opc-read-adaptive.exe` (exit 0).
- [ ] Live verification against `.130` remains pending.

- [x] Persist `ValueRank` with selected OPC UA channels so arrays route to messages instead of numeric scalar tags.
- [x] Decode array Variant values in both Read and Subscribe and preserve element type, values, dimensions, and null-array marker as JSON.
- [x] Serialize built-in structured values and nested Variant/DataValue; preserve ExtensionObject type id, encoding, and raw body (Base64/XML).
- [x] Keep custom ExtensionObject fields opaque when the server schema is unavailable; scalar Recorder tags remain scalar-only.
- [x] Stabilize digital-form rows with per-row tag/estimate references; refresh only visible value/alarm cells and avoid name lookup while painting.
- [x] Forced Win64 build of RecorderLnx to `lib/x86_64-win64/RecorderLnx-arrays-check.exe` (237465 lines, exit 0).
- [ ] Live GUI visual verification of stable digital-form rows remains outstanding.

- [x] Собрать актуальные OPC UA units, LFM, интеграционные файлы и диагностику в `D:\works\bu\opc`.
- [x] Сверить SHA-256 девяти протокольных файлов с рабочей копией и `Docs/opc ua/src`; компилируемые артефакты исключены.
- [x] Написать повторяемый агентский prompt с темами Browse, UI crash, mDNS, multicast констант, Preview и проверок.

# OPC UA mDNS multicast subscription fails on Windows — 2026-10-28

- [x] Reproduce the exact Winsock call in a small Pascal probe and capture error codes for option values 3, 5, and 12.
- [x] Use platform-specific named `IP_ADD_MEMBERSHIP` constants: Winsock2 modern SDK 12; Linux 35.
- [x] Include the Winsock error code in diagnostics; mirror the changed OPC UA units into `Docs/opc ua/src`.
- [x] Forced Win64 build and runtime probe using the application's constant; the real discovery function no longer reports multicast subscription failure.
- [ ] Linux build/runtime probe is still required on a Linux host.

# OPC UA: crash on opening datasource editor and Preview lag check — 2026-10-28

- [x] Shorten Endpoint URL field and keep the «Поиск» button immediately visible beside it, independent of a maximized window width.
- [x] Fix null `fDiscoveryButton` on editor open by declaring the search button in the LFM loaded by `inherited Create`.
- [x] Remove unreachable legacy `CreateNew` UI construction that followed `Exit` in `CreateEditor`.
- [x] Rebuild RecorderLnx Win64 successfully after restoring full OPC editor source from its mirrored documentation copy.
- [x] Inspect Preview lifecycle and logs: `StartAll` only starts workers; captured transitions took 0 ms to start sources and 4–5 ms to publish `Stop -> Preview`.
- [ ] Lag itself was not reproduced. Existing UI-thread logs show full mnemonic rebuilds around 219–234 ms and network warmup around 1.75 s during hardware preparation; measure the user's next occurrence with window-message latency sampling to distinguish UI blocking from host load.

# OPC UA — поиск серверов через mDNS — 2026-10-28

- [x] Кнопка «Поиск» рядом с Endpoint URL ищет OPC UA TCP анонсы `_opcua-tcp` через mDNS multicast.
- [x] Поиск идёт в worker-потоке; найденные DiscoveryUrl показываются в интерактивном списке.
- [x] Модули и документация OPC UA зеркалированы в `Docs/opc ua/src`.
- [x] Forced Win64 build `RecorderLnx-opc-discovery.exe`, exit 0.
- [ ] Linux build не подтверждён: Windows cross-target Lazarus не имеет Linux RTL/FCL unit-файлов; WSL-дистрибутива нет.
- [ ] Проверить с сервером, реально публикующим mDNS анонс (в текущем окружении это не подтверждалось).

# Дерево устройств — единый значок рабочих OPC UA — 2026-10-28

- [x] Рабочие OPC UA datasource показываются одинаковой иконкой вне зависимости от числа привязанных каналов.
- [x] Сохранить отдельные значки отключённых/недоступных источников.
- [x] Forced Win64 build `RecorderLnx-opc-device-icons.exe`, exit 0.

# OPC UA — редактор имён используемых тегов — 2026-10-23

# OPC UA: make slow Browse timeout visible — 2026-10-28

- [x] Add persisted `BrowseTimeoutMs`, separate from ordinary Read/Write TimeoutHint.
- [x] Show per-response Browse/BrowseNext timeout in datasource dialog (default 180 s, minimum 30 s).
- [x] Apply setting to socket wait and RequestHeader TimeoutHint for Browse, BrowseNext and attribute reads.
- [ ] Forced Win64 build after exposing the setting.

# OPC UA: cache identity and changed endpoint — 2026-10-27

- [x] Bind the saved Browse tree to the Endpoint that produced it.
- [x] Clear the displayed Browse cache immediately when Refresh is pressed for a different Endpoint.
- [x] Discard legacy Browse snapshots with no recorded Endpoint; their origin cannot be verified.
- [x] Show Browse completion/failure diagnostics with Endpoint and cached/found node counts.
- [x] Preserve existing Recorder tags on Endpoint change using stable `recorderTagId`; legacy configs fall back to old `SourceId + NodeId`.
- [x] Unregister old and register new active OPC UA `SourceId` after the endpoint change.
- [x] Use a 30-second minimum socket and OPC UA RequestHeader timeout throughout Browse/BrowseNext/attribute reads, then restore normal I/O timeout.
- [x] Live `.140:4840` probe: Connect OK, Browse returned 769 nodes, scalar STRING read returned Good quality; elapsed about 171 seconds.
- [x] Forced final Win64 build to `lib/x86_64-win64/RecorderLnx-opc-browse-timeout-final.exe` (235445 lines, exit 0).

- [x] Заменить кнопку адреса на галку: включение дописывает NodeId выбранным тегам, снятие удаляет его из имён.
- [x] Для множественного выбора показывать самую длинную общую подстроку в любом месте имён; `***` отмечает найденную часть.
- [x] При замене общей части не вставлять маркер `***` в итоговые имена.
- [x] Forced Win64 build (`RecorderLnx-opc-name-check.exe`), exit 0.
- [x] Компактно добавлять OPC UA NodeId: оставить сегмент устройства и конечный узел, скрыть промежуточные path-сегменты вроде `Application.GVL`.
- [x] При удалении общей подстроки автоматически сбрасывать галку без повторного изменения имён; мигрировать сохранённые полные NodeId при открытии.
- [x] Пересобрать проверочную Win64-сборку (`RecorderLnx-opc-address.exe`), exit 0; штатный exe остаётся запущен.

# OPC UA: стабильная связь тега и офлайн-дерево — 2026-10-23

- [x] Разделить серверный NodeId/имя узла и имя тега Recorder.
- [x] Хранить stable `recorderTagId` и подтягивать живое имя после переименования.
- [x] Сохранять Browse-дерево в конфиге и загружать его без сети.
- [x] Повторный Browse запускать только кнопкой `Обновить дерево`.
- [x] В общем диалоге тега показывать `SourceId | NodeId`.
- [x] Forced Win64 build и smoke-запуск.

# OPC UA: BrowsePath в имени и сплиттеры редактора — 2026-10-26

- [x] Галка ставит BrowsePath с точками перед именем тега, при снятии путь удаляется.
- [x] Исправлены ResizeAnchor вертикальных сплиттеров и совпадение имени splitter-компонента с полем формы.
- [x] Добавлена кнопка «Добавить» для префикса к именам выбранных тегов.
- [x] Forced Win64 build в отдельный exe из-за блокировки штатного RecorderLnx.exe.

# OPC UA: префикс BrowsePath и предпросмотр имени — 2026-10-27

- [x] Добавлять BrowsePath без последнего сегмента (имени узла), преобразовав `/` в точки.
- [x] При переходе со старого полного BrowsePath удалять прежнее значение перед добавлением нового префикса.
- [x] Под полем редактирования показывать предпросмотр первого выбранного тега: исходное имя `>>>` результат.
- [x] Предпросмотр учитывает режим последнего действия: удалить, заменить или добавить префикс.
- [x] Forced Win64 build в отдельный exe; штатное приложение занято.

# FRF: живые окна и mouse-release — 2026-10-19

- [x] Воспроизвести откат через LCL LM_LBUTTONUP, а не прямой вызов handler.
- [x] Независимые маски EXC/RESP, latest-wins worker для RAM/ring/saved.
- [ ] Production timer/реальный dispatch: линии до release, stale snapshots, Esc.
- [ ] Forced Windows/Linux main builds и профильные регрессии.

# FRF: графическое редактирование окон — 2026-10-19

- [x] Сверить два курсора и два маркера с оригинальным plgEvalFRF.
- [x] Удалить четыре native trackbar; preview, release commit, Escape/captureloss.
- [x] Передать независимый конец экспоненты в DSP и проверить численно.
- [x] Forced Windows/Linux main builds, DSP и focused service regressions.
- [x] Итоговый gesture/GL readback smoke и визуальная приёмка.

# FRF: авторежим маршрута — 2026-10-16

- [x] Поиск/подсказки внутри ComboBox тегов, без отдельных Edit, Enter/Select/Escape.
- [x] На точке → съём → MERA → импульс След. шаг; отдельная перезапись/skip.
- [x] Searchable combos, runtime checkbox, ручная отмена и сброс команды.
- [x] Headless step sync, сохранность RAM, регрессии ошибок и pulse lifecycle.
- [x] Route.ini в конфигурации проекта, v3 и read-only миграция.
- [x] Design-time регистрация общей таблицы, package/IDE build и установка IDE.
- [x] Числовые значения в FRF display, Auto под Sync; main и тесты OK.

# АФЧХ: умные привязки и редактор — 2026-10-16

- [x] Узлы АЧХ/Фаза/FRF, таблица имя/Fs справа, общий поиск, групповой drag.
- [x] Автоподбор полосового RMS/тахо, скаляр last и вектор МО/спектр/тахо.
- [x] Оси X/Y внизу, lg projection, валидация и сохранение/миграция.
- [x] Forced main/UI/binding builds, UI и runtime regressions, Windows visual.

# MX-248: групповая настройка каналов — 2026-10-16

- [x] Ctrl/Shift multiselect и ПКМ → «Редактировать».
- [x] Общие/смешанные поля, сохранность неизменённых и невыбранных каналов.
- [x] Отмена без изменения черновика; существующий IEPE dblclick.
- [x] Forced main build и расширенный UI smoke с modal automation.

# FRF: единые шаги и подписи геометрии — 2026-10-16

- [x] Кнопка одной порции АКА после нажатия без порогового триггера.

- [x] АКА при разных Fs: воздействие приводится к Fs каждого отклика.

- [x] Смена объекта MDB сбрасывает дисковую сохранённость/просмотр, не RAM.

- [x] Просмотр частично сохранённого маршрута без потери runtime-ударов.
- [x] Нормировка по преднастроенному диапазону, маршрутный IntensityOnly.
- [x] Сквозная saved/runtime проверка источника, курсора, возврата без потери RAM.
- [x] Форма только отображения FRF, состав связей редактируется в маршруте.

- [x] Немодальные onTop редакторы с применением Enter и подписками на выбор сцены.
- [x] Авторитетные подписи вершин, очистка дубликата, розовое предупреждение, сохранение/глубокое копирование.
- [x] Route v2: несколько привязок на шаг, миграция v1, один шаг для испытания всего объекта.
- [x] Синхронизация текущего шага с геометрическим редактором и сохранёнными каналами.
- [x] Forced app/UI builds и пять целевых регрессий.

# ЦАП: перечисление аппаратных выходов — 2026-10-15

- [x] Заменить список идентификаторов backend-ов на реальные endpoint-ы устройств.
- [x] Перечислять выходные устройства через единый PortAudio API на Windows/Linux.
- [x] Открывать выбранный, а не только default, PortAudio endpoint.
- [x] Сохранять отдельно backend ID и endpoint при отображении понятного имени.
- [x] Выполнить forced-сборку RecorderLnx и DacCore test.
- [x] Добавить PortAudio Win64 runtime в post-build и Windows-установщик.
- [x] Проверить production discovery на машине: найдено 22 output endpoint-а.

# Коррекция Modbus bit-channel — 2026-10-15

- [x] Публиковать Coil/Discrete Input как числовой канал Recorder `0/1`.
- [x] Перенести преобразование и упаковку бита внутрь Modbus runtime.
- [x] Убрать пользовательскую ошибку обязательного типа Bool.
- [x] Проверить core/runtime/UI и forced-сборку RecorderLnx.

# План доработки MIC-140

## Регрессия 2026-10-14: микрорывок при вращении камеры overlay

- [x] Исправить накопление подпороговых движений указателя в drag overlay.
- [x] Проверить постепенное пересечение порога `ThreeDInteractionTest`.
- [x] Зафиксировать выбранную ось камеры на время одного drag-жеста и не
  пересчитывать её после каждого события мыши.
- [x] Привязать чувствительность красной/зелёной осей к радиусу экранного
  манипулятора и использовать одинаковый пересчёт для вращения камеры и объекта.
- [x] Проверить осевую чувствительность по радиусу, знаку и нулевому движению
  в `ThreeDInteractionTest`.
- [x] Инкрементировать версию приложения до 0.1.170 для различения сборки.
- [ ] Повторить сборку приложения после исправления посторонней ошибки
  `TransformPoint` в `uRecorderFrfIntensityAdapter.pas:78`.
- [ ] Проверить мышиное ощущение осей X/Y и кольца Z в UI после перезапуска.

## Регрессия 2026-10-14: зависание перерисовки после добавления подписей 3D

- [x] Убрать повторное скрытие/показ подписей костей внутри `Paint`.
- [x] Не менять Bounds и текст подписи повторно, если они не изменились.
- [x] Проверить forced-сборкой и живым запуском, что окно приложения отвечает.
- [x] Открыть локальный проект `test185_149` со сценой, точками и костью;
  проверить отрисовку страницы и отзывчивость окна.
- [ ] Отдельно повторно проверить непрерывное мерцание на длинном UI-наблюдении.
- [ ] Продолжить FRF↔геометрия: редактор привязок, modifier интенсивности и
  сохранение привязок по каналу/точке/направлению/виду.

## Итерация 2026-10-14: границы логарифмической шкалы FRF

- [x] Ограничить подписи движущихся логарифмических границ тремя значащими цифрами.
- [x] Не изменять фактические Min/Max и математику pan/zoom.
- [x] Проверить пакет графика и FRF UI smoke.
- [ ] Повторить полную сборку после исправления параллельной ошибки 3D в `uRecorder3dSceneTreeDialog.pas:194`.

## Исправление 2026-10-13: удержание кадра осциллографа по триггеру

- [x] Разрешать следующий захват только после полной настроенной длительности
  кадра, независимо от текущего zoom-окна.
- [x] Сбрасывать блокировку повторного захвата при изменении настроек и сбросе
  состояния осциллограммы.
- [x] Проверить forced Win64-сборки приложения, плагина и ABI probe.
- [ ] Визуально проверить захват спада на повторяющемся сигнале на стенде.

## Архитектура плагина осциллографа — ориентир plgEvalFRF

- [x] Зафиксировать экспорт descriptor discovery, правила Create/Load/Save,
  проверку state и безопасный порядок освобождения callbacks до FreeLibrary.
- [x] Добавить отдельную stateful test DLL и host harness для реального вызова
  ABI из библиотеки: default create, SaveState query/write, отказ на обрезанном
  state без порчи экземпляра, restore round-trip и destroy перед unload.
- [x] Объединить Win64-сборку и оба SDK probe в повторяемый smoke-скрипт.
- [x] Подключить descriptor discovery и generic plugin factory в host runtime,
  с transactional registration и удалением фабрик до unload библиотеки.
- [x] Проверить runtime LoadState/SaveState, копирование компонента и teardown
  через настоящий host loader и отдельную stateful test DLL.
- [ ] Проверить opaque state через project save/reload, undo и placeholder
  отсутствующего plugin; подтвердить atomic persistence на файловом слое.
- [x] Подключить generic host services/configure, transactional Edit и native
  view-surface ABI без передачи Pascal/LCL объектов; Win64 smoke пройден.
- [x] Проверить настоящую DLL форму: pixels/input/resize/edit hit-test,
  parent recreate/destroy, два unload/reload и failed-detach fallback/pin.
- [x] Возвращать revision и history одним атомарным снимком.
- [ ] Проверить Linux GTK2 native view и modal editor.
- [ ] Перенести production Oscillogram model/view/editor/state, включая base-page.
- [ ] Удалить host casts/factory/view/editor/serializer ветви осциллографа;
  миграцию старых ключей выполнять в plugin через общий контракт.
- [ ] Пройти project/Undo/placeholder и trigger/cursor/legend smoke,
  Win64/Linux сборки и итоговые независимые аудиторские допуски.
- [x] Зафиксировать, что в текущем ABI `DoEvent` добавлен после старого
  префикса `TRecorderPluginComponentSpec`; плагин принимает старый размер.
- [x] Добавить probe совместимости старого размера записи компонента.
- [ ] Перенести модель, редактор, представление и реакции осциллографа в
  самодостаточный плагин; RecorderLnx оставляет только общий ABI и сервисы.
- [ ] Сверить роли IRecorderPlugin, component factory и form registration с
  `recorder/plgEvalFRF`; не считать старую версию host целевым ограничением.

## 2026-10-13: изменяемые ширины колонок легенды осциллографа

- [x] Разрешить drag-изменение ширины всех колонок легенды.
- [x] Сохранять заданные пропорции колонок при resize родительской панели.
- [x] На основной панели дать enable-триггер и checkbox «Спад»; выключенное
  состояние checkbox означает фронт вверх.
- [x] Выбор тега триггера оставить только в редакторе компонента.
- [ ] Проверить мышиное изменение колонок в запущенном UI.
- [ ] Проверить работу обоих фронтов захвата в runtime.
- [x] Выполнить forced Win64-сборку RecorderLnx.

## Корректировка 2026-10-13: контейнер splitter-а легенды

- [x] Вынести таблицу легенды в нижний `alBottom`-контейнер, отдельный от
  splitter-а; оставить график `alClient`, правую панель `alRight` и toolbar
  `alTop`.
- [x] Не запускать авто-раскладку легенды во время перетаскивания splitter-а.
- [x] Поднять версию до 0.1.160, собрать Win64 и Inno Setup.
- [x] Установить на MIC-315 и сверить версию и SHA-256 EXE.
- [ ] Визуально проверить перетаскивание splitter-а и увеличение легенды в UI.

## Корректировка 2026-10-13: заполнение панели легенды

- [x] Заполнять внутренний scrollbox таблицей легенды с `Align=alClient`.
- [x] Поднять версию до 0.1.161, выполнить forced build и собрать Inno Setup.
- [x] Установить на MIC-315 и сравнить SHA-256 EXE с payload.
- [ ] Проверить фактический вид легенды при запуске RecorderLnx.

## Итерация 2026-10-13: сплиттер и высота легенды осциллографа

- [x] Добавить перетаскиваемую границу между графиком и легендой.
- [x] Подбирать высоту легенды по числу строк; при изменении числа сигналов
  сбрасывать ручную высоту, при обычном resize сохранять её и ограничивать
  доступным местом.
- [x] Выполнить forced Win64 сборку установщика 0.1.159 и установить на
  MIC-315; последующая корректировка контейнера поставлена как 0.1.160.
- [ ] Визуально проверить перетаскивание splitter, малую высоту окна и
  hide/show легенды в запущенном UI.

## Итерация 2026-10-13: имена helper-ов в 3D-сцене

- [x] Отображать имя каждой Skin-кости рядом с её helper-узлом.
- [x] Рисовать подписи после OpenGL-кадра поверх геометрии.
- [x] Сохранять постоянный экранный размер и актуальную мировую позицию.
- [x] Выполнить forced Win64-сборку RecorderLnx.

## Итерация 2026-10-13: легенда осцилла и активные оси спектра

- [x] Осциллограф: растянуть таблицу легенды по панели, уместить все сигналы по высоте при обычном размере, сохранить раскрытое состояние по умолчанию и отобразить реальные цвета рядов.
- [x] Редактор спектра: синхронизировать выбор/добавление тега с осью; новая ось назначается активной строке или становится осью следующего добавления; Cancel не меняет компонент.
- [x] Спектр: раскрасить оси палитрой, выбрать начальную активную ось и сделать pan/zoom только по ней; активировать ось кликом по её полосе.
- [ ] Проверить диалоговые переходы, несколько независимых осей, resize и runtime-рендер графиков; сохранить доказательства.
- [x] Forced Win64-сборка RecorderLnx и изменённых тестовых целей.

## Итерация 2026-10-13: подписи осей, спектр и легенда

- [x] Округлять подписи всех линейных осей до 0,01% диапазона.
- [x] Проверить сохранение нескольких осей спектра и назначений рядов round-trip тестом.
- [x] Подтвердить, что легенда осциллографа в исходниках уже таблица фиксированной ширины.
- [x] Пересобрать установщик с исправлением шкалы и установить на `192.168.15.84`; визуальную проверку оставить до запуска RecorderLnx.
- [ ] Довести перенос панели осциллографа из хоста в плагин (см. незакрытые пункты ниже).

## Итерация 2026-10-13: легенда и единый X-курсор осциллографа

- [x] Заменить меняющую ширину строку легенды таблицей с фиксированными колонками.
- [x] Удалить отдельную красную пару линий и управлять штатным курсором TOglChart.
- [x] Связать Y1/Y2/dY с X1/X2; расчёт dX и частоты выполнять callback компонента-плагина.
- [x] Использовать Home/Ctrl+Home для первого/второго штатного курсора.
- [x] Проверить forced-сборки приложения и плагина и probe-тест callback.

## Итерация 2026-10-12: поиск параметра SVG

- [x] Добавить поле «Поиск параметра» на вкладку параметров SVG.
- [x] Фильтровать строки по подстроке имени без учёта регистра, сохраняя строки и привязки.
- [x] Проверить forced Win64-сборкой.

## Итерация 2026-10-12: MX-248 — привязка и видимость каналов

- [x] При ручном изменении алиаса показывать режим `Ручное именование`.
- [x] Передавать результат общего поиска в комбобокс карточки MX-248.
- [x] Не менять маршрут молча при заполнении списка найденных плат.
- [x] Создавать/мигрировать восемь тегов в GUI-потоке после успешного Apply.
- [x] Немедленно регистрировать настроенный MX-248 активным источником.
- [x] Проверить UI/runtime smoke-тестами и полной forced Win64-сборкой.
- [x] Собрать установщик и развернуть на стенде `192.168.15.84`.

## Итерация 2026-10-12: полное владение UI плагином осциллографа

- [x] Зафиксировать запрет плагин-специфичных реакций в хосте.
- [x] Вынести формирование подписи двойного X-курсора в plugin callback.
- [x] Ввести версионированный контракт UI-state/event/action без LCL в ABI.
- [ ] Перенести в плагин toolbar, панель настроек, легенду и выбор сингалов.
- [ ] Перенести в плагин курсоры, trigger, auto-range, оси и мышиные реакции.
- [ ] Перенести в плагин все подписи, метрики и решения о видимости.
- [x] Удалить `fPluginMode`, `RecorderIsPluginOscillograph` и TypeId-ветки из UI/сохранения.
- [ ] Проверить ABI probe, UI smoke, Win64/Linux forced build и живой restart плагина.

## Итерация 2026-10-12: MX-248 invalid configuration при старте

- [x] Снять фактическую конфигурацию и журнал с ПК `192.168.15.84`.
- [x] Исправить маршрут платы `2:14`, частоту 512000 Hz и связи восьми тегов.
- [x] Отделить acquisition-свойства от служебных `pxi.*` перед строгой проверкой.
- [x] Добавить миграцию устаревшей неподдерживаемой частоты.
- [x] Выполнить forced-сборку, собрать установщик и развернуть его на ПК с MX-248.
- [x] Подтвердить успешный старт и подготовку оборудования по удалённому логу.

## Итерация 2026-10-09: Linux 0.1.159 на всех КИП

- [x] Поднять версию выпуска до 0.1.159.
- [x] Выполнить полные forced Linux- и Win64-сборки.
- [x] Собрать DEB из свежего проверенного ELF.
- [x] Установить пакет на KIP-1, KIP-2, KIP-3 и KIP-4.
- [x] Сверить версию, install-check и SHA-256 установленного ELF на 4/4 узлах.

## Итерация 2026-10-09: общий компонент таблицы каналов

- [x] Добавить в SharedUtils таблицу с именованными колонками.
- [x] Сделать колонки флажка и цветного маркера независимо отключаемыми.
- [x] Перевести список каналов Impact Hammer на общий компонент.
- [x] Проверить заголовки, отрисовку и переключение в UI smoke-тесте.
- [ ] Повторить полную forced Windows-сборку после освобождения корневых LFM работающим RecorderLnx (текущая попытка дошла через новый компонент и остановилась с FPC 9032 на `uRecorderCalibrationPropertiesDialog.lfm`).

## Итерация 2026-10-09: постоянная подсветка выбранного тега

- [x] Не скрывать цветовое выделение строки правого списка при уходе фокуса.
- [x] Проверить полной forced Windows-сборкой.

## Итерация 2026-10-09: поиск тегов без учёта регистра

- [x] Использовать UTF-8-приведение регистра в диалоге настройки компонента.
- [x] Искать по имени, адресу и описанию тега независимо от регистра.
- [x] Проверить полной forced Windows-сборкой.

## Итерация 2026-10-09: переход к тегу из цифрового представления

- [x] Находить тег по любой строке его блока в таблице цифровых каналов.
- [x] Передавать связанный тег цифрового индикатора в главную форму.
- [x] Выделять тег справа, показывать его и переводить фокус на список.
- [x] Проверить полной forced Windows-сборкой.

## Итерация 2026-10-09: частотная видимость тахоканала FRF

- [x] Оставлять воздействие видимым во временной области при снятой галке.
- [x] Скрывать воздействие в спектре при снятой галке.
- [x] Не менять существующую сквозную логику каналов отклика.
- [x] Проверить пустой и зарегистрированный удар в `ImpactHammerUiSmoke`.
- [ ] Повторить полную forced-сборку после освобождения корневых LFM рабочего RecorderLnx.

## Итерация 2026-10-09: сохранение настроек 3D при Undo

- [x] Найти общий путь создания и восстановления снимка Ctrl+Z.
- [x] Подключить глубокое копирование `TRecorder3dComponent` к Undo/Copy/Paste.
- [x] Сохранять общий флаг использования неактивных тегов.
- [x] Проверить forced-сборкой FormModel и приложения с отдельным exe.
- [x] Зафиксировать причину и правило против повторения дефекта.

## Итерация 2026-10-09: PXI MX-248 через x86 DevAPI bridge

- [x] Сверить модель MX-248 с оригинальным `mx224v14` и шаблоном MIC-140.
- [x] Создать `Device/PXI/MX248` с typed config, properties и lifecycle core.
- [x] Зафиксировать архитектуру, первоисточники, аннотации и ограничения в
  `Device/PXI/MX248/Docs/README.md`.
- [x] Добавить проверяемый x86 DevAPI stack в Windows Inno Setup installer.
- [x] Реализовать x86 bridge и versioned IPC transport.
- [x] Подключить datasource, tags, factory/runtime selector и settings UI.
- [x] Подключить production units к инспектору проекта `RecorderLnx.lpi`.
- [x] Выполнить forced Windows build и полный Inno Setup build.
- [ ] Завершить повторную software-приёмку read-path и route selector.
- [ ] Выполнить Linux build Windows transport stub.
- [ ] Выполнить hardware smoke на PXI MX-248 и parity с Recorder.

## Итерация 2026-10-08: безопасное выключение из rcPanel

- [x] Перед poweroff запросить штатное завершение RecorderLnx.
- [x] Выполнить завершение в основном LCL-потоке с полным cleanup устройств.
- [x] Отменять poweroff, если RecorderLnx не завершился за 15 секунд.
- [x] Проверить forced Win64-сборки HostAgent и RecorderLnx.
- [x] Проверить Linux-сборку и штатный выход процесса на Astra VM.
- [ ] На MIC-140 проверить повторное подключение после выключения из rcPanel.

## Итерация 2026-10-08: экранный порог и границы времени

- [x] Перевести горизонтальный порог на экранную ширину объектового viewport с учётом полей осей.
- [x] Зафиксировать временную шкалу по настроенной длительности `CaptureSamples/Fs`.
- [x] Ограничить pan и все варианты zoom преднастроенным X-диапазоном.
- [x] Проверить смену удара с другим массивом X в UI smoke.
- [x] Выполнить forced-сборки общей библиотеки, smoke-теста и приложения.

## Итерация 2026-10-08: интерактивные экстремумы и полный временной порог

- [x] Перестраивать длину временного порога после автоподбора X нового удара.
- [x] Проверить два удара с различными X-диапазонами.
- [x] Пересчитывать таблицу и флажки во время перетаскивания с ограничением частоты обновления.
- [x] Провести пороговую линию от минимального до максимального X сигнала.
- [x] Проверить UI smoke и полной forced-сборкой приложения.

## Итерация 2026-10-07: MIC-185 Ом и восстановление потока после Apply

- [x] Передать менеджер источников в MIC-185 hardware settings и обновлять runtime transforms после успешного Apply/OK.
- [x] Возобновлять ранее запущенный live MIC-185 после программирования, включая путь ошибки.
- [x] Сохранять ручную единицу при `AutoUnit=False` после загрузки проекта.
- [x] Не применять аппаратную ГХ другого диапазона; перепривязывать к ГХ текущего диапазона.
- [x] Проверить unit/transform test, project roundtrip и forced Win64 build.
- [x] Выполнить fresh Linux deploy на все KIP и проверить KIP-3 с реальным MIC-185.

## Итерация 2026-10-07: компонент базы испытаний MeraBase

- [x] Добавить самостоятельную кнопку «База испытаний» в палитру конструктора.
- [x] Создавать встроенный компонент, а не открывать диалог главной формы.
- [x] Показать каскад объект → испытание → регистрация и свойства контекста.
- [x] Применять выбор к рабочему SQLdb manager и последующим регистрациям.
- [x] Ограничить размещение одним компонентом на форме.
- [x] Проверить forced-сборкой приложения и интеграционным Mdb-тестом.

## Итерация 2026-10-07: форма и флажки экстремумов FRF

- [x] Подсветить выбранный в таблице экстремум на графике с приоритетом в плотной раскладке.
- [x] Проверить выбор в UI smoke и полной forced-сборкой.

- [x] Сделать отдельную форму экстремумов поверх основного окна.
- [x] Сверить размещение флажков с исходным plgEvalFRF.
- [x] Ограничить флажки частотной страницей и исключить пересечение рамок.
- [x] Проверить LFM, два совпадающих флажка и правый край в UI smoke.
- [x] Повторить общую сборку после исправления независимого Mdb-модуля.
- [ ] Проверить живое окно с плотным набором экстремумов.


## Итерация 2026-10-07: сброс Y в частотном FRF

- [x] Убрать автоподбор Y из явного сброса частотной страницы двойным щелчком.
- [x] Проверить возврат настроенных X max = 20000 и Y max = 2000 в UI smoke.
- [x] Собрать RecorderLnx в отдельный EXE, не прерывая рабочий процесс.
- [ ] После закрытия работающего RecorderLnx пересобрать штатный EXE и проверить живой double-click.


## Итерация 2026-10-07: архитектура драйверов v2

- [x] Сравнить слои RecorderLnx с Delphi2020 MIC-140 командой аудиторов.
- [x] Зафиксировать сохраняемые production-абстракции и непереносимые части теста.
- [x] Спроектировать optional строковый property capability для единого диалога.
- [x] Спроектировать параллельные MIC140v2/MIC185v2 с per-source selector и rollback.
- [ ] Добавить characterization tests runtime factory и текущего lifecycle.
- [ ] Ввести additive contracts и factory/provider registry без смены поведения.
- [ ] Реализовать v1 adapter и общий schema-driven settings dialog.
- [ ] Реализовать и принять MIC140v2, затем отдельно MIC185v2.

## Итерация 2026-10-07: TCP ping errno 111

- [x] Сопоставить TCP ping с рабочей MIC-140-сессией на KIP-3.
- [x] Не открывать второй сокет для выбранного устройства с live-сессией.
- [x] Подтвердить отдельный отказ listener `.14.40:4000` на KIP-4.
- [x] Выполнить forced Win64/Linux build и установить пакет на KIP-3/KIP-4.
- [ ] После освобождения возможного внешнего владельца или power-cycle
  подтвердить открытие `.14.40:4000` и Preview на KIP-4.

## Итерация 2026-10-07: устойчивые ссылки визуализации на теги

- [x] Сделать строковое имя авторитетной постоянной ссылкой, ID — legacy fallback.
- [x] Добавить автоматическое переразрешение 3D Skin при изменении состава тегов.
- [x] Добавить сохраняемый флажок `Использовать неактивные` в общий редактор и Skin.
- [x] Проверить удаление и повторное появление тега с новым ID.
- [x] Выполнить forced-сборку отдельной verify-цели.
- [ ] После закрытия рабочего RecorderLnx перелинковать штатный EXE.

## Итерация 2026-10-07: векторные теги в 3D Skin

- [x] Разрешить векторные каналы в поиске и runtime-привязке к кости.
- [x] Добавить для каждой оси выбор последнего отсчёта или оценки тега по умолчанию.
- [x] Сохранить режимы в проекте с обратной совместимостью.
- [x] Проверить runtime и roundtrip профильным тестом.
- [x] Выполнить forced-сборку через отдельную verify-цель.

## Итерация 2026-10-07: освобождение сессии при выходе

- [x] Проверить цепочку остановки источника и сравнить транспорт с исправлением MIC-185.
- [x] Добавить orderly TCP shutdown перед закрытием сокета MIC-140.
- [x] Выполнить forced-сборку RecorderLnx с отдельным EXE.
- [ ] Проверить на стенде через `Ethernet 2`: закрыть Recorder во время Preview, затем подтвердить ping и новое подключение без сброса питания.

## Итерация 2026-10-07: предупреждение об аппаратной ГХ

- [x] Убрать проверку отсутствующих TIn-ГХ при входе в настройки и включении термокомпенсации.
- [x] Оставить сообщение об отсутствии ГХ только в результате фактической вычитки flash.
- [x] Выполнить forced-сборку RecorderLnx.

## Итерация 2026-10-07: масштабирование FRF

- [x] Ограничить обратный X-zoom временного графика интервалом отсчётов выбранного удара.
- [x] Восстанавливать частотный X при двойном щелчке из настроек, а не автоподбором по данным.
- [x] Добавить UI smoke с X max = 20000 и проверкой временного preset.
- [x] Выполнить финальную forced-сборку RecorderLnx после параллельных доработок FRF.
- [x] Показать X/Y/индекс отсчёта и декремент в легенде курсора.
- [x] Проверить алгоритм пороговых экстремумов профильным тестом и сборкой.
- [ ] Проверить живое перетаскивание порога и оконных маркеров на рабочей конфигурации.

## Итерация 2026-10-06: флажки и история ударов FRF

- [x] Исправить пиксельную позицию owner-draw checkbox и проверить её в UI smoke.
- [x] Не пересоздавать службу и не очищать удары при повторном открытии редактора без изменения настроек.
- [x] Проверить сохранённый Welch=False и service-level путь спектра молотка против прямого DSP.
- [ ] Доказать причину отличия синего спектра по raw-буферу того же живого удара.
- [x] Повторить общую сборку после устранения параллельной ошибки `UI/uTagSettingsDialog.pas`.


## Итерация 2026-10-06: полиморфная балансировка из TagSettings

- [x] Убрать распознавание MIC-140/MIC-185/MC-032 из `CanZeroBalance`.
- [x] Определять доступность через `IRecorderZeroBalanceSupport` datasource.
- [x] Перенести синхронизацию единицы MIC-185 в `TRecorderMic185DataSource`.
- [x] Проверить forced-сборкой приложения с отдельным EXE.
- [ ] Восстановить отдельную сборку `RecorderDataSourcesTest` после переноса `uRecorderSqlTrendModel`.

## Итерация 2026-10-06: пустой список FRF до удара

- [x] Показывать настроенные каналы и флажки до первого зарегистрированного удара.
- [x] Не очищать снимок на время фоновой обработки удара.
- [x] Показывать ошибку привязки тегов и сбрасывать старый снимок при реконфигурации.
- [x] Проверить UI smoke и полную forced-сборку.
- [ ] Проверить реальный приход нового удара на стенде пользователя.


## Итерация 2026-10-06: размер иконок настройки канала

- [x] Найти источник увеличения кнопок и потери качества.
- [x] Отделить размер ячейки общего ImageList от размера кнопки.
- [x] Вернуть пиктограммы 32 px в штатных кнопках 32×34.
- [x] Проверить forced-сборкой без остановки рабочего RecorderLnx.

## Итерация 2026-10-06: линии и спектр ударного FRF

- [x] Исправить геометрию checkbox в списке линий.
- [x] Синхронизировать видимость временного и частотного графиков.
- [x] Убрать лишнее усреднение FFT при выключенном Welch.
- [x] Проверить спектр FRF против обычного Spectrum bin-by-bin на одном буфере.
- [x] Собрать профильные тесты и основное приложение.
- [ ] Сравнить оба компонента на одном сохранённом живом ударе.


## Итерация 2026-10-06: Linux 0.1.148 на всех узлах

- [x] Вернуть Linux-default IDE/portable запуска в `~/Mera Files`.
- [x] Проверить автосоздание `RecorderLnx/app.ini` со штатными defaults.
- [x] Выполнить forced Linux-сборку и Windows verify-сборку.
- [x] Собрать актуальный DEB 0.1.148.
- [x] Установить и сверить хеш на KIP-1…KIP-4, ARM `.200` и DB `.92`.
- [ ] Установить на MIC-200 после восстановления доступа к `192.168.5.244`.

## Итерация 2026-10-06: видимость кнопки FRF

- [x] Перенести кнопку настроек из обрезаемого правого края в видимую часть верхней панели.
- [x] Добавить проверку положения в UI smoke при ширине 320 px.
- [x] Проверить forced-сборку с альтернативным именем EXE.
- [ ] После закрытия работающего RecorderLnx повторить сборку штатного EXE и проверить расположение в RT.

## Итерация 2026-10-06: настройки FRF в RT

- [x] Убрать открытие настроек FRF правой кнопкой мыши, оставив жест графику для pan.
- [x] Добавить кнопку настройки в LFM виджета с общей пиктограммой `CIconSettings` из `ilCommandButtons`.
- [x] Проверить полную сборку RecorderLnx и UI smoke.

## Итерация 2026-10-06: граница компонента тренда

- [x] Добавить внешний контур вокруг графика и легенды тренда.
- [x] Проверить forced-сборкой приложения без остановки рабочего RecorderLnx.

## Итерация 2026-10-06: отдельная ось воздействия и листание ударов

- [x] Добавить в LFM-настройки флажок «Воздействие в отдельную ось» только для временной страницы и сохранять его в модели.
- [x] Привязать молоток и порог к отдельной Y-оси; отклики оставить на основной.
- [x] Автоподбирать обе временные оси после выбора/появления удара и по двойному щелчку.
- [x] Обновлять снимок сразу после кнопок листания; проверить в UI smoke переход 2 → 1 → 2.
- [x] Собрать штатный EXE после завершения прежнего процесса.
- [ ] Проверить на живом измерении.

## Итерация 2026-10-06: живые секционные настройки OPC UA

- [x] Исправить splitter дерева/свойств и минимальные размеры панелей.
- [x] Перенести таблицу протокольных настроек в LFM и разбить на разделы.
- [x] Убрать скрытый предел 100 для Read и подключить лимит Browse к запросу.
- [x] Точно подписать TimeoutHint и пометить Subscription/HistoryRead как неподдерживаемые.
- [x] Выполнить forced Windows-сборку и smoke-запуск.
- [ ] Проверить Linux-сборку и реальный Browse на доступном OPC UA сервере.


## Итерация 2026-10-06: график ударного FRF

- [x] Сделать пунктир порога с фиксированным пиксельным шагом через OpenGL line stipple.
- [x] Показать флажки видимости линий и явно подписать выбор окна FFT.
- [x] Применять сохранённый минимум Y при автоматическом подборе верхней границы.
- [x] Исправить обратный zoom временной страницы: отдалять от текущего диапазона без ложного Preset 0…1.
- [x] Проверить хранение временных буферов каждого удара и переключение кнопками в сервисном тесте.
- [ ] Повторить полную сборку приложения после исправления параллельного модуля 3D и проверить GUI вручную.

## Итерация 2026-10-05: валидация FFT ударного FRF

- [x] Разрешить FFT, покрывающий сегмент Welch, даже если полный интервал захвата длиннее.
- [x] Согласовать проверку модели и DSP, защитить расчёт FFT с zero-pad от переполнения.
- [x] Проверить модель тестом и полной сборкой приложения.

## Итерация 2026-10-05: расширяемый ЦАП

- [x] Разобрать генерацию, WinMM backend, зеркало в тег и writable-tag управление в `plgControlCyclogram`.
- [x] Зафиксировать границы provider / session / backend / tag adapter и жизненный цикл ЦАП.
- [ ] Согласовать тип первого headless-теста и поведение при несовпадении частот.
- [x] Реализовать Core-контракты и `null` backend без Windows-зависимостей.
- [x] Реализовать маршруты «генератор -> ЦАП -> тег» и «тег -> ЦАП».
- [x] Объединить Windows/Linux audio в один динамический PortAudio V19 backend.
- [x] Добавить модули ЦАП в `RecorderLnx.lpi` с иерархией `Device/DAC/{Core,Audio,Null,PXIe}`.
- [x] Подключить компонент и runtime ЦАП к основной фабрике RecorderLnx.
- [x] Сгруппировать ЦАП и генератор сигналов в одной группе палитры `Сигналы`.
- [x] Добавить LFM-редактор ЦАП, выбор входного/зеркального тега с поиском,
  сохранение проекта, глубокое копирование и поддержку undo-снимков.
- [x] Настроить логические блоки тегов генератора для прямого маршрута в ЦАП.
- [x] Повторить визуальный `DAC Control` из `uDACFrm`: Play/Stop, backend,
  Refresh/Save, вкладки Sin/AccuracySin/SweepSin и параметры сигнала.
- [x] Добавить встроенный runtime-генератор синуса/sweep и сохранить его
  параметры в проекте без зависимости от конкретного аудио/PXIe backend.
- [ ] Реализовать PXIe backend после выбора модели модуля и vendor SDK.

## Итерация 2026-10-05: настройки ударного FRF

- [x] Выбирать несколько доступных тегов мышью с Ctrl/Shift и переносить группу одним drag; первый тег в пустом дереве становится молотком, остальные — откликами.
- [x] Изначально держать дерево пустым; отдельно выбирать тахо датчик и немедленно обновлять имя корня. В дереве показывать только имена каналов.
- [x] Заменить полярность галкой «Фронт» при включении и «Спад» при выключении, убрать гистерезис, показывать время в секундах и размер порции в точках по Fs выбранного тега.
- [x] Убрать повторные поля Force/exp из диалога и оставить управление окном на поверхности компонента.
- [x] Показать и перетаскивать горизонтальный порог на временном графике с обновлением действующего триггера.
- [x] Менять FFT стрелками на соседние степени двойки и показывать длительность `N/Fs` в секундах.
- [x] Проверить forced Windows-сборку и тест/создание LFM-диалога.
- [x] Добавить сохраняемое отключение Welch с блокировкой N/перекрытия.
- [x] Применять ручные диапазоны осей сразу после реконфигурации view.
- [x] Добавить runtime-панель удара, числовой пунктирный порог и широкую легенду.
- [x] Скрывать удар без удаления с пересчётом FRF/когерентности и удалять отдельно.
- [x] Переключать Spectrum/FRF/Phase/Coherence, окно и показ экстремумов.
- [x] Double-click: fit временной области и возврат FFT к предустановленному масштабу.
- [x] Не заменять заданный частотный XMin=1 Гц логарифмическим epsilon.
- [x] Открывать настройки FRF правой кнопкой в runtime без конструктора мнемосхемы.
- [x] По умолчанию сохранять результат в каталог текущего замера через сменный provider.
- [x] Показывать во времени только последний либо выбранный удар, не смешивая их на графике.
- [x] Уплотнить легенду, добавить цветовые маркеры и fallback на выделенный сигнал.
- [x] Назначать цвета сигналов из общей стандартной палитры: синий, зелёный, красный и далее.
- [x] Заменить список вида результата радиогруппой и удерживать X max из таблицы осей.
- [x] Для Time-domain оставить Y min/Y max пустыми, серыми и недоступными.

## Итерация 2026-10-05: SVG-прибор по значениям каналов

- [x] Заменить параметры углов на `LeftValue` и `RightValue` в исходном шаблоне.
- [x] Вычислять угол по минимуму/максимуму своей шкалы и ограничивать стрелку диапазоном.
- [x] Сохранить числовое редактирование значения, которое также выводится текстом.
- [x] Проверить SVG-рендер и существующие тесты, собрать альтернативный EXE.
- [ ] Обновить рабочий EXE и установленный SVG одновременно, когда сеанс приложения можно завершить.

## Итерация 2026-10-05: редактор и point-skin 3D

- [x] Double-click объекта открывает его редактор вершин и сохраняет selection/focus.
- [x] Скрывать инспектор разбиений для импортированных объектов.
- [x] Кнопки и клавиши 3D/C, TOP/T, FRONT/F, BOT/B.
- [x] Ортографические TOP/FRONT/BOT: rotate запрещён, pan/zoom сохранены.
- [x] Компактная экранная триада осей в левом нижнем углу.
- [x] Глобальная триада ориентируется по камере и поднята над нижней панелью.
- [x] Rotate вокруг selected/scene target; Ctrl+оси вращают selected локально.
- [x] Добавление/удаление четырёх примитивов, X/Y/Z и persistent scene edits.
- [x] Сохранение полной LocalTransform независимо от render flags.
- [x] Продольная сетка балки с цельными торцами и live iterations.
- [x] Immutable bind positions и weighted local-space skin evaluator.
- [x] Дочерняя иерархия helper: объект перемещается вместе со всеми костями.
- [x] UI имени/helper/веса для выбранной logical vertex и point-specific tags.
- [x] Persistence point influences и helper bind pose.
- [x] Стабильные экранные подписи значений поверх OpenGL без дочерних TLabel.
- [x] Свободный orbit вне handles и угловое вращение камеры по синему кольцу.
- [ ] Импорт OBR Skin1 и подписи имён точек непосредственно в viewport.

## Итерация 2026-10-05: допуск выбора вершины 3D

- [x] Искать вершину выбранного объекта, даже если луч промахнулся по его поверхности.
- [x] Увеличить экранный допуск с 5 до 7 пикселей по осям.
- [x] Собрать отдельный EXE и выполнить `ThreeDInteractionTest`.
- [ ] Проверить интерактивно в новой версии программы, не останавливая текущий сеанс пользователя.

## Итерация 2026-10-01: ударный FRF до функционального соответствия

- [x] Зафиксировать полную parity-матрицу `Docs/impact-frf-parity.md` по `uSRSFrm`.
- [ ] Закрыть `SRS-D01..D09`: trigger, синхронизация, impacts, FFT, H0/H1/H2,
  coherence, hide/delete/recompute и Welch.
- [ ] Закрыть `SRS-P01..P04`: единый immutable multi-curve snapshot и общий
  production consumer для графика и 3D.
- [ ] Закрыть `SRS-C01..C04`: модель компонента, LFM-настройки и persistence.
- [ ] Закрыть `SRS-U01..U06`: runtime UI ударов, временных сигналов, FRF,
  phase/coherence и управляющих команд.
- [ ] Закрыть `SRS-X01..X05`: экспортные порты и адаптеры без IO в UI/domain.
- [ ] Закрыть `SRS-3D01..3D04`: stable curve/helper binding и snapshot-driven 3D.
- [ ] Закрыть `SRS-T01..T08`: golden/runtime/persistence/export/3D тесты и сборки.
- [x] Создать первый headless Core и отдельный `ImpactHammerTest`.
- [ ] Исправить замечания первого аудита H0/lifecycle/numerics/snapshot integration.


## Итерация 2026-10-01: LFM-редактор АФЧХ

- [x] Вынести форму редактора АФЧХ в соседний `.lfm`.
- [x] Сократить имя модуля, класса, API и полей (`Rc`, `Freq`, `Resp`, `Dlg`, `Buf`).
- [x] Закрепить обязательные LFM и короткие имена в правилах проекта.
- [x] Проверить компиляцию нового диалога в составе forced Windows-сборки.
- [ ] Довести общую сборку после возврата отсутствующего `uRecorderDonutIcon.lrs`.

## Итерация 2026-10-01: единый ImageList

- [x] Закрепить `ilCommandButtons` из `uMainForm.lfm` как единый набор иконок.
- [x] Вынести именованные индексы в `Components/Editor/uRcIconIds.pas`.
- [x] Подключить модуль индексов к текущим потребителям иконок.
- [x] Добавить правило: новые иконки не хранить в отдельных списках и не задавать индексы магическими числами.
- [x] Удалить runtime-загрузку/дорисовку иконок и локальные списки диалога тега.
- [x] Централизовать строковые ID палитры и оставшиеся индексы дерева устройств.

## Итерация 2026-10-01: группа изображений и 3D-сцены

- [x] Объединить «Картинку» и «3D» в одну группу палитры «Изображения».
- [x] Добавить для 3D-сцены отдельную пиктограмму с проекцией куба.
- [x] Выполнить forced Windows-сборку с отдельным выходным EXE.

## Итерация 2026-10-01: установка 0.1.145 на KIP и MIC-200

- [x] Выполнить forced Linux-сборку и собрать DEB 0.1.145.
- [x] Установить и проверить пакет на MIC-200.
- [ ] Установить пакет на KIP1–KIP4 после восстановления их сетевой доступности.

## Итерация 2026-10-01: подключение 3D-компонента к RecorderLnx

- [x] Перенести платформонезависимый 3D core/contracts в `Lazarus/SharedUtils/3d`.
- [x] Реализовать LCL/OpenGL host без VCL/WGL и раннего создания Handle.
- [x] Зарегистрировать модель, фабрику палитры и `IVForm` view RecorderLnx.
- [x] Сохранять TypeId, bounds, сцену, камеру, фон и оси в GUI-конфиге.
- [x] Отрисовать интерактивную тестовую 3D-сцену с dirty-only refresh.
- [x] Выполнить forced Windows-сборку.
- [ ] Выполнить forced Linux-сборку на Linux host.
- [ ] Перенести OBR/OBA loader и helper/tag/FRF/pressure adapters отдельными слоями.

## Итерация 2026-09-30: app.ini внутри сетевого MeraFiles

- [x] Использовать на Linux физический корень SMB-ресурса `/srv/recorderlnx/MeraFiles`.
- [x] Формировать `RecorderLnx/app.ini` непосредственно внутри этого корня.
- [x] Обновить DEB, install-check, paths.ini и Firebird/rcPanel-настройку.
- [x] Перенести рабочий app.ini MIC-200 и проверить его через UNC.
- [x] Выполнить forced Windows-сборку.

## Итерация 2026-09-30: активация оси плагинного осциллографа

- [x] По клику на линию, подпись или метку Y-оси выбирать первый ее сигнал.
- [ ] Проверить сборкой Windows.

## Итерация 2026-09-30: отчет по измерительным сечениям

- [x] Добавить к точке сечения текстовую информацию и ее сохранение.
- [x] Добавить панель отчета, splitter, выбор текущего/всех сечений и TMemo.
- [x] Формировать ODS с каналами, значениями и расчетными сигмами.
- [x] Запоминать каталог и предлагать открыть готовый отчет.
- [x] Проверить сборкой Windows и Linux.

## Итерация 2026-09-30: курсоры спектра и выбор оси осциллографа

- [x] При показе курсоров спектра ставить X1/X2 на 20%/80% видимого X.
- [x] Учитывать линейную и логарифмическую шкалу спектра.
- [x] По клику на ось плагинного осциллографа выбирать первый её сигнал.
- [ ] Повторить полную линковку после устранения параллельного конфликта
  `uRecorderSqlDataSource.UnitName`.
- [x] Собрать Linux 0.1.122 и установить только на MIC-200.

## Итерация 2026-09-30: AutoUnit, оценки и спектры

- [x] В AutoUnit менять выходную единицу последней активной ГХ без снятия Auto.
- [x] Ограничить единицы физической категорией выхода ГХ.
- [x] Считать оценку по заданной порции, независимо от размера входного блока.
- [x] Каскадировать конфигурацию спектра на дочерние каналы и брать их Fs из тегов.
- [x] Убрать тахоканал из диалога компонента спектра.
- [x] Собрать и установить RecorderLnx 0.1.119 на MIC-200.

## Итерация 2026-09-29: MIC-140 .14.40 на KIP4

- [x] Проверить маршрут, ping и TCP/4000 с KIP4.
- [x] Подтвердить отсутствие рабочей сессии RecorderLnx.
- [x] Убрать probe-соединения перед монопольным production Connect.
- [x] Выполнить forced Windows/Linux сборки RecorderLnx 0.1.114.
- [x] Первой установить и запустить 0.1.114 на KIP4.
- [x] Проверить ESTAB и рост принятых данных от 192.168.14.40.

## Итерация 2026-09-29: KIP2 Firebird и частота MIC-185

- [x] Не маскировать исходное исключение Firebird ошибкой очистки соединения.
- [x] Устранить расхождение 10/100 Гц между tagLinks и source-wide настройкой.
- [x] Выполнить forced Windows/Linux сборки RecorderLnx 0.1.107.
- [x] Установить и запустить сборку только на KIP2.
- [x] Проверить production Firebird repository серией реальных подключений.

## Итерация 2026-09-29: свойства и массовая термокомпенсация MIC-185

- [x] Открывать свойства измерительного канала двойным щелчком по таблице.
- [x] Распространять выбранный термоканал на все группы общего выделения.
- [x] Проверить forced Windows-сборкой.
- [ ] Установить на KIP только после отдельного подтверждения пользователя.

## Итерация 2026-09-28: релиз 0.1.100

- [x] Добавить сохраняемый режим равных диапазонов X/Y Лиссажу по максимуму.
- [x] Немедленно применять масштаб/смещение выбранной второй Y-оси осциллографа.
- [x] Зафиксировать одинаковый LTR-порядок кнопок toolbar на всех страницах.
- [x] Не считать главный диаметр, когда его отображение полностью выключено.
- [x] Выполнить forced Windows/Linux сборки и аудит runtime/lifecycle.
- [x] Установить 0.1.100 на MIC-200 и все пять узлов.

## Итерация 2026-09-28: релиз 0.1.99 — АФЧХ и Лиссажу

- [x] Завершить многоосевой и многолинейный АФЧХ.
- [x] Исправить use-after-free при RBtn в Лиссажу.
- [x] Расширять X и Y при каждом обратном зуме без preset-ограничения X.
- [x] Добавить отдельный сохраняемый цвет главного диаметра.
- [x] Убрать поиск линий/тегов и первые выделения series из горячего цикла.
- [x] Выполнить forced Windows/Linux сборки 0.1.99.
- [x] Собрать DEB и установить на MIC-200 и все пять узлов.

## Итерация 2026-09-28: ассоциация .mera с WinPOS на MIC-200

- [x] Сопоставить рабочий Wine@Etersoft desktop-handler и встроенный linmng.
- [x] Убрать жёсткую зависимость от `.wine` и регистра пути WinPOS.
- [x] Перейти на `wine start /ProgIDOpen WinPos`.
- [x] Собрать Windows GUI/CLI и Linux-комплект.
- [x] Собрать DEB 0.1.98 и установить только на MIC-200.
- [x] Применить ассоциацию встроенной командой linmng.
- [x] Проверить запуск реального `.mera` в `WINPOS.EXE`.

## Итерация 2026-09-28: убрать сиреневые ободки иконок

- [x] Исключить color-key маску у новых встроенных пиктограмм.
- [x] Сохранить белый непрозрачный фон и старую иконку 49.
- [x] Перезаписать изображения в `ilCommandButtons` с `nil` mask.
- [x] Добавить служебный инструмент повторного встраивания иконок.
- [x] Собрать Windows/Linux 0.1.98 и установить на MIC-200.

## Итерация 2026-09-28: падение редактора Лиссажу по правой кнопке

- [x] Найти сбой потоковой загрузки TStringGrid.Cells.
- [x] Убрать некорректный Cells из LFM и задать заголовки после Create.
- [x] Выполнить forced Windows-сборку RecorderLnx 0.1.98.
- [ ] Визуально открыть редактор Лиссажу в запущенной программе.

## Итерация 2026-09-28: главный диаметр Лиссажу по оболочке

- [x] Подключить к Лиссажу общий GrahamScanWithDiameter из u2DMath.
- [x] Сохранить быстрый PCA-вариант в u2DMath как отдельный алгоритм.
- [x] Проверить геометрию существующими GeometryTests.
- [x] Выполнить forced Windows-сборку RecorderLnx 0.1.97.

## Итерация 2026-09-28: интерфейс и геометрия Лиссажу

- [x] Показывать доступные сигналы таблицей: короткое имя и частота опроса.
- [x] Исправить ёмкость буфера пар при разных частотах X/Y.
- [x] По двойному щелчку подбирать X/Y по данным Лиссажу.
- [x] Добавить линию, точки, главный диаметр, центр и значение диаметра.
- [x] Сохранять новые признаки для каждой линии в проекте.
- [x] Выполнить forced Windows-сборку RecorderLnx 0.1.96.
- [ ] Визуально проверить живые сигналы и компоновку диалога.

## Итерация 2026-09-28: встроенные иконки ilCommandButtons

- [x] Вернуть обычной осциллограмме прежнюю иконку индекса 49.
- [x] Физически добавить изображения 61..66 в `ilCommandButtons` формы.
- [x] Убрать runtime-подмену дизайнерских иконок.
- [x] Назначить SQL-тренду отдельную иконку в detached-панели.
- [x] Собрать Windows/Linux 0.1.95 и установить на MIC-200.

## Итерация 2026-09-28: редактор АФЧХ по образцу рабочей точки

- [x] Заменить плоский диалог деревом «оси → линии».
- [x] Добавить групповое добавление каналов с автоматическим X.
- [x] Добавить независимые параметры осей и линий.
- [x] Добавить многолинейный runtime с предвыделенным буфером на линию.
- [x] Сохранять новый формат с миграцией старого АФЧХ.
- [x] Выполнить forced Windows-сборку.

## Итерация 2026-09-28: многолинейная фигура Лиссажу на OglChart

- [x] Перевести график Лиссажу с Canvas на общий OglChart.
- [x] Добавить список линий, каждая из пары сигналов X/Y.
- [x] Добавить справа поиск доступных сигналов и drag-and-drop в X/Y.
- [x] Сохранить многолинейную конфигурацию с миграцией старой одной линии.
- [x] Выполнить forced Windows-сборку RecorderLnx.

## Итерация 2026-09-28: единицы Y-осей осциллографа

- [x] Показывать единицу каждого сигнала у назначенной ему Y-оси.
- [x] Переключать активную ось и её единицу вместе с выбранной линией.
- [x] Автоматически выбирать совместимую инженерную единицу по видимому диапазону (`0,1 V -> 100 mV`).
- [x] Не менять физические данные, viewport, курсоры и zoom.
- [x] Убрать поиск/строковое сопоставление единиц из каждого кадра.
- [x] Согласовать layout, отрисовку и hit-test нескольких Y-осей.
- [x] Собрать Windows/Linux 0.1.94 и установить на MIC-200.

## Итерация 2026-09-28: уникальные иконки компонентов и Re/Im спектра

- [x] Развести IconId графических компонентов.
- [x] Нарисовать семантические 42x42 пиктограммы в общем ImageList.
- [x] Проверить включение Re/Im и две линии Re/Im в графике.
- [x] Выполнить forced Windows-сборку RecorderLnx.

## Итерация 2026-09-28: уникальные иконки компонентов и Re/Im спектра

- [x] Развести IconId осциллограммы, плагинной осциллограммы, тренда, SQL-тренда, спектра, АФЧХ и Лиссажу.
- [x] Нарисовать семантические 42x42 пиктограммы в общем ImageList.
- [x] Проверить включение Re/Im через поле «Результат» и две линии Re/Im в графике.
- [x] Выполнить forced Windows-сборку RecorderLnx.

## Итерация 2026-09-28: активная линия выбирает свою ось

- [x] Определять Y-ось по выбранной линии осциллограммы.
- [x] Показывать масштаб и смещение активной оси.
- [x] Применять ввод и spin только к активной оси.
- [x] Сохранить приоритет отрисовки выбранной линии.
- [x] Собрать Windows/Linux 0.1.93 и установить на MIC-200.

## Итерация 2026-09-28: hit-test компонентов мнемосхемы

- [x] Сделать всю видимую площадь кнопки доступной для выбора и открытия свойств.
- [x] Проверить составные компоненты с вложенными LCL controls.
- [x] Маршрутизировать edit mouse handlers на всё дерево компонента.
- [x] Восстанавливать штатные runtime handlers при выходе из редактора.
- [x] Собрать Windows/Linux 0.1.92 и установить на MIC-200.

## Итерация 2026-09-28: активная линия поверх остальных

- [x] Связать выбор активного сигнала осциллограммы с выбранным OGL-трендом.
- [x] Рисовать выбранный тренд последним общим проходом без перестановки осей и каналов.
- [x] В спектре поднимать выбранную линию, а в Re/Im-режиме — обе линии выбранного канала.
- [x] Выполнить forced Windows- и Linux-сборки версии 0.1.91.
- [x] Собрать DEB и установить 0.1.91 на MIC-200.

## Итерация 2026-09-28: компонент «Фигура Лиссажу»

- [x] Добавить модель, фабрику и пункт группы графиков.
- [x] Добавить runtime XY-отрисовку общего временного интервала X/Y.
- [x] Синхронизировать слегка сдвинутые timestamps интерполяцией без поиска тегов в Paint.
- [x] Добавить след последних четырёх центров фигуры.
- [x] Добавить отдельный LFM-диалог с поиском тегов по подстроке.
- [x] Сохранять и загружать настройки в GUI-конфигурации.
- [x] Проверить тестом сдвинутые timestamps и forced Windows-сборкой.
- [x] Выполнить Linux-сборку 0.1.90 и проверить зависимости.
- [x] Собрать DEB 0.1.90 и установить на MIC-200.

## Итерация 2026-09-28: фильтры и массивы OPC UA

- [x] Группировать реальные `Tag_[n]` и `Tags_[n]` под их массивными родителями.
- [x] Отключать визуальный fallback значений при наличии реальных индексных узлов.
- [x] Добавить отдельный фильтр дерева используемых OPC UA каналов.
- [x] Сохранять родителей совпавших узлов при фильтрации.
- [x] Декодировать элементы OPC UA Variant-массива при Browse.
- [x] Показывать значения массива дочерними визуальными узлами.
- [x] Не смешивать элементы массива с реальными узлами сервера и NodeId.
- [x] Выполнить forced Windows-сборку RecorderLnx.

## Итерация 2026-09-28: алгоритмы Cyclogram

- [x] Добавить тахометр по порогам и по максимуму спектра.
- [x] Добавить расчёт относительной фазы по двум каналам.
- [x] Добавить импульсный счётчик с Gate/Reset/Shift.
- [x] Добавить арифметику двух каналов: +, -, *, /.
- [x] Зарегистрировать типы в общем менеджере и редакторе алгоритмов.
- [x] Сохранять конфигурации алгоритмов в проекте и восстанавливать их при загрузке.
- [x] Выполнить Linux-сборку и установить итоговую 0.1.90 на MIC-200.

## Итерация 2026-09-28: единицы градуировки и runtime coordinator

- [x] Показывать целевую и выбранную единицы эталона в мастере градуировки.
- [x] Переводить эталон в UnitOut через общий менеджер единиц до расчёта ГХ.
- [x] Останавливать только Preview, запущенный самим мастером, после завершения сессии.
- [x] Отделить algorithm prepare от изменения аппаратных источников.
- [x] Восстанавливать acquisition после ошибки runtime-реконфигурации.
- [x] Гарантировать парный выход плагинов из режима конфигурации.
- [x] Выполнить Windows/Linux сборки и установить 0.1.88 на MIC-200.
- [ ] Сделать диалог общих настроек транзакционным: draft + commit/rollback.

## Итерация 2026-09-28: аудит выхода из конфигурирования

- [x] Проверить повторные аппаратные, алгоритмические и UI-операции.
- [x] Убрать повторную подготовку алгоритмов при изменении источника.
- [x] Заменить полный render страницы на минимальное обновление данных.
- [x] Выполнить forced Windows/Linux сборки и установить 0.1.87 на MIC-200.

## Итерация 2026-09-28: падение цифрового индикатора при переключении runtime

- [x] По стеку локализовать уничтожение контрола в `SetEnabled -> Render`.
- [x] Исключить полный rebuild страницы при простой смене edit/runtime.
- [x] Отложить rebuild после размещения до завершения `MouseDown`.
- [x] Исключить повторное освобождение рамки выделения.
- [x] Собрать RecorderLnx под Windows.
- [x] Собрать RecorderLnx под Linux.
- [x] Установить Linux-сборку 0.1.86 на MIC-200 и проверить запуск.

## Общая галка канальной ГХ и отдельные ступени pipeline (25.09.2026)

- [x] Убрать общую галку цепочки из внутреннего редактора pipeline.
- [x] Добавить включение/выключение каждой ступени отдельно.
- [x] Учитывать общий внешний флаг и флаги ступеней в расчёте и выборе единиц.
- [x] Сохранить флаги ступеней с обратной совместимостью старых проектов.
- [x] Собрать Windows/Linux 0.1.82 и установить на MIC-200.

## Загрузка аппаратной ГХ независимо от применения (25.09.2026)

- [x] Убрать зависимость обнаружения ГХ MC-201 от галки применения.
- [x] Сохранять найденную ГХ в реестре и привязывать её к тегу при снятой галке.
- [x] Выполнить forced Windows- и Linux-сборки 0.1.81.
- [x] Установить 0.1.81 на MIC-200.

## Независимость ГХ и выбора единиц (25.09.2026)

- [x] Сделать флаги аппаратной/канальной ГХ единственным управлением расчётом.
- [x] Ограничить ручной список единиц категорией UnitOut последней включённой ГХ.
- [x] Добавить итоговый пересчёт UnitOut в выбранную совместимую единицу.
- [x] Оставить `Auto` только выбором единицы отображения.
- [x] Показывать «Экстраполяцию» только для табличной ГХ.
- [x] Собрать Windows/Linux 0.1.80 и установить на MIC-200.

## Частота опроса MC-032 / MC-201 (25.09.2026)

- [x] Не затирать частоту слота общей частотой MC-032 после программирования.
- [x] Считать общую ёмкость runtime по максимальной фактической частоте тегов без порога 57600 Гц.
- [x] Сохранять послотовую частоту при повторном построении дерева источников.
- [x] Выполнить forced Windows-сборку RecorderLnx.
- [x] Выполнить полную Linux-сборку и проверить зависимости ELF.
- [ ] Проверить на стенде смену 57600 -> 14400 Гц и два слота с разными частотами.

## Предустановленный масштаб спектра и zoom на осях (25.09.2026)

- [x] Восстанавливать по команде «По виду» диапазоны из настроек спектрального компонента.
- [x] Разрешить zoom и обратный zoom drag-жестом над осями без Ctrl.
- [x] Сохранить требование Ctrl для рамочного zoom внутри поля графика.
- [x] Применить общее поведение к спектру, осциллограмме и плагинному осциллографу.
- [x] Выполнить forced Windows- и Linux-сборки, собрать DEB 0.1.77.
- [x] Установить RecorderLnx 0.1.77 на MIC-200.

## Компоновка MIC-200 и формат осциллограммы (25.09.2026)

- [x] Сделать splitter pipeline ГХ видимым и растягивать подпись чувствительности.
- [x] Разнести параметры и расширить условия страницы «Рекордер».
- [x] Добавить 4 значащие цифры и шаг округления 0,01% максимума шкалы.
- [x] Сохранять пользовательский формат значения осциллограммы.
- [x] Перераскладывать GTK-labels после показа и resize страницы «Рекордер».
- [x] Закрепить checkbox pipeline снизу и растягивать подпись со splitter.
- [x] Использовать единый встроенный properties-frame для обычных ГХ БДГХ.
- [x] Показать частотное разрешение Δf рядом со временем порции спектра.
- [x] Выполнить forced Windows и полную Linux-сборки 0.1.76.
- [x] Установить 0.1.76 на MIC-200.

## Диалоги единиц и pipeline ГХ на MIC-200 (25.09.2026)

- [x] Расширить поле единиц тега для `m/s2` и длинных обозначений.
- [x] Отличить выбор одной ГХ от уже собранной цепочки.
- [x] Добавить splitter между pipeline и нижними действиями.
- [x] Вернуть вывод сквозной чувствительности, включая старые двухточечные масштабы.
- [x] Выполнить forced Windows-сборку RecorderLnx.
- [x] Выполнить общую Linux-сборку.
- [x] Выполнить адресный deploy на MIC-200.

## Связанный объект ГХ и round-trip БДГХ (24.09.2026)

- [x] Сохранять `SdbKey` и исходный файл на загруженном объекте ГХ.
- [x] Централизовать запись изменённой связанной ГХ в ту же запись БДГХ.
- [x] Провести через этот путь pipeline, список и аппаратную ГХ.
- [x] Показывать scale/linear как формульные ГХ, а не как пустую таблицу.
- [x] Выполнить forced Windows-сборку RecorderLnx.
- [ ] Проверить round-trip на выбранной тестовой записи БДГХ.

## Связанный объект ГХ и round-trip БДГХ (24.09.2026)

- [x] Сохранять `SdbKey` и исходный файл на загруженном объекте ГХ.
- [x] Централизовать запись изменённой связанной ГХ в ту же запись БДГХ.
- [x] Провести через этот путь pipeline, список и аппаратную ГХ.
- [x] Показывать scale/linear как формульные ГХ, а не как пустую таблицу.
- [x] Выполнить forced Windows-сборку RecorderLnx.
- [ ] Проверить round-trip на выбранной тестовой записи БДГХ.

## Накопление спектра, максимумы и параллельные каналы (24.09.2026)

- [x] Не терять входные блоки до накопления полного FFT.
- [x] Убрать runtime-выделения памяти из очереди спектральных входов.
- [x] Не рисовать отключённые максимумы и частоты максимумов полос.
- [x] Добавить сохраняемую галку параллельного расчёта каналов.
- [x] Создавать постоянный worker-пул с безопасным reset/reconfigure.
- [x] Исправить DPI-компоновку секции алгоритмов и Recorder CFG.
- [x] Проверить профильным тестом и forced Windows-сборкой.

## Разделение базовой и плагинной осциллограмм (24.09.2026)

- [x] Найти утечку расширенного UI в базовую осциллограмму.
- [x] Ограничить расширенные контролы фабриками плагинов.
- [x] Вернуть базовой поверхности прежние отступы подписей.
- [x] Выполнить forced Windows-сборки RecorderLnx и SampleInfoPlugin.
- [ ] Включить исправление в общую Linux-сборку и deploy на MIC-200.

## Round-trip импортированной ГХ из pipeline (24.09.2026)

- [x] Найти путь редактирования, обходящий обновление БДГХ.
- [x] Редактировать через clone и обновлять запись по `SdbKey` до commit.
- [x] Сохранять явный тип `scale` в JSON sidecar и связь с БДГХ.
- [x] Выполнить forced Windows-сборку RecorderLnx.
- [ ] Включить исправление в общую Linux-сборку и deploy на MIC-200.

## Enter в выборе единиц и mass deploy (24.09.2026)

- [x] Не закрывать диалог ГХ по Enter в комбобоксах единиц.
- [x] Выполнить Windows-сборку.
- [ ] Выполнить forced Linux-сборку и собрать DEB.
- [ ] Установить на все ПК и проверить каждый узел.

## Базовая единица и AutoUnit (24.09.2026)

- [x] Сохранять ручную единицу как базовую при выключённых ГХ.
- [x] По `Auto` показывать выход последней включённой ГХ.
- [x] При снятии `Auto` возвращать `SourceUnitName`.
- [x] Учитывать `V -> mV = 1000` до применения сквозной чувствительности.
- [x] Выполнить forced Windows-сборку RecorderLnx.
- [ ] Установить на MIC-200 по запросу.

## Нумерация порядка ГХ pipeline (24.09.2026)

- [x] Добавить номер шага применения каждой ГХ.
- [x] Обновлять номера после перестановки ступеней.
- [x] Пояснить направление вычисления «сверху вниз».
- [x] Выполнить forced Windows-сборку RecorderLnx.
- [ ] Установить на MIC-200 по запросу.

## AutoUnit и конечная ГХ pipeline (24.09.2026)

- [x] Учитывать новое состояние галки «Авто» до сохранения тега.
- [x] Показывать единицу выхода последней доступной ГХ общей цепочки.
- [ ] Выполнить общую forced Windows/Linux сборку.

## Единицы перед свёрткой ГХ и прокрутка таблиц (24.09.2026)

- [x] Хранить исходную единицу отдельно от автоматической выходной.
- [x] Включать любые совместимые переходы UnitManager в итоговый `ResultScale`.
- [x] Оставить пересчёт под флагом `CalibrationScaleBuilt`, не в runtime-цикле.
- [x] Колесом прокручивать таблицы каналов без смены текущей строки/Shift-anchor.
- [x] Выполнить forced Windows/Linux сборки.
- [ ] Установить на MIC-200 по запросу.

## Чувствительность и масштаб ГХ (24.09.2026)

- [x] Показывать чувствительность первой строкой как `UnitIn/UnitOut`.
- [x] Показывать вычислительный масштаб второй строкой как `UnitOut/UnitIn`.
- [x] Сохранять в модели масштаб и считать `input / sensitivity`.
- [x] Исправить направление сквозной чувствительности pipeline.
- [x] Выполнить forced Windows/Linux сборки.
- [ ] Установить на MIC-200 по запросу.

## Сквозная чувствительность pipeline ГХ (24.09.2026)

- [x] Рассчитать итоговый коэффициент линейной цепочки.
- [x] Учесть переход между совместимыми единицами соседних ступеней.
- [x] Показать итоговую размерность `UnitOut/UnitIn` и нелинейное состояние.
- [x] Обновлять результат после изменения состава, порядка и свойств цепочки.
- [x] Выполнить forced Windows/Linux сборки.
- [ ] Установить на MIC-200 по запросу.

## Сохранение типа ГХ в SDB (23.09.2026)

- [x] Разделить масштаб, прямую, таблицу и полином в модели и сериализации.
- [x] Сохранять исходный тип и параметры в JSON при экспорте в БД ГХ.
- [x] Пересчитывать коэффициенты при смене входных и выходных единиц.
- [x] Выполнить forced Windows/Linux и установить 0.1.68 на MIC-200.
- [ ] Проверить круговой экспорт/импорт масштаба на MIC-200.

## Редактирование ступени pipeline ГХ (23.09.2026)

- [x] По двойному щелчку определять выбранную ГХ pipeline.
- [x] Открывать подходящий редактор ГХ и обновлять таблицу после подтверждения.
- [x] Выполнить forced Windows/Linux и установить 0.1.67 на MIC-200.

## Нижние кнопки настройки цифрового индикатора (23.09.2026)

- [x] Найти причину ухода кнопок за клиентскую область.
- [x] Назначать нижние anchors после окончательного размера формы.
- [x] Выполнить forced Windows/Linux и установить 0.1.66 на MIC-200.
- [ ] Визуально подтвердить расположение кнопок на MIC-200.

## Мульти-ГХ и единицы чувствительности (23.09.2026)

- [x] Не заменять предыдущую ГХ при добавлении следующей.
- [x] Вернуть управление порядком и включением цепочки ГХ.
- [x] Добавить поиск стандартных единиц по подстроке и определение категории.
- [x] Показывать размерность прямого и обратного множителей.
- [x] Выполнить forced Linux-сборку, собрать DEB 0.1.65 и установить на MIC-200.
- [ ] Визуально проверить диалоги цепочки и свойств ГХ на MIC-200.

## Единица возле значения виброоценки (23.09.2026)

- [x] Выводить единицу в одной строке со значением.
- [x] Переносить единицу под значение при нехватке ширины.
- [x] Выполнить forced Windows/Linux, собрать DEB 0.1.63 и установить на MIC-200.
- [ ] Визуально проверить узкий и широкий размеры компонента на MIC-200.

## Спектр, универсальная ГХ и выбор каналов (23.09.2026)

- [x] Сохранять ручной масштаб спектра при обновлении и обратном drag.
- [x] Делать full scale по фактическим данным с запасом 20%.
- [x] Унифицировать AutoUnit и сборку линейной цепочки ГХ в реестре тегов.
- [x] Хранить в теге валидность и результирующий коэффициент собранной ГХ.
- [x] Исправить stale TagId/MemTag в настройках спектрального графика.
- [x] Ограничить доступные теги входами зарегистрированных спектров.
- [x] Исправить DPI-поля шкал спектра и splitter списка сигналов осциллографа.
- [x] Добавить поиск по подстроке в picker виброоценки и глобальный skill.
- [x] Проверить forced Windows/Linux и спектральным тестом.
- [ ] Визуально проверить сценарии на MIC-200.
- [ ] Продолжить очистку оставшихся 151 warnings и 930 hints отдельными батчами.

## Частота главной гармоники в виброоценке (23.09.2026)

- [x] Показывать `F` одновременно рядом с выбранной оценкой A/V/S.
- [x] Переносить частотный блок целиком на следующую строку при нехватке ширины.
- [x] Использовать готовый спектральный кадр без повторного FFT.
- [x] Добавить Hz/kHz и ограничить вывод четырьмя значащими цифрами.
- [x] Проверить forced Windows/Linux и установить 0.1.64 на MIC-200.
- [ ] Визуально проверить режим на живом спектре Windows/Linux.

## Parent lifecycle общего OGLChart (23.09.2026)

- [x] Защитить Paint/Resize/MakeCurrent/SwapBuffers от отсутствующего parent.
- [x] Перенести chart поверхности за назначение внешнего Parent.
- [x] Выполнить forced Windows- и Linux-сборки RecorderLnx 0.1.60.
- [x] Собрать DEB и установить 0.1.60 на MIC-200.
- [ ] Повторить на MIC-200 открытие/закрытие спектров.

## Дерево и чтение OPC UA (23.09.2026)

- [x] Не добавлять все найденные Variable в рабочие каналы автоматически.
- [x] Сохранить путь Browse и TypeDefinition каждого узла.
- [x] Читать AccessLevel/UserAccessLevel и разделять чтение/запись.
- [x] Показать служебные узлы, свойства и каналы отдельными ветками дерева.
- [x] Добавить включённую по умолчанию упрощённую структуру по устройствам.
- [x] Разделить каналы на чтение и чтение/запись, вложить их подсвойства.
- [x] Оставить свойства оборудования видимыми, но запретить создание тегов.
- [x] Защитить рекурсивный Browse от циклов по NodeId.
- [x] Читать DataType переменных и показывать тип/цветную иконку.
- [x] Перенести OPC-редактор в LFM и добавить ImageList.
- [x] Объединить выбранные каналы и прочитанные значения в одной таблице.
- [x] Добавить отдельные сплиттеры дерева и нижней таблицы.
- [x] Добавлять рабочий узел двойным щелчком.
- [x] Добавить диагностическую таблицу фактически прочитанных значений.
- [x] Проверить forced-сборкой RecorderLnx на Windows и Linux.
- [x] Исключить `Stream write error` при best-effort закрытии сессии.
- [x] Собрать DEB 0.1.62 и установить на MIC-200 с проверкой запуска.
- [ ] Повторить live Browse на ПЛК: сервер сейчас закрывает соединение на HEL/ACK.

## Сообщение о недоступном SQL-сервере (23.09.2026)

- [x] Передавать отрицательный TCP-preflight в UI SQL-тренда.
- [x] Не маскировать ошибки конфигурации, авторизации и SQL-запросов.
- [x] Автоматически восстанавливать тренд после возврата связи.
- [x] Проверить forced-сборкой RecorderLnx.
- [ ] Проверить закрытый и повторно открытый SQL-порт на рабочем стенде.

## DblClick zoom SQL-тренда (22.09.2026)

- [x] Найти отдельный сброс ручного режима в `ResetZoomClick`.
- [x] Сохранять viewport после кнопки «Весь график» и двойного щелчка.
- [x] Закрепить правило для всех пользовательских изменений X-диапазона.
- [x] Проверить forced-сборкой RecorderLnx.
- [ ] Проверить сохранение масштаба после двух live reload на рабочей БД.

## Аппаратная ГХ MC-201 (22.09.2026)

- [x] Добавить график, путь исходного файла и открытие каталога ГХ.
- [x] Сохранять источник CSV в модели ГХ и проектном JSON.
- [x] Исправить чтение штатных двухточечных CSV MC-201.
- [x] Убрать ложное предупреждение после успешной ЦАП-калибровки.
- [x] Проверить forced Windows-сборкой в отдельный executable.
- [x] Собрать Linux 0.1.52, установить и запустить на MIC-200.
- [ ] Визуально подтвердить назначение ГХ в диалоге канала.

## Отдельный выбор событий уставок SQL (22.09.2026)

- [x] Добавить кнопку и колонку «Событие уставки» для SQL-тегов.
- [x] Хранить выбор отдельно от записи значений канала.
- [x] Сохранить совместимость со старыми `sql-db.ini`.
- [x] Использовать отдельный выбор при записи событий в БД.
- [x] Проверить forced-сборкой RecorderLnx.
- [ ] Визуально проверить компоновку и массовое переключение выделенных строк.

## Привязка параметров SVG к тегам Recorder (22.09.2026)

- [x] Находить плейсхолдеры `{{Параметр}}` во всех SVG компонента картинки.
- [x] Добавить панель сопоставления SVG-параметра, тега Recorder и поля тега.
- [x] Передавать текущее значение, уставки и цвета уставок в SVG.
- [x] Сохранять связи в GUI-проекте и копировать вместе с компонентом.
- [x] Обновлять SVG только при изменении фактического набора параметров.
- [x] Проверить полной forced Windows-сборкой.
- [ ] Визуально проверить пользовательский SVG с динамическим текстом и цветом.

## Lua-редактор, отложенная запись и нижняя ось осциллограммы (22.09.2026)

- [x] Добавить поиск тегов по подстроке без учёта регистра.
- [x] Добавить сплиттеры правой панели и редактора.
- [x] Добавить Lua `SetTagValue(tag, value, delaySeconds)` с прерываемым worker.
- [x] Добавить функцию в дерево шаблонов и справку Lua.
- [x] Зарезервировать место под подписи X над легендой осциллограммы.
- [x] Проверить forced Windows-сборками приложения и Lua-плагина.
- [ ] После закрытия запущенного RecorderLnx перелинковать штатные EXE/DLL.
- [ ] Визуально проверить новую компоновку и нижние подписи на Windows/Linux.

## Мировые координаты курсоров осциллограммы (22.09.2026)

- [x] Найти преобразование положения курсора при zoom.
- [x] Хранить X-курсоры в координатах оси, а не в долях viewport.
- [x] Перевести отрисовку, hit-test и легенду на world-to-pixel.
- [x] Проверить полной forced Windows-сборкой.
- [ ] Визуально проверить zoom, pan и курсор вне видимого диапазона.

## Привязка X-курсора к экстремумам (22.09.2026)

- [x] Добавить справа таблицу сигналов с выбором активной линии.
- [x] При Shift привязывать X-курсор к ближайшему локальному максимуму.
- [x] При Ctrl привязывать X-курсор к ближайшему локальному минимуму.
- [x] Предварительно индексировать экстремумы при обновлении кадра.
- [x] Собрать RecorderLnx и SampleInfoPlugin в отдельных проверочных целях.
- [ ] После закрытия работающего RecorderLnx перелинковать штатные EXE и DLL.
- [ ] Проверить мышью выбор линии и привязку на живых сигналах Windows/Linux.

## Сглаживание линий Lazarus OpenGL chart (22.09.2026)

- [x] Подтвердить отсутствие округления исходных точек осциллограммы.
- [x] Запрашивать 4x multisampling до создания OpenGL-контекста.
- [x] Включить сглаживание линий как fallback для контекстов без MSAA.
- [x] Проверить полной forced Windows-сборкой в отдельный EXE.
- [ ] Визуально сравнить пологие линии до/после на рабочем GPU и на Linux.

## SVG-картинки и слои мнемосхемы (22.09.2026)

- [x] Добавить загрузку и масштабируемую отрисовку SVG в компоненте «Картинка».
- [x] Перезагружать изображение после замены файла, включая тот же путь.
- [x] Масштабировать по видимым границам SVG без пустых полей viewport.
- [x] Показывать SVG-превью в диалоге настройки картинки.
- [x] Помещать новую картинку на самый нижний слой.
- [x] Добавить четыре команды слоёв в тулбар и горячие клавиши Ctrl+B/F.
- [x] Сохранить групповой порядок, Undo и сериализацию Z-порядка.
- [x] Проверить forced Windows-сборкой RecorderLnx.
- [ ] Визуально проверить SVG и перекрытие компонентов в Windows/Linux GUI.

## Формат частот виброполосы (22.09.2026)

- [x] Переводить диапазоны выше 10 000 Гц в кГц.
- [x] Показывать в кГц один знак после запятой.
- [x] Проверить forced-сборкой RecorderLnx.

## Сохранение zoom SQL-тренда при live reload (22.09.2026)

- [x] Разделить полный диапазон данных и пользовательский X-viewport.
- [x] Не сбрасывать zoom и X-pan при инкрементальной загрузке SQL.
- [x] Возвращать auto-follow через «Весь график» и двойной щелчок.
- [x] Проверить полной forced-сборкой в отдельный EXE.
- [ ] Визуально проверить несколько live reload на рабочей SQL БД.

## Границы частот на виброоценке (22.09.2026)

- [x] Показывать рядом с именем выбранной полосы её нижнюю и верхнюю границы.
- [x] Для всей полосы показывать фактический диапазон спектрального кадра.
- [x] Использовать общее форматирование значащих цифр из SharedUtils.
- [x] Не дублировать единицу рядом со значением: она показана на кнопке выбора.
- [ ] Повторить штатную линковку после закрытия запущенного RecorderLnx.

## События уставок в SQL (22.09.2026)

- [x] Записывать срабатывание/снятие уставки только для выбранных SQL-каналов.
- [x] Формировать отдельное событие выхода/возврата в допустимый диапазон.
- [x] Сохранять пользовательские сообщения уставок и обрыва датчика.
- [x] Добавить фильтр записей и аварий в SQL-тренд и сохранить его в проекте.
- [x] Добавить признаки и сообщения уставок в обычный импорт/экспорт каналов.
- [x] Проверить forced Windows-сборку.
- [x] Собрать Linux ELF и DEB 0.1.48; установить на 4 доступных узла.
- [ ] Повторить установку 0.1.48 на KIP `192.168.9.45`, когда узел появится в сети.
- [ ] Проверить события на рабочей Firebird БД и визуально проверить ПКМ-фильтр.

## Ручные единицы тегов Mera file (22.09.2026)

- [x] Не перезаписывать сохранённую единицу тега метаданными Mera-файла при `AutoUnit=False`.
- [x] Проверить повторную конфигурацию для ручного и автоматического режимов.
- [x] Собрать DataSources test и основной RecorderLnx.

## Общие математические множители (22.09.2026)

- [x] Разместить общие математические константы в существующем `uCommonTypes`.
- [x] Перевести виброинтегрирование на общий `1/(2*pi)` и повторное использование reciprocal.
- [x] Убрать локальные `2*pi` и `sqrt(2)` из спектрального движка.
- [x] Закрепить принцип предвычисления неизменных и конфигурационных коэффициентов.
- [x] Выполнить forced-сборку и запуск спектрального теста.
- [ ] Повторить финальную линковку RecorderLnx после закрытия работающего EXE.

## ПКМ на всей поверхности виброоценки (22.09.2026)

- [x] Передать правый MouseUp от подписи и четырёх внутренних кнопок корневому компоненту.
- [x] Не менять обработку левой кнопки и переключение полосы/величины/единиц.
- [ ] После закрытия запущенного RecorderLnx повторить штатную линковку и проверить GUI.

## Преднастроенные шрифты виброоценки (22.09.2026)

- [x] Подключить компонент к существующему менеджеру именованных шрифтов.
- [x] Добавить редактируемый выбор имени пресета и загрузку его параметров.
- [x] Сохранить локальный шрифт по умолчанию Tahoma 10 normal.
- [ ] После закрытия запущенного RecorderLnx повторить штатную линковку.

## Шрифты диалога настроек на MIC200 (21.09.2026)

- [x] Определить разрешение и системную среду MIC200.
- [x] Убрать фиксированные X между автоматически измеряемыми подписями и полями.
- [x] Собрать Windows и Linux RecorderLnx 0.1.47.
- [x] Установить и запустить 0.1.47 на MIC200.
## Linux picker и виброоценка (21.09.2026)

- [x] Исключить скалярные теги из выбора источника виброоценки.
- [x] Добавить поиск по подстроке имени, адреса и описания.
- [x] Заменить GTK ComboBox отдельным прокручиваемым диалогом.
- [x] Показывать выбранную полосу рядом с именем компонента.
- [x] Учитывать выходную единицу назначенной вибрационной ГХ.
- [x] Восстанавливать `IsVector` у блочных каналов Mera-файлов.
- [ ] Проверить обновлённый интерфейс и оценку на Linux.

## RDP CurrentScreen через LinuxSetupManager (21.09.2026)

- [x] Сделать helper идемпотентным и восстанавливать исходные профили xrdp.
- [x] Передавать новый VNC-пароль через stdin и не публиковать его в аргументах.
- [x] Добавить status/diagnostics для пакетов, служб и портов 3389/5900.
- [x] Включить helper и актуальные Linux GUI/CLI в штатный DEB.
- [x] Проверить диагностику на KIP3 без изменения RDP-пароля.
- [x] После завершения параллельных правок пересобрать основной RecorderLnx ELF и повторить BAT без аргументов.
## Виброоценка и настройки спектра (21.09.2026)

- [x] Сохранять SampleRateHz привязки из исходного тега.
- [x] Считать спектр и виброоценку независимо от публикации результатов в теги.
- [x] Сделать Rect окном по умолчанию.
- [x] Исправить наложение элементов спектрального диалога.
- [x] Добавить на показометр переключение A/V/S и совместимых единиц.
- [x] Проверить forced Windows-сборку.
- [ ] Проверить показометр на живом виброканале.

## Энергия спектральных полос и правый сплиттер (21.09.2026)

- [x] Разделить оконный спектр линий и прямоугольный энергетический спектр.
- [x] Перевести полосовой RMS и виброинтегралы на `RectRms`.
- [x] Выполнять второй FFT только для каналов, которым нужны оценки энергии.
- [x] Сохранять и восстанавливать ширину правой управляющей панели.
- [x] Проверить forced Windows-сборку.
- [ ] Сверить полную энергию и интегралы на эталонном вибросигнале.

## Ярлык LinuxSetupManager в установщике (21.09.2026)

- [x] Подтвердить включение GUI/CLI утилиты в DEB RecorderLnx.
- [x] Гарантировать создание пользовательского ярлыка и пункта системного меню.
- [x] Пересобрать Linux-цели и DEB 0.1.46, проверить фактическое содержимое пакета.
- [ ] При следующем развёртывании визуально проверить ярлык на новом профиле KIP.

## Плагины и Lua-расчёты (18.09.2026)

- [x] Ускорить отрисовку таблицы тегов в настройках за счёт кэша иконок.
- [x] Показать плагин осциллограммы как «Осциллограмма» без изменения имени DLL.
- [x] Поддержать `{Выход} = {Вход}.Value` и предлагать создать отсутствующие виртуальные теги при выходе из редактора.
- [x] Открывать редактор двойным щелчком по строке LuaCalcPlugin.
- [x] Установить Lua 5.4 x64 в локальную Windows-сборку и проверить повторный расчёт в отдельном smoke-запуске.
- [ ] После закрытия RecorderLnx пересобрать штатные DLL/EXE и проверить GUI: задержку перетаскивания и LuaTest при изменении E1/E2.
- [ ] Позже создать инсталляторы Lua-плагина для Windows и Linux, включая библиотеку Lua и проверку архитектуры.

## Плагин расчётных Lua-скриптов (18.09.2026)

- [x] Очистить группу проектов от вспомогательных проб и инструментов, оставить RecorderLnx, осциллограмму и новый Lua-плагин.
- [x] Добавить редактор подпрограмм и список тегов с вставкой `{имя}.Value`.
- [x] Добавить ABI чтения тегов, записи виртуальных тегов и пути проекта; собрать RecorderLnx и LuaCalcPlugin.
- [ ] Проверить выполнение на Windows с Lua 5.3/5.4 x64 и на Linux с системной Lua.

## Легенда и состояние кнопок осциллограммы (18.09.2026)

- [x] Показывать актуальное значение каждой линии в легенде; для X1/X2 — показания и разность.
- [x] Обновлять легенду при новом кадре и перемещении курсоров без пересоздания контролов.
- [x] Выделять нажатые кнопки панели цветным фоном.
- [x] Собрать штатный Windows RecorderLnx.
- [ ] Проверить на живом сигнале движение курсоров и обновление легенды.

## Панель осциллограммы и значащие цифры (18.09.2026)

- [x] Вынести форматирование до четырёх значащих цифр в SharedUtils и применить к панели/осям.
- [x] Добавить кнопки курсоров, автодиапазона и легенды; сохранить режимы в проекте.
- [x] Убрать выбор источника триггера с главной панели, оставив его в настройках.
- [x] Проверить полную Windows-сборку в отдельный EXE.
- [ ] Закрыть запущенный RecorderLnx и пересобрать штатный EXE; проверить управление в живом GUI.

## Linux-плагин осциллограммы (18.09.2026)

- [x] Пересобрать RecorderLnx и SampleInfoPlugin в Linux VM в одном каталоге `lib/x86_64-linux`.
- [x] Проверить загрузку `.so` пробой жизненного цикла и чтением метаданных из `plugins`.
- [ ] При необходимости установки на KIP отдельно сформировать пакет и развернуть его; текущий запрос касается локальной сборки.

## Цвет осей осциллограммы (18.09.2026)

- [x] Назначать оси цвет первого видимого сигнала на ней; для пустой оси оставить нейтральный цвет.
- [x] Проверить полную Windows-компиляцию в отдельный EXE.
- [ ] После закрытия работающего RecorderLnx пересобрать штатный EXE и проверить цвета на живом графике.

## Поле ввода на Linux (18.09.2026)

- [x] Убрать имя компонента из пустого поля в режиме редактирования; принимать только числовой ввод со знаком и одним разделителем.
- [x] При записи значения приравнивать точку и запятую к локальному десятичному разделителю.
- [ ] После закрытия запущенного Windows RecorderLnx пересобрать штатный EXE и проверить ввод/пустое поле в GUI.
- [x] Передавать drag редактору через существующий контейнер в edit mode.
- [x] Проверить полную Windows-компиляцию в отдельный EXE.
- [x] Собрать штатный Windows EXE после закрытия приложения.
- [x] Собрать Linux ELF в VM.
- [ ] После остановки в `HandleNeeded` повторно проверить клик, перетаскивание,
      ресайз и открытие настроек на Linux GTK.

## Дубли тегов и адрес источника (17.09.2026)

- [x] Сверить исходный ODS с экспортом и подтвердить причину пропуска 64 каналов KIP-3.
- [x] При загрузке оставить один физический тег на SourceId+Address, временно разрешать старые ID/имена в него до пересохранения GUI.
- [x] Добавить строковый адрес источника в модель, дерево устройств и диалог; каскадно менять адреса тегов MIC-185 и MC-032 с проверкой коллизий.
- [x] Сохранить пользовательский префикс MIC-185 при загрузке и в рантайме.
- [x] Собрать Windows/Linux и развернуть 0.1.44 на KIP-1…4.
- [ ] Подтвердить запуск GUI на KIP-3 с дублями; затем оператору импортировать ODS и пересохранить конфиг.
- [ ] Адаптировать драйвер MIC-140 к редактируемому строковому адресу (пока явный отказ).

## Главное окно при запуске (17.09.2026)

- [x] Задать главной форме начальное состояние `wsMaximized`.
- [x] Увеличить версию и проверить принудительную Windows-сборку.
- [ ] При следующем Linux-релизе проверить запуск на KIP визуально.

## Осциллограмма разных источников (17.09.2026)

- [x] Сохранять полный временной буфер, а после триггера показывать выбранный мышью участок шириной окна с предтриггерным смещением; ось видимого участка — 0..ширина.
- [x] Добавить настройку смещения до триггера в процентах видимого окна и сохранение в проекте.
- [ ] Проверить на живом сигнале мышиный зум 300→20 мс, смещение 5 мс, ось 0..20 мс и повторный триггер.
- [x] При включённом триггере обновлять кадр только после нового восходящего пересечения выбранного канала и заполнения окна; удерживать предыдущий кадр без события.
- [ ] В GUI проверить удержание кадра, длительный высокий уровень, повторный фронт после развёртки и отдельный триггерный канал.
- [x] Убрать ограничение одного SourceId и совместить линии по timestamp каждого отсчёта в общем окне.
- [x] Добавить назначение Y-оси для канала, сохранение осей и показ настроек выбранной оси.
- [x] Добавить spin-кнопки развёртки/амплитуды, фиксировать Y-диапазон между обновлениями.
- [x] Добавить горизонтальный курсор уровня триггера и закрытый вход без изменения буфера тега.
- [x] Проверить forced Win64-сборку в отдельный EXE и тест сохранения модели.
- [ ] Повторить штатную сборку после закрытия запущенного RecorderLnx.exe; проверить GUI на нескольких устройствах и Linux-сборку.

## Бублик на мнемосхеме (17.09.2026)

- [x] Добавить тип компонента, палитру, выбор нескольких тегов и отрисовку BGRA Controls.
- [x] Сохранять настройки и ID тегов в проекте, переносить при копировании.
- [x] Проверить полную Windows-сборку RecorderLnx.
- [x] Перенести круговую гистограмму и цифровой индикатор в группу «Индикаторы».
- [x] Добавить режим одного тега с диапазоном и отдельную пиктограмму в командный ImageList.
- [x] Пересобрать штатный EXE после закрытия запущенного приложения.
- [ ] Проверить внешний вид и выбор тегов в GUI на Windows и Linux.

## Экспорт исторического SQL-тренда (17.09.2026)

- [x] Выбирать каналы и UTC-интервал; сохранять и загружать список каналов.
- [x] Экспортировать CSV с общей осью X, интерполяцией между точками и `-`
  при отсутствии данных.
- [x] Экспортировать комплект WinПОС/MERA штатным writer с реальными точками.
- [ ] Проверить открытие экспортированного комплекта в установленном WinПОС
  и визуально проверить диалог на Windows/Linux.


## Импорт общей таблицы каналов (16.09.2026)

- [x] Сопоставлять сперва по имени, затем по источнику и адресу; при отсутствии обоих пропускать. Пустое имя канала пропускать целиком.
- [x] Не использовать ID при импорте; новые ID делать случайными, существующие сохранять.
- [x] Ускорить импорт индексами тегов, однократной проверкой повторов и резервированием массива строк.
- [x] Собрать Linux-пакет 0.1.35 и установить на KIP-1…KIP-4 (4/4 успешно).
- [x] Исправить регрессию сортированного индекса и установить пакет 0.1.36 на KIP-1…KIP-4 (4/4 успешно).
- [ ] Проверить повторный импорт на KIP-4; ранее испорченное имя `40-11` восстановить отдельно вручную или из резервной конфигурации (пустая ячейка ODS его не восстановит).

# Плагины RecorderLnx: поэтапная совместимость

- [x] Сверить `PLUGININFO` и экспорт `GetPluginInfo` с оригинальным Recorder и
  `plgEvalFRF`.
- [x] Читать информацию из DLL/so каталога `plugins` рядом с EXE и показывать
  её во вкладке настроек без создания экземпляра плагина.
- [x] Добавить общий SDK и пример Lazarus DLL/so, включить его в группы
  проектов и проверить загрузку в Windows/Linux.
- [x] Добавить кнопки добавления/удаления и снимок метаданных без повторного
  чтения DLL/so при открытии настроек.
- [x] Перенести реестр подключённых плагинов из проектного `plugins.ini` в
  глобальный `app.ini`: запись/удаление сохранять сразу, независимо от
  «Применить»/«OK» и сохранения проекта; предусмотреть однократную миграцию
  существующего проектного списка.
- [x] Исправить перекрытие кнопок списком: вынести компоновку вкладки в `.lfm`.
- [ ] Визуально подтвердить кнопки на пользовательском запуске версии 0.1.28.
- [x] Добавить переносимый lifecycle/host API для `CreatePluginClass`,
  уведомлений и фабрики тестовой осциллограммы без зависимости от COM.
- [x] Показывать отдельно сохранённую и фактически загруженную версию плагина,
  полный путь DLL/so; писать активную версию и путь в журнал загрузки.
- [x] Добавить плагинной осциллограмме встроенную панель XScale/YScale/Offset,
  источника, флага и уровня триггера; штатный компонент не менять.
- [ ] Визуально проверить панель на уже сохранённом компоненте и на новом.
- [ ] Расширить API доступа к тегам и настройкам для реальных плагинов;
  проверить Linux-сборку и визуальное создание компонента в GUI.
- [x] Для отсутствующего удалённого Firebird пропускать `Open` SQL-тренда и
  передавать одно сообщение в журнал RecorderLnx без отладочного исключения.
- [ ] Проверить на свежем GUI потерю и восстановление SQL-связи после закрытия
  удерживающего старый EXE процесса.

## LinuxSetupManager: интерфейс системных настроек (16.09.2026)

- [x] Показывать диски таблицей при входе, безопасно обрабатывать `null` lsblk.
- [x] Автоматически предлагать точку монтирования и показывать выбор ФС.
- [x] Собрать DEB 0.1.24 и установить на KIP-1…KIP-4 без `.200`.
- [ ] Проверить установленный диалог дисков глазами на каждом типе устройства.
- [x] Убрать блокирующий опрос дисков из открытия формы; собрать DEB 0.1.25 и
  установить на KIP-1…KIP-4.
- [ ] Подтвердить открытие окна и обновление занятости на KIP с большим NTFS.
- [x] Разделить физические накопители и разделы/LVM в форме; расширить таблицы
  и включить перестановку GTK2-колонок.
- [x] После окончания параллельной правки собрать пакет 0.1.26 и установить
  на KIP-1…KIP-4 без `.200`.
- [ ] Визуально проверить два списка и перестановку колонок на KIP.
- [x] Исправить обновление разделов при выборе другого физического диска и
  заменить две неподвижные голубые границы настоящими `TSplitter`.
- [x] Установить DEB 0.1.27 на KIP после восстановления SSH/22: 4/4.
- [ ] На KIP проверить переключение обоих дисков и перетаскивание двух
  разделителей в GTK2.
- [x] Различить горизонтальные полосы прокрутки и разделители по снимку;
  добавить недостающий разделитель между списком разделов и сведениями,
  установить DEB 0.1.30 на KIP-1…KIP-4.
- [ ] Проверить перетаскивание новой ручки между разделами и сведениями в GTK2.

- [x] Пояснить, что «Предпросмотр» показывает изменения без их применения.
- [x] Выбирать установленную программу из дерева категорий `.desktop`.
- [x] Показать пример формата NTP-серверов рядом с полем ввода.
- [ ] Проверить дерево вручную в Astra GUI и включить проверенную сборку в пакет.

- [x] Перенести начальную настройку новых визуальных компонентов из MainForm в
  целевые фабрики; оставить в форме единый сценарий размещения.
- [x] Применять явное пакетное включение аппаратных ГХ ко всем выбранным тегам.

- [x] Загружать признак записи каналов в SQL из колонки `SQLdb` таблицы,
  опционально отключать неотмеченные каналы и удалять их данные из БД.

- [x] Сверить Reset MIC-185 с оригинальным Recorder и убрать лишнюю временную
  cleanup-сессию между Disconnect и штатным Connect/Program.

- [x] Помечать серым отсутствующие и вышедшие за диапазон входы e1/e2/e3;
  не показывать и помечать серым неприменимые S1/S2.

- [x] В подписи максимального напряжения измерительного сечения показывать,
  по какой компоненте найден максимум: `S1` или `S2`.

- [x] Добавить двусторонний компонент «Поле ввода» с выбором только тегов,
  которым явно разрешён внешний ввод.

- [x] Хранить импортированные из БДГХ характеристики ссылкой `sdbKey`, не
  копировать их точки в проект; автономные и отредактированные ГХ не менять.

- [x] Показывать настроенный угол точки измерительного сечения даже при
  отсутствии данных связанных тегов.

- [x] Добавить измерительному сечению пакетный импорт: один файл распределять
  по всем компонентам фабрики согласно ID «Объект/Сечение».

- [x] Запрашивать фактический каталог Mera Files каждого RecorderLnx отдельной
  командой `config.get` и не передавать конфигурационные пути в heartbeat.

- [x] Добавить переносимый Desktop-ярлык для запуска настройки Samba двойным
  щелчком с системным запросом прав администратора.

- [x] Добавить в RCPanel выбор основного RecorderLnx и фоновую синхронизацию
  дерева `SDB` через общий SMB-ресурс `MeraFiles`; подготовить Samba-скрипт.

- [x] Гарантировать реальную синхронизацию Firebird `SYSDBA/123`: не доверять
  password-файлу, менять пароль через `gsec` и проверять повторным входом.

- [x] Не допускать SQL `Open` до полной сборки конфигурации; нормализовать
  внутренние Firebird credentials после legacy/app config merge.

- [x] Разделить системное подключение SQL (`app.ini`) и переносимые проектные
  параметры/каналы (`sql-db.ini`); пересобрать Win64 и все Linux-цели.

- [x] Добавить rcPanel постоянный реестр хостов, ICMP, немедленный LAN-поиск,
  Wake-on-LAN и команды фоновому RecorderHostAgent для запуска RecorderLnx и
  разрешённого выключения ПК. Инвентарь хоста (MAC, ОС и путь EXE) передаёт
  сам RecorderLnx через штатные hello/heartbeat; HostAgent его не дублирует.

- [x] Открывать импорт/экспорт таблицы тегов в родительском каталоге текущей
  конфигурации проекта.

- [x] Свернуть ожидаемые отсутствующие каналы общей таблицы импорта тегов в
  один счётчик и ограничить подробный список настоящих предупреждений.

- [x] Добавить двустороннее UDP Broadcast-обнаружение RecorderLnx и
  Coordinator/rcPanel с переходом на штатный HTTP endpoint.

- [x] Объединить Осциллограмму, Тренд, SQL-тренд и Спектр в общую кнопку
  «Графики» с выпадающим меню и иконками в тулбаре компонентов.

- [x] Сделать lifecycle Coordinator надёжным: дисковая FIFO-очередь,
  восстановление после перезапуска, корректный UTC и файловый лог всех стадий
  HTTP/grouping/SQL в RecorderCoordinator.
- [x] Добавить SQL-тренду сохраняемое отображение событий и курсор-руку при
  наведении на интерактивный маркер.

- [x] Добавить полноценную карточку SQL-события: собственные имя, описание и
  время, пакеты/хосты/пути, редактирование путей и безопасное удаление SQL-записей;
  в Coordinator добавить просмотр событий за выбранный интервал.
- [x] Добавить в список событий Coordinator отдельные команды открытия всех
  доступных MERA-замеров и безопасного удаления завершённого события.

- [x] Передавать Coordinator фактические имя и путь MERA-замера вместо
  `Запись RecorderLnx`/`record.mera`; в SQL-тренде показывать подпись только
  для явно выбранного события и снимать выбор щелчком по свободному месту.

- [x] Восстановить оригинальную временную ось MIC-185: аппаратный
  `sampl_count/Fs`, поканальный scan offset, разрывы и wrap; использовать общий
  контракт времени AcquisitionBlock с UTS и без UTS.

- [x] Читать и калибровать все TIn термокомпенсации без пользовательских
  тегов, не публиковать скрытые каналы и предупреждать об отсутствующих ГХ.

- [x] Исправить runtime-переключение аппаратной ГХ MIC-140: флаг принадлежит
  тегу, ГХ применяется к следующему блоку без пересоздания источника.

- [x] Добавить в общий диалог автопоиска checkbox выделения/снятия
  всех новых устройств, не затрагивая уже добавленные.

- [x] Разделить у MIC-140 физическую единицу источника (`mV/degC`),
  флаг аппаратной ГХ тега и автоподбор единиц; MIC-185 не менять.

- [x] Добавить кнопке Winpos контекстный выбор: открыть каталог или
  запустить Winpos, с сохранением выбора в run-control.ini.

- [x] Связать выбор компенсатора MIC-185 с аппаратным `GroupAddition`: четыре
  независимые группы по 16 каналов, в каждой вход 1..4 либо «выкл».

- [x] Вынести настройку тензо-ГХ в общий frame, встроить его в диалог и БДГХ,
  сохранять правки JSON по исходному ключу; импортировать ГХ без пути в имени.

- [x] Корректно отображать выбранную тензокалькуляторную ГХ в БДГХ:
  параметры, runtime-формулу, рабочий диапазон и вычисляемый график.

- [x] Разрешить хранение тензокалькуляторной ГХ в БДГХ: JSON v1 сохраняет
  полный объект ГХ и загружается тем же деревом без табличной аппроксимации.

- [x] Добавить в дерево БДГХ контекстную команду создания каталога с
  проверкой имени, записью descriptor XML и обновлением выбора.

- [x] Сделать транзакционное редактирование канальной ГХ из настроек тега:
  общая правка либо локальная копия; кнопку-весы перевести на экспорт в
  выбранную папку БДГХ.

- [x] Убрать дублирование флага и имени аппаратной ГХ MIC-185 из `dataSource`;
  сохранять и загружать эту настройку только как свойство тега.

- [x] Добавить opt-in режим `--capture-user-guide`, который после старта
  последовательно снимает пользовательские формы, нумерует активные элементы
  на PNG и сохраняет карты элементов в `Docs/Руководство пользователя/screens`.
- [x] Подготовить русское руководство пользователя RecorderLnx в Markdown со
  снимками и таблицами элементов форм.

- [x] Добавить для измерительного сечения настраиваемые фон компонента и фон
  текста измерений с выбором цвета двойным щелчком и сохранением в проекте.

- [x] Исключить откат размера, когда заголовок и напряжения сечения используют
  одно имя шрифта, и корректно применить его ко всем сечениям фабрики.

- [x] Исправить импорт измерительного сечения из LibreOffice ODS с пустым
  повторяющимся хвостом до столбца 16383 и показывать итог импорта.

- [x] Перенести диалог настройки измерительного сечения в редактируемую LFM-форму
  и добавить назначение выбранных шрифтов всем сечениям фабрики.

- [x] Подключить измерительное сечение к общему менеджеру шрифтов отдельно для
  заголовка и механических напряжений; переносить длинные надписи по ширине.

- [x] Пакетный Ctrl/Shift-сброс выбранных приборов выполняет независимые
  жизненные циклы параллельно и сохраняет multi-selection при открытии меню.

- [x] Добавить открепляемые окна пользовательских формуляров с собственным тулбаром,
  сохранением положения, размера, развёрнутого состояния и выбранного монитора.

- [x] Добавить сохраняемое включение/отключение узла источника из контекстного
  меню дерева; отключённые узлы не создают runtime-источники и не собирают данные.

- [x] Не перепрограммировать MIC-140 после `OK` в настройках тега, если
  аппаратная сигнатура источника не изменилась.

- [x] Общий автопоиск аппаратуры показывает MIC-140, MIC183/185 и MC-032
  единым списком с checkbox; уже настроенные источники по умолчанию не отмечены.
- [x] Автопоиск использует выбранный сетевой адаптер: сначала штатные broadcast
  протоколы без повторного TestLink, затем TCP/4000 и протокольную идентификацию
  по фактической маске подсети.

- [x] Добавить на пользовательские редактируемые страницы настраиваемое
  фоновое изображение с сохранением переносимого пути в GUI-конфигурации.

- [x] SourceId — свойство/`BuildSourceId`; для MIC-140 всегда из host:port (не константа, расходящаяся с mic140.host).
- [x] Изменить `uRecorderMic140DataSource.pas` для перехода на синхронный опрос в `DoTick` и последовательный жизненный цикл.
- [x] Собрать и проверить проект `RecorderLnx`.
- [x] Проверить сборку тестового проекта `Mic140ProtocolDebug_Codex`.
- [x] ~~Разделить SourceId и IP, оставив SourceId константным~~ — отменено: SourceId вычисляется из host (см. выше).
- [x] Надежно исправить ошибку Access Violation при смене IP-адреса через безопасную процедуру переименования с отключением `OwnsObjects`.
- [x] Исправить задвоение доступных каналов и перепривязать теги при смене IP-адреса MIC-140.
- [x] Разделить MIC-140 Stop и Disconnect; сохранить Init/Configure между
  последовательными Preview и проверить двумя циклами в одном процессе.

- [x] Не сбрасывать Fs MIC-185 в 100 Гц при `Применить` аппаратных настроек.
- [x] Не переводить соседние live-приборы в постоянный `offline` диагностическим
  `TestLink` при входе в общие настройки.
- [x] Пересчитывать автоматическую порцию тега и логический блок буфера через
  `ceil(Fs * DataUpdateMs / 1000)` при изменении Fs или периода данных.

# План SQL-событий MERA и серверного архива (04.09.2026)

- [x] Исправить Firebird schema v4: не включать полный `relative_name` в
  составной PK; проверить миграцию 3→4 и повторный запуск на реальной БД.
- [x] Сшивать ручной локальный адрес с UUID авто-регистрации RecorderLnx;
  отображать offline/stop/preview/record цветом и дать групповые и адресные команды.
- [x] Сделать TCP preflight клиента Coordinator HTTP-корректным: отправлять
  request line и заголовки до закрытия соединения.
- [x] Запускать RecorderCoordinator без параметров в GUI-режиме; разрешить
  ручное добавление сохраняемых хостов и автоматический приём клиентов.
- [x] Перенести постоянные роли AI-команды RecorderLnx в текущую задачу.
- [x] Провести совместный аудит текущих schema v3, MERA lifecycle и SQL trend.
- [x] Зафиксировать ADR schema v4 и границу `RecorderArchiveService`.
- [x] Предусмотреть двунаправленный сетевой клиент RecorderLnx и протокол
  управления/конфигурации с Coordinator.
- [x] Добавить в контракт запрос текущего/последнего замера, исходного пути,
  устойчивого URI, manifest и фактической доступности.
- [x] v4a: общие DTO/envelope и protocol compatibility tests.
- [x] v4b: client state machine, heartbeat/reconnect и mock server.
- [x] v4c: безопасный command dispatcher `state/prepare/start_at/stop`.
- [x] v4d: добавить schema/repository API и миграционные тесты.
- [ ] v4e: регистрировать manifest законченного локального MERA-пакета.
- [x] v4f: показать read-only маркеры, hover и pin в SQL-тренде.
- [x] v4g: добавить диалог и локальное открытие выбранных пакетов в WinПОС.
- [ ] v4h: реализовать серверный upload/download и reconciler.
- [ ] v4i: открывать архивный пакет через проверенный локальный cache.

# Итерация 2026-09-04: MERA timestamp и отвязка тегов

- [x] Сверить дату/время `.mera` с оригинальным Recorder.
- [x] Записывать локальные `Time` и `Date` начала кадра.
- [x] Вернуть отвязывание тегов при удалении источника.
- [x] Сохранять `Detached:`-теги между перезапусками.
- [x] Пересобрать RecorderLnx и прогнать существующий тест MERA storage.

# Итерация 2026-09-09: события записи координатора

- [x] Добавить сохраняемую галочку создания SQL-событий записи.
- [x] Сохранять общий event и отдельные MERA-пакеты каждого хоста.
- [x] Группировать любые фактические старты по фиксированному временному окну,
  независимо от команды запуска и correlation ID.
- [x] Исключить привязку `recording.completed` по временному окну.
- [x] Передавать из Recorder времена, проект и физический entry path.
- [x] Открывать пакет SQL-тренда по `data_file_locations.path_key` системным
  запуском файла.
- [x] Собрать Coordinator и выполнить тест группировки lifecycle.
- [ ] Выполнить полный SQL roundtrip на стенде с доступной Firebird/SQLite и
  реальными путями нескольких Recorder-хостов.
- [x] Исправить несовместимый с FPC SQLDB тип `INT128` в агрегатах размеров
  событий и пакетов; проверить оба запроса на реальной Firebird.

# Итерация 2026-09-15: настройки и фабричная палитра компонентов

- [x] Устранить AV при открытии настроек из-за отсутствующего LFM-контрола.
- [x] Скрыть публикацию каталога под Windows, сохранив её под Linux.
- [x] Выполнить forced Windows/Linux build, собрать DEB и развернуть 0.1.18 на
  четырёх Linux-хостах.
- [x] Строить палитру компонентов из метаданных зарегистрированных фабрик.
- [x] Убрать из MainForm перечисление типов и отдельные обработчики выбора.

# Итерация 2026-09-17: Linux build и deploy на KIP

- [x] Собрать RecorderLnx и сопутствующие проекты под Linux с принудительной перекомпиляцией.
- [x] Собрать DEB версии 0.1.41 и проверить зависимости ELF.
- [x] Проверить отсутствие активных файлов записи на KIP-1…4 перед установкой.
- [x] Установить DEB на KIP-1…4; пакет 0.1.41 подтверждён на каждом.
- [x] Восстановить GUI через HostAgent после пакетного обновления и проверить живые процессы на всех четырёх KIP.
- [ ] Проверить GUI осциллограммы и поведение при реальных данных на KIP.

# Итерация 2026-09-21: единицы и показометр виброоценок

- [x] Добавить расширяемый менеджер физических величин и единиц.
- [x] Добавить цифровому индикатору авто-подпись из исходного тега и ручную подпись.
- [x] Добавить показометр виброоценок в группу цифровых индикаторов.
- [x] Использовать готовый спектральный кадр без повторного FFT.
- [x] Поддержать ускорение, скорость и перемещение, всю полосу и именованные полосы.
- [x] Автоматически добавлять исходный тег в заготовленный спектральный узел при применении настроек.
- [x] Запретить интегрирование без назначенной вибрационной ГХ.
- [x] Проверить полной forced Windows-сборкой.
- [ ] Проверить показания на физическом виброканале с эталонным сигналом.

# Итерация 2026-09-21: единицы и показометр виброоценок

- [x] Добавить расширяемый менеджер физических величин и единиц.
- [x] Добавить цифровому индикатору авто-подпись из исходного тега и ручную подпись.
- [x] Добавить показометр виброоценок в группу цифровых индикаторов.
- [x] Использовать готовый спектральный кадр без повторного FFT.
- [x] Поддержать ускорение, скорость и перемещение, всю полосу и именованные полосы.
- [x] Автоматически добавлять исходный тег в заготовленный спектральный узел при применении настроек.
- [x] Запретить интегрирование без назначенной вибрационной ГХ.
- [x] Проверить полной forced Windows-сборкой.
- [ ] Проверить показания на физическом виброканале с эталонным сигналом.
# SMB-сервер в LinuxSetupManager (22.09.2026)

- [x] Добавить встроенную диагностику, установку и запуск Samba.
- [x] Добавить настройку Samba-пользователя с передачей пароля через stdin.
- [x] Убрать жёсткую привязку публикаций к пользователю `user`.
- [x] Собрать Windows/Linux GUI и CLI, пересобрать DEB.
- [ ] Установить пакет на MIC-200 и проверить вход по SMB после восстановления сети.

# Итерация 2026-09-22: изменение цвета уставки

- [x] Открывать диалог выбора цвета двойным щелчком по образцу.
- [x] Сохранять изменённый цвет по «Применить» и «ОК».
- [x] Не перезаписывать разные цвета при групповом редактировании без явного изменения.
- [x] Проверить полной forced Windows-сборкой.
# Итерация 2026-09-24: связанная БДГХ и deploy 0.1.69

- [x] При общей правке импортированной ГХ обновлять запись по исходному `SdbKey`.
- [x] Сохранять связь с БДГХ после успешной правки; локальную копию отвязывать.
- [x] Добавить отличимую от кнопки иконку компонента «Поле ввода».
- [x] Выполнить forced Windows/Linux сборки и проверить зависимости ELF.
- [x] Собрать DEB 0.1.69 и адресно установить на MIC-200.
- [x] Запустить HostAgent и RecorderLnx в активной графической сессии MIC-200.

## Итерация 2026-09-25: сохранение флагов ГХ и единиц MC-201

- [x] Найти путь, который после OK снимал аппаратную ГХ MC-201.
- [x] Запретить служебной очистке MIC-140 менять общие поля аппаратной ГХ.
- [x] Убрать автоматическое включение/выключение общих флагов при привязке,
  добавлении и удалении ГХ; флаги меняет UI либо загрузчик конфигурации.
- [x] Разделить исходную единицу сигнала и результирующую единицу pipeline.
- [x] Канонизировать `code`, `codes` и `код` как одну исходную величину.
- [x] Добавить к процедурам `uTagSettingsDialog` комментарии, а для событийных
  обработчиков указать событие и момент вызова.
- [x] Выполнить forced Windows-сборки RecorderTagsTest и RecorderLnx.
- [x] Выполнить полную Linux-сборку 0.1.83 и установить её на MIC-200.

## Итерация 2026-09-28: интерактивная градуировка тега

- [x] Добавить рядом с канальной ГХ кнопку «Градуировка».
- [x] Реализовать секундный сбор новых отсчётов без блокировки acquisition.
- [x] Поддержать оценки МО, амплитуда и СКО.
- [x] Поддержать множитель по одной точке и прямую по двум точкам.
- [x] Поддержать коррекцию последней ступени и замену pipeline одной ГХ.
- [x] Сохранять связанную ГХ в БДГХ тем же способом, что обычное редактирование.
- [x] Выполнить forced Windows/Linux сборки и установить на MIC-200.

## Итерация 2026-09-28: запуск данных для интерактивной градуировки

- [x] При старте точки автоматически включать Preview через штатный lifecycle.
- [x] Дожидаться первого нового отсчёта и только затем отсчитывать секунду.
- [x] Разделить сообщения «нет данных» и «несовместим pipeline/единицы».
- [x] Исправить ложный успех при отсутствующей промежуточной ГХ.
- [x] Собрать Windows/Linux и установить на MIC-200.
- [ ] Подтвердить результат фактическим нажатием «Собрать» в GTK-сеансе MIC-200.

## Итерация 2026-09-29: импорт ODS и первый font atlas OGLChart

- [x] Устранить повторные проходы до 16384-го столбца при импорте ODS.
- [x] Разбирать наличие необязательных колонок один раз без positional fallback.
- [x] Загружать одинаковую именованную ГХ из БДГХ один раз за импорт.
- [x] Запретить метрикам шрифта создавать GL texture до первого Paint.
- [x] Исправить повреждённые UTF-8 комментарии font manager.
- [x] Выполнить forced Windows build и read-only аудит runtime/UI.
- [x] Выполнить forced Linux build 0.1.101 в Astra VM.
- [x] Собрать DEB и установить 0.1.101 на все KIP.
- [ ] Установить 0.1.101 на MIC-200 при отдельном запросе.

Linux-сборка выполнена по SSH на Astra VM `192.168.112.128`.

## Итерация 2026-10-01: расширяемый 3D-компонент, оси и FRF-motion

- [x] Перенести безопасное чтение legacy OBR/OBA в `SharedUtils/3d`.
- [x] Разделить scene, IO, interaction, motion, renderer, LCL и Recorder adapters.
- [x] Добавить выбор локальной оси объекта и перемещение только вдоль неё.
- [x] Добавить pan/rotate/zoom/fit и ограничения вращения камеры Free/X/Y/Z.
- [x] Встроить иконки 3D-панели в `ilCommandButtons` редактора.
- [x] Добавить scene tree, режимы fill/wire/points/normals и tag bindings.
- [x] Добавить FRF snapshot/sampler/adapter и helper motion engine.
- [x] Добавить persistence и настройки FRF-привязок.
- [x] Прогнать codec, interaction и FRF-motion тесты.
- [ ] Выполнить финальную линковку Windows после закрытия запущенного RecorderLnx.
- [ ] Выполнить Linux build после восстановления SSH-аутентификации Astra VM.

## Итерация 2026-10-01: интерактивность и объектный редактор 3D

- [x] Ввести взаимоисключающие контексты Pan/Rotate/Zoom/selection/gizmo.
- [x] Добавить bbox выбранного объекта и скрывать overlays без selection.
- [x] Перевести выбор осей в screen-space с допуском 10 px.
- [x] Добавить move и Ctrl+rotate вокруг выбранной локальной оси.
- [x] Добавить camera overlay X/Y/Z и orbit вокруг выбранного объекта.
- [x] Исправить Zoom Scene: selected bounds, иначе вся сцена, FOV/aspect.
- [x] Перенести чистые legacy geometry helpers в `SharedUtils/3d`.
- [x] Убрать FRF UI из scene editor; добавить per-node render properties.
- [x] Добавить PageControl с логическими вершинами и topology highlighting.
- [x] Унифицировать viewport/tree/API selection через `SelectNode`.
- [x] Прогнать Codec/Geometry/Interaction/FRF тесты.
- [ ] Повторить forced link и startup smoke после закрытия RecorderLnx.

## Итерация 2026-09-29: удаление устройства и связанных тегов

- [x] Подтвердить по журналу KIP-3 источник повторного появления MIC-185 `.164`.
- [x] Не создавать runtime-источники из тегов с префиксом `Detached:`.
- [x] При удалении устройства спрашивать, удалить ли связанные теги.
- [x] Для «Нет» сохранять теги отвязанными, для «Да» удалять их из реестра.
- [x] Выполнить forced Windows build.
- [x] Выполнить forced Linux build и установить на KIP-3/остальные узлы.
- [ ] Повторить сценарий удаления MIC-185 `.164` на KIP-3.

## Итерация 2026-09-29: сохранение частоты MIC-185 и первый клик балансировки

- [x] При импорте таблицы применять частоту к канонической конфигурации MIC-185.
- [x] Не передавать частоту отдельного тега в source-wide setters из свойств канала.
- [x] Явно привязать runtime-обработчик кнопки балансировки после загрузки LFM.
- [x] Выполнить forced Windows/Linux build и собрать DEB 0.1.102.
- [x] Установить 0.1.102 на KIP-1/2/3/4.
- [ ] Повторить на приборе сценарии 10 Гц и первого нажатия балансировки.

## Итерация 2026-09-29: OPC UA blink на тренде и осциллограмме

- [x] Проверить временную базу OPC UA публикации.
- [x] Устранить потерю нескольких scalar-событий между UI-refresh тренда.
- [x] Переносить состояние перед левой границей окна осциллограммы.
- [x] Выполнить forced Windows/Linux build и собрать DEB 0.1.103.
- [x] Установить 0.1.103 на KIP-1/2/3/4.
- [ ] Визуально сравнить `blink` на индикаторе, тренде и осциллограмме.

## Итерация 2026-09-29: общая SQL-запись и KIP-2 Firebird

- [x] Добавить обработку команды `config.sql_recording.set`.
- [x] Исправить Access violation при неудачном открытии Firebird.
- [x] Пересобрать Linux RecorderLnx 0.1.104 и DEB.
- [x] Установить 0.1.104 на все хосты списка развёртывания.
- [x] Перезапустить RecorderLnx на KIP-2.
- [x] Проверить из KIP-2 подключение и чтение общей Firebird БД тем же repository-классом.
## Итерация 2026-09-29: MIC-185 — единицы после restart и балансировка

- [x] Не разрешать AutoUnit заменять явно выбранные Ом/мкстрн на мВ.
- [x] Сохранять единицу источника независимо от включения аппаратной ГХ.
- [x] Перед балансировкой остановить и дождаться потоков опроса, затем восстановить сбор.
- [x] Выполнить forced Linux-сборку и установить 0.1.107 только на KIP-3.
- [ ] Повторить аппаратный сценарий канала 63 при 10 Гц на KIP-3.
## Итерация 2026-09-29: AutoUnit MIC-185 и согласование единиц ГХ

- [x] Зафиксировать постоянный skill для пайплайна единиц RecorderLnx.
- [x] При AutoUnit без ГХ датчика брать единицу из datasource MIC-185.
- [x] Согласовывать совместимые UnitOut/UnitIn перед каждой включённой ГХ датчика.
- [x] Не применять выключенные ступени канальной ГХ в runtime MIC-185.
- [x] Выполнить forced Linux-сборку 0.1.108 и установить только на KIP-3.
- [ ] Проверить на приборе: аппаратная ГХ включена, ГХ датчика выключена, datasource=Ом, AutoUnit=Ом.
## Итерация 2026-09-29: AutoUnit MIC-185 и согласование единиц ГХ

- [x] Зафиксировать постоянный skill для пайплайна единиц RecorderLnx.
- [x] При AutoUnit без ГХ датчика брать единицу из datasource MIC-185.
- [x] Согласовывать совместимые UnitOut/UnitIn перед каждой включённой ГХ датчика.
- [x] Не применять выключенные ступени канальной ГХ в runtime MIC-185.
- [x] Выполнить forced Linux-сборку 0.1.108 и установить только на KIP-3.
- [ ] Проверить на приборе: аппаратная ГХ включена, ГХ датчика выключена, datasource=Ом, AutoUnit=Ом.
- [x] Исправить коэффициент схемы MIC-185 при пересчёте dR в мкстрн и
  развернуть RecorderLnx 0.1.109 на всех KIP.
- [x] Держать стартовую заставку до завершения DeferredPrepareRuntime.
- [x] Отправлять RCInit после создания GUI, загрузки конфигов/плагинов и
  подготовки runtime.
- [x] Собрать и установить RecorderLnx 0.1.121 на MIC-200.

## Итерация 2026-09-30: SQL data source

- [x] Добавить источник, публикующий последние значения выбранных SQL-каналов как обычные теги.
- [x] Добавить выбор каналов БД галочками и фильтр по подстроке.
- [x] Сопоставлять колонку SQLdb Excel напрямую со списком каналов базы.
- [x] Предупреждать о конфликте имён и предлагать постфикс `_sql`.
- [x] Добавить SQL database в меню «+» дерева устройств и открывать свойства двойным щелчком.
- [x] Читать последние значения выбранных каналов одним запросом.
- [x] Собрать промежуточный DEB 0.1.123 и установить только на 192.168.9.200.
- [x] После исправления сохранения снятых галочек собрать 0.1.124 и обновить 192.168.9.200.

## Итерация 2026-10-01: структура Components и 3D interaction

- [x] Перенести визуальные components/editor units из общего `UI` в feature-каталоги `Components`.
- [x] Собрать Recorder-specific 3D units в `Components/ThreeD`.
- [x] Оставить независимый 3D engine в `SharedUtils/3d`.
- [x] В edit mode полностью передавать мышь редактору формы.
- [x] Исправить camera-local Pan и Fit по FOV/aspect с запасом 20%.
- [x] Удалить toolbar-кнопки фиксации осей.
- [x] Выполнить forced build/link RecorderLnx и runtime ThreeDInteraction test.
- [ ] Подтвердить mouse routing живым `Recorder3dInteraction.log`.

## Итерация 2026-10-01: перевод форм на LFM

- [x] Перевести редактор настроек 3D на LFM и published event handlers.
- [x] Выделить контекстное дерево 3D-сцены в отдельную LFM-форму.
- [x] Удалить все `TForm.CreateNew` из `Components/ThreeD`.
- [x] Добавить LFM-формы 3D в проект с designer metadata.
- [x] Добавить аудитора «Тыжпрограммист» и расширить `clear-code` правилами комментариев.
- [ ] Перевести оставшиеся программные формы Components на LFM.
- [ ] Перевести активные программные формы Core/UI/Device на LFM.
- [ ] Отдельно мигрировать формы LinuxSetupManager.
## 2026-10-01 — 3D architecture/Pan cycle

- [x] Устранить перезапись command Tag у toolbar-кнопок редактором формы.
- [x] Перенести node transform API: local/parent/world/frame, arbitrary pivot/axis, preserve-world reparent.
- [x] Сделать пересчёт иерархии O(N) в среднем и независимым от порядка Nodes.
- [x] Сделать cycle rejection транзакционным.
- [x] Замкнуть bounds dirty/commit lifecycle для drag, tag и FRF.
- [x] Унифицировать camera state и FOV для renderer/Pan/picking/gizmo/Fit.
- [x] Сохранять Target/Roll/FOV в GUI project config.
- [x] Пройти focused tests, forced main build и финальный skill-аудит.
- [ ] Получить живой runtime trace Pan после открытия пользователем страницы с 3D-компонентом.
## 2026-10-01 — 3D navigation/picking/expose cycle

- [x] Legacy-like Pan/Rotate/Zoom/Zoom Scene icons in command ImageList and active LFM.
- [x] Visible mutually-exclusive Down state for navigation modes.
- [x] Pan hand cursor; edit-mode default; restore cursor after edit mode.
- [x] Draw selected-node bbox/gizmo only when selection exists.
- [x] Axis hover/click/yellow lock/translate/Ctrl-rotate pipeline.
- [x] Event-driven redraw on Paint/expose without continuous timer.
- [x] Injectable nearest-triangle CPU picker separated from renderer.
- [x] Normalized-ray/world-distance picker contract and regression tests.
- [x] Compare legacy GL_SELECT and ZoomBound without porting their deprecated/incorrect behavior.
- [x] Focused tests and alternative full executable link.
- [ ] Replace the standard executable and perform GUI runtime acceptance after PID 22260 releases `RecorderLnx.exe`.
## 2026-10-01 — ZoomBound/UI state follow-up

- [x] Active mode background color independent of Windows theme.
- [x] Entire wrapper area clickable for all five commands.
- [x] Selected-or-scene camera-plane recenter.
- [x] Forward dolly fitting eight corners with FOV/aspect/20% margin.
- [x] Fit trace and persistence path.
- [x] Focused tests, full alternative link and code audit.
- [ ] Replace locked standard exe and perform live ZoomBound/paint trace after RecorderLnx PID 18692 is closed.
## 2026-10-01 — Project Inspector

- [x] Add all `Components/ThreeD` units explicitly to RecorderLnx.lpi.
- [x] Add deterministic UnitName/form resource metadata.
- [x] Synchronize Lazarus session project metadata.
- [x] Reopen RecorderLnx project and open uRecorder3dView in Lazarus.
- [x] Forced standard project build/link.

## 2026-10-05 — Skin modifier frame

- [x] Вынести UI Skin в отдельный designer-backed frame.
- [x] Добавить список костей, имя и X/Y/Z tag bindings с поиском.
- [x] Показывать все влияния выбранной кости и их веса.
- [x] Сохранить stable IDs/names и legacy migration.
- [x] Предразрешить runtime tags/nodes и убрать hot-loop allocations.
- [x] Устранить перекрытие правого dock нижней таблицей.
- [x] Forced build, focused tests и production UI capture.
- [x] Получить финальные вердикты команды «Погонялы».

## 2026-10-05 — modeless 3D scene editor follow-up

- [x] Сделать дерево сцены немодальным и синхронизировать selection/XYZ live.
- [x] Открывать контекстное меню по RMB независимо от edit mode.
- [x] Рисовать выбранный Skin helper поверх геометрии.
- [x] Сделать marker, локальные оси и gizmo helper читаемыми при малом масштабе.
- [x] Добавить live `TColorBox` фона с сохранением в проекте.
- [x] Выполнить forced main build и focused interaction tests.
- [ ] Получить визуальную приёмку пользователя в рабочем окне RecorderLnx.

## 2026-10-05 — live Skin и отображение геометрии

- [x] Применять Skin на каждом transform callback helper без reconfigure.
- [x] Пересчитывать нормали процедурной и деформированной геометрии.
- [x] Сохранить 8 logical vertices куба при раздельных face corners.
- [x] Скрыть диагонали триангуляции в procedural wireframe.
- [x] Включить точки по умолчанию и сохранять настраиваемый цвет.
- [x] Добавить разбиения балки вдоль/поперёк и backward-compatible persistence.
- [x] Не трактовать helper-куб как объект для редактирования разбиений.
- [x] Добавить «Вернуть кости» к bind pose.
- [x] Выполнить focused tests и forced main build.
- [ ] Подтвердить UI и OpenGL-вид в рабочем RecorderLnx.
- [x] Заменить Euler hot-path вращения камеры каноническим pose.
- [x] Перенести старые операции произвольного frame в SharedUtils 3D.
- [x] Подключить AVX/SSE2/scalar dispatch умножения матриц 4×4.
- [x] Проверить малые последовательные вращения, смену оси и полную сборку.
- [x] Добавить ключевые 3D SharedUtils units в Project Inspector RecorderLnx.

## 2026-10-06 — Управление ГХ из окна БДГХ

- [x] Добавить создание новой ГХ в контекстное меню каталога.
- [x] Сделать имя выбранной ГХ редактируемым.
- [x] Применять переименование по Enter и кнопке «Применить».
- [x] Сохранить стабильный ключ ГХ и защититься от пустых/повторных имён.
- [x] Выполнить forced build без остановки рабочего RecorderLnx.

## 2026-10-06 — Общий контракт настроек тега

- [x] Удалить из `uTagSettingsDialog` распознавание MIC-140/MIC-185/MC-201.
- [x] Вынести state/draft/apply/download в общий provider interface.
- [x] Реализовать device-specific providers для MIC-140, MIC-185 и MC-201.
- [x] Подключить capability балансировки через общий callback datasource.
- [x] Выполнить zero-rg и forced build отдельного проверочного EXE.
- [ ] Добавить согласованный LCL smoke-test диалога с fake provider.

## 2026-10-07 — Linux deploy на KIP

- [x] Собрать актуальный Linux ELF в Astra VM и проверить зависимости.
- [x] Собрать DEB 0.1.148 из свежего ELF.
- [x] Установить и проверить пакет на KIP-1, KIP-3 и KIP-4.
- [ ] Установить пакет на KIP-2 после появления `192.168.9.45` в сети
  `Ethernet 2` (сейчас TCP/22 и L2 neighbor недоступны).

## 2026-10-09 — OPC-теги при старте и одиночный фокус справа

- [x] Найти отличие стартового lifecycle OPC от входа в конфигурацию.
- [x] Регистрировать успешно подготовленный OPC runtime как живой источник.
- [x] Снимать регистрацию при разрыве связи и уничтожении runtime.
- [x] Очищать прежнее выделение при переходе из цифрового компонента.
- [x] Выполнить forced-компиляцию и линковку отдельного verify EXE.
# 2026-10-07 — vector tag как scalar estimate в визуализациях

- [x] Убрать запрет vector tag из модификатора «Цвета вершин».
- [x] Добавить общий контракт scalar-read: scalar/latest, vector/estimate.
- [x] Сохранять default/выбранную оценку цветового якоря.
- [x] Не расширять write-контролы: только `ExternalWriteAllowed`.
- [x] Проверить round-trip, Mean/RMS, тесты и полную сборку.
## 2026-10-13 — Spectrum line/axis editor

- [x] Сделать выбор тега черновым до явного `Применить`.
- [x] Разделить `Применить` существующую линию и `Добавить` новую линию.
- [x] Добавить создание Y-оси и выбор оси линии.
- [x] Сохранить оси и назначения линий с миграцией старых конфигураций.
- [x] Отрисовать линии спектра на назначенных OGL-осях.
- [x] Выполнить forced-сборку `RecorderLnx.lpi`.

## 2026-10-14 — свойства 3D-объекта и облако точек

- [x] Разделить центральный редактор на вкладки свойств и привязок тегов.
- [x] Вынести параметры процедурного примитива в отдельный frame.
- [x] Добавить объёмное облако точек: куб, сфера, цилиндр.
- [x] Сохранять размеры, XYZ-разбиения, форму и цвет примитива.
- [x] Устранить зависимость видимости облака от текущего выделения.
- [x] Выполнить forced-сборку в отдельный verify EXE при занятом основном EXE.
- [x] Перенести отрисовку точек облака в последний OpenGL-проход поверх мешей.
- [ ] Повторить линковку и визуально проверить стабильность точек после закрытия приложения.

## 2026-10-14 — drag вращения объекта по осям gizmo

- [x] Убрать зависимость вращения от фиксированной суммы экранных `dx/dy`.
- [x] Рассчитывать drag по экранной касательной текущей выбранной оси и
  обновлять её после каждого малого локального поворота.
- [x] Для почти фронтальной оси использовать угловое движение курсора вокруг
  экранной проекции pivot.
- [x] Собрать полное приложение в отдельный каталог при запущенном RecorderLnx.
- [ ] Проверить в UI поворот по красной, зелёной и синей осям и при разных
  ориентациях камеры.

## 2026-10-14 — абсолютный drag камеры по цветным осям

- [x] Не переустанавливать исходную точку/pose на первом событии после drag-порога.
- [x] Применять dx/dy от исходного pose и захваченной локальной оси камеры.
- [x] Добавить проверку первого drag-события и серии движений от snapshot.
- [x] Собрать ThreeDInteractionTest и RecorderLnx в отдельный output.
- [ ] Проверить ощущение управления указателем в UI.
# Modbus Master datasource — 2026-10-15

- [x] Port prototype Bus → Device → Tag configuration into RecorderLnx.
- [x] Implement cross-platform TCP and RTU transports with explicit lifecycle.
- [x] Publish ordinary RecorderLnx tags addressed from datasource alias.
- [x] Implement FC01/02/03/04/05/06/15/16, scalar types and byte orders.
- [x] Add transactional Bus/Device/Tag editor and substring search.
- [x] Add deterministic automated checks and forced application build.
- [ ] Run physical TCP and RTU stand acceptance when endpoint/map are supplied.
# 2026-10-23 OPC UA cache compatibility

- [x] Restore a useful offline tree for pre-`browseCache` configurations.
- [x] Add selected used-channel properties and an adjustable splitter.
- [x] Build and smoke-test RecorderLnx.
- [ ] Manually refresh and save each old project once to persist its complete server Browse tree.

# OPC UA BrowsePath name operation dialog — 2026-10-27

- [x] Join BrowsePath prefix and tag name with a dot.
- [x] Replace inline name actions with a modal Delete/Add operation dialog and live preview.
- [x] Remove the obsolete Replace button and handler.
- [x] Build Win64 output `RecorderLnx-opc-name-popup.exe`.
- [ ] Check dialog layout and interaction in the running UI.

# OPC UA full-path names and per-tag path state — 2026-10-27

- [x] New imported tags default to the full dotted BrowsePath.
- [x] Show “Добавлять путь” from the focused tag's name, not from any selected tag.
- [x] Remove stray leading/trailing dots when path inclusion is turned off; clean legacy leading dots on load.
- [x] Widen the editor and let the selected-name field grow with its properties pane.
- [x] Build Win64 output `RecorderLnx-opc-fullpath.exe`.
- [ ] Check full-path visibility and checkbox behavior in the running UI.


# OPC UA name dialog label and preview wrapping — 2026-10-27

- [x] Rename and move the name-edit button below the path checkbox.
- [x] Wrap long names in the modal preview with the result on a new line.
- [x] Build alternate Win64 executable; standard executable was locked by a running process.

# OPC UA name removal cleanup — 2026-10-27

- [x] Strip delimiter dots left at the edge after deleting a substring.
- [x] Use matching normalization in preview and final application.
- [x] Build Win64 alternate executable; standard output remains locked.

# OPC UA fast interactive Browse — 2026-10-28

- [x] Add interactive read mode (read Objects, then selected branch).
- [x] Persist interactive branch rows in the endpoint-specific Browse cache.
- [x] Clear stale offline marker using both computed and configured source ids.
- [x] Probe `.140:4840`: root 4 children / 0.34 s; DeviceSet 2 children / 0.40 s.
- [x] Forced Win64 build `RecorderLnx-opc-interactive-browse.exe` (236150 lines).
- [ ] Check the source icon and branch interaction in the full application.

# OPC UA editor entry crash — 2026-10-28

- [x] Add the interactive Browse button to `uRecorderOpcUaSourceEditor.lfm`;
  the constructor calls `UpdateControlState` while loading the LFM, before its
  legacy unreachable dynamic-control block.
- [x] Forced Win64 build `RecorderLnx-opc-editor-entry-fix.exe` (236150 lines).
- [ ] Confirm opening datasource settings in the running app.

# OPC UA interactive Browse crash — 2026-10-28

- [x] Replace browse-tree `Selections[]` indexing with a live `Items[]` walk
  using `TTreeNode.Selected`.
- [x] Clear visual nodes before freeing the model objects referenced by node Data;
  preserve selected NodeIds separately during rebuild.
- [x] Forced Win64 build `RecorderLnx-opc-interactive-tree-lifetime-fix.exe`
  (236204 lines, exit 0).
- [ ] Confirm the button and branch read in the running GUI.

# OPC UA Objects folder constant — 2026-10-28

- [x] Document the standard `Objects` NodeId and centralize it with its BrowsePath.
- [x] Replace UI literals and binary-client duplicate with shared named constants.
- [x] Forced Win64 build `RecorderLnx-opc-standard-node-ids.exe` (236207 lines).

# OPC UA live protocol settings and table editors — 2026-10-28

- [x] Audit screenshot settings against config persistence and transport use.
- [x] Make timestamp selection affect decoded and published Recorder sample times.
- [x] Add in-cell dropdown editors for supported categorical settings (Read mode; timestamp source).
- [x] Keep Subscription and HistoryRead marked unsupported by this client.
- [x] Document behavior and sync OPC UA sources to Docs/opc ua/src and D:\works\bu\opc.
- [x] Forced Win64 build passed to RecorderLnx-params-check.exe; default exe was locked.

# OPC UA Subscribe receive mode — 2026-10-28

- [x] Persist and expose Read/Subscribe in the protocol settings dropdown.
- [x] Implement CreateSubscription, CreateMonitoredItems and Publish for scalar numeric, Boolean and String values.
- [x] Route DataChange notifications into existing latest-value tag/message publication and acknowledge notifications.
- [x] Forced Win64 build passed to RecorderLnx-subscribe-check.exe (237136 lines).
- [ ] Verify live Subscribe against OPC UA endpoints (.130 and .140) and Linux build/runtime.
