extends Control
## Sleep (V2.0): Natural Sound -> Bed Time Story -> Quran.
## Tap a card to listen. "Start Sleep" hides every menu so only the Light remains, softly dimmed,
## while the chosen audio continues. Timer: default 10 min, 2-20 min; at the end the audio fades
## and the Light settles to sleep. Story/Quran MP3s are supplied by the player (see README).

const UI = preload("res://scripts/UI.gd")
const SleepCard = preload("res://scripts/SleepCard.gd")

const CATS := ["Natural Sound", "Bed Time Story", "Quran"]
const NATURE_DIR := "res://assets/audio/sleep/nature/"
const STORY_DIR := "res://assets/audio/sleep/stories/"
const QURAN_DIR := "res://assets/audio/sleep/quran/"
const EXTS := ["mp3", "ogg", "wav"]
const ACCENTS := [Color(0.55, 0.85, 1.0), Color(1.0, 0.86, 0.62), Color(0.62, 1.0, 0.88)]

const NATURAL := [
	{"id": "soft_rain_thunder", "title": "Soft Rain with Thunder", "icon": "wave", "gen": "res://audio/sleep/soft_rain_thunder.wav"},
	{"id": "meditation", "title": "Meditation", "icon": "breath", "gen": "res://audio/sleep/meditation.wav"},
	{"id": "ocean_waves", "title": "Ocean Waves", "icon": "wave", "gen": "res://audio/sleep/ocean.wav"},
	{"id": "rainforest", "title": "Rainforest Ambience", "icon": "bird", "gen": "res://audio/sleep/rainforest.wav"},
	{"id": "distant_thunder", "title": "Distant Thunder", "icon": "wave", "gen": "res://audio/sleep/distant_thunder.wav"},
	{"id": "night_crickets", "title": "Night Crickets", "icon": "moon", "gen": "res://audio/sleep/night_crickets.wav"},
]
const STORIES := [
	{"id": "story_ant_and_grasshopper", "title": "The Ant and the Grasshopper", "sub": "Bed Time Bangla Story", "by": ""},
	{"id": "story_rager_oshudh", "title": "Rager Oshudh", "sub": "Bed Time Bangla Story", "by": "Sukumar Ray"},
	{"id": "story_rizik", "title": "Rizik", "sub": "Bed Time Islamic Story", "by": ""},
	{"id": "podcast_law_of_success", "title": "Law of Success", "sub": "Podcast", "by": ""},
]
const QURAN := [
	{"id": "quran_al_mulk", "title": "Al-Mulk", "sub": "Surah 67", "legacy": "al_mulk"},
	{"id": "quran_three_quls", "title": "The Three Quls", "sub": "Al-Ikhlas · Al-Falaq · An-Nas", "legacy": "three_quls"},
	{"id": "quran_ayatul_kursi", "title": "Ayatul Kursi", "sub": "Al-Baqarah 2:255", "legacy": "ayatul_kursi"},
	{"id": "quran_ar_rahman", "title": "Surah Ar-Rahman", "sub": "Surah 55", "legacy": "ar_rahman"},
]

var main
var mode: String = "setup"
var cat: int = 0
var setup_root: Control
var dim: ColorRect
var tab_btns: Array = []
var scroll: ScrollContainer
var list: VBoxContainer
var cards: Dictionary = {}
var now_label: Label
var play_btn: Button
var play_icon: Control
var vol_slider: HSlider
var timer_label: Label
var timer_slider: HSlider
var start_btn: Button
var wake_hint: Control
var wake_btn: Button
var cur_id: String = ""
var cur_title: String = ""
var cur_stream: AudioStream = null
var cur_loop: bool = true
var left_s: float = 0.0
var total_s: float = 600.0
var was_playing: bool = false
var _switch_token: int = 0
var _wake_t: float = 0.0
var _rest_pos: Vector2 = Vector2.ZERO


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	dim = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_root = Control.new()
	setup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(setup_root)
	setup_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_rest_pos = Vector2(v.x * 0.5, 214.0)
	main.light.go_to(_rest_pos)
	main.light.size_mul = 0.55
	main.light.wander = true
	main.light.wander_radius = 12.0
	main.light.wander_speed = 0.5
	main.light.breathe_speed = 0.7
	main.light.set_base("calm")
	main.audio.pad_db = -60.0
	main.sky_calm_target = 1.0

	main.back_button(setup_root)
	main.title_label(setup_root, main.t("Sleep"))

	var tabs := HBoxContainer.new()
	setup_root.add_child(tabs)
	UI.place(tabs, 0.0, 0.0, 1.0, 0.0, 22.0, 300.0, -22.0, 376.0)
	tabs.add_theme_constant_override("separation", 10)
	for i in range(CATS.size()):
		var b: Button = main.pill(main.t(str(CATS[i])), 21, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 76)
		tabs.add_child(b)
		tab_btns.append(b)
		b.pressed.connect(_show_cat.bind(i))

	scroll = UI.scroll_area()
	setup_root.add_child(scroll)
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 26.0, 392.0, -26.0, -392.0)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)

	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.09, 0.17, 0.86), Color(1, 1, 1, 0.08), 32, 1, 24, 18))
	setup_root.add_child(pc)
	UI.place(pc, 0.0, 1.0, 1.0, 1.0, 22.0, -378.0, -22.0, -22.0)
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 12)
	pc.add_child(panel)

	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 16)
	panel.add_child(r1)
	play_btn = main.icon_button("play", 72.0)
	r1.add_child(play_btn)
	play_icon = play_btn.get_child(0)
	play_btn.pressed.connect(_toggle_play)
	now_label = UI.label(main.t("Tap a sound to listen."), 22, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	now_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(now_label)

	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 14)
	panel.add_child(r2)
	var vl: Label = UI.label(main.t("Volume"), 21, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	vl.custom_minimum_size = Vector2(170, 0)
	r2.add_child(vl)
	vol_slider = UI.slider(0.0, 1.0, 0.05, clampf(float(main.profile.get("sleep_vol", 0.8)), 0.0, 1.0))
	vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r2.add_child(vol_slider)
	vol_slider.value_changed.connect(_on_volume)

	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 14)
	panel.add_child(r3)
	timer_label = UI.label("", 21, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	timer_label.custom_minimum_size = Vector2(170, 0)
	r3.add_child(timer_label)
	timer_slider = UI.slider(2.0, 20.0, 1.0, float(clampi(int(main.profile.get("sleep_min", 10)), 2, 20)))
	timer_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r3.add_child(timer_slider)
	timer_slider.value_changed.connect(_on_timer_value)

	start_btn = main.pill(main.t("Start Sleep"), 27, true)
	start_btn.custom_minimum_size = Vector2(0, 80)
	panel.add_child(start_btn)
	start_btn.pressed.connect(_start_sleep)

	# Active-sleep controls: a faint moon hint, and a small Wake button that only appears after a tap.
	wake_hint = UI.icon("moon", 40, Color(0.75, 0.85, 1.0))
	add_child(wake_hint)
	UI.place(wake_hint, 0.5, 1.0, 0.5, 1.0, -20.0, -110.0, 20.0, -70.0)
	wake_hint.modulate.a = 0.0
	wake_hint.visible = false
	wake_btn = main.pill(main.t("Wake"), 24, false)
	add_child(wake_btn)
	UI.place(wake_btn, 0.5, 1.0, 0.5, 1.0, -110.0, -130.0, 110.0, -56.0)
	wake_btn.visible = false
	wake_btn.pressed.connect(_wake)

	_on_timer_value(timer_slider.value)
	_update_controls()
	_show_cat(clampi(int(main.profile.get("sleep_cat", 0)), 0, 2))


# ------------------------------------------------------------------ audio files
func _find(base: String) -> AudioStream:
	for e in EXTS:
		var p: String = "%s.%s" % [base, e]
		if ResourceLoader.exists(p):
			var st = load(p)
			if st is AudioStream:
				return st
	return null


func _has(base: String) -> bool:
	for e in EXTS:
		if ResourceLoader.exists("%s.%s" % [base, e]):
			return true
	return false


func _available(c: int, d: Dictionary) -> bool:
	var id: String = str(d["id"])
	match c:
		0:
			return _has(NATURE_DIR + id) or ResourceLoader.exists(str(d["gen"]))
		1:
			return _has(STORY_DIR + id)
		_:
			return _has(QURAN_DIR + id) or _has("res://audio/quran/" + str(d["legacy"]))


func _stream(c: int, d: Dictionary) -> AudioStream:
	var id: String = str(d["id"])
	match c:
		0:
			var st: AudioStream = _find(NATURE_DIR + id)
			if st == null and ResourceLoader.exists(str(d["gen"])):
				var g = load(str(d["gen"]))
				if g is AudioStream:
					st = g
			return st
		1:
			return _find(STORY_DIR + id)
		_:
			var q: AudioStream = _find(QURAN_DIR + id)
			if q == null:
				q = _find("res://audio/quran/" + str(d["legacy"]))
			return q


func _expected_file(c: int) -> String:
	return "assets/audio/sleep/%s/" % ["nature", "stories", "quran"][clampi(c, 0, 2)]


func _items(c: int) -> Array:
	return [NATURAL, STORIES, QURAN][clampi(c, 0, 2)]


func _title(_c: int, d: Dictionary) -> String:
	return main.t(str(d["title"]))


func _sub(c: int, d: Dictionary, avail: bool) -> String:
	if not avail:
		return main.t("Not installed yet")
	match c:
		0:
			return main.t("Seamless loop")
		1:
			var s: String = main.t(str(d["sub"]))
			if str(d["by"]) != "":
				s += "  ·  " + main.t(str(d["by"]))
			return s
		_:
			return str(d["sub"])


# ------------------------------------------------------------------ list
func _show_cat(i: int) -> void:
	cat = clampi(i, 0, CATS.size() - 1)
	main.profile["sleep_cat"] = cat
	main.save_profile()
	for k in range(tab_btns.size()):
		UI.style_pill(tab_btns[k], k == cat)
	for c in list.get_children():
		c.queue_free()
	cards.clear()
	scroll.scroll_vertical = 0
	var acc: Color = ACCENTS[cat]
	var icons: Array = ["wave", "book", "star"]
	for it in _items(cat):
		var d: Dictionary = it
		var avail: bool = _available(cat, d)
		var card: PanelContainer = SleepCard.new()
		var ic: String = str(d.get("icon", icons[cat]))
		card.call("build", _title(cat, d), _sub(cat, d, avail), ic, acc, avail)
		card.call("set_selected", str(d["id"]) == cur_id)
		list.add_child(card)
		cards[str(d["id"])] = card
		var ci: int = cat
		card.connect("pressed", func() -> void: _select(ci, d))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 8)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_child(pad)


func _restyle_cards() -> void:
	for k in cards.keys():
		var c = cards[k]
		if is_instance_valid(c):
			c.call("set_selected", str(k) == cur_id)


# ------------------------------------------------------------------ playback
func _select(c: int, d: Dictionary) -> void:
	if mode != "setup":
		return
	var id: String = str(d["id"])
	main.tap_feedback()
	if id == cur_id and cur_stream != null:
		_toggle_play()
		return
	if not _available(c, d):
		main.toast_msg("%s  ·  %s%s.mp3" % [main.t("Not installed yet"), _expected_file(c), id], 3.6)
		main.haptic_named("wrong")
		return
	var st: AudioStream = _stream(c, d)
	if st == null:
		main.toast_msg(main.t("Not installed yet"))
		return
	cur_id = id
	cur_title = _title(c, d)
	cur_stream = st
	cur_loop = c == 0
	main.profile["sleep_track"] = id
	main.save_profile()
	now_label.text = cur_title
	now_label.add_theme_color_override("font_color", UI.C_TEXT)
	_restyle_cards()
	main.light.set_expr("love", 1.2)
	if not bool(main.profile.get("sound", true)):
		main.toast_msg(main.t("Sound is off. Turn it on in Settings."))
	_play_current()


func _play_current() -> void:
	if cur_stream == null:
		return
	_switch_token += 1
	var tok: int = _switch_token
	if main.audio.sleep.playing:
		main.audio.sleep_stop(0.35)
		await main.wait(0.4)
		if tok != _switch_token or not is_inside_tree():
			return
	main.audio.sleep_play([cur_stream], cur_loop, _vol_db())
	_update_controls()


func _toggle_play() -> void:
	if cur_stream == null:
		main.toast_msg(main.t("Tap a sound to listen."))
		return
	if main.audio.sleep.stream_paused:
		main.audio.sleep_pause(false)
	elif main.audio.sleep.playing:
		main.audio.sleep_pause(true)
	else:
		_play_current()
	_update_controls()


func _update_controls() -> void:
	var playing: bool = cur_stream != null and main.audio.sleep_is_playing()
	play_icon.set("icon", "pause" if playing else "play")


func _vol_db() -> float:
	return linear_to_db(maxf(0.001, float(vol_slider.value))) - 4.0


func _on_volume(v: float) -> void:
	main.profile["sleep_vol"] = v
	main.audio.sleep_set_volume(_vol_db())
	main.save_profile()


func _on_timer_value(v: float) -> void:
	var mins: int = clampi(int(round(v)), 2, 20)
	main.profile["sleep_min"] = mins
	main.save_profile()
	timer_label.text = "%s  %d %s" % [main.t("Timer"), mins, main.t("min")]


# ------------------------------------------------------------------ active sleep
func _start_sleep() -> void:
	if mode != "setup":
		return
	if cur_stream == null:
		_select(0, NATURAL[0])
		if cur_stream == null:
			return
	elif not main.audio.sleep.playing or main.audio.sleep.stream_paused:
		if main.audio.sleep.stream_paused:
			main.audio.sleep_pause(false)
		else:
			_play_current()
	mode = "sleeping"
	start_btn.disabled = true
	total_s = float(clampi(int(round(timer_slider.value)), 2, 20)) * 60.0
	left_s = total_s
	setup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(setup_root, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		if mode != "setup":
			setup_root.visible = false
	)
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.46))
	main.light.stiffness = 2.5
	main.light.damping = 2.6
	main.light.size_mul = 1.15
	main.light.wander = true
	main.light.wander_center = Vector2(v.x * 0.5, v.y * 0.46)
	main.light.wander_radius = 10.0
	main.light.wander_speed = 0.3
	main.light.breathe_speed = 0.45
	main.light.asleep_amt = 0.85
	main.light.target_brightness = 0.9
	main.light.set_base("love")
	main.sky_intensity = 0.7
	main.haptic(40, 0.4)
	wake_hint.visible = true
	var tw2 := create_tween()
	tw2.tween_interval(2.5)
	tw2.tween_property(wake_hint, "modulate:a", 0.2, 2.0)


func _settle() -> void:
	mode = "settled"
	main.audio.sleep_stop(10.0)
	main.light.set_base("sleepy")
	main.light.set_expr("sleepy", 0.1)
	main.light.target_brightness = 0.3
	main.light.breathe_speed = 0.3


func _wake() -> void:
	if mode == "setup":
		return
	var settled: bool = mode == "settled"
	mode = "setup"
	_switch_token += 1
	wake_btn.visible = false
	wake_hint.visible = false
	wake_hint.modulate.a = 0.0
	start_btn.disabled = false
	setup_root.visible = true
	setup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(setup_root, "modulate:a", 1.0, 0.8)
	main.light.go_to(_rest_pos)
	main.light.stiffness = 16.0
	main.light.damping = 5.5
	main.light.size_mul = 0.55
	main.light.wander_radius = 12.0
	main.light.wander_speed = 0.5
	main.light.breathe_speed = 0.7
	main.light.asleep_amt = 0.0
	main.light.target_brightness = 1.0
	main.light.set_base("calm")
	main.light.set_expr("encouraged", 2.0)
	main.sky_intensity = 1.0
	main.audio.fx("wake", -10.0)
	main.haptic_named("happy")
	if settled:
		cur_stream = null
		cur_id = ""
		now_label.text = main.t("Tap a sound to listen.")
		now_label.add_theme_color_override("font_color", UI.C_MUTED)
		_restyle_cards()
	_update_controls()


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open() or mode == "setup":
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if not e.pressed:
			return
		if wake_btn.visible and wake_btn.get_global_rect().has_point(e.position):
			return
		_wake_t = 4.0
		if not wake_btn.visible:
			wake_btn.visible = true
			wake_btn.modulate.a = 0.0
			create_tween().tween_property(wake_btn, "modulate:a", 0.85, 0.5)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var target_dim: float = 0.0
	if mode == "sleeping":
		left_s = maxf(0.0, left_s - delta)
		var f: float = clampf(1.0 - left_s / maxf(1.0, total_s), 0.0, 1.0)
		target_dim = 0.45 + 0.25 * f
		main.light.target_brightness = lerpf(0.9, 0.5, f)
		if left_s <= 0.0:
			_settle()
	elif mode == "settled":
		target_dim = 0.8
	dim.color.a = move_toward(dim.color.a, target_dim, delta * 0.12)
	if _wake_t > 0.0:
		_wake_t -= delta
		if _wake_t <= 0.0 and wake_btn.visible:
			var tw := create_tween()
			tw.tween_property(wake_btn, "modulate:a", 0.0, 0.6)
			tw.tween_callback(func() -> void: wake_btn.visible = false)
	if mode == "setup" and cur_stream != null:
		var want: String = "pause" if main.audio.sleep_is_playing() else "play"
		if str(play_icon.get("icon")) != want:
			_update_controls()


func on_app_pause() -> void:
	was_playing = main.audio.sleep_is_playing()
	if was_playing:
		main.audio.sleep_pause(true)


func on_app_resume() -> void:
	if was_playing and mode != "settled":
		main.audio.sleep_pause(false)
	was_playing = false


func on_back() -> bool:
	if mode != "setup":
		_wake()
		return true
	return false


func on_exit() -> void:
	_switch_token += 1
	main.audio.sleep_stop(1.2)
	main.light.asleep_amt = 0.0
	main.light.target_brightness = 1.0
	main.sky_intensity = 1.0
	main.sky_calm_target = 0.0
	main.save_profile()


func autotest() -> void:
	_show_cat(0)
	_select(0, NATURAL[1])
	await main.wait(0.6)
	_select(0, NATURAL[3])
	await main.wait(0.6)
	_toggle_play()
	_toggle_play()
	_show_cat(1)
	_select(1, STORIES[0])
	_show_cat(2)
	_select(2, QURAN[0])
	_show_cat(0)
	timer_slider.value = 2.0
	_start_sleep()
	await main.wait(1.5)
	if setup_root.visible:
		push_error("AUTOTEST sleep: menus still visible")
	left_s = 0.05
	await main.wait(0.3)
	if mode != "settled":
		push_error("AUTOTEST sleep: timer did not settle")
	_wake()
	await main.wait(0.3)
