extends Control
## My Light: Play, Breathe or Talk with Nur.

const UI = preload("res://scripts/UI.gd")

var main
var ui_nodes: Array = []


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.30))
	main.light.size_mul = 1.2
	main.light.wander = true
	main.light.wander_radius = 30.0
	ui_nodes.append(main.back_button(self))

	var title: Label = UI.label("My Light", 40, UI.C_TEXT)
	add_child(title)
	UI.place(title, 0.2, 0.0, 0.8, 0.0, 0.0, 50.0, 0.0, 122.0)

	var a: float = main.aff_norm()
	var mood: String = "Nur is curious about you."
	main.light.set_base("calm")
	if a > 0.75:
		mood = "Nur glows warmer when you are near."
		main.light.set_base("love")
	elif a > 0.4:
		mood = "Nur knows you now."
		main.light.set_base("happy")
	elif a > 0.1:
		mood = "Nur is getting to know you."
	var ml: Label = UI.label(mood, 26, UI.C_MUTED)
	add_child(ml)
	UI.place(ml, 0.0, 0.52, 1.0, 0.52, 40.0, -30.0, -40.0, 30.0)

	var row := HBoxContainer.new()
	add_child(row)
	UI.place(row, 0.0, 0.60, 1.0, 0.60, 36.0, 0.0, -36.0, 250.0)
	row.add_theme_constant_override("separation", 20)
	var items: Array = [
		["Play", "touch", Color(0.55, 0.85, 1.0), "interact"],
		["Breathe", "breath", Color(0.62, 1.0, 0.88), "breathe"],
		["Talk", "chat", Color(1.0, 0.86, 0.62), "talk"],
	]
	var i: int = 0
	for it in items:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 230)
		var acc: Color = it[2]
		b.add_theme_stylebox_override("normal", UI.box(Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.10), 40, 1, 10, 10))
		b.add_theme_stylebox_override("hover", UI.box(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.14), 40, 1, 10, 10))
		b.add_theme_stylebox_override("pressed", UI.box(Color(acc.r, acc.g, acc.b, 0.14), Color(acc.r, acc.g, acc.b, 0.55), 40, 1, 10, 10))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		row.add_child(b)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 18)
		b.add_child(col)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var ic: Control = UI.icon(it[1], 84, acc)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(ic)
		col.add_child(UI.label(it[0], 30, UI.C_TEXT))
		var target: String = it[3]
		b.pressed.connect(func() -> void:
			main.tap_feedback()
			main.go(target)
		)
		ui_nodes.append(b)
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.1 + 0.1 * float(i))
		tw.tween_property(b, "modulate:a", 1.0, 0.45)
		i += 1

	var hint: Label = UI.label("Nur remembers how you treat it.", 22, UI.C_FAINT)
	add_child(hint)
	UI.place(hint, 0.0, 1.0, 1.0, 1.0, 40.0, -110.0, -40.0, -60.0)


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if not e.pressed or main.over_ui(e.position, ui_nodes):
			return
		main.light.look(e.position)
		if e.position.distance_to(main.light.position) < main.light.hit_radius():
			main.light.set_expr("giggle", 1.0)
			main.light.pulse(0.5)
			main.audio.note(randi_range(3, 7), -14.0)
			main.haptic_named("giggle")


func on_back() -> bool:
	return false


func autotest() -> void:
	await main.wait(0.2)
