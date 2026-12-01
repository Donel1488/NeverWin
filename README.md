# NeverWin 2.5W

Дата релиза: **1 декабря 2026**  
Steam Workshop: https://steamcommunity.com/sharedfiles/filedetails/?id=3736322373  
Лицензия: **GNU GPL-3.0** ([LICENSE](LICENSE))

Открытый исходный код аддона **NeverWin 2.5W — New Year** для Garry's Mod — точный снимок актуального релиза из Steam Workshop.

> **English overview:** Open-source release of **NeverWin 2.5W (New Year)** for Garry's Mod, matching live Steam Workshop item `3736322373`. Features a studio sidebar UI with the Neverwin Dark Navy theme (`#7`), universal inline keybind & value-override popups, Freestanding Anti-Aim, Shot Chams / Hit Capsule, Glow Rim & Overlay Chams, Soul particles, Auto Peek Tether, Floating graph KZ speedometer, Penetration & target dot, Custom Scope Overlay & Removals, Min Damage / Hit Chance overrides, fixed Double Tap / Autofire / instant Auto Scope & `dm_*` chams, optional New Year winter effects, EN/RU localization & search, and validated JSON / `NW1:` configs.

---

## Установка

1. Скопируйте содержимое репозитория в `garrysmod/addons/neverwin` (или клонируйте туда).
2. Перезапустите игру или локальный сервер.
3. Откройте меню консольной командой `neverwin` или клавишей **`Insert`**.

> **Чистый старт:** при запуске игры конфиги не загружаются автоматически. Игровые настройки и бинды сбрасываются к значениям по умолчанию, а язык интерфейса, тема и размер меню, бинд открытия меню и настройка показа списка обновлений сохраняются между сессиями.

---

## Основные возможности версии 2.5W

- **Интерфейс и бинды:**
  - Новый **студийный макет меню**: полноразмерный сайдбар с категориями и карточкой профиля, логотип без обводки, верхняя панель с поиском и сохранением конфига в один клик, капсульные подвкладки, раскрытая по умолчанию карточка `Aimbot`, компактные строки с шестерёнкой `⚙` и палитрой (`Settings → Shape`), 7 тем оформления (включая **Neverwin `#7`** и **Winter**).
  - **Универсальные встроенные бинды и подмена значений** на любом переключателе, ползунке или списке (ПКМ или иконка клавиши): режимы **`TOGGLE` / `HOLD`**, задаваемое **New value** при активации, несколько биндов на одну настройку, тумблер **Show in Binds** и виджет `Keybinds`.
  - Два языка (**English / Русский**) с живым поиском по обоим языкам и ConVar, вкладка **Избранное (`★`)**, быстрый бинд **Panic / Clean screen**.
- **Rage & Shooting (Client-side):**
  - Клиентский **Silent Aim**, упреждение движущихся целей (`Aim prediction`), `Autofire`, `Triggerbot`, `Recoil control`, исправленный **Double Tap & Autofire** (без холостых выстрелов и застревания в анимации перезарядки).
  - Улучшенный **Auto Scope**: мгновенный выстрел на первом предсказанном тике прицела для CS:GO-снайперок (`SSG 08`, `AWP`, `SCAR-20`, `G3SG1`), сохранение быстрого ручного клика при выключенном `Autofire`, автоматический выход из мульти-зума при потере/убийстве цели, защита от ложного прицеливания на оружии без зума (включая `weapon_csgobase` при `sv_csgo_ironsight = 0` и варианты `Scopeless`).
  - **Hit Chance** (`32 / 64 / 128` лучей) + **Hit Chance override**, **Min damage** + **Min damage override** с биндами и индикаторами у прицела, клиентский **Rage-сканер** (`Center / 3 / 5` точек хитбоксов, `Fallback` / `Force body aim`).
  - **Freestanding Anti-Aim**, **Manual AA** (`Automatic`, `Left`, `Right`, `Back` с поддержкой `Jitter`, `Spinbot`, `Ghost` и безопасным сохранением угла для гранат), **Auto Stop** + **On-land auto stop**, **Auto Peek Tether & aura**, **Slow Walk**, **Auto grenade release** и **Fast ladder**.
- **ESP, мир и визуалы:**
  - **Shot chams (hit ghost) & Hit capsule**: затухающий 3D-слепок модели, неоновый скелет и капсула поражённой кости при попадании или убийстве.
  - Обновлённые **Chams**: `Glow Rim`, `Overlay rim glow` поверх стандартного скина (на игроках и оружии), `Ragdoll chams`, восходящие частицы душ (`Soul particles`), а также стабильная работа чамсов и 3D-визуалов на всех `dm_*`-картах.
  - **2D / 3D ESP**, `Dormant last known ESP` (до 30 с), хитбоксы, скелет, **Bullet tracers** (сплошные ленты, `Impact ring`), 3D-числа урона `Hit marker`, `Hitlog`, **Sound ESP** с кольцами перезарядки и выстрелов, событийные стрелки опасных гранат, траектории гранат, личные звуки попаданий `nw_hitsounds` (`WAV / MP3 / OGG`).
  - **Custom Scope Overlay** с градиентными линиями (`World → Crosshair`), **Penetration & target dot**, `Scope zoom scale`, `Instant scope`, `Show weapon in scope`, **Removals** (визуальная отдача, тряска, ослепление, дым, декали, постобработка, физика трупов), `Night mode / Bloom / Custom skybox / Fog / Weather`.
- **HUD и новогоднее оформление (`2.5W`):**
  - Новый режим спидометра **Floating graph** (`Misc → HUD`) с графом разгона, pre-speed, метками прыжков, WASD и `Strafe Sync %`; боевые индикаторы `Classic` и `Side pills`, `Spectators`, `Radar`, `Session & performance`.
  - Зимние фишки в `Settings → Theme → New Year`: тема `Winter` с инеем по углам, шапки на логотипе и ватермарке, снегопад в меню, 4-режимная гирлянда, ёлочка в сайдбаре, перетаскиваемый отсчёт до Нового года, праздничные звуки меню, `Ice Burst` и `Blizzard` для ауры и следа, а также опциональные морозное дыхание, снежные следы и иней на руках (выключены по умолчанию).

---

## Конфиги и резервное копирование

Конфиги сохраняются в `garrysmod/data/nw_configs/*.json`.
Имена файлов приводятся к нижнему регистру; допустимы латинские буквы,
цифры, `_` и `-`. Импортируемые коды начинаются с `NW1:`.
Профили сохраняют настройки, пользовательские встроенные бинды (`_custom_binds`)
и режимы биндов. Загрузка файла меняет только сохранённые настройки; выберите
профиль из выпадающего списка (кнопка «Обновить» перезаписывает выбранный
профиль после подтверждения). Импорт кода сбрасывает отсутствующие настройки
к значениям по умолчанию.

Перед перезаписью существующего конфига сохраняется и проверяется предыдущая
версия в `nw_configs/<имя>.json.bak.dat`. Если копию записать не удалось,
перезапись отменяется. При повреждении основной записи выполняется попытка
восстановить её из предыдущего содержимого; `.bak.dat` остаётся на диске даже
при неудаче восстановления. Для ручного восстановления закройте игру,
скопируйте `.json.bak.dat` поверх соответствующего `.json` и загрузите конфиг.
Хранится одна предыдущая версия; удаление конфига оставляет резервную копию.

Импорт ограничивает распакованный JSON одним МиБ через параметр `maxSize`
[util.Decompress](https://wiki.facepunch.com/gmod/util.Decompress).
Повреждённый код или ошибка декодирования не меняют настройки.
Экспорт отклоняет коды, превышающие допустимый размер импорта.

Личные звуки попаданий (`WAV`, `MP3` или `OGG`) хранятся в
`garrysmod/data/nw_hitsounds` и выбираются в `Weapon → Hit sound`.

---

## Язык и оформление

`Settings → Theme → English / Русский` переключает язык интерфейса
между EN и RU и сразу пересоздаёт открытое меню. Выбор сохраняется
в `cl_nw_language`. Названия, подсказки и варианты настроек переведены;
имена ConVar, модели, шрифты, пользовательские сообщения и имена конфигов
не переводятся. Поиск одновременно индексирует английские и русские названия.

Доступны 7 тем оформления: `Graphite`, `Obsidian`, `Slate`, `Pine`, `Sand`,
`Winter` и `Neverwin` (`#7`). Компактный режим строк с шестерёнкой `⚙`
и палитрой, скругление окна и элементов, прозрачность фона и размер меню
настраиваются в `Settings → Shape`.

Watermark настраивается в `Settings → Watermark` (логотип, название,
версия, ник, пинг, FPS, время, цвет и прозрачность).

---

## Freestanding и ручной Anti-aim

`Rage → Anti-aim → Freestanding`: автоматически прячет голову за ближайший
угол стены относительно врагов, сохраняя `Jitter` и приоритет `Manual AA`.

`Rage → Anti-aim → Manual AA`: `Automatic`, `Left`, `Right`, `Back`.
Направления задают смещение yaw относительно реального взгляда:
слева +90°, справа −90°, сзади 180°. Manual AA работает при включённом
главном переключателе и имеет приоритет над автоматическим yaw, Freestanding и Spinbot.
При атаке, использовании и прицеливании разворот отключается.

Для гранат и распознанного метательного оружия подмена углов отключена всё
время, пока оружие в руках: бросок может происходить после отпускания атаки
или задержки анимации. Это касается ручного yaw, Anti-aim, Freestanding, Spinbot,
pitch, silent aim и компенсации отдачи.

В `Binds → Keys` можно назначить отдельные клавиши `Manual AA left/right/back`;
поддерживаются `Toggle` и `Hold`.

---

## Поиск по меню

В верхней панели меню есть строка `Search settings... / Поиск настроек...`.
Поиск работает по всем вкладкам: названию настройки, разделу, имени ConVar
и вариантам списков, поддерживаются русские ключевые слова. Нажмите результат
или `Enter`, чтобы открыть нужную вкладку и подраздел, прокрутить к настройке
и подсветить её. `Escape` или кнопка `×` очищает поиск. Ввод текста не
активирует игровые бинды.

---

## Расположение настроек

- `Rage` — `Aimbot`, `Targets`, `FOV circle`, `Shooting` (Autofire, Triggerbot, Hit Chance, Min damage + overrides, Auto scope), `Scanner`, `Movement` (Auto Stop, On-land stop, Auto Peek Tether, Slow Walk, Air duck), `Anti-aim` (Freestanding, Ghost, Manual AA, Spinbot).
- `Weapon` — `General`, `Spread`, `Hitlog`, `Hit sound`, `Hit marker`, `Hurt`, `Killstreak`.
- `ESP` — `Targets`, `Box`, `Bars`, `Info`, `Extra` (хитбоксы, скелет, траектории гранат, ауры), `Lines`, `Chams` (включая `Glow Rim`, `Overlay rim glow`, `Shot chams`, `Soul particles`), `Style`, `Tracers`, `Glow`, `Sound`.
- `World` — `Night`, `Color`, `Bloom`, `Skybox`, `Fog`, `Lighting`, `Crosshair` (прицел, `Penetration & target dot`, `Scope overlay`), `Weather`, `Removals` (визуальная отдача, дым, ослепление, физика трупов).
- `Misc` — `Movement`, `Camera` (`World FOV`, `Third person`, `Aspect ratio`, `Visual recoil`, `Scope options`), `Viewmodel`, `HUD` (`Speedometer / Floating graph`, `Combat indicators`, `Jump stats`, `Keystrokes`, `Session & performance`), `Aura`, `Trail`, `Hat`.

---

## Режимы биндов и встроенные бинды

Бинд можно повесить двумя способами:

1. **Через раздел `Binds → Keys`** — фиксированный список быстрых биндов с выбором `TOGGLE / HOLD`.
2. **Напрямую на любом элементе меню** (ПКМ по строке или нажатие на иконку клавиши) — открывается всплывающее окно бинда:
   - выбор клавиши (`Escape` отменяет, крестик/`Backspace`/`Delete` очищает);
   - режим **`Toggle`** (переключение) или **`Hold`** (удержание);
   - **`New value`** — значение переключателя, ползунка или списка, которое применится при срабатывании бинда;
   - **`+ Add bind`** — несколько биндов с разными значениями на одну настройку;
   - **`Show in Binds`** — отображение в виджете `Keybinds`.

Пользовательские бинды сохраняются в `garrysmod/data/nw_custom_binds.json` и
экспортируются/загружаются вместе с профилями конфигов. При вводе текста,
открытии консоли или потере фокуса игры удержания сбрасываются.

---

## Hit Chance, Min Damage и клиентский сканер Rage

### Hit Chance (`Rage → Shooting`)
- `Enable Hit Chance` + `Minimum Hit Chance (%)` (по умолчанию `60%`, `0%` отключает фильтр) + **Hit Chance override** для быстрого снижения/переопределения порога по бинду.
- Режим качества выбирает **32, 64 или 128** пробных лучей с проверкой цели и препятствий. Auto Scope выполняется до проверки порога, а Auto Stop работает во время ожидания.
- Источники разброса: `GetCone/GetSpread/GetPrimaryCone` / `CurCone`, недавний `Bullet.Spread` (до 1 секунды при неизменных условиях), `Primary.Spread/Cone`, базовые значения HL2 hitscan.

### Min Damage (`Rage → Shooting`)
- Задаёт порог расчётного урона одной пули/дробины (учитываются стандартные множители хитгрупп и броня) для клиентского выбора цели, `Autofire` и `Triggerbot` + **Min damage override** по бинду. Ноль отключает фильтр, неизвестный урон отображается как `?`.

### Клиентский сканер Rage (`Rage → Scanner`)
- `Enable client scanner` (по умолчанию выключен): проверяет хитбоксы головы, груди и живота с помощью `Entity:GetHitBoxBounds` и `Entity:GetBoneMatrix` в режимах `Centers / 3 points / 5 points` + `Point scale`.
- Поддерживает `Body aim` fallback / `Force body aim` (Toggle/Hold), лимиты кандидатов и трассировок за такт (по умолчанию 8 кандидатов, 48 трасс, кэш на такт), предел дальности, выделение цели и диагностику.

---

## Структура проекта

```text
├── addon.json                    # Манифест аддона Garry's Mod
├── LICENSE                       # GNU General Public License v3.0
├── lua/                          # Исходный код аддона (autorun + neverwin/*)
├── materials/                    # Материалы Chams, логотип и иконки
└── sound/                        # Встроенные hitsound, killstreak и holiday звуки
```

> Примечание: `cl_visuals.lua` и `cl_esp_extra.lua` в `lua/neverwin/` — прежние модули, не подключаемые загрузчиком (`lua/autorun/neverwin.lua`): соответствующие функции работают в активных модулях.

---

## Лицензия

Проект распространяется под лицензией **GNU General Public License v3.0** — подробности в файле [LICENSE](LICENSE).  
При распространении форков и модифицированных сборок необходимо сохранять указание авторства и открывать исходный код под той же лицензией `GPL-3.0`.
