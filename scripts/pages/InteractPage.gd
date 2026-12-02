extends Control
## Interact: the light responds to how you touch it - stroke, tap, hold, drag, flick, circle, two fingers.

const UI = preload("res://scripts/UI.gd")

const HINTS := [
	"Stroke it slowly",
	"Tap it gently",
	"Hold it still",
	"Draw a circle around it",
	"Flick it, then catch it",
	"Two fingers: breathe together",
	"Tap the darkness to make music",
	"Leave it alone... it may fall asleep",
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
var stroke_note_t: float = 0.0
var heart_t: float = 0.0
var circle_acc: float = 0.0
var last_angle: float = 0.0
var circle_ready: bool = false
var orbit_t: float = 0.0
var orbit_center: Vector2 = Vector2.ZERO
var orbit_ang: float = 0.0
var two_t: float = 0.0
var hint_i: int = 0
var hint_t: float = 0.0
var home: Vector2 = Vector2.ZERO
var mood: String = "Curious"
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
	main.light.size_mul = 1.0
	main.light.wander = true
	main.light.wander_radius = 120.0 + clampf(playful * 4.0, 0.0, 120.0)
	main.light.wander_speed = 1.0 + clampf(playful * 0.03, 0.0, 1.0)
	main.light.stiffness = 7.0
	main.light.damping = 4.0
	main.audio.pad_db = -17.0
	ui_nodes.append(main.back_button(self))

	var title: Label = UI.label("Interact", 36, UI.C_TEXT)
	add_child(title)
	UI.place(title, 0.2, 0.0, 0.8, 0.0, 0.0, 50.0, 0.0, 122.0)
	mood_label = UI.label("", 24, UI.C_ACCENT)
	add_child(mood_label)
	UI.place(mood_label, 0.2, 0.0, 0.8, 0.0, 0.0, 120.0, 0.0, 160.0)
	hint_label = UI.label(HINTS[0], 26, UI.C_FAINT)
	add_child(hint_label)
	UI.place(hint_label, 0.0, 1.0, 1.0, 1.0, 40.0, -130.0, -40.0, -70.0)
	breath_label = UI.label("", 40, UI.C_TEXT)
	add_child(breath_label)
	UI.place(breath_label, 0.0, 0.78, 1.0, 0.78, 40.0, -40.0, -40.0, 40.0)
	breath_label.modulate.a = 0.0
	_set_mood("Curious" if affection < 10.0 else "Happy")


func on_exit() -> void:
	main.profile["affection"] = affection
	main.profile["playful"] = playful
	main.save_profile()


func on_back() -> bool:
	return false


func _set_mood(m: String) -> void:
	if m == mood and mood_label.text != "":
		return
	mood = m
	mood_t = 0.0
	mood_label.text = m
	mood_label.modulate.a = 0.0
	create_tween().tween_property(mood_label, "modulate:a", 1.0, 0.5)


func _show_hint(text: String) -> void:
	hint_label.text = text
	hint_t = 0.0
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
	heart_t = 0.0
	var lp: Vector2 = main.light.position
	var dist: float = pos.distance_to(lp)
	on_light = dist < main.light.hit_radius()
	# catching a flying light
	if main.light.free_mode and dist < main.light.hit_radius() * 1.7:
		main.light.free_mode = false
		main.light.vel = Vector2.ZERO
		main.light.pulse(1.0)
		main.audio.chord(4, -11.0)
		main.haptic(25, 0.5)
		_show_hint("Caught it!")
		_set_mood("Delighted")
		affection += 1.0
		on_light = true
		return
	if asleep:
		_wake(on_light)
		return
	if not on_light:
		var v: Vector2 = main.vs()
		var ni: int = clampi(int((1.0 - pos.y / v.y) * 10.0), 0, 9)
		var pan: float = (pos.x / v.x - 0.5) * 1.2
		main.audio.note(ni, -13.0, pan)
		main.ripple(pos, Color(0.7, 0.9, 1.0), 110.0, 1.4, 2.0)
		main.haptic(6, 0.15)
		last_angle = (pos - lp).angle()
		circle_ready = dist > 80.0 and dist < 420.0


func _drag(pos: Vector2) -> void:
	moved += pos.distance_to(last_pos)
	var lp: Vector2 = main.light.position
	if on_light and moved > 18.0:
		dragging = true
	if not on_light and circle_ready and orbit_t <= 0.0:
		var ang: float = (pos - lp).angle()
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
	if on_light and not dragging and dur < 0.28:
		_tap_light()
	elif on_light and dragging:
		var rv: Vector2 = _release_velocity()
		if rv.length() > 900.0:
			main.light.fling(rv.limit_length(2600.0) * 0.9)
			main.audio.fx("whoosh", -10.0, 1.0)
			main.haptic(14, 0.3)
			_show_hint("Catch it when it slows down!")
			_set_mood("Playful")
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
	tap_times.append(now)
	while tap_times.size() > 0 and now - float(tap_times[0]) > 1.2:
		tap_times.pop_front()
	if now - last_tap < 0.32:
		main.light.burst(32)
		main.audio.chord(5, -10.0)
		main.haptic(22, 0.45)
		main.ripple(main.light.position, Color(1.0, 0.95, 0.8), 220.0, 1.0, 3.0)
		playful += 0.5
		_set_mood("Sparkling")
	if tap_times.size() >= 4:
		tap_times.clear()
		var away: Vector2 = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
		if away == Vector2.ZERO:
			away = Vector2.RIGHT
		main.light.fling(away * 1500.0)
		for k in range(3):
			get_tree().create_timer(0.07 * float(k)).timeout.connect(Callable(main.audio, "note").bind(5 + k * 2, -11.0))
		main.haptic(18, 0.35)
		_show_hint("Too fast! It ran away. Catch it!")
		_set_mood("Playful")
		playful += 1.0
	else:
		main.light.pulse(0.6)
		main.audio.note(randi_range(4, 8), -11.0)
		main.haptic(8, 0.25)
		affection += 0.3
		_set_mood("Happy")
	last_tap = now


func _start_orbit(pos: Vector2) -> void:
	orbit_t = 3.6
	orbit_center = pos
	orbit_ang = (main.light.position - pos).angle()
	circle_acc = 0.0
	for k in range(4):
		get_tree().create_timer(0.09 * float(k)).timeout.connect(Callable(main.audio, "note").bind(3 + k * 2, -12.0))
	main.haptic(16, 0.35)
	_show_hint("It's orbiting you")
	_set_mood("Joyful")
	playful += 0.5


func _wake(gentle: bool) -> void:
	asleep = false
	main.light.target_brightness = 1.0
	main.light.breathe_speed = 1.0
	main.light.wander_radius = 120.0
	if gentle:
		main.light.pulse(0.5)
		main.audio.fx("bowl", -16.0, 1.3)
		_show_hint("Good morning, little light")
		_set_mood("Awake")
		affection += 0.5
	else:
		main.light.fling(Vector2(randf_range(-1.0, 1.0), -1.0).normalized() * 900.0)
		main.audio.note(8, -10.0)
		main.haptic(20, 0.4)
		_show_hint("Oops, you startled it!")
		_set_mood("Startled")


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	now += delta
	hint_t += delta
	mood_t += delta
	var lt = main.light
	var touching: bool = primary != -1
	if not touching and touches.size() == 0:
		idle += delta

	# two fingers: breathe together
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
		lt.size_mul = lerpf(0.8, 1.5, e) if inhale else lerpf(1.5, 0.8, e)
		breath_label.text = "Breathe in..." if inhale else "Breathe out..."
		breath_label.modulate.a = minf(1.0, breath_label.modulate.a + delta * 2.0)
		affection += delta * 0.1
		_set_mood("Calm")
		return
	else:
		two_t = 0.0
		breath_label.modulate.a = maxf(0.0, breath_label.modulate.a - delta * 2.0)
		if not asleep:
			lt.size_mul = 1.0

	# orbit
	if orbit_t > 0.0:
		orbit_t -= delta
		if touching and not on_light:
			orbit_center = orbit_center.lerp(last_pos, 1.0 - exp(-6.0 * delta))
		orbit_ang += delta * 3.4
		lt.wander = false
		lt.stiffness = 22.0
		lt.target = orbit_center + Vector2(cos(orbit_ang), sin(orbit_ang)) * 140.0
		if orbit_t <= 0.0:
			lt.stiffness = 7.0
			lt.wander = true
		return

	if touching and on_light and not lt.free_mode:
		lt.wander = false
		var held: float = now - down_time
		if dragging:
			lt.stiffness = 26.0
			lt.target = last_pos
			var spd: float = 0.0
			var rv: Vector2 = _release_velocity()
			spd = rv.length()
			if spd > 60.0 and spd < 1000.0:
				stroke_note_t -= delta
				affection += delta * 0.8
				lt.warmth = clampf(affection / 60.0, 0.0, 1.0)
				if stroke_note_t <= 0.0:
					stroke_note_t = 0.45
					main.audio.note(randi_range(0, 4), -15.0)
					main.haptic(6, 0.18)
				_set_mood("Loved")
		elif held > 0.45:
			lt.stiffness = 12.0
			lt.target = last_pos
			lt.size_mul = 0.92
			lt.breathe_speed = 0.6
			heart_t -= delta
			if heart_t <= 0.0:
				heart_t = 1.0
				main.audio.fx("heart", -14.0, 1.0)
				main.haptic(14, 0.35)
				lt.pulse(0.35)
				affection += 0.4
			_set_mood("Safe")
	elif touching and not on_light:
		lt.wander = false
		lt.stiffness = 5.0
		var to_f: Vector2 = last_pos - home
		var lean: float = 0.18 + 0.35 * clampf(affection / 60.0, 0.0, 1.0)
		if last_pos.distance_to(lt.position) < 320.0:
			lt.target = home + to_f * lean
	else:
		lt.breathe_speed = 0.45 if asleep else 1.0
		if not asleep:
			lt.stiffness = 7.0
			lt.wander = true
			lt.wander_center = home

	# falling asleep
	if not asleep and idle > 25.0:
		asleep = true
		lt.target_brightness = 0.45
		lt.wander_radius = 24.0
		lt.size_mul = 0.82
		_show_hint("Shh... it's sleeping. Touch it gently.")
		_set_mood("Sleepy")
	elif not asleep and hint_t > 7.0:
		hint_i = (hint_i + 1) % HINTS.size()
		_show_hint(HINTS[hint_i])
	if mood_t > 6.0 and not asleep:
		_set_mood("Happy" if affection > 10.0 else "Curious")


# ------------------------------------------------------------------ autotest
func autotest() -> void:
	# tap
	var lp: Vector2 = main.light.position
	t_down(lp, 0)
	await main.wait(0.05)
	t_up(lp, 0)
	await main.wait(0.1)
	# double tap, then fast taps -> playful escape
	for k in range(4):
		lp = main.light.position
		t_down(lp, 0)
		await main.wait(0.03)
		t_up(lp, 0)
		await main.wait(0.05)
	await main.wait(0.3)
	# catch while flying
	if main.light.free_mode:
		t_down(main.light.position, 0)
		t_up(main.light.position, 0)
	await main.wait(0.6)
	# stroke / drag + fling
	lp = main.light.position
	t_down(lp, 0)
	var p: Vector2 = lp
	for k in range(10):
		await main.wait(0.03)
		p = p + Vector2(60, 0)
		t_move(p, 0)
	t_up(p, 0)
	await main.wait(0.5)
	# hold
	lp = main.light.position
	t_down(lp, 0)
	await main.wait(1.3)
	t_up(lp, 0)
	await main.wait(0.6)
	# circle around the light
	var c: Vector2 = main.light.position
	t_down(c + Vector2(220, 0), 0)
	for k in range(40):
		await main.wait(0.016)
		var a: float = TAU * 1.3 * float(k) / 39.0
		t_move(c + Vector2(cos(a), sin(a)) * 220.0, 0)
	t_up(c + Vector2(220, 0), 0)
	await main.wait(0.4)
	# music in the darkness
	t_down(Vector2(80, 300), 0)
	t_up(Vector2(80, 300), 0)
	# two fingers
	t_down(Vector2(200, 900), 0)
	t_down(Vector2(500, 900), 1)
	await main.wait(0.5)
	t_up(Vector2(200, 900), 0)
	t_up(Vector2(500, 900), 1)
	# sleep, then a gentle wake
	orbit_t = 0.0
	two_t = 0.0
	idle = 30.0
	await main.wait(0.1)
	if not asleep:
		push_error("AUTOTEST interact: did not fall asleep")
	t_down(main.light.position, 0)
	t_up(main.light.position, 0)
	await main.wait(0.3)
