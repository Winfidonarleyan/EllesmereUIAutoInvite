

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
