

---

## От 2026-12-28: лицензия MIT
`license.txt` модуля заменён с кастомного «all rights reserved» на **MIT License**
по просьбе пользователя. Права копирайта: `Copyright (c) 2026 EllesmereUI Auto Invite contributors`.
Лицензии ядра EllesmereUI (`EllesmereUI/license.txt`, `Addons_Midnight/...` — read-only reference)
не тронуты: там действует оригинальная кастомная лицензия авторов ядра
(https://github.com/EllesmereGaming/EllesmereUI/blob/main/license.txt).

---

## Ревизия от 2026-12-28 (№2): сверка API по официальному исходнику WoW UI 12.0.0

В проект добавлена папка **wow-ui-source-12.0.0** — официальный исходник интерфейса Blizzard
(репо wow-ui-source, билд **12.0.0.65614**, live): все 308 аддонов Blizzard + каталог
`Blizzard_APIDocumentationGenerated` (машиночитаемые определения API). Это authoritative-источник:
проверять «жив ли API» теперь можно по нему, а не гадать.

### Подтверждено по исходнику (наш модуль использует корректно):

| Что | Статус | Доказательство в исходнике |
|---|---|---|
| `C_PartyInfo.InviteUnit(name)` | ✅ есть в docs, актуален | PartyInfoDocumentation.lua:316 |
| `C_PartyInfo.IsPartyFull([category])` | ✅ есть в docs + используется | FriendsFrame.lua:2654, UnitPopupUtils.lua:87 |
| `IsInRaid()` | ✅ жив (нет в docs, но активно используется) | FriendsFrame.lua:482 и ещё 8 аддонов |
| `GetNumGroupMembers()` | ✅ жив | CompactRaidFrameContainer/Manager, Calendar, LFGFrame — десятки вызовов в Mainline |
| `GetRaidRosterInfo(i)` | ✅ жив | CompactRaidFrameContainer.lua:335,410 (наш баг был только в отсутствии индекса) |
| Обход `"raid"..i` через UnitExists | ✅ ровно то, что делает Blizzard | CompactRaidFrameContainer.lua:20-22 (`self.units = "raid"..i`, MAX_RAID_MEMBERS) — паттерн нашей правки подтверждён 1:1 |
| `GetNumGuildMembers()` / `GetGuildRosterInfo(i)` | ✅ живы (не удалены, несмотря на отсутствие в docs) | Calendar/Mainline; StaticPopup_Game/GameDialogDefs.lua:1813 (сигнатура прежняя, 10 return-ов) |
| `C_FriendList.GetFriendInfo(name)` | ✅ есть в docs, принимает имя | FriendListDocumentation.lua:91 (`name: cstring`) |
| `UnitIsGroupLeader/Assistant` | ✅ живы | ChatFrameBase/SlashCommands.lua |

### Важные наблюдения

1. **Отсутствие функции в Blizzard_APIDocumentationGenerated ≠ удаление.** Документация покрывает
   не все legacy-глобалы (там нет ни IsInRaid, ни GetNumGroupMembers), но сами они работают и
   используются Blizzard. Проверка «живости» — только по фактическим вызовам в коде аддонов.
2. **Найдена moderna альтернатива для InMyGuild:** `C_GuildInfo.MemberExistsByName(name) -> bool`
   (GuildInfoDocumentation.lua:183, O(1), имя cstring). Текущая реализация через обход ростера
   оставлена как есть (GetRoster* живы, поведение проверено), но при желании InMyGuild можно
   сократить до одного вызова. Нюанс: не выяснено, требует ли MemberExistsByName актуального
   GUILD_ROSTER_UPDATE — если менять, добавлять fallback на обход.
3. `IsGuildMember(guid)` существует, но принимает GUID/UnitToken — из chat-событий у нас только
   имя отправителя, поэтому для нашего случая не применим.
4. Глобальные константы Blizzard: `MAX_RAID_MEMBERS`, `MAX_RAID_GROUPS = 8` (Midnight: рейд до
   8 групп). В нашем обходе жёстко зашит лимит 40 с защитой UnitExists — безопасно, но при желании
   можно заменить на `MAX_RAID_MEMBERS`.
5. Статусы «удалён ли GetGuildRosterSelection» не проверялись — в модуле не используется.

**Вывод:** ни одной из функций, используемых EllesmereUIAutoInvite, в 12.0 не удалено; все спорные
API перепроверены по живому коду Blizzard, а обход рейд-слотов совпадает с внутренним подходом
CompactRaidFrames. Правки кода по итогам сверки не потребовались (кроме опциональных упрощений выше).

### После правки (применена находка №2 из сверки):
- `InMyGuild` → быстрый путь `C_GuildInfo.MemberExistsByName` (O(1)) + fallback на обход
  ростера (`GuildMemberViaRoster`). Регистр и "Name-Server" перекрываются NameVariants,
  ошибки прячет pcall. Ожидаемый эффект: в гильдиях с большим ростером проверка члена
  гильдии перестаёт быть O(N×V). Синтаксис проверен (luaparser OK).

### 2026-12-28 — наведение порядка с копиями ядра
- Было три копии EllesmereUI: `Addons_Midnight/EllesmereUI/` (референс, read-only),
  `./EllesmereUI/` (рабочая копия с интеграцией Auto Invite в `EllesmereUI.lua`:
  регистрация модуля, автозагрузка, SYNC-исключения + ключ ruRU «Автоприглашение», бэкап
  `EllesmereUI.lua.bak_pre_autoinvite`) и `./EllesmereUI_Working/` (копия только с ключом
  перевода, без интеграции).
- Решение пользователя — **вариант 2**: эталоном оставить `./EllesmereUI/`,
  `EllesmereUI_Working/` удалена.
- Правило: правки ядра для Auto Invite делаются только в `./EllesmereUI/`
  (когда задача требует правок ядра и согласована); `Addons_Midnight/EllesmereUI/` — по-прежнему
  read-only референс оригинала.
- Напоминание: эталон содержит интеграцию Auto Invite; если игровая папка AddOns грузит
  другую копию, нужно копировать туда файлы из `./EllesmereUI/` (включая Locales/ruRU.lua).
- ⚠️ Уточнение от пользователя (декабрь 2026): он **всегда деплоит, копируя только папку
  `EllesmereUIAutoInvite/`** — ядро в игре остаётся нетронутым. Значит правки ключей
  в `./EllesmereUI/Locales/ruRU.lua` до игры не доезжают → заголовок модуля оставался
  английским (это и был механизм «забыл скопировать файл»).
- ✅ Решение (вариант 1, согласовано): рантайм-дописка ключа в самом модуле —
  `EUI_AutoInvite_Options.lua` перед RegisterModule вызывает публичный
  `EllesmereUI.RegisterLocale("ruRU")` и мутирует возвращённую таблицу каталога
  (`catalog["Auto Invite"] = "Автоприглашение"`). Файлы ядра не редактируются;
  activeCatalog ссылается на ту же таблицу, поэтому ключ виден и после активации.
  Хак был удалён раньше (когда была копия ядра) — возвращён как единственный
  способ работать с workflow «копирую только модуль». Синтаксис: luaparser OK.

### 2026-12-28 — новый блок «Автоприём приглашений» (auto-accept входящих инвайтов)
- Задача: по аналогии с «Подтверждением перед приглашением» — блок переключателей
  (Друзья / Члены гильдии / Остальные), определяющий, от кого **входящие** приглашения в
  группу принимаются автоматически.
- Реализация в `EllesmereUIAutoInvite.lua`: событие `PARTY_INVITE_REQUEST`
  (arg1 — имя пригласившего; сверено с UIParent и Blizzard_StaticPopup). Категории
  определяются существующим `ClassifyPlayer` (friend/guild/other → ключи db
  `autoAcceptFriends/autoAcceptGuild/autoAcceptOthers`; defaults: true/true/false,
  нормализация для старых профилей добавлена).
- ⚠️ Важная находка по API (Blizzard_StaticPopup_Game/GameDialogDefs.lua): у окна
  `PARTY_INVITE` в `OnHide` вызывается `DeclineGroup()`, если не было нажатия кнопок.
  Прямой `AcceptGroup()` во время показанного окна привёл бы при скрытии к «Decline» и
  вылету из группы. Решение — эмуляция клика ACCEPT: `StaticPopup_OnClick(dialog, 1)`
  (глобальная функция Blizzard_StaticPopup), она вызывает OnAccept (AcceptGroup +
  inviteAccepted = 1) и корректно скрывает окно. Поиск окна — `StaticPopup_FindVisible("PARTY_INVITE")`;
  событие приходит до/после показа окна UIParent (порядок обработчиков не гарантирован),
  поэтому опрос с шагом 0.05 c через C_Timer.After, до ~2 секунд.
- Отсеки: LFG-инвайты с ролями (tank/heal/damage в аргументах — своё окно у Blizzard),
  secret-значения (isSecret), игрок уже в группе (GetNumGroupMembers() > 0), мастер-тумблер
  `db.enabled`.
- UI: секция «АВТОПРИЁМ ПРИГЛАШЕНИЙ» после блока подтверждения, та же сетка W:DualRow;
  строки локализации `sec_autoaccept`, `aa_*_label/tip` в `Locale_ruRU.lua` (и обновлён
  `description`). Синтаксис всех трёх файлов проверен (luaparser OK).

### 2026-12-29 — дебаг-режим (минимальный вариант, по выбору пользователя)
- Реализован переключатель `db.debugMode` (default false) и лог-функция
  `DebugLog(status, msg)`: при включении каждое решение модуля пишется в чат
  с префиксом `[EUI-AI]` и цветом по статусу — OK ✅ / SKIP ❌ / WARN ⚠️.
  Категории игроков в логах помечаются коротко через `CatLabel` (друг/гильдия/остальные).
- Точки логирования (только решения, не поток событий):
  • чат: своё сообщение / игрок уже в группе / группа полная / нет прав /
    анти-спам / сработало ключевое слово (с категорией) / приглашение отправлено /
    ожидание подтверждения;
  • PARTY_INVITE_REQUEST: LFG-роли / secret / уже в группе / активная заявка LFG /
    категория с выключенным автоприёмом / автоприём с категорией.
- ⚠️ Грабли Lua, пойманные при верификации: первая версия разместила `DebugLog`
  выше существующей `local function Log` — в Lua замыкание связалось бы с
  глобальным nil (Log как локальная ещё не объявлена), и каждый DebugLog
  упал бы при включённом дебаге. Определение `Log` перенесено выше `DebugLog`.
  Правило на будущее: в этом файле локальные функции объявляются до мест
  использования; порядок проверять при добавлении новых cross-function вызовов.
- UI: секция «ДЕБАГ» (`sec_debug`) после «Ключевых слов», одиночный W:Toggle
  (`debug_toggle`/`debug_tip`); ключи добавлены в `Locale_ruRU.lua`.
- Синтаксис: luaparser OK (все три файла).

### 2026-12-29 — переименование «Дебаг» в «Отладка»
- По решению пользователя UI-тексты переведены на русское название:
  секция «ОТЛАДКА», переключатель «Режим отладки».
- Технические имена не тронуты (ключ db `debugMode`, ключи локали
  `sec_debug`/`debug_toggle`, префикс `[EUI-AI]`) — сохранённые профили
  и уже написанные логи остаются совместимыми; переименование только
  пользовательское.

### 2026-12-28 — сравнение с Leatrix_Plus (референс, без правок кода)
- Изучен `Addons_Midnight/Leatrix_Plus/Leatrix_Plus.lua`, блок «Party from friends»:
  `PARTY_INVITE_REQUEST` → GUID пригласившего (6-й аргумент) → FriendCheck (имя+GUID,
  обход списка + `C_FriendList.ShowFriends()`, плюс BNet-друзья) → `AcceptGroup()` и
  ручной обход `StaticPopup_ForEachShownDialog`: `self.inviteAccepted = 1; StaticPopup_Hide(...)`
  — тот же обход OnHide/DeclineGroup, что и у нас, но через флаг вместо эмуляции клика.
  Доп.guards: IsInLFGQueue; клик Confirm-кнопки QuestSessionManager для квест-сессий.
- Выводы/потенциальные улучшения (не сделано): докликивать диалог квест-сессии
  (`QuestSessionManager.ConfirmInviteToGroupReceivedDialog`), пропускать автоприём в
  LFG-очереди, GUID-сверка друзей. `PARTY_INVITE_XREALM` в 12.0 нет — легаси-ветка Leatrix
  (кросс-реалм в Midnight — флаг isXRealm в том же окне PARTY_INVITE).

### 2026-12-29 — опция «Пропускать автоприём во время очереди/заявки LFG»
- Реализован перенятый у Leatrix guard: при активной заявке/очереди LFG входящие
  приглашения не принимаются автоматически (принятая группа прервала бы поиск).
- API: вместо легаси `GetLFGMode(...)` (Leatrix) использован актуальный 12.x
  `C_LFGList.HasActiveEntryInfo()` — им сам Blizzard пользуется в LFGList.lua/LFDFrame.lua
  для определения «игрок состоит в заявке». Вызов защищён проверками на наличие API.
- Ключ db: `skipLfgQueue` (default true) + нормализация для старых профилей.
  Проверка стоит после отсека «уже в группе», до CategoryPlayer/автоприёма.
- UI: одиночный W:Toggle в секции «АВТОПРИЁМ ПРИГЛАШЕНИЙ» под сеткой категорий;
  ключ локали `aa_skip_queue`.
- Синтаксис: luaparser OK (все три файла).
