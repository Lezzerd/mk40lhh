# cyberweb.dmi — контракт состояний (32x32)
Все спрайты белые/полупрозрачные: код красит их через `color`. Замените файл, сохранив имена.

| Группа | Состояния |
|---|---|
| Фон/пол | `void` (тайлится на экран), `floor`, `floor_alt`, `floor_2` … `floor_11` (обрывки дампа, вариант выбирается по координатам) |
| ICE | `ice` `ice_2` `ice_3` (обычный), `ice_hard` (усиленный), `ice_black` (крепости), `ice_mil` (военный) — анимированные |
| Защита | `sentry` (страж, демон), `killer` (военный охотник), `tracer` (трассировщик), `mine` |
| Сторожа тёмной сети | `ent_onion_3/2/1` (по слоям), `ent_escrow`, `ent_contract` + `_aim`, `ent_ransom` + `_due`, `coin`, `trap_bomb` — серые, линиями; цвет задаёт код |
| Тёмная сеть руин | `svc_market`, `svc_drop`, `svc_leak`, `svc_board`, `svc_relay`, `svc_seized`, `dark_eye`, `dark_man` — серые, 8 кадров |
| Узлы | `node_generic` `node_door` `node_door_open` `node_power` `node_camera` `node_turret` `node_console` `node_alarm` `node_comms` `node_switch` `node_intercom` `node_proxy` `node_medical` |
| Актёры | `avatar`, `entry` (точка входа) |
| Лифты | `elevator_u` `elevator_d` `elevator_ud` |
| Линии трафика | `line_1` … `line_15` — маска соединений: N=1, S=2, E=4, W=8 |
| Декор | `mote` `glitch` `sigil` `pillar` `husk` |
| Эффекты | `ping` (мелкое кольцо), большие волны -- `cyber_ring.dmi` (256x256, состояние `ping`, масштаб через `CYBER_RING_SCALE`), `beacon` (сейчас не используется), `dust` |
| HUD | `btn_frame` `btn_ping` `btn_proxy` `btn_stop` `btn_empty` `btn_exit` `btn_emerg` `btn_script` |
| Предметы | `cyber_items.dmi` (32x32, цвет запечён): `deck` `deck_tech` `deck_sysop` `deck_zero`, `neuroport`, `chipset` + `chipset_bay1/2` (занятые гнёзда), `flash` + `flash_shell` (серый, красится) + `flash_led`, `neurochip` `neurochip_blank` + `neurochip_label` (белая, красится), `engram` (2 кадра), `datajack` `datajack_service`, `shackle`, `fuse`, `station_item`, `beacon`, `isolator_item` (в руке) и `isolator` (на щитке), `imager` `imager_spent`; датаджек в руках — `datajack.dmi` (`datajack_l/_r` выходит из предплечья, `datajack_service_l/_r` — кабель в кулаке; рисует `tools/hands.ps1`) |
| Червь, бэкдор, схематика | `tapeworm`, `backdoor`, `schematic` (белые, цвет задаёт код) |
| Нет-станция | `station_item`, `station`, `station_lights` (огни, 4 кадра) — в `cyber_items.dmi` |
| Оковы ИИ | `shackle` (модуль оков, 2 кадра) |
| Отряд ИИ | `unit` (служит), `unit_on` (выбран), `order_move` `order_attack` (метка приказа), `contact` (живой, которого видят боты) |
| Меню бэкдора | `act_open` `act_close` `act_lock` `act_unlock` `act_power` `act_light` `act_blind` |
| Перехват машин | `puppet_bot` `puppet_shell` `puppet_mech` (узлы в Сети), `hijack` (знак над машиной в мире) |
| Знаки скриптов | `cyber_glyphs.dmi` (32x32): имя глифа `hand_*` без приставки — в покое, `*_on` (выбран, 4 кадра), `*_1..8` (остывает, собирается снизу вверх); цвет запечён. Нет своего знака — берётся `script` |
| Глитчи скриптов | `cyber_cast.dmi` (32x32, цвет запечён): `<глиф>_1..8` — короткий глитч на цели; `brute_0..3`, `upload_0..3` — помехи, пока идёт BREACH или PROXY |
| Глифы скриптов | `hand_*` — один на скрипт, плюс `hand_hammer` (заряженный BREACH) и `hand_cord` (шнур); `thread` — нить, растягивается кодом |
| Люди с имплантами | `body_trace` `body_wired` `body_full` (силуэт по числу имплантов), `body_ice_1..3` (лёд: целый — разбитый), `body_open`; `hacked` — помехи взломанного (и в Сети, и в реальном мире) |
| Крепости и выстрелы | `cyber_core.dmi` (32x32): `rack` `tower` `conduit` `plate`, голограммы `eng` `med` `sec` `cmd` `sci`, `shot`, `hit`, `fire`; `cyber_halo.dmi` (96x96): `halo` `halo_in` |
| Пустота, вход | `cyber_void.dmi` (256x256): `hole`; `cyber_psy.dmi` (304x240) — карты, не картинки, по 32 кадра: `flow_0..31` — смещение (красный — сдвиг по x, зелёный — по y, 128 — на месте), `old_0..31` — где видна старая картинка, `sym_0..31` — где символы; `cyber_psy_glyphs.dmi` (304x240): `glyphs_0_0..1_1`, четверти экрана (столбец, ряд снизу), белые символы в клетках 8x8; цельной иконкой нельзя, она раздвигает карту |
| MUTEX на шлюзах | `gate` `gate_open`; половины двойного: `_l` `_r` (вдоль X), `_b` `_t` (вдоль Y) |
| Аватар ИИ | `cyber_ai.dmi` (96x96, цвет запечён): для каждого лица 0..8 — `face_N` (цикл), `in_N` (сборка) и `out_N` (распад), по 6 кадров без повтора; номера лиц — в `code/ai_faces.dm` |
| Курьер приказа, запал ядра | `ent_order` (белый), `fuse` (предмет, цвет запечён) |
| Минное поле | `cyber_field.dmi`: `shut` `open` `flag` `mine` (ячейка 18x18 в центре кадра) |
| NetWizard | `ent_wizard` `fireball` (цвет запечён) |
| Лепестки | `petal_limb` `petal_chip` `petal_organ` `petal_more` `petal_off` `petal_dive` `petal_infect` `petal_up` `petal_down` `petal_op` `petal_op_bad` `petal_voice` |
| Состояние аватара | `deadpix_1..3` `fray_1..3` (поверх силуэта, красятся в цвет фона), `crystal` `crystal_bad` |
| Ход взлома | `root_1..3`, `seam`, `crack`, `wormhole` |
