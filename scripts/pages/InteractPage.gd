extends Control
## Play with Nur: Nur reacts to how you touch it. A gesture guide shows on the first visit and via "?".

const UI = preload("res://scripts/UI.gd")

const GESTURES := [
	["Tap", "Nur giggles"],
	["Double tap", "A happy sparkle"],
	["Stroke", "Nur glows warm and closes its eyes"],
	["Hold", "Feel Nur's heartbeat - it feels safe"],
	["Drag", "Carry Nur around"],
	["Flick", "Nur flies - catch it when it slows"],
	["Circle", "Draw a circle around Nur - it dances"],
	["Two fingers", "Breathe together"],
	["Tap the dark", "Make soft music"],
	["Tap fast", "Nur gets shy and runs away"],
	["Leave it", "Nur falls asleep - wake it gently"],
]

var main
var ui_nodes: Array = []
var hint_label: Label
var mood_label: Label
var breath_label: Label

var touches: Dictionary = {}
var primary: int = -1
var down_pos: Vector2 = Vector2.ZERO
var last_pos: Vector2 = Vector2.ZERO
var down_time: float = 0.0
var on_light: bool = false
var dragging: bool = false
var moved: float = 0.0
var samples: Array = []
var tap_times: Array = []
var last_tap: float = -10.0
var now: float = 0.0
var idle: float = 0.0
var asleep: bool = false
var stroke_t: float = 0.0
var heart_t: float = 0.0
var circle_acc: float = 0.0
var last_angle: float = 0.0
var circle_ready: bool = false
var orbit_t: float = 0.0
var orbit_center: Vector2 = Vector2.ZERO
var orbit_ang: float = 0.0
var two_t: float = 0.0
var two_phase: int = -1
var two_pulse: float = 0.0
var home: Vector2 = Vector2.ZERO
var mood_t: float = 0.0
var affection: float = 0.0
var playful: float = 0.0


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	home = Vector2(v.x * 0.5, v.y * 0.5)
	affection = float(main.profile.get("affection", 0.0))
	playful = float(main.profile.get("playful", 0.0))
	main.light.go_to(home)
	main.light.size_mul = 1.15
	main.light.wander = true
	main.light.wander_radius = 110.0 + clampf(playful * 4.0, 0.0, 100.0)
	main.light.wander_speed = 0.8 + clampf(playful * 0.02, 0.0, 0.6)
	main.light.stiffness = 6.0
	main.light.damping = 3.8
	main.light.set_base("happy" if affection > 10.0 else "calm")
	main.audio.pad_db = -18.0
	ui_nodes.append(main.back_button(self))
	var help: Button = main.icon_button("help", 84.0)
	add_child(help)
	UI.place(help, 1.0, 0.0, 1.0, 0.0, -112.0, 44.0, -28.0, 128.0)
	help.pressed.connect(_show_guide)
	ui_nodes.append(help)

	var title: Label = UI.label("Play with Nur", 36, UI.C_TEXT)
	add_child(title)
	UI.place(title, 0.2, 0.0, 0.8, 0.0, 0.0, 50.0, 0.0, 122.0)
	mood_label = UI.label("", 24, UI.C_ACCENT)
	add_child(mood_label)
	UI.place(mood_label, 0.2, 0.0, 0.8, 0.0, 0.0, 120.0, 0.0, 160.0)
	hint_label = UI.label("Tap  ?  to see all gestures", 24, UI.C_FAINT)
	add_child(hint_label)
	UI.place(hint_label, 0.0, 1.0, 1.0, 1.0, 40.0, -120.0, -40.0, -64.0)
	breath_label = UI.label("", 40, UI.C_TEXT)
	add_child(breath_label)
	UI.place(breath_label, 0.0, 0.78, 1.0, 0.78, 40.0, -40.0, -40.0, 40.0)
	breath_label.modulate.a = 0.0
	_mood("Curious" if affection < 10.0 else "Happy")
	if not bool(main.profile.get("guide_seen", false)):
		main.profile["guide_seen"] = true
		main.save_profile()
		_show_guide()


func _show_guide() -> void:
	main.guide("How to play with Nur", GESTURES)


func on_exit() -> void:
	main.profile["affection"] = affection
	main.profile["playful"] = playful
	main.save_profile()


func on_back() -> bool:
	return false


func _mood(m: String) -> void:
	if mood_label.text == m:
		return
	mood_t = 0.0
	mood_label.text = m
	mood_label.modulate.a = 0.0
	create_tween().tween_property(mood_label, "modulate:a", 1.0, 0.5)


func _hint(text: String) -> void:
	hint_label.text = text
	hint_label.modulate.a = 0.0
	create_tween().tween_property(hint_label, "modulate:a", 1.0, 0.5)


# ------------------------------------------------------------------ input
func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed:
			if main.over_ui(e.position, ui_nodes):
				return
			t_down(e.position, e.index)
		else:
			t_up(e.position, e.index)
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		t_move(d.position, d.index)


func t_down(pos: Vector2, index: int) -> void:
	touches[index] = pos
	if primary == -1:
		primary = index
		_press(pos)


func t_up(pos: Vector2, index: int) -> void:
	touches.erase(index)
	if index == primary:
		_release(pos)
		primary = -1


func t_move(pos: Vector2, index: int) -> void:
	if touches.has(index):
		touches[index] = pos
		if index == primary:
			_drag(pos)


func _press(pos: Vector2) -> void:
	idle = 0.0
	down_pos = pos
	last_pos = pos
	down_time = now
	moved = 0.0
	dragging = false
	samples.clear()
	samples.append([pos, now])
	circle_acc = 0.0
	circle_ready = false
	heart_t = 0.35
	var lt = main.light
	lt.look(pos)
	var dist: float = pos.distance_to(lt.position)
	on_light = dist < lt.hit_radius()
	if lt.free_mode and dist < lt.hit_radius() * 1.7:
		lt.free_mode = false
		lt.vel = Vector2.ZERO
		lt.pulse(0.6)
		lt.set_expr("giggle", 1.5)
		main.audio.chord(4, -12.0)
		main.haptic_named("catch")
		_hint("You caught Nur!")
		_mood("Delighted")
		affection += 1.0
		on_light = true
		return
	if asleep:
		_wake(on_light)
		return
	if not on_light:
		var v: Vector2 = main.vs()
		var ni: int = clampi(int((1.0 - pos.y / v.y) * 10.0), 0, 9)
		main.audio.note(ni, -14.0, (pos.x / v.x - 0.5) * 1.2)
		main.ripple(pos, Color(0.7, 0.9, 1.0), 110.0, 1.5, 2.0)
		main.haptic(8, 0.2)
		last_angle = (pos - lt.position).angle()
		circle_ready = dist > 80.0 and dist < 420.0


func _drag(pos: Vector2) -> void:
	moved += pos.distance_to(last_pos)
	var lt = main.light
	lt.look(pos)
	if on_light and moved > 18.0:
		dragging = true
	if not on_light and circle_ready and orbit_t <= 0.0:
		var ang: float = (pos - lt.position).angle()
		circle_acc += wrapf(ang - last_angle, -PI, PI)
		last_angle = ang
		if absf(circle_acc) > TAU * 1.05:
			_start_orbit(pos)
	last_pos = pos
	samples.append([pos, now])
	while samples.size() > 8:
		samples.pop_front()


func _release(pos: Vector2) -> void:
	var dur: float = now - down_time
	var lt = main.light
	if on_light and not dragging and dur < 0.3:
		_tap_light()
	elif on_light and dragging:
		var rv: Vector2 = _release_velocity()
		if rv.length() > 900.0:
			lt.fling(rv.limit_length(2400.0) * 0.85)
			lt.set_expr("surprised", 1.2)
			main.audio.fx("whoosh", -12.0, 1.0)
			main.haptic_named("fly")
			_hint("Catch Nur when it slows down!")
			_mood("Wheee!")
			playful += 1.0
	on_light = false
	dragging = false
	last_pos = pos
	idle = 0.0


func _release_velocity() -> Vector2:
	if samples.size() < 2:
		return Vector2.ZERO
	var a: Array = samples[0]
	var b: Array = samples[samples.size() - 1]
	var dt: float = float(b[1]) - float(a[1])
	if dt <= 0.001:
		return Vector2.ZERO
	var pa: Vector2 = a[0]
	var pb: Vector2 = b[0]
	return (pb - pa) / dt


func _tap_light() -> void:
	var lt = main.light
	tap_times.append(now)
	while tap_times.size() > 0 and now - float(tap_times[0]) > 1.2:
		tap_times.pop_front()
	if tap_times.size() >= 5:
		tap_times.clear()
		var away := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		lt.set_expr("shy", 2.5)
		lt.fling(away * 1300.0)
		main.audio.note(7, -13.0)
		main.haptic_named("fly")
		_hint("Too fast! Nur got shy and ran away. Catch it gently.")
		_mood("Shy")
		playful += 1.0
	elif now - last_tap < 0.32:
		lt.set_expr("happy", 1.6)
		lt.burst(14)
		main.audio.fx("chimes", -15.0)
		main.haptic_named("happy")
		main.ripple(lt.position, Color(0.85, 0.95, 1.0), 170.0, 1.2, 2.0)
		playful += 0.5
		_mood("Sparkling")
	else:
		lt.set_expr("giggle", 0.9)
		lt.pulse(0.45)
		main.audio.note(randi_range(4, 8), -13.0)
		main.haptic_named("giggle")
		affection += 0.3
		_mood("Giggly")
	last_tap = now


func _start_orbit(pos: Vector2) -> void:
	orbit_t = 3.6
	orbit_center = pos
	orbit_ang = (main.light.position - pos).angle()
	circle_acc = 0.0
	main.light.set_expr("giggle", 3.6)
	for k in range(4):
		get_tree().create_timer(0.12 * float(k)).timeout.connect(Callable(main.audio, "note").bind(3 + k * 2, -14.0))
	main.haptic_seq([[0.0, 10, 0.3], [0.12, 10, 0.35], [0.24, 10, 0.4], [0.36, 18, 0.5]])
	_hint("Nur is dancing around you")
	_mood("Joyful")
	playful += 0.5


func _wake(gentle: bool) -> void:
	var lt = main.light
	asleep = false
	lt.target_brightness = 1.0
	lt.breathe_speed = 1.0
	lt.wander_radius = 110.0
	lt.size_mul = 1.15
	if gentle:
		lt.set_expr("happy", 1.5)
		lt.pulse(0.4)
		main.audio.fx("bowl", -18.0, 1.3)
		main.haptic_named("happy")
		_hint("Good morning, little light")
		_mood("Awake")
		affection += 0.5
	else:
		lt.set_expr("surprised", 1.5)
		lt.fling(Vector2(randf_range(-1.0, 1.0), -1.0).normalized() * 800.0)
		main.audio.note(8, -13.0)
		main.haptic_named("fly")
		_hint("Oops, you startled Nur!")
		_mood("Startled")


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	now += delta
	mood_t += delta
	var lt = main.light
	var touching: bool = primary != -1
	if not touching and touches.size() == 0:
		idle += delta

	# two fingers: breathe together (5s in, 5s out) with haptic breathing
	if touches.size() >= 2:
		two_t += delta
		var keys: Array = touches.keys()
		var p1: Vector2 = touches[keys[0]]
		var p2: Vector2 = touches[keys[1]]
		lt.wander = false
		lt.target = (p1 + p2) * 0.5
		var ph: float = fmod(two_t, 10.0)
		var inhale: bool = ph < 5.0
		var f: float = ph / 5.0 if inhale else (ph - 5.0) / 5.0
		var e: float = 0.5 - 0.5 * cos(f * PI)
		lt.size_mul = lerpf(0.9, 1.6, e) if inhale else lerpf(1.6, 0.9, e)
		lt.set_base("love")
		var phase: int = 0 if inhale else 1
		if phase != two_phase:
			two_phase = phase
			breath_label.text = "Breathe in..." if inhale else "Breathe out..."
			main.audio.fx("bowl", -18.0, 1.0 if inhale else 0.85)
		two_pulse -= delta
		if two_pulse <= 0.0:
			if inhale:
				two_pulse = lerpf(0.7, 0.25, f)
				main.haptic(10, lerpf(0.2, 0.6, f))
			else:
				two_pulse = lerpf(0.3, 0.9, f)
				main.haptic(10, lerpf(0.5, 0.1, f))
		breath_label.modulate.a = minf(1.0, breath_label.modulate.a + delta * 2.0)
		affection += delta * 0.1
		_mood("Calm")
		return
	else:
		if two_t > 0.0:
			lt.set_base("happy" if affection > 10.0 else "calm")
			lt.size_mul = 1.15
		two_t = 0.0
		two_phase = -1
		breath_label.modulate.a = maxf(0.0, breath_label.modulate.a - delta * 2.0)

	if orbit_t > 0.0:
		orbit_t -= delta
		if touching and not on_light:
			orbit_center = orbit_center.lerp(last_pos, 1.0 - exp(-6.0 * delta))
		orbit_ang += delta * 3.0
		lt.wander = false
		lt.stiffness = 20.0
		lt.target = orbit_center + Vector2(cos(orbit_ang), sin(orbit_ang)) * 150.0
		if orbit_t <= 0.0:
			lt.stiffness = 6.0
			lt.wander = true
		return

	if touching and on_light and not lt.free_mode:
		lt.wander = false
		var held: float = now - down_time
		if dragging:
			lt.stiffness = 24.0
			lt.target = last_pos
			var spd: float = _release_velocity().length()
			if spd > 60.0 and spd < 1000.0:
				stroke_t -= delta
				affection += delta * 0.8
				lt.warmth = clampf(affection / 60.0, 0.0, 1.0)
				lt.set_expr("love", 0.6)
				if stroke_t <= 0.0:
					stroke_t = 0.5
					main.audio.note(randi_range(0, 4), -17.0)
					main.haptic(8, 0.22)
				_mood("Loved")
		elif held > 0.4:
			lt.stiffness = 10.0
			lt.target = last_pos
			lt.breathe_speed = 0.6
			lt.set_expr("love", 0.5)
			heart_t -= delta
			if heart_t <= 0.0:
				heart_t = 1.0
				main.audio.fx("heart", -15.0, 1.0)
				main.haptic_named("heart")
				lt.pulse(0.3)
				affection += 0.4
			_mood("Safe")
	elif touching and not on_light:
		lt.wander = false
		lt.stiffness = 4.0
		var lean: float = 0.18 + 0.35 * clampf(affection / 60.0, 0.0, 1.0)
		if last_pos.distance_to(lt.position) < 340.0:
			lt.target = home + (last_pos - home) * lean
	else:
		lt.look_active = false
		lt.breathe_speed = 0.45 if asleep else 1.0
		if not asleep:
			lt.stiffness = 6.0
			lt.wander = true
			lt.wander_center = home

	if not asleep and idle > 25.0:
		asleep = true
		lt.target_brightness = 0.6
		lt.wander_radius = 20.0
		lt.size_mul = 0.95
		lt.set_base("sleepy")
		lt.set_expr("sleepy", 0.1)
		_hint("Shh... Nur is sleeping. Touch it gently.")
		_mood("Sleepy")
	if not asleep and mood_t > 6.0:
		lt.set_base("happy" if affection > 10.0 else "calm")
		_mood("Happy" if affection > 10.0 else "Curious")


# ------------------------------------------------------------------ autotest
func autotest() -> void:
	main.close_dialog()
	var lp: Vector2 = main.light.position
	t_down(lp, 0)
	await main.wait(0.05)
	t_up(lp, 0)
	await main.wait(0.1)
	for k in range(5):
		lp = main.light.position
		t_down(lp, 0)
		await main.wait(0.03)
		t_up(lp, 0)
		await main.wait(0.05)
	await main.wait(0.3)
	if main.light.free_mode:
		t_down(main.light.position, 0)
		t_up(main.light.position, 0)
	await main.wait(0.6)
	lp = main.light.position
	t_down(lp, 0)
	var p: Vector2 = lp
	for k in range(10):
		await main.wait(0.03)
		p = p + Vector2(60, 0)
		t_move(p, 0)
	t_up(p, 0)
	await main.wait(0.5)
	lp = main.light.position
	t_down(lp, 0)
	await main.wait(1.3)
	t_up(lp, 0)
	await main.wait(0.6)
	var c: Vector2 = main.light.position
	t_down(c + Vector2(220, 0), 0)
	for k in range(40):
		await main.wait(0.016)
		var a: float = TAU * 1.3 * float(k) / 39.0
		t_move(c + Vector2(cos(a), sin(a)) * 220.0, 0)
	t_up(c + Vector2(220, 0), 0)
	await main.wait(0.4)
	t_down(Vector2(80, 300), 0)
	t_up(Vector2(80, 300), 0)
	t_down(Vector2(200, 900), 0)
	t_down(Vector2(500, 900), 1)
	await main.wait(0.6)
	t_up(Vector2(200, 900), 0)
	t_up(Vector2(500, 900), 1)
	orbit_t = 0.0
	idle = 30.0
	await main.wait(0.1)
	if not asleep:
		push_error("AUTOTEST interact: did not fall asleep")
	t_down(main.light.position, 0)
	t_up(main.light.position, 0)
	await main.wait(0.3)
