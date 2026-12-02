extends Control
## First launch: ask the player's name and age (stored only on this device).

const UI = preload("res://scripts/UI.gd")

var main
var col: VBoxContainer
var name_edit: LineEdit
var age_edit: LineEdit
var err: Label
var done: bool = false


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.22))
	main.light.size_mul = 0.85
	main.light.wander = true
	main.light.wander_radius = 18.0
	main.light.set_base("calm")

	col = VBoxContainer.new()
	add_child(col)
	UI.place(col, 0.0, 0.38, 1.0, 1.0, 70.0, 0.0, -70.0, -40.0)
	col.add_theme_constant_override("separation", 22)
	col.add_child(UI.label("Hi, I'm Nur", 54, UI.C_TEXT))
	col.add_child(UI.label("What should I call you?", 28, UI.C_MUTED))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 18)
	col.add_child(gap)
	name_edit = UI.line_edit("Your name", 18)
	col.add_child(name_edit)
	age_edit = UI.line_edit("Your age", 3)
	age_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	col.add_child(age_edit)
	err = UI.label("", 24, Color(1.0, 0.75, 0.7))
	col.add_child(err)
	var go_b: Button = main.pill("Continue", 32, true)
	go_b.custom_minimum_size = Vector2(0, 92)
	col.add_child(go_b)
	go_b.pressed.connect(_on_continue)
	name_edit.text_submitted.connect(func(_t: String) -> void: age_edit.grab_focus())
	age_edit.text_submitted.connect(func(_t: String) -> void: _on_continue())
	col.add_child(UI.label("Saved only on this device.", 22, UI.C_FAINT))


func _on_continue() -> void:
	if done:
		return
	var n: String = name_edit.text.strip_edges()
	var age: int = age_edit.text.strip_edges().to_int()
	if n == "":
		err.text = "Please tell me your name."
		main.light.set_expr("shy", 1.2)
		main.haptic_named("wrong")
		return
	if age < 3 or age > 120:
		err.text = "Please enter your age (3 to 120)."
		main.light.set_expr("shy", 1.2)
		main.haptic_named("wrong")
		return
	done = true
	main.profile["name"] = n
	main.profile["age"] = age
	main.save_profile()
	name_edit.release_focus()
	age_edit.release_focus()
	main.audio.fx("chimes", -12.0)
	main.light.set_expr("giggle", 2.0)
	main.light.burst(16)
	main.haptic_named("happy")
	var tw := create_tween()
	tw.tween_property(col, "modulate:a", 0.0, 0.4)
	var hello: Label = UI.label("Nice to meet you, %s." % n, 46, UI.C_TEXT)
	var sub: Label = UI.label("Let's keep the light alive together.", 28, UI.C_MUTED)
	add_child(hello)
	add_child(sub)
	UI.place(hello, 0.0, 0.48, 1.0, 0.48, 40.0, -40.0, -40.0, 40.0)
	UI.place(sub, 0.0, 0.48, 1.0, 0.48, 40.0, 50.0, -40.0, 100.0)
	hello.modulate.a = 0.0
	sub.modulate.a = 0.0
	tw.tween_property(hello, "modulate:a", 1.0, 0.6)
	tw.parallel().tween_property(sub, "modulate:a", 1.0, 0.9)
	tw.tween_interval(1.2)
	await tw.finished
	if is_inside_tree() and main.page == self:
		main.go("home")


func on_back() -> bool:
	return false


func autotest() -> void:
	name_edit.text = ""
	_on_continue()
	age_edit.text = "200"
	name_edit.text = "Tester"
	_on_continue()
	age_edit.text = "30"
	_on_continue()
	await main.wait(2.8)
