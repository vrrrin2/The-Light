extends RefCounted
## Your Heart (V2.2): one centred popup on the first opening of each local day, and a simple diary.
## The popup lives on the overlay layer, so the Home page underneath never moves or resizes.
## After an answer, the supportive line is shown in the EXISTING Home tagline (see HomePage.show_heart_line).
## Data: profile["heart_log"] = [{"date": "YYYY-MM-DD", "state": "Peaceful"}, ...] newest first.

const UI = preload("res://scripts/UI.gd")

const STATES := ["Peaceful", "Good", "Hopeful", "Tired", "Low", "Heavy"]
const COLORS := {
	"Peaceful": Color(0.55, 0.85, 1.0),
	"Good": Color(0.55, 0.95, 0.80),
	"Hopeful": Color(1.0, 0.86, 0.60),
	"Tired": Color(0.72, 0.74, 0.95),
	"Low": Color(0.62, 0.68, 0.88),
	"Heavy": Color(0.80, 0.64, 0.88),
}
const EXPR := {"Peaceful": "calm", "Good": "happy", "Hopeful": "encouraged", "Tired": "sleepy", "Low": "love", "Heavy": "love"}
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const REPLY := {
	"Peaceful": {"en": "Keep this calm close today.", "bn": "আজ এই শান্তিটা কাছে রেখো।", "bl": "Aj ei shanti ta kache rekho."},
	"Good": {"en": "That makes your Light glow brighter.", "bn": "এতে তোমার আলো আরও উজ্জ্বল হলো।", "bl": "Ete tomar alo aro ujjol holo."},
	"Hopeful": {"en": "Hold on to that hope. It is light.", "bn": "আশাটা ধরে রাখো। ওটাই আলো।", "bl": "Asha ta dhore rakho. Otai alo."},
	"Tired": {"en": "Rest is allowed. Go gently today.", "bn": "বিশ্রাম নেওয়া যায়। আজ ধীরে চলো।", "bl": "Bishram neowa jay. Aj dhire cholo."},
	"Low": {"en": "Take today gently. Your Light is with you.", "bn": "আজ নিজের সাথে কোমল থেকো। তোমার আলো পাশে আছে।", "bl": "Aj nijer shathe komol theko. Tomar alo pashe ache."},
	"Heavy": {"en": "You don't carry it alone. Your Light is here.", "bn": "একা বইতে হবে না। তোমার আলো পাশে আছে।", "bl": "Eka boite hobe na. Tomar alo pashe ache."},
}


## Makes old or missing save data safe, and converts a V1.1 heart check-in into one diary entry.
static func migrate(m) -> void:
	var p: Dictionary = m.profile
	var raw = p.get("heart_log", [])
	var log: Array = raw if raw is Array else []
	var old = p.get("heart", {})
	if old is Dictionary and not bool(p.get("heart_migrated", false)):
		var od: Dictionary = old
		var d: String = str(od.get("date", ""))
		if d.length() == 10:
			var sc: int = int(od.get("score", 8))
			var st: String = "Heavy"
			if sc >= 12:
				st = "Peaceful"
			elif sc >= 8:
				st = "Good"
			elif sc >= 4:
				st = "Tired"
			var exists: bool = false
			for e in log:
				if e is Dictionary and str((e as Dictionary).get("date", "")) == d:
					exists = true
			if not exists:
				log.append({"date": d, "state": st})
		p["heart_migrated"] = true
	var clean: Array = []
	var seen: Dictionary = {}
	for e in log:
		if not (e is Dictionary):
			continue
		var ed: Dictionary = e
		var dd: String = str(ed.get("date", ""))
		var ss: String = str(ed.get("state", ""))
		if dd.length() != 10 or not STATES.has(ss) or seen.has(dd):
			continue
		seen[dd] = true
		clean.append({"date": dd, "state": ss})
	clean.sort_custom(func(a, b) -> bool: return str(a["date"]) > str(b["date"]))
	while clean.size() > 400:
		clean.pop_back()
	p["heart_log"] = clean
	if not clean.is_empty():
		p["heart_today_date"] = str(clean[0]["date"])
		p["heart_today_state"] = str(clean[0]["state"])


static func answered_today(m) -> bool:
	for e in m.profile.get("heart_log", []):
		if e is Dictionary and str((e as Dictionary).get("date", "")) == m.today():
			return true
	return false


## Shows the daily question at most once per app session per day, and never after it was answered.
static func maybe_ask(m) -> void:
	migrate(m)
	if answered_today(m) or m.dialog_open():
		return
	if str(m.get_meta("heart_asked_day", "")) == m.today():
		return
	m.set_meta("heart_asked_day", m.today())
	ask(m)


static func record(m, state: String) -> void:
	migrate(m)
	var log: Array = m.profile["heart_log"]
	var day: String = m.today()
	for i in range(log.size() - 1, -1, -1):
		if str((log[i] as Dictionary).get("date", "")) == day:
			log.remove_at(i)
	log.push_front({"date": day, "state": state})
	m.profile["heart_log"] = log
	m.profile["heart_today_date"] = day
	m.profile["heart_today_state"] = state
	m.save_profile()
	m.journal_add("heart", 1.0)


static func reply_for(m, state: String) -> String:
	var r: Dictionary = REPLY.get(state, REPLY["Low"])
	return str(r.get(m.lang(), r["en"])).replace("{name}", m.player_name())


static func _answer_box(col: Color, alpha: float) -> StyleBoxFlat:
	return UI.box(Color(col.r, col.g, col.b, alpha), Color(col.r, col.g, col.b, 0.36), 34, 1, 16, 14)


## The daily question: one compact, centred, rounded popup above the unchanged Home page.
static func ask(m) -> void:
	m.close_dialog()
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	m.overlay.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	var w: float = minf(620.0, m.vs().x - 64.0)
	card.custom_minimum_size = Vector2(w, 0)
	var sb: StyleBoxFlat = UI.box(Color(0.07, 0.11, 0.21, 0.96), Color(0.55, 0.85, 1.0, 0.24), 40, 1, 32, 30)
	sb.shadow_color = Color(0.35, 0.62, 1.0, 0.18)
	sb.shadow_size = 24
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	card.add_child(box)
	var ic: Control = UI.icon("heart", 54, Color(1.0, 0.70, 0.78))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ic)
	box.add_child(UI.label(m.t("How are you feeling today, {name}?"), 29, UI.C_TEXT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for st in STATES:
		var state: String = st
		var col: Color = COLORS[state]
		var b := Button.new()
		b.text = m.t(state)
		b.focus_mode = Control.FOCUS_NONE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		b.add_theme_font_size_override("font_size", 25)
		b.add_theme_stylebox_override("normal", _answer_box(col, 0.07))
		b.add_theme_stylebox_override("hover", _answer_box(col, 0.11))
		b.add_theme_stylebox_override("pressed", _answer_box(col, 0.22))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(cn, col.lerp(Color(1, 1, 1), 0.55))
		grid.add_child(b)
		b.pressed.connect(func() -> void: _answer(m, root, card, state))
	var later := Button.new()
	later.text = m.t("Not now")
	later.flat = true
	later.focus_mode = Control.FOCUS_NONE
	later.add_theme_font_size_override("font_size", 21)
	for cn2 in ["font_color", "font_hover_color", "font_pressed_color"]:
		later.add_theme_color_override(cn2, UI.C_FAINT)
	box.add_child(later)
	later.pressed.connect(func() -> void: _close(m, root, card))
	m.dialog = root
	root.modulate.a = 0.0
	card.pivot_offset = Vector2(w * 0.5, 260.0)
	card.scale = Vector2(0.96, 0.96)
	var tw: Tween = m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(card, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	m.light.set_expr("curious", 2.0)


static func _close(m, root: Control, card: Control) -> void:
	if m.dialog == root:
		m.dialog = null
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in root.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw: Tween = m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(card, "scale", Vector2(0.97, 0.97), 0.35)
	tw.chain().tween_callback(root.queue_free)


static func _answer(m, root: Control, card: Control, state: String) -> void:
	if root.has_meta("done"):
		return
	root.set_meta("done", true)
	record(m, state)
	m.light.set_expr(str(EXPR[state]), 2.6)
	m.light.pulse(0.4)
	m.audio.fx("coo", -8.0)
	m.haptic_named("happy")
	_close(m, root, card)
	var line: String = reply_for(m, state)
	var pg = m.page
	if pg != null and is_instance_valid(pg) and pg.has_method("show_heart_line"):
		pg.call("show_heart_line", line)


static func fmt_date(m, d: String) -> String:
	if d == m.today():
		return m.t("Today")
	var parts: PackedStringArray = d.split("-")
	if parts.size() != 3:
		return d
	var mi: int = clampi(int(parts[1]) - 1, 0, 11)
	var s: String = "%02d %s" % [int(parts[2]), m.t(str(MONTHS[mi]))]
	if parts[0] != m.today().substr(0, 4):
		s += " " + parts[0]
	return s


## Heart history: date - condition, newest first, scrolls safely, opens separately from Home.
static func show_history(m) -> void:
	migrate(m)
	var inner: VBoxContainer = m._dialog_shell(m.t("Your Heart"), "", 640.0)
	var log: Array = m.profile["heart_log"]
	if log.is_empty():
		inner.add_child(UI.label(m.t("No entries yet. Your daily heart notes will appear here."), 22, UI.C_MUTED))
	for e in log:
		var ed: Dictionary = e
		var st: String = str(ed["state"])
		var col: Color = COLORS.get(st, UI.C_ACCENT)
		var rowp := PanelContainer.new()
		rowp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rowp.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.07), 22, 1, 22, 14))
		inner.add_child(rowp)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 16)
		rowp.add_child(row)
		var dl: Label = UI.label(fmt_date(m, str(ed["date"])), 23, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		dl.custom_minimum_size = Vector2(170, 0)
		row.add_child(dl)
		var ic: Control = UI.icon("heart", 30, col)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var sl: Label = UI.label(m.t(st), 23, col.lerp(Color(1, 1, 1), 0.45), HORIZONTAL_ALIGNMENT_LEFT)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sl)
	var outer: VBoxContainer = m._outer(inner)
	if not answered_today(m):
		var ask_b: Button = m.pill(m.t("How are you today?"), 25, true)
		outer.add_child(ask_b)
		ask_b.pressed.connect(func() -> void: ask(m))
	var close_b: Button = m.pill(m.t("Close"), 25, false)
	outer.add_child(close_b)
	close_b.pressed.connect(Callable(m, "close_dialog"))
	m.light.set_expr("love", 1.5)
