extends Control
## Quiet Together: no goals. Your fire stays beside you while a dawn of hope slowly rises.
## Light a lantern for a wish or worry, add a gratitude star, or set a sleep timer.

const UI = preload("res://scripts/UI.gd")
const Words = preload("res://scripts/Words.gd")

var main
var ui_nodes: Array = []
var back_btn: Button
var tools: HBoxContainer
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
var sky_fx: Node2D
var lanterns: Array = []
var sleep_left: float = -1.0
var sleep_total: float = 0.0
var _beside_t: float = 0.0
var _t: float = 0.0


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
	main.audio.pad_db = -9.0
	main.audio.pad2_db = -18.0
	main.sky_calm_target = 1.0
	main.sky_intensity = 0.9
	main.sky_hope_target = 0.25

	sky_fx = Node2D.new()
	add_child(sky_fx)
	sky_fx.draw.connect(_draw_sky)

	motes = CPUParticles2D.new()
	motes.amount = 24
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
	motes.color = Color(0.7, 0.85, 1.0, 0.3)
	add_child(motes)

	back_btn = main.back_button(self)
	ui_nodes.append(back_btn)
	msg = UI.label("", 30, Color(0.88, 0.94, 1.0))
	add_child(msg)
	UI.place(msg, 0.0, 0.80, 1.0, 0.80, 50.0, -70.0, -50.0, 40.0)
	msg.modulate.a = 0.0

	tools = HBoxContainer.new()
	add_child(tools)
	UI.place(tools, 0.0, 1.0, 1.0, 1.0, 40.0, -124.0, -40.0, -40.0)
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_theme_constant_override("separation", 36)
	var b1: Button = main.icon_button("lantern", 80.0)
	var b2: Button = main.icon_button("star", 80.0)
	var b3: Button = main.icon_button("moon", 80.0)
	tools.add_child(b1)
	tools.add_child(b2)
	tools.add_child(b3)
	b1.pressed.connect(_lantern_prompt)
	b2.pressed.connect(_star_prompt)
	b3.pressed.connect(_sleep_menu)
	ui_nodes.append(tools)


func _say(text: String) -> void:
	msg.text = text
	var tw := create_tween()
	tw.tween_property(msg, "modulate:a", 0.9, 2.0)
	tw.tween_interval(5.0)
	tw.tween_property(msg, "modulate:a", 0.0, 2.5)


# ------------------------------------------------------------------ lantern, stars, sleep
func _lantern_prompt() -> void:
	main.prompt(main.t("Light a lantern"), main.t("Write a wish or a worry. Then let it go."), main.t("My wish..."), main.t("Let it go"), _release_lantern, 80)


func _release_lantern(text: String) -> void:
	var v: Vector2 = main.vs()
	lanterns.append({"pos": Vector2(main.light.position.x, main.light.position.y - 60.0), "text": text, "t": 0.0, "sway": randf() * 6.0})
	main.audio.fx("chimes", -6.0)
	main.audio.fx("whoosh", -10.0, 0.8)
	main.haptic_seq([[0.0, 40, 0.5], [0.3, 30, 0.35], [0.6, 25, 0.25]])
	main.light.set_expr("love", 3.0)
	main.light.look(Vector2(v.x * 0.5, 0.0), 4.0)
	_say(main.line(Words.LANTERN_DONE))
	main.journal_add("lantern", 1.0)


func _star_prompt() -> void:
	if str(main.profile.get("star_day", "")) == main.today():
		main.toast_msg(main.t("You added today's star. Come back tomorrow."))
		return
	main.prompt(main.t("A gratitude star"), main.t("One thing you're thankful for today."), main.t("I'm thankful for..."), main.t("Add star"), _add_star, 80)


func _add_star(text: String) -> void:
	var stars: Array = main.profile.get("stars", [])
	stars.append({"text": text, "date": main.today(), "x": randf_range(0.08, 0.92), "y": randf_range(0.10, 0.45)})
	main.profile["stars"] = stars
	main.profile["star_day"] = main.today()
	main.save_profile()
	main.audio.chord(4, -7.0)
	main.haptic_named("happy")
	main.light.set_expr("happy", 2.0)
	main.toast_msg("%s  ·  %d %s" % [main.t("A new star is shining"), stars.size(), main.t("stars")])


func _sleep_menu() -> void:
	var box: VBoxContainer = main._dialog_shell(main.t("Sleep timer"), main.t("Sound and light will slowly fade, and {fire} will fall asleep with you."))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	for mins in [10, 20, 30]:
		var mm: int = mins
		var b: Button = main.pill("%d %s" % [mm, main.t("min")], 26, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		b.pressed.connect(func() -> void:
			main.close_dialog()
			sleep_total = float(mm) * 60.0
			sleep_left = sleep_total
			main.toast_msg(main.t("Sleep timer on. Goodnight."))
		)
	var off: Button = main.pill(main.t("Off"), 26, false)
	box.add_child(off)
	off.pressed.connect(func() -> void:
		main.close_dialog()
		sleep_left = -1.0
		main.audio.muted_all = 0.0
		main.light.target_brightness = 1.0
		main.sky_intensity = 0.9
	)


func _draw_sky() -> void:
	var v: Vector2 = main.vs()
	var stars: Array = main.profile.get("stars", [])
	for i in range(stars.size()):
		var s: Dictionary = stars[i]
		var p := Vector2(float(s.get("x", 0.5)) * v.x, float(s.get("y", 0.3)) * v.y)
		var tw: float = 0.6 + 0.4 * sin(_t * 1.3 + float(i) * 2.1)
		sky_fx.draw_circle(p, 9.0, Color(1.0, 0.9, 0.65, 0.12 * tw))
		sky_fx.draw_circle(p, 3.2, Color(1.0, 0.95, 0.8, 0.85 * tw))
	for l in lanterns:
		var ld: Dictionary = l
		var lp: Vector2 = ld["pos"]
		var a: float = clampf(1.0 - float(ld["t"]) / 14.0, 0.0, 1.0)
		sky_fx.draw_circle(lp, 46.0, Color(1.0, 0.75, 0.45, 0.10 * a))
		var body := PackedVector2Array([lp + Vector2(-16, -22), lp + Vector2(16, -22), lp + Vector2(22, 18), lp + Vector2(-22, 18)])
		sky_fx.draw_colored_polygon(body, Color(1.0, 0.72, 0.42, 0.75 * a))
		sky_fx.draw_circle(lp + Vector2(0, 6), 7.0, Color(1.0, 0.95, 0.75, 0.9 * a))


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
			if _tap_star(e.position):
				return
			t_down(e.position)
		else:
			t_up()
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == 0:
			t_move(d.position)


func _tap_star(pos: Vector2) -> bool:
	var v: Vector2 = main.vs()
	var stars: Array = main.profile.get("stars", [])
	for s in stars:
		var sd: Dictionary = s
		var p := Vector2(float(sd.get("x", 0.5)) * v.x, float(sd.get("y", 0.3)) * v.y)
		if p.distance_to(pos) < 36.0:
			main.toast_msg("%s  ·  %s" % [str(sd.get("text", "")), str(sd.get("date", ""))], 3.5)
			main.audio.note(7, -10.0)
			main.haptic(25, 0.4)
			return true
	return false


func t_down(pos: Vector2) -> void:
	touching = true
	finger = pos
	_new_stroke(pos)
	main.haptic(20, 0.3)


func t_up() -> void:
	touching = false
	current = null
	var v: Vector2 = main.vs()
	rest = Vector2(clampf(finger.x, 140.0, v.x - 140.0), clampf(finger.y, v.y * 0.45, v.y * 0.72))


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
	_t += delta
	ui_alpha_t += delta
	var ua: float = 0.85 if ui_alpha_t < 5.0 else 0.15
	back_btn.modulate.a = move_toward(back_btn.modulate.a, ua, delta * 1.5)
	tools.modulate.a = move_toward(tools.modulate.a, ua, delta * 1.5)
	main.sky_hope_target = clampf(0.25 + elapsed / 480.0 * 0.75, 0.0, 1.0)
	motes.speed_scale = 0.6 + 0.4 * main.sky_hope
	var lt = main.light
	if touching:
		lt.wander = false
		var side_off := Vector2(110.0 if finger.x < main.vs().x * 0.5 else -110.0, -60.0)
		lt.target = lt.target.lerp(finger + side_off, 1.0 - exp(-3.0 * delta))
		_beside_t += delta
		if _beside_t > 2.5:
			_beside_t = 0.0
			lt.pulse(0.15)
			main.haptic(20, 0.3)
	else:
		lt.wander = true
		lt.wander_center = rest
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
	var k: int = lanterns.size() - 1
	while k >= 0:
		var ld: Dictionary = lanterns[k]
		ld["t"] = float(ld["t"]) + delta
		var lp: Vector2 = ld["pos"]
		ld["pos"] = lp + Vector2(sin(float(ld["t"]) * 0.8 + float(ld["sway"])) * 0.4, -38.0 * delta)
		if float(ld["t"]) > 14.0:
			lanterns.remove_at(k)
		k -= 1
	sky_fx.queue_redraw()
	if sleep_left > 0.0:
		sleep_left -= delta
		var f: float = clampf(1.0 - sleep_left / maxf(1.0, sleep_total), 0.0, 1.0)
		main.audio.muted_all = f
		lt.target_brightness = lerpf(1.0, 0.35, f)
		main.sky_intensity = lerpf(0.9, 0.35, f)
		if f > 0.7:
			lt.set_base("sleepy")
		if sleep_left <= 0.0:
			sleep_left = 0.0
	chime_t -= delta
	if chime_t <= 0.0 and sleep_left < 0.0:
		chime_t = randf_range(20.0, 36.0)
		if randf() < 0.5:
			main.audio.fx("chimes", -14.0)
		else:
			main.audio.note(randi_range(0, 5), -13.0)
		lt.pulse(0.2)
	line_t -= delta
	if line_t <= 0.0:
		var arr: Array = Words.QUIET.get(main.lang(), Words.QUIET["en"])
		if line_i < arr.size():
			_say(str(arr[line_i]))
			line_i += 1
			line_t = 70.0 if line_i < 3 else 110.0
		else:
			line_t = 99999.0


func on_back() -> bool:
	return false


func on_exit() -> void:
	main.sky_calm_target = 0.0
	main.sky_intensity = 1.0
	main.sky_hope_target = 0.0
	main.audio.muted_all = 0.0
	main.profile["quiet_min"] = float(main.profile.get("quiet_min", 0.0)) + elapsed / 60.0
	main.journal_add("q", elapsed / 60.0)
	if elapsed >= 60.0:
		var mins: int = int(round(elapsed / 60.0))
		main.toast_msg("%s %d %s" % [main.t("You stayed with {fire} for"), mins, main.t("min")], 3.0)


func autotest() -> void:
	t_down(Vector2(300, 700))
	t_move(Vector2(340, 740))
	t_up()
	_release_lantern("test")
	_add_star("test")
	await main.wait(0.5)
