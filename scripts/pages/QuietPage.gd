extends Control
## Quiet Together: no goals, no score. The light stays with you; your finger leaves soft trails.

const UI = preload("res://scripts/UI.gd")

var main
var ui_nodes: Array = []
var back_btn: Button
var msg: Label
var elapsed: float = 0.0
var ui_alpha_t: float = 0.0
var chime_t: float = 25.0
var said_still: bool = false
var said_thanks: bool = false
var strokes: Array = []
var current: Line2D = null
var touching: bool = false
var finger: Vector2 = Vector2.ZERO
var home: Vector2 = Vector2.ZERO


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	home = Vector2(v.x * 0.5, v.y * 0.52)
	main.light.go_to(home)
	main.light.size_mul = 0.9
	main.light.wander = true
	main.light.wander_radius = 50.0
	main.light.wander_speed = 0.5
	main.light.breathe_speed = 0.55
	main.light.stiffness = 4.0
	main.light.damping = 3.2
	main.audio.pad_db = -17.0
	main.sky_calm_target = 1.0
	main.sky_intensity = 0.85
	back_btn = main.back_button(self)
	ui_nodes.append(back_btn)
	msg = UI.label("", 32, Color(0.85, 0.92, 1.0))
	add_child(msg)
	UI.place(msg, 0.0, 0.76, 1.0, 0.76, 50.0, -60.0, -50.0, 60.0)
	msg.modulate.a = 0.0
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_inside_tree():
			_say("Let's stay here for a while.")
	)


func _say(text: String) -> void:
	msg.text = text
	var tw := create_tween()
	tw.tween_property(msg, "modulate:a", 0.9, 2.0)
	tw.tween_interval(4.0)
	tw.tween_property(msg, "modulate:a", 0.0, 2.5)


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		ui_alpha_t = 0.0
		if e.index != 0:
			return
		if e.pressed:
			if main.over_ui(e.position, ui_nodes):
				return
			t_down(e.position)
		else:
			t_up()
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == 0:
			t_move(d.position)


func t_down(pos: Vector2) -> void:
	touching = true
	finger = pos
	_new_stroke(pos)
	main.haptic(5, 0.12)


func t_up() -> void:
	touching = false
	current = null


func t_move(pos: Vector2) -> void:
	if not touching:
		return
	finger = pos
	if current != null and is_instance_valid(current):
		var n: int = current.get_point_count()
		if n == 0 or current.get_point_position(n - 1).distance_to(pos) > 5.0:
			current.add_point(pos)
			if current.get_point_count() > 140:
				current.remove_point(0)


func _new_stroke(p: Vector2) -> void:
	var l := Line2D.new()
	l.width = 7.0
	l.material = UI.add_material()
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.55)])
	l.gradient = g
	var td: Dictionary = main.theme_data()
	var ac: Color = td["aura"]
	l.modulate = Color(ac, 1.0)
	l.add_point(p)
	add_child(l)
	move_child(l, 0)
	current = l
	strokes.append({"line": l, "age": 0.0})


func _process(delta: float) -> void:
	elapsed += delta
	ui_alpha_t += delta
	var target_a: float = 0.8 if ui_alpha_t < 4.0 else 0.14
	back_btn.modulate.a = move_toward(back_btn.modulate.a, target_a, delta * 1.5)
	var lt = main.light
	if touching:
		lt.wander = false
		lt.target = lt.position.lerp(finger, 0.6)
	else:
		lt.wander = true
		lt.wander_center = home
	# fade old strokes
	var i: int = strokes.size() - 1
	while i >= 0:
		var s: Dictionary = strokes[i]
		var l: Line2D = s["line"]
		if l != current:
			s["age"] = float(s["age"]) + delta
			l.modulate.a = clampf(1.0 - float(s["age"]) / 5.0, 0.0, 1.0)
			if float(s["age"]) > 5.0:
				l.queue_free()
				strokes.remove_at(i)
		i -= 1
	chime_t -= delta
	if chime_t <= 0.0:
		chime_t = randf_range(22.0, 40.0)
		main.audio.note(randi_range(0, 5), -22.0)
		lt.pulse(0.3)
	if not said_still and elapsed > 150.0:
		said_still = true
		_say("I'm still here.")
	if not said_thanks and elapsed > 360.0:
		said_thanks = true
		_say("Thank you for staying with me.")


func on_back() -> bool:
	return false


func on_exit() -> void:
	main.sky_calm_target = 0.0
	main.sky_intensity = 1.0
	main.profile["quiet_min"] = float(main.profile.get("quiet_min", 0.0)) + elapsed / 60.0
	main.save_profile()
	if elapsed >= 60.0:
		var mins: int = int(round(elapsed / 60.0))
		main.toast_msg("You stayed %d minute%s. Thank you." % [mins, "" if mins == 1 else "s"], 3.0)


func autotest() -> void:
	var p := Vector2(300, 700)
	t_down(p)
	for k in range(20):
		await main.wait(0.02)
		p = p + Vector2(8, 6)
		t_move(p)
	t_up()
	if strokes.is_empty():
		push_error("AUTOTEST quiet: no stroke")
	chime_t = 0.0
	elapsed = 151.0
	await main.wait(0.5)
