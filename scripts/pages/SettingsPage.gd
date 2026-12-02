extends Control
## Settings: profile, sound, music, haptics, talk language, colour and About.

const UI = preload("res://scripts/UI.gd")

var main
var name_edit: LineEdit
var age_edit: LineEdit
var lang_btns: Array = []
var theme_btns: Array = []
var toggles: Dictionary = {}

const LANGS := [["auto", "Auto"], ["en", "English"], ["bn", "বাংলা"]]


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.86, 86.0))
	main.light.size_mul = 0.3
	main.back_button(self)
	var title: Label = UI.label("Settings", 36, UI.C_TEXT)
	add_child(title)
	UI.place(title, 0.2, 0.0, 0.8, 0.0, 0.0, 50.0, 0.0, 122.0)

	var scroll := ScrollContainer.new()
	add_child(scroll)
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 40.0, 150.0, -40.0, -20.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 16)
	scroll.add_child(col)

	_section(col, "You")
	name_edit = UI.line_edit("Your name", 18)
	name_edit.text = str(main.profile.get("name", ""))
	col.add_child(name_edit)
	age_edit = UI.line_edit("Your age", 3)
	age_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var age: int = int(main.profile.get("age", 0))
	age_edit.text = str(age) if age > 0 else ""
	col.add_child(age_edit)
	var save_b: Button = main.pill("Save", 28, true)
	save_b.custom_minimum_size = Vector2(0, 80)
	col.add_child(save_b)
	save_b.pressed.connect(_save_profile)

	_section(col, "Feel")
	_toggle(col, "sound", "Sound effects")
	_toggle(col, "music", "Ambient music")
	_toggle(col, "haptics", "Haptic feedback")

	_section(col, "Talk language")
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 12)
	col.add_child(lrow)
	for i in range(LANGS.size()):
		var ld: Array = LANGS[i]
		var b: Button = main.pill(ld[1], 26, str(main.profile.get("lang", "auto")) == str(ld[0]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 76)
		lrow.add_child(b)
		b.pressed.connect(_pick_lang.bind(i))
		lang_btns.append(b)

	_section(col, "Colour")
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 12)
	col.add_child(trow)
	for i in range(main.themes().size()):
		var td: Dictionary = main.themes()[i]
		var b2: Button = main.pill(str(td["name"]), 26, int(main.profile.get("theme", 0)) == i)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b2.custom_minimum_size = Vector2(0, 76)
		trow.add_child(b2)
		b2.pressed.connect(_pick_theme.bind(i))
		theme_btns.append(b2)

	_section(col, "Your journey")
	var stats: String = "Best score  %d\nBreathing  %d min\nQuiet together  %d min\nGames played  %d" % [
		int(main.profile.get("best", 0)),
		int(round(float(main.profile.get("breath_min", 0.0)))),
		int(round(float(main.profile.get("quiet_min", 0.0)))),
		int(main.profile.get("games", 0)),
	]
	col.add_child(UI.label(stats, 26, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))

	_section(col, "About")
	col.add_child(UI.label("The Light", 34, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	col.add_child(UI.label("Version %s" % main.version(), 24, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	col.add_child(UI.label("A game by Yeamin Kabir", 24, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	col.add_child(UI.label("Made with Godot Engine. Your name, age and chats stay on this device.", 22, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 60)
	col.add_child(pad)


func _section(col: VBoxContainer, text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	col.add_child(gap)
	col.add_child(UI.label(text.to_upper(), 21, UI.C_ACCENT, HORIZONTAL_ALIGNMENT_LEFT))


func _toggle(col: VBoxContainer, key: String, text: String) -> void:
	var b := CheckButton.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.button_pressed = bool(main.profile.get(key, true))
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color", UI.C_TEXT)
	b.add_theme_color_override("font_pressed_color", UI.C_TEXT)
	b.add_theme_color_override("font_hover_color", UI.C_TEXT)
	b.add_theme_color_override("font_hover_pressed_color", UI.C_TEXT)
	b.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.08), 26, 1, 26, 18))
	b.add_theme_stylebox_override("hover", UI.box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.10), 26, 1, 26, 18))
	b.add_theme_stylebox_override("pressed", UI.box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.10), 26, 1, 26, 18))
	b.add_theme_stylebox_override("hover_pressed", UI.box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.10), 26, 1, 26, 18))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(0, 84)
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
		main.toast_msg("Name can't be empty.")
		return
	if age < 3 or age > 120:
		main.toast_msg("Please enter an age from 3 to 120.")
		return
	main.profile["name"] = n
	main.profile["age"] = age
	main.save_profile()
	name_edit.release_focus()
	age_edit.release_focus()
	main.toast_msg("Saved. Hello, %s." % n)
	main.light.pulse(0.8)


func _pick_lang(i: int) -> void:
	var ld: Array = LANGS[i]
	main.profile["lang"] = str(ld[0])
	main.save_profile()
	for k in range(lang_btns.size()):
		UI.style_pill(lang_btns[k], k == i)


func _pick_theme(i: int) -> void:
	main.profile["theme"] = i
	main.apply_settings()
	main.save_profile()
	main.light.burst(24)
	for k in range(theme_btns.size()):
		UI.style_pill(theme_btns[k], k == i)


func on_back() -> bool:
	return false


func autotest() -> void:
	_pick_theme(1)
	await main.wait(0.2)
	_pick_theme(0)
	_pick_lang(2)
	_pick_lang(0)
	var tb: CheckButton = toggles["haptics"]
	tb.button_pressed = false
	tb.button_pressed = true
	name_edit.text = "Tester"
	age_edit.text = "31"
	_save_profile()
	await main.wait(0.2)
