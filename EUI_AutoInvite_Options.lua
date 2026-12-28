-- ---  ---
--  Вся строка UI берётся из L (Locale_ruRU.lua) — здесь своих текстов нет.
--  Сетка настроек: виджеты W:DualRow / W:MultiToggle, как на других страницах.
-- ---  ---
--  EUI_AutoInvite_Options.lua
--  Страница "Auto Invite" для EllesmereUI.
--
--  Тексты UI живут в Locale_ruRU.lua (таблица L); здесь они
--  только используются. Отсутствующий ключ возвращает
--  "MISSING:<key>" — удобно для отладки.
-- ---  ---
if _G._EllesmereUIAutoInviteOptionsLoaded then return end
_G._EllesmereUIAutoInviteOptionsLoaded = true

local EllesmereUI = _G.EllesmereUI

--  Ссылка на таблицу локализации (Locale_ruRU.lua грузится раньше по TOC).
--  Fallback-индекс: неизвестный ключ не падает, а виден в UI как MISSING:<key>.
local LOCALE_SRC = _G.EllesmereUIAutoInviteLoc or {}
local L = setmetatable({}, { __index = function(_, k)
    return LOCALE_SRC[k] or ("MISSING:" .. tostring(k))
end })

-- ---  ---
--  Перевод заголовка модуля («Auto Invite» в сайдбаре/шапке) делает каталог
--  ядра — он рендерит title через EllesmereUI.L(). Ключа в оригинальном
--  Locales/ruRU.lua нет, а игрок копирует только эту папку модуля.
--  Дописываем ключ в таблицу каталога ruRU по ссылке (через публичный
--  RegisterLocale), не редактируя файлы ядра. Мутируется та же таблица, на
--  которую ссылается activeCatalog, поэтому работает и после активации.
if GetLocale() == "ruRU" and EllesmereUI and EllesmereUI.RegisterLocale then
    local catalog = EllesmereUI.RegisterLocale("ruRU")
    if type(catalog) == "table" then
        catalog["Auto Invite"] = "Автоприглашение"
    end
end

EllesmereUI._deferredInits[#EllesmereUI._deferredInits + 1] = function()

do

    if not EllesmereUI or not EllesmereUI.RegisterModule then return end
    local PP = EllesmereUI.PanelPP

    --  Объект аддона и его настройки лежат в общем профиле ядра.
    local AIK = EllesmereUI.Lite and EllesmereUI.Lite.GetAddon("EllesmereUIAutoInvite", true)
    if not AIK or not AIK.db then return end
    local db = AIK.db.profile

    local PAGE_AUTOINVITE = "Auto Invite"
-- ---  ---
    local function BuildPage(pageName, parent, yOffset)
        if pageName ~= PAGE_AUTOINVITE then return 0 end

        local W = EllesmereUI.Widgets
        local y = yOffset
        local _, h
-- ---  ---
        _, h = W:SectionHeader(parent, L.sec_enable, y)
        y = y - h
        _, h = W:Toggle(parent, L.toggle_enabled, y,
            function() return db.enabled and true or false end,
            function(v) db.enabled = v end)
        y = y - h
-- ---  ---
        --  Сетка две колонки — виджет W:DualRow, как в QoL («Поиск группы»):
        --  единый стиль со всеми страницами EllesmereUI (зебра-строки на всю
        --  ширину, центральный разделитель, переключатели справа). Нечётное
        --  число пунктов добивается пустой половиной { type = "spacer" }.
-- ---  ---
        local function ToggleCfg(e)
            return {
                type     = "toggle",
                text     = e.label,
                tooltip  = e.tip,
                getValue = e.get,
                setValue = e.set,
            }
        end

        local function LayDualRows(topY, entries)
            local consumed = 0
            for i = 1, #entries, 2 do
                local rightCfg = entries[i + 1] and ToggleCfg(entries[i + 1]) or { type = "spacer" }
                _, h = W:DualRow(parent, topY - consumed, ToggleCfg(entries[i]), rightCfg)
                consumed = consumed + (h or 50)
            end
            return consumed
        end
-- ---  ---
        --  Каналы. Партии/рейда нет намеренно (пищущие уже в вашей группе),
--  крик и зональные/мировые каналы убраны по решению пользователя.

--  EllesmereUIAutoInvite.lua).
-- ---  ---
        _, h = W:SectionHeader(parent, L.sec_channels, y)
        y = y - h
        local CHANNEL_ROWS = {
            { "say",     L.ch_say_label,     L.ch_say_tip     },
            { "guild",   L.ch_guild_label,   L.ch_guild_tip   },
            { "whisper", L.ch_whisper_label, L.ch_whisper_tip },
        }
        do
            local entries = {}
            for _, c in ipairs(CHANNEL_ROWS) do
                local key, label, tip = c[1], c[2], c[3]
                table.insert(entries, {
                    label = label,
                    tip   = tip,
                    get   = function() return db.channels[key] == true end,
                    set   = function(v) db.channels[key] = v end,
                })
            end
            y = y - LayDualRows(y, entries)
        end
-- ---  ---
        --  Подтверждение перед приглашением (та же сетка 2×N: три ячейки —
        --  две в первой строке, одна во второй)
-- ---  ---
        _, h = W:SectionHeader(parent, L.sec_confirm, y)
        y = y - h
        local CONFIRM_ROWS = {
            { "confirmFriends", L.cf_friends_label, L.cf_friends_tip },
            { "confirmGuild",   L.cf_guild_label,   L.cf_guild_tip   },
            { "confirmOthers",  L.cf_others_label,  L.cf_others_tip  },
        }
        do
            local entries = {}
            for _, c in ipairs(CONFIRM_ROWS) do
                local key, label, tip = c[1], c[2], c[3]
                table.insert(entries, {
                    label = label,
                    tip   = tip,
                    get   = function() return db[key] == true end,
                    set   = function(v) db[key] = v end,
                })
            end
            y = y - LayDualRows(y, entries)
        end
-- ---  ---
        --  Автоприём входящих приглашений в группу (та же сетка 2×N и те же
        --  категории игроков, что и у «подтверждения перед приглашением»).
-- ---  ---
        _, h = W:SectionHeader(parent, L.sec_autoaccept, y)
        y = y - h
        local AUTOACCEPT_ROWS = {
            { "autoAcceptFriends", L.aa_friends_label, L.aa_friends_tip },
            { "autoAcceptGuild",   L.aa_guild_label,   L.aa_guild_tip   },
            { "autoAcceptOthers",  L.aa_others_label,  L.aa_others_tip  },
        }
        do
            local entries = {}
            for _, c in ipairs(AUTOACCEPT_ROWS) do
                local key, label, tip = c[1], c[2], c[3]
                table.insert(entries, {
                    label = label,
                    tip   = tip,
                    get   = function() return db[key] == true end,
                    set   = function(v) db[key] = v and true or false end,
                })
            end
            y = y - LayDualRows(y, entries)
        end
        _, h = W:Toggle(parent, L.aa_skip_queue, y,
            function() return db.skipLfgQueue and true or false end,
            function(v) db.skipLfgQueue = v end)
        y = y - h
-- ---  ---
        _, h = W:SectionHeader(parent, L.sec_antispam, y)
        y = y - h
        _, h = W:Toggle(parent, L.anti_toggle, y,
            function() return db.dedupEnabled and true or false end,
            function(v) db.dedupEnabled = v end)
        y = y - h
        _, h = W:Slider(parent, L.anti_slider, y, 1, 60, 1,
            function() return db.dedupSeconds or 5 end,
            function(v) db.dedupSeconds = v end,
            L.anti_slider_tip)
        y = y - h
-- ---  ---
        --  Ключевые слова — статичный список переключателей (та же сетка
        --  W:DualRow, что и выше): слова задаёт автор аддона, игрок лишь
        --  включает/выключает, по какому слову срабатывает приглашение.
-- ---  ---
        _, h = W:SectionHeader(parent, L.sec_keywords, y)
        y = y - h
        do
            local entries = {}
            for _, word in ipairs(AIK.PresetKeywords) do
                table.insert(entries, {
                    label = word,
                    tip   = L.kw_tip:format(word),
                    get   = function() return db.keywordStates[word] == true end,
                    set   = function(v)
                        db.keywordStates[word] = v and true or false
                        --  Кэш активных слов в модуле должен пересобраться.
                        if AIK.InvalidateKeywordCache then AIK.InvalidateKeywordCache() end
                    end,
                })
            end
            y = y - LayDualRows(y, entries)
        end
-- ---  ---
        --  Режим отладки: каждый пропуск/срабатывание модуля пишется в чат.
-- ---  ---
        _, h = W:SectionHeader(parent, L.sec_debug, y)
        y = y - h
        _, h = W:Toggle(parent, L.debug_toggle, y,
            function() return db.debugMode and true or false end,
            function(v) db.debugMode = v end,
            L.debug_tip)
        y = y - h

        return math.abs(y)
    end
-- ---  ---
    EllesmereUI:RegisterModule("EllesmereUIAutoInvite", {
        --  English identity: sidebar/header lookups and the roster match use it;
        --  для ruRU заголовок переводится дописанным ключом в каталоге ядра
        --  (см. рантайм-дописку L["Auto Invite"] = "Автоприглашение" выше).
        title       = "Auto Invite", -- англ. identity-ключ; каталог ядра (дописан выше)
        description = L.description,
        pages       = { PAGE_AUTOINVITE },
        buildPage   = BuildPage,
        onReset     = function()
            --  Возврат настроек модуля к дефолтам (wipe in place: ссылка db остаётся живой).
            AIK.db:ResetProfile()
            --  Профиль сброшен к дефолтам — пересобираем кэш активных слов.
            if AIK.InvalidateKeywordCache then AIK.InvalidateKeywordCache() end
            EllesmereUI:SelectPage(PAGE_AUTOINVITE)
        end,
    })
end  -- end do block
end  -- end deferred init
