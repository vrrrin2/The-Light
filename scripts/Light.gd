extends Node2D
## The living Light: layered glow, drifting sparks, a soft trail and spring motion.

const UI = preload("res://scripts/UI.gd")

var glow: Sprite2D
var aura: Sprite2D
var core: Sprite2D
var hot: Sprite2D
var sparks: CPUParticles2D
var burst_fx: CPUParticles2D
var trail: Line2D

var color_core: Color = Color(0.86, 0.95, 1.0)
var color_aura: Color = Color(0.45, 0.78, 1.0)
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


func _ready() -> void:
	var tex: GradientTexture2D = UI.soft_tex(256, 0.15, false)
	var tex_soft: GradientTexture2D = UI.soft_tex(256, 0.15, true)
	var small: GradientTexture2D = UI.soft_tex(64, 0.2, false)

	trail = Line2D.new()
	trail.top_level = true
	trail.width = 34.0
	trail.material = UI.add_material()
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.0))
	wc.add_point(Vector2(1.0, 1.0))
	trail.width_curve = wc
	var tg := Gradient.new()
	tg.offsets = PackedFloat32Array([0.0, 1.0])
	tg.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.45)])
	trail.gradient = tg
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(trail)

	glow = _sprite(tex_soft)
	aura = _sprite(tex)
	core = _sprite(tex)
	hot = _sprite(tex)

	sparks = CPUParticles2D.new()
	sparks.amount = 34
	sparks.lifetime = 2.6
	sparks.texture = small
	sparks.material = UI.add_material()
	sparks.local_coords = false
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 34.0
	sparks.direction = Vector2(0, -1)
	sparks.spread = 180.0
	sparks.gravity = Vector2(0, -10)
	sparks.initial_velocity_min = 6.0
	sparks.initial_velocity_max = 28.0
	sparks.scale_amount_min = 0.10
	sparks.scale_amount_max = 0.30
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)])
	sparks.color_ramp = ramp
	add_child(sparks)

	burst_fx = CPUParticles2D.new()
	burst_fx.amount = 28
	burst_fx.lifetime = 1.3
	burst_fx.one_shot = true
	burst_fx.explosiveness = 1.0
	burst_fx.emitting = false
	burst_fx.texture = small
	burst_fx.material = UI.add_material()
	burst_fx.local_coords = false
	burst_fx.direction = Vector2(0, -1)
	burst_fx.spread = 180.0
	burst_fx.gravity = Vector2.ZERO
	burst_fx.initial_velocity_min = 90.0
	burst_fx.initial_velocity_max = 260.0
	burst_fx.damping_min = 90.0
	burst_fx.damping_max = 160.0
	burst_fx.scale_amount_min = 0.15
	burst_fx.scale_amount_max = 0.45
	burst_fx.color_ramp = ramp
	add_child(burst_fx)


func _sprite(tx: Texture2D) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tx
	s.material = UI.add_material()
	add_child(s)
	return s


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
	pulse_amt = clampf(pulse_amt + amount, 0.0, 1.4)


func burst(n: int = 24, c: Color = Color(1, 1, 1, 1)) -> void:
	if burst_fx == null:
		return
	burst_fx.amount = clampi(n, 4, 80)
	burst_fx.color = c
	burst_fx.restart()


func set_palette(c_core: Color, c_aura: Color) -> void:
	color_core = c_core
	color_aura = c_aura


func hit_radius() -> float:
	return 92.0 * cur_size + 26.0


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


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	t += dt
	# ---- motion ----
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
				_wander_t = randf_range(2.2, 4.6)
				_wander_goal = wander_center + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * wander_radius
			target = _wander_goal
		var acc: Vector2 = (target - position) * stiffness - vel * damping
		vel += acc * dt
		position += vel * dt

	# ---- look ----
	var br: float = sin(t * 1.3 * breathe_speed) * 0.5 + 0.5
	cur_size = lerpf(cur_size, size_mul, 1.0 - exp(-4.0 * dt))
	pulse_amt = move_toward(pulse_amt, 0.0, dt * 1.8)
	brightness = lerpf(brightness, target_brightness, 1.0 - exp(-2.5 * dt))
	var s: float = cur_size * (1.0 + 0.05 * br + 0.20 * pulse_amt)
	var speed: float = vel.length()
	var st: float = clampf(speed / 2400.0, 0.0, 0.28)
	var cc: Color = color_core.lerp(Color(1.0, 0.88, 0.68), warmth * 0.55)
	var ca: Color = color_aura.lerp(Color(1.0, 0.70, 0.45), warmth * 0.6)
	if hue_cycle:
		ca = Color.from_hsv(fmod(t * 0.04, 1.0), 0.45, 1.0)
	glow.scale = Vector2.ONE * 3.0 * s * (0.92 + 0.08 * br)
	aura.scale = Vector2(1.0 + st, 1.0 - st * 0.6) * 1.30 * s
	if speed > 60.0:
		aura.rotation = vel.angle()
	core.scale = Vector2(1.0 + st * 0.6, 1.0 - st * 0.4) * 0.58 * s
	core.rotation = aura.rotation
	hot.scale = Vector2.ONE * 0.24 * s * (1.0 + 0.08 * sin(t * 3.1))
	glow.modulate = Color(ca, 0.30 * brightness)
	aura.modulate = Color(ca, 0.55 * brightness)
	core.modulate = Color(cc, 0.95 * brightness)
	hot.modulate = Color(1, 1, 1, 0.92 * brightness)
	sparks.color = Color(ca, 0.85 * brightness)
	sparks.emission_sphere_radius = 30.0 * s + 4.0
	sparks.scale_amount_max = 0.30 * clampf(s, 0.4, 1.6)

	# ---- trail ----
	trail.modulate = Color(ca, 1.0)
	trail.width = 40.0 * clampf(s, 0.3, 1.5)
	if speed > 220.0:
		_trail_fade = 0.35
	if global_position.distance_to(_last_trail) > 6.0:
		trail.add_point(global_position)
		_last_trail = global_position
	_trail_fade -= dt
	if trail.get_point_count() > 16 or (_trail_fade <= 0.0 and trail.get_point_count() > 0):
		trail.remove_point(0)
