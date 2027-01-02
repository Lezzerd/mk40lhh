// ---------------------------------------------------------------------------
// МИННОЕ ПОЛЕ ВОЕННОГО ЯДРА: сапёр. Замок ядра -- квадрат CYBER_FIELD_SIDE x CYBER_FIELD_SIDE ячеек,
// под CYBER_FIELD_MINES из них заряды. Висит над ядром; поле у сегмента одно на всех, и каждый раннер внутри
// видит и чужие ходы.
//
//   щелчок            -- вскрыть ячейку; цифра -- сколько зарядов вокруг;
//   правый, Shift, Ctrl -- флажок;
//   щелчок по цифре, вокруг которой флажков сколько надо, -- вскрыть остальных её соседей.
// Первая ячейка всегда чиста: заряды раскладываются вокруг неё. Подрыв жжёт деку и будит охотников,
// CYBER_FIELD_STRIKES подрывов -- сегмент стирает себя (заброшенная крепость начинает заново: lockout() в den.dm). Вскрыты все чистые ячейки или помечены ровно все заряды --
// хранилище открыто. Скриптов, которые решают поле за игрока, нет и быть не должно.
// ---------------------------------------------------------------------------
#define CYBER_FIELD_SIDE     9
#define CYBER_FIELD_MINES    10
#define CYBER_FIELD_STRIKES  3
#define CYBER_FIELD_PITCH    18
#define CYBER_FIELD_ICON     'mods/cyberdeck/icons/cyber_field.dmi'
#define CYBER_FIELD_CLOSED   0
#define CYBER_FIELD_OPEN     1
#define CYBER_FIELD_FLAG     2
#define CYBER_FIELD_HIT      3               // подорванный заряд: он уже на виду

/datum/cyber_fortress/military
	/// по ячейке: состояние
	var/list/cells
	/// номера ячеек с зарядами; null -- ещё не разложены
	var/list/charges
	var/strikes = 0
	var/field_mines = CYBER_FIELD_MINES
	var/field_strikes = CYBER_FIELD_STRIKES

/datum/cyber_fortress/military/proc/field_near(i)
	. = list()
	var/col = (i - 1) % CYBER_FIELD_SIDE
	var/row = round((i - 1) / CYBER_FIELD_SIDE)
	for (var/dx = -1 to 1)
		for (var/dy = -1 to 1)
			if (!dx && !dy)
				continue
			if (col + dx < 0 || col + dx >= CYBER_FIELD_SIDE || row + dy < 0 || row + dy >= CYBER_FIELD_SIDE)
				continue
			. += (row + dy) * CYBER_FIELD_SIDE + col + dx + 1

/datum/cyber_fortress/military/proc/field_count(i)
	return length(field_near(i) & charges)

/datum/cyber_fortress/military/proc/field_start()
	if (!cells)
		cells = new /list(CYBER_FIELD_SIDE * CYBER_FIELD_SIDE)
		for (var/i = 1 to length(cells))
			cells[i] = CYBER_FIELD_CLOSED

/datum/cyber_fortress/military/proc/field_lay(first)
	charges = list()
	var/list/free = list()
	for (var/i = 1 to length(cells))
		free += i
	free -= first
	free -= field_near(first)
	for (var/i = 1 to field_mines)
		charges += pick_n_take(free)

/// Вскрыть ячейку и всё пустое вокруг. Номер заряда, если нарвались, иначе 0.
/datum/cyber_fortress/military/proc/field_open(i)
	if (cells[i] != CYBER_FIELD_CLOSED)
		return 0
	if (!charges)
		field_lay(i)
	if (i in charges)
		cells[i] = CYBER_FIELD_HIT
		return i
	var/list/todo = list(i)
	for (var/n = 1; n <= length(todo); n++)
		var/c = todo[n]
		cells[c] = CYBER_FIELD_OPEN
		if (field_count(c))
			continue
		for (var/k in field_near(c))
			if (cells[k] == CYBER_FIELD_CLOSED && !(k in todo))
				todo += k
	return 0

/datum/cyber_fortress/military/proc/field_done()
	if (!charges)
		return FALSE
	var/shut = 0
	var/right = 0
	var/wrong = 0
	for (var/i = 1 to length(cells))
		if (cells[i] == CYBER_FIELD_FLAG)
			if (i in charges)
				right++
			else
				wrong++
		if (cells[i] != CYBER_FIELD_OPEN && !(i in charges))
			shut++
		if (cells[i] == CYBER_FIELD_HIT)
			right++
	return !shut || (!wrong && right == length(charges))


// ---------------------------------------------------------------------------
// Раннер
// ---------------------------------------------------------------------------
/mob/observer/cyberspace
	/// раскрытое поле: номер ячейки -> лепесток
	var/list/field_view

/mob/observer/cyberspace/close_petals()
	field_view = null
	return ..()

/mob/observer/cyberspace/proc/open_field(datum/cyber_fortress/military/M)
	if (leaving || web_suspended || !M || M.unlocked || M.collapsed)
		return
	var/shut = M.sealed_by()
	if (shut)
		console_error("[M.name]: [shut]")
		return
	if (!begin_petals(M.core))
		return
	M.field_start()
	petals_until = M.expire
	field_view = list()
	var/datum/callback/cb = new Callback(src, PROC_REF(field_click), M)
	var/half = (CYBER_FIELD_SIDE - 1) / 2
	// поле висит над ядром, а у верхнего края экрана -- под ним
	var/base = (M.core.y - y) * 32 + 40 + CYBER_FIELD_SIDE * CYBER_FIELD_PITCH > view_hy * 32 + 16 ? -36 - (CYBER_FIELD_SIDE - 1) * CYBER_FIELD_PITCH : 40
	for (var/i = 1 to length(M.cells))
		var/obj/screen/cyber_petal/P = new
		P.icon = CYBER_FIELD_ICON
		P.user = src
		P.payload = i
		P.on_click = cb
		P.swells = FALSE
		P.pixel_x = round(((i - 1) % CYBER_FIELD_SIDE - half) * CYBER_FIELD_PITCH)
		P.pixel_y = base + round((i - 1) / CYBER_FIELD_SIDE) * CYBER_FIELD_PITCH
		P.alpha = 0
		animate(P, alpha = 235, time = 3 + (i % CYBER_FIELD_SIDE) / 2)
		petals += P
		petal_holder.vis_contents += P
		field_view["[i]"] = P
		draw_cell(M, i)
	sound_to(src, sound('sound/machines/defib_charge.ogg', volume = 25))

/mob/observer/cyberspace/proc/draw_cell(datum/cyber_fortress/military/M, i)
	var/obj/screen/cyber_petal/P = field_view?["[i]"]
	if (!P)
		return
	var/static/list/heat = list("#6cd8b8", "#9ad27a", "#e6bc46", "#f09048", "#ff6a4a", "#ff4a5a", "#ff5ad0", "#ffffff")
	P.overlays.Cut()
	switch (M.cells[i])
		if (CYBER_FIELD_CLOSED)
			P.icon_state = "shut"
			P.color = "#c0483a"
		if (CYBER_FIELD_FLAG)
			P.icon_state = "flag"
			P.color = "#e6bc46"
		if (CYBER_FIELD_HIT)
			P.icon_state = "mine"
			P.color = "#ff3030"
		if (CYBER_FIELD_OPEN)
			P.icon_state = "open"
			P.color = "#8a5048"
			var/n = M.field_count(i)
			if (n)
				var/image/D = image(cyber_font_icon(), "[n]")
				D.color = heat[n]
				D.appearance_flags = RESET_COLOR
				D.pixel_x = 12               // глиф лежит в левом нижнем углу иконки, ячейка -- посередине
				D.pixel_y = 11
				P.overlays += D

/mob/observer/cyberspace/proc/field_click(datum/cyber_fortress/military/M, i, list/mods)
	if (leaving || QDELETED(M) || M.unlocked || M.collapsed || !M.contains(src) || get_dist(src, M.core) > CYBER_ACCESS_RANGE)
		close_petals()
		return
	var/hit = 0
	if (mods["right"] || mods["shift"] || mods["ctrl"] || mods["button"] == "right")
		if (M.cells[i] == CYBER_FIELD_CLOSED)
			M.cells[i] = CYBER_FIELD_FLAG
		else if (M.cells[i] == CYBER_FIELD_FLAG)
			M.cells[i] = CYBER_FIELD_CLOSED
		else
			return
		sound_to(src, sound('sound/machines/click.ogg', volume = 25))
	else if (M.cells[i] == CYBER_FIELD_CLOSED)
		hit = M.field_open(i)
		sound_to(src, sound('sound/machines/quiet_beep.ogg', volume = 25))
	else if (M.cells[i] == CYBER_FIELD_OPEN)
		var/list/near = M.field_near(i)
		var/marked = 0
		for (var/k in near)
			marked += (M.cells[k] == CYBER_FIELD_FLAG || M.cells[k] == CYBER_FIELD_HIT)
		if (!marked || marked != M.field_count(i))
			return
		for (var/k in near)
			hit = max(hit, M.field_open(k))
	else
		return
	for (var/mob/observer/cyberspace/R in web.runners)
		if (R.field_view && R.petal_anchor == M.core)
			for (var/k = 1 to length(M.cells))
				R.draw_cell(M, k)
	if (hit)
		field_blast(M)
	else if (M.field_done())
		for (var/mob/observer/cyberspace/R in web.runners)
			if (R.petal_anchor == M.core)
				R.close_petals()
		milbase_unlock(M)

/// Ошибок больше, чем прощают. Может выбросить раннера: вызывать последним.
/datum/cyber_fortress/military/proc/lockout(mob/observer/cyberspace/runner)
	runner.cyber_title("LOCKOUT", "INTRUDER CONFIRMED // ERASING", CYBER_COLOR_MIL)
	collapse("LOCKOUT. ERASING.")

/mob/observer/cyberspace/proc/field_blast(datum/cyber_fortress/military/M)
	M.strikes++
	for (var/mob/observer/cyberspace/R in onlookers(M.core) | src)
		R.cyber_ring(M.core, CYBER_COLOR_MIL, 5, 6)
		R.ice_shards(M.core, 10, 40, "#ff5a3a")
		sound_to(R, cyber_tone('sound/effects/bamf.ogg', volume = 40, frequency = 0.7))
	if (M.strikes >= M.field_strikes)
		M.lockout(src)
		return
	console_error("CHARGE DETONATED ([M.strikes]/[M.field_strikes]).")
	M.alarmed -= "\ref[src]"
	M.alarm(src)
	defense_burn(16, 4, "CHARGE", 0)

#undef CYBER_FIELD_SIDE
#undef CYBER_FIELD_MINES
#undef CYBER_FIELD_STRIKES
#undef CYBER_FIELD_PITCH
#undef CYBER_FIELD_ICON
#undef CYBER_FIELD_CLOSED
#undef CYBER_FIELD_OPEN
#undef CYBER_FIELD_FLAG
#undef CYBER_FIELD_HIT
