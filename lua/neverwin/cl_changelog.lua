local NW = NW
local draw = NW.localizedDraw()

NW.changelog = {
    {
        ver = "2.7.2", date = "01.01.2027", title = "2.7.2 — Fixes & Automation",
        titleRu = "2.7.2 — Фиксы и автоматизация",
        items = {
            "Removed all winter/New Year features (Santa hats, menu snow, garland, sidebar tree, countdown widget, holiday UI sounds, frost breath/footprints/viewmodel, and Blizzard aura/trail styles) while keeping the Winter theme.",
            "Fixed AA Ghost model twisting, spinning, and bending with Anti-Aim or Spinbot: the ghost now overrides aim/head/body/spine pose parameters to stay locked to your real camera angles and real movement direction.",
            "Removed manual Client-side mode toggle and fully automated client/server mode switching based on server module availability, including automatic Magic Bullet fallback to client Silent Aim when no server module is present.",
            "Fixed Anti-Aim and Spinbot pausing on TAB scoreboard, Context menu, or other cursor overlays: AA/Spinbot now pauses only while the Sandbox Q-menu (g_SpawnMenu) is open plus the 0.35s post-close grace window.",
            "Removed client UI ConVar persistence across game restarts (persistentCvars / FCVAR_ARCHIVE for menu, theme, language, watermark, and menu bind) so all client ConVars reset cleanly to defaults on game launch.",
            "Added a unique switchable GameSense interface style (Settings > Theme > Interface, saved in configs & NW2: share codes) with iconic rainbow bar, 6-layer beveled frame, vertical icon rail, sharp groupboxes, square checkboxes, flat sliders, sharp dropdowns/buttons, plus a transparent Glass menu mode with optional blur (0–10).",
        },
    },
    {
        ver = "2.7.1", date = "31.12.2026", title = "2.7.1 — Hotfix",
        titleRu = "2.7.1 — Исправления",
        items = {
            "Fixed inline keybind button disappearing across menu controls after binding a key: the keyboard icon now stays reliably visible on all rows (including Favorites), popup closing cleanly restores menu focus/input, and LMB/RMB are ignored during key trapping.",
            "Added Auto-load last config on join (Config > My configs, enabled by default): remembers the last saved or loaded config and automatically loads it on server join without overwriting the toggle when loading or importing configs.",
        },
    },
    {
        ver = "2.7", date = "27.12.2026", title = "2.7 — Visuals, Effects & Optimization",
        titleRu = "2.7 — Визуалы, эффекты и оптимизация",
        items = {
            "Upgraded Off-screen Arrows (ESP > Lines): added Neverwin curved glow chevron style, distance-reactive pulse, soft outer neon halo, and live meter readout behind the arrow.",
            "Expanded ESP Flags (ESP > Info): added ZOOM, active Backtrack (BT), and high-pitch Anti-Aim (AA) tags alongside armor, reload, air, duck, voice, admin, bot, and AFK indicators.",
            "Added 3D Grenade Countdown Timer & Enhanced Blast Radius (ESP > Extra): circular fuse countdown ring + seconds remaining above live grenades, plus a dual-ring pulsing 3D explosion radius marker.",
            "Added Entity / Prop ESP (ESP > Entities): event-driven tracker for DarkRP printers/money, items/ammo/health, vehicles, and custom entity classes with a live map entity scanner and saved class chips.",
            "Upgraded Viewmodel & Camera (ESP > Chams, Misc > Camera & Viewmodel): added Hands Overlay Fresnel rim glow, Remove viewmodel bob & sway, smooth Third-person transition, and Camera Shoulder Offset.",
            "Replaced all 6 legacy Kill Effects with modern 3D effects and added 5 more (11 total + Preview button in Visuals > Killstreak): Phantom lotus, Solar flare, Prism burst, Crimson eclipse, Frost supernova, Astral thunder, Void vortex, Orbital beam, Soul ascension, Plasma nova, and Cyber shatter.",
            "Replaced all 3 legacy HL2 Skyboxes and added 5 new seamless HD cubemaps (13 total in World > Skybox): Sakura Twilight, Solaris Nebula, Neon Tokyo Night, Cyber Synthwave, Blood Moon, Emerald Cosmos, Golden Horizon, and Arctic Eclipse, plus a full bugfix & performance optimization pass across combat, visuals, world modulation, UI, and binds.",
            "Added Top Pill server-join startup animation with a toggle and preview button in Settings > Update log.",
            "Fixed Sandbox NPC, prop, and entity spawning under Anti-Aim and Spinbot: AA/Spinbot now pauses cleanly while the SpawnMenu, ContextMenu, or console is open (plus a 0.35s post-close grace window) so spawned entities always follow your real camera direction.",
        },
    },
    {
        ver = "2.6", date = "12.2026", title = "2.6 — World & Polish",
        titleRu = "2.6 — Мир и улучшения",
        items = {
            "Removed the standalone Binds tab, Double jump and custom skybox text entry: inline keybind popups work directly on every control, Bind list widget moved to Misc > HUD, and global binds moved to Settings > Shape.",
            "Replaced the skybox renderer with a seamless 6-face textured cubemap engine (World > Skybox): 5 bundled HD skyboxes (Pink Sunset, Purple Nebula, Midnight Clouds, Aurora Night, Crimson Dusk), 3 HL2 Source skyboxes, brightness/tint/rotation controls, Sun & Moon glow, stars, meteors, and auto-matched horizon fog.",
            "Reworked Night mode into true World & Prop Modulation (World > Night): darkens and tints map materials and props directly without dulling the skybox, chams, tracers, or HUD, plus Asus Props opacity control and clean restoration on disable or Panic.",
            "Added an On-screen Event Log (Misc > HUD): sliding notification pills for hits, kills, misses, damage taken, and keybind toggles with customizable corner/center presets, free mouse dragging while the menu is open, type badges, lifetime bars, and rapid-event coalescing.",
            "Fixed Scope Overlay across CS:GO, TFA, M9K, CW2, ArcCW, ARC9 and CS:S sniper bases (hiding SWEP scope overlays, crosshairs and screen overlays), added 8 new ESP fonts (Small Pixel, Pixel Tahoma, Consolas, Segoe UI, Courier New, Lucida Console, Trebuchet MS, Calibri), and capped all dropdown menus to 10 visible items with a styled scrollbar.",
            "Added Backtrack & Backtrack Chams (Rage > Aimbot & ESP > Chams) with 50–200ms position history, server lag-compensation hit validation and pooled ghost chams trails (Last tick / All ticks gradient / Best tick), plus a Neverwin rework of Damage Direction Arrows (curved tapered arc, chevron, glow outline, damage readout and impact kick) and Flash on Hit (Neverwin Vignette, Healthshot Glow bloom, Crosshair Pulse and kill FOV kick).",
            "Redesigned 3D ESP Preview (ESP > Preview) in Neverwin / Fatality studio style: 3D floor pedestal, 3-point rim lighting, held weapon model, Stand / Aim / Crouch poses, Visible / Wall toggle, interactive hover and click toggling, plus live Backtrack, Overlay Glow and XQZ Chams previews.",
            "Improved hit feedback reliability (Flash on hit, Hitsounds, Hit markers and Event Log), streamlined core modules across the addon, and introduced ultra-compact NW2: config share codes (4x–10x shorter with full NW1: backward compatibility).",
        },
    },
    {
        ver = "2.5W", date = "01.12.2026", title = "2.5W — New Year",
        titleRu = "2.5W — Новый год",
        items = {
            "Redesigned the menu with a studio layout: full-height categorized sidebar with player profile card and clean borderless logo, top search & one-click config bar, segmented sub-tab pills, default-expanded Aimbot card (with FOV radius & Smoothing speed directly accessible), signature Neverwin Dark Navy theme (#7), and compact inline ⚙ gear & color swatch pop-downs on toggles (Settings > Shape).",
            "Added a Floating graph speedometer mode (Misc > HUD): frameless center-bottom velocity readout with smooth acceleration tinting, takeoff pre-speed, edge-faded curve, jump-tick markers, WASD keys and live Strafe Sync %.",
            "Added Shot chams / Hit ghost & Hit capsule (ESP > Chams): captures a fading 3D model snapshot, neon skeleton and struck-bone wireframe capsule on hit or kill, with material, XQZ, duration, kill highlight and keybind options.",
            "Added Freestanding Anti-Aim (Rage > Anti-aim): automatically hides your head behind nearby wall corners relative to enemies while preserving Jitter and Manual AA priority, with FS indicator support.",
            "Upgraded Auto Peek visuals with a Tether & aura style (Rage > Movement): state-reactive 3D aura ring, orbiting sparks and an elastic neon tether to your feet.",
            "Added a Penetration & target dot (World > Crosshair): live color-coded center pixel indicator (target / penetrable thin cover / blocked wall) with optional estimated damage.",
            "Added universal inline keybind & value-override popups on any toggle, slider or dropdown (right-click or keycap icon): supports Toggle/Hold mode, custom New value override, multiple binds per setting, Show in Binds toggle, and Keybinds HUD display.",
            "Upgraded Chams (ESP > Chams): added Glow Rim shader material, Fresnel rim power slider, Overlay rim glow over native skins (players & viewmodel), Ragdoll chams, and rising Soul particles on kills or as a target aura.",
            "Added Custom Scope Overlay with outward gradient lines (World > Crosshair), Scope zoom scale, Instant scope, Show weapon in scope, and client Visual recoil / World removals / Ragdoll physics controls (Misc > Camera & World > Removals).",
            "Added Min damage override & Hit Chance override (with keybinds & HUD indicators), On-land auto stop, Fast ladder, Auto grenade release, proximity danger arrows (event-driven projectile tracker), and Sound ESP reload/weapon rings.",
            "Fixed Double Tap & Autofire: eliminated phantom shots after reloading, fixed Autofire stalling after reload animations, synchronized the bonus shot with client Silent aim and Anti-Aim suppression, and added clean 1-tick attack release for semi-auto and HL2 weapons.",
            "Fixed Auto Scope on semi-auto and bolt-action sniper rifles: added automatic multi-stage zoom exit (SCAR-20, G3SG1, SSG 08 / SG 008, AWP) when a target dies or leaves sight, immediate post-shot unscope during long bolt cycles, Hold-ADS vs Toggle-Scope detection, and fixed static SWEP.Scoped false positives on TFA / M9K / CS:S weapons.",
            "Added Santa hats for the menu logo and watermark avatar, snowfall while the menu is open, animated four-mode menu garland, sidebar Christmas tree for active features, and the Winter theme with frosted corners.",
            "Added a draggable New Year countdown with fireworks on January 1, holiday menu sounds with volume control, the Ice Burst kill effect, and Blizzard styles for the player aura and trail.",
            "Added optional Frost breath, melting Snow footprints and Frosty weapon & hands overlay (disabled by default in Settings > Theme > New Year).",
        },
    },
    {
        ver = "2.4", date = "25.11.2026", title = "Update 2.4",
        items = {
            "Choose a saved profile from the Config dropdown. Load, update or delete the selected profile. Confirming Update saves current settings to the same profile and keeps a backup.",
            "Select personal WAV, MP3 or OGG hit sounds from the nw_hitsounds folder. Open the menu with the neverwin console command.",
            "Fixed Aim prediction shifting Silent aim away from the target during jumps and falls, causing Autofire to wait when Hit Chance is enabled.",
            "Clean startup defaults: gameplay features and keybinds start disabled/default on a fresh game launch, while interface preferences (language, theme, menu size, menu keybind, update log) remain saved.",
            "Fixed Manual AA with Jitter: Manual AA now sets the base yaw direction while Jitter continues oscillating around it.",
            "Bullet tracers overhaul: fixed prediction timing and wireframe-box interference that could hide beams, switched to continuous ribbons, added dense-burst glow attenuation, improved weapon muzzle detection (CS:S, M9K, TFA, CW2, ArcCW), and added a beta 3D Impact Ring on hits (ESP > Tracers).",
            "Hit marker upgraded to 3D world-space floating damage numbers above the hit point (crits highlighted in gold, kills in crimson), with configurable size and color.",
            "Added the Sky lightning kill effect (Weapon > Killstreak).",
            "Menu UX upgrade: added a Favorites tab with a matching monochrome star icon and clickable ★ pinning on controls (saved to nw_favorites.json), and replaced < > cyclers with styled dropdown menus across all selectors.",
            "Added Panic / Clean screen toggle and keybind (Binds > Keys): instantly hides all visuals, HUD overlays, watermark and open menu, restoring everything on the next press.",
            "Added a Side pills (icons) combat indicators style (Misc > HUD), anchored above the HP bar with custom monochrome icons and a circular FAKE desync ring.",
            "Upgraded Speedometer and Jump stats with a KZ/Bhop mode: green/red acceleration coloring, takeoff pre-speed, live mid-air Strafe Sync % and gain/loss colored speed graph.",
            "Unified the under-crosshair HUD stack: Speedometer, Hit Chance, Min Damage, Manual AA, Rage diagnostics and classic Indicators now share vertical layout slots and no longer overlap.",
        },
    },
    {
        ver = "2.3", date = "21.11.2026", title = "Update 2.3",
        items = {
            "Watermark logo, Neverwin name, version and player name can be toggled independently.",
            "Added estimated Min damage for client target selection, Autofire and Triggerbot. Zero disables the threshold; unknown damage displays a question mark.",
            "Distant ESP keeps a minimum readable box size. Dormant targets retain a labeled last-known position for up to 30 seconds by default, without extra traces or server traffic.",

            "The update log remembers the Show on join setting between game sessions.",
            "Shield, Portal and Sphere chams use new model materials.",
            "Anti-aim, Manual AA, Ghost and Spinbot are now under Rage > Anti-aim.",
        },
    },
    {
        ver = "2.2", date = "15.11.2026", title = "Update 2.2",
        items = {
            "Anti-aim, manual yaw, Spinbot, fake pitch, silent aim and recoil compensation preserve real aim while a throwable is equipped, including release and delayed throw animations",
            "Multipoint uses the active model hitbox bounds and bone transforms, including rotation and scale; missing geometry falls back to center aiming",
            "Removed explanatory text rows below settings throughout the menu",
            "Lightning tracers now retract along their existing path; network tracers respect From muzzle and no longer guess attachment 1",
            "Config overwrites verify a previous-version backup and attempt rollback on write failure; import bounds decompression and handles codec failures",
            "Glow groups same-color targets into one halo submission; Chams and Glow share a per-frame target selection",
            "Chams sets its material once per pass and validates the local player before drawing",
            "New shared effect distance and nearest-target limits, optional distance-faded Chams, and Glow focused on the current Rage scanner target",
            "Auto Peek now checks the return path for obstacles, waits for ground contact and ready weapons, and shows a return-point marker with blocked status",
            "Dormant players are excluded from aim selection and ESP; client scanner adds an optional range limit and reuses its broadphase FOV calculation",
            "Menu search creates at most 60 result rows and asks for a narrower query when more match",
            "New optional client Rage scanner: center / 3 / 5 point scanning, body fallback for blocked head points, force-body Toggle/Hold bind and visible-target retention",
            "Scanner has a shared per-tick trace budget, bounded candidate shortlist, same-tick result cache and optional diagnostic HUD; Hit Chance retains its separate sample limit",
            "Aimbot page renamed Rage, with Scanner and Movement tabs; Auto Stop, Auto Peek and Slow Walk moved there without duplicate controls",
            "Manual-shot Auto Stop now requires a visible target and a ready weapon; ESP Preview is disabled by default (saved preferences remain unchanged)",
            "Restored the original aim icon for the Rage tab",
            "New optional session widget: elapsed time and scoreboard score/death changes, with reset",
            "New optional frame-time monitor: averaged FPS, frame time, peak and a bounded 60-sample graph",
            "ESP can highlight the current client scanner target with the theme accent without additional traces",
            "New controls support EN/RU and menu search; no per-weapon profiles",
        },
    },
    {
        ver   = "2.1",
        date  = "10.11.2026",
        title = "Update 2.1 - Eclipse",
        items = {
            "New Eclipse logo replaces the original NeverWin logo",
            "English and Russian interface languages: switch instantly in Settings > Theme; menu search recognizes both languages",
            "Redesigned Graphite, Obsidian, Slate, Pine and Sand themes; removed Cobalt and made Graphite the default, preserving other saved theme IDs",
            "Refreshed watermark: Eclipse with name and version, theme-colored background, subtle accent line and shortened long nicknames; existing controls preserved",
            "Misc reorganized into Movement, Camera, Viewmodel, Anti-aim, HUD, Aura, Trail and Hat; duplicate settings removed throughout the menu",
            "Menu search finds settings by name, section, ConVar and option; selecting a result opens and highlights the control",
            "Keybinds now support Toggle and Hold, restore previous values after release and ignore typing or unfocused input; bind widget shows mode and state",
            "Hit Chance estimates per-bullet accuracy using weapon spread and obstacle traces, with a threshold, 32/64/128 samples and a HUD indicator; unsupported weapons report an unknown estimate",
            "Hit Chance gates automatic fire only; manual shots remain available, Auto Scope runs first and Auto Stop stays active while waiting",
            "Shooting settings centralized under Aimbot > Shooting, with a shortcut from Weapon > General",
            "Manual AA adds Left, Right and Back directions, Toggle/Hold keybinds and a direction indicator; overrides automatic yaw and Spinbot, pauses during attack or use",
            "Removed non-working Fakelag, its controls, bind and indicator; live-session cleanup stops its old timer and restores the saved command rate when available",
            "Config loading and import validate values and file size before applying; save/delete results are checked and temporary held-bind states are not saved",
            "Server resource distribution now includes addon materials, icons, hitsounds and killstreak sounds",
            "Expanded automated Lua tests for configs, search, binds, Hit Chance, Manual AA, localization and themes; added setup and testing documentation",
            "Version bumped to 2.1",
        },
    },
    {
        ver   = "2.0",
        date  = "08.11.2026",
        title = "Update 2.0 - Client-side engine",
        items = {
            "Silent aim rewritten: it now works fully on the client (angles are set on the shot tick, your camera never moves), no server addon needed",
            "Old server silent aim is still available as Aimbot > Mode > Magic bullet (server)",
            "Aim prediction: leads moving targets using ping, tick time and relative velocity (Aimbot > Aim prediction)",
            "Autoknife now runs on the client and works on any server",
            "Hitsounds, hit markers, hitlog, killstreak and killsay now work without the server addon (health tracking + your own shot traces)",
            "Miss log with reasons (spread / occlusion / obstacle / other target / prediction / aim error) is calculated client-side",
            "Hurt log and damage direction arrows work client-side (player_hurt event + health tracking)",
            "Your own bullet tracers and impact marks no longer need the server",
            "Kill FX (dissolve / burn / freeze / levitate) rewritten as client-side effects on the ragdoll (visible only to you)",
            "New: Recoil control - compensates the weapon punch in the sent angles (Weapon > General), with strength slider",
            "New: Auto-click for semi-auto weapons, Auto reload on empty clip, Air duck",
            "New: Spectator list widget - shows who is watching you and in which mode (Settings > Radar)",
            "New: Client-side mode switch (Aimbot > Mode). Turn it off to get the old server-assisted behaviour",
            "Fixed view punch being applied wrongly to the camera while the real angle is separated from the sent angle",
            "Still server side (cannot be done on the client): double tap, infinite ammo, rapid fire, no fall damage, double jump, rage bhop, bullet spread removal, tracers of other players",
            "Bullet tracers fully customizable: style (Beam / Laser / Dashed / Lightning), material, fade mode, glow, rainbow, gradient with second color, impact box size, start from weapon muzzle",
            "EyeAngles() now returns the sent aim angle on the silent shot tick so weapon bases predict the shot along the aim direction",
            "Server module can be switched off with nw_sv_enabled 0 (console on the host); console command nw_status shows what is active",
            "Version bumped to 2.0",
        },
    },
    {
        ver   = "1.9.1",
        date  = "25.10.2026",
        title = "Update 1.9.1",
        items = {
            "Fixed first-person hands, sleeves and weapon spinning with Spinbot, Anti-aim and Pitch: the viewmodel now follows your real camera angle",
            "Fixed hands shaking in Anti-aim Jitter and Random modes (engine viewmodel lag no longer reacts to the fake angle)",
            "Your own EyeAngles() now returns the real camera angle while Anti-aim is on, so weapon scripts no longer read the fake angle",
            "Fixed the Update log window: it now opens on server join and from Settings > Update log > Show update log now",
            "Update log window got a Close button and a Don't show on join button (re-enable in Settings > Update log)",
            "Added debug command nw_vmdebug: records viewmodel angles for ~2 seconds to garrysmod/data/neverwin_vmdebug.txt",
            "Version bumped to 1.9.1",
        },
    },
    {
        ver   = "1.9",
        date  = "25.10.2026",
        title = "Update 1.9",
        items = {
            "Update log can be turned off with a button and re-enabled in Settings > Update log",
            "Removed Wallshot",
            "Speed graph can now be enabled without the Jump stats widget",
            "Removed Royal Neon Crown style from China Hat (it was throwing errors)",
            "Added Target China Hat / 3D Halo to ESP for Players & NPCs (ESP > Info & Extra)",
            "Dynamic resizable menu: drag any edge or the bottom-right corner to stretch or shrink",
            "Added interactive 3D ESP Preview with Dr. Kleiner default, presets & custom model path input (models/...)",
        },
    },
}

NW.changelogRu = {
    ["2.7.2"] = {
        "Удалены все зимние и новогодние функции (шапки Санты, снег в меню, гирлянда, ёлочка в сайдбаре, виджет отсчёта, праздничные звуки меню, морозное дыхание, следы на снегу, иней на оружии/руках и стили «Вьюга» для ауры и следа); тема Winter сохранена.",
        "Исправлена модель призрака (AA Ghost): больше не вращается, не дёргается и не наклоняется вместе с Anti-Aim и Spinbot — параметры позы (aim/head/body/spine/move) теперь жёстко привязаны к реальным углам камеры и направлению движения.",
        "Удалён ручной переключатель Client-side mode — переключение между клиентским и серверным режимом полностью автоматизировано по наличию серверного модуля (включая авто-откат Magic bullet в клиентский Silent Aim без серверного модуля).",
        "Исправлена пауза Anti-Aim и Spinbot при открытии таблицы счёта (TAB), C-меню и других интерфейсов с курсором: AA/Spinbot теперь приостанавливается только при открытии Q-меню Sandbox (g_SpawnMenu) и в течение 0.35 с после его закрытия.",
        "Удалено сохранение клиентских настроек UI между перезапусками игры (persistentCvars / FCVAR_ARCHIVE для меню, темы, языка, ватермарка и бинда меню) — все клиентские ConVar теперь сбрасываются на значения по умолчанию при запуске игры.",
        "Добавлен уникальный стиль интерфейса GameSense с переключением (Настройки → Тема → Интерфейс, сохраняется в конфигах и NW2:-кодах): фирменная радужная полоса, 6-слойная рамка, вертикальный сайдбар, острые группбоксы, квадратные чекбоксы, плоские ползунки, резкие выпадающие списки и кнопки, а также прозрачный режим Glass-меню с регулируемым размытием (0–10).",
    },
    ["2.7.1"] = {
        "Исправлено пропадание значка клавиатуры (кнопки бинда) на всех функциях меню после назначения клавиши: иконка теперь всегда стабильно отображается на всех строках (включая Избранное), закрытие окна бинда возвращает фокус меню, а ЛКМ/ПКМ игнорируются при захвате клавиши.",
        "Добавлена автозагрузка последнего конфига при входе на сервер (Конфиг → Мои конфиги, включена по умолчанию): запоминает последний сохранённый или загруженный конфиг и автоматически применяет его при входе без сброса настройки при загрузке/импорте других конфигов.",
    },
    ["2.7"] = {
        "Обновлены стрелки вне экрана OOF (ESP → Линии): добавлен стиль изогнутого свечения Neverwin, пульсация, мягкий неоновый ореол и показ дистанции в метрах рядом со стрелкой.",
        "Расширены флаги ESP (ESP → Инфо): добавлены теги ZOOM, активного бэктрека (BT) и анти-аима по наклону (AA) в дополнение к броне, перезарядке, прыжку, приседу, голосу, админу, ботам и AFK.",
        "Добавлен 3D-таймер гранат и двойной радиус взрыва (ESP → Дополнительно): круговая шкала обратного отсчёта с секундами над летящей гранатой и усиленное двойное пульсирующее 3D-кольцо зоны поражения.",
        "Добавлен Entity / Prop ESP (ESP → Сущности): событийный трекер для принтеров/денег (DarkRP), предметов/патронов/аптечек, транспорта и пользовательских классов со сканером энтити карты и сохранением списка.",
        "Улучшены Viewmodel и Камера (ESP → Чамсы, Разное → Камера и Модель оружия): добавлено контурное свечение поверх рук (Hands overlay), снятие раскачки рук при ходьбе, плавный переход в 3-е лицо и смещение камеры к плечу.",
        "Заменены все 6 старых эффектов убийства на новые 3D-эффекты и добавлены ещё 5 (всего 11 + кнопка предпросмотра в Визуалы → Киллстрик): Призрачный лотос, Солнечная вспышка, Призматический взрыв, Багровое затмение, Ледяная сверхновая, Астральный гром, Вихрь бездны, Орбитальный луч, Вознесение душ, Плазменная сверхновая и Кибер-осколки.",
        "Заменены все 3 старых HL2-неба и добавлены 5 новых бесшовных HD-скайбоксов (всего 13 в Мир → Небо): Сакуровые сумерки, Туманность Солярис, Неоновый Токио, Кибер-синтвейв, Кровавая луна, Изумрудный космос, Золотой горизонт и Арктическое затмение, а также выполнен полный аудит, исправление багов и оптимизация модулей.",
        "Добавлена стартовая анимация Top Pill при входе на сервер с переключателем и кнопкой предпросмотра в Настройки → Обновления.",
        "Исправлен спавн NPC, пропов и сущностей в Sandbox при активных Anti-Aim и Spinbot: на время открытого Q/C-меню или консоли (и в течение 0.35 с после закрытия) AA/Spinbot ставится на паузу, чтобы объекты всегда спавнились туда, куда смотрит реальная камера.",
    },
    ["2.6"] = {
        "Убрана отдельная вкладка Бинды, Double jump и текстовое поле имени неба: встроенные бинды работают прямо на каждом элементе меню, виджет списка биндов перенесён в Разное → HUD, а общие клавиши — в Настройки → Форма.",
        "Переработан скайбокс на бесшовный 6-гранный текстурный кубмап (Мир → Небо): 5 встроенных HD-скаев (Розовый закат, Фиолетовая туманность, Полуночные облака, Северное сияние, Багровые сумерки), 3 неба HL2, яркость, оттенок, вращение, свечение солнца/луны, звёзды, метеоры и автоподбор тумана под горизонт.",
        "Ночной режим переработан в настоящую модуляцию мира и пропов (Мир → Ночь): напрямую затемняет и тонирует текстуры карты и пропов без затемнения неба, чамсов, трассеров и HUD, добавлена прозрачность пропов (Asus) и чистое восстановление при отключении или Панике.",
        "Добавлен экранный лог событий (Разное → HUD): выезжающие плашки для попаданий, убийств, промахов, полученного урона и срабатывания биндов с выбором угла/центра экрана и перетаскиванием мышкой при открытом меню, бейджами, полосой таймера и склейкой частых событий.",
        "Исправлен Scope Overlay для всех баз оружия в GMod (CS:GO, TFA, M9K, CW2, ArcCW, ARC9, CS:S — скрывает встроенный чёрный круг, прицел и экранные эффекты), добавлены 8 новых шрифтов для ESP (включая Small Pixel и Pixel Tahoma) и скроллбар в выпадающих списках с ограничением до 10 видимых строк.",
        "Добавлены Бэктрек и Чамсы бэктрека (Rage → Aimbot и ESP → Чамсы) с историей позиций 50–200 мс, серверным засчётом попаданий по прошлым тикам и оптимизированным шлейфом моделей (Последний тик / Все тики / Лучший тик), а также переработаны в стиле Neverwin индикаторы полученного урона (изогнутая дуга, шеврон, свечение и отдача) и вспышка при попадании (Виньетка, Healthshot Glow, импульс прицела и толчок FOV).",
        "Полностью переработан 3D ESP Preview (ESP → Предпросмотр) в студийном стиле Neverwin / Fatality: 3D-подиум, трёхточечная подсветка, модель оружия в руках, позы Стоя / Прицел / Присед, переключатель Видим / За стеной, интерактивное наведение и клики по элементам, а также живой показ Бэктрека, Overlay-свечения и XQZ Chams.",
        "Повышена надёжность срабатывания индикации попаданий (Flash on hit, Hitsound, хитмаркеры и лог событий), оптимизирован код модулей и добавлен сверхкомпактный формат кодов конфига NW2: (в 4–10 раз короче с полной совместимостью со старыми NW1: кодами).",
    },
    ["2.5W"] = {
        "Меню переработано в студийном макете: полноразмерный левый сайдбар с категориями, карточкой профиля и чистым логотипом без обводки, верхняя панель с поиском и сохранением конфига в один клик, капсульные подвкладки, раскрытая по умолчанию карточка Aimbot (с прямым доступом к радиусу FOV и плавности), фирменная тема Neverwin (#7) и компактные строки с шестерёнкой ⚙ и палитрой прямо на переключателях (Настройки → Форма).",
        "Добавлен режим спидометра «Парящий график» (Разное → HUD): безрамочный центральный индикатор скорости с плавной окраской разгона, предскоростью (pre), растворяющимся по краям графиком, метками прыжков, клавишами WASD и живым Strafe Sync %.",
        "Добавлен Shot chams / Слепок попадания и капсула кости (ESP → Чамсы): оставляет растворяющийся 3D-силуэт модели, неоновый скелет и подсветку пробитой кости при попадании или убийстве (с выбором материала, XQZ, длительности, подсветки фрага и биндом).",
        "Добавлен Freestanding Anti-Aim (Rage → Anti-aim): автоматически прячет голову за ближайший угол стены относительно врагов с сохранением Jitter, приоритета Manual AA и индикатором FS.",
        "Обновлён визуал Auto Peek в стиле «Нить и аура» (Rage → Движение): реактивное 3D-кольцо с орбитальными искрами и эластичная неоновая нить до ног игрока.",
        "Добавлен индикатор прострела и цели (Мир → Прицел): центральная пиксельная точка с живой цветовой индикацией (цель / пробиваемая преграда / глухая стена) и выводом расчётного урона.",
        "Добавлена универсальная система биндов и подмены значений прямо на элементах меню (ПКМ или иконка клавиши на любом переключателе, ползунке или списке): режим Toggle/Hold, задаваемое «Новое значение», несколько биндов на одну настройку, тумблер показа в списке и вывод в виджете Keybinds.",
        "Обновлены чамсы (ESP → Чамсы): добавлен материал «Свечение по краям», ползунок силы контура Френеля, контурное свечение поверх родного скина (игроки и оружие), чамсы на трупах и восходящие частицы душ при убийстве или в виде ауры целей.",
        "Добавлены кастомный оверлей прицела с градиентными линиями (Мир → Прицел), масштаб зума, мгновенный зум, отображение оружия в прицеле, а также снятие визуальной отдачи, тряски экрана, удаления мира (ослепление, дым, декали, постобработка) и физика трупов.",
        "Добавлены подмена мин. урона и шанса попадания (с биндами и индикацией в HUD), автостоп при приземлении, быстрая лестница, автосброс гранаты по урону, стрелки опасных гранат (событийный трекинг без сканирования ents.GetAll) и кольца перезарядки в Sound ESP.",
        "Исправлены Double Tap и Autofire: устранён холостой выстрел после перезарядки, исправлена остановка Autofire из-за остаточной анимации перезарядки, второй выстрел синхронизирован с клиентским Silent aim и подавлением Anti-Aim, а для полуавтоматов и стандартного оружия HL2 добавлен чистый сброс атаки между выстрелами.",
        "Исправлен Auto Scope на полуавтоматических и болтовых винтовках: добавлен автоматический многоступенчатый выход из прицела (SCAR-20, G3SG1, SSG 08 / SG 008, AWP) после убийства или потери цели, мгновенный выход из зума после выстрела на болтовках, разделение режимов удержания и переключения прицела, а также исправлено ложное определение зума на базах TFA / M9K / CS:S.",
        "Добавлены шапки Деда Мороза на логотипе меню и аватаре в ватермарке, снегопад при открытом меню, анимированная гирлянда с четырьмя режимами, ёлочка активных функций в сайдбаре и тема Winter с инеем по углам.",
        "Добавлены перетаскиваемый отсчёт до Нового года с фейерверком 1 января, праздничные звуки меню с регулировкой громкости, эффект убийства «Ледяной взрыв» и стиль «Вьюга» для ауры и следа игрока.",
        "Добавлены морозное дыхание, тающие снежные следы и иней на оружии и руках (по умолчанию выключены в Настройки → Тема → Новый год).",
    },
    ["2.4"] = {
        "В разделе конфигов можно выбрать профиль из выпадающего списка. Доступны загрузка, обновление и удаление выбранного профиля. После подтверждения обновление записывает текущие настройки под прежним именем и сохраняет резервную копию.",
        "Можно выбрать личные звуки попадания из папки nw_hitsounds (WAV, MP3 и OGG). Команда для открытия меню — neverwin.",
        "Исправлено смещение Silent aim при прыжках и падении с включённым Aim prediction, из-за которого Autofire ожидал при включённом Hit Chance.",
        "Чистый старт по умолчанию: при новом запуске игры игровые функции и бинды сбрасываются к стандартным значениям, а настройки интерфейса (язык, тема, размер меню, клавиша меню, список обновлений) сохраняются.",
        "Исправлена работа Manual AA с Jitter: Manual AA теперь задаёт базовое направление поворота, а Jitter продолжает колебаться вокруг него.",
        "Переработка трассеров пуль: исправлены тайминги предсказания и конфликт с рамками попаданий, из-за которых трассеры пропадали, добавлены сплошные ленты лучей, адаптация свечения при частой стрельбе, улучшен старт из дула оружия (CS:S, M9K, TFA, CW2, ArcCW) и добавлено бета-кольцо попадания в 3D (ESP → Трассеры).",
        "Хитмаркер обновлён до 3D-чисел урона в точке попадания (криты выделяются золотым, убийства — алым) с настройкой размера и цвета.",
        "Добавлен эффект убийства «Молния с неба» (Оружие → Серия убийств).",
        "Обновление интерфейса меню: добавлена вкладка «Избранное» с монохромной иконкой звезды и закреплением настроек кнопкой ★ (сохраняется в nw_favorites.json), а переключатели < > во всех выборах заменены на выпадающие меню.",
        "Добавлена функция и бинд «Паника / Чистый экран» (Бинды → Клавиши): мгновенно скрывает все визуалы, HUD-виджеты, ватермарку и открытое меню, и возвращает всё обратно повторным нажатием.",
        "Добавлен стиль боевых индикаторов «Боковые плашки (с иконками)» в Разное → HUD: располагается над полосой здоровья, использует монохромные иконки и круговой индикатор рассинхронизации FAKE.",
        "Обновлены спидометр и статистика прыжков в стиле KZ/Bhop: подсветка ускорения зелёным/красным, предскорость отрыва (Pre), живой процент Strafe Sync в воздухе и цветной график прироста/потери скорости.",
        "Объединён стек центрального HUD под прицелом: спидометр, Hit Chance, Min Damage, Manual AA, диагностика Rage и классические индикаторы теперь выстраиваются друг под другом без наложений.",
    },
    ["2.3"] = {
        "Логотип, название Neverwin, версия и ник игрока в ватермарке отключаются отдельно.",
        "Добавлен расчётный Min damage для клиентского выбора целей, Autofire и Triggerbot. Ноль отключает порог, неизвестный урон обозначается вопросительным знаком.",
        "Дальний ESP сохраняет минимальный размер рамки. Для dormant-целей до 30 секунд по умолчанию показывается последняя известная позиция с подписью, без дополнительных трассировок и сетевого трафика.",

        "Настройка показа списка обновлений при входе сохраняется между запусками игры.",
        "Для чамсов Shield, Portal и Sphere обновлены материалы моделей.",
        "Anti-aim, Manual AA, Ghost и Spinbot перенесены в Rage → Anti-aim.",
    },
    ["2.2"] = {
        "При удержании гранаты или метательного оружия сохраняется реальное направление взгляда: Anti-aim, ручной yaw, Spinbot, подмена pitch, silent aim и компенсация отдачи не искажают бросок после отпускания кнопки или задержки анимации.",
        "Multipoint использует границы хитбоксов активного набора и матрицы костей с учётом поворота и масштаба; без геометрии остаётся наведение в центр.",
        "Убраны поясняющие строки под настройками во всём меню.",
        "Молния трассера сокращается по существующему пути. Сетевые трассеры учитывают From muzzle; случайный attachment №1 больше не используется.",
        "Перед перезаписью конфига проверяется резервная копия; при сбое выполняется попытка восстановления. Импорт ограничивает распаковку и обрабатывает ошибки кодека.",
        "Glow объединяет цели одного цвета в группы. Chams и Glow используют общий список целей на кадр.",
        "Chams устанавливает материал один раз за проход и проверяет локального игрока до отрисовки.",
        "Добавлены общая дальность эффектов, лимит ближайших целей, затухание Chams с расстоянием и Glow только на текущей цели сканера Rage.",
        "Auto Peek проверяет препятствия на пути назад, ожидает земли и готового оружия. Маркер показывает точку возврата и блокировку пути.",
        "Игроки без актуального сетевого состояния исключены из наведения и ESP. Сканер получил лимит дальности и повторно использует предварительный расчёт FOV.",
        "Поиск меню создаёт не более 60 строк результатов и предлагает уточнить широкий запрос.",
        "Добавлен отключённый по умолчанию клиентский сканер Rage: центры / 3 / 5 точек, корпус при закрытой голове, бинд принудительного наведения на корпус и удержание видимой цели.",
        "У сканера общий лимит трассировок за такт, ограниченный список кандидатов, кэш на текущий такт и диагностический HUD. У Hit Chance отдельный лимит проб.",
        "Раздел Aimbot переименован в Rage, добавлены страницы сканера и движения. Auto Stop, Auto Peek и Slow Walk перенесены туда без дублей.",
        "Auto Stop при ручной атаке требует видимую цель и готовое оружие. ESP Preview выключен по умолчанию; сохранённый выбор пользователя не сбрасывается.",
        "Восстановлена прежняя иконка наведения у вкладки Rage.",
        "Добавлен виджет сессии: время, изменение счёта и смертей относительно сброса.",
        "Добавлен монитор кадров: усреднённый FPS, время кадра, пик и график из 60 проб.",
        "ESP выделяет текущую цель клиентского сканера акцентным цветом темы без дополнительных трассировок.",
        "Новые настройки переведены на EN/RU и доступны через поиск. Отдельных профилей оружия нет."
    },
    ["2.1"] = {
        "Новый логотип Eclipse заменил прежний логотип NeverWin.",
        "Добавлены английский и русский языки интерфейса: мгновенное переключение в Settings > Theme. Поиск понимает оба языка.",
        "Переработаны темы Graphite, Obsidian, Slate, Pine и Sand. Cobalt удалён, Graphite выбран по умолчанию; номера остальных сохранённых тем не изменились.",
        "Обновлён watermark: Eclipse с названием и версией, фон в цвет темы, тонкая акцентная линия и сокращение длинных ников. Прежние настройки сохранены.",
        "Misc разделён на движение, камеру, модель оружия, Anti-aim, HUD, ауру, след и шляпу. Дублирующиеся настройки убраны по всему меню.",
        "Поиск находит настройки по названию, разделу, ConVar и вариантам выбора; результат открывает нужную вкладку и подсвечивает настройку.",
        "Бинды поддерживают переключение и удержание, восстанавливают прежние значения после отпускания и не срабатывают при вводе текста или потере фокуса. Виджет показывает режим и состояние.",
        "Hit Chance оценивает вероятность попадания одной пули с учётом разброса и препятствий: порог, 32/64/128 проб и индикатор. Для неподдерживаемого оружия оценка помечается как неизвестная.",
        "Hit Chance ограничивает только автоматическую стрельбу. Ручные выстрелы доступны, Auto Scope срабатывает первым, Auto Stop продолжает работать во время ожидания.",
        "Настройки стрельбы собраны в Наведение > Стрельба; из Оружие > Общее добавлен переход.",
        "Manual AA: направления влево, вправо и назад, бинды с переключением или удержанием и индикатор. Ручной yaw приоритетнее автоматического и Spinbot; при атаке или использовании разворот приостанавливается.",
        "Удалены неработающий Fakelag, его настройки, бинд и индикатор. При обновлении текущей сессии старый таймер останавливается, сохранённая частота команд восстанавливается, если доступна.",
        "Загрузка и импорт конфигов проверяют значения и размер файла до применения. Результаты сохранения и удаления проверяются; временные значения удерживаемых биндов не сохраняются.",
        "Сервер раздаёт материалы, иконки, звуки попаданий и серий убийств из папок аддона.",
        "Расширены автоматические Lua-тесты конфигов, поиска, биндов, Hit Chance, Manual AA, переводов и тем. Добавлена документация по установке и проверке.",
        "Версия обновлена до 2.1."
    },
    ["2.0"] = {
        "Скрытое наведение переписано: угол меняется только на такте выстрела, камера остаётся на месте. Серверный аддон не требуется.",
        "Старый серверный вариант доступен в Наведение > Режим > Перенаправление (сервер).",
        "Упреждение движущихся целей учитывает пинг, длительность такта и относительную скорость.",
        "Автонож работает на клиенте без серверного модуля.",
        "Звуки и маркеры попаданий, журнал, серии убийств и сообщения при убийстве работают без серверного аддона.",
        "Причины промахов (разброс, преграда, препятствие, другая цель, упреждение, ошибка наведения) определяются на клиенте.",
        "Журнал входящего урона и указатели направления работают на клиенте.",
        "Собственные трассеры и метки попаданий больше не требуют серверного модуля.",
        "Эффекты убийства переписаны для клиентских ragdoll: растворение, горение, заморозка и левитация видны только вам.",
        "Добавлена компенсация отдачи с настройкой силы в Оружие > Общее.",
        "Добавлены автоклик для полуавтомата, перезарядка пустого магазина и присед в воздухе.",
        "Добавлен виджет наблюдателей: показывает, кто и в каком режиме наблюдает за вами.",
        "Переключатель клиентского режима позволяет вернуться к серверному поведению.",
        "Исправлено влияние отдачи на камеру при разделении реального и отправляемого угла.",
        "Сервер всё ещё требуется для двойного выстрела, бесконечных патронов, быстрого огня, защиты от падения, дополнительных прыжков, ускоренного баннихопа, удаления разброса и чужих трассеров.",
        "Расширены настройки трассеров: стили, материалы, затухание, свечение, градиенты, радужные цвета, метки попаданий и начало от ствола.",
        "На такте скрытого выстрела EyeAngles() возвращает отправляемый угол для предсказания выстрела оружейными базами.",
        "Серверный модуль отключается командой nw_sv_enabled 0 на хосте. nw_status показывает активные функции.",
        "Версия обновлена до 2.0."
    },
    ["1.9.1"] = {
        "Исправлено вращение рук, рукавов и оружия вместе с Anti-aim, Spinbot и Pitch: модель следует реальной камере.",
        "Устранена тряска рук в режимах дрожания и случайного угла.",
        "При активном Anti-aim собственный EyeAngles() возвращает реальный угол камеры.",
        "Исправлено открытие списка обновлений при входе и из меню настроек.",
        "В окно обновлений добавлены кнопки закрытия и отключения показа при входе.",
        "Добавлена команда nw_vmdebug: записывает углы модели около двух секунд в garrysmod/data/neverwin_vmdebug.txt.",
        "Версия обновлена до 1.9.1."
    },
    ["1.9"] = {
        "Список обновлений можно отключить кнопкой и снова включить в настройках.",
        "Удалена функция Wallshot.",
        "График скорости можно включать отдельно от виджета прыжков.",
        "Удалён стиль шляпы Royal Neon Crown, вызывавший ошибки.",
        "Добавлены шляпы и ореолы для целей ESP: игроков и NPC.",
        "Размер меню меняется перетаскиванием края окна или нижнего правого угла.",
        "Добавлен интерактивный предпросмотр ESP с моделью Кляйнера, готовыми моделями и вводом своего пути."
    }
}

local win

local function paintButton(self, w, h)
    local sk = NW.skin
    local hov = self:IsHovered()
    local base = self.nwAccent and sk.accent or sk.row
    local col = hov and (self.nwAccent and sk.sec or sk.rowHov) or base
    draw.RoundedBox(sk.r, 0, 0, w, h, col)
    draw.SimpleText(self.nwText, "nw_ui_text", w / 2, h / 2, self.nwAccent and Color(6, 10, 18) or sk.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    return true
end

local function makeButton(parent, text, accent, onClick)
    local b = vgui.Create("DButton", parent)
    b:SetText("")
    b.nwText = text
    b.nwAccent = accent
    b.Paint = paintButton
    b.DoClick = onClick
    return b
end

function NW.closeChangelog(instant)
    if not IsValid(win) then return end
    local p = win
    win = nil
    p:SetMouseInputEnabled(false)
    p:SetKeyboardInputEnabled(false)
    if instant then
        p:Remove()
        return
    end
    p:AlphaTo(0, 0.15, 0, function(_, pnl) if IsValid(pnl) then pnl:Remove() end end)
end

function NW.openChangelog()
    if NW.isPanic and NW.isPanic() then return end
    if IsValid(win) then
        win:MakePopup()
        return
    end

    local sk = NW.skin
    local w = math.min(580, ScrW() - 40)
    local h = math.min(480, ScrH() - 80)

    win = vgui.Create("DPanel")
    win:SetSize(w, h)
    win:Center()
    win:SetAlpha(0)
    win:AlphaTo(255, 0.2, 0)
    win:MakePopup()
    win:SetKeyboardInputEnabled(true)

    win.Paint = function(_, pw, ph)
        draw.RoundedBox(sk.wr, 0, 0, pw, ph, sk.line)
        draw.RoundedBox(sk.wr, 1, 1, pw - 2, ph - 2, sk.bg)
        draw.SimpleText("NEVERWIN", "nw_ui_tab", 20, 12, sk.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        _G.draw.SimpleText(NW.L("Update log") .. "  |  v" .. NW_VERSION, "nw_ui_small", 20, 33, sk.accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        surface.SetDrawColor(sk.line)
        surface.DrawRect(0, 58, pw, 1)
        surface.DrawRect(0, ph - 56, pw, 1)
    end

    win.OnKeyCodePressed = function(_, key)
        if key == KEY_ESCAPE then NW.closeChangelog() end
    end

    local scroll = vgui.Create("DScrollPanel", win)
    scroll:SetPos(16, 68)
    scroll:SetSize(w - 32, h - 68 - 64)

    local vbar = scroll:GetVBar()
    vbar:SetWide(6)
    vbar.Paint = function() end
    vbar.btnUp.Paint = function() end
    vbar.btnDown.Paint = function() end
    vbar.btnGrip.Paint = function(_, gw, gh)
        draw.RoundedBox(3, 0, 0, gw, gh, sk.accent)
    end

    local innerW = w - 32 - 14

    for _, entry in ipairs(NW.changelog or {}) do
        local head = vgui.Create("DLabel", scroll)
        head:SetFont("nw_ui_tab")
        head:SetTextColor(sk.accent)
        local title = NW.language() == "ru" and (entry.titleRu or (NW.L("Update") .. " " .. tostring(entry.ver))) or entry.title
        head:SetText((title or ("Update " .. tostring(entry.ver))) .. "   " .. tostring(entry.date or ""))
        head:SetTall(26)
        head:Dock(TOP)
        head:DockMargin(0, 6, 0, 4)

        local items = NW.language() == "ru" and NW.changelogRu[entry.ver] or entry.items
        for _, line in ipairs(items or {}) do
            local lbl = vgui.Create("DLabel", scroll)
            lbl:SetFont("nw_ui_text")
            lbl:SetTextColor(sk.text)
            lbl:SetText("•  " .. line)
            lbl:SetWrap(true)
            lbl:SetWide(innerW)
            lbl:SetAutoStretchVertical(true)
            lbl:Dock(TOP)
            lbl:DockMargin(8, 0, 6, 6)
        end
    end

    local close = makeButton(win, "Close", true, function() NW.closeChangelog() end)
    close:SetSize(120, 34)
    close:SetPos(w - 120 - 16, h - 46)

    local never = makeButton(win, "Don't show on join", false, function()
        RunConsoleCommand("cl_nw_changelog", "0")
        chat.AddText(sk.accent, "[Neverwin] ", sk.text, NW.L("Update log disabled. Re-enable it in Settings > Update log."))
        NW.closeChangelog()
    end)
    never:SetSize(170, 34)
    never:SetPos(w - 120 - 16 - 170 - 8, h - 46)
end

local autoDone = false

local function autoShow()
    if autoDone then return end
    autoDone = true
    timer.Simple(2.5, function()
        if NW.cvarOn("cl_nw_changelog") and not (NW.isPanic and NW.isPanic()) then NW.openChangelog() end
    end)
end

hook.Add("InitPostEntity", "nw_changelog_join", autoShow)

if IsValid(LocalPlayer()) then autoShow() end
