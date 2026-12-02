extends Control
## Settings: you, your fire's name, language, feel (sound, music, vibration), colour, Light Journal, About.

const UI = preload("res://scripts/UI.gd")

var main
var name_edit: LineEdit
var age_edit: LineEdit
var fire_edit: LineEdit
var fire_btns: Array = []
var lang_btns: Array = []
var theme_btns: Array = []
var toggles: Dictionary = {}


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, 86.0))
	main.light.size_mul = 0.32
	main.light.set_base("calm")
	main.back_button(self)
	var fb: Button = main.icon_button("chart", 84.0)
	add_child(fb)
	UI.place(fb, 1.0, 0.0, 1.0, 0.0, -112.0, 44.0, -28.0, 128.0)
	fb.pressed.connect(Callable(main, "open_feedback"))

	var scroll := ScrollContainer.new()
	add_child(scroll)
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 36.0, 150.0, -36.0, -16.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	scroll.add_child(col)
	col.add_child(UI.label(main.t("Settings"), 36, UI.C_TEXT))

	_section(col, "You")
	name_edit = UI.line_edit(main.t("Your name"), 18)
	name_edit.text = str(main.profile.get("name", ""))
	col.add_child(name_edit)
	age_edit = UI.line_edit(main.t("Your age"), 3)
	age_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var age: int = int(main.profile.get("age", 0))
	age_edit.text = str(age) if age > 0 else ""
	col.add_child(age_edit)
	var save_b: Button = main.pill(main.t("Save"), 27, true)
	col.add_child(save_b)
	save_b.pressed.connect(_save_profile)

	_section(col, "Your light's name")
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	for fname in main.fire_names():
		var nm: String = fname
		var b: Button = main.pill(nm, 26, nm == main.fire_name())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(b)
		fire_btns.append(b)
		b.pressed.connect(_set_fire.bind(nm))
	fire_edit = UI.line_edit(main.t("Or type a name"), 16)
	if not main.fire_names().has(main.fire_name()):
		fire_edit.text = main.fire_name()
	col.add_child(fire_edit)
	var fsave: Button = main.pill(main.t("Use this name"), 26, false)
	col.add_child(fsave)
	fsave.pressed.connect(func() -> void:
		var n: String = fire_edit.text.strip_edges()
		if n != "":
			_set_fire(n)
	)

	_section(col, "Language")
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 10)
	col.add_child(lrow)
	for ld in [["en", "English"], ["bn", "বাংলা"], ["bl", "Banglish"]]:
		var code: String = ld[0]
		var b2: Button = main.pill(str(ld[1]), 25, main.lang() == code)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lrow.add_child(b2)
		lang_btns.append(b2)
		b2.pressed.connect(func() -> void:
			main.profile["lang"] = code
			main.save_profile()
			main.go("settings")
		)

	_section(col, "Feel")
	_toggle(col, "sound", "Sound effects")
	_toggle(col, "music", "Calm music")
	_toggle(col, "haptics", "Vibration")
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	col.add_child(trow)
	var ts: Button = main.pill(main.t("Test sound"), 24, false)
	ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(ts)
	ts.pressed.connect(func() -> void: main.audio.test())
	var tv: Button = main.pill(main.t("Test vibration"), 24, false)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(tv)
	tv.pressed.connect(func() -> void: main.haptic_named("grow"))

	_section(col, "Colour")
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	col.add_child(crow)
	var ths: Array = main.themes()
	for i in range(ths.size()):
		var td: Dictionary = ths[i]
		var b3: Button = main.pill(main.t(str(td["name"])), 24, int(main.profile.get("theme", 0)) == i)
		b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		crow.add_child(b3)
		theme_btns.append(b3)
		b3.pressed.connect(_pick_theme.bind(i))

	_section(col, "Light Journal")
	var stars: Array = main.profile.get("stars", [])
	col.add_child(UI.label("%s %d  ·  %s %d  ·  %s %d %s  ·  %s %d %s" % [
		main.t("Best"), int(main.profile.get("best", 0)),
		main.t("Stars"), stars.size(),
		main.t("Breathing"), int(round(float(main.profile.get("breath_min", 0.0)))), main.t("min"),
		main.t("Together"), int(round(float(main.profile.get("quiet_min", 0.0)))), main.t("min"),
	], 23, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var j = main.profile.get("journal", {})
	if j is Dictionary and not (j as Dictionary).is_empty():
		var jd: Dictionary = j
		var days: Array = jd.keys()
		days.sort()
		days.reverse()
		var shown: int = 0
		for day in days:
			var e: Dictionary = jd[day]
			var parts: Array = []
			if float(e.get("b", 0.0)) > 0.0:
				parts.append("%s %d %s" % [main.t("Breathed"), maxi(1, int(round(float(e["b"])))), main.t("min")])
			if float(e.get("q", 0.0)) >= 0.5:
				parts.append("%s %d %s" % [main.t("Together"), int(round(float(e["q"]))), main.t("min")])
			if float(e.get("g", 0.0)) > 0.0:
				parts.append("%s %d" % [main.t("Played"), int(e["g"])])
			if float(e.get("lantern", 0.0)) > 0.0:
				parts.append("%s %d" % [main.t("Lanterns"), int(e["lantern"])])
			if parts.is_empty():
				continue
			col.add_child(UI.label("%s   ·   %s" % [str(day), "  ·  ".join(PackedStringArray(parts))], 21, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
			shown += 1
			if shown >= 7:
				break
	else:
		col.add_child(UI.label(main.t("Your calm days will appear here."), 22, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	col.add_child(gap)
	var about := PanelContainer.new()
	about.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.04), Color(0.55, 0.85, 1.0, 0.18), 32, 1, 30, 28))
	col.add_child(about)
	var ab := VBoxContainer.new()
	ab.add_theme_constant_override("separation", 16)
	about.add_child(ab)
	ab.add_child(UI.label("About The Light", 32, UI.C_TEXT))
	ab.add_child(UI.label("The Light is a game about hope, love, and finding your way through darkness.", 24, UI.C_MUTED))
	ab.add_child(UI.label("Made by Yeamin Kabir Rintu", 24, UI.C_TEXT))
	ab.add_child(UI.label("Dedicated to my lovely wife, Ashfia Khanam Joty - the light of my life", 24, UI.C_WARM))
	ab.add_child(UI.label("Version %s" % main.version(), 20, UI.C_FAINT))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 60)
	col.add_child(pad)


func _section(col: VBoxContainer, text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 10)
	col.add_child(gap)
	col.add_child(UI.label(main.t(text).to_upper(), 21, UI.C_ACCENT, HORIZONTAL_ALIGNMENT_LEFT))


func _toggle(col: VBoxContainer, key: String, text: String) -> void:
	var b := CheckButton.new()
	b.text = main.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.button_pressed = bool(main.profile.get(key, true))
	b.add_theme_font_size_override("font_size", 26)
	for cn in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(cn, UI.C_TEXT)
	for sn in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(sn, UI.box(Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.09), 26, 1, 24, 16))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(0, 80)
	col.add_child(b)
	toggles[key] = b
	b.toggled.connect(func(on: bool) -> void:
		main.profile[key] = on
		main.apply_settings()
		main.save_profile()
		if on:
			main.tap_feedback()
	)


func _save_profile() -> void:
	var n: String = name_edit.text.strip_edges()
	var age: int = age_edit.text.strip_edges().to_int()
	if n == "":
		main.toast_msg(main.t("Please tell me your name."))
		return
	if age < 3 or age > 120:
		main.toast_msg(main.t("Please enter your age (3 to 120)."))
		return
	main.profile["name"] = n
	main.profile["age"] = age
	main.save_profile()
	name_edit.release_focus()
	age_edit.release_focus()
	main.toast_msg(main.t("Saved"))
	main.light.set_expr("happy", 1.2)


func _set_fire(n: String) -> void:
	main.profile["fire"] = n
	main.save_profile()
	for i in range(fire_btns.size()):
		UI.style_pill(fire_btns[i], str(main.fire_names()[i]) == n)
	fire_edit.release_focus()
	main.light.set_expr("love", 2.0)
	main.light.burst(14)
	main.haptic_named("happy")
	main.toast_msg(main.t("Thank you for my name, {name}."))


func _pick_theme(i: int) -> void:
	main.profile["theme"] = i
	main.apply_settings()
	main.save_profile()
	main.light.set_expr("happy", 1.0)
	for k in range(theme_btns.size()):
		UI.style_pill(theme_btns[k], k == i)


func on_back() -> bool:
	return false


func autotest() -> void:
	_pick_theme(1)
	_pick_theme(0)
	_set_fire("Nur")
	_set_fire("Joty")
	await main.wait(0.2)
