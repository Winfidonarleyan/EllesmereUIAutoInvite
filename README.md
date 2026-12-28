# EllesmereUI Auto Invite

Автоматически приглашает в группу игроков, напечатавших заданное ключевое слово в чате.

[![WoW Version](https://img.shields.io/badge/WoW-12.0-brightgreen)](https://www.wowhead.com/news/warlords-of-draenor-patch-1200-notes-346587)
[![License](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

---

## 📋 О проекте

Данный аддон для **EllesmereUI** автоматически приглашает в группу игроков, которые написали настроенное ключевое слово в чате. Работает с несколькими типами каналов и имеет систему анти-спам защиты.

## ✨ Возможности

### Основные функции
- ✅ **Ключевые слова** — настрой несколько слов через запятую
- 📢 **多渠道（multi-channel support）**：
  - Общая речь (SAY)
  - Партия (PARTY)  
  - Гильдия (GUILD)
  - Рейд (RAID)
  - Шёпот (WHISPER) — входящие сообщения
- 🔒 **Анти-спам** — интервал повторного срабатывания настраивается (1–60 сек)
- 🛡️ **Подтверждение приглашения** — выборочно для:
  - Друзей
  - Членов гильдии
  - Остальных игроков

### Технические особенности
- ⚡ **Эффективность**: O(1)-проверка членства в гильдии через `C_GuildInfo.MemberExistsByName` (с fallback на обход ростера)
- 🎯 **Точность**: сравнение имён без учёта регистра и серверных суффиксов
- 🔄 **Обновления кэша**: ключевые слова и имя игрока кешируются для снижения аллокаций

---

## 📦 Установка

1. Скачайте [последний релиз](https://github.com/Winfidonarleyan/EllesmereUIAutoInvite/releases)
2. Распакуйте в папку `Interface/AddOns/` вашего World of Warcraft:
   ```
   WoW/_retail_/Interface/AddOns/EllesmereUIAutoInvite/
   ```
3. Перезагрузите интерфейс или перезапустите игру
4. Убедитесь, что установлен основной аддон [EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui)

**Важно:** Аддон работает только на **русском клиенте WoW** (локализация enUS отсутствует сознательно).

---

## ⚙️ Настройка

После установки:

1. Откройте меню EllesmereUI (`/emi` или через иконку на миникарте)
2. Перейдите в раздел **«Оформление аддонов» → «Auto Invite»**
3. Настройте:
   - Включение автоприглашения
   - Каналы мониторинга (по умолчанию включён шёпот)
   - Ключевые слова (через запятую)
   - Анти-спам интервал
   - Типы подтверждения

---

## 📸 Скриншоты

*(Позже добавьте сюда)*

---

## 🛠️ Разработка

### Требования
- Lua 5.1+ ( WoW API )
-ellesmereui Core v7.8+

### Структура проекта
```
EllesmereUIAutoInvite/
├── EllesmereUIAutoInvite.lua    # Ядро модуля
├── EUI_AutoInvite_Options.lua   # UI настроек  
├── Locale_ruRU.lua              # Локализация RU
├── README.md                    # Этот файл
└── CHANGELOG.md                 # История изменений
```

### Тестирование
Синтаксис всех файлов проверяется автоматически.API сверены с официальным исходником Blizzard UI 12.0.0 (`wow-ui-source-12.0.0`).

---

## 📝 Лицензия

MIT License — см. файл [LICENSE](LICENSE)

---

## 🔗 Ссылки

- [Репозиторий GitHub](https://github.com/Winfidonarleyan/EllesmereUIAutoInvite)
- [EllesmereUI Core](https://www.curseforge.com/wow/addons/ellesmereui)
- [Проблемы / Issues](https://github.com/Winfidonarleyan/EllesmereUIAutoInvite/issues)

---

## 👤 Автор

**Winfidonarleyan** ([@Winfidonarleyan](https://github.com/Winfidonarleyan))

Почта: dowlandtop@yandex.com

---

*Этот аддон создан для улучшения игрового опыта в сообществе русскоязычных игроков WoW.*
