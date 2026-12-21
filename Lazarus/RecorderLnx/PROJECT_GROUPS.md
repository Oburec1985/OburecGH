# Группы проектов RecorderLnx в Lazarus

- `group.lpg` — обычная группа RecorderLnx. Она не требует соседней копии SignalStudio.
- `group-with-signalstudio.lpg` — необязательная группа для совместной работы. Она сохраняет все проекты обычной группы и добавляет приложение SignalStudio и плагин StudioManchester.

Для второй группы нужна уже доступная копия SignalStudio в соседнем каталоге `Lazarus/SignalStudio`, рядом с `Lazarus/RecorderLnx`:

```text
Lazarus/
  RecorderLnx/
    group.lpg
    group-with-signalstudio.lpg
  SignalStudio/
    docs/src/SignalStudio.lpi
    docs/src/plugins/mco/StudioManchester.lpi
```

Откройте в Lazarus `group-with-signalstudio.lpg` и убедитесь, что в списке проектов появились SignalStudio и StudioManchester. Если соседней копии нет и нужен только RecorderLnx, откройте `group.lpg`.
