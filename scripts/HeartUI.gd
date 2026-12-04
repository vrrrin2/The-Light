extends RefCounted
## Your Heart (V2.3): data, supportive taglines and the history list.
## The daily question itself is a dedicated page (scripts/pages/HeartPage.gd) - never an overlay on Home.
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

const TAGLINES := {
	"Peaceful": {
		"en": ["Keep this calm close today.", "Peace looks beautiful on you.", "Carry this quiet light with you.", "Let today stay soft and steady."],
		"bn": ["আজ এই শান্তিটা কাছে রেখো।", "শান্তিতে তোমাকে সুন্দর লাগে।", "এই নীরব আলোটা সাথে রাখো।", "আজকের দিনটা নরম আর স্থির থাকুক।"],
		"bl": ["Aj ei shanti ta kache rekho.", "Shantite tomake shundor lage.", "Ei nirob alo ta shathe rakho.", "Ajker din ta norom ar sthir thakuk."],
	},
	"Good": {
		"en": ["That makes your Light glow brighter.", "Hold on to this good feeling.", "Your joy is a light for today.", "Let this goodness grow gently."],
		"bn": ["এতে তোমার আলো আরও উজ্জ্বল হলো।", "এই ভালো লাগাটা ধরে রাখো।", "তোমার আনন্দই আজকের আলো।", "এই ভালোটুকু ধীরে ধীরে বাড়ুক।"],
		"bl": ["Ete tomar alo aro ujjol holo.", "Ei bhalo laga ta dhore rakho.", "Tomar anondoi ajker alo.", "Ei bhalotuku dhire dhire baruk."],
	},
	"Hopeful": {
		"en": ["Hold on to that hope. It is light.", "Hope is the first light of morning.", "Small hopes grow into bright days.", "Keep walking toward your light."],
		"bn": ["আশাটা ধরে রাখো। ওটাই আলো।", "আশা হলো ভোরের প্রথম আলো।", "ছোট্ট আশা থেকেই উজ্জ্বল দিন আসে।", "তোমার আলোর দিকে হাঁটতে থাকো।"],
		"bl": ["Asha ta dhore rakho. Otai alo.", "Asha holo bhorer prothom alo.", "Chotto asha thekei ujjol din ashe.", "Tomar alor dike hatte thako."],
	},
	"Tired": {
		"en": ["Rest is allowed. Go gently today.", "Even the sun rests each night.", "Slow is still moving forward.", "Be soft with yourself today."],
		"bn": ["বিশ্রাম নেওয়া যায়। আজ ধীরে চলো।", "সূর্যও প্রতি রাতে বিশ্রাম নেয়।", "ধীরে চলাও এগিয়ে চলা।", "আজ নিজের সাথে নরম থেকো।"],
		"bl": ["Bishram neowa jay. Aj dhire cholo.", "Shurjo-o proti raate bishram ney.", "Dhire cholao egiye chola.", "Aj nijer shathe norom theko."],
	},
	"Low": {
		"en": ["Take today gently. Your Light is with you.", "Low days pass. You are not alone.", "One small breath at a time.", "Even a small light changes a dark room."],
		"bn": ["আজ নিজের সাথে কোমল থেকো। তোমার আলো পাশে আছে।", "মন খারাপের দিনও কেটে যায়। তুমি একা নও।", "একটু একটু করে শ্বাস নাও।", "ছোট্ট আলোও অন্ধকার ঘর বদলে দেয়।"],
		"bl": ["Aj nijer shathe komol theko. Tomar alo pashe ache.", "Mon kharaper din-o kete jay. Tumi eka nao.", "Ektu ektu kore shash nao.", "Chotto alo-o ondhokar ghor bodle dey."],
	},
	"Heavy": {
		"en": ["You don't carry it alone. Your Light is here.", "Set some of it down. Breathe.", "Heavy hearts still hold light.", "Let today be lighter, one step at a time."],
		"bn": ["একা বইতে হবে না। তোমার আলো পাশে আছে।", "কিছুটা নামিয়ে রাখো। শ্বাস নাও।", "ভারী মনেও আলো থাকে।", "একটা একটা পা ফেলে আজকের দিনটা হালকা হোক।"],
		"bl": ["Eka boite hobe na. Tomar alo pashe ache.", "Kichuta namiye rakho. Shash nao.", "Bhari mone-o alo thake.", "Ekta ekta pa fele ajker din ta halka hok."],
	},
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


## Kept for compatibility: opens the dedicated Your Heart page.
static func maybe_ask(m) -> void:
	if not answered_today(m):
		ask(m)


static func ask(m) -> void:
	m.close_dialog()
	m.go("heart")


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


## One random supportive line for the chosen state, never the same line twice in a row.
static func pick_tagline(m, state: String) -> String:
	var pool: Dictionary = TAGLINES.get(state, TAGLINES["Low"])
	var arr: Array = pool.get(m.lang(), pool["en"])
	var last: String = str(m.profile.get("heart_last_line", ""))
	var idx: int = randi() % arr.size()
	if arr.size() > 1 and "%s:%d" % [state, idx] == last:
		idx = (idx + 1 + randi() % (arr.size() - 1)) % arr.size()
	m.profile["heart_last_line"] = "%s:%d" % [state, idx]
	m.save_profile()
	return str(arr[idx]).replace("{name}", m.player_name())


static func reply_for(m, state: String) -> String:
	return pick_tagline(m, state)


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
