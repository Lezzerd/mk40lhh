/*
 * CYBERDECK MODPACK -- Кибердека, Нейропорт и Веб (Cyberspace)
 *
 * Веб НАКЛАДЫВАЕТСЯ на основную карту: никаких новых z-уровней, атомов или карт.
 * Всё, что видит нетраннер -- клиентские image() и экранные объекты, существующие
 * только у него. Отрисовка идёт через два опциональных рендерера (плоскости 13/14),
 * поэтому остальной игре нечего перегружать.
 *
 * Карта файлов (внутри каждого -- свои разделы, список в его начале):
 *   code/web.dm       Сеть: деки и кабель, лёд и видимость, аватар, консоль, вид, крепости отделов
 *   code/runner.dm    жизнь раннера: сущности, военные сегменты, бэкдоры, руки и лепестки, импланты, заметность, сигнал
 *   code/combat.dm    бой, ядра, код и ботнет, двери Сети, прослушка, протоколы, чипсет
 *   code/ai.dm        Искусственный Интеллект целиком; энграммы, стационарные протоколы, волшебник, терминал, пульт админа
 *   code/gear.dm      фирмы и версии, деки, война ботнетов, артиллерия, флешка, вещи отделов
 *   code/depths.dm    цифровой разум, оружие раннеров, глубина, Morpheus и Rubicon, охотники, заброшенные крепости, тёмная сеть
 *   icons/cyberweb.dmi    placeholder-спрайты (генератор: tools/gen_placeholders.py)
 */

#define CYBER_ICON 'mods/cyberdeck/icons/cyberweb.dmi'
/// скрипт брошен, но раннер ещё выбирает, в какую из целей тайла («targets»)
#define CYBER_CAST_PENDING "pending"
#define CYBER_BOT_HEAT     12            // жар деки за одного бота

// ---------------------------------------------------------------------------
// Рендер. Плоскости 1-12 заняты движком, 6-8 -- модом bloom_light, 700+ -- служебные.
// 13 и 14 свободны и лежат над сценой, но под HUD (группа SCREEN).
// ---------------------------------------------------------------------------
/// Предметов сквозь стены раннер не получает: их сотни, а Сеть рисуется на тайлах и людях (pin() в «web_render»).
#define CYBER_SIGHT (SEE_TURFS | SEE_MOBS | SEE_SELF)
#define CYBER_PLANE_VOID 13   // чёрная пустота + пыль
#define CYBER_PLANE_WEB  14   // всё содержимое Веба (на нём bloom)
#define CYBER_PLANE_TEXT 15   // подписи Веба (NID, отсеки): без bloom, чтобы текст был чётким

// Слои внутри CYBER_PLANE_WEB (от нижнего к верхнему)
#define CYBER_LAYER_FLOOR  1
#define CYBER_LAYER_DECOR  2
#define CYBER_LAYER_LINE   3
#define CYBER_LAYER_PAD    4
#define CYBER_LAYER_ICE    5
#define CYBER_LAYER_NODE   6
#define CYBER_LAYER_ACTOR  7
#define CYBER_LAYER_AVATAR 8
#define CYBER_LAYER_FX     9

// ---------------------------------------------------------------------------
// Баланс и тайминги (тики; 10 тиков = 1 секунда)
// ---------------------------------------------------------------------------
#define CYBER_JACK_DELAY        30   // подключение датаджека к APC
#define CYBER_TICK              5    // период обновления сессии
#define CYBER_MOVE_DELAY        2    // задержка шага аватара
#define CYBER_VIEW_RANGE        9    // радиус линии зрения (пол, лёд, декор)
#define CYBER_INTERACT_RANGE    9    // дальность клика по людям/линиям
#define CYBER_NODE_VIEW         11   // на каком расстоянии рисуются узлы
#define CYBER_PING_RANGE        14   // волна пинга; раскрывает он весь отсек (ping_covers)
#define CYBER_PROXY_RANGE       13   // макс. дистанция до цели установки прокси
#define CYBER_SESSION_LIMIT     (20 MINUTES)
#define CYBER_DETECT_TIME       (45 SECONDS)  // сколько узел остаётся виден после пинга
#define CYBER_PROXY_TIME        (4 MINUTES)   // жизнь прокси
#define CYBER_PROXY_RADIUS      5    // радиус прокси на консоли (APC -- весь отсек)
#define CYBER_PROXY_STEPS       6    // шагов установки по CYBER_TICK (= 3 сек)
#define CYBER_PROXY_LIMIT       2    // прокси на одного раннера
#define CYBER_LINK_TIME         (40 SECONDS)  // срок соединения с устройством
#define CYBER_CONNECT_COOLDOWN  30   // кулдаун между соединениями
#define CYBER_BRUTE_WINDOW      20   // окно быстрых кликов для брутфорса
#define CYBER_BRUTE_CLICKS      3    // сколько быстрых кликов запускают брутфорс
#define CYBER_KEY_TIME          (10 MINUTES)    // срок ключа канала, вскрытого на магистрали
#define CYBER_HACK_COOLDOWN     30
#define CYBER_SCRIPT_SLOTS      7
#define CYBER_LOOT_MAX          3    // файлов в кэше деки: чертежи и схематики вместе

// Отрисовка: Веб рисуется на весь экран клиента (+запас), а не кругом CYBER_VIEW_RANGE
#define CYBER_DRAW_MARGIN       1    // тайлов за краем экрана (чтобы края не "мигали" при шаге)
#define CYBER_DRAW_MAX          12   // потолок полуразмера области отрисовки
#define CYBER_FULL_REDRAW       20   // как часто перерисовывать плитки, если раннер стоит и ничего не меняется
#define CYBER_FLOOR_ALIVE       12   // живой светится одна плитка пола из стольких: у каждой это своя анимация на клиенте
#define CYBER_FADE_STEPS        5    // ступеней затухания к краю экрана
#define CYBER_ICE_ALPHA_NEAR    245  // лёд вплотную к раннеру
#define CYBER_ICE_ALPHA_FAR     120   // лёд на краю экрана
#define CYBER_FLOOR_ALPHA_NEAR  210
#define CYBER_FLOOR_ALPHA_FAR   90

// Консоль и взлом файрвола («console»)
#define CYBER_CONSOLE_LINES     5               // строк в экранной панели консоли
#define CYBER_CONSOLE_HISTORY   200             // строк в окне консоли
#define CYBER_CONSOLE_FADE      (10 SECONDS)    // панель гаснет без новых строк
#define CYBER_CONSOLE_MAXLEN    160
#define CYBER_KNOWN_TIME        (3 MINUTES)     // сколько раннер помнит NID увиденного устройства
#define CYBER_BREACH_STEPS      10              // мягкий BREACH: тиков по CYBER_TICK (= 5 сек)
#define CYBER_BREACH_TIME       (4 MINUTES)     // сколько файрвол остаётся снятым
#define CYBER_BREACH_HARD_HEAT  20              // доп. нагрев жёсткого BREACH

// Призрак Веба («entities»)
#define CYBER_PHANTOM_CHANCE    0.2             // % за тик (тик = CYBER_TICK), в среднем раз в ~4 мин
#define CYBER_PHANTOM_COOLDOWN  (3 MINUTES)
#define CYBER_PHANTOM_GRACE     (60 SECONDS)    // не раньше, чем через минуту после входа

// Вспышки команд («style»)
// Кольцо волны отдельной крупной иконкой: тайловый спрайт при растяжении на экран рассыпался на кубики.
// Масштаб в тайлах задавать только через CYBER_RING_SCALE (иконка крупнее тайла, её надо центрировать).
#define CYBER_RING_ICON         'mods/cyberdeck/icons/cyber_ring.dmi'
#define CYBER_RING_SCALE(S)     matrix((S) / 8, 0, -112, 0, (S) / 8, -112)
#define CYBER_GLITCH_FX_ICON    'mods/cyberdeck/icons/cyber_glitch_fx.dmi'
#define CYBER_GLITCH_FX_W       320
#define CYBER_GLITCH_FX_H       180
// Знаки скриптов на орбите, в руке и в полёте («hands», 32x32) и глитчи на целях («castfx», 32x32).
// Состояния -- по имени глифа hand_* без приставки, цвет запечён
#define CYBER_GLYPH_ICON        'mods/cyberdeck/icons/cyber_glyphs.dmi'
#define CYBER_CAST_ICON         'mods/cyberdeck/icons/cyber_cast.dmi'
// Убранство крепостей («core_room») и выстрелы («combat»): белые, красит код. Нимб ядра -- 96x96
#define CYBER_AI_ICON           'mods/cyberdeck/icons/cyber_ai.dmi'     // аватар ИИ, 96x96
#define CYBER_FACE_STEP         6                                       // сколько длится сборка или распад лица ИИ
#define CYBER_CORE_ICON         'mods/cyberdeck/icons/cyber_core.dmi'
#define CYBER_ITEM_ICON         'mods/cyberdeck/icons/cyber_items.dmi'  // предметы реального мира, цвет запечён
#define CYBER_HALO_ICON         'mods/cyberdeck/icons/cyber_halo.dmi'
#define CYBER_PLANE_PSY         20     // и ещё семь за ней: вход в Сеть и выход («loading»)

// Рыбий глаз и перегрузка восприятия («perception»)
#define CYBER_PLANE_LENS        16     // карта искажения, сама на экран не попадает
#define CYBER_LENS              0.16   // сила рыбьего глаза у краёв экрана: 0 -- выключен, больше 0.3 -- картинка заворачивается
#define CYBER_LENS_FLAT         0.8    // до какой доли экрана искажения нет вовсе (1 -- середина края)

// Стиль («style»)
#define CYBER_CRT               TRUE   // сканлайны, виньетка, полоса помех
#define CYBER_CHROMA            FALSE  // хроматические кромки на содержимом Веба
#define CYBER_PULSE_PERIOD      (6 SECONDS)
#define CYBER_VOICE_NAME        "WARDEN"
// Фоновое видео: анимированный .dmi (кадр CYBER_BG_W x CYBER_BG_H). Выключено, пока CYBER_BG == FALSE.
#define CYBER_BG                FALSE
#define CYBER_BG_ICON           null
#define CYBER_BG_STATE          ""
#define CYBER_BG_W              640
#define CYBER_BG_H              360
#define CYBER_BG_ALPHA          110

// Лифты Веба: случайные площадки, не связанные с лестницами мира
#define CYBER_LIFT_ROTATE       (60 SECONDS)
#define CYBER_LIFTS_MIN         1
#define CYBER_LIFTS_MAX         3
#define CYBER_LIFT_SPACING      8    // мин. расстояние между лифтами одной палубы
#define CYBER_LIFT_TRIES        600  // случайных проб на поиск площадки

// Сброс (антивирусная АОЕ-волна). Зона консоли = CYBER_PROXY_RADIUS, APC = весь отсек.
#define CYBER_PURGE_WARNING     (8 SECONDS)
#define CYBER_PURGE_COOLDOWN    (90 SECONDS)

// Магистрали связи: редкие, случайные, недолговечные
#define CYBER_STREAM_LIFETIME   (60 SECONDS)
#define CYBER_STREAM_MAX_PER_Z  3
#define CYBER_STREAM_TICK       50   // как часто менеджер решает, спавнить ли новую
#define CYBER_STREAM_LEN_MIN    10
#define CYBER_STREAM_LEN_MAX    22

// Выход из Веба
#define CYBER_EXIT_NORMAL     0   // через точку входа, без последствий
#define CYBER_EXIT_EMERGENCY  1   // по кнопке из любого места: урон деке, шанс урона мозгу
#define CYBER_EXIT_FORCED     2   // разрыв (кабель, урон телу, лимит времени): тяжелее
#define CYBER_EMERGENCY_BRAIN_CHANCE 35
#define CYBER_FORCED_BRAIN_CHANCE    60

// ---------------------------------------------------------------------------
// Палитра (код красит белые спрайты этими цветами). Сеть холодная: приглушённый циан, лёд, янтарь.
// Насыщенный красный -- только угроза, тёплый светлый -- только сам раннер.
// ---------------------------------------------------------------------------
#define CYBER_COLOR_FLOOR     "#2a7488"
#define CYBER_COLOR_ICE       "#86bccb"
#define CYBER_CIPHER_COLOR    "#9aa4b0"     // нерасшифрованный код
#define CYBER_COLOR_ICE_HARD  "#cf9f5c"
#define CYBER_COLOR_ICE_BLACK "#d0358a"   // лёд крепости данных
#define CYBER_COLOR_MIL       "#ff2b1c"   // военный сегмент: лёд, ядро, охотники
#define CYBER_COLOR_DARK      "#8a4dff"   // заброшенные крепости выездных карт и их сторожа
#define CYBER_COLOR_NODE      "#6fd0dc"
#define CYBER_COLOR_DEAD      "#5d6b78"
#define CYBER_COLOR_DETECTED  "#c8eef4"
#define CYBER_COLOR_BREACHED  "#ff3b30"
#define CYBER_COLOR_LINKED    "#86dc7c"
#define CYBER_COLOR_PROXY     "#e6bc46"
#define CYBER_COLOR_AUGMENTED "#dc48a8"
#define CYBER_COLOR_PING      "#86d8ac"
#define CYBER_COLOR_AVATAR    "#f6ecd6"
#define CYBER_COLOR_ENTRY     "#ffffff"
#define CYBER_COLOR_PAD       "#9484c8"
#define CYBER_COLOR_PURGE     "#ff2a2a"
#define CYBER_COLOR_VOICE     "#b072d8"   // голос системы в чате
#define CYBER_COLOR_FAR       "#07101a"   // к этому цвету тускнеет лёд у края экрана

/singleton/modpack/cyberdeck
	name = "Кибердека ебать"
	desc = "Изменения ебать!"
	author = "ебать"

// Инфопомехи: блуждающие облака шума («entities»)
#define CYBER_NOISE_MAX         4               // сколько облаков вокруг раннера
#define CYBER_NOISE_RANGE       9               // где они живут (тайлов от раннера)
#define CYBER_NOISE_STEP        (1.5 SECONDS)   // как часто облако сдвигается
#define CYBER_NOISE_HIT_COOLDOWN (4 SECONDS)

// Ледокол и крепости данных («fortress»)
#define CYBER_ICE_HP_1          3               // ударов ледокола: обычный лёд
#define CYBER_ICE_HP_2          5               // укреплённый
#define CYBER_ICE_HP_3          9               // чёрный лёд крепости
#define CYBER_ICE_HP_4          14              // военный лёд заброшенных баз («milbase»)
#define CYBER_ICE_HP_5          18              // лёд заброшенных дата-крепостей («den»)
#define CYBER_ICE_REGROW        (2 MINUTES)     // через сколько разбитый лёд нарастает
#define CYBER_ICE_FORGET        (30 SECONDS)    // трещины затягиваются без новых ударов
#define CYBER_FORTRESS_SENTRIES 2               // стражей на тревогу
#define CYBER_SENTRY_WAKE       (10 SECONDS)            // от тревоги до выхода стражей из ядра
#define CYBER_SENTRY_LIFE       (90 SECONDS)
#define CYBER_ACCESS_RANGE      2               // ACCESS: с какого расстояния до ядра (изнутри крепости)
#define CYBER_TECH_WARN_COOLDOWN (45 SECONDS)

#define CYBER_PING_SOUND        'sound/machines/sensors/contactgeneric.ogg'   // звук пинга; поменять -- здесь
