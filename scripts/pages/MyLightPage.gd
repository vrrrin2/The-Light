extends Control
## My Light: Play, Breathe or Talk. Shake the phone for a steadying moment.

const UI = preload("res://scripts/UI.gd")

var main
var ui_nodes: Array = []


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.30))
	main.light.size_mul = 1.25
	main.light.wander = true
	main.light.wander_radius = 30.0
	ui_nodes.append(main.back_button(self))
	main.title_label(self, main.t("My Light"))
	var a: float = main.aff_norm()
	var mood: String = "{fire} is curious about you."
	main.light.set_base("curious")
	if a > 0.75:
		mood = "{fire} glows warmer when you are near."
		main.light.set_base("love")
	elif a > 0.4:
		mood = "{fire} knows you now."
		main.light.set_base("happy")
	elif a > 0.1:
		mood = "{fire} is getting to know you."
		main.light.set_base("calm")
	var ml: Label = UI.label(main.t(mood), 24, UI.C_MUTED)
	add_child(ml)
	UI.place(ml, 0.0, 0.5, 1.0, 0.5, 40.0, -36.0, -40.0, 30.0)
	var row := HBoxContainer.new()
	add_child(row)
	UI.place(row, 0.0, 0.58, 1.0, 0.58, 32.0, 0.0, -32.0, 260.0)
	row.add_theme_constant_override("separation", 16)
	var items: Array = [
		["Play", "touch", Color(0.55, 0.85, 1.0), "interact"],
		["Breathe", "breath", Color(0.62, 1.0, 0.88), "breathe"],
		["Talk", "chat", Color(1.0, 0.86, 0.62), "talk"],
	]
	var i: int = 0
	for it in items:
		var c: Control = UI.tile(main.t(str(it[0])), str(it[1]), it[2])
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(c)
		var target: String = it[3]
		c.connect("pressed", func() -> void:
			main.tap_feedback()
			main.go(target)
		)
		ui_nodes.append(c)
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.1 + 0.1 * float(i))
		tw.tween_property(c, "modulate:a", 1.0, 0.45)
		i += 1
	var hint: Label = UI.label(main.t("Feeling shaky? Shake your phone gently."), 21, UI.C_FAINT)
	add_child(hint)
	UI.place(hint, 0.0, 1.0, 1.0, 1.0, 40.0, -130.0, -40.0, -60.0)


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed and not main.over_ui(e.position, ui_nodes) and e.position.distance_to(main.light.position) < main.light.hit_radius():
			main.light.set_expr("giggle", 1.0)
			main.light.pulse(0.5)
			main.audio.fx("giggle", -6.0)
			main.haptic_named("giggle")


func on_back() -> bool:
	return false


func autotest() -> void:
	await main.wait(0.2)
