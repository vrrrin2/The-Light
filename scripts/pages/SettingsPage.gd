extends Control
## Settings: you, your Light (name + style), language, feel, colour, Light Journal, Reset Game and About.

const UI = preload("res://scripts/UI.gd")

var main
var name_edit: LineEdit
var age_edit: LineEdit
var fire_edit: LineEdit
var style_btns: Array = []
var theme_btns: Array = []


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

	var scroll: ScrollContainer = UI.scroll_area()
	add_child(scroll)
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 34.0, 150.0, -34.0, -12.0)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	scroll.add_child(col)
	col.add_child(UI.label(main.t("Settings"), 34, UI.C_TEXT))

	_section(col, "You")
	name_edit = UI.line_edit(main.t("Your name"), 18)
	name_edit.text = str(main.profile.get("name", ""))
	col.add_child(name_edit)
	age_edit = UI.line_edit(main.t("Your age"), 3)
	age_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var age: int = int(main.profile.get("age", 0))
	age_edit.text = str(age) if age > 0 else ""
	col.add_child(age_edit)
	var save_b: Button = main.pill(main.t("Save"), 26, true)
	col.add_child(save_b)
	save_b.pressed.connect(_save_profile)

	_section(col, "Your light's name")
	fire_edit = UI.line_edit("Light", 16)
	fire_edit.text = main.fire_name()
	col.add_child(fire_edit)
	col.add_child(UI.label(main.t("Leave it empty to keep the name Light."), 19, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	var fsave: Button = main.pill(main.t("Use this name"), 25, false)
	col.add_child(fsave)
	fsave.pressed.connect(_set_fire)

	_section(col, "Style")
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	col.add_child(srow)
	for i in range(3):
		var b: Button = main.pill(main.t(str(main.style_names()[i])), 21, i == main.style_index())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 96)
		srow.add_child(b)
		style_btns.append(b)
		b.pressed.connect(_pick_style.bind(i))

	_section(col, "Language")
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 10)
	col.add_child(lrow)
	for ld in [["en", "English"], ["bn", "বাংলা"], ["bl", "Banglish"]]:
		var code: String = ld[0]
		var b2: Button = main.pill(str(ld[1]), 24, main.lang() == code)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lrow.add_child(b2)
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
	var ts: Button = main.pill(main.t("Test sound"), 23, false)
	ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(ts)
	ts.pressed.connect(func() -> void: main.audio.test())
	var tv: Button = main.pill(main.t("Test vibration"), 23, false)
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
		var b3: Button = main.pill(main.t(str(td["name"])), 23, int(main.profile.get("theme", 0)) == i)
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
	], 22, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var jd: Dictionary = main.profile.get("journal", {})
	if not jd.is_empty():
		var days: Array = jd.keys()
		days.sort()
		days.reverse()
		var shown: int = 0
		for day in days:
			var e = jd[day]
			if not (e is Dictionary):
				continue
			var ed: Dictionary = e
			var parts: Array = []
			if float(ed.get("b", 0.0)) > 0.0:
				parts.append("%s %d %s" % [main.t("Breathed"), maxi(1, int(round(float(ed["b"])))), main.t("min")])
			if float(ed.get("q", 0.0)) >= 0.5:
				parts.append("%s %d %s" % [main.t("Together"), int(round(float(ed["q"]))), main.t("min")])
			if float(ed.get("g", 0.0)) > 0.0:
				parts.append("%s %d" % [main.t("Played"), int(ed["g"])])
			if float(ed.get("lantern", 0.0)) > 0.0:
				parts.append("%s %d" % [main.t("Lanterns"), int(ed["lantern"])])
			if float(ed.get("heart", 0.0)) > 0.0:
				parts.append(main.t("Heart check-in"))
			if parts.is_empty():
				continue
			col.add_child(UI.label("%s   ·   %s" % [str(day), "  ·  ".join(PackedStringArray(parts))], 20, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
			shown += 1
			if shown >= 7:
				break
	else:
		col.add_child(UI.label(main.t("Your calm days will appear here."), 21, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))

	_section(col, "Reset Game")
	col.add_child(UI.label(main.t("Start again from the beginning. Your sounds, stories and Quran files stay."), 19, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	var rb: Button = main.pill(main.t("Reset Game"), 25, false)
	var rose := Color(1.0, 0.72, 0.76)
	rb.add_theme_stylebox_override("normal", UI.box(Color(rose.r, rose.g, rose.b, 0.05), Color(rose.r, rose.g, rose.b, 0.35), 40, 1, 22, 16))
	rb.add_theme_stylebox_override("hover", UI.box(Color(rose.r, rose.g, rose.b, 0.09), Color(rose.r, rose.g, rose.b, 0.45), 40, 1, 22, 16))
	rb.add_theme_stylebox_override("pressed", UI.box(Color(rose.r, rose.g, rose.b, 0.16), Color(rose.r, rose.g, rose.b, 0.6), 40, 1, 22, 16))
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		rb.add_theme_color_override(cn, rose)
	col.add_child(rb)
	rb.pressed.connect(_ask_reset)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	col.add_child(gap)
	var about := PanelContainer.new()
	about.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.04), Color(0.55, 0.85, 1.0, 0.18), 32, 1, 30, 28))
	col.add_child(about)
	var ab := VBoxContainer.new()
	ab.add_theme_constant_override("separation", 16)
	about.add_child(ab)
	ab.add_child(UI.label("About The Light", 31, UI.C_TEXT))
	ab.add_child(UI.label("The Light is a game about hope, love, and finding your way through darkness.", 23, UI.C_MUTED))
	ab.add_child(UI.label("Made by Yeamin Kabir Rintu", 23, UI.C_TEXT))
	ab.add_child(UI.label("Dedicated to my lovely wife, Ashfia Khanam Joty - the light of my life", 23, UI.C_WARM))
	ab.add_child(UI.label("Version %s" % main.version(), 19, UI.C_FAINT))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 60)
	col.add_child(pad)


func _section(col: VBoxContainer, text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)
	col.add_child(UI.label(main.t(text).to_upper(), 20, UI.C_ACCENT, HORIZONTAL_ALIGNMENT_LEFT))


func _toggle(col: VBoxContainer, key: String, text: String) -> void:
	var b := CheckButton.new()
	b.text = main.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.button_pressed = bool(main.profile.get(key, true))
	b.add_theme_font_size_override("font_size", 25)
	for cn in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(cn, UI.C_TEXT)
	for sn in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(sn, UI.box(Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.09), 26, 1, 24, 16))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(0, 78)
	col.add_child(b)
	b.toggled.connect(func(on: bool) -> void:
		main.profile[key] = on
		main.apply_settings()
		main.save_profile()
		if on:
			main.tap_feedback()
	)


func _ask_reset() -> void:
	main.confirm(main.t("Reset The Light?"), main.t("This will remove your saved progress and preferences and return The Light to its initial state."), main.t("Reset Game"), main.t("Cancel"), Callable(main, "reset_game"))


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


func _set_fire() -> void:
	var n: String = fire_edit.text.strip_edges()
	if n == "":
		n = "Light"
	fire_edit.text = n
	main.profile["fire"] = n
	main.save_profile()
	fire_edit.release_focus()
	main.light.set_expr("love", 2.0)
	main.light.burst(14)
	main.audio.fx("coo", -6.0)
	main.haptic_named("happy")
	main.toast_msg(main.t("Thank you for my name, {name}."))


func _pick_style(i: int) -> void:
	main.profile["style"] = i
	main.apply_settings()
	main.save_profile()
	main.light.set_expr("playful", 1.4)
	main.light.pulse(0.5)
	main.audio.fx("sparkle", -8.0)
	for k in range(style_btns.size()):
		UI.style_pill(style_btns[k], k == i)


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
	_pick_style(2)
	_pick_style(0)
	fire_edit.text = ""
	_set_fire()
	await main.wait(0.2)
	_ask_reset()
	await main.wait(0.2)
	if not main.dialog_open():
		push_error("AUTOTEST reset: confirmation missing")
	main.close_dialog()
	if str(main.profile.get("name", "")) == "":
		push_error("AUTOTEST reset: cancel changed data")
	main.reset_game()
	if str(main.profile.get("name", "x")) != "" or main.page_name != "setup":
		push_error("AUTOTEST reset: data not cleared")
