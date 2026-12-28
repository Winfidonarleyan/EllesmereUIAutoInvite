
## 2026-12-28 — лицензия заменена на MIT
- `license.txt` переписан с кастомного «all rights reserved» на **MIT License**
  (Copyright (c) 2026 EllesmereUI Auto Invite contributors).
- Код модуля не менялся.

## 2026-12-28 — сверка API по wow-ui-source-12.0.0 (без правок кода)
- Добавлена папка `wow-ui-source-12.0.0/` (официальный исходник UI Blizzard, билд 12.0.0.65614).
- Все API модуля сверены с живым кодом и документацией Blizzard: ни один не удалён в 12.0;
  обход "raid"..i подтверждён как внутренний паттерн CompactRaidFrames.
- Записи деталей — в CONTEXT.md (раздел «Ревизия от 2026-12-28 (№2)»). Код модуля не менялся.

## 2026-12-28 — InMyGuild на C_GuildInfo.MemberExistsByName (+ fallback)
- `InMyGuild(name)` теперь сначала пробует `C_GuildInfo.MemberExistsByName` (O(1), docs 12.0),
  прогоняя NameVariants и pcall; при false/ошибке сползает на прежний обход ростера
  (вынесен в `GuildMemberViaRoster`). Логика и поведение наружу не изменились.
- Причина: находка из сверки wow-ui-source-12.0.0; fallback оставлен, т.к. свежесть
  GUILD_ROSTER_UPDATE для MemberExistsByName не подтверждена.
