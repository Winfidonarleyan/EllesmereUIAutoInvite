-- ---  ---
--  Следит за чатом (общая речь, гильдия, входящие шёпоты) и автоматически
--  приглашает в группу игроков, напечатавших заданное ключевое слово.
--
--  Партия/рейд СОЗНАТЕЛЬНО не отслеживаются: писать туда могут только
--  участники вашей же группы, а уже состоящего в группе пригласить нельзя
--  (см. EVENT_TO_CHANNEL).
--
--  Настройки — страница EllesmereUI -> "Auto Invite" (EUI_AutoInvite_Options.lua);
--  сохранение через EUILite.NewDB внутрь общего профиля EllesmereUIDB, поэтому
--  настройки переносит механизм профилей ядра. Чистый старт, без миграций;
--  slash-команды нет.
-- ---  ---
local addonName = "EllesmereUIAutoInvite"

--  Ядро загружается первым (## Dependencies: EllesmereUI) — Lite гарантированно на месте.
local Lite = EllesmereUI and EllesmereUI.Lite
if not Lite then return end

--  Формат EUILite.NewDB: настройки лежат в defaults.profile и копятся в профиле ядра.
--  Статичный список ключевых слов: слова-триггеры заданы разработчиком и не
--  вводятся игроком. В настройках каждое слово — переключатель (вкл/выкл).
local PRESET_KEYWORDS = { "+", "пати" }

local DEFAULTS = {
    profile = {
        enabled       = true,
        --  Состояние каждого пресет-слова; при пустом профиле включён только «+».
        keywordStates = { ["+"] = true },
        --  Партия/рейд исключены: их сообщения приходят только от участников
        --  вашей группы (пригласить нельзя). Крик и кастомные/мировые каналы
        --  убраны по решению пользователя — остались бы say/guild/whisper.
        channels   = {
            say     = false,
            guild   = false,
            whisper = true,  -- по умолчанию только входящие личные сообщения
        },
        --  Подтверждение перед приглашением — отдельно для каждой категории игрока.
        confirmFriends = false,
        confirmGuild   = false,
        confirmOthers  = false,
        --  Анти-спам: одно срабатывание по игроку раз в N секунд.
        dedupEnabled = true,
        dedupSeconds = 5,
    }
}

local addon = Lite.NewAddon(addonName)
addon.db = Lite.NewDB(addonName .. "DB", DEFAULTS)
local db = addon.db.profile

--  Профиль, созданный до ввода переключателей, может не содержать keywordStates —
--  включаем дефолт («+»), чтобы автоприглашение сразу работало.
if type(db.keywordStates) ~= "table" then
    db.keywordStates = { ["+"] = true }
end

--  Нормализация настроек анти-спама для старых профилей.
if type(db.dedupEnabled) ~= "boolean" then db.dedupEnabled = true end
local n = tonumber(db.dedupSeconds)
if not n or n < 1 or n > 60 then db.dedupSeconds = 5 end

--  Secret-проверка из 12.x: кэшируем один раз, чтобы в обработчике чата не
--  гуглить глобалы и не повторять nil-check на каждое сообщение.
local isSecret = issecretvalue or function() return false end

local function Log(msg)
    print("|cff0cd29fEllesmereUI Auto Invite|r " .. msg)
end
-- ---  ---
local function Trim(s)
    return (tostring(s):gsub("^%s+", ""):gsub("%s+$", ""))
end

--  Единый источник списка слов — используется и логикой, и окном настроек.
addon.PresetKeywords = PRESET_KEYWORDS

--  Кэш активных слов (включая pre-lowercase варианты для сравнения).
--  Пересобирается лениво только после смены переключателей (Options зовёт
--  InvalidateKeywordCache), поэтому в обработчике чата таблица на каждое
--  сообщение не аллоцируется.
local activeWords    -- оригинальный регистр; индексы совпадают с activeLower
local activeLower    -- pre-lowercase варианты для быстрого сравнения
local keywordsDirty = true

function addon.InvalidateKeywordCache()
    keywordsDirty = true
end

local function GetActiveKeywords()
    if keywordsDirty then
        local words, lowers = {}, {}
        for _, w in ipairs(PRESET_KEYWORDS) do
            if db.keywordStates and db.keywordStates[w] == true then
                words[#words + 1] = w
                lowers[#lowers + 1] = w:lower()
            end
        end
        activeWords, activeLower, keywordsDirty = words, lowers, false
    end
    return activeWords, activeLower
end

--  Всё сообщение должно совпадать с ключевым словом ЦЕЛИКОМ (без учёта
--  регистра). «+++» не сработает для слова «+».
local function MatchKeyword(msg)
    local m = Trim(msg):lower()
    if m == "" then return nil end
    for i, kw in ipairs(activeLower) do
        if kw == m then return activeWords[i] end
    end
    return nil
end
-- ---  ---
--  В событиях чата автор может иметь вид «Имя-Сервер» (кросс-реалм), а
--  UnitName возвращает просто имя. Имена персонажей не содержат дефисов,
--  поэтому сравниваем часть до первого дефиса (регистр не важен).
local function NamesMatch(a, b)
    if not a or not b then return false end
    local la = a:lower():match("^([^-]+)")
    local lb = b:lower():match("^([^-]+)")
    return (la ~= nil and la == lb) or false
end

--  В рейде участники живут на unitId raid1..raid40, в группе — party1..party4
--  («player» отфильтрован раньше по своему имени). UnitExists отсекает пустые
--  слоты; легаси GetRaidRosterInfo/GetNumGroupMembers не используем.
local function UnitInMyGroup(name)
    if IsInRaid() then
        for i = 1, 40 do
            local unit = "raid" .. i
            if UnitExists(unit) and NamesMatch(UnitName(unit), name) then return true end
        end
    else
        for i = 1, 4 do
            local unit = "party" .. i
            if UnitExists(unit) and NamesMatch(UnitName(unit), name) then return true end
        end
    end
    return false
end
-- ---  ---
local function NameVariants(name)
    local out = { name }
    local short = name:match("^([^-]+)")
    if short and short ~= name then
        table.insert(out, short)
    end
    return out
end

--  GetFriendInfo есть на всех версиях клиента — индексный обход списка
--  (старый fallback) удалён как недостижимый.
local function IsFriendByName(name)
    if type(C_FriendList) ~= "table"
            or type(C_FriendList.GetFriendInfo) ~= "function" then
        return false
    end
    for _, n in ipairs(NameVariants(name)) do
        local ok, info = pcall(C_FriendList.GetFriendInfo, n)
        if ok and info ~= nil then return true end
    end
    return false
end

--  Быстрый путь: C_GuildInfo.MemberExistsByName(name) -> bool (документирован
--  в API-определениях 12.0, O(1), без обхода ростера). Нюансы:
--   • регистр/серверный суффикс неизвестны — прогоняем NameVariants;
--   • не выяснено, требует ли актуального GUILD_ROSTER_UPDATE, поэтому
--     false НЕ считается окончательным: при pcall-ошибке или false сползаем
--     на прежний обход ростера (GetGuildRosterInfo жив в 12.0 — проверено
--     по wow-ui-source-12.0.0).
local function GuildMemberViaRoster(name)
    if type(GetNumGuildMembers) ~= "function"
            or type(GetGuildRosterInfo) ~= "function" then
        return false
    end
    --  Размер ростера считаем один раз; сравнение — без учёта регистра,
    --  как в друзьях и группе (имя из чата может иметь иной регистр).
    local total = tonumber((GetNumGuildMembers())) or 0
    for _, n in ipairs(NameVariants(name)) do
        local want = n:lower()
        for i = 1, total do
            local fullName = GetGuildRosterInfo(i)
            if fullName and fullName:lower() == want then return true end
        end
    end
    return false
end

local function InMyGuild(name)
    if type(IsInGuild) ~= "function" or not IsInGuild() then return false end

    local ci = _G.C_GuildInfo
    if type(ci) == "table" and type(ci.MemberExistsByName) == "function" then
        for _, n in ipairs(NameVariants(name)) do
            local ok, exists = pcall(ci.MemberExistsByName, n)
            if ok and exists == true then return true end
        end
    end

    --  Fallback: MemberExistsByName может не знать свежий ростер (или
    --  отличаться по регистру) — проверяем обходом.
    return GuildMemberViaRoster(name)
end

local function ClassifyPlayer(name)
    if IsFriendByName(name) then return "friend" end
    if InMyGuild(name) then return "guild" end
    return "other"
end

--  Можно ли звать в группу: соло — всегда; в группе — только лидер/офицер.
local function CanSendInvites()
    if GetNumGroupMembers() > 0 or IsInRaid() then
        if C_PartyInfo and C_PartyInfo.CanInvite then
            return C_PartyInfo.CanInvite()
        end
        return UnitIsGroupLeader("player") or UnitIsGroupAssistant("player")
    end
    return true
end

local function DoInvite(name)
    C_PartyInfo.InviteUnit(name)
end

local function AskInvite(name)
    --  Клиент 12.x: штатное окно подтверждения YES/NO (StaticPopupDialogs —
    --  удалённый API, fallback не нужен).
    local text = "Игрок напечатал ключевое слово. Пригласить |cffffffff" .. name .. "|r в группу?"
    StaticPopup_ShowGenericConfirmation(text, function() DoInvite(name) end)
end
-- ---  ---
--  Одно срабатывание по игроку раз в N секунд (настраивается, см. «Анти-спам»
--  в настройках). Иначе: двойное приглашение, пока первое ещё не принято,
--  или спам «группа полная» от повторяющегося слова.
local lastInvite = {}

--  Имя игрока кэшируем на первый вызов: в событиях чата оно не меняется.
local playerName
local function GetPlayerName()
    if not playerName then playerName = UnitName("player") end
    return playerName
end

local function WasRecentlyTriggered(name)
    if not db.dedupEnabled then return false end
    local window = db.dedupSeconds or 5
    local now = GetTime()
    if lastInvite[name] and (now - lastInvite[name]) < window then
        return true
    end
    --  Чистим старые записи, чтобы таблица не росла.
    for k, v in pairs(lastInvite) do
        if now - v >= window then lastInvite[k] = nil end
    end
    return false
end
-- ---  ---
--  В таблице нет PARTY/RAID (см. DEFAULTS.channels), а также YELL и
--  CHAT_MSG_CHANNEL — убраны по решению пользователя 28.12.
local EVENT_TO_CHANNEL = {
    CHAT_MSG_SAY         = "say",
    CHAT_MSG_GUILD       = "guild",
    CHAT_MSG_WHISPER     = "whisper", -- только ВХОДЯЩИЕ шёпоты
}

--  EUILite передаёт обработчику сигнатуру (addon, event, ...).
local function OnEvent(self, event, ...)
    if not db.enabled then return end

    local channelKey = EVENT_TO_CHANNEL[event]
    if not channelKey or not db.channels[channelKey] then return end

    --  Для всех перечисленных событий: 1-й аргумент — текст, 2-й — имя отправителя.
    local msg, author = ...
    if not msg or not author or author == "" then return end

    --  Секретные значения (из защищённых полей и т.п.) не трогаем:
    --  проверяем и текст, и имя отправителя — :lower() на secret-значении
    --  уронит обработчик события.
    if isSecret(msg) or isSecret(author) then return end

    --  Свои сообщения всегда игнорируются: группу с самим собой создать нельзя.
    if NamesMatch(GetPlayerName(), author) then return end

    local _, lowers = GetActiveKeywords()
    if #lowers == 0 then return end

    if not MatchKeyword(msg) then return end

    --  Отсевы сначала; отметку анти-спама ставим в самом конце (см. ниже):
    --  заблокированное событие не должно сжигать окно дедупа.
    if UnitInMyGroup(author) then return end

    --  Группа уже полная — не засыпаем сервер пустыми приглашениями.
    if C_PartyInfo and C_PartyInfo.IsPartyFull and C_PartyInfo.IsPartyFull() then
        Log("Группа уже полная — приглашение не отправлено.")
        return
    end

    --  В группе звать может только лидер/офицер.
    if not CanSendInvites() then return end

    --  Анти-спам: повторное совпадение по тому же игроку игнорируем. Отметка
    --  ставится здесь, перед приглашением/подтверждением, чтобы:
    --   1) заблокированное событие (полная группа, не лидер) не сжигало окно;
    --   2) второе быстрое сообщение не открывало второе окно подтверждения.
    if WasRecentlyTriggered(author) then return end
    lastInvite[author] = GetTime()

    --  Подтверждение перед приглашением настраивается отдельно для каждой категории.
    local category = ClassifyPlayer(author)
    local needConfirm
    if category == "friend" then
        needConfirm = db.confirmFriends
    elseif category == "guild" then
        needConfirm = db.confirmGuild
    else
        needConfirm = db.confirmOthers
    end

    if needConfirm then
        AskInvite(author)
    else
        DoInvite(author)
    end
end

for e in pairs(EVENT_TO_CHANNEL) do addon:RegisterEvent(e, OnEvent) end
