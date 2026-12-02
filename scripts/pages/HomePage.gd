extends Control
## Home: Nur, a greeting and three paths.

const UI = preload("res://scripts/UI.gd")

var main
var ui_nodes: Array = []


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.22))
	main.light.size_mul = 1.0
	main.light.wander = true
	main.light.wander_radius = 22.0
	main.light.set_base("calm")
	main.light.set_expr("happy", 1.4)

	var hour: int = int(Time.get_datetime_dict_from_system().get("hour", 12))
	var greet: String = "Hello"
	if hour >= 5 and hour < 12:
		greet = "Good morning"
	elif hour >= 12 and hour < 17:
		greet = "Good afternoon"
	elif hour >= 17 and hour < 22:
		greet = "Good evening"
	else:
		greet = "A quiet night"
	var g: Label = UI.label("%s, %s" % [greet, main.player_name()], 38, UI.C_TEXT)
	add_child(g)
	UI.place(g, 0.0, 0.37, 1.0, 0.37, 40.0, -34.0, -40.0, 30.0)
	var sub_text: String = "Nur is here with you."
	if main.aff_norm() > 0.5:
		sub_text = "Nur missed you."
	var s: Label = UI.label(sub_text, 25, UI.C_MUTED)
	add_child(s)
	UI.place(s, 0.0, 0.37, 1.0, 0.37, 40.0, 30.0, -40.0, 76.0)

	var list := VBoxContainer.new()
	add_child(list)
	UI.place(list, 0.0, 0.47, 1.0, 0.47, 44.0, 0.0, -44.0, 520.0)
	list.add_theme_constant_override("separation", 22)
	var cards: Array = [
		["Keep It Alive", "Help Nur grow from a spark to a sun.", "flame", Color(0.55, 0.82, 1.0), "keep"],
		["My Light", "Play  ·  Breathe  ·  Talk with Nur", "touch", Color(0.55, 0.92, 0.88), "mylight"],
		["Quiet Together", "No goals. Nur stays with you.", "moon", Color(0.78, 0.72, 1.0), "quiet"],
	]
	var i: int = 0
	for cd in cards:
		var b: Button = UI.card(cd[0], cd[1], cd[2], cd[3])
		list.add_child(b)
		ui_nodes.append(b)
		var target: String = cd[4]
		b.pressed.connect(func() -> void:
			main.tap_feedback()
			main.go(target)
		)
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.12 + 0.1 * float(i))
		tw.tween_property(b, "modulate:a", 1.0, 0.45)
		i += 1

	var gear: Button = main.icon_button("gear", 84.0)
	add_child(gear)
	UI.place(gear, 0.0, 1.0, 0.0, 1.0, 36.0, -128.0, 120.0, -44.0)
	gear.pressed.connect(func() -> void: main.go("settings"))
	ui_nodes.append(gear)

	var best: int = int(main.profile.get("best", 0))
	if best > 0:
		var bl: Label = UI.label("Best  %d" % best, 24, UI.C_FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
		add_child(bl)
		UI.place(bl, 0.5, 1.0, 1.0, 1.0, 0.0, -110.0, -44.0, -62.0)
	if main.is_web:
		var fs: Label = UI.label("Double-tap for full screen", 20, Color(0.62, 0.69, 0.80, 0.35))
		add_child(fs)
		UI.place(fs, 0.2, 1.0, 0.8, 1.0, 0.0, -60.0, 0.0, -24.0)


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if not e.pressed or main.over_ui(e.position, ui_nodes):
			return
		_poke(e.position)


func _poke(pos: Vector2) -> void:
	main.light.look(pos)
	if pos.distance_to(main.light.position) < main.light.hit_radius():
		main.light.set_expr("giggle", 1.0)
		main.light.pulse(0.5)
		main.audio.note(randi_range(4, 8), -14.0)
		main.haptic_named("giggle")


func on_back() -> bool:
	return false


func autotest() -> void:
	_poke(main.light.position)
	await main.wait(0.3)
