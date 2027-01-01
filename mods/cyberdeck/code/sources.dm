// ---------------------------------------------------------------------------
// ИСХОДНИКИ СКРИПТОВ -- единственная справка в моде. Команды консоли HELP нет: игрок узнаёт
// команды и повадки скриптов, читая их код (осмотр чипа; программа deckware;
// Shift-щелчок со скриптом в ладони). Код намекает, а не объясняет.
// ПРАВИЛО: у каждого нового скрипта должен быть свой source с его командой.
// ---------------------------------------------------------------------------
/singleton/cyber_script
	var/source = "// source stripped"

/proc/cyber_listing(title, text, col)
	return "<div style='font-family: monospace; color: [col]; border-left: 2px solid [col]; padding-left: 6px; margin: 4px 0; white-space: pre-wrap;'><b>[title]</b><br>[replacetext(text, "\n", "<br>")]</div>"

/mob/observer/cyberspace/proc/read_script(singleton/cyber_script/S)
	to_chat(src, cyber_listing("[S.name].NFO", S.nfo(), S.hand_color))

/obj/item/cyber_script_chip/examine(mob/user, distance, is_adjacent)
	. = ..()
	if (script && distance <= 1)
		to_chat(user, cyber_listing("[script.name].NFO", script.nfo(), script.hand_color))

/// Прошивка деки: читается в программе deckware.
/proc/cyber_firmware()
	return {"grip: hold SELF, pull, let go
fast grip: wheel | 1..8 | 0
tty: status, say, lift, clear, exit, emergency
cord: home if home is under it. else: pull FAR, wait for the shake, let go
code burns after use. "botctl" on any wired computer bakes more; the more machines think for you, the faster
// rev.7: somebody keeps drawing on the floor. it is not from our crew. it answers"}

/singleton/cyber_script/ping
	source = {"on "ping" or release(SELF):
  shout(whole room); echoes live 45s
  tty "scan" repeats what the deck still remembers
  loose paper on the wind? tty "grab"
// everyone hears the shout. everyone sees the echo"}

/singleton/cyber_script/proxy
	source = {"on "seed" NID or release(DEVICE):
  assert firewall(DEVICE) == down
  grow roots; console: 5 tiles. power node: the whole room
  then "connect" NID, "open" NID, "stop"
  "install botnet" NID: teach it to think for you. "botnet": roll call
// one copy, one seed. who takes and leaves is a leech. you seen them
// three impatient handshakes in a row are a knock with a boot"}

/singleton/cyber_script/breach
	source = {"on "crack" NID or release(DEVICE):
  find the one check that matters. jump over it. quiet
  no patience? somebody sells serials
  things that walk have no wall: "hijack" NID, "shell", "speak"
  the ones with a cockpit answer only inside your roots
// 7 bytes changed, two nights. if it shrug you off, again, not harder
// only consoles, handhelds and power nodes have a wall worth it"}

/singleton/cyber_script/tapeworm
	source = {"on "worm" n|s|e|w or release(DIRECTION):
  assert ICE is adjacent
  eat(one block); leash = 4 tiles; deck gets hot
  hole closes in 40s. the scar does not
// makes no sound. can be seen. hates antivirus
// five black rooms. inside: a heart. tty "access", then "run"
// tty "defuse" exists for a reason. watch your feet"}

/singleton/cyber_script/backdoor
	source = {"on "trainer" NID or release(DEVICE):
  assert DEVICE is already yours
  sew(); max 4, the oldest unravels
  in the flesh, within 9 tiles: "Trigger Backdoor". you are the rules
  implants(OPEN BODY): sew there too. let it choose the moment
  a door is also a file: deckware, key, somebody else's pocket
// +1 life +1 door +1 friend. ten seconds, then ash
// flesh holds three stitches"}

/singleton/cyber_script/tech/mend
	source = {"#pragma warden
on "mend" or release(SELF):
  regrow(ICE, 6 tiles); crush(whatever is chewing on it)
on release(PLACE):
  grow(ICE, PLACE); lives 60s, five at a time
// put it between you and the thing that spits"}

/singleton/cyber_script/tech/scrub
	source = {"#pragma warden
on "scrub" or release(SELF):
  wipe(foreign roots, seams, bots; 10 tiles); firewalls up"}

/singleton/cyber_script/tech/trace
	source = {"#pragma warden
on "trace" or release(RUNNER):
  follow the wire back to the meat; tell Security
  tty "netstat" keeps the address for 5 min"}

/singleton/cyber_script/tech/quarantine
	source = {"#pragma warden
on "quarantine" or release(ENTITY):
  cage(20s, 6 tiles); while caged: it bleeds twice
  again, while caged: fold(ENTITY) -> file
on release(RUNNER):
  wall_up(their way home, 90s)
// a file with teeth is still a file. somebody will open it"}

/singleton/cyber_script/sysop_lift
	source = {"#pragma sysop
on "uplift" or release(SELF):
  pad here, 2 min; tty "lift up|down""}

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
