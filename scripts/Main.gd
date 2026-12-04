extends Control
## The Light - app shell: profile, language, navigation, back/close, haptics, shake, heart check-in,
## ratings, journal and calm cards.

const UI = preload("res://scripts/UI.gd")
const LightScript = preload("res://scripts/Light.gd")
const SkyScript = preload("res://scripts/Sky.gd")
const AudioScript = preload("res://scripts/Audio.gd")
const RippleScript = preload("res://scripts/Ripple.gd")
const Lang = preload("res://scripts/Lang.gd")
const Lang2 = preload("res://scripts/Lang2.gd")
const Lang3 = preload("res://scripts/Lang3.gd")
const HeartUI = preload("res://scripts/HeartUI.gd")
const Words = preload("res://scripts/Words.gd")

const VERSION := "2.3.0"
const SAVE_PATH := "user://the_light_save.json"
const CONFIG_SCRIPT := "res://scripts/Config.gd"
const DEFAULT_NAME := "Light"
const STYLE_NAMES := ["Living Flame", "Fire Bird", "Energy Orb"]
const STYLE_ICONS := ["flame", "bird", "orb"]
const PASSCODE := "777"

const PAGES := {
	"setup": preload("res://scripts/pages/SetupPage.gd"),
	"home": preload("res://scripts/pages/HomePage.gd"),
	"keep": preload("res://scripts/pages/KeepPage.gd"),
	"mylight": preload("res://scripts/pages/MyLightPage.gd"),
	"interact": preload("res://scripts/pages/InteractPage.gd"),
	"breathe": preload("res://scripts/pages/BreathePage.gd"),
	"talk": preload("res://scripts/pages/TalkPage.gd"),
	"quiet": preload("res://scripts/pages/QuietPage.gd"),
	"sleep": preload("res://scripts/pages/SleepPage.gd"),
	"heart": preload("res://scripts/pages/HeartPage.gd"),
	"settings": preload("res://scripts/pages/SettingsPage.gd"),
}

const THEMES := [
	{"name": "Midnight", "top": Color(0.016, 0.03, 0.07), "bottom": Color(0.04, 0.07, 0.15), "glow": Color(0.35, 0.62, 1.0), "accent": Color(0.55, 0.42, 0.95), "core": Color(0.80, 0.93, 1.0), "aura": Color(0.38, 0.67, 1.0)},
	{"name": "Lavender", "top": Color(0.035, 0.025, 0.07), "bottom": Color(0.10, 0.07, 0.17), "glow": Color(0.66, 0.52, 1.0), "accent": Color(1.0, 0.6, 0.8), "core": Color(0.92, 0.88, 1.0), "aura": Color(0.62, 0.55, 1.0)},
	{"name": "Teal", "top": Color(0.01, 0.045, 0.055), "bottom": Color(0.03, 0.11, 0.12), "glow": Color(0.30, 0.90, 0.85), "accent": Color(0.40, 0.60, 1.0), "core": Color(0.82, 1.0, 0.96), "aura": Color(0.32, 0.82, 0.80)},
]

var profile: Dictionary = {
	"name": "", "age": 0, "fire": "", "style": 0, "best": 0, "affection": 0.0, "playful": 0.0,
	"sound": true, "music": true, "haptics": true, "theme": 0, "lang": "en",
	"breath_min": 0.0, "quiet_min": 0.0, "games": 0, "visits": 0,
	"guide_seen": false, "keep_seen": false, "rate_next": 3, "my_ratings": [], "rate_queue": [],
	"journal": {}, "stars": [], "star_day": "", "heart": {}, "heart_log": [], "heart_today_date": "", "heart_today_state": "",
	"sleep_min": 10, "sleep_vol": 0.8, "sleep_cat": 0, "sleep_track": "",
}

var sky = null
var light = null
var audio = null
var fx_top: Node2D
var holder: Control
var overlay: Control
var toast: Label
var float_card: PanelContainer
var float_label: Label
var page = null
var page_name: String = ""
var dialog: Control = null
var db_url: String = ""
var _defaults: Dictionary = {}

var is_web: bool = false
var is_android: bool = false
var autotest: bool = false
var intro_running: bool = false
var sky_progress: float = 0.0
var sky_progress_target: float = 0.0
var sky_calm: float = 0.0
var sky_calm_target: float = 0.0
var sky_hope: float = 0.0
var sky_hope_target: float = 0.0
var sky_intensity: float = 1.0

var _last_back: float = -10.0
var _jsb: Object = null
var _js_back_cb = null
var _toast_tween: Tween = null
var _float_tween: Tween = null
var _acc_prev: Vector3 = Vector3.ZERO
var _shake_hits: Array = []
var _shake_cool: float = 0.0
var _shake_bag: Array = []
var _step: String = "boot"
var _step_t: float = 0.0


func _ready() -> void:
	is_web = OS.has_feature("web")
	is_android = OS.has_feature("android")
	autotest = OS.get_cmdline_user_args().has("--autotest") or OS.get_cmdline_args().has("--autotest")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().set_auto_accept_quit(false)
	randomize()
	_defaults = profile.duplicate(true)
	load_profile()
	_load_config()
	_apply_font()

	sky = SkyScript.new()
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	light = LightScript.new()
	add_child(light)
	fx_top = Node2D.new()
	add_child(fx_top)
	holder = Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast = UI.label("", 25, UI.C_MUTED)
	overlay.add_child(toast)
	UI.place(toast, 0.06, 0.88, 0.94, 0.88, 0.0, -50.0, 0.0, 50.0)
	toast.modulate.a = 0.0

	# Floating message card for shaky moments: its own layer, never pushes or resizes the page.
	float_card = PanelContainer.new()
	float_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsb: StyleBoxFlat = UI.box(Color(0.07, 0.11, 0.21, 0.92), Color(0.55, 0.85, 1.0, 0.35), 30, 1, 30, 22)
	fsb.shadow_color = Color(0.35, 0.62, 1.0, 0.22)
	fsb.shadow_size = 18
	float_card.add_theme_stylebox_override("panel", fsb)
	overlay.add_child(float_card)
	UI.place(float_card, 0.07, 0.0, 0.93, 0.0, 0.0, 26.0, 0.0, 26.0)
	float_label = UI.label("", 27, Color(0.93, 0.97, 1.0))
	float_card.add_child(float_label)
	float_card.modulate.a = 0.0
	float_card.visible = false

	audio = AudioScript.new()
	add_child(audio)
	apply_settings()

	var v: Vector2 = vs()
	light.go_to(Vector2(v.x * 0.5, v.y * 0.45), true)
	light.size_mul = 0.05
	light.cur_size = 0.02
	profile["visits"] = int(profile.get("visits", 0)) + 1
	save_profile()
	_flush_rating_queue()

	if is_web:
		_setup_web()
		get_window().size_changed.connect(_fit_web)
		_fit_web()
	if autotest:
		_run_autotest()
	else:
		_intro()


# ------------------------------------------------------------------ helpers
func vs() -> Vector2:
	return get_viewport_rect().size


func now_s() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func today() -> String:
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(d["year"]), int(d["month"]), int(d["day"])]


func aff_norm() -> float:
	return clampf(float(profile.get("affection", 0.0)) / 60.0, 0.0, 1.0)


func player_name() -> String:
	var n: String = str(profile.get("name", ""))
	return n if n != "" else t("friend")


func fire_name() -> String:
	var n: String = str(profile.get("fire", "")).strip_edges()
	return n if n != "" else DEFAULT_NAME


func style_index() -> int:
	return clampi(int(profile.get("style", 0)), 0, 2)


func style_names() -> Array:
	return STYLE_NAMES


func style_icons() -> Array:
	return STYLE_ICONS


func lang() -> String:
	var l: String = str(profile.get("lang", "en"))
	if l != "en" and l != "bn" and l != "bl":
		l = "en"
	return l


## Translate a UI string. {fire} and {name} are filled in automatically.
func t(key: String) -> String:
	var s: String = key
	var l: String = lang()
	if l != "en" and Lang3.S.has(key):
		var arr3: Array = Lang3.S[key]
		s = str(arr3[0]) if l == "bn" else str(arr3[1])
	elif l != "en" and Lang2.S.has(key):
		var arr2: Array = Lang2.S[key]
		s = str(arr2[0]) if l == "bn" else str(arr2[1])
	elif l != "en" and Lang.S.has(key):
		var arr: Array = Lang.S[key]
		s = str(arr[0]) if l == "bn" else str(arr[1])
	return s.replace("{fire}", fire_name()).replace("{name}", str(profile.get("name", "")))


## A random line from a {en, bn, bl} pool.
func line(pool: Dictionary) -> String:
	var arr: Array = pool.get(lang(), pool.get("en", []))
	if arr.is_empty():
		return ""
	return str(arr[randi() % arr.size()]).replace("{fire}", fire_name()).replace("{name}", player_name())


func themes() -> Array:
	return THEMES


func version() -> String:
	return VERSION


func theme_data() -> Dictionary:
	var i: int = clampi(int(profile.get("theme", 0)), 0, THEMES.size() - 1)
	return THEMES[i]


func _load_config() -> void:
	if ResourceLoader.exists(CONFIG_SCRIPT):
		var scr = load(CONFIG_SCRIPT)
		if scr is GDScript:
			var g: GDScript = scr
			var consts: Dictionary = g.get_script_constant_map()
			db_url = str(consts.get("DB_URL", "")).strip_edges().trim_suffix("/")


func _apply_font() -> void:
	var th := Theme.new()
	var base: Font = ThemeDB.fallback_font
	var fb: Array[Font] = []
	var bn_path: String = "res://fonts/NotoSansBengali.ttf"
	if ResourceLoader.exists(bn_path):
		var bf: Font = load(bn_path)
		if bf != null:
			fb.append(bf)
	var latin_path: String = "res://fonts/NotoSans.ttf"
	if ResourceLoader.exists(latin_path):
		var lf: Font = load(latin_path)
		if lf != null:
			base = lf
			if not fb.is_empty():
				lf.fallbacks = fb
	var fv := FontVariation.new()
	fv.base_font = base
	if not fb.is_empty():
		fv.fallbacks = fb
	th.default_font = fv
	th.default_font_size = 28
	theme = th


func apply_settings() -> void:
	audio.sound_on = bool(profile.get("sound", true))
	audio.music_on = bool(profile.get("music", true))
	var td: Dictionary = theme_data()
	sky.set_param("top_color", td["top"])
	sky.set_param("bottom_color", td["bottom"])
	sky.set_param("glow_color", td["glow"])
	sky.set_param("accent_color", td["accent"])
	light.set_palette(td["core"], td["aura"])
	light.set_style(style_index())
	light.warmth = aff_norm()


func pill(text: String, font_size: int = 28, primary: bool = false) -> Button:
	var b: Button = UI.pill(text, font_size, primary)
	b.pressed.connect(tap_feedback)
	return b


func icon_button(icon_name: String, btn_size: float = 84.0) -> Button:
	var b: Button = UI.icon_button(icon_name, btn_size)
	b.pressed.connect(tap_feedback)
	return b


func back_button(parent: Control) -> Button:
	var b: Button = icon_button("back", 84.0)
	parent.add_child(b)
	UI.place(b, 0.0, 0.0, 0.0, 0.0, 28.0, 44.0, 112.0, 128.0)
	b.pressed.connect(handle_back)
	return b


func title_label(parent: Control, text: String) -> Label:
	var l: Label = UI.label(text, 34, UI.C_TEXT)
	parent.add_child(l)
	UI.place(l, 0.0, 0.0, 1.0, 0.0, 130.0, 44.0, -130.0, 128.0)
	return l


func tap_feedback() -> void:
	audio.fx("drop", -10.0, randf_range(1.05, 1.2))
	haptic(25, 0.5)


# ------------------------------------------------------------------ haptics
func haptic(ms: int, amp: float = 0.6) -> void:
	if not bool(profile.get("haptics", true)):
		return
	if is_android or is_web:
		Input.vibrate_handheld(maxi(ms, 20), clampf(amp, 0.3, 1.0))


func haptic_seq(pattern: Array) -> void:
	for p in pattern:
		var a: Array = p
		var d: float = float(a[0])
		if d <= 0.0:
			haptic(int(a[1]), float(a[2]))
		else:
			get_tree().create_timer(d).timeout.connect(haptic.bind(int(a[1]), float(a[2])))


func haptic_named(kind: String) -> void:
	match kind:
		"soft":
			haptic(25, 0.45)
		"feed":
			haptic_seq([[0.0, 30, 0.6], [0.09, 20, 0.4]])
		"gold":
			haptic_seq([[0.0, 30, 0.6], [0.11, 30, 0.75], [0.22, 50, 0.95]])
		"grow":
			haptic_seq([[0.0, 40, 0.5], [0.14, 50, 0.7], [0.30, 60, 0.85], [0.50, 110, 0.7]])
		"miss":
			haptic_seq([[0.0, 70, 0.45], [0.16, 40, 0.3]])
		"wrong":
			haptic(40, 0.35)
		"heart":
			haptic_seq([[0.0, 45, 0.8], [0.2, 30, 0.5]])
		"giggle":
			haptic_seq([[0.0, 22, 0.5], [0.08, 22, 0.5], [0.16, 22, 0.5]])
		"happy":
			haptic_seq([[0.0, 28, 0.55], [0.12, 40, 0.7]])
		"fly":
			haptic_seq([[0.0, 60, 0.7], [0.1, 30, 0.4]])
		"catch":
			haptic_seq([[0.0, 70, 0.9], [0.12, 25, 0.4]])
		"shake":
			haptic_seq([[0.0, 90, 0.8], [0.15, 70, 0.6], [0.3, 50, 0.45], [0.45, 30, 0.3]])


func ripple(pos: Vector2, c: Color = Color(0.7, 0.9, 1.0), max_r: float = 90.0, dur: float = 1.1, width: float = 2.0) -> void:
	var rp = RippleScript.new()
	fx_top.add_child(rp)
	rp.position = pos
	rp.start(c, max_r, dur, width)


func toast_msg(text: String, dur: float = 2.6) -> void:
	toast.text = text
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast, "modulate:a", 1.0, 0.35)
	_toast_tween.tween_interval(dur)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.6)


## A soft floating message card at the top safe area. It never moves or covers controls' input.
func float_msg(text: String, dur: float = 6.0) -> void:
	float_label.text = text
	float_card.visible = true
	float_card.reset_size()
	if _float_tween != null and _float_tween.is_valid():
		_float_tween.kill()
	float_card.modulate.a = 0.0
	float_card.offset_top = 46.0
	_float_tween = create_tween()
	_float_tween.set_parallel(true)
	_float_tween.tween_property(float_card, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	_float_tween.tween_property(float_card, "offset_top", 26.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_float_tween.chain().tween_interval(dur)
	_float_tween.chain().tween_property(float_card, "modulate:a", 0.0, 1.2)
	_float_tween.chain().tween_callback(func() -> void: float_card.visible = false)


func over_ui(pos: Vector2, ctrls: Array) -> bool:
	if dialog != null:
		return true
	for c in ctrls:
		if not is_instance_valid(c):
			continue
		var ct: Control = c
		if ct.is_visible_in_tree() and ct.get_global_rect().has_point(pos):
			return true
	return false


func dialog_open() -> bool:
	return dialog != null


# ------------------------------------------------------------------ save + journal
func load_profile() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if data is Dictionary:
		var d: Dictionary = data
		for k in d.keys():
			profile[k] = d[k]
	# repair anything old or invalid
	var l: String = str(profile.get("lang", "en"))
	if l != "en" and l != "bn" and l != "bl":
		profile["lang"] = "en"
	profile["style"] = clampi(int(profile.get("style", 0)), 0, 2)
	profile["sleep_min"] = clampi(int(profile.get("sleep_min", 10)), 2, 20)
	profile["sleep_vol"] = clampf(float(profile.get("sleep_vol", 0.8)), 0.0, 1.0)
	profile["sleep_cat"] = clampi(int(profile.get("sleep_cat", 0)), 0, 2)
	for key in ["journal", "heart"]:
		if not (profile.get(key) is Dictionary):
			profile[key] = {}
	for key in ["stars", "my_ratings", "rate_queue"]:
		if not (profile.get(key) is Array):
			profile[key] = []


func save_profile() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(profile))
	f.close()


func journal_add(field: String, amount: float) -> void:
	var jd: Dictionary = profile.get("journal", {})
	var day: String = today()
	var e = jd.get(day, {})
	if not (e is Dictionary):
		e = {}
	var ed: Dictionary = e
	ed[field] = float(ed.get(field, 0.0)) + amount
	jd[day] = ed
	var keys: Array = jd.keys()
	keys.sort()
	while keys.size() > 60:
		jd.erase(keys[0])
		keys.remove_at(0)
	profile["journal"] = jd
	save_profile()


# ------------------------------------------------------------------ navigation
func go(n: String) -> void:
	if not PAGES.has(n):
		return
	close_dialog()
	if page != null and is_instance_valid(page):
		var old: Control = page
		if old.has_method("on_exit"):
			old.call("on_exit")
		old.set_process_input(false)
		old.set_process(false)
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween()
		tw.tween_property(old, "modulate:a", 0.0, 0.22)
		tw.tween_callback(old.queue_free)
	page_name = n
	light.reset_motion()
	apply_settings()
	audio.pad_db = -9.0
	audio.pad2_db = -80.0
	audio.muted_all = 0.0
	sky_calm_target = 0.0
	sky_progress_target = 0.0
	sky_hope_target = 0.0
	sky_intensity = 1.0
	var scr: GDScript = PAGES[n]
	var p: Control = scr.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 0.0
	holder.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page = p
	p.call("setup", self)
	var tw2 := create_tween()
	tw2.tween_property(p, "modulate:a", 1.0, 0.35)
	_set_fullscreen_allowed(n == "home" or n == "mylight" or n == "settings")


func _intro() -> void:
	intro_running = true
	var v: Vector2 = vs()
	light.go_to(Vector2(v.x * 0.5, v.y * 0.42), true)
	light.size_mul = 1.0
	light.set_expr("sleepy", 1.6)
	if is_web:
		var tap: Label = UI.label(t("Tap to begin"), 30, UI.C_MUTED)
		overlay.add_child(tap)
		UI.place(tap, 0.0, 0.62, 1.0, 0.62, 0.0, -30.0, 0.0, 30.0)
		var catcher := Button.new()
		catcher.flat = true
		catcher.focus_mode = Control.FOCUS_NONE
		for sn in ["normal", "hover", "pressed"]:
			catcher.add_theme_stylebox_override(sn, StyleBoxEmpty.new())
		overlay.add_child(catcher)
		catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var tw0 := create_tween().set_loops()
		tw0.tween_property(tap, "modulate:a", 0.35, 1.4)
		tw0.tween_property(tap, "modulate:a", 1.0, 1.4)
		await catcher.pressed
		tw0.kill()
		tap.queue_free()
		catcher.queue_free()
	light.set_expr("happy", 1.5)
	light.pulse(0.6)
	audio.fx("wake", -5.0, 1.0)
	haptic_named("happy")
	var title: Label = UI.label("The Light", 64, UI.C_TEXT)
	overlay.add_child(title)
	UI.place(title, 0.0, 0.62, 1.0, 0.62, 0.0, -50.0, 0.0, 50.0)
	title.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(title, "modulate:a", 1.0, 1.0)
	tw.tween_interval(1.2)
	tw.tween_property(title, "modulate:a", 0.0, 0.7)
	await tw.finished
	title.queue_free()
	intro_running = false
	if str(profile.get("name", "")) == "" or str(profile.get("fire", "")) == "":
		go("setup")
	else:
		go(entry_page())


# ------------------------------------------------------------------ back + close + app life
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		ask_close()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if page != null and is_instance_valid(page) and page.has_method("on_app_pause"):
			page.call("on_app_pause")
		save_profile()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if page != null and is_instance_valid(page) and page.has_method("on_app_resume"):
			page.call("on_app_resume")


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and (k.keycode == KEY_ESCAPE or k.keycode == KEY_BACK):
			if is_web and k.keycode == KEY_ESCAPE:
				return
			handle_back()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed and light != null and dialog == null:
			light.feel(st.position)
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if light != null and dialog == null:
			light.feel(sd.position)


func handle_back() -> void:
	var tn: float = now_s()
	if tn - _last_back < 0.2:
		return
	_last_back = tn
	if dialog != null:
		close_dialog()
		return
	if intro_running:
		return
	if page != null and is_instance_valid(page) and page.has_method("on_back"):
		var consumed: bool = page.call("on_back")
		if consumed:
			return
	match page_name:
		"home", "setup":
			ask_close()
		"interact", "breathe", "talk":
			go("mylight")
		_:
			go("home")


func ask_close() -> void:
	confirm(t("Close The Light?"), t("{fire} will be waiting for you."), t("Close"), t("Stay"), _leave)


func _leave() -> void:
	save_profile()
	if is_web:
		_js("window.tlAllowLeave=true;try{window.close();}catch(e){}")
		info(t("Goodnight, {name}."), t("You can close this tab now."), t("Stay a little longer"))
	else:
		get_tree().quit()


# ------------------------------------------------------------------ dialogs
func _dialog_shell(title: String, body: String, scroll_h: float = 0.0) -> VBoxContainer:
	close_dialog()
	var d := Control.new()
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(d)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.66)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	d.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.09, 0.17, 0.98), Color(0.55, 0.85, 1.0, 0.22), 40, 1, 34, 32))
	d.add_child(panel)
	UI.place(panel, 0.05, 0.5, 0.95, 0.5)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	if title != "":
		box.add_child(UI.label(title, 33, UI.C_TEXT))
	if body != "":
		box.add_child(UI.label(body, 24, UI.C_MUTED))
	var inner: VBoxContainer = box
	if scroll_h > 0.0:
		var sc: ScrollContainer = UI.scroll_area()
		sc.custom_minimum_size = Vector2(0, minf(scroll_h, vs().y * 0.58))
		box.add_child(sc)
		inner = VBoxContainer.new()
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_theme_constant_override("separation", 14)
		sc.add_child(inner)
		inner.set_meta("outer", box)
	d.modulate.a = 0.0
	create_tween().tween_property(d, "modulate:a", 1.0, 0.25)
	dialog = d
	return inner


func _outer(inner: VBoxContainer) -> VBoxContainer:
	if inner.has_meta("outer"):
		return inner.get_meta("outer")
	return inner


func _button_row(box: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	return row


func confirm(title: String, body: String, yes_text: String, no_text: String, on_yes: Callable) -> void:
	var box: VBoxContainer = _dialog_shell(title, body)
	var row: HBoxContainer = _button_row(box)
	var no_b: Button = pill(no_text, 27, false)
	var yes_b: Button = pill(yes_text, 27, true)
	no_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(no_b)
	row.add_child(yes_b)
	no_b.pressed.connect(close_dialog)
	yes_b.pressed.connect(func() -> void:
		close_dialog()
		on_yes.call()
	)


func info(title: String, body: String, ok_text: String) -> void:
	var box: VBoxContainer = _dialog_shell(title, body)
	var ok_b: Button = pill(ok_text, 27, true)
	box.add_child(ok_b)
	ok_b.pressed.connect(close_dialog)


func guide(title: String, rows: Array) -> void:
	var inner: VBoxContainer = _dialog_shell(title, "", 760.0)
	for r in rows:
		var ra: Array = r
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		inner.add_child(row)
		row.add_child(UI.label(t(str(ra[0])), 24, UI.C_ACCENT, HORIZONTAL_ALIGNMENT_LEFT))
		row.add_child(UI.label(t(str(ra[1])), 23, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var ok_b: Button = pill(t("Got it"), 27, true)
	_outer(inner).add_child(ok_b)
	ok_b.pressed.connect(close_dialog)


func prompt(title: String, body: String, placeholder: String, ok_text: String, on_ok: Callable, max_len: int = 120, numeric: bool = false) -> void:
	var box: VBoxContainer = _dialog_shell(title, body)
	var e: LineEdit = UI.line_edit(placeholder, max_len)
	if numeric:
		e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		e.secret = true
	box.add_child(e)
	var row: HBoxContainer = _button_row(box)
	var no_b: Button = pill(t("Cancel"), 27, false)
	var ok_b: Button = pill(ok_text, 27, true)
	no_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(no_b)
	row.add_child(ok_b)
	no_b.pressed.connect(close_dialog)
	var submit := func() -> void:
		var txt: String = e.text.strip_edges()
		if txt == "":
			return
		e.release_focus()
		close_dialog()
		on_ok.call(txt)
	ok_b.pressed.connect(submit)
	e.text_submitted.connect(func(_s: String) -> void: submit.call())
	e.call_deferred("grab_focus")


func close_dialog() -> void:
	if dialog != null and is_instance_valid(dialog):
		dialog.queue_free()
	dialog = null


# ------------------------------------------------------------------ How is your heart?
func open_heart() -> void:
	HeartUI.show_history(self)


func _v1_open_heart() -> void:
	var h: Dictionary = profile.get("heart", {})
	var answers = h.get("answers", [])
	if answers is Array and (answers as Array).size() == Words.HEART_Q.size():
		show_heart_summary()
	else:
		heart_quiz()


func heart_quiz() -> void:
	var answers: Array = []
	_heart_question(0, answers)


func _heart_question(i: int, answers: Array) -> void:
	var q: Dictionary = Words.HEART_Q[i]
	var box: VBoxContainer = _dialog_shell(t("How is your heart?"), "%d / %d" % [i + 1, Words.HEART_Q.size()])
	box.add_child(UI.label(t(str(q["q"])), 28, UI.C_TEXT))
	var opts: Array = q["a"]
	for k in range(opts.size()):
		var score: int = 3 - k
		var b: Button = pill(t(str(opts[k])), 25, false)
		b.custom_minimum_size = Vector2(0, 76)
		box.add_child(b)
		b.pressed.connect(func() -> void:
			var a2: Array = answers.duplicate()
			a2.append(score)
			light.set_expr("love" if score <= 1 else "happy", 1.0)
			if a2.size() >= Words.HEART_Q.size():
				_heart_save(a2)
				show_heart_summary()
			else:
				_heart_question(i + 1, a2)
		)
	if i > 0:
		var back_b: Button = pill(t("Back"), 24, false)
		box.add_child(back_b)
		back_b.pressed.connect(func() -> void:
			var a3: Array = answers.duplicate()
			a3.pop_back()
			_heart_question(i - 1, a3)
		)


func _heart_save(answers: Array) -> void:
	var total: int = 0
	for a in answers:
		total += clampi(int(a), 0, 3)
	profile["heart"] = {"answers": answers, "score": total, "date": today()}
	journal_add("heart", 1.0)
	save_profile()


## Builds the summary straight from the saved answers, so it always matches what was chosen.
func heart_summary_lines() -> Dictionary:
	var h: Dictionary = profile.get("heart", {})
	var answers: Array = h.get("answers", [])
	var total: int = 0
	for a in answers:
		total += clampi(int(a), 0, 3)
	var band: Dictionary = Words.HEART_BANDS[Words.HEART_BANDS.size() - 1]
	for b in Words.HEART_BANDS:
		if total >= int(b["min"]):
			band = b
			break
	var areas: Array = []
	var lowest: Array = []
	var low_score: int = 99
	for i in range(mini(answers.size(), Words.HEART_Q.size())):
		var q: Dictionary = Words.HEART_Q[i]
		var sc: int = clampi(int(answers[i]), 0, 3)
		var opt: String = str(q["a"][3 - sc])
		areas.append("%s:  %s" % [t(str(q["area"])), t(opt)])
		if sc < low_score:
			low_score = sc
			lowest = [str(q["area"])]
		elif sc == low_score:
			lowest.append(str(q["area"]))
	var tips: Array = []
	if low_score <= 1:
		for ar in lowest:
			tips.append(t(str(Words.HEART_TIPS[ar])))
	return {"title": t(str(band["title"])), "text": t(str(band["text"])), "areas": areas, "tips": tips, "score": total, "date": str(h.get("date", ""))}


func show_heart_summary() -> void:
	var s: Dictionary = heart_summary_lines()
	var inner: VBoxContainer = _dialog_shell(t("Your heart today"), "", 640.0)
	var ic: Control = UI.icon("heart", 70, Color(1.0, 0.62, 0.72))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inner.add_child(ic)
	inner.add_child(UI.label(str(s["title"]), 36, UI.C_WARM))
	inner.add_child(UI.label(str(s["text"]), 24, UI.C_TEXT))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.08), 24, 1, 22, 16))
	inner.add_child(card)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	card.add_child(list)
	for a in s["areas"]:
		list.add_child(UI.label(str(a), 22, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	for tip in s["tips"]:
		inner.add_child(UI.label("•  " + str(tip), 22, UI.C_ACCENT, HORIZONTAL_ALIGNMENT_LEFT))
	inner.add_child(UI.label("%s  %s" % [t("Checked on"), str(s["date"])], 19, UI.C_FAINT))
	var row: HBoxContainer = _button_row(_outer(inner))
	var again: Button = pill(t("Check again"), 25, false)
	var ok_b: Button = pill(t("Close"), 25, true)
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(again)
	row.add_child(ok_b)
	again.pressed.connect(heart_quiz)
	ok_b.pressed.connect(close_dialog)
	light.set_expr("love", 2.0)
	audio.fx("coo", -8.0)
	haptic_named("heart")


# ------------------------------------------------------------------ games, ratings, feedback
func game_finished() -> void:
	profile["games"] = int(profile.get("games", 0)) + 1
	journal_add("g", 1.0)
	save_profile()
	if int(profile["games"]) >= int(profile.get("rate_next", 3)):
		get_tree().create_timer(1.6).timeout.connect(_ask_rating_if_free)


func _ask_rating_if_free() -> void:
	if dialog != null or not is_inside_tree():
		return
	ask_rating()


func ask_rating() -> void:
	var box: VBoxContainer = _dialog_shell(t("How does The Light feel?"), t("Your rating helps {fire} grow."))
	var face: Control = UI.icon("flame", 90, Color(0.55, 0.8, 1.0))
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(face)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var picked: Array = [-1]
	var btns: Array = []
	var cols: Array = [Color(0.55, 0.58, 0.7), Color(0.55, 0.62, 0.85), Color(0.5, 0.7, 0.95), Color(0.45, 0.8, 1.0), Color(0.55, 0.9, 0.9), Color(1.0, 0.85, 0.55)]
	var send_b: Button = pill(t("Send"), 27, true)
	send_b.disabled = true
	for i in range(6):
		var b: Button = UI.pill(str(i), 30, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 84)
		row.add_child(b)
		btns.append(b)
		b.pressed.connect(func() -> void:
			picked[0] = i
			for k in range(btns.size()):
				UI.style_pill(btns[k], k == i)
			face.set("color", cols[i])
			send_b.disabled = false
			haptic(20 + i * 6, 0.4 + 0.1 * float(i))
			audio.note(i + 2, -8.0)
		)
	var ends := HBoxContainer.new()
	box.add_child(ends)
	var bad: Label = UI.label(t("Bad"), 21, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT)
	bad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ends.add_child(bad)
	var good: Label = UI.label(t("Good"), 21, UI.C_FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
	good.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ends.add_child(good)
	var brow: HBoxContainer = _button_row(box)
	var later: Button = pill(t("Later"), 27, false)
	later.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	send_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(later)
	brow.add_child(send_b)
	later.pressed.connect(func() -> void:
		profile["rate_next"] = int(profile.get("games", 0)) + 3
		save_profile()
		close_dialog()
	)
	send_b.pressed.connect(func() -> void:
		if int(picked[0]) < 0:
			return
		submit_rating(int(picked[0]))
		close_dialog()
		toast_msg(t("Thank you. {fire} is glowing brighter."))
		light.set_expr("love", 2.0)
		light.burst(16)
		haptic_named("happy")
	)


func submit_rating(r: int) -> void:
	var rec: Dictionary = {
		"rating": r, "player": str(profile.get("name", "")), "fire": fire_name(),
		"platform": "Web" if is_web else "App", "version": VERSION,
		"date": Time.get_datetime_string_from_system(false, true), "games": int(profile.get("games", 0)),
	}
	var mine: Array = profile.get("my_ratings", [])
	mine.append(rec)
	profile["my_ratings"] = mine
	profile["rate_next"] = int(profile.get("games", 0)) + 20
	var q: Array = profile.get("rate_queue", [])
	q.append(rec)
	profile["rate_queue"] = q
	save_profile()
	_flush_rating_queue()


func _flush_rating_queue() -> void:
	if db_url == "":
		return
	var q: Array = profile.get("rate_queue", [])
	if q.is_empty():
		return
	var rec: Dictionary = q[0]
	var http := HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		http.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			var q2: Array = profile.get("rate_queue", [])
			if not q2.is_empty():
				q2.remove_at(0)
			profile["rate_queue"] = q2
			save_profile()
			if not q2.is_empty():
				_flush_rating_queue()
	)
	if http.request(db_url + "/ratings.json", PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(rec)) != OK:
		http.queue_free()


func open_feedback() -> void:
	var cb := func(code: String) -> void:
		if code == PASSCODE:
			_show_summary()
		else:
			toast_msg(t("Wrong passcode"))
			haptic_named("wrong")
	prompt(t("Feedback summary"), t("Enter the passcode"), "• • •", t("Open"), cb, 6, true)


func _show_summary() -> void:
	var inner: VBoxContainer = _dialog_shell(t("Feedback summary"), "", 820.0)
	var status: Label = UI.label(t("Loading..."), 23, UI.C_MUTED)
	inner.add_child(status)
	var ok_b: Button = pill(t("Close"), 27, true)
	_outer(inner).add_child(ok_b)
	ok_b.pressed.connect(close_dialog)
	if db_url == "":
		_fill_summary(inner, status, profile.get("my_ratings", []), t("Online ratings are not set up. Showing this device only."))
		return
	var http := HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if not is_instance_valid(inner):
			return
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			var data = JSON.parse_string(body.get_string_from_utf8())
			var arr: Array = []
			if data is Dictionary:
				for k in (data as Dictionary).keys():
					var v = (data as Dictionary)[k]
					if v is Dictionary:
						arr.append(v)
			_fill_summary(inner, status, arr, "")
		else:
			_fill_summary(inner, status, profile.get("my_ratings", []), t("Could not reach the server. Showing this device only."))
	)
	if http.request(db_url + "/ratings.json") != OK:
		http.queue_free()
		_fill_summary(inner, status, profile.get("my_ratings", []), t("Could not reach the server. Showing this device only."))


func _avg(arr: Array, plat: String) -> String:
	var s: float = 0.0
	var n: int = 0
	for r in arr:
		var d: Dictionary = r
		if plat == "" or str(d.get("platform", "")) == plat:
			s += float(d.get("rating", 0))
			n += 1
	if n == 0:
		return "–  (0)"
	return "%.1f  (%d)" % [s / float(n), n]


func _fill_summary(inner: VBoxContainer, status: Label, arr: Array, note: String) -> void:
	status.text = note if note != "" else t("All players")
	inner.add_child(UI.label("%s   %s" % [t("All"), _avg(arr, "")], 29, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	inner.add_child(UI.label("%s   %s" % [t("Web"), _avg(arr, "Web")], 25, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	inner.add_child(UI.label("%s   %s" % [t("App"), _avg(arr, "App")], 25, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var counts: Array = [0, 0, 0, 0, 0, 0]
	for r in arr:
		var d: Dictionary = r
		var v: int = clampi(int(d.get("rating", 0)), 0, 5)
		counts[v] = int(counts[v]) + 1
	var mx: int = 1
	for c in counts:
		mx = maxi(mx, int(c))
	for i in range(5, -1, -1):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		inner.add_child(row)
		var lab: Label = UI.label(str(i), 23, UI.C_TEXT)
		lab.custom_minimum_size = Vector2(30, 0)
		row.add_child(lab)
		var bar := ColorRect.new()
		bar.color = Color(0.55, 0.85, 1.0, 0.55)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.custom_minimum_size = Vector2(maxf(4.0, 360.0 * float(counts[i]) / float(mx)), 22)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		row.add_child(UI.label(str(counts[i]), 21, UI.C_MUTED))
	inner.add_child(UI.label(t("Latest"), 23, UI.C_ACCENT, HORIZONTAL_ALIGNMENT_LEFT))
	arr.sort_custom(func(a, b) -> bool: return str(a.get("date", "")) > str(b.get("date", "")))
	var n: int = 0
	for r in arr:
		var d: Dictionary = r
		inner.add_child(UI.label("%d / 5   ·   %s (%s)   ·   %s   ·   %s" % [int(d.get("rating", 0)), str(d.get("player", "?")), str(d.get("fire", "")), str(d.get("platform", "")), str(d.get("date", "")).substr(0, 10)], 20, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		n += 1
		if n >= 25:
			break


# ------------------------------------------------------------------ calm card (save / share)
func save_card(text: String) -> void:
	close_dialog()
	var v: Vector2 = vs()
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(0.05, 0.08, 0.16, 1.0), Color(0.55, 0.85, 1.0, 0.35), 44, 2, 40, 40))
	overlay.add_child(card)
	var cw: float = minf(600.0, v.x - 80.0)
	card.position = Vector2((v.x - cw) * 0.5, v.y * 0.14)
	card.size = Vector2(cw, 820)
	card.custom_minimum_size = Vector2(cw, 820)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	card.add_child(col)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 330)
	col.add_child(spacer)
	col.add_child(UI.label(text, 30, UI.C_TEXT))
	col.add_child(UI.label("— " + fire_name(), 24, UI.C_ACCENT))
	col.add_child(UI.label("The Light", 22, UI.C_FAINT))
	var old_pos: Vector2 = light.position
	var old_size: float = light.size_mul
	var old_z: int = light.z_index
	light.z_index = 10
	light.go_to(Vector2(v.x * 0.5, v.y * 0.14 + 190.0), true)
	light.size_mul = 1.3
	light.cur_size = 1.3
	light.set_expr("happy", 3.0)
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var sx: float = float(img.get_width()) / v.x
	var sy: float = float(img.get_height()) / v.y
	var rect := Rect2i(int(card.position.x * sx), int(card.position.y * sy), int(card.size.x * sx), int(card.size.y * sy))
	rect = rect.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	var crop: Image = img.get_region(rect)
	card.queue_free()
	light.z_index = old_z
	light.go_to(old_pos, true)
	light.size_mul = old_size
	var fname: String = "TheLight_%d.png" % int(Time.get_unix_time_from_system())
	if is_web and _jsb != null:
		_jsb.call("download_buffer", crop.save_png_to_buffer(), fname, "image/png")
		toast_msg(t("Calm card saved"))
		return
	var dir: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var ok: bool = false
	if dir != "":
		ok = crop.save_png(dir.path_join(fname)) == OK
	DisplayServer.clipboard_set(text + " — " + fire_name() + ", The Light")
	if ok:
		toast_msg(t("Calm card saved to Pictures. The message is also copied."))
	else:
		crop.save_png("user://" + fname)
		toast_msg(t("The message is copied - paste it to share."))


# ------------------------------------------------------------------ shake: a steady line for shaky moments
func _shake_tick(delta: float) -> void:
	# V2.3: intentional shakes only. Needs 4 strong jolts within 1 s; cooldown afterwards; My Light only.
	_shake_cool = maxf(0.0, _shake_cool - delta)
	if (page_name != "mylight" and page_name != "interact") or dialog != null:
		_shake_hits.clear()
		return
	var a: Vector3 = Input.get_accelerometer()
	if a == Vector3.ZERO:
		return
	var tn: float = now_s()
	var dev: float = absf(a.length() - 9.81)
	var jerk: float = (a - _acc_prev).length()
	var first: bool = _acc_prev == Vector3.ZERO
	_acc_prev = a
	if first or _shake_cool > 0.0:
		_shake_hits.clear()
		return
	if dev > 9.0 or jerk > 18.0:
		if _shake_hits.is_empty() or tn - float(_shake_hits[_shake_hits.size() - 1]) > 0.09:
			_shake_hits.append(tn)
	while _shake_hits.size() > 0 and tn - float(_shake_hits[0]) > 1.0:
		_shake_hits.remove_at(0)
	if _shake_hits.size() >= 4:
		_shake_hits.clear()
		_shake_cool = 2.0
		shake_moment()


func _next_shake_line() -> String:
	var arr: Array = Words.SHAKE.get(lang(), Words.SHAKE["en"])
	if _shake_bag.is_empty():
		for i in range(arr.size()):
			_shake_bag.append(i)
		_shake_bag.shuffle()
	var i: int = clampi(int(_shake_bag.pop_back()), 0, arr.size() - 1)
	return str(arr[i]).replace("{fire}", fire_name()).replace("{name}", player_name())


func shake_moment() -> void:
	# V2.3: no popup. My Light reuses its own instruction line; Play only wobbles the Light.
	if page == null or not is_instance_valid(page):
		return
	var accepted: bool = false
	if page.has_method("on_shake"):
		accepted = bool(page.call("on_shake"))
	elif page_name == "interact":
		accepted = true
	if not accepted:
		return
	_shake_cool = 6.0
	light.shake(1.1)
	light.set_expr("dizzy", 1.4)
	haptic_named("shake")
	audio.fx("whoosh", -8.0, 0.9)
	get_tree().create_timer(1.4).timeout.connect(_shake_settle)


func _shake_settle() -> void:
	if light == null:
		return
	light.set_expr("encouraged", 2.4)
	light.pulse(0.4)
	audio.fx("coo", -8.0)
	haptic(50, 0.45)


# ------------------------------------------------------------------ V2.3: daily heart routing + reset
## Home on normal days; the dedicated Your Heart page on the first opening of a new day.
func entry_page() -> String:
	HeartUI.migrate(self)
	if HeartUI.answered_today(self) or str(get_meta("heart_asked_day", "")) == today():
		return "home"
	return "heart"


## Settings -> Reset Game (after confirmation). Clears ONLY local profile data; never touches
## bundled assets, user MP3 files, project files or cloud ratings.
func reset_game() -> void:
	close_dialog()
	if audio != null:
		audio.sleep_stop(0.0)
		audio.muted_all = 0.0
	var fresh: Dictionary = _defaults.duplicate(true) if not _defaults.is_empty() else {}
	if fresh.is_empty():
		for k in profile.keys():
			var v = profile[k]
			if v is Dictionary:
				fresh[k] = {}
			elif v is Array:
				fresh[k] = []
			elif v is bool:
				fresh[k] = true
			elif v is int or v is float:
				fresh[k] = 0
			else:
				fresh[k] = ""
	profile = fresh
	profile["visits"] = 1
	for mk in ["heart_asked_day", "shake_last"]:
		if has_meta(mk):
			remove_meta(mk)
	_shake_bag.clear()
	_shake_hits.clear()
	save_profile()
	apply_settings()
	light.asleep_amt = 0.0
	light.warmth = 0.0
	light.target_brightness = 1.0
	sky_hope_target = 0.0
	sky_calm_target = 0.0
	sky_intensity = 1.0
	go("setup")
	toast_msg(t("The Light has been reset."), 2.4)


# ------------------------------------------------------------------ web bridge
func _setup_web() -> void:
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	_jsb = Engine.get_singleton("JavaScriptBridge")
	_js("try{history.pushState({tl:1},'',location.href);}catch(e){}")
	_js_back_cb = _jsb.call("create_callback", _on_js_back)
	var win = _jsb.call("get_interface", "window")
	if win != null:
		win.call("addEventListener", "popstate", _js_back_cb)


func _on_js_back(_args: Array) -> void:
	_js("try{history.pushState({tl:1},'',location.href);}catch(e){}")
	handle_back()


func _js(code: String) -> void:
	if _jsb != null:
		_jsb.call("eval", code, true)


func _fit_web() -> void:
	var w: Window = get_window()
	var ws: Vector2 = Vector2(w.size)
	if ws.y > 0.0 and ws.x / ws.y > 0.75:
		w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	else:
		w.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND


func _set_fullscreen_allowed(on: bool) -> void:
	if is_web:
		_js("window.tlAllowFS=%s;" % ("true" if on else "false"))


# ------------------------------------------------------------------ per-frame
func _process(delta: float) -> void:
	if autotest and now_s() - _step_t > 45.0:
		print("AUTOTEST STUCK at step: ", _step)
		get_tree().quit(4)
	_shake_tick(delta)
	var v: Vector2 = vs()
	light.bounds = Rect2(Vector2(60, 110), v - Vector2(120, 220))
	sky_progress = lerpf(sky_progress, sky_progress_target, 1.0 - exp(-0.6 * delta))
	sky_calm = lerpf(sky_calm, sky_calm_target, 1.0 - exp(-0.8 * delta))
	sky_hope = lerpf(sky_hope, sky_hope_target, 1.0 - exp(-0.25 * delta))
	sky.set_param("progress", sky_progress)
	sky.set_param("calm", sky_calm)
	sky.set_param("hope", sky_hope)
	sky.set_param("intensity", sky_intensity)
	sky.set_param("aspect", v.x / maxf(1.0, v.y))
	sky.set_param("light_uv", Vector2(light.position.x / maxf(1.0, v.x), light.position.y / maxf(1.0, v.y)))


# ------------------------------------------------------------------ autotest (only with --test)
func step(n: String) -> void:
	_step = n
	_step_t = now_s()
	print("AUTOTEST step ", n)


func _run_autotest() -> void:
	print("AUTOTEST start")
	step("boot")
	await wait(0.3)
	for n in ["setup", "home", "keep", "mylight", "interact", "breathe", "talk", "quiet", "sleep", "heart", "settings"]:
		step(n)
		go(n)
		await wait(0.6)
		close_dialog()
		if page.has_method("autotest"):
			await page.autotest()
		close_dialog()
	step("styles")
	for s in [1, 2, 0]:
		profile["style"] = s
		apply_settings()
		await wait(0.3)
	step("heart")
	heart_quiz()
	_heart_save([3, 1, 0, 2, 1])
	var hs: Dictionary = heart_summary_lines()
	if int(hs["score"]) != 7 or str(hs["title"]) != t("Tender"):
		push_error("AUTOTEST heart summary mismatch")
	show_heart_summary()
	await wait(0.3)
	close_dialog()
	step("rating")
	ask_rating()
	await wait(0.3)
	close_dialog()
	step("shake")
	go("mylight")
	await wait(0.3)
	shake_moment()
	await wait(2.2)
	step("back")
	go("talk")
	await wait(0.3)
	_last_back = -10.0
	handle_back()
	await wait(0.4)
	if page_name != "mylight":
		push_error("AUTOTEST back from talk failed")
	_last_back = -10.0
	handle_back()
	await wait(0.4)
	_last_back = -10.0
	handle_back()
	await wait(0.3)
	if dialog == null:
		push_error("AUTOTEST close confirm missing")
	close_dialog()
	print("AUTOTEST PASS")
	get_tree().quit(0)
