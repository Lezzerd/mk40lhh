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
 *   code/web_core.dm      /singleton/cyber_web: ICE, видимость, лифты, общее состояние Веба, магистрали
 *   code/web_nodes.dm     реестр узлов (какая машинерия доступна раннеру)
 *   code/proxy.dm         прокси, соединения, брутфорс, лог консоли
 *   code/devices.dm       камеры (просмотр) и интеркомы (слух и речь)
 *   code/web_channels.dm  каналы отделов, линии трафика, прослушка
 *   code/web_decor.dm     декоративное наполнение (реестр)
 *   code/web_render.dm    рендереры и экранные объекты (HUD)
 *   code/avatar.dm        аватар: движение, обзор, клики, сессия, выход
 *   code/scripts.dm       реестр скриптов (ping, breach) и эффекты в реальном мире
 *   code/hacking.dm       люди с имплантами: видимость, взлом, отключение по одному
 *   code/body_ice.dm      лёд имплантов: виды, ответы раннеру, дискеты, лёд при появлении
 *   code/hackfx.dm        как взлом имплантов выглядит в Сети и в реальном мире
 *   code/overclock.dm     разгон органов и протезов: бонусы и расплата
 *   code/reconfig_table.dm стол реконфигурации, сервисный датаджек, расстановка
 *   code/purge.dm         сброс: антивирус (программа консоли, кнопка на APC с прокси)
 *   code/style.dm         стиль: ЭЛТ-экран, анимации, переходы, голос системы, звук
 *   code/fortress_ops.dm операции корня: ивенты билда и базы данных по отделам
 *   code/spectacle.dm    общие эффекты крупных событий: надписи, кольца, потоки данных
 *   code/milbase.dm      военные сегменты: охотники, кража чертежей
 *   code/anomaly.dm      сетевые сущности и QUARANTINE
 *   code/infestation.dm  повадки сущностей: охота, гнёзда, укусы имплантов
 *   code/warez.dm        стиль WAREZ: ОКНО, релиз-группы и .NFO, загрузочный экран
 *   code/perception.dm   рыбий глаз, перегрузка восприятия, обрывки чужой памяти
 *   code/immune.dm       иммунитет Сети: заметность, обход, демоны, ликвидация
 *   code/network.dm      покрытие NTNet, полёт над пустотой, портативная нет-станция
 *   code/tapeworm.dm     червь: тихая дыра во льду и шрам с подписью деки
 *   code/backdoor.dm     бэкдоры: управление устройством из реального мира
 *   code/backdoor_flesh.dm бэкдор в чужом протезе; ключ .KEY -- передача бэкдора другой деке
 *   code/schematics.dm   схематики скриптов, ботнет, сборка
 *   code/cipher.dm       неизвестный код и его расшифровка в deckware
 *   code/sysop_scripts.dm скрипты кресла сисопа: MEND, SCRUB, TRACE
 *   code/puppets.dm      перехват машин: боты, борги-оболочки, экзокостюмы
 *   code/hands.dm        орбита скриптов, бросок, скрипт в ладони, шнур выхода
 *   code/castfx.dm       маленький глитч там, где скрипт сработал
 *   code/quirks.dm       эксперименты: заряд, реакции, знаки (жребий раунда)
 *   code/petals.dm       лепестки действий на устройствах, лифтах, ядрах; портал
 *   code/minefield.dm     сапёр на ядре военного сегмента
 *   code/presence.dm     состояние раннера на его аватаре и ход взлома на целях
 *   code/deckware.dm      дека за компьютером: гнёзда, дискеты, сборка; программа NTOS и кабель нейропорта
 *   code/targets.dm       выбор цели, если на тайле их несколько
 *   code/signal.dm        плохой сигнал и ионная аномалия
 *   code/combat.dm        бой с сущностями: повадки и удары
 *   code/vulcan.dm        пулемёт сисопа
 *   code/duel.dm          оружие и защита раннера: SHIV, PARRY, AEGIS, HOOK, LANCE; летящие снаряды
 *   code/core_room.dm     ключ от ядер, убранство крепостей, блэкаут отдела
 *   code/payloads.dm      код -- расходники деки и их сборка ботнетом
 *   code/botnet_ctl.dm    программа NTOS "botctl": ботнет и сборка кода
 *   code/botnet_hands.dm  бот без Сети: через датаджек и с флешки
 *   code/botwar.dm        режимы ботнета, майнинг, война ботнетов; FUSE, GOSTINETS, PODNOZHKA
 *   code/artillery.dm     тяжёлые орудия кресла: HOWITZER, STEAMROLLER, RECALL; питание кресла
 *   code/ice_brands.dm    лёд имплантов от разных фирм
 *   code/desk.dm          взлом с терминала модульного компьютера без деки: команда rsh
 *   code/gates.dm         MUTEX -- сетевые двери над шлюзами, KEYGEN, коды отделов и вкладка Signatures в deckware
 *   code/listen.dm        прослушка магистралей: эфир отдела на тайле линии
 *   code/protocols.dm     протоколы: сильный одноразовый код для взломанных устройств
 *   code/aimed.dm         протоколы с прицелом: DRUZHBA и LIMELIGHT
 *   code/chipset.dm       чипсет в голове, чипы навыков, образы из ядер и программа "chipburn"
 *   code/ai_runner.dm     Искусственный Интеллект: сессия без тела, аватар, вход в ядре
 *   code/ai_scripts.dm    скрипты, код и протоколы ИИ
 *   code/ai_collapse.dm   ОБРУШЕНИЕ СЕТИ и орбита ИИ
 *   code/ai_void.dm       ПУСТОТА, которую оно оставляет: дыра в Сети без NTNet
 *   code/ai_room.dm       отсек, в котором стоит ИИ: всё в нём его, пока он там
 *   code/items.dm         как выглядят предметы: наклейки чипов, занятые гнёзда чипсета
 *   code/flash.dm         флешка: имя, цвет, обмен файлами; лёд и сервисный режим стола файлами
 *   code/loading.dm       вход и выход: оцифровка, картинка рассыпается в символы, из них -- Сеть или мир
 *   code/ai_seize.dm      SEIZE: ИИ захватывает машины и работает ими по-своему; окно
 *   code/ai_pact.dm       договор: ИИ подключают к цитадели отдела; подпись главы, отсеки
 *   code/ai_gifts.dm      дары ядер: зрение, облучение, щит, порталы, двигатели, печать, тело Machine
 *   code/ai_trojan.dm     закладки ИИ в том, что он дарит экипажу: тело через чип навыка
 *   code/ai_rig.dm        вещи из захваченного автолата, подрыв импланта, удар по мозгу; strings и pull
 *   code/ai_orders.dm     приказы глав ядру: курьер, запал, программа "corectl"
 *   code/wards.dm         стационарные протоколы: ECLIPSE
 *   code/netwizard.dm     платный антивирус и волшебник
 *   code/ai_faces.dm      девять лиц ИИ и их смена
 *   code/countersec.dm    против охраны баз данных: TURNCOAT
 *   code/admin_deck.dm    админская дека: неуязвимая, со всеми скриптами
 *   code/sources.dm      исходники скриптов -- единственная справка по командам
 *   code/brands.dm        фирмы: чужие версии скриптов, их цвет и правила
 *   code/versions.dm      сами версии скриптов, кода и протоколов
 *   code/corpware.dm      фирменные скрипты и протоколы без оригинала; закладки в устройствах
 *   code/decks.dm         деки разных фирм, их повадки, чертежи и аплинк
 *   code/arsenal.dm       оружие раннеров: VSESOZHZHENIE, BUCKSHOT, HALBERD, HEATSINK, STACCATO, ROLLBACK
 *   code/deepdive.dm      глубина: точка входа пропала, вытащить может только другой человек
 *   code/aicore.dm        машина внутри ИИ: своя NTOS и бот на 640 TFLOPS
 *   code/core002.dm       Morpheus 002: дека, в которой живёт второй раннер
 *   code/rubicon.dm       Rubicon Фонда Кухулин: сущность в настоящем мире
 *   code/hunters.dm       как дерутся стражи, трассировщики, демоны и летальный лёд
 *   code/guardians.dm     сторожа тёмной сети: ESCROW, CONTRACT, RANSOM, ONION
 *   code/den.dm           сеть выездных карт: заброшенная крепость, её добыча и ловушки
 *   code/darkweb.dm       тёмная сеть руин: скрытые сервисы, заказы, вид
 *   code/loadout.dm       выбор в лодауте (раздел Augments)
 *   icons/cyberweb.dmi    placeholder-спрайты (генератор: tools/gen_placeholders.py)
 *   icons/glitch_border.dmi  глитч-рамка по краям экрана (из GIF: tools/gif_to_dmi.py)
 */

#define CYBER_ICON 'mods/cyberdeck/icons/cyberweb.dmi'
/// скрипт брошен, но раннер ещё выбирает, в какую из целей тайла (targets.dm)
#define CYBER_CAST_PENDING "pending"
#define CYBER_BOT_HEAT     12            // жар деки за одного бота
// Экранная глитч-рамка (из GIF: tools/gif_to_dmi.py). Размер КАДРА в пикселях -- нужен для подгонки под вид.
#define CYBER_GLITCH_ICON 'mods/cyberdeck/icons/glitch_border.dmi'
#define CYBER_GLITCH_W 640
#define CYBER_GLITCH_H 360

// ---------------------------------------------------------------------------
// Рендер. Плоскости 1-12 заняты движком, 6-8 -- модом bloom_light, 700+ -- служебные.
// 13 и 14 свободны и лежат над сценой, но под HUD (группа SCREEN).
// ---------------------------------------------------------------------------
/// Предметов сквозь стены раннер не получает: их сотни, а Сеть рисуется на тайлах и людях (pin() в web_render.dm).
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
#define CYBER_FULL_REDRAW       10   // как часто перерисовывать плитки, если раннер стоит и ничего не меняется
#define CYBER_FLOOR_ALIVE       12   // живой светится одна плитка пола из стольких: у каждой это своя анимация на клиенте
#define CYBER_FADE_STEPS        5    // ступеней затухания к краю экрана
#define CYBER_ICE_ALPHA_NEAR    245  // лёд вплотную к раннеру
#define CYBER_ICE_ALPHA_FAR     120   // лёд на краю экрана
#define CYBER_FLOOR_ALPHA_NEAR  210
#define CYBER_FLOOR_ALPHA_FAR   90
/// Глитч-рамка по краям экрана (старый оверлей). Выключена, код оставлен -- будет заменена.
#define CYBER_GLITCH_OVERLAY    FALSE

// Консоль и взлом файрвола (code/console.dm)
#define CYBER_CONSOLE_LINES     5               // строк в экранной панели консоли
#define CYBER_CONSOLE_HISTORY   200             // строк в окне консоли
#define CYBER_CONSOLE_FADE      (10 SECONDS)    // панель гаснет без новых строк
#define CYBER_CONSOLE_MAXLEN    160
#define CYBER_KNOWN_TIME        (3 MINUTES)     // сколько раннер помнит NID увиденного устройства
#define CYBER_BREACH_STEPS      10              // мягкий BREACH: тиков по CYBER_TICK (= 5 сек)
#define CYBER_BREACH_TIME       (4 MINUTES)     // сколько файрвол остаётся снятым
#define CYBER_BREACH_HARD_HEAT  20              // доп. нагрев жёсткого BREACH

// Призрак Веба (code/entities.dm)
#define CYBER_PHANTOM_CHANCE    0.2             // % за тик (тик = CYBER_TICK), в среднем раз в ~4 мин
#define CYBER_PHANTOM_COOLDOWN  (3 MINUTES)
#define CYBER_PHANTOM_GRACE     (60 SECONDS)    // не раньше, чем через минуту после входа

// Вспышки команд (code/style.dm)
// Кольцо волны отдельной крупной иконкой: тайловый спрайт при растяжении на экран рассыпался на кубики.
// Масштаб в тайлах задавать только через CYBER_RING_SCALE (иконка крупнее тайла, её надо центрировать).
#define CYBER_RING_ICON         'mods/cyberdeck/icons/cyber_ring.dmi'
#define CYBER_RING_SCALE(S)     matrix((S) / 8, 0, -112, 0, (S) / 8, -112)
#define CYBER_GLITCH_FX_ICON    'mods/cyberdeck/icons/cyber_glitch_fx.dmi'
#define CYBER_GLITCH_FX_W       320
#define CYBER_GLITCH_FX_H       180
// Знаки скриптов на орбите, в руке и в полёте (hands.dm, 32x32) и глитчи на целях (castfx.dm, 32x32).
// Состояния -- по имени глифа hand_* без приставки, цвет запечён
#define CYBER_GLYPH_ICON        'mods/cyberdeck/icons/cyber_glyphs.dmi'
#define CYBER_CAST_ICON         'mods/cyberdeck/icons/cyber_cast.dmi'
// Убранство крепостей (core_room.dm) и выстрелы (combat.dm): белые, красит код. Нимб ядра -- 96x96
#define CYBER_AI_ICON           'mods/cyberdeck/icons/cyber_ai.dmi'     // аватар ИИ, 96x96
#define CYBER_FACE_STEP         6                                       // сколько длится сборка или распад лица ИИ
#define CYBER_CORE_ICON         'mods/cyberdeck/icons/cyber_core.dmi'
#define CYBER_ITEM_ICON         'mods/cyberdeck/icons/cyber_items.dmi'  // предметы реального мира, цвет запечён
#define CYBER_HALO_ICON         'mods/cyberdeck/icons/cyber_halo.dmi'
#define CYBER_PLANE_PSY         20     // и ещё семь за ней: вход в Сеть и выход (loading.dm)

// Рыбий глаз и перегрузка восприятия (code/perception.dm)
#define CYBER_PLANE_LENS        16     // карта искажения, сама на экран не попадает
#define CYBER_LENS              0.16   // сила рыбьего глаза у краёв экрана: 0 -- выключен, больше 0.3 -- картинка заворачивается
#define CYBER_LENS_FLAT         0.8    // до какой доли экрана искажения нет вовсе (1 -- середина края)

// Стиль (code/style.dm)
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

// Инфопомехи: блуждающие облака шума (entities.dm)
#define CYBER_NOISE_MAX         4               // сколько облаков вокруг раннера
#define CYBER_NOISE_RANGE       9               // где они живут (тайлов от раннера)
#define CYBER_NOISE_STEP        (1.5 SECONDS)   // как часто облако сдвигается
#define CYBER_NOISE_HIT_COOLDOWN (4 SECONDS)

// Ледокол и крепости данных (fortress.dm)
#define CYBER_ICE_HP_1          3               // ударов ледокола: обычный лёд
#define CYBER_ICE_HP_2          5               // укреплённый
#define CYBER_ICE_HP_3          9               // чёрный лёд крепости
#define CYBER_ICE_HP_4          14              // военный лёд заброшенных баз (milbase.dm)
#define CYBER_ICE_HP_5          18              // лёд заброшенных дата-крепостей (den.dm)
#define CYBER_ICE_REGROW        (2 MINUTES)     // через сколько разбитый лёд нарастает
#define CYBER_ICE_FORGET        (30 SECONDS)    // трещины затягиваются без новых ударов
#define CYBER_FORTRESS_SENTRIES 2               // стражей на тревогу
#define CYBER_SENTRY_WAKE       (10 SECONDS)            // от тревоги до выхода стражей из ядра
#define CYBER_SENTRY_STEP       (0.8 SECONDS)
#define CYBER_SENTRY_LIFE       (90 SECONDS)
#define CYBER_ACCESS_RANGE      2               // ACCESS: с какого расстояния до ядра (изнутри крепости)
#define CYBER_TECH_WARN_COOLDOWN (45 SECONDS)

#define CYBER_PING_SOUND        'sound/machines/sensors/contactgeneric.ogg'   // звук пинга; поменять -- здесь
