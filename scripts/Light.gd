extends Node2D
## Nur - a soft, bluish fireball character. Calm glow, swaying flame, blinking eyes and expressions.
## Designed to be easy on the eyes: no white core, no flashes, all brightness changes are slow.

const UI = preload("res://scripts/UI.gd")

var glow: Sprite2D
var motes: CPUParticles2D
var burst_fx: CPUParticles2D
var trail: Line2D

var color_core: Color = Color(0.78, 0.92, 1.0)
var color_aura: Color = Color(0.40, 0.70, 1.0)
var hue_cycle: bool = false
var warmth: float = 0.0
var size_mul: float = 1.0
var cur_size: float = 1.0
var pulse_amt: float = 0.0
var brightness: float = 1.0
var target_brightness: float = 1.0
var breathe_speed: float = 1.0
var t: float = 0.0

var target: Vector2 = Vector2(360, 500)
var vel: Vector2 = Vector2.ZERO
var stiffness: float = 16.0
var damping: float = 5.5
var free_mode: bool = false
var bounds: Rect2 = Rect2(40, 40, 640, 1200)
var wander: bool = false
var wander_center: Vector2 = Vector2(360, 500)
var wander_radius: float = 40.0
var wander_speed: float = 1.0
var _wander_t: float = 0.0
var _wander_goal: Vector2 = Vector2(360, 500)
var _last_trail: Vector2 = Vector2.ZERO
var _trail_fade: float = 0.0

# character
var expr: String = "calm"
var base_expr: String = "calm"
var _expr_t: float = 0.0
var _blink_t: float = 2.5
var _blink: float = 0.0
var look_pt: Vector2 = Vector2.ZERO
var look_active: bool = false
var _look: Vector2 = Vector2.ZERO
var _bounce: float = 0.0
var _tilt: float = 0.0
var show_face: bool = true


func _ready() -> void:
	var tex_soft: GradientTexture2D = UI.soft_tex(256, 0.15, true)
	var small: GradientTexture2D = UI.soft_tex(64, 0.3, true)

	trail = Line2D.new()
	trail.top_level = true
	trail.width = 30.0
	trail.material = UI.add_material()
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.0))
	wc.add_point(Vector2(1.0, 1.0))
	trail.width_curve = wc
	var tg := Gradient.new()
	tg.offsets = PackedFloat32Array([0.0, 1.0])
	tg.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.16)])
	trail.gradient = tg
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	trail.show_behind_parent = true
	add_child(trail)

	glow = Sprite2D.new()
	glow.texture = tex_soft
	glow.material = UI.add_material()
	glow.show_behind_parent = true
	add_child(glow)

	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])

	motes = CPUParticles2D.new()
	motes.amount = 10
	motes.lifetime = 3.2
	motes.texture = small
	motes.material = UI.add_material()
	motes.local_coords = false
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 30.0
	motes.direction = Vector2(0, -1)
	motes.spread = 35.0
	motes.gravity = Vector2(0, -14)
	motes.initial_velocity_min = 4.0
	motes.initial_velocity_max = 14.0
	motes.scale_amount_min = 0.12
	motes.scale_amount_max = 0.28
	motes.color_ramp = ramp
	motes.show_behind_parent = true
	add_child(motes)

	burst_fx = CPUParticles2D.new()
	burst_fx.amount = 14
	burst_fx.lifetime = 1.8
	burst_fx.one_shot = true
	burst_fx.explosiveness = 0.85
	burst_fx.emitting = false
	burst_fx.texture = small
	burst_fx.material = UI.add_material()
	burst_fx.local_coords = false
	burst_fx.direction = Vector2(0, -1)
	burst_fx.spread = 180.0
	burst_fx.gravity = Vector2(0, -12)
	burst_fx.initial_velocity_min = 25.0
	burst_fx.initial_velocity_max = 70.0
	burst_fx.damping_min = 20.0
	burst_fx.damping_max = 40.0
	burst_fx.scale_amount_min = 0.15
	burst_fx.scale_amount_max = 0.35
	burst_fx.color_ramp = ramp
	burst_fx.show_behind_parent = true
	add_child(burst_fx)


# ------------------------------------------------------------------ API used by pages
func go_to(p: Vector2, instant: bool = false) -> void:
	target = p
	wander_center = p
	_wander_goal = p
	if instant:
		position = p
		vel = Vector2.ZERO


func fling(v: Vector2) -> void:
	free_mode = true
	vel = v


func pulse(amount: float = 0.6) -> void:
	pulse_amt = clampf(pulse_amt + amount, 0.0, 1.0)
	_bounce = maxf(_bounce, amount * 0.6)


func burst(n: int = 14, c: Color = Color(0.75, 0.9, 1.0, 1.0)) -> void:
	# Soft floating motes - never a bright explosion.
	if burst_fx == null:
		return
	burst_fx.amount = clampi(n / 2, 4, 24)
	burst_fx.color = Color(c.r * 0.8 + 0.1, c.g * 0.85 + 0.1, c.b, 0.8)
	burst_fx.restart()


func set_palette(c_core: Color, c_aura: Color) -> void:
	color_core = c_core
	color_aura = c_aura


func set_expr(e: String, dur: float = 1.2) -> void:
	expr = e
	_expr_t = dur
	if e == "giggle" or e == "happy":
		_bounce = 1.0


func set_base(e: String) -> void:
	base_expr = e
	if _expr_t <= 0.0:
		expr = e


func look(p: Vector2) -> void:
	look_pt = p
	look_active = true


func hit_radius() -> float:
	return 70.0 * cur_size + 40.0


func reset_motion() -> void:
	free_mode = false
	wander = false
	wander_speed = 1.0
	wander_radius = 40.0
	stiffness = 16.0
	damping = 5.5
	breathe_speed = 1.0
	target_brightness = 1.0
	hue_cycle = false
	look_active = false
	base_expr = "calm"
	expr = "calm"
	_expr_t = 0.0
	show_face = true


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	t += dt
	if free_mode:
		vel *= exp(-1.1 * dt)
		position += vel * dt
		if position.x < bounds.position.x:
			position.x = bounds.position.x
			vel.x = absf(vel.x) * 0.72
		elif position.x > bounds.end.x:
			position.x = bounds.end.x
			vel.x = -absf(vel.x) * 0.72
		if position.y < bounds.position.y:
			position.y = bounds.position.y
			vel.y = absf(vel.y) * 0.72
		elif position.y > bounds.end.y:
			position.y = bounds.end.y
			vel.y = -absf(vel.y) * 0.72
		if vel.length() < 70.0:
			free_mode = false
	else:
		if wander:
			_wander_t -= dt * wander_speed
			if _wander_t <= 0.0:
				_wander_t = randf_range(2.4, 5.0)
				_wander_goal = wander_center + Vector2(randf_range(-1.0, 1.0), randf_range(-0.7, 0.7)) * wander_radius
			target = _wander_goal
		var acc: Vector2 = (target - position) * stiffness - vel * damping
		vel += acc * dt
		position += vel * dt

	cur_size = lerpf(cur_size, size_mul, 1.0 - exp(-3.0 * dt))
	pulse_amt = move_toward(pulse_amt, 0.0, dt * 1.2)
	_bounce = move_toward(_bounce, 0.0, dt * 1.6)
	brightness = lerpf(brightness, target_brightness, 1.0 - exp(-1.6 * dt))
	_tilt = lerpf(_tilt, clampf(vel.x / 1400.0, -0.35, 0.35), 1.0 - exp(-5.0 * dt))

	# expressions + blinking
	if _expr_t > 0.0:
		_expr_t -= dt
		if _expr_t <= 0.0:
			expr = base_expr
	_blink_t -= dt
	if _blink_t <= 0.0:
		_blink = 0.16
		_blink_t = randf_range(2.6, 5.2)
	_blink = maxf(0.0, _blink - dt)
	var lv: Vector2 = Vector2.ZERO
	if look_active:
		lv = (look_pt - position).limit_length(160.0) / 160.0
	elif vel.length() > 40.0:
		lv = vel.normalized() * clampf(vel.length() / 600.0, 0.0, 1.0)
	_look = _look.lerp(lv, 1.0 - exp(-6.0 * dt))

	var s: float = cur_size
	var ca: Color = _aura()
	glow.scale = Vector2.ONE * 2.2 * s * (1.0 + 0.04 * sin(t * 1.1 * breathe_speed) + 0.06 * pulse_amt)
	glow.modulate = Color(ca, 0.20 * brightness)
	motes.color = Color(ca, 0.5 * brightness)
	motes.emission_sphere_radius = 26.0 * s + 4.0
	motes.position = Vector2(0, -30.0 * s)

	trail.modulate = Color(ca, 1.0)
	trail.width = 34.0 * clampf(s, 0.3, 1.5)
	if vel.length() > 260.0:
		_trail_fade = 0.3
	if global_position.distance_to(_last_trail) > 6.0:
		trail.add_point(global_position)
		_last_trail = global_position
	_trail_fade -= dt
	if trail.get_point_count() > 14 or (_trail_fade <= 0.0 and trail.get_point_count() > 0):
		trail.remove_point(0)
	queue_redraw()


func _aura() -> Color:
	var ca: Color = color_aura.lerp(Color(1.0, 0.80, 0.55), warmth * 0.45)
	if hue_cycle:
		ca = ca.lerp(Color.from_hsv(fmod(0.5 + 0.08 * sin(t * 0.2), 1.0), 0.35, 1.0), 0.4)
	return ca


func _core() -> Color:
	return color_core.lerp(Color(1.0, 0.92, 0.80), warmth * 0.35)


# ------------------------------------------------------------------ drawing
func _flame_points(r: float, h: float, sway: float, phase: float) -> PackedVector2Array:
	# A soft teardrop flame: round body, gently swaying tip.
	var pts := PackedVector2Array()
	var n: int = 48
	for i in range(n):
		var a: float = TAU * float(i) / float(n)
		var x: float = sin(a)
		var y: float = -cos(a)
		var p := Vector2(x * r, 0.0)
		if y < 0.0:
			var k: float = -y
			var tip: float = pow(k, 1.6)
			p.y = -k * r * (1.0 + h * tip)
			p.x = x * r * (1.0 - 0.6 * tip)
			p.x += sway * r * tip * tip * sin(t * 1.7 + phase)
			p.x += sin(k * 7.0 + t * 3.1 + phase) * r * 0.05 * k
		else:
			p.y = y * r * 0.9
		pts.append(p)
	return pts


func _draw() -> void:
	var s: float = cur_size
	var br: float = 0.5 + 0.5 * sin(t * 1.2 * breathe_speed)
	var sq: float = 1.0 + 0.04 * br + 0.06 * pulse_amt
	var bounce_y: float = -absf(sin(t * 14.0)) * 10.0 * _bounce * s
	draw_set_transform(Vector2(0, bounce_y), _tilt, Vector2(1.0 / sqrt(sq), sq))
	var r: float = 46.0 * s
	var ca: Color = _aura()
	var cc: Color = _core()
	var b: float = brightness

	# little side wisps
	for w in range(2):
		var side: float = -1.0 if w == 0 else 1.0
		var off := Vector2(side * r * 0.60, -r * 0.45 + sin(t * 2.0 + float(w)) * 2.0 * s)
		var wp: PackedVector2Array = _flame_points(r * 0.30, 1.5, 0.5, side)
		var moved := PackedVector2Array()
		for p in wp:
			moved.append(p + off)
		draw_colored_polygon(moved, Color(ca, 0.32 * b))

	# body: soft layered gradient, the warm core sits low like a real flame
	var n_l: int = 7
	for j in range(n_l):
		var f: float = 1.0 - float(j) / float(n_l) * 0.62
		var h: float = 1.1 - float(j) * 0.07
		var col: Color = ca.lerp(cc, float(j) / float(n_l - 1))
		col.a = (0.48 + float(j) * 0.055) * b
		var pts: PackedVector2Array = _flame_points(r * f, h, 0.35, 0.0)
		var shift: float = (1.0 - f) * r * 0.28
		for q in range(pts.size()):
			pts[q] = pts[q] + Vector2(0, shift)
		draw_colored_polygon(pts, col)
	var edge: PackedVector2Array = _flame_points(r, 1.1, 0.35, 0.0)
	edge.append(edge[0])
	draw_polyline(edge, Color(ca, 0.30 * b), 2.5, true)

	if show_face:
		_draw_face(r, b)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_face(r: float, b: float) -> void:
	var ink := Color(0.06, 0.14, 0.26, 0.92 * clampf(b + 0.2, 0.0, 1.0))
	var shine := Color(1, 1, 1, 0.85 * b)
	var eye_dx: float = r * 0.30
	var eye_y: float = r * 0.05
	var look_off: Vector2 = _look * r * 0.10
	var ew: float = r * 0.11
	var eh: float = r * 0.16
	var e: String = expr
	var blink: bool = _blink > 0.0 and e != "sleepy" and e != "happy" and e != "giggle" and e != "love"
	for side in [-1.0, 1.0]:
		var c := Vector2(side * eye_dx, eye_y) + look_off
		if e == "happy" or e == "giggle" or e == "love":
			draw_arc(c + Vector2(0, eh * 0.3), ew * 1.1, PI * 1.1, PI * 1.9, 12, ink, maxf(2.0, r * 0.05), true)
		elif e == "sleepy" or blink:
			draw_line(c + Vector2(-ew, 0), c + Vector2(ew, 0), ink, maxf(2.0, r * 0.05), true)
		elif e == "surprised":
			_ellipse(c, ew * 1.3, eh * 1.25, ink)
			draw_circle(c + Vector2(-ew * 0.35, -eh * 0.45), ew * 0.4, shine)
		else:
			var hh: float = eh
			if e == "worried":
				hh = eh * 0.85
			_ellipse(c, ew, hh, ink)
			draw_circle(c + Vector2(-ew * 0.3, -hh * 0.45), ew * 0.38, shine)
			if e == "worried":
				draw_line(c + Vector2(-ew * 1.2, -eh * 1.6 - side * ew * 0.4), c + Vector2(ew * 1.2, -eh * 1.6 + side * ew * 0.4), ink, maxf(1.5, r * 0.035), true)
	# cheeks
	if e == "shy" or e == "love" or e == "giggle" or e == "happy":
		var blush := Color(1.0, 0.55, 0.65, 0.35 * b)
		draw_circle(Vector2(-eye_dx * 1.45, eye_y + eh * 1.3), r * 0.11, blush)
		draw_circle(Vector2(eye_dx * 1.45, eye_y + eh * 1.3), r * 0.11, blush)
	# mouth
	var m := Vector2(0, eye_y + eh * 1.75) + look_off * 0.6
	var mw: float = maxf(1.8, r * 0.045)
	match e:
		"giggle", "happy":
			draw_arc(m + Vector2(0, -r * 0.04), r * 0.13, 0.15, PI - 0.15, 14, ink, mw, true)
		"surprised":
			_ellipse(m + Vector2(0, r * 0.02), r * 0.06, r * 0.08, ink)
		"worried":
			draw_arc(m + Vector2(0, r * 0.10), r * 0.09, PI + 0.4, TAU - 0.4, 10, ink, mw, true)
		"sleepy":
			draw_circle(m, r * 0.03, ink)
		"shy":
			draw_arc(m, r * 0.06, 0.4, PI - 0.4, 10, ink, mw, true)
		_:
			draw_arc(m + Vector2(0, -r * 0.03), r * 0.09, 0.35, PI - 0.35, 12, ink, mw, true)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
