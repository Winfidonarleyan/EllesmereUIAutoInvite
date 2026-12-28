
## 2026-12-29 — переименование «Дебаг» в «Отладка»
- UI-тексты приведены к русскому названию: секция «ОТЛАДКА», переключатель
  «Режим отладки» (Locale_ruRU.lua: `sec_debug`, `debug_toggle`).
- Комментарии в коде тоже заменены «Дебаг-режим» → «Режим отладки».
- Ключи db/локали (`debugMode`, `sec_debug`, `debug_toggle`) и префикс лога
  `[EUI-AI]` не менялись — сохранённые профили и логи остаются совместимыми.

## 2026-12-29 — дебаг-режим (минимальный вариант)
- Новый ключ db: `debugMode` (default false) + нормализация для старых профилей.
- `DebugLog(status, msg)` пишет в чат каждое решение модуля с префиксом `[EUI-AI]`:
  ✅ зелёный (OK: приглашение отправлено / сработало ключевое слово / автоприём),
  ❌ красный (SKIP: причина пропуска), ⚠️ жёлтый (WARN: ожидание подтверждения).
  Точки: все ранние выходы обработчика чата (своё сообщение, уже в группе, группа
  полная, нет прав, анти-спам), все отсевы PARTY_INVITE_REQUEST (LFG-роли, secret,
  уже в группе, активная заявка LFG, категория с выключенным автоприёмом).
  Каждое входящее сообщение чата НЕ логируется — только решения.
- Грабли, которые поймал при верификации: `Log` была объявлена ниже `DebugLog` —
  в Lua DebugLog связалась бы с глобальным nil; определение `Log` перенесено выше.
- UI: новая секция «ДЕБАГ» после «Ключевых слов» (одиночный W:Toggle);
  ключи локали `sec_debug`, `debug_toggle`, `debug_tip`.
- Синтаксис: luaparser OK (все три файла).

## 2026-12-28 — рантайм-перевод заголовка в модуле (без правок ядра)
- `EUI_AutoInvite_Options.lua`: перед RegisterModule дописывается ключ
  `L["Auto Invite"] = "Автоприглашение"` в каталог ruRU через публичный
  `EllesmereUI.RegisterLocale("ruRU")` (мутирует таблицу по ссылке, файлы ядра не
  редактируются). Причина: деплой копированием только папки `EllesmereUIAutoInvite/`,
  поэтому ключ из эталонного `Locales/ruRU.lua` ядра до игры не доезжал и заголовок
  оставался английским. Синтаксис проверен (luaparser OK).

## 2026-12-28 — лицензия заменена на MIT
- `license.txt` переписан с кастомного «all rights reserved» на **MIT License**
  (Copyright (c) 2026 EllesmereUI Auto Invite contributors).
- Код модуля не менялся.

## 2026-12-28 — сверка API по wow-ui-source-12.0.0 (без правок кода)
- Добавлена папка `wow-ui-source-12.0.0/` (официальный исходник UI Blizzard, билд 12.0.0.65614).
- Все API модуля сверены с живым кодом и документацией Blizzard: ни один не удалён в 12.0;
  обход "raid"..i подтверждён как внутренний паттерн CompactRaidFrames.
- Записи деталей — в CONTEXT.md (раздел «Ревизия от 2026-12-28 (№2)»). Код модуля не менялся.

## 2026-12-28 — блок «Автоприём приглашений» (auto-accept входящих инвайтов)
- `EllesmereUIAutoInvite.lua`: событие `PARTY_INVITE_REQUEST` + автоприём по категориям
  (db: `autoAcceptFriends/autoAcceptGuild/autoAcceptOthers`, defaults true/true/false).
  Принятие — эмуляция клика ACCEPT (`StaticPopup_OnClick(dialog, 1)`) вместо прямого
  `AcceptGroup()`: у окна PARTY_INVITE в OnHide иначе срабатывает DeclineGroup().
  Поиск окна через `StaticPopup_FindVisible` с опросом ~2 c (C_Timer.After 0.05).
  Отсеки: LFG-роли, secret, уже в группе, мастер-тумблер. Нормализация db для старых профилей.
- `EUI_AutoInvite_Options.lua`: секция «АВТОПРИЁМ ПРИГЛАШЕНИЙ» (W:DualRow) после блока подтверждения.
- `Locale_ruRU.lua`: ключи `sec_autoaccept`, `aa_*_label/tip`; обновлён `description`.
- Синтаксис проверен (luaparser OK).

## 2026-12-29 — «Общая речь» → «Сказать»
- `Locale_ruRU.lua`: `ch_say_label` — метка канала say в секции «Каналы» заменена на
  «Сказать» (название источника в русском клиенте); tip без изменений.

## 2026-12-29 — опция «Пропускать автоприём во время очереди/заявки LFG»
- `EllesmereUIAutoInvite.lua`: ключ db `skipLfgQueue` (default true, с нормализацией);
  в обработчике `PARTY_INVITE_REQUEST` — пропуск при активной заявке LFG через
  `C_LFGList.HasActiveEntryInfo()` (актуальный 12.x API вместо легаси GetLFGMode из Leatrix).
- `EUI_AutoInvite_Options.lua`: переключатель в секции «АВТОПРИЁМ ПРИГЛАШЕНИЙ».
- `Locale_ruRU.lua`: ключ `aa_skip_queue`.
- Синтаксис проверен (luaparser OK).

## 2026-12-28 — InMyGuild на C_GuildInfo.MemberExistsByName (+ fallback)
- `InMyGuild(name)` теперь сначала пробует `C_GuildInfo.MemberExistsByName` (O(1), docs 12.0),
  прогоняя NameVariants и pcall; при false/ошибке сползает на прежний обход ростера
  (вынесен в `GuildMemberViaRoster`). Логика и поведение наружу не изменились.
- Причина: находка из сверки wow-ui-source-12.0.0; fallback оставлен, т.к. свежесть
  GUILD_ROSTER_UPDATE для MemberExistsByName не подтверждена.
