// ---------------------------------------------------------------------------
// ИСХОДНИКИ СКРИПТОВ -- единственная справка в моде. Команды консоли HELP нет: игрок узнаёт
// команды и повадки скриптов, читая их код (осмотр чипа; программа deckware;
// Shift-щелчок со скриптом в ладони). Код намекает, а не объясняет.
// ПРАВИЛО: у каждого нового скрипта должен быть свой source с его командой.
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/source = "// source stripped"

/proc/cyber_listing(title, text, col)
	return "<div style='font-family: monospace; color: [col]; border-left: 2px solid [col]; padding-left: 6px; margin: 4px 0;'><b>[title]</b><br>[replacetext(text, "\n", "<br>")]</div>"

/mob/observer/cyberspace/proc/read_script(singleton/cyber_script/S)
	to_chat(src, cyber_listing("[S.name].NSC", S.source, S.hand_color))

/obj/item/cyber_script_chip/examine(mob/user, distance, is_adjacent)
	. = ..()
	if (script && distance <= 1)
		to_chat(user, cyber_listing("[script.name].NSC", script.source, script.hand_color))

/// Прошивка деки: читается в программе deckware.
/proc/cyber_firmware()
	return {"grip: hold SELF, pull, let go
fast grip: wheel | 1..8 | 0
tty: status, say, lift, clear, exit, emergency
cord: home if home is under it. else: pull FAR, wait for the shake, let go
// rev.7: somebody keeps drawing on the floor. do not patch, it answers"}

/singleton/cyber_script/ping
	source = {"on "ping" or release(SELF):
  shout(radius = 14); echoes live 10s
  tty "scan" repeats what the deck still remembers
  loose paper on the wind? tty "grab"
// everyone hears the shout. everyone sees the echo"}

/singleton/cyber_script/proxy
	source = {"on "install proxy" NID or release(DEVICE):
  assert firewall(DEVICE) == down
  grow roots; console: 5 tiles. power node: the whole room
  then "connect" NID, "open" NID, "stop"
  "install botnet" NID: teach it to think for you. "botnet": roll call
// three impatient handshakes in a row are a knock with a boot"}

/singleton/cyber_script/breach
	source = {"on "breach soft|hard" NID or release(DEVICE):
  soft: pick the lock. quiet. may shrug you off
  if held(DEVICE) until it shakes: hard. loud. everybody knows
  things that walk have no wall: "hijack" NID, "shell", "speak"
  the ones with a cockpit answer only inside your roots
// only consoles, handhelds and power nodes have a wall worth breaking"}

/singleton/cyber_script/solntsepek
	source = {"on "fire" n|s|e|w or release(DIRECTION):
  burn ICE until charge == 0, then burst
  if ICE is black: they will come
// red rooms come and go: "crack" DIGITS, "take" N
// five black rooms. inside: a heart. tty "access", then "run"
// tty "defuse" exists for a reason. watch your feet"}

/singleton/cyber_script/hussar
	source = {"on "hussar" or release(SELF):
  ride(60s); foreach hunter: cut()
  dies from one touch. never complains
// hunters prefer him to you. usually"}

/singleton/cyber_script/tapeworm
	source = {"on "worm" n|s|e|w or release(DIRECTION):
  assert ICE is adjacent
  eat(one block); leash = 4 tiles; deck gets hot
  hole closes in 40s
// makes no sound. can be seen. hates antivirus"}

/singleton/cyber_script/backdoor
	source = {"on "install backdoor" NID or release(DEVICE):
  assert DEVICE is already yours
  sew(); max 4, the oldest unravels
  in the flesh, within 9 tiles: "Trigger Backdoor"
// ten seconds. then ash"}

/singleton/cyber_script/cryo
	source = {"on "cryo" or release(SELF):
  heat -= 50
// tastes like metal"}

/singleton/cyber_script/veil
	source = {"on "veil" or release(SELF):
  foreach hunter: forget(me)
// the fortress does not forget. only its dogs do"}

/singleton/cyber_script/tech/mend
	source = {"#pragma warden
on "mend" or release(SELF):
  regrow(ICE, 6 tiles); crush(whatever is chewing on it)"}

/singleton/cyber_script/tech/scrub
	source = {"#pragma warden
on "scrub" or release(SELF):
  wipe(foreign roots, seams, bots; 10 tiles); firewalls up"}

/singleton/cyber_script/tech/trace
	source = {"#pragma warden
on "trace" or release(RUNNER):
  follow the wire back to the meat; tell Security
  tty "netstat" keeps the address for 5 min"}

/singleton/cyber_script/tech/sever
	source = {"#pragma warden
on "sever" or release(RUNNER | HUNTER | ENTITY):
  range 3; deck(RUNNER).heat += 35
// a thrown blade can be dodged. a typed one can not"}

/singleton/cyber_script/tech/quarantine
	source = {"#pragma warden
on "quarantine" or release(ENTITY):
  cage(20s, 6 tiles); while caged: it bleeds twice"}

/singleton/cyber_script/tech/decrypt
	source = {"#pragma warden
on "decrypt" or release(RED ICE | RED CORE):
  ICE: a silent door. CORE: one digit
  tty "crack" DIGITS, "take" N"}

/singleton/cyber_script/sysop_wall
	source = {"#pragma sysop
on "wall" n|s|e|w or release(DIRECTION):
  ICE, three across, 3 min"}

/singleton/cyber_script/sysop_lift
	source = {"#pragma sysop
on "uplift" or release(SELF):
  pad here, 2 min; tty "lift up|down""}

/singleton/cyber_script/sysop_trap
	source = {"#pragma sysop
on "trap mine|tar" or release(SELF):
  hide(mine); if held(SELF) until it shakes: tar"}

/singleton/cyber_script/sysop_warden
	source = {"#pragma sysop
on "warden" or release(SELF):
  foreach stranger within 10: send(dog)
// tty "netstat": who is a stranger"}

/singleton/cyber_script/ice_image/black
	source = {"// not for the deck. for the meat
target: implants(WEARER), 4 layers
on touch(INTRUDER):
  burn(deck); burn(whoever is holding it)
build: a disk. write it on the table that reads spines, as often as you like
// will not stay on hardware that runs hot"}

/singleton/cyber_script/ice_image/military
	source = {"#pragma fleet
target: implants(WEARER), 6 layers
on touch(INTRUDER):
  burn(deck); burn(whoever is holding it)
  every 30s: release(hunter, scent = INTRUDER)
build: a disk. write it on the table that reads spines
// found aboard. nobody signed for it"}
