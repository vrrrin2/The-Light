extends Control
## First launch: language, your name and age, then choose a name for your fire.

const UI = preload("res://scripts/UI.gd")

var main
var col: VBoxContainer
var name_edit: LineEdit
var age_edit: LineEdit
var fire_edit: LineEdit
var err: Label
var lang_btns: Array = []
var fire_btns: Array = []
var picked_fire: String = "Joty"
var step_i: int = 0
var done: bool = false


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.17))
	main.light.size_mul = 0.85
	main.light.wander = true
	main.light.wander_radius = 16.0
	main.light.set_base("calm")
	if str(main.profile.get("name", "")) != "" and int(main.profile.get("age", 0)) > 0:
		_step_two()
	else:
		_step_one()


func _clear() -> void:
	if col != null and is_instance_valid(col):
		col.queue_free()
	col = VBoxContainer.new()
	add_child(col)
	UI.place(col, 0.0, 0.29, 1.0, 1.0, 56.0, 0.0, -56.0, -30.0)
	col.add_theme_constant_override("separation", 18)


func _step_one() -> void:
	step_i = 1
	_clear()
	col.add_child(UI.label(main.t("Welcome"), 48, UI.C_TEXT))
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 12)
	col.add_child(lrow)
	lang_btns.clear()
	var langs: Array = [["en", "English"], ["bn", "বাংলা"], ["bl", "Banglish"]]
	for ld in langs:
		var code: String = ld[0]
		var b: Button = main.pill(str(ld[1]), 26, main.lang() == code)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 76)
		lrow.add_child(b)
		lang_btns.append(b)
		b.pressed.connect(func() -> void:
			main.profile["lang"] = code
			var n: String = name_edit.text
			var a: String = age_edit.text
			_step_one()
			name_edit.text = n
			age_edit.text = a
		)
	col.add_child(UI.label(main.t("What should I call you?"), 27, UI.C_MUTED))
	name_edit = UI.line_edit(main.t("Your name"), 18)
	col.add_child(name_edit)
	age_edit = UI.line_edit(main.t("Your age"), 3)
	age_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	col.add_child(age_edit)
	err = UI.label("", 23, Color(1.0, 0.75, 0.7))
	col.add_child(err)
	var go_b: Button = main.pill(main.t("Continue"), 30, true)
	go_b.custom_minimum_size = Vector2(0, 90)
	col.add_child(go_b)
	go_b.pressed.connect(_next)
	name_edit.text_submitted.connect(func(_t: String) -> void: age_edit.grab_focus())
	age_edit.text_submitted.connect(func(_t: String) -> void: _next())
	col.add_child(UI.label(main.t("Saved only on this device."), 21, UI.C_FAINT))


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
	col.add_child(UI.label(main.t("Give your light a name"), 40, UI.C_TEXT))
	col.add_child(UI.label(main.t("Pick one, or write your own."), 25, UI.C_MUTED))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	col.add_child(grid)
	fire_btns.clear()
	for fname in main.fire_names():
		var nm: String = fname
		var b: Button = main.pill(nm, 28, nm == picked_fire)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 80)
		grid.add_child(b)
		fire_btns.append(b)
		b.pressed.connect(func() -> void:
			picked_fire = nm
			fire_edit.text = ""
			_restyle()
			main.light.set_expr("giggle", 0.8)
		)
	fire_edit = UI.line_edit(main.t("Or type a name"), 16)
	col.add_child(fire_edit)
	fire_edit.text_changed.connect(func(tx: String) -> void:
		if tx.strip_edges() != "":
			picked_fire = tx.strip_edges()
			_restyle()
	)
	var go_b: Button = main.pill(main.t("This is my light"), 30, true)
	go_b.custom_minimum_size = Vector2(0, 90)
	col.add_child(go_b)
	go_b.pressed.connect(_finish)


func _restyle() -> void:
	for i in range(fire_btns.size()):
		UI.style_pill(fire_btns[i], str(main.fire_names()[i]) == picked_fire)


func _finish() -> void:
	if done:
		return
	done = true
	main.profile["fire"] = picked_fire
	main.save_profile()
	fire_edit.release_focus()
	main.audio.fx("chimes", -5.0)
	main.light.set_expr("love", 3.0)
	main.light.burst(18)
	main.haptic_named("happy")
	var tw := create_tween()
	tw.tween_property(col, "modulate:a", 0.0, 0.4)
	var hello: Label = UI.label(main.t("Thank you for my name, {name}."), 40, UI.C_TEXT)
	var sub: Label = UI.label(main.t("I'm {fire}. I'll stay with you."), 28, UI.C_MUTED)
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
	name_edit.text = "Tester"
	age_edit.text = "30"
	_next()
	await main.wait(0.2)
	_finish()
	await main.wait(3.2)
