extends RefCounted
## Your Heart (V2.0): one warm question on the first opening of each local day, and a simple diary.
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
	"Peaceful": {"en": "I can feel your calm. Let's keep it close today.", "bn": "তোমার শান্তিটা টের পাচ্ছি। আজ এটা কাছে রাখি।", "bl": "Tomar shanti ta ter pacchi. Aj eta kache rakhi."},
	"Good": {"en": "That makes me glow. I'm happy for you.", "bn": "শুনে আমি উজ্জ্বল হয়ে উঠলাম। তোমার জন্য খুশি।", "bl": "Shune ami ujjol hoye uthlam. Tomar jonno khushi."},
	"Hopeful": {"en": "Hope is a quiet kind of light. Hold on to it.", "bn": "আশা এক নীরব আলো। ওটা ধরে রাখো।", "bl": "Asha ek nirob alo. Ota dhore rakho."},
	"Tired": {"en": "Rest is allowed. Be gentle with yourself today.", "bn": "বিশ্রাম নেওয়া যায়। আজ নিজের সাথে কোমল থেকো।", "bl": "Bishram neowa jay. Aj nijer shathe komol theko."},
	"Low": {"en": "I'm right here with you. One small breath at a time.", "bn": "আমি তোমার পাশেই আছি। একটু একটু করে শ্বাস নাও।", "bl": "Ami tomar pashei achi. Ektu ektu kore shash nao."},
	"Heavy": {"en": "You don't have to carry it alone. I'm staying close.", "bn": "একা বয়ে বেড়াতে হবে না। আমি কাছেই আছি।", "bl": "Eka boye berate hobe na. Ami kachei achi."},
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
	m.save_profile()
	m.journal_add("heart", 1.0)


static func _reply(m, state: String) -> String:
	var r: Dictionary = REPLY[state]
	return str(r.get(m.lang(), r["en"]))


static func _answer_box(col: Color, alpha: float) -> StyleBoxFlat:
	return UI.box(Color(col.r, col.g, col.b, alpha), Color(col.r, col.g, col.b, 0.38), 36, 1, 18, 14)


## The daily question: a soft floating card near the bottom, so the Light stays visible above it.
static func ask(m) -> void:
	m.close_dialog()
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	m.overlay.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.30)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	var sb: StyleBoxFlat = UI.box(Color(0.07, 0.11, 0.21, 0.94), Color(0.55, 0.85, 1.0, 0.26), 38, 1, 30, 28)
	sb.shadow_color = Color(0.35, 0.62, 1.0, 0.20)
	sb.shadow_size = 22
	card.add_theme_stylebox_override("panel", sb)
	root.add_child(card)
	UI.place(card, 0.06, 1.0, 0.94, 1.0, 0.0, 0.0, 0.0, -96.0)
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	card.add_child(box)
	box.add_child(UI.label(m.t("How are you feeling today, {name}?"), 29, UI.C_TEXT))
	box.add_child(UI.label(m.t("One small note for your heart diary."), 21, UI.C_MUTED))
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
		b.pressed.connect(func() -> void: _answer(m, root, state))
	var later := Button.new()
	later.text = m.t("Not now")
	later.flat = true
	later.focus_mode = Control.FOCUS_NONE
	later.add_theme_font_size_override("font_size", 21)
	for cn2 in ["font_color", "font_hover_color", "font_pressed_color"]:
		later.add_theme_color_override(cn2, UI.C_FAINT)
	box.add_child(later)
	later.pressed.connect(func() -> void: _dismiss(m, root))
	m.dialog = root
	root.modulate.a = 0.0
	card.offset_bottom = -70.0
	var tw: Tween = m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_property(card, "offset_bottom", -96.0, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	m.light.set_expr("curious", 2.0)


static func _dismiss(m, root: Control) -> void:
	if m.dialog == root:
		m.dialog = null
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw: Tween = m.create_tween()
	tw.tween_property(root, "modulate:a", 0.0, 0.4)
	tw.tween_callback(root.queue_free)


static func _answer(m, root: Control, state: String) -> void:
	if root.has_meta("done"):
		return
	root.set_meta("done", true)
	record(m, state)
	m.light.set_expr(str(EXPR[state]), 2.6)
	m.light.pulse(0.4)
	m.audio.fx("coo", -8.0)
	m.haptic_named("happy")
	_dismiss(m, root)
	m.float_msg(_reply(m, state), 4.5)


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


## Heart history: date + condition, newest first, scrolls safely.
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
