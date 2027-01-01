local NW = NW
local ru, en = {}, {}
local catalog = [=[
Show player name|Показывать ник игрока
Damage threshold|Порог урона
New Year|Новый год
Menu logo hat|Шапка на логотипе меню
Player avatar hat|Шапка на аватаре игрока
Selected config|Выбранный конфиг
Snow while menu is open|Снег при открытом меню
My configs|Мои конфиги
Create config|Создать конфиг
Load|Загрузить
Update config|Обновить
Delete config|Удалить
Overwrite config "%s" with your current settings?|Перезаписать конфиг «%s» текущими настройками?
Delete config "%s"?|Удалить конфиг «%s»?
Cancel|Отмена
A config with this name already exists.|Конфиг с таким именем уже есть.
This config no longer exists.|Этот конфиг больше не существует.
Show Neverwin name|Показывать название Neverwin
Show version|Показывать версию
Min damage (0 = off)|Мин. урон (0 = выкл.)
Last known ESP (seconds)|Последняя позиция ESP (сек.)
Last seen|Последняя позиция

Fade chams with distance|Затухание Chams с расстоянием
Chams & Glow budget|Нагрузка Chams и Glow
Effect range (0 = unlimited)|Дальность эффектов (0 = без лимита)
Nearest effect targets (0 = all)|Ближайшие цели эффектов (0 = все)
Glow only on Rage target|Glow только на цели Rage
Shared range and target limit are in Chams. Focus requires Rage scanner.|Общие лимиты находятся в Chams. Для выделения цели нужен сканер Rage.

Scanner range (0 = unlimited)|Дальность сканера (0 = без лимита)
Stop return at obstacles|Останавливать возврат у препятствий
Show return point|Показывать точку возврата
Return blocked|Возврат заблокирован
Returning|Возвращение
Return point|Точка возврата
Showing first 60. Refine your search.|Показаны первые 60. Уточните запрос.

Session & performance|Сессия и производительность
Session widget|Виджет сессии
Frame time graph|График времени кадра
Monitor position|Положение монитора
Bottom left|Снизу слева
Bottom right|Снизу справа
Reset session counters|Сбросить счётчики сессии
Session score and deaths are scoreboard changes since reset, not confirmed kills.|Счёт и смерти — изменения таблицы счёта после сброса, а не подтверждённые убийства.
Rage target|Цель Rage
Highlight scanner target|Выделять цель сканера
Uses the current client scanner target; adds no traces.|Использует текущую цель клиентского сканера без дополнительных трассировок.
Session|Сессия
Score|Счёт
Deaths|Смерти
Peak|Пик

Rage|Rage
Scanner|Сканер
Client scanner|Клиентский сканер
Enable client scanner|Включить клиентский сканер
Visible points only. No penetration or server damage prediction.|Только видимые точки. Без расчёта пробития и серверного урона.
Multipoint|Несколько точек
Centers only|Только центры
3 points|3 точки
5 points|5 точек
Point scale (%)|Масштаб точек (%)
Body aim|Наведение на корпус
Selected hitboxes|Выбранные хитбоксы
Fallback when head is blocked|Корпус при закрытой голове
Body only|Только корпус
Force body aim|Принудительно на корпус
Force body aim supports Toggle / Hold in Binds. Requires client scanner.|Бинд наведения на корпус поддерживает переключение и удержание. Нужен клиентский сканер.
Keep visible target|Удерживать видимую цель
Performance|Производительность
Trace budget per tick|Лимит трассировок за такт
Candidate limit|Лимит проверяемых целей
Scanner diagnostics|Диагностика сканера
Budget covers scanner traces; Hit Chance has its own sample limit.|Лимит действует на сканер; у Hit Chance отдельное число проб.
Scan budget reached|Лимит сканирования исчерпан
No visible point|Нет видимой точки
head|голова
chest|грудь
stomach|живот

Language|Язык
Language changes immediately. EN / RU|Язык меняется сразу. EN / RU
Aimbot|Наведение
Weapon|Оружие
ESP|ESP
World|Мир
Misc|Разное
Chat|Чат
Binds|Бинды
Settings|Настройки
Config|Конфиги
Movement|Движение
Camera|Камера
Viewmodel|Модель оружия
Anti-aim|Анти-аим
HUD|HUD
Aura|Аура
Trail|След
Hat|Шляпа
Targets|Цели
FOV circle|Круг FOV
Shooting|Стрельба
General|Общее
Spread|Разброс
Hitlog|Журнал попаданий
Hit sound|Звук попадания
Hit marker|Маркер попадания
Hurt|Полученный урон
Killstreak|Серия убийств
Box|Рамка
Bars|Полосы
Info|Информация
Extra|Дополнительно
Lines|Линии
Chams|Материалы
Style|Стиль
Tracers|Трассеры
Glow|Свечение
Sound|Звук
Night|Ночь
Color|Цвет
Bloom|Блум
Skybox|Небо
Fog|Туман
Lighting|Освещение
Crosshair|Прицел
Weather|Погода
Killsay|Сообщение при убийстве
Messages|Сообщения
Keys|Клавиши
Widget|Виджет
Theme|Тема
Shape|Геометрия
Watermark|Вотермарк
Radar|Радар
Update log|Обновления
Enable aimbot|Включить наведение
Mode|Режим
Silent (client)|Скрытый (клиент)
Normal|Обычный
Magic bullet (server)|Перенаправление (сервер)
Aim prediction|Упреждение цели
Client-side mode|Клиентский режим
On: silent aim, autoknife, hitsounds, hitlog, misses, hurt arrows, own tracers and kill FX run fully on your client. Off: old server-assisted behaviour.|Вкл.: скрытое наведение, нож, звуки, журнал, промахи, указатели урона, трассеры и эффекты убийства работают на клиенте. Выкл.: используется серверный режим.
FOV radius|Радиус FOV
Smoothing speed|Скорость сглаживания
Players|Игроки
NPCs|NPC
Aim through walls|Наведение через стены
Target selection|Выбор цели
Priority|Приоритет
Distance|Дистанция
Lowest HP|Меньше здоровья
Highest HP|Больше здоровья
Prefer|Предпочитать
None|Нет
Hitbox|Хитбокс
Aim at|Точка наведения
Head|Голова
Chest|Грудь
Stomach|Живот
Closest|Ближайшая
Auto|Авто
Show FOV|Показывать FOV
Rainbow FOV|Радужный FOV
Automatic fire|Автоматическая стрельба
Autofire|Автоогонь
Triggerbot|Триггербот
Autofire uses the aim target; Triggerbot uses the crosshair.|Автоогонь стреляет по выбранной цели, триггербот — по цели под прицелом.
Hit Chance|Шанс попадания
Enable Hit Chance|Проверять шанс попадания
Minimum Hit Chance (%)|Минимальный шанс (%)
Accuracy / cost|Точность / нагрузка
32 samples (fast)|32 луча (быстро)
64 samples (balanced)|64 луча (баланс)
128 samples (precise)|128 лучей (точнее)
Show Hit Chance near crosshair|Шанс рядом с прицелом
Estimated hitscan chance; 0% disables the threshold.|Оценка для пуль. Порог 0% отключает фильтр.
Per bullet/pellet, with obstacles. No penetration prediction.|Расчёт для одной пули или дробины, с учётом преград, без пробития стен.
Manual shots are free. Unknown spread blocks auto shots.|Ручные выстрелы свободны. Неизвестный разброс блокирует автоогонь.
Auto scope|Автоприцеливание
Auto scope on target|Приближать при наличии цели
Auto scope on any ADS weapon|Разрешить любое оружие с ADS
Wait for zoom before shot|Ждать приближения до выстрела
No recoil|Без отдачи
Recoil control|Компенсация отдачи
Recoil control strength (%)|Сила компенсации (%)
Rapid fire (server)|Быстрый огонь (сервер)
Double tap (server)|Двойной выстрел (сервер)
Auto-click semi-auto weapons|Автоклик для полуавтомата
Auto reload on empty clip|Перезарядка пустого магазина
Infinite ammo (server)|Бесконечные патроны (сервер)
Melee|Ближний бой
Autoknife|Автонож
Autoknife range|Дистанция ножа
Show weapon spread|Показывать разброс оружия
Outline|Контур
Filled|Заливка
Gradient|Градиент
Dashed (Rot)|Штрихи (вращение)
Circle + Cross|Круг и крест
Scale (%)|Масштаб (%)
Opacity|Непрозрачность
Opacity (%)|Непрозрачность (%)
Dark outline|Тёмный контур
Show spread angle (deg)|Угол разброса (градусы)
Rainbow spread|Радужный разброс
Spread color|Цвет разброса
Lifetime (s)|Время отображения (с)
Max lines|Количество строк
Output|Вывод
Screen|Экран
Both|Оба
Log misses|Записывать промахи
Log damage taken|Записывать полученный урон
Volume (%)|Громкость (%)
Different pitch on kill|Другой тон при убийстве
Damage numbers|Числа урона
Marker size|Размер маркера
Edge flash on hit|Вспышка при попадании
Damage direction arrows|Направление полученного урона
Lifetime (sec)|Время отображения (с)
Radius from crosshair|Расстояние от прицела
Arrow size|Размер стрелки
Arrow color|Цвет стрелки
Killstreak announcements|Оповещения о сериях убийств
Also on NPC kills|Учитывать убийства NPC
Time window (sec)|Интервал серии (с)
Play sound|Воспроизводить звук
Own sounds go to sound/killstreaks/|Свои звуки: sound/killstreaks/
Names: double, triple, ultra, rampage (.wav .mp3 .ogg)|Имена файлов: double, triple, ultra, rampage (.wav .mp3 .ogg)
Preview DOUBLE KILL|Прослушать DOUBLE KILL
Preview RAMPAGE|Прослушать RAMPAGE
Kill effect|Эффект убийства
Off|Выкл.
Phantom lotus|Призрачный лотос
Solar flare|Солнечная вспышка
Prism burst|Призматический взрыв
Crimson eclipse|Багровое затмение
Teammates|Союзники
Max distance (0 = off)|Дальность (0 = без ограничения)
3D ESP Preview|Предпросмотр ESP
Enable 3D ESP Preview window|Окно предпросмотра ESP
Keep preview visible on all tabs|Показывать на всех вкладках
Auto-rotate preview model|Вращать модель автоматически
Paste any custom model (models/...) in the preview window|Свою модель (models/...) можно задать в окне предпросмотра.
2D box|Рамка 2D
Box style|Стиль рамки
Full|Полная
Corner|Углы
Rounded|Скруглённая
2D box width (%)|Ширина рамки 2D (%)
Thickness|Толщина
Corner length (%)|Длина углов (%)
Rounding radius|Радиус скругления
Box outline|Контур рамки
Box fill|Заливка рамки
Solid|Сплошная
Top fade|Затухание сверху
Dual gradient|Двойной градиент
Fill opacity (%)|Непрозрачность заливки (%)
Box glow & gradient|Свечение и градиент рамки
Box neon glow|Свечение рамки
Box glow size|Размер свечения рамки
Box glow intensity (%)|Сила свечения рамки (%)
2-color gradient box|Двухцветная рамка
Gradient second color|Второй цвет градиента
Health bar|Полоса здоровья
Bar side|Положение полосы
Left|Слева
Right|Справа
Top|Сверху
Bottom|Снизу
Smooth animated HP bar|Плавная анимация здоровья
Health number on bar|Число здоровья на полосе
Bar neon glow|Свечение полосы
Glow intensity (%)|Сила свечения (%)
Gradient bar fill|Градиент полосы
Gradient to second color|Переход ко второму цвету
Second color|Второй цвет
Armor bar|Полоса брони
Ammo bar & effects|Патроны и эффекты
Bottom ammo bar|Полоса патронов снизу
Ammo count text|Количество патронов
Name|Имя
HP text|Здоровье текстом
Flags|Флаги
Avatar|Аватар
Avatar max size|Размер аватара
Skeleton & Head|Скелет и голова
Skeleton|Скелет
Skeleton thickness|Толщина скелета
Skeleton neon glow|Свечение скелета
Head indicator|Индикатор головы
Head style|Стиль головы
Sphere|Сфера
Octagon|Восьмиугольник
Shield|Щит
3D box|Рамка 3D
3D View / Barrel lines|Линии взгляда 3D
Line length|Длина линии
3D Hitbox wireframe|Каркас хитбоксов 3D
Hitboxes through walls|Хитбоксы через стены
Target China Hat / 3D Halo|Шляпы и ореолы целей
Enable Target China Hat|Шляпы на целях
Sync with Local China Hat|Как у своего персонажа
Hat style|Стиль шляпы
China Hat (Samurai Cone)|Коническая шляпа
3D Halo Ring|Кольцевой ореол
Cyber Hex Halo|Шестиугольный ореол
Radius|Радиус
Cone height|Высота конуса
Height offset above head|Высота над головой
Show neon ribs & rim outline|Рёбра и контур обода
Rotate animation|Анимация вращения
2-color gradient|Двухцветный градиент
Color mode|Режим цвета
ESP Color (Vis/HP/Style)|Цвет ESP (видимость / HP / стиль)
Custom Hat Color|Свой цвет шляпы
Target Hat primary color|Основной цвет шляп целей
Target Hat secondary color|Второй цвет шляп целей
Grenade & Projectile Trajectory|Траектории гранат и снарядов
Enable trajectory preview|Предпросмотр траектории
Track grenades|Отслеживать гранаты
Me|Свои
Others|Чужие
Everyone|Все
Always preview|Постоянный предпросмотр
Show 3D blast radius ring|Радиус взрыва 3D
Show wall / floor bounce markers|Метки отскоков
Trajectory line width|Толщина траектории
Rainbow trajectory|Радужная траектория
Trajectory color|Цвет траектории
Dropped weapons ESP|Оружие на земле
Items max distance|Дальность предметов
Enable snaplines|Линии до целей
Origin|Начало линии
Center (Crosshair)|Центр (прицел)
Center (Body)|Центр (тело)
Line width|Ширина линии
Target point|Точка цели
Feet|Ноги
Line style|Стиль линии
Neon glow|Свечение
Target endpoint dot|Точка на конце линии
Hidden color|Цвет за преградой
Visible color|Цвет видимой цели
Different color when visible|Другой цвет видимой цели
Rainbow ESP|Радужный ESP
By health|По здоровью
ESP font|Шрифт ESP
Text neon outer glow|Свечение текста
Weapon chams|Материалы оружия
Weapon material|Материал оружия
Weapon opacity (%)|Непрозрачность оружия (%)
Weapon rainbow|Радужное оружие
Hands chams|Материалы рук
Hands material|Материал рук
Hands opacity (%)|Непрозрачность рук (%)
Hands rainbow|Радужные руки
Local chams|Материалы своего персонажа
Local material|Материал своего персонажа
Local opacity (%)|Непрозрачность персонажа (%)
Local rainbow|Радужный персонаж
Flat|Плоский
Shiny|Глянцевый
Wireframe|Каркас
Lit|Освещённый
Material|Материал
Through walls|Через стены
Bullet tracers|Трассеры пуль
Show bullets of|Показывать пули
Local player|Свой персонаж
From muzzle|От ствола
Laser (glow + core)|Лазер (свечение и луч)
Phys beam|Физический луч
Tool tracer|Луч инструмента
Lightning|Молния
Trail laser|Лазерный след
Rope|Верёвка
Beam|Луч
Tracer color|Цвет трассера
Fade out|Затухание
Retract to hit point|Сжимать к точке попадания
Hold then fade|Задержка и затухание
Lightning jitter|Разброс молнии
Impact marks|Метки попаданий
Bullet impacts|Попадания пуль
Impact box size|Размер метки
Impact|Попадание
Fade with distance|Затухание по дистанции
Sound ESP|Звуковой ESP
Footsteps|Шаги
Jumps and landings|Прыжки и приземления
Only sounds behind walls|Только звуки за стеной
Rings in the world|Кольца в мире
Rings on the radar|Кольца на радаре
Ring lifetime (sec)|Время жизни кольца (с)
Ring color|Цвет кольца
Max distance|Максимальная дальность
Night mode|Ночной режим
Night intensity (%)|Интенсивность ночи (%)
Color tint|Цветовой фильтр
Tint strength (%)|Сила фильтра (%)
Contrast|Контраст
Brightness|Яркость
Saturation|Насыщенность
Enable Bloom|Включить блум
Bloom preset|Профиль блума
Soft Dreamy|Мягкое свечение
Cyberpunk Neon|Неоновый
Heaven Glow|Светлый
Anamorphic|Анаморфный
Intensity|Интенсивность
Brightness threshold (%)|Порог яркости (%)
Blur spread X|Размытие по X
Blur spread Y|Размытие по Y
Smoothness passes|Проходы сглаживания
Color vibrancy (%)|Насыщенность цвета (%)
Bloom tint|Оттенок блума
Rainbow bloom|Радужный блум
Custom skybox|Своё небо
Skybox theme|Тема неба
Starry Night (Cosmos)|Звёздная ночь (космос)
Purple Nebula|Фиолетовая туманность
Crimson Sunset|Багровый закат
Anime Sky|Аниме-небо
Pitch Black Void|Чёрная пустота
Custom Gradient|Свой градиент
Horizon color|Цвет горизонта
Zenith color|Цвет зенита
Starry sky|Звёзды на небе
Star density|Плотность звёзд
Nebula glow clouds|Облака туманности
Shooting stars|Падающие звёзды
Sky rotation speed|Скорость вращения неба
Rainbow sky|Радужное небо
Custom fog|Свой туман
Fog start|Начало тумана
Fog end|Конец тумана
Fog density (%)|Плотность тумана (%)
Fog color|Цвет тумана
Fullbright|Полное освещение
Custom crosshair|Свой прицел
Hide the default crosshair|Скрыть стандартный прицел
Cross|Крест
T-shape|Т-образный
Dot|Точка
Circle|Круг
Cross + dot|Крест с точкой
Gap|Зазор
Gap grows with speed|Зазор зависит от скорости
Rainbow|Радужный цвет
Type|Тип
Rain|Дождь
Snow|Снег
Sakura Petals|Лепестки сакуры
Amount|Количество
Wind|Ветер
Hide indoors|Скрывать в помещении
BunnyHop & strafing|Прыжки и стрейфы
BunnyHop|Баннихоп
Autostrafe|Автострейф
Autostrafe mode|Режим автострейфа
Legit|Плавный
Aggressive|Агрессивный
Directional|По направлению
Auto-shift while bhopping|Автобег при прыжках
Rage bhop|Ускоренный баннихоп
Boost per jump (%)|Ускорение за прыжок (%)
Max speed (u/s)|Максимальная скорость (ед/с)
Works in all directions (W/A/S/D) in singleplayer, listen server host & admins.|Работает во всех направлениях (W/A/S/D) в одиночной игре, у хоста и администраторов.
Double jump|Двойной прыжок
Double jump (server)|Двойной прыжок (сервер)
Air jump power|Сила прыжка в воздухе
Extra jumps|Дополнительные прыжки
Shooting movement|Движение при стрельбе
Auto stop|Автоостановка
Auto peek|Автовозврат
Slow walk|Медленная ходьба
Slow walk speed (%)|Скорость ходьбы (%)
Jumping|Прыжки
Edge jump|Прыжок с края
Air duck|Присед в воздухе
No fall damage (server)|Без урона от падения (сервер)
World FOV|Поле зрения мира
Custom FOV|Свой FOV
FOV|FOV
Third person|Третье лицо
Camera distance|Дистанция камеры
Fade when scoped|Скрывать модель при прицеливании
Scoped model opacity (%)|Видимость модели при прицеле (%)
Camera Strafe Tilt|Наклон камеры при стрейфе
Camera strafe tilt|Наклон камеры
Max tilt angle (deg)|Максимальный наклон (°)
Invert tilt direction|Обратный наклон
Aspect ratio|Соотношение сторон
Aspect preset|Формат экрана
Custom|Свой
4:3 Stretched (1.33)|4:3 растянуто (1.33)
5:4 Stretched (1.25)|5:4 растянуто (1.25)
16:10 Stretched (1.60)|16:10 растянуто (1.60)
16:9 Default (1.78)|16:9 стандарт (1.78)
21:9 Ultrawide (2.33)|21:9 широкий (2.33)
1:1 Square (1.00)|1:1 квадрат (1.00)
Ratio|Соотношение
Viewmodel FOV|FOV модели оружия
Viewmodel FOV value|Значение FOV модели
Viewmodel position & Roll|Положение и поворот модели
Viewmodel offset|Смещение модели
Viewmodel Roll (deg)|Поворот модели (°)
Viewmodel Sway & Strafe|Покачивание и стрейф модели
Viewmodel Sway & Tilt|Покачивание и наклон модели
Turn sway intensity (%)|Покачивание при повороте (%)
Strafe roll angle (deg)|Наклон при стрейфе (°)
Backwards|Назад
Jitter|Дрожание
Sideways|Вбок
Random|Случайный
Pitch|Вертикальный угол
Down|Вниз
Up|Вверх
Jitter range|Диапазон дрожания
Ghost model|Призрачная модель
Ghost|Призрак
Ghost opacity (%)|Непрозрачность призрака (%)
Manual AA|Ручной анти-аим
Manual direction|Ручное направление
Automatic|Автоматически
Back|Назад
Show manual direction|Индикатор направления
Assign left/right/back keys in Binds. Press again to return to automatic; Hold restores the previous direction.|Назначьте клавиши влево, вправо и назад в Биндах. Повторное нажатие возвращает авторежим, удержание восстанавливает предыдущее направление.
Spinbot|Вращение
Spin speed (deg/s)|Скорость вращения (°/с)
Speedometer|Спидометр
Combat indicators|Боевые индикаторы
Indicators|Индикаторы
Show aimbot target|Показывать цель наведения
Distance from crosshair|Расстояние от прицела
Jump stats|Статистика прыжков
Drag it with the mouse while the menu is open|Перетаскивайте мышью при открытом меню.
Jump stats widget|Виджет прыжков
Speed graph|График скорости
Graph window (sec)|Длина графика (с)
Reset widget position|Сбросить положение виджета
Keystrokes HUD|Нажатия клавиш
Enable Keystrokes HUD|Показывать нажатия клавиш
Show mouse buttons|Кнопки мыши
Show CPS counter|Счётчик кликов
Show SPACE bar|Клавиша пробела
Show SHIFT / CTRL row|Клавиши SHIFT / CTRL
Key press neon glow|Свечение нажатых клавиш
Widget scale (%)|Масштаб виджета (%)
Background opacity (%)|Непрозрачность фона (%)
Rainbow accent|Радужный акцент
Player Aura|Аура персонажа
Enable Player Aura|Включить ауру
3D Aura ring & field|Кольцо и поле 3D
Aura style|Стиль ауры
Neon Ring + Glow|Кольцо и свечение
Dual Rotating Rings|Два вращающихся кольца
Energy Waves|Энергетические волны
3D Cylinder Barrier|Цилиндрический барьер
Hexagram Star|Гексаграмма
Orbiting Spheres|Орбитальные сферы
Aura radius|Радиус ауры
Barrier height|Высота барьера
Animation speed|Скорость анимации
Aura opacity (%)|Непрозрачность ауры (%)
Breathing pulse|Пульсация
Self halo glow|Свечение своего персонажа
Dynamic light around me|Освещение вокруг персонажа
Dynamic light|Динамический свет
Light radius|Радиус света
Light brightness|Яркость света
Aura colors|Цвета ауры
Rainbow aura|Радужная аура
Secondary gradient color|Второй цвет градиента
Local Player Trail|След персонажа
Enable Player Trail|Включить след
Trail style|Стиль следа
Neon Ribbon|Светящаяся лента
Dual Foot Beams|Двойные лучи у ног
Glowing Orbs|Светящиеся сферы
Energy Rings|Энергетические кольца
Electric Lightning|Электрические молнии
Trail lifetime (sec)|Время жизни следа (с)
Trail width|Ширина следа
Height offset|Смещение по высоте
2-color gradient trail|Двухцветный след
Rainbow trail|Радужный след
Trail primary color|Основной цвет следа
Trail secondary color|Второй цвет следа
China Hat / 3D Halo|Шляпа / Ореол 3D
Show in first person too|Показывать от первого лица
Rainbow hat|Радужная шляпа
Hat primary color|Основной цвет шляпы
Hat secondary color|Второй цвет шляпы
Delay (sec)|Задержка (с)
Cooldown (sec)|Интервал (с)
One message per line. Vars: {name} {part} {weapon} {hp} {kills}|Одно сообщение на строку. Переменные: {name} {part} {weapon} {hp} {kills}
Preview message|Проверить сообщение
Keybinds|Назначения клавиш
Click a row, then press a key. ESC cancels, Backspace clears|Нажмите строку, затем клавишу. ESC — отмена, Backspace — очистить.
Show on-screen notifications|Экранные уведомления
Bind list widget|Виджет биндов
Bind list|Список биндов
Show disabled binds too|Показывать выключенные бинды
Accent color|Цвет акцента
Element rounding|Скругление элементов
Window rounding|Скругление окна
Dynamic Window Size|Размер окна
Drag any window edge or the bottom-right corner to stretch or narrow|Изменяйте размер за любой край окна или нижний правый угол.
Menu width|Ширина меню
Menu height|Высота меню
Reset window size & position|Сбросить размер и положение
Reset|Сброс
Reset menu style|Сбросить оформление меню
Position|Положение
Top right|Вверху справа
Top left|Вверху слева
Show logo|Показывать логотип
Show name|Показывать имя
Show ping|Показывать пинг
Show FPS|Показывать FPS
Show time|Показывать время
Rounding|Скругление
Rainbow watermark|Радужный вотермарк
Watermark color|Цвет вотермарка
Spectator list|Наблюдатели
Show who is spectating you|Кто наблюдает за вами
List opacity (%)|Непрозрачность списка (%)
Reset spectator list position|Сбросить положение списка
Size|Размер
Range (units)|Дальность (единицы)
Rotate with view|Вращать за взглядом
Reset radar position|Сбросить положение радара
Show update log on server join|Показывать обновления при входе
Show update log now|Открыть список обновлений
Save current settings|Сохранить текущие настройки
Save config|Сохранить конфиг
Saved configs (LMB/RMB)|Конфиги (ЛКМ / ПКМ)
(no configs yet)|(конфигов пока нет)
Share config|Обмен конфигами
Copy settings|Скопировать настройки
Import pasted config|Импортировать код
Other|Другое
Reset all to default|Сбросить всё
English / Русский|English / Русский
Search settings...|Поиск настроек...
Clear search|Очистить поиск
No settings found|Ничего не найдено
Found|Найдено
Enter — open|Enter — открыть
Config name...|Имя конфига...
Paste config code...|Вставьте код конфига...
Open menu|Открыть меню
Master switch|Главный переключатель
Show spread|Показывать разброс
Player aura|Аура персонажа
Player trail|След персонажа
China hat|Шляпа
ESP China hat|Шляпы ESP
Grenade traj|Траектория гранат
Snaplines|Линии до целей
Keystrokes|Нажатия клавиш
AA ghost|Призрак AA
Bunnyhop|Баннихоп
No fall damage|Без урона от падения
Pitch down|Наклон вниз
Pitch up|Наклон вверх
Double tap|Двойной выстрел
Manual AA left|Ручной AA влево
Manual AA right|Ручной AA вправо
Manual AA back|Ручной AA назад
Hurt arrows|Указатели урона
LEFT|ВЛЕВО
RIGHT|ВПРАВО
BACK|НАЗАД
ON|ВКЛ
OFF|ВЫКЛ
HOLD|УДЕРЖ
TOGGLE|ПЕРЕКЛ
Mode: HOLD|Режим: удержание
Mode: TOGGLE|Режим: переключение
press a key...|нажмите клавишу...
no active binds|нет активных биндов
Toggle: press to switch. Hold: active while pressed; restores previous value on release.|Переключение — по нажатию. Удержание — до отпускания, затем восстанавливается прежнее значение.
Config saved: |Конфиг сохранён: 
Config loaded: |Конфиг загружен: 
Config deleted: |Конфиг удалён: 
Could not save: |Не удалось сохранить: 
Could not load: |Не удалось загрузить: 
Could not delete: |Не удалось удалить: 
Enter a config name (a-z, 0-9, _ and -)|Введи имя конфига (a-z, 0-9, _ и -)
Invalid config code|Неверный код конфига
Could not read config code|Не удалось прочитать код конфига
Config imported|Конфиг импортирован
All settings reset|Все настройки сброшены
Menu style reset|Стиль меню сброшен
Could not pack config|Не удалось упаковать конфиг
HC -- / waiting for target|HC -- / ожидание цели
READY|ГОТОВ
WAIT|ЖДАТЬ
unknown spread|неизвестный разброс
projectile unsupported|снаряды не поддерживаются
hull bullets unsupported|объёмные пули не поддерживаются
no target|нет цели
Arial|Arial
Comic Sans MS|Comic Sans MS
Roboto|Roboto
Tahoma|Tahoma
Verdana|Verdana
X|X
Y|Y
Z|Z
Arrow radius|Радиус стрелок
Dashed|Штрихи
Dotted|Пунктир
ESP color|Цвет ESP
Fade|Затухание
Glowing Ring|Светящееся кольцо
Hands|Руки
Laser|Лазер
Line thickness|Толщина линии
Off-screen arrows|Заэкранные стрелки
Portal|Портал
Pulse|Пульсация
Sharp|Чёткий
Show hitboxes|Показывать хитбоксы
Soft|Мягкий
View lines|Линии взгляда
World items|Предметы в мире
ENABLED|ВКЛЮЧЕНО
DISABLED|ВЫКЛЮЧЕНО
3D ESP PREVIEW|ПРЕДПРОСМОТР ESP
SPIN|ВРАЩАТЬ
DOCK|ЗАКРЕПИТЬ
APPLY|ПРИМЕНИТЬ
Kleiner (Default)|Кляйнер (по умолчанию)
My Player Model|Модель моего персонажа
Preset: |Модель: 
LMB: Rotate  /  RMB: Height  /  Wheel: Zoom|ЛКМ: вращение  /  ПКМ: высота  /  Колесо: масштаб
Close|Закрыть
Don't show on join|Не показывать при входе
Update|Обновление
Update log disabled. Re-enable it in Settings > Update log.|Список обновлений отключён. Включить: Настройки > Обновления.
Model not found: |Модель не найдена: 
Preview model: |Модель предпросмотра: 
Config code copied (%d characters)|Код конфига скопирован (%d символов)
Winter|Зима
Menu garland|Гирлянда в меню
Garland mode|Режим гирлянды
Accent|В цвет акцента
Running|Бегущие огни
Twinkle|Плавное мерцание
Sidebar Christmas tree|Ёлочка в сайдбаре
New Year countdown widget|Виджет отсчёта до Нового года
Reset countdown position|Сбросить позицию отсчёта
Holiday UI sounds|Новогодние звуки меню
Holiday sound volume (%)|Громкость новогодних звуков (%)
Happy New Year|С Новым годом
Active|Активно
d|д
Floating damage numbers|Всплывающие цифры урона
Highlight crits & kills|Выделять криты и убийства
Number size|Размер цифр
Impact ring (beta)|Кольцо попадания (тест)
Frost supernova|Ледяная сверхновая
Astral thunder|Астральный гром
Void vortex|Вихрь бездны
Orbital beam|Орбитальный луч
Soul ascension|Вознесение душ
Plasma nova|Плазменная сверхновая
Cyber shatter|Кибер-осколки
Preview kill effect|Проверить эффект убийства
Cyber Synthwave|Кибер-синтвейв
Blood Moon|Кровавая луна
Emerald Cosmos|Изумрудный космос
Golden Horizon|Золотой горизонт
Arctic Eclipse|Арктическое затмение
Blizzard|Вьюга
Favorites|Избранное
Favorite settings|Избранные настройки
Click the star icon on any setting to pin it here.|Нажмите на звёздочку рядом с любой настройкой, чтобы закрепить её здесь.
Manage|Управление
Clear favorites|Очистить избранное
Panic / Clean screen|Паник-кнопка (чистый экран)
Indicator style|Стиль индикаторов
Classic|Классический
Side pills (icons)|Боковые плашки (с иконками)
Lua|Lua
Scripts|Скрипты
Script UI|Меню скриптов
Editor|Редактор
Console|Консоль
Lua scripts|Lua-скрипты
Quick actions|Быстрые действия
Active script controls|Настройки активных скриптов
Script editor|Редактор скриптов
Lua console|Консоль Lua
Create example scripts|Создать примеры скриптов
Reload loaded|Перезагрузить активные
Unload all|Выгрузить все
Refresh list|Обновить список
Save & Load|Сохранить и загрузить
Save only|Только сохранить
Clear editor|Очистить редактор
Clear log|Очистить лог
Unload|Выгрузить
Reload|Обновить
Edit|Код
Confirm?|Точно?
Script name...|Имя скрипта...
No Lua scripts yet. Put .lua.txt files in garrysmod/data/nw_scripts/ or click Create example scripts.|Скриптов пока нет. Положите .lua.txt в garrysmod/data/nw_scripts/ или нажмите «Создать примеры скриптов».
No active script controls. Load a script that uses nw.ui.*|Нет настроек скриптов. Загрузите скрипт с элементами nw.ui.*
Lua console is empty.|Консоль Lua пуста.
Examples created in garrysmod/data/nw_scripts/|Примеры созданы в garrysmod/data/nw_scripts/
Enter a script name (a-z, 0-9, _ and -)|Введите имя скрипта (a-z, 0-9, _ и -)
Script saved & loaded: |Скрипт сохранён и загружен: 
Script saved: |Скрипт сохранён: 
Script unloaded: |Скрипт выгружен: 
Script deleted: |Скрипт удалён: 
Reloaded scripts: |Перезагружено скриптов: 
Shot chams (hit ghost)|Слепок попадания (Shot chams)
Shot chams|Слепок попадания
Only on kill|Только при убийстве
Highlight kill shot|Подсвечивать убийство
Shot material|Материал слепка
Ghost duration (sec)|Длительность слепка (сек)
Shot opacity (%)|Прозрачность слепка (%)
Shot through walls|Слепок сквозь стены
Shot rainbow|Радужный слепок
Frost breath|Морозное дыхание
Snow footprints|Снежные следы
Frosty weapon & hands|Иней на оружии и руках
Freestanding|Фристендинг
Freestanding (edge cover)|Фристендинг (прятать голову за угол)
Auto peek visual|Стиль маркера Auto peek
Tether & aura|Нить и аура
Shot style|Стиль слепка
Model chams|3D-модель (чамс)
Skeleton + Hit capsule|Скелет + капсула кости
Model + Hit capsule|Модель + капсула кости
Penetration & target dot|Индикатор прострела и цели
Penetration dot|Точка прострела
Penetration / target dot|Точка прострела и цели
Show damage next to dot|Показывать урон рядом с точкой
Dot size (px)|Размер точки (пкс)
Neverwin|Neverwin
AIMBOT|АИМБОТ
VISUALS|ВИЗУАЛЫ
MISCELLANEOUS|РАЗНОЕ
PRESETS & UI|ПРОФИЛИ И UI
Save|Сохр.
Compact gear rows|Компактные настройки с шестерёнкой
Speedometer style|Стиль спидометра
KZ style (delta, pre & sync)|KZ-стиль (разгон, pre и синхра)
Floating graph|Парящий график
Velocity Y (%)|Высота Velocity (%)
Min damage override|Подмена мин. урона
Override min damage|Подменённый мин. урон
Hit Chance override|Подмена шанса попадания
Override Hit Chance (%)|Подменённый шанс попадания (%)
On-land auto stop|Автостоп при приземлении
Grenade assist|Помощь с гранатами
Auto grenade release|Автосброс гранаты
Grenade min damage|Мин. урон гранаты
Proximity warning arrows|Стрелки опасных гранат
Glow Rim|Свечение по краям
Overlay rim glow|Контурное свечение поверх скина
Fresnel rim power|Сила контура Френеля
Ragdoll chams|Чамсы на трупах
Ragdolls through walls|Трупы сквозь стены
Weapon overlay glow|Контурное свечение оружия
Soul particles|Частицы душ
Soul trigger|Триггер частиц душ
On death|При гибели
Target aura|Аура целей
Soul count|Количество частиц душ
Soul rainbow|Радужные частицы душ
Reloads and weapons|Перезарядки и оружие
Removals|Удаления
Scope overlay|Оверлей прицела
Default|Стандартный
Gradient lines|Градиентные линии
Clean (no overlay)|Чистый экран (без рамки)
Scope line length|Длина линий прицела
Scope center gap|Зазор в центре прицела
Scope line thickness|Толщина линий прицела
Dynamic spread gap|Динамический зазор от движения
Scope rainbow|Радужные линии прицела
Remove screen flash|Убрать ослепление экрана
Reduce smoke clutter|Ослабить плотность дыма
Auto-clear decals|Автоочистка декалей
Bypass post-processing|Отключить постобработку карты
Clear decals now|Очистить декали сейчас
Ragdoll physics|Физика трупов
Zero gravity|Нулевая гравитация
Force launch|Запуск от удара
Heavy drop|Тяжёлое падение
Ragdoll force (%)|Сила разлёта трупов (%)
Fast ladder|Быстрая лестница
Visual recoil|Визуальная отдача
No visual recoil|Убрать визуальную отдачу
No screen shake|Убрать тряску экрана
No viewmodel recoil|Стабильная модель оружия
Scope options|Настройки оптики
Scope zoom scale (%)|Масштаб зума (%)
Instant scope|Мгновенный зум
Show weapon in scope|Оружие в прицеле
Inline control binds|Бинды на элементы меню
Clear inline binds|Сбросить бинды элементов
Add bind|Добавить бинд
No key|Нет клавиши
Press a key...|Нажмите клавишу...
Toggle|Переключение
Hold|Удержание
New value|Новое значение
Enabled|Включено
Disabled|Выключено
Show in Binds|Показывать в списке
World modulation|Модуляция мира
Custom world color|Свой цвет мира
Props & Asus|Пропы и Asus
Prop opacity / Asus (%)|Прозрачность пропов / Asus (%)
Custom prop color|Свой цвет пропов
Skybox preset|Пресет неба
Pink Sunset|Розовый закат
Midnight Clouds|Полуночные облака
Aurora Night|Северное сияние
Crimson Dusk|Багровые сумерки
Sakura Twilight|Сакуровые сумерки
Solaris Nebula|Туманность Солярис
Neon Tokyo Night|Неоновый Токио
Sky brightness (%)|Яркость неба (%)
Sky tint|Оттенок неба
Atmosphere & stars|Атмосфера и звёзды
Sun / Moon glow|Свечение солнца / луны
Sun pitch (deg)|Высота солнца (°)
Sun yaw (deg)|Азимут солнца (°)
Auto-match fog to sky|Подбирать туман под небо
Event logs|Экранные логи событий
On-screen event log|Экранный лог событий
Log hits & kills|Записывать попадания и убийства
Log keybind toggles|Записывать переключения биндов
Log lifetime (sec)|Длительность показа лога (с)
Max log entries|Максимум записей в логе
Small Pixel|Мелкий пиксельный (Small Pixel)
Pixel (Tahoma)|Пиксельный (Tahoma)
Segoe UI|Segoe UI
Consolas|Consolas
Courier New|Courier New
Lucida Console|Lucida Console
Trebuchet MS|Trebuchet MS
Calibri|Calibri
Event log position|Позиция лога событий
Top center|Сверху по центру
Custom (drag)|Своя (перетаскивание)
Event log (drag to move)|Лог событий (перетащите мышкой)
Backtrack|Бэктрек
Backtrack window (ms)|Окно бэктрека (мс)
Backtrack chams|Чамсы бэктрека
Backtrack style|Стиль бэктрека
Last tick|Последний тик
All ticks|Все тики (шлейф)
Best tick|Лучший тик
Backtrack material|Материал бэктрека
Backtrack opacity (%)|Прозрачность бэктрека (%)
Backtrack through walls|Бэктрек сквозь стены
Backtrack gradient|Градиент бэктрека
Backtrack rainbow|Радужный бэктрек
Backtrack primary color|Основной цвет бэктрека
Backtrack secondary color|Второй цвет бэктрека
Flash on hit|Вспышка при попадании (Neverwin)
Flash style|Стиль вспышки
Neverwin Vignette|Виньетка Neverwin
Healthshot Glow|Свечение Healthshot
Crosshair Pulse|Импульс прицела
Flash duration (sec)|Длительность вспышки (с)
Flash intensity (%)|Интенсивность вспышки (%)
Kill FOV kick|Толчок FOV при убийстве
Custom flash color|Свой цвет вспышки
Preview hit flash|Проверить вспышку
Arrow style|Стиль стрелок
Neverwin Arc|Дуга Neverwin
Chevron|Шеврон
Arc + Chevron|Дуга + шеврон
Glow & outline|Свечение и обводка
Show damage number|Показывать число урона
Smooth pulse & kick|Плавная пульсация и отдача
Preview damage arrow|Проверить индикатор урона
Spectators|Зрители
nobody is watching you|никто не наблюдает
Air time|Время в воздухе
Max speed|Макс. скорость
Strafe sync|Синхр. стрейфов
Takeoff speed|Скорость взлёта
kills in a row|убийств подряд
1st person|1-е лицо
3rd person|3-е лицо
free cam|свободная камера
fixed|фикс. камера
spectating|наблюдает
ESP PREVIEW|ПРЕДПРОСМОТР 3D ESP
Custom model path...|Свой путь к модели...
Enter model path (.mdl)|Введите путь к модели (.mdl)
STAND|СТОЯ
AIM|ПРИЦЕЛ
CROUCH|СИДЯ
VIS|ВИДИМ
WALL|СТЕНА
EDIT|РЕДАКТ
Click to toggle|Клик — переключить
Double-click to reset view|Двойной клик — сброс камеры
Entities|Сущности
Grenade countdown timer|Таймер до взрыва гранаты
OOF arrow style|Стиль стрелок вне экрана
Classic triangle|Классический треугольник
Neverwin curved glow|Изогнутое свечение Neverwin
Arrow glow|Свечение стрелок
Arrow pulse|Пульсация стрелок
Arrow distance|Дистанция у стрелок
Hands overlay glow|Свечение поверх рук
Entity ESP|ESP по энтити
Printers & DarkRP|Принтеры и деньги (DarkRP)
Items & ammo|Предметы и патроны
Vehicles|Транспорт
Custom classes|Пользовательские классы
Entity 2D box|2D-рамка вокруг энтити
Entity distance|Дистанция до энтити
Entity max distance|Макс. дистанция энтити
Entity color|Цвет ESP энтити
Custom entity classes|Список классов энтити
Scan map|Сканировать карту
No custom entities found|Подходящие классы не найдены
Add|Добавить
Class name (e.g. money_printer)...|Имя класса (напр. money_printer)...
Smooth third person|Плавный 3-е лицо переход
Shoulder offset|Смещение камеры к плечу
Remove viewmodel bob & sway|Убрать раскачку рук при ходьбе
Startup animation|Анимация запуска
Show startup animation on join|Анимация запуска при входе на сервер
Preview startup animation|Показать анимацию запуска
Auto-load last config on join|Автозагрузка последнего конфига при входе
LOADED|ЗАГРУЖЕН
Press [%s] to open menu|Нажми [%s] чтобы открыть меню
Delete|Удалить
Dr. Kleiner (Default)|Кляйнер (по умолчанию)
Interface|Интерфейс
Interface style|Стиль интерфейса
GameSense|GameSense
Glass menu|Стеклянное меню (Glass)
Glass blur strength|Сила размытия стекла
]=]
for line in string.gmatch(catalog, "[^\n]+") do
    local key, value = string.match(line, "^(.-)|(.*)$")
    if key then
        ru[key] = value
        if not en[value] then en[value] = key end
    end
end
NW.translations = ru

local langCvar, langCached, langFrame

function NW.language()
    local f = FrameNumber and FrameNumber() or nil
    if f and langFrame == f and langCached ~= nil then return langCached end
    langCvar = langCvar or GetConVar("cl_nw_language")
    local v = langCvar and langCvar:GetString() == "ru" and "ru" or "en"
    langCached = v
    langFrame = f
    return v
end

function NW.L(text, language)
    if type(text) ~= "string" then return text end
    local key = en[text] or text
    if (language or NW.language()) == "ru" then return ru[key] or text end
    return key
end

function NW.localizeMessage(text)
    for _, key in ipairs({"Config saved: ", "Config loaded: ", "Config deleted: ", "Could not save: ", "Could not load: ", "Could not delete: ", "Model not found: ", "Preview model: "}) do
        for _, prefix in ipairs({key, ru[key]}) do
            if string.sub(text, 1, #prefix) == prefix then return NW.L(key) .. string.sub(text, #prefix + 1) end
        end
    end
    return NW.L(text)
end

local localizedDrawProxy = setmetatable({
    SimpleText = function(text, ...) return _G.draw.SimpleText(NW.L(text), ...) end,
    SimpleTextOutlined = function(text, ...) return _G.draw.SimpleTextOutlined(NW.L(text), ...) end
}, {__index = function(_, key) return _G.draw[key] end})

function NW.localizedDraw()
    return localizedDrawProxy
end

function NW.localizedOptionText(options, language)
    local labels = {}
    for i, label in ipairs(options) do labels[i] = NW.L(label, language) end
    return table.concat(labels, " ")
end

cvars.AddChangeCallback("cl_nw_language", function()
    langFrame = nil
    langCached = nil
    timer.Simple(0, function()
        if IsValid(NW.MainFrame) and NW.openMenu then NW.openMenu() NW.openMenu() end
    end)
end, "nw_language_refresh")
