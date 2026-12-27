# NeverWin 2.7

Дата релиза: **27 декабря 2026**  
Steam Workshop: https://steamcommunity.com/sharedfiles/filedetails/?id=3736322373  
Лицензия: **GNU GPL-3.0** ([LICENSE](LICENSE))

Открытый исходный код аддона **NeverWin 2.7 — Visuals, Effects & Optimization** для Garry's Mod — точный снимок актуального релиза из Steam Workshop.

> **English overview:** Open-source release of **NeverWin 2.7 (Visuals, Effects & Optimization)** for Garry's Mod, matching live Steam Workshop item `3736322373`. Adds Neverwin curved glow Off-screen Arrows with distance readout, expanded ESP Flags (`ZOOM`, `BT`, `AA`), 3D Grenade Countdown Timer & dual-ring blast radius, event-driven Entity / Prop ESP with live map scanner, Hands Overlay Fresnel glow, viewmodel bob/sway removal, smooth Third-person transition & Camera Shoulder Offset, 11 modern 3D Kill Effects (+ Preview button), 13 seamless HD Cubemap Skyboxes, Top Pill server-join startup animation, Sandbox NPC/prop/entity spawn fix under Anti-Aim & Spinbot, plus a full bugfix & performance optimization pass.

---

## Установка

1. Скопируйте содержимое репозитория в `garrysmod/addons/neverwin` (или клонируйте туда).
2. Перезапустите игру или локальный сервер.
3. Откройте меню консольной командой `neverwin` или клавишей **`Insert`**.

> **Чистый старт:** при запуске игры конфиги не загружаются автоматически. Игровые настройки и бинды сбрасываются к значениям по умолчанию, а язык интерфейса, тема и размер меню, бинд открытия меню и настройка показа списка обновлений сохраняются между сессиями.

---

## Основные возможности версии 2.7

- **Новое и переработанное в 2.7 (`Visuals, Effects & Optimization`):**
  - **Стрелки вне экрана OOF** (`ESP → Lines`): изогнутый неоновый стиль Neverwin, пульсация от дистанции, мягкий ореол и вывод расстояния в метрах.
  - **Новые флаги ESP** (`ESP → Info`): теги `ZOOM`, активный `BT` (Backtrack) и высокий pitch `AA` (Anti-Aim).
  - **3D-таймер гранат и радиус взрыва** (`ESP → Extra`): круговой индикатор обратного отсчёта с секундами над летящей гранатой и двойное пульсирующее 3D-кольцо зоны поражения.
  - **Entity / Prop ESP** (`ESP → Entities`): событийный трекер для принтеров/денег (DarkRP), предметов/патронов/аптечек, транспорта и пользовательских классов со сканером энтити карты и сохранением списка.
  - **Руки и камера** (`ESP → Chams`, `Misc → Camera / Viewmodel`): `Hands Overlay` (Fresnel-свечение поверх рук), снятие раскачки рук (`Remove viewmodel bob & sway`), плавный переход в 3-е лицо и смещение камеры к плечу.
  - **11 современных 3D-эффектов убийств** (`Weapon → Killstreak`): заменены все 6 старых эффектов и добавлены 5 новых (+ кнопка предпросмотра и 4-битная сетевая синхронизация).
  - **13 бесшовных HD-скайбоксов** (`World → Skybox`): заменены все 3 старых HL2-неба и добавлены 5 новых кубмап-пресетов (`Sakura Twilight`, `Solaris Nebula`, `Neon Tokyo Night`, `Cyber Synthwave`, `Blood Moon`, `Emerald Cosmos`, `Golden Horizon`, `Arctic Eclipse`).
  - **Стартовая анимация `Top Pill`** (`Settings → Update log`): плавная анимация при входе на сервер с переключателем и кнопкой предпросмотра.
  - **Фикс спавна NPC/пропов/энтити при AA и Spinbot**: при открытом `Q`/`C`-меню, консоли или стороннем UI (+ `0.35 с` после закрытия) подмена углов автоматически ставится на паузу, чтобы объекты спавнились туда, куда смотрит реальная камера.
  - **Аудит и оптимизация**: исправлены баги и снижены лишние аллокации/нагрузка по всем модулям (бой, визуалы, модуляция мира, UI, бинды).
- **Из версии 2.6 (`World & Polish`):**
  - **Backtrack & Backtrack Chams** (`Rage → Aimbot`, `ESP → Chams`): история позиций `50–200 мс`, серверный засчёт попаданий по прошлым тикам (`nw_sv_backtrack`) и оптимизированный шлейф моделей (`Last tick` / `All ticks gradient` / `Best tick`).
  - **Переработанные Damage Direction Arrows и Flash on Hit**: изогнутая дуга с шевроном, свечением, уроном и отдачей при получении урона; `Neverwin Vignette`, `Healthshot Glow`, импульс прицела и толчок FOV при попадании, а также исправленная надёжность срабатывания `Flash on hit` / `Hitsound` / хитмаркеров.
  - **6-гранный HD Cubemap Skybox** (`World → Skybox`): 5 встроенных HD-скаев (`Pink Sunset`, `Purple Nebula`, `Midnight Clouds`, `Aurora Night`, `Crimson Dusk`), 3 скайбокса HL2, яркость, оттенок, вращение, солнце/луна, звёзды, метеоры и автотуман.
  - **World & Prop Modulation** (`World → Night`): прямое затемнение и тонирование материалов карты и пропов без затемнения неба, чамсов, трассеров и HUD + настройка прозрачности `Asus Props` и чистое восстановление при выключении или `Panic`.
  - **On-screen Event Log** (`Misc → HUD`): плашки событий (попадания, убийства, промахи, полученный урон, бинды) с выбором угла/центра, перетаскиванием мышкой и склейкой частых событий.
  - **Студийный 3D ESP Preview**: переработанный предпросмотр в стиле CS-читов с 3D-подиумом, трёхточечной подсветкой, моделью оружия в руках, позами `STAND / AIM / CROUCH`, переключателем `VIS / WALL`, интерактивным наведением и кликами, а также живым показом `Backtrack`, `Overlay` и `XQZ Chams`.
  - **Исправления и полировка UX:** единый фикс `Scope Overlay` для CS:GO, TFA, M9K, CW2, ArcCW, ARC9 и CS:S; **8 новых шрифтов ESP** (включая `Small Pixel` и `Pixel Tahoma`); выпадающие списки со скроллбаром и лимитом до 10 строк; отказ от отдельной вкладки `Binds` (встроенные бинды прямо на элементах, виджет `Bind list` в `Misc → HUD`, глобальные клавиши `Open menu` / `Panic` в `Settings → Shape`).
  - **Сверхкомпактные коды конфига `NW2:`**: бинарная дельта-упаковка с сокращением длины кода в **5–8 раз** и полной обратной совместимостью при импорте старых кодов **`NW1:`**.
- **Интерфейс и бинды:**
  - Студийный макет меню: полноразмерный сайдбар с категориями и карточкой профиля, верхняя панель с поиском и сохранением конфига в один клик, капсульные подвкладки, 7 тем оформления (включая **Neverwin `#7`** и **Winter**).
  - **Универсальные встроенные бинды и подмена значений** на любом переключателе, ползунке или списке (ПКМ или иконка клавиши): режимы **`TOGGLE` / `HOLD`**, задаваемое **New value**, несколько биндов на настройку, тумблер **Show in Binds** и виджет `Keybinds`.
  - Два языка (**English / Русский**) с живым поиском по обоим языкам и ConVar, вкладка **Избранное (`★`)**, быстрый бинд **Panic / Clean screen**.
- **Rage & Shooting (Client-side):**
  - Клиентский **Silent Aim**, упреждение (`Aim prediction`), `Autofire`, `Triggerbot`, `Recoil control`, **Double Tap**, умный **Auto Scope**, **Hit Chance** (`32 / 64 / 128` лучей) + override, **Min damage** + override, **Rage-сканер** хитбоксов (`Centers / 3 / 5 points`, `Body aim` fallback / `Force body`), **Freestanding AA**, **Manual AA**, **Auto Stop**, **Auto Peek Tether & aura**, **Slow Walk**, **Fast ladder**.
- **ESP, мир и HUD:**
  - `2D / 3D ESP`, `Dormant last known ESP`, хитбоксы, скелет, **Shot chams & Hit capsule**, `Glow Rim / Overlay` чамсы, `Soul particles`, `Bullet tracers`, 3D-числа урона, **Sound ESP**, траектории гранат, личные `nw_hitsounds` (`WAV / MP3 / OGG`), спидометр **Floating graph**, `Side pills` и зимнее оформление `New Year`.

---

## Конфиги и резервное копирование

Конфиги сохраняются в `garrysmod/data/nw_configs/*.json`.
Имена файлов приводятся к нижнему регистру; допустимы латинские буквы,
цифры, `_` и `-`. Новые экспортируемые коды конфига начинаются с `NW2:`
(сверхкомпактный бинарный дельта-формат, в 5–8 раз короче прежнего), при этом импорт
сохраняет полную обратную совместимость со старыми кодами `NW1:`.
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
При атаке, использовании и прицеливании разворот отключается. Также Anti-Aim и Spinbot автоматически ставятся на паузу, пока открыто `SpawnMenu` (`Q`), `ContextMenu` (`C`), консоль или стороннее UI-окно с курсором (плюс окно задержки `0.35 с` после закрытия), чтобы NPC, пропы и энтити в Sandbox всегда спавнились туда, куда направлена реальная камера. При открытом меню самого NeverWin или вводе в чат AA продолжает работать.

Для гранат и распознанного метательного оружия подмена углов отключена всё
время, пока оружие в руках: бросок может происходить после отпускания атаки
или задержки анимации. Это касается ручного yaw, Anti-aim, Freestanding, Spinbot,
pitch, silent aim и компенсации отдачи.

Назначить отдельные клавиши `Manual AA left/right/back` можно прямо в разделе
`Rage → Anti-aim`; поддерживаются `Toggle` и `Hold`.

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

- `Rage` — `Aimbot` (включая `Backtrack`), `Targets`, `FOV circle`, `Shooting` (Autofire, Triggerbot, Hit Chance, Min damage + overrides, Auto scope), `Scanner`, `Movement` (Auto Stop, On-land stop, Auto Peek Tether, Slow Walk, Air duck), `Anti-aim` (Freestanding, Ghost, Manual AA, Spinbot).
- `Weapon` — `General`, `Spread`, `Hitlog`, `Hit sound`, `Hit marker`, `Hurt`, `Killstreak`.
- `ESP` — `Targets`, `Box`, `Bars`, `Info` (включая `ZOOM / BT / AA`), `Extra` (хитбоксы, скелет, 3D-таймер и радиус гранат, ауры), `Entities` (Entity / Prop ESP и сканер карты), `Lines` (включая OOF-стрелки Neverwin), `Chams` (`Backtrack chams`, `Glow Rim`, `Overlay rim glow`, `Hands overlay`, `Shot chams`, `Soul particles`), `Style`, `Tracers`, `Glow`, `Sound` + студийный **3D ESP Preview**.
- `World` — `Night` (модуляция мира/пропов и `Asus Props`), `Color`, `Bloom`, `Skybox` (13 бесшовных HD-кубмап и эффекты неба), `Fog`, `Lighting`, `Crosshair` (прицел, `Penetration & target dot`, `Scope overlay`), `Weather`, `Removals` (визуальная отдача, дым, ослепление, физика трупов).
- `Misc` — `Movement`, `Camera` (`World FOV`, плавный `Third person`, `Shoulder offset`, `Aspect ratio`, `Visual recoil`, `Scope options`), `Viewmodel` (включая `Remove bob & sway`), `HUD` (`Speedometer / Floating graph`, `Event Log`, `Bind list`, `Combat indicators`, `Jump stats`, `Keystrokes`, `Session & performance`), `Aura`, `Trail`, `Hat`.
- `Settings` — `Theme`, `Shape` (размеры, компактный режим и глобальные бинды `Open menu` / `Panic`), `Watermark`, `Radar`, `Update log` (включая анимацию запуска `Top Pill`).

---

## Режимы биндов и встроенные бинды

Бинд можно повесить **напрямую на любом элементе меню** (ПКМ по строке или нажатие на иконку клавиши) — открывается всплывающее окно бинда:
- выбор клавиши (`Escape` отменяет, крестик/`Backspace`/`Delete` очищает);
- режим **`Toggle`** (переключение) или **`Hold`** (удержание);
- **`New value`** — значение переключателя, ползунка или списка, которое применится при срабатывании бинда;
- **`+ Add bind`** — несколько биндов с разными значениями на одну настройку;
- **`Show in Binds`** — отображение в виджете `Keybinds` (включается в `Misc → HUD`).

Глобальные клавиши открытия меню (`Open menu`) и режима паники (`Panic / Clean screen`) находятся в `Settings → Shape`.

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
├── materials/                    # Материалы Chams, skybox-кубмапы, логотип и иконки
└── sound/                        # Встроенные hitsound, killstreak и holiday звуки
```

---

## Лицензия

Проект распространяется под лицензией **GNU General Public License v3.0** — подробности в файле [LICENSE](LICENSE).  
При распространении форков и модифицированных сборок необходимо сохранять указание авторства и открывать исходный код под той же лицензией `GPL-3.0`.
