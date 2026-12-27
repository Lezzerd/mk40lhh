# cyberweb.dmi — контракт состояний (32x32)
Все спрайты белые/полупрозрачные: код красит их через `color`. Замените файл, сохранив имена.

| Группа | Состояния |
|---|---|
| Фон/пол | `void` (тайлится на экран), `floor`, `floor_alt`, `floor_2` … `floor_11` (обрывки дампа, вариант выбирается по координатам) |
| ICE | `ice` `ice_2` `ice_3` (обычный), `ice_hard` (усиленный), `ice_black` (крепости), `ice_mil` (военный) — анимированные |
| Защита | `sentry` (страж, демон), `killer` (военный охотник), `tracer` (трассировщик), `mine` |
| Узлы | `node_generic` `node_door` `node_door_open` `node_power` `node_camera` `node_turret` `node_console` `node_alarm` `node_comms` `node_switch` `node_intercom` `node_proxy` |
| Актёры | `avatar`, `entry` (точка входа) |
| Лифты | `elevator_u` `elevator_d` `elevator_ud` |
| Линии трафика | `line_1` … `line_15` — маска соединений: N=1, S=2, E=4, W=8 |
| Декор | `mote` `glitch` `sigil` `pillar` `husk` |
| Эффекты | `ping` (мелкое кольцо), большие волны -- `cyber_ring.dmi` (256x256, состояние `ping`, масштаб через `CYBER_RING_SCALE`), `beacon` (красный маячок в реальном мире), `dust` |
| HUD | `btn_frame` `btn_ping` `btn_proxy` `btn_stop` `btn_empty` `btn_exit` `btn_emerg` `btn_script` |
| Предметы | `chip`, `chip_ping`, `chip_proxy` (чипы скриптов); датаджек — в `datajack.dmi` |
| Червь, бэкдор, схематика | `tapeworm`, `backdoor`, `schematic` (белые, цвет задаёт код) |
| Нет-станция | `station_item`, `station`, `station_lights` (светящиеся огни) |
| Меню бэкдора | `act_open` `act_close` `act_lock` `act_unlock` `act_power` `act_light` `act_blind` |
| Перехват машин | `puppet_bot` `puppet_shell` `puppet_mech` (узлы в Сети), `hijack` (знак над машиной в мире) |
| Окна программ | `cyber_windows.dmi` (48x48): `win_*` и `win_*_on` (в фокусе, 4 кадра), внутри — терминал с командой — по одному на глиф `hand_*`, цвет уже запечён; `busy_1..8` — «не отвечает» с полосой. Нет своего окна — берётся `win_script` |
| Глифы скриптов | `hand_*` — один на скрипт, плюс `hand_hammer` (заряженный BREACH) и `hand_cord` (шнур); `thread` — нить, растягивается кодом |
| Люди с имплантами | `body_trace` `body_wired` `body_full` (силуэт по числу имплантов), `body_ice_1..3` (лёд: целый — разбитый), `body_open`; `hacked` — помехи взломанного (и в Сети, и в реальном мире) |
| Диск точной настройки | `tuning_disk` |
| Дискета | `ice_disk` |
| Лепестки | `petal_limb` `petal_chip` `petal_organ` `petal_more` `petal_off` `petal_dive` `petal_infect` `petal_up` `petal_down` `petal_op` `petal_op_bad` `petal_voice` |
| Состояние аватара | `deadpix_1..3` `fray_1..3` (поверх силуэта, красятся в цвет фона), `crystal` `crystal_bad` |
| Ход взлома | `lock_1..3` (меньше колец — ближе к концу), `root_1..3`, `seam`, `crack`, `wormhole` |
