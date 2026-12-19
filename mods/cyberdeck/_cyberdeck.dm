/*
 * CYBERDECK MODPACK -- Кибердека, Нейропорт и Веб (Cyberspace)
 *
 * Веб НАКЛАДЫВАЕТСЯ на основную карту: никаких новых z-уровней, атомов или карт.
 * Всё, что видит нетраннер -- клиентские image() и экранные объекты, существующие
 * только у него. Отрисовка идёт через два опциональных рендерера (плоскости 13/14),
 * поэтому остальной игре нечего перегружать.
 *
 * Карта файлов:
 *   code/augments.dm      кибердека (3 слота скриптов), нейропорт, чипы скриптов
 *   code/datajack.dm      датаджек и подключение к APC
 *   code/web_core.dm      /singleton/cyber_web: ICE, видимость, лифты, линии связи
 *   code/web_nodes.dm     реестр узлов (какая машинерия доступна раннеру)
 *   code/web_channels.dm  каналы отделов, линии трафика, прослушка
 *   code/web_decor.dm     декоративное наполнение (реестр)
 *   code/web_render.dm    рендереры и экранные объекты (HUD)
 *   code/avatar.dm        аватар: движение, обзор, клики, сессия, выход
 *   code/scripts.dm       реестр скриптов (ping, breach) и эффекты в реальном мире
 *   code/hacking.dm       хак людей с имплантами
 *   code/loadout.dm       выбор в лодауте (раздел Augments)
 *   icons/cyberweb.dmi    placeholder-спрайты (генератор: tools/gen_placeholders.py)
 */

#define CYBER_ICON 'mods/cyberdeck/icons/cyberweb.dmi'

// ---------------------------------------------------------------------------
// Рендер. Плоскости 1-12 заняты движком, 6-8 -- модом bloom_light, 700+ -- служебные.
// 13 и 14 свободны и лежат над сценой, но под HUD (группа SCREEN).
// ---------------------------------------------------------------------------
#define CYBER_PLANE_VOID 13   // чёрная пустота + пыль
#define CYBER_PLANE_WEB  14   // всё содержимое Веба (на нём bloom)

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
#define CYBER_VIEW_RANGE        9    // радиус линии зрения в Вебе
#define CYBER_INTERACT_RANGE    9    // дальность прямого взаимодействия
#define CYBER_PING_RANGE        14   // радиус пинга
#define CYBER_BREACH_RANGE      13   // макс. дистанция до цели взлома
#define CYBER_SESSION_LIMIT     (20 MINUTES)
#define CYBER_DETECT_TIME       (45 SECONDS)
#define CYBER_BREACH_STEPS      10   // шагов по CYBER_TICK (= 5 сек)
#define CYBER_BREACH_HOLD       (60 SECONDS)
#define CYBER_TAP_TIME          (90 SECONDS)
#define CYBER_HACK_COOLDOWN     30
#define CYBER_SCRIPT_SLOTS      3

// Выход из Веба
#define CYBER_EXIT_NORMAL     0   // через точку входа, без последствий
#define CYBER_EXIT_EMERGENCY  1   // по кнопке из любого места: урон деке, шанс урона мозгу
#define CYBER_EXIT_FORCED     2   // разрыв (кабель, урон телу, лимит времени): тяжелее
#define CYBER_EMERGENCY_BRAIN_CHANCE 35
#define CYBER_FORCED_BRAIN_CHANCE    60

// ---------------------------------------------------------------------------
// Палитра (код красит белые спрайты этими цветами)
// ---------------------------------------------------------------------------
#define CYBER_COLOR_FLOOR     "#0a7f9c"
#define CYBER_COLOR_ICE       "#8fe9ff"
#define CYBER_COLOR_ICE_HARD  "#ffb347"
#define CYBER_COLOR_NODE      "#00e5ff"
#define CYBER_COLOR_DEAD      "#5d6b78"
#define CYBER_COLOR_DETECTED  "#c9f4ff"
#define CYBER_COLOR_BREACHED  "#ff3b30"
#define CYBER_COLOR_AUGMENTED "#ff2fd6"
#define CYBER_COLOR_PING      "#7dffb0"
#define CYBER_COLOR_AVATAR    "#3df5ff"
#define CYBER_COLOR_ENTRY     "#ffffff"
#define CYBER_COLOR_PAD       "#9d7bff"

/singleton/modpack/cyberdeck
	name = "Кибердека ебать"
	desc = "Изменения ебать!"
	author = "ебать"
