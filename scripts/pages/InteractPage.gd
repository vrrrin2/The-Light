extends Control
## Play: your Light reacts to every gesture with its own emotion, motion, glow, sound and vibration.

const UI = preload("res://scripts/UI.gd")

const GESTURES := [
	["Tap", "{fire} giggles"],
	["Double tap", "A happy sparkle"],
	["Stroke", "{fire} glows warm and closes its eyes"],
	["Hold", "Feel {fire}'s heartbeat - it feels safe"],
	["Drag", "Carry {fire} around"],
	["Flick", "{fire} flies - catch it when it slows"],
	["Circle", "Draw a circle around {fire} - it dances"],
	["Two fingers", "Breathe together"],
	["Tap the dark", "Make soft music"],
	["Tap fast", "{fire} gets shy and runs away"],
	["Shake the phone", "{fire} wobbles, then finds its calm"],
	["Leave it", "{fire} falls asleep - wake it gently"],
]

var main
var ui_nodes: Array = []
var hint_label: Label
var mood_label: Label
var breath_label: Label
var touches: Dictionary = {}
var primary: int = -1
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
var _tap_pending: float = -1.0


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	home = Vector2(v.x * 0.5, v.y * 0.5)
	affection = float(main.profile.get("affection", 0.0))
	playful = float(main.profile.get("playful", 0.0))
	main.light.go_to(home)
	main.light.size_mul = 1.3
	main.light.wander = true
	main.light.wander_radius = 100.0 + clampf(playful * 4.0, 0.0, 100.0)
	main.light.wander_speed = 0.8 + clampf(playful * 0.02, 0.0, 0.6)
	main.light.stiffness = 6.0
	main.light.damping = 3.8
	main.light.set_base("happy" if affection > 10.0 else "curious")
	main.audio.pad_db = -11.0
	ui_nodes.append(main.back_button(self))
	var help: Button = main.icon_button("help", 84.0)
	add_child(help)
	UI.place(help, 1.0, 0.0, 1.0, 0.0, -112.0, 44.0, -28.0, 128.0)
	help.pressed.connect(_show_guide)
	ui_nodes.append(help)
	main.title_label(self, main.t("Play with {fire}"))
	mood_label = UI.label("", 23, UI.C_ACCENT)
	add_child(mood_label)
	UI.place(mood_label, 0.0, 0.0, 1.0, 0.0, 130.0, 124.0, -130.0, 166.0)
	hint_label = UI.label(main.t("Tap ? to see all gestures"), 22, UI.C_FAINT)
	add_child(hint_label)
	UI.place(hint_label, 0.0, 1.0, 1.0, 1.0, 40.0, -130.0, -40.0, -60.0)
	breath_label = UI.label("", 38, UI.C_TEXT)
	add_child(breath_label)
	UI.place(breath_label, 0.0, 0.80, 1.0, 0.80, 40.0, -40.0, -40.0, 40.0)
	breath_label.modulate.a = 0.0
	_mood("Curious" if affection < 10.0 else "Happy")
	if not bool(main.profile.get("guide_seen", false)):
		main.profile["guide_seen"] = true
		main.save_profile()
		_show_guide()


func _show_guide() -> void:
	main.guide(main.t("How to play with {fire}"), GESTURES)


func on_exit() -> void:
	main.profile["affection"] = affection
	main.profile["playful"] = playful
	main.save_profile()


func on_back() -> bool:
	return false


func _mood(m: String) -> void:
	var txt: String = main.t(m)
	if mood_label.text == txt:
		return
	mood_t = 0.0
	mood_label.text = txt
	mood_label.modulate.a = 0.0
	create_tween().tween_property(mood_label, "modulate:a", 1.0, 0.5)


func _hint(text: String) -> void:
	hint_label.text = main.t(text)
	hint_label.modulate.a = 0.0
	create_tween().tween_property(hint_label, "modulate:a", 1.0, 0.5)


## One reaction = emotion + motion + glow + sound + haptic, always together.
func _react(expr: String, dur: float, sfx: String, vol: float, hap: String, pulse: float = 0.0, mood: String = "") -> void:
	var lt = main.light
	lt.set_expr(expr, dur)
	if pulse > 0.0:
		lt.pulse(pulse)
	if sfx != "":
		main.audio.fx(sfx, vol)
	if hap != "":
		main.haptic_named(hap)
	if mood != "":
		_mood(mood)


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
	var dist: float = pos.distance_to(lt.position)
	on_light = dist < lt.hit_radius()
	if lt.free_mode and dist < lt.hit_radius() * 1.8:
		lt.free_mode = false
		lt.vel = Vector2.ZERO
		main.audio.chord(4, -8.0)
		_react("giggle", 1.5, "giggle", -6.0, "catch", 0.6, "Delighted")
		_hint("You caught {fire}!")
		affection += 1.0
		on_light = true
		return
	if asleep:
		_wake(on_light)
		return
	if not on_light:
		var v: Vector2 = main.vs()
		var ni: int = clampi(int((1.0 - pos.y / v.y) * 10.0), 0, 9)
		main.audio.note(ni, -9.0)
		main.ripple(pos, Color(0.7, 0.9, 1.0), 110.0, 1.5, 2.0)
		main.haptic(22, 0.35)
		lt.set_expr("curious", 0.8)
		last_angle = (pos - lt.position).angle()
		circle_ready = dist > 80.0 and dist < 420.0


func _drag(pos: Vector2) -> void:
	moved += pos.distance_to(last_pos)
	var lt = main.light
	if on_light and moved > 18.0 and not dragging:
		dragging = true
		_react("happy", 0.6, "coo", -9.0, "soft", 0.2, "Carried")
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
			_react("surprised", 1.2, "whee", -5.0, "fly", 0.3, "Wheee!")
			_hint("Catch {fire} when it slows down!")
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
		_tap_pending = -1.0
		var away := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		lt.fling(away * 1200.0)
		_react("shy", 2.5, "shy", -6.0, "fly", 0.0, "Shy")
		_hint("Too fast! {fire} got shy and ran away. Catch it gently.")
		playful += 1.0
	elif now - last_tap < 0.32:
		_tap_pending = -1.0
		lt.burst(14)
		main.ripple(lt.position, Color(0.85, 0.95, 1.0), 170.0, 1.2, 2.0)
		_react("happy", 1.6, "sparkle", -6.0, "happy", 0.4, "Sparkling")
		playful += 0.5
	else:
		_tap_pending = 0.33
	last_tap = now


func _single_tap() -> void:
	_react("giggle", 0.9, "giggle", -6.0, "giggle", 0.45, "Giggly")
	affection += 0.3


func _start_orbit(pos: Vector2) -> void:
	orbit_t = 3.6
	orbit_center = pos
	orbit_ang = (main.light.position - pos).angle()
	circle_acc = 0.0
	for k in range(4):
		get_tree().create_timer(0.12 * float(k)).timeout.connect(Callable(main.audio, "note").bind(3 + k * 2, -9.0))
	_react("playful", 3.6, "sparkle", -8.0, "", 0.3, "Joyful")
	main.haptic_seq([[0.0, 25, 0.45], [0.12, 25, 0.55], [0.24, 25, 0.65], [0.36, 45, 0.8]])
	_hint("{fire} is dancing around you")
	playful += 0.5


func _wake(gentle: bool) -> void:
	var lt = main.light
	asleep = false
	lt.asleep_amt = 0.0
	lt.target_brightness = 1.0
	lt.breathe_speed = 1.0
	lt.wander_radius = 100.0
	lt.size_mul = 1.3
	lt.set_base("happy" if affection > 10.0 else "curious")
	if gentle:
		_react("encouraged", 1.5, "wake", -6.0, "happy", 0.4, "Awake")
		_hint("Good morning, little light")
		affection += 0.5
	else:
		lt.fling(Vector2(randf_range(-1.0, 1.0), -1.0).normalized() * 800.0)
		_react("surprised", 1.5, "surprise", -5.0, "fly", 0.0, "Startled")
		_hint("Oops, you startled {fire}!")


func _process(delta: float) -> void:
	now += delta
	mood_t += delta
	var lt = main.light
	if _tap_pending > 0.0:
		_tap_pending -= delta
		if _tap_pending <= 0.0:
			_tap_pending = -1.0
			_single_tap()
	var touching: bool = primary != -1
	if not touching and touches.size() == 0:
		idle += delta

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
		lt.size_mul = lerpf(1.0, 1.7, e) if inhale else lerpf(1.7, 1.0, e)
		lt.set_base("love")
		var phase: int = 0 if inhale else 1
		if phase != two_phase:
			two_phase = phase
			breath_label.text = main.t("Breathe in...") if inhale else main.t("Breathe out...")
			main.audio.fx("bowl", -9.0, 1.0 if inhale else 0.85)
		two_pulse -= delta
		if two_pulse <= 0.0:
			if inhale:
				two_pulse = lerpf(0.6, 0.25, f)
				main.haptic(int(lerpf(30.0, 70.0, f)), lerpf(0.4, 0.9, f))
			else:
				two_pulse = lerpf(0.25, 0.8, f)
				main.haptic(int(lerpf(70.0, 25.0, f)), lerpf(0.9, 0.3, f))
		breath_label.modulate.a = minf(1.0, breath_label.modulate.a + delta * 2.0)
		affection += delta * 0.1
		_mood("Calm")
		return
	else:
		if two_t > 0.0:
			lt.set_base("happy" if affection > 10.0 else "curious")
			lt.size_mul = 1.3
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
					stroke_t = 0.9
					main.audio.fx("purr", -8.0)
					main.haptic(25, 0.4)
				_mood("Loved")
		elif held > 0.4:
			lt.stiffness = 10.0
			lt.target = last_pos
			lt.breathe_speed = 0.6
			lt.set_expr("love", 0.5)
			heart_t -= delta
			if heart_t <= 0.0:
				heart_t = 1.0
				main.audio.fx("heart", -6.0, 1.0)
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
		lt.breathe_speed = 0.45 if asleep else 1.0
		if not asleep:
			lt.stiffness = 6.0
			lt.wander = true
			lt.wander_center = home

	if not asleep and idle > 25.0:
		asleep = true
		lt.target_brightness = 0.6
		lt.asleep_amt = 1.0
		lt.wander_radius = 20.0
		lt.size_mul = 1.1
		lt.set_base("sleepy")
		lt.set_expr("sleepy", 0.1)
		main.audio.fx("yawn", -8.0)
		_hint("Shh... {fire} is sleeping. Touch it gently.")
		_mood("Sleepy")
	if not asleep and mood_t > 6.0:
		lt.set_base("happy" if affection > 10.0 else "curious")
		_mood("Happy" if affection > 10.0 else "Curious")


func autotest() -> void:
	main.close_dialog()
	var lp: Vector2 = main.light.position
	t_down(lp, 0)
	await main.wait(0.05)
	t_up(lp, 0)
	await main.wait(0.5)
	t_down(Vector2(200, 900), 0)
	t_down(Vector2(500, 900), 1)
	await main.wait(0.6)
	t_up(Vector2(200, 900), 0)
	t_up(Vector2(500, 900), 1)
	idle = 30.0
	await main.wait(0.2)
