extends Control
## First launch: language, your name and age, then name your Light and choose its style.

const UI = preload("res://scripts/UI.gd")

var main
var col: VBoxContainer
var name_edit: LineEdit
var age_edit: LineEdit
var fire_edit: LineEdit
var err: Label
var style_tiles: Array = []
var step_i: int = 0
var done: bool = false


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.16))
	main.light.size_mul = 0.85
	main.light.wander = true
	main.light.wander_radius = 16.0
	main.light.set_base("curious")
	if str(main.profile.get("name", "")) != "" and int(main.profile.get("age", 0)) > 0:
		_step_two()
	else:
		_step_one()


func _clear() -> void:
	if col != null and is_instance_valid(col):
		col.queue_free()
	col = VBoxContainer.new()
	add_child(col)
	UI.place(col, 0.0, 0.28, 1.0, 1.0, 54.0, 0.0, -54.0, -30.0)
	col.add_theme_constant_override("separation", 16)


func _step_one() -> void:
	step_i = 1
	_clear()
	col.add_child(UI.label(main.t("Welcome"), 46, UI.C_TEXT))
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 12)
	col.add_child(lrow)
	for ld in [["en", "English"], ["bn", "বাংলা"], ["bl", "Banglish"]]:
		var code: String = ld[0]
		var b: Button = main.pill(str(ld[1]), 25, main.lang() == code)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		lrow.add_child(b)
		b.pressed.connect(func() -> void:
			main.profile["lang"] = code
			var n: String = name_edit.text
			var a: String = age_edit.text
			_step_one()
			name_edit.text = n
			age_edit.text = a
		)
	col.add_child(UI.label(main.t("What should I call you?"), 26, UI.C_MUTED))
	name_edit = UI.line_edit(main.t("Your name"), 18)
	col.add_child(name_edit)
	age_edit = UI.line_edit(main.t("Your age"), 3)
	age_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	col.add_child(age_edit)
	err = UI.label("", 22, Color(1.0, 0.75, 0.7))
	col.add_child(err)
	var go_b: Button = main.pill(main.t("Continue"), 29, true)
	go_b.custom_minimum_size = Vector2(0, 88)
	col.add_child(go_b)
	go_b.pressed.connect(_next)
	name_edit.text_submitted.connect(func(_t: String) -> void: age_edit.grab_focus())
	age_edit.text_submitted.connect(func(_t: String) -> void: _next())
	col.add_child(UI.label(main.t("Saved only on this device."), 20, UI.C_FAINT))


func _next() -> void:
	var n: String = name_edit.text.strip_edges()
	var age: int = age_edit.text.strip_edges().to_int()
	if n == "":
		err.text = main.t("Please tell me your name.")
		main.light.set_expr("shy", 1.2)
		main.haptic_named("wrong")
		return
	if age < 3 or age > 120:
		err.text = main.t("Please enter your age (3 to 120).")
		main.light.set_expr("shy", 1.2)
		main.haptic_named("wrong")
		return
	main.profile["name"] = n
	main.profile["age"] = age
	main.save_profile()
	name_edit.release_focus()
	age_edit.release_focus()
	main.light.set_expr("happy", 1.2)
	_step_two()


func _step_two() -> void:
	step_i = 2
	_clear()
	col.add_child(UI.label(main.t("Give your light a name"), 36, UI.C_TEXT))
	fire_edit = UI.line_edit("Light", 16)
	var cur: String = str(main.profile.get("fire", ""))
	fire_edit.text = cur
	col.add_child(fire_edit)
	col.add_child(UI.label(main.t("Leave it empty to keep the name Light."), 20, UI.C_FAINT))
	col.add_child(UI.label(main.t("Choose a style"), 26, UI.C_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	style_tiles.clear()
	for i in range(3):
		var b: Button = main.pill(main.t(str(main.style_names()[i])), 22, i == main.style_index())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 110)
		row.add_child(b)
		style_tiles.append(b)
		b.pressed.connect(_pick_style.bind(i))
	var go_b: Button = main.pill(main.t("This is my light"), 29, true)
	go_b.custom_minimum_size = Vector2(0, 88)
	col.add_child(go_b)
	go_b.pressed.connect(_finish)


func _pick_style(i: int) -> void:
	main.profile["style"] = i
	main.apply_settings()
	for k in range(style_tiles.size()):
		UI.style_pill(style_tiles[k], k == i)
	main.light.set_expr("playful", 1.2)
	main.light.pulse(0.5)
	main.audio.fx("sparkle", -8.0)


func _finish() -> void:
	if done:
		return
	done = true
	var n: String = fire_edit.text.strip_edges()
	main.profile["fire"] = n if n != "" else "Light"
	main.save_profile()
	fire_edit.release_focus()
	main.audio.fx("chimes", -5.0)
	main.light.set_expr("love", 3.0)
	main.light.burst(18)
	main.haptic_named("happy")
	var tw := create_tween()
	tw.tween_property(col, "modulate:a", 0.0, 0.4)
	var hello: Label = UI.label(main.t("Thank you for my name, {name}."), 38, UI.C_TEXT)
	var sub: Label = UI.label(main.t("I'm {fire}. I'll stay with you."), 27, UI.C_MUTED)
	add_child(hello)
	add_child(sub)
	UI.place(hello, 0.0, 0.45, 1.0, 0.45, 40.0, -60.0, -40.0, 60.0)
	UI.place(sub, 0.0, 0.45, 1.0, 0.45, 40.0, 70.0, -40.0, 140.0)
	hello.modulate.a = 0.0
	sub.modulate.a = 0.0
	tw.tween_property(hello, "modulate:a", 1.0, 0.7)
	tw.parallel().tween_property(sub, "modulate:a", 1.0, 1.0)
	tw.tween_interval(1.6)
	await tw.finished
	if is_inside_tree() and main.page == self:
		main.go("home")


func on_back() -> bool:
	if step_i == 2 and not done:
		_step_one()
		name_edit.text = str(main.profile.get("name", ""))
		var a: int = int(main.profile.get("age", 0))
		age_edit.text = str(a) if a > 0 else ""
		return true
	return false


func autotest() -> void:
	if step_i == 1:
		name_edit.text = "Tester"
		age_edit.text = "30"
		_next()
	await main.wait(0.2)
	_pick_style(1)
	fire_edit.text = "  "
	_finish()
	if main.fire_name() != "Light":
		push_error("AUTOTEST default name failed")
	await main.wait(3.2)
