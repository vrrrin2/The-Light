extends Control
## Quiet Together: no goals, no score. Nur stays beside you while a dawn slowly rises ahead.
## Soft motes drift past, as if you and Nur are travelling toward the light together.

const UI = preload("res://scripts/UI.gd")

const LINES := [
	"I'm here with you.",
	"We don't have to hurry.",
	"Look... the light is getting closer.",
	"Every breath brings us nearer.",
	"We'll reach the light together.",
	"Thank you for staying with me.",
]

var main
var ui_nodes: Array = []
var back_btn: Button
var msg: Label
var elapsed: float = 0.0
var ui_alpha_t: float = 0.0
var chime_t: float = 20.0
var line_i: int = 0
var line_t: float = 4.0
var strokes: Array = []
var current: Line2D = null
var touching: bool = false
var finger: Vector2 = Vector2.ZERO
var rest: Vector2 = Vector2.ZERO
var motes: CPUParticles2D
var _beside_t: float = 0.0


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	rest = Vector2(v.x * 0.5, v.y * 0.62)
	main.light.go_to(rest)
	main.light.size_mul = 1.0
	main.light.wander = true
	main.light.wander_radius = 40.0
	main.light.wander_speed = 0.45
	main.light.breathe_speed = 0.55
	main.light.stiffness = 3.5
	main.light.damping = 3.0
	main.light.set_base("love")
	main.audio.pad_db = -17.0
	main.audio.pad2_db = -26.0
	main.sky_calm_target = 1.0
	main.sky_intensity = 0.9
	main.sky_hope_target = 0.25

	motes = CPUParticles2D.new()
	motes.amount = 26
	motes.lifetime = 14.0
	motes.preprocess = 14.0
	motes.texture = UI.soft_tex(32, 0.3, false)
	motes.material = UI.add_material()
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(v.x * 0.6, 10.0)
	motes.position = Vector2(v.x * 0.5, -20.0)
	motes.direction = Vector2(0, 1)
	motes.spread = 8.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 60.0
	motes.initial_velocity_max = 110.0
	motes.scale_amount_min = 0.2
	motes.scale_amount_max = 0.5
	motes.color = Color(0.7, 0.85, 1.0, 0.35)
	add_child(motes)
	move_child(motes, 0)

	back_btn = main.back_button(self)
	ui_nodes.append(back_btn)
	msg = UI.label("", 32, Color(0.88, 0.94, 1.0))
	add_child(msg)
	UI.place(msg, 0.0, 0.80, 1.0, 0.80, 50.0, -60.0, -50.0, 60.0)
	msg.modulate.a = 0.0


func _say(text: String) -> void:
	msg.text = text
	var tw := create_tween()
	tw.tween_property(msg, "modulate:a", 0.9, 2.0)
	tw.tween_interval(5.0)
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
	main.light.look(pos)
	main.haptic(6, 0.15)


func t_up() -> void:
	touching = false
	current = null
	rest = Vector2(clampf(finger.x, 140.0, main.vs().x - 140.0), clampf(finger.y, main.vs().y * 0.45, main.vs().y * 0.75))


func t_move(pos: Vector2) -> void:
	if not touching:
		return
	finger = pos
	main.light.look(pos)
	if current != null and is_instance_valid(current):
		var n: int = current.get_point_count()
		if n == 0 or current.get_point_position(n - 1).distance_to(pos) > 5.0:
			current.add_point(pos)
			if current.get_point_count() > 140:
				current.remove_point(0)


func _new_stroke(p: Vector2) -> void:
	var l := Line2D.new()
	l.width = 6.0
	l.material = UI.add_material()
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.4)])
	l.gradient = g
	var td: Dictionary = main.theme_data()
	l.modulate = Color(td["aura"], 1.0)
	l.add_point(p)
	add_child(l)
	move_child(l, 1)
	current = l
	strokes.append({"line": l, "age": 0.0})


func _process(delta: float) -> void:
	elapsed += delta
	ui_alpha_t += delta
	back_btn.modulate.a = move_toward(back_btn.modulate.a, 0.8 if ui_alpha_t < 4.0 else 0.14, delta * 1.5)
	# hope grows slowly the longer you stay (full after about 8 minutes)
	main.sky_hope_target = clampf(0.25 + elapsed / 480.0 * 0.75, 0.0, 1.0)
	motes.speed_scale = 0.6 + 0.4 * main.sky_hope
	var lt = main.light
	if touching:
		# Nur stays close beside your finger, never under it
		lt.wander = false
		var side_off := Vector2(110.0 if finger.x < main.vs().x * 0.5 else -110.0, -60.0)
		lt.target = lt.target.lerp(finger + side_off, 1.0 - exp(-3.0 * delta))
		_beside_t += delta
		if _beside_t > 2.5:
			_beside_t = 0.0
			lt.pulse(0.15)
			main.haptic(8, 0.12)
	else:
		lt.wander = true
		lt.wander_center = rest
		lt.look(Vector2(main.vs().x * 0.5, 0.0))
	lt.warmth = clampf(main.sky_hope * 0.6, 0.0, 0.6)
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
		chime_t = randf_range(20.0, 36.0)
		if randf() < 0.5:
			main.audio.fx("chimes", -24.0)
		else:
			main.audio.note(randi_range(0, 5), -22.0)
		lt.pulse(0.2)
	line_t -= delta
	if line_t <= 0.0 and line_i < LINES.size():
		_say(LINES[line_i])
		line_i += 1
		line_t = 70.0 if line_i < 3 else 110.0


func on_back() -> bool:
	return false


func on_exit() -> void:
	main.sky_calm_target = 0.0
	main.sky_intensity = 1.0
	main.sky_hope_target = 0.0
	main.profile["quiet_min"] = float(main.profile.get("quiet_min", 0.0)) + elapsed / 60.0
	main.save_profile()
	if elapsed >= 60.0:
		var mins: int = int(round(elapsed / 60.0))
		main.toast_msg("You stayed with Nur for %d minute%s. Thank you." % [mins, "" if mins == 1 else "s"], 3.0)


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
	line_t = 0.0
	elapsed = 300.0
	await main.wait(0.5)
