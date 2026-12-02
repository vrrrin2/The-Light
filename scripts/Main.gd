extends Control
## The Light - app shell: profile, navigation, back behaviour, web bridge, haptics and autotest.

const UI = preload("res://scripts/UI.gd")
const LightScript = preload("res://scripts/Light.gd")
const SkyScript = preload("res://scripts/Sky.gd")
const AudioScript = preload("res://scripts/Audio.gd")
const RippleScript = preload("res://scripts/Ripple.gd")
const AIScript = preload("res://scripts/AI.gd")

const VERSION := "1.1.0"
const SAVE_PATH := "user://the_light_save.json"

const PAGES := {
	"setup": preload("res://scripts/pages/SetupPage.gd"),
	"home": preload("res://scripts/pages/HomePage.gd"),
	"keep": preload("res://scripts/pages/KeepPage.gd"),
	"mylight": preload("res://scripts/pages/MyLightPage.gd"),
	"interact": preload("res://scripts/pages/InteractPage.gd"),
	"breathe": preload("res://scripts/pages/BreathePage.gd"),
	"talk": preload("res://scripts/pages/TalkPage.gd"),
	"quiet": preload("res://scripts/pages/QuietPage.gd"),
	"settings": preload("res://scripts/pages/SettingsPage.gd"),
}

const THEMES := [
	{"name": "Midnight", "top": Color(0.016, 0.03, 0.07), "bottom": Color(0.04, 0.07, 0.15), "glow": Color(0.35, 0.62, 1.0), "accent": Color(0.55, 0.42, 0.95), "core": Color(0.80, 0.93, 1.0), "aura": Color(0.38, 0.67, 1.0)},
	{"name": "Lavender", "top": Color(0.035, 0.025, 0.07), "bottom": Color(0.10, 0.07, 0.17), "glow": Color(0.66, 0.52, 1.0), "accent": Color(1.0, 0.6, 0.8), "core": Color(0.92, 0.88, 1.0), "aura": Color(0.62, 0.55, 1.0)},
	{"name": "Teal", "top": Color(0.01, 0.045, 0.055), "bottom": Color(0.03, 0.11, 0.12), "glow": Color(0.30, 0.90, 0.85), "accent": Color(0.40, 0.60, 1.0), "core": Color(0.82, 1.0, 0.96), "aura": Color(0.32, 0.82, 0.80)},
]

var profile: Dictionary = {
	"name": "", "age": 0, "best": 0, "affection": 0.0, "playful": 0.0,
	"sound": true, "music": true, "haptics": true, "theme": 0, "lang": "auto",
	"breath_min": 0.0, "quiet_min": 0.0, "games": 0, "guide_seen": false, "keep_seen": false,
}

var sky = null
var fx_back: Node2D
var light = null
var fx_top: Node2D
var holder: Control
var overlay: Control
var toast: Label
var audio = null
var ai = null
var page = null
var page_name: String = ""
var dialog: Control = null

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

var _back_count: int = 0
var _back_first: float = -10.0
var _last_back: float = -10.0
var _jsb: Object = null
var _js_back_cb = null
var _toast_tween: Tween = null
var _step: String = "boot"
var _step_t: float = 0.0
var _hb_t: float = 0.0
var _frames: int = 0


func _ready() -> void:
	is_web = OS.has_feature("web")
	is_android = OS.has_feature("android")
	autotest = OS.get_cmdline_user_args().has("--autotest") or OS.get_cmdline_args().has("--autotest")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	randomize()
	load_profile()
	_apply_font()

	sky = SkyScript.new()
	add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_back = Node2D.new()
	add_child(fx_back)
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
	toast = UI.label("", 26, UI.C_MUTED)
	overlay.add_child(toast)
	UI.place(toast, 0.08, 0.86, 0.92, 0.86, 0.0, -40.0, 0.0, 40.0)
	toast.modulate.a = 0.0

	audio = AudioScript.new()
	add_child(audio)
	ai = AIScript.new()
	add_child(ai)
	apply_settings()

	var v: Vector2 = vs()
	light.go_to(Vector2(v.x * 0.5, v.y * 0.45), true)
	light.size_mul = 0.05
	light.cur_size = 0.02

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


func aff_norm() -> float:
	return clampf(float(profile.get("affection", 0.0)) / 60.0, 0.0, 1.0)


func player_name() -> String:
	var n: String = str(profile.get("name", ""))
	return n if n != "" else "friend"


func themes() -> Array:
	return THEMES


func version() -> String:
	return VERSION


func theme_data() -> Dictionary:
	var i: int = clampi(int(profile.get("theme", 0)), 0, THEMES.size() - 1)
	return THEMES[i]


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
	light.warmth = aff_norm()


func pill(text: String, font_size: int = 30, primary: bool = false) -> Button:
	var b: Button = UI.pill(text, font_size, primary)
	b.pressed.connect(tap_feedback)
	return b


func icon_button(icon_name: String, btn_size: float = 88.0) -> Button:
	var b: Button = UI.icon_button(icon_name, btn_size)
	b.pressed.connect(tap_feedback)
	return b


func back_button(parent: Control) -> Button:
	var b: Button = icon_button("back", 84.0)
	parent.add_child(b)
	UI.place(b, 0.0, 0.0, 0.0, 0.0, 28.0, 44.0, 112.0, 128.0)
	b.pressed.connect(handle_back)
	return b


func tap_feedback() -> void:
	audio.fx("drop", -20.0, randf_range(1.1, 1.25))
	haptic(12, 0.35)


# ------------------------------------------------------------------ haptics
func haptic(ms: int, amp: float = 0.4) -> void:
	if not bool(profile.get("haptics", true)):
		return
	if is_android or is_web:
		Input.vibrate_handheld(ms, clampf(amp, 0.05, 1.0))


## pattern: [[delay_s, ms, amp], ...] - delays are from the start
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
			haptic(10, 0.3)
		"feed":
			haptic_seq([[0.0, 14, 0.4], [0.07, 10, 0.25]])
		"gold":
			haptic_seq([[0.0, 18, 0.5], [0.09, 18, 0.6], [0.18, 30, 0.75]])
		"grow":
			haptic_seq([[0.0, 20, 0.4], [0.12, 25, 0.55], [0.26, 35, 0.7], [0.45, 60, 0.5]])
		"miss":
			haptic_seq([[0.0, 40, 0.25], [0.12, 25, 0.15]])
		"wrong":
			haptic(25, 0.2)
		"heart":
			haptic_seq([[0.0, 22, 0.55], [0.2, 16, 0.35]])
		"giggle":
			haptic_seq([[0.0, 8, 0.3], [0.06, 8, 0.3], [0.12, 8, 0.3]])
		"happy":
			haptic_seq([[0.0, 12, 0.4], [0.1, 18, 0.5]])
		"fly":
			haptic_seq([[0.0, 30, 0.5], [0.08, 15, 0.25]])
		"catch":
			haptic_seq([[0.0, 35, 0.7], [0.1, 12, 0.3]])


func ripple(pos: Vector2, c: Color = Color(0.7, 0.9, 1.0), max_r: float = 90.0, dur: float = 1.1, width: float = 2.0) -> void:
	var rp = RippleScript.new()
	fx_top.add_child(rp)
	rp.position = pos
	rp.start(c, max_r, dur, width)


func toast_msg(text: String, dur: float = 2.4) -> void:
	toast.text = text
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast, "modulate:a", 1.0, 0.35)
	_toast_tween.tween_interval(dur)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.6)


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


# ------------------------------------------------------------------ save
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


func save_profile() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(profile))
	f.close()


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
		old.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween()
		tw.tween_property(old, "modulate:a", 0.0, 0.22)
		tw.tween_callback(old.queue_free)
	page_name = n
	_back_count = 0
	light.reset_motion()
	apply_settings()
	audio.pad_db = -17.0
	audio.pad2_db = -80.0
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
		var tap: Label = UI.label("Tap to begin", 30, UI.C_MUTED)
		overlay.add_child(tap)
		UI.place(tap, 0.0, 0.62, 1.0, 0.62, 0.0, -30.0, 0.0, 30.0)
		var catcher := Button.new()
		catcher.flat = true
		catcher.focus_mode = Control.FOCUS_NONE
		catcher.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		catcher.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		catcher.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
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
	audio.fx("bowl", -12.0, 1.0)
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
	if str(profile.get("name", "")) == "":
		go("setup")
	else:
		go("home")


# ------------------------------------------------------------------ back handling
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if page != null and is_instance_valid(page) and page.has_method("on_app_pause"):
			page.call("on_app_pause")
		save_profile()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and (k.keycode == KEY_ESCAPE or k.keycode == KEY_BACK):
			if is_web and k.keycode == KEY_ESCAPE:
				return
			handle_back()
			get_viewport().set_input_as_handled()


func handle_back() -> void:
	var t: float = now_s()
	if t - _last_back < 0.18:
		return
	_last_back = t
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
			_home_back()
		"interact", "breathe", "talk":
			go("mylight")
		_:
			go("home")


func _home_back() -> void:
	if is_web:
		var t: float = now_s()
		if t - _back_first > 2.5:
			_back_count = 0
		if _back_count == 0:
			_back_first = t
		_back_count += 1
		if _back_count < 3:
			var left: int = 3 - _back_count
			toast_msg("Press back %d more time%s to leave" % [left, "" if left == 1 else "s"], 1.6)
			return
		_back_count = 0
	confirm("Leave The Light?", "Nur will be waiting for you.", "Leave", "Stay", _leave)


func _leave() -> void:
	save_profile()
	if is_web:
		_js("try{window.close();}catch(e){}")
		info("Goodnight, %s." % player_name(), "You can close this tab now.", "Stay a little longer")
	else:
		get_tree().quit()


# ------------------------------------------------------------------ dialogs
func confirm(title: String, body: String, yes_text: String, no_text: String, on_yes: Callable) -> void:
	var box: VBoxContainer = _dialog_shell(title, body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	var no_b: Button = pill(no_text, 30, false)
	var yes_b: Button = pill(yes_text, 30, true)
	row.add_child(no_b)
	row.add_child(yes_b)
	no_b.pressed.connect(close_dialog)
	yes_b.pressed.connect(func() -> void:
		close_dialog()
		on_yes.call()
	)


func info(title: String, body: String, ok_text: String) -> void:
	var box: VBoxContainer = _dialog_shell(title, body)
	var ok_b: Button = pill(ok_text, 30, true)
	ok_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ok_b)
	ok_b.pressed.connect(close_dialog)


## A scrollable panel with rows of [title, description]. Used for the gesture guide and game guide.
func guide(title: String, rows: Array, ok_text: String = "Got it") -> void:
	var box: VBoxContainer = _dialog_shell(title, "")
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, minf(760.0, vs().y * 0.6))
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	sc.add_child(list)
	for r in rows:
		var ra: Array = r
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		list.add_child(row)
		var a: Label = UI.label(str(ra[0]), 26, UI.C_ACCENT, HORIZONTAL_ALIGNMENT_LEFT)
		a.custom_minimum_size = Vector2(190, 0)
		a.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(a)
		var b: Label = UI.label(str(ra[1]), 25, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	var ok_b: Button = pill(ok_text, 30, true)
	ok_b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ok_b)
	ok_b.pressed.connect(close_dialog)


func _dialog_shell(title: String, body: String) -> VBoxContainer:
	close_dialog()
	var d := Control.new()
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(d)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	d.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.09, 0.16, 0.97), Color(1, 1, 1, 0.12), 40, 1, 40, 36))
	d.add_child(panel)
	UI.place(panel, 0.06, 0.5, 0.94, 0.5)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	panel.add_child(box)
	box.add_child(UI.label(title, 38, UI.C_TEXT))
	if body != "":
		box.add_child(UI.label(body, 26, UI.C_MUTED))
	d.modulate.a = 0.0
	create_tween().tween_property(d, "modulate:a", 1.0, 0.25)
	dialog = d
	return box


func close_dialog() -> void:
	if dialog != null and is_instance_valid(dialog):
		dialog.queue_free()
	dialog = null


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
	if autotest:
		_frames += 1
		_hb_t += delta
		if _hb_t >= 2.0:
			_hb_t = 0.0
			print("AUTOTEST heartbeat frame=%d step=%s" % [_frames, _step])
		if now_s() - _step_t > 45.0:
			print("AUTOTEST STUCK at step: ", _step)
			push_error("AUTOTEST stuck at " + _step)
			get_tree().quit(4)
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
	profile["name"] = ""
	step("setup")
	go("setup")
	await wait(0.5)
	await page.autotest()
	var order: Array = ["home", "keep", "mylight", "interact", "breathe", "talk", "quiet", "settings"]
	for n in order:
		step(n)
		go(n)
		await wait(0.5)
		close_dialog()
		if page.has_method("autotest"):
			await page.autotest()
		close_dialog()
		await wait(0.2)
	step("back-button")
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
	if page_name != "home":
		push_error("AUTOTEST back from mylight failed")
	_last_back = -10.0
	handle_back()
	await wait(0.3)
	if dialog == null:
		push_error("AUTOTEST exit confirm missing")
	close_dialog()
	step("save-load")
	profile["best"] = 7
	save_profile()
	profile["best"] = 0
	load_profile()
	if int(profile.get("best", 0)) != 7:
		push_error("AUTOTEST save failed")
	profile["best"] = 0
	profile["name"] = ""
	profile["guide_seen"] = false
	profile["keep_seen"] = false
	save_profile()
	print("AUTOTEST PASS")
	get_tree().quit(0)
