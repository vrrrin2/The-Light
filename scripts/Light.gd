extends Node2D
## The Light character in three styles: Living Flame, Fire Bird, Energy Orb.
## Shader-drawn body with 3D shading and inner motion, plus a face with blinking eyes and soft expressions.
## Calm on the eyes: no flashes, brightness changes are slow.

const UI = preload("res://scripts/UI.gd")

const STYLE_FLAME := 0
const STYLE_BIRD := 1
const STYLE_ORB := 2
const BODY_Y := [-0.30, -0.18, -0.05]
const BODY_R := [0.40, 0.36, 0.42]

const FLAME_SHADER := """
shader_type canvas_item;
uniform vec4 aura_color : source_color = vec4(0.38, 0.67, 1.0, 1.0);
uniform vec4 core_color : source_color = vec4(0.80, 0.93, 1.0, 1.0);
uniform float bright = 1.0;
uniform float lean = 0.0;
uniform float excite = 0.0;
uniform float flick = 1.0;
uniform float seed = 0.0;
uniform float style = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float tongue(vec2 p, vec2 c, float r, float h, float sw, float ph, float tm, float n2) {
	vec2 q = p - c;
	float hg = max(q.y, 0.0) / r;
	q.x += (fbm(vec2(q.x * 3.0 + ph, q.y * 2.2 - tm * 1.6)) - 0.5) * 0.26 * r * hg;
	q.x += sw * r * hg * hg * 0.10 * sin(tm * 1.7 + ph);
	if (q.y <= 0.0) {
		return length(q) - r;
	}
	float k = clamp(q.y / h, 0.0, 1.0);
	float w = r * (1.0 - pow(k, 1.15)) * (1.0 + 0.5 * (n2 - 0.5) * k);
	return max(abs(q.x) - w, q.y - h);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0;
	uv.y = -uv.y;
	float tm = TIME * flick + seed;
	int st = int(style + 0.5);
	float by = st == 0 ? -0.30 : (st == 1 ? -0.18 : -0.05);
	float R = st == 0 ? 0.40 : (st == 1 ? 0.36 : 0.42);
	vec2 p = uv - vec2(0.0, by);
	float hgt = max(p.y, 0.0) / R;
	p.x -= lean * hgt * R * 0.55;
	float n1 = fbm(vec2(p.x * 3.0 + seed, p.y * 2.2 - tm * 1.5));
	float n2 = fbm(vec2(p.x * 5.0 - seed, p.y * 3.5 - tm * 2.3));
	float d;
	if (st == 0) {
		float H = R * (2.2 + 0.3 * excite + 0.12 * sin(tm * 1.3));
		d = tongue(p, vec2(0.0), R, H, 1.0, 0.0, tm, n2);
		d = smin(d, tongue(p, vec2(-R * 0.5, R * 0.1), R * 0.5, R * (1.35 + 0.2 * excite), -1.0, 1.7, tm, n2), 0.10);
		d = smin(d, tongue(p, vec2(R * 0.48, R * 0.05), R * 0.46, R * (1.15 + 0.2 * excite), 1.0, 3.1, tm, n2), 0.10);
	} else if (st == 2) {
		d = length(p) - R * (1.0 + 0.03 * (n1 - 0.5) + 0.02 * excite);
	} else {
		float d1 = length(p * vec2(1.0, 1.06)) - R;
		vec2 pc = p - vec2(0.0, R * 0.6);
		pc.x += (n1 - 0.5) * 0.12 * R * max(pc.y, 0.0) / R;
		float H2 = R * (1.1 + 0.2 * excite);
		float k2 = clamp(pc.y / H2, 0.0, 1.0);
		float w2 = R * 0.42 * (1.0 - pow(k2, 1.3));
		float d2 = pc.y <= 0.0 ? 1.0 : max(abs(pc.x) - w2, pc.y - H2);
		d = smin(d1, d2, 0.08);
	}
	float body = 1.0 - smoothstep(-0.015, 0.015, d);
	float inner = clamp(-d / R, 0.0, 1.0);
	vec2 q = (uv - vec2(0.0, by)) / R;
	float z = sqrt(max(1.0 - dot(q, q), 0.0));
	vec3 N = normalize(vec3(q, z + 0.25));
	vec3 L = normalize(vec3(-0.45, 0.55, 0.75));
	float diff = max(dot(N, L), 0.0);
	float t = smoothstep(0.0, 0.9, inner) * 0.75;
	vec3 col = mix(aura_color.rgb * 0.62, core_color.rgb, t);
	if (st == 2) {
		float ang = atan(p.y, p.x);
		float sw = fbm(vec2(ang * 1.5 + tm * 0.6, length(p) * 7.0 - tm * 1.2));
		col = mix(col, core_color.rgb, smoothstep(0.55, 0.78, sw) * smoothstep(0.0, 0.5, inner) * (0.4 + 0.3 * excite));
	} else {
		float tg = smoothstep(0.55, 0.85, n2) * smoothstep(0.0, 0.4, inner) * step(-0.2, p.y);
		col = mix(col, core_color.rgb * 0.75 + vec3(0.25), tg * 0.35);
		float dark = smoothstep(0.35, 0.15, n1) * smoothstep(0.0, 0.5, inner);
		col = mix(col, aura_color.rgb * 0.55, dark * 0.35);
	}
	vec2 cq = q - vec2(0.0, -0.1);
	col = mix(col, core_color.rgb, exp(-dot(cq, cq) * 3.0) * (0.25 + 0.15 * excite));
	col *= 0.86 + 0.2 * diff;
	col += aura_color.rgb * pow(1.0 - inner, 3.0) * 0.35 * body;
	vec2 hs = q - vec2(-0.38, 0.38);
	col += vec3(1.0) * exp(-dot(hs, hs) * 14.0) * 0.12;
	float g = exp(-max(d, 0.0) / (R * 0.35)) * (0.45 + 0.2 * excite);
	float a = body + (1.0 - body) * g * 0.5;
	if (st == 2) {
		float ring = exp(-pow((length(uv - vec2(0.0, by)) - R * (1.28 + 0.04 * sin(tm * 0.9))) / 0.018, 2.0)) * (0.30 + 0.2 * excite);
		a = max(a, ring);
	}
	float edge = smoothstep(1.0, 0.8, max(abs(uv.x), abs(uv.y)));
	vec3 outc = mix(aura_color.rgb, col, body);
	COLOR = vec4(outc * (0.85 + 0.15 * bright), a * edge * clamp(bright, 0.0, 1.0));
}
"""

var glow: Sprite2D
var body: Node2D
var flame: Sprite2D
var face: Node2D
var wisps: Node2D
var motes: CPUParticles2D
var burst_fx: CPUParticles2D
var trail: Line2D
var mat: ShaderMaterial

var style: int = 0
var color_core: Color = Color(0.80, 0.93, 1.0)
var color_aura: Color = Color(0.38, 0.67, 1.0)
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

var expr: String = "calm"
var base_expr: String = "calm"
var _expr_t: float = 0.0
var _blink_t: float = 2.5
var _blink: float = 0.0
var look_pt: Vector2 = Vector2.ZERO
var look_active: bool = false
var _look_t: float = 0.0
var _look: Vector2 = Vector2.ZERO
var _bounce: float = 0.0
var _tilt: float = 0.0
var _lean: float = 0.0
var _excite: float = 0.0
var _flap: float = 0.0
var near_amt: float = 0.0
var shake_amt: float = 0.0
var _idle_t: float = 6.0
var show_face: bool = true
var asleep_amt: float = 0.0


func _ready() -> void:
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
	tg.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.14)])
	trail.gradient = tg
	trail.joint_mode = Line2D.LINE_JOINT_ROUND
	trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(trail)

	glow = Sprite2D.new()
	glow.texture = UI.soft_tex(256, 0.15, true)
	glow.material = UI.add_material()
	add_child(glow)

	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	motes = CPUParticles2D.new()
	motes.amount = 10
	motes.lifetime = 3.0
	motes.texture = small
	motes.material = UI.add_material()
	motes.local_coords = false
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 26.0
	motes.direction = Vector2(0, -1)
	motes.spread = 30.0
	motes.gravity = Vector2(0, -16)
	motes.initial_velocity_min = 6.0
	motes.initial_velocity_max = 18.0
	motes.scale_amount_min = 0.10
	motes.scale_amount_max = 0.26
	motes.color_ramp = ramp
	add_child(motes)

	body = Node2D.new()
	add_child(body)
	wisps = Node2D.new()
	body.add_child(wisps)
	wisps.draw.connect(_draw_back)
	flame = Sprite2D.new()
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	flame.texture = ImageTexture.create_from_image(img)
	var sh := Shader.new()
	sh.code = FLAME_SHADER
	mat = ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("seed", randf() * 50.0)
	flame.material = mat
	body.add_child(flame)
	face = Node2D.new()
	body.add_child(face)
	face.draw.connect(_draw_face)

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
	add_child(burst_fx)
	set_style(style)


# ------------------------------------------------------------------ API
func set_style(s: int) -> void:
	style = clampi(s, 0, 2)
	if mat != null:
		mat.set_shader_parameter("style", float(style))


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
	if burst_fx == null:
		return
	burst_fx.amount = clampi(n / 2, 4, 24)
	burst_fx.color = Color(c.r * 0.8 + 0.1, c.g * 0.85 + 0.1, c.b, 0.8)
	burst_fx.restart()


func set_palette(c_core: Color, c_aura: Color) -> void:
	color_core = c_core
	color_aura = c_aura


## Emotions: calm, happy, giggle, love (comforted), sleepy, surprised, worried (concerned),
## shy, curious, playful, encouraged, dizzy.
func set_expr(e: String, dur: float = 1.2) -> void:
	if e != expr:
		_blink = maxf(_blink, 0.09)
	expr = e
	_expr_t = dur
	if e == "giggle" or e == "happy" or e == "playful" or e == "encouraged":
		_bounce = 1.0


func set_base(e: String) -> void:
	if e != base_expr and _expr_t <= 0.0:
		_blink = maxf(_blink, 0.09)
	base_expr = e
	if _expr_t <= 0.0:
		expr = e


func look(p: Vector2, dur: float = 1.5) -> void:
	look_pt = p
	look_active = true
	_look_t = dur


func feel(p: Vector2) -> void:
	look(p, 1.6)
	var d: float = p.distance_to(position)
	near_amt = clampf(1.0 - (d - 60.0) / 320.0, 0.0, 1.0)
	_idle_t = maxf(_idle_t, 4.0)


func shake(amount: float = 1.0) -> void:
	shake_amt = clampf(amount, 0.0, 1.5)


func hit_radius() -> float:
	return 70.0 * cur_size + 44.0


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
	shake_amt = 0.0
	asleep_amt = 0.0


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
	shake_amt = move_toward(shake_amt, 0.0, dt * 0.7)
	near_amt = move_toward(near_amt, 0.0, dt * 0.5)
	brightness = lerpf(brightness, target_brightness, 1.0 - exp(-1.2 * dt))

	if _expr_t > 0.0:
		_expr_t -= dt
		if _expr_t <= 0.0:
			if expr != base_expr:
				_blink = maxf(_blink, 0.09)
			expr = base_expr
	_blink_t -= dt
	if _blink_t <= 0.0:
		_blink = 0.16
		_blink_t = randf_range(2.6, 5.2)
	_blink = maxf(0.0, _blink - dt)
	if _look_t > 0.0:
		_look_t -= dt
		if _look_t <= 0.0:
			look_active = false

	_idle_t -= dt
	if _idle_t <= 0.0:
		_idle_t = randf_range(5.0, 9.0)
		if _expr_t <= 0.0 and vel.length() < 60.0 and expr != "sleepy":
			var r: int = randi() % 3
			if r == 0:
				look(position + Vector2(randf_range(-300.0, 300.0), randf_range(-200.0, 120.0)), 1.2)
			elif r == 1:
				_bounce = 0.5
			else:
				_blink = 0.16
				_blink_t = 0.35

	var lv: Vector2 = Vector2.ZERO
	if look_active:
		lv = (look_pt - position).limit_length(160.0) / 160.0
	elif vel.length() > 40.0:
		lv = vel.normalized() * clampf(vel.length() / 600.0, 0.0, 1.0)
	_look = _look.lerp(lv, 1.0 - exp(-6.0 * dt))

	var lean_target: float = clampf(-vel.x / 900.0, -0.9, 0.9)
	if look_active:
		lean_target += clampf((look_pt.x - position.x) / 600.0, -0.4, 0.4) * near_amt
	if shake_amt > 0.0:
		lean_target += sin(t * 22.0) * 0.8 * shake_amt
	_lean = lerpf(_lean, lean_target, 1.0 - exp(-5.0 * dt))
	var tilt_target: float = clampf(vel.x / 1400.0, -0.35, 0.35) + sin(t * 18.0) * 0.12 * shake_amt
	if expr == "curious":
		tilt_target += 0.18
	_tilt = lerpf(_tilt, tilt_target, 1.0 - exp(-6.0 * dt))
	_excite = lerpf(_excite, clampf(pulse_amt + near_amt * 0.5 + _bounce * 0.3, 0.0, 1.0), 1.0 - exp(-4.0 * dt))
	_flap += dt * (2.2 + 5.0 * _excite + clampf(vel.length() / 300.0, 0.0, 4.0)) * (1.0 - 0.7 * asleep_amt)

	var s: float = cur_size
	var br: float = 0.5 + 0.5 * sin(t * 1.2 * breathe_speed)
	var sq: float = 1.0 + 0.04 * br + 0.05 * pulse_amt
	var bounce_y: float = -absf(sin(t * 12.0)) * 10.0 * _bounce * s
	if style == STYLE_BIRD:
		bounce_y += sin(_flap) * 4.0 * s
	elif style == STYLE_ORB:
		bounce_y += sin(t * 1.4) * 5.0 * s
	var jitter := Vector2(sin(t * 31.0), cos(t * 27.0)) * 7.0 * shake_amt * s
	body.position = Vector2(0, bounce_y) + jitter
	body.rotation = _tilt
	body.scale = Vector2(1.0 / sqrt(sq), sq)
	var fs: float = s * 0.977
	flame.scale = Vector2.ONE * fs
	flame.position = Vector2(0, float(BODY_Y[style]) * 128.0 * fs)

	var ca: Color = _aura()
	var cc: Color = _core()
	mat.set_shader_parameter("aura_color", ca)
	mat.set_shader_parameter("core_color", cc)
	mat.set_shader_parameter("bright", brightness)
	mat.set_shader_parameter("lean", _lean if style == STYLE_FLAME else _lean * 0.3)
	mat.set_shader_parameter("excite", _excite)
	mat.set_shader_parameter("flick", (1.0 + 0.6 * shake_amt) * (1.0 - 0.6 * asleep_amt))

	glow.scale = Vector2.ONE * 2.1 * s * (1.0 + 0.04 * sin(t * 1.1 * breathe_speed) + 0.08 * _excite)
	glow.modulate = Color(ca, (0.16 + 0.06 * _excite) * brightness)
	motes.emitting = style != STYLE_ORB and asleep_amt < 0.8
	motes.color = Color(ca, 0.5 * brightness)
	motes.emission_sphere_radius = 24.0 * s + 4.0
	motes.position = Vector2(0, -36.0 * s)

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
	face.queue_redraw()
	wisps.queue_redraw()


func _aura() -> Color:
	var ca: Color = color_aura.lerp(Color(1.0, 0.80, 0.55), warmth * 0.45)
	if hue_cycle:
		ca = ca.lerp(Color.from_hsv(fmod(0.5 + 0.08 * sin(t * 0.2), 1.0), 0.35, 1.0), 0.4)
	return ca


func _core() -> Color:
	return color_core.lerp(Color(1.0, 0.92, 0.80), warmth * 0.35)


func body_r() -> float:
	return float(BODY_R[style]) * 128.0 * cur_size * 0.977


# ------------------------------------------------------------------ drawing
func _flame_pts(r: float, h: float, phase: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(24):
		var a: float = TAU * float(i) / 24.0
		var x: float = sin(a)
		var y: float = -cos(a)
		var p := Vector2(x * r, y * r * 0.9)
		if y < 0.0:
			var k: float = -y
			var tip: float = pow(k, 1.6)
			p = Vector2(x * r * (1.0 - 0.6 * tip) + 0.5 * r * tip * tip * sin(t * 1.9 + phase), -k * r * (1.0 + h * tip))
		pts.append(p)
	return pts


func _xform(pts: PackedVector2Array, rot: float, off: Vector2, sc: Vector2 = Vector2.ONE) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append((p * sc).rotated(rot) + off)
	return out


func _orbit_dots(front: bool, node: Node2D) -> void:
	var r: float = body_r()
	var ca: Color = _aura()
	var spd: float = (0.9 + 1.6 * _excite) * (1.0 - 0.7 * asleep_amt)
	for i in range(5):
		var a: float = t * spd + float(i) * TAU / 5.0
		var depth: float = sin(a)
		if (depth >= 0.0) != front:
			continue
		var p := Vector2(cos(a) * r * 1.35, sin(a) * r * 0.36 - r * 0.05)
		var sz: float = (3.0 + 2.0 * depth) * maxf(0.5, cur_size)
		node.draw_circle(p, sz * 2.6, Color(ca, 0.10 * brightness))
		node.draw_circle(p, sz, Color(ca.lerp(Color(1, 1, 1), 0.5), (0.55 + 0.35 * depth) * brightness))


func _draw_back() -> void:
	var r: float = body_r()
	var ca: Color = _aura()
	var b: float = brightness
	if style == STYLE_FLAME:
		return
	if style == STYLE_ORB:
		_orbit_dots(false, wisps)
		return
	# Fire Bird: soft rounded wings that flap gently, and a small tail flame
	var flap: float = sin(_flap) * (1.0 - 0.6 * asleep_amt)
	for side in [-1.0, 1.0]:
		for layer in range(2):
			var sc: float = 1.0 if layer == 0 else 0.6
			var up := PackedVector2Array()
			var lo := PackedVector2Array()
			for i in range(14):
				var k: float = float(i) / 13.0
				var ln: float = 1.3 * r * sc
				var w: float = 0.5 * r * sc * sin(PI * pow(k, 0.7)) * (1.0 - 0.3 * k)
				var lift: float = 0.2 * r * sc * k * k
				up.append(Vector2(k * ln, -w - lift))
				lo.append(Vector2(k * ln, w * 0.55 - lift))
			lo.reverse()
			up.append_array(lo)
			var ang: float = -(0.1 + 0.4 * flap)
			var pts := PackedVector2Array()
			for p in up:
				var pr: Vector2 = p.rotated(ang)
				pts.append(Vector2(side * (pr.x + r * 0.72), pr.y - r * 0.05))
			var col: Color = Color(ca, 0.38 * b) if layer == 0 else Color(ca.lerp(Color(1, 1, 1), 0.35), 0.40 * b)
			wisps.draw_colored_polygon(pts, col)
	var tail: PackedVector2Array = _xform(_flame_pts(r * 0.30, 1.6, 2.0), PI - 0.25 * sin(t * 1.3), Vector2(0, r * 0.82))
	wisps.draw_colored_polygon(tail, Color(ca, 0.35 * b))


func _draw_face() -> void:
	if style == STYLE_ORB:
		_orbit_dots(true, face)
	if not show_face:
		return
	var r: float = body_r()
	if style == STYLE_FLAME:
		r = 50.0 * cur_size
	var b: float = brightness
	var ink := Color(0.06, 0.14, 0.26, 0.92 * clampf(b + 0.25, 0.0, 1.0))
	var shine := Color(1, 1, 1, 0.85 * b)
	var eye_dx: float = r * 0.30
	var eye_y: float = r * 0.05
	if style == STYLE_ORB:
		eye_y = -r * 0.02
	var look_off: Vector2 = _look * r * 0.10
	var ew: float = r * 0.11
	var eh: float = r * 0.16
	var e: String = expr
	var closed_kind: bool = e == "sleepy" or e == "happy" or e == "giggle" or e == "love" or e == "dizzy" or e == "encouraged"
	var blink: bool = _blink > 0.0 and not closed_kind
	var lw: float = maxf(2.0, r * 0.05)
	for side in [-1.0, 1.0]:
		var c := Vector2(side * eye_dx, eye_y) + look_off
		var wink: bool = e == "playful" and side > 0.0
		if e == "happy" or e == "giggle" or e == "love" or e == "encouraged" or wink:
			face.draw_arc(c + Vector2(0, eh * 0.3), ew * 1.1, PI * 1.1, PI * 1.9, 12, ink, lw, true)
			if e == "encouraged":
				face.draw_line(c + Vector2(-ew, -eh * 1.5), c + Vector2(ew, -eh * 1.7), ink, maxf(1.5, r * 0.03), true)
		elif e == "dizzy":
			var sp := PackedVector2Array()
			for i in range(22):
				var a: float = float(i) * 0.55 + t * 9.0 * side
				sp.append(c + Vector2(cos(a), sin(a)) * ew * 0.12 * float(i) * 0.5)
			face.draw_polyline(sp, ink, maxf(1.5, r * 0.035), true)
		elif e == "sleepy" or blink:
			face.draw_line(c + Vector2(-ew, 0), c + Vector2(ew, 0), ink, lw, true)
		elif e == "surprised":
			_ellipse(c, ew * 1.3, eh * 1.25, ink)
			face.draw_circle(c + Vector2(-ew * 0.35, -eh * 0.45), ew * 0.4, shine)
		else:
			var hh: float = eh
			var ww: float = ew
			if e == "worried":
				hh = eh * 0.85
			if e == "curious" and side > 0.0:
				hh = eh * 1.2
				ww = ew * 1.12
			_ellipse(c, ww, hh, ink)
			face.draw_circle(c + Vector2(-ww * 0.3, -hh * 0.45), ww * 0.38, shine)
			face.draw_circle(c + Vector2(ww * 0.3, hh * 0.35), ww * 0.14, Color(1, 1, 1, 0.5 * b))
			if e == "worried":
				face.draw_line(c + Vector2(-ew * 1.2, -eh * 1.6 - side * ew * 0.4), c + Vector2(ew * 1.2, -eh * 1.6 + side * ew * 0.4), ink, maxf(1.5, r * 0.035), true)
			if e == "curious" and side > 0.0:
				face.draw_arc(c + Vector2(0, -eh * 1.3), ew * 1.2, PI * 1.15, PI * 1.85, 10, ink, maxf(1.5, r * 0.03), true)
	if e == "shy" or e == "love" or e == "giggle" or e == "happy" or e == "playful" or near_amt > 0.5:
		var blush := Color(1.0, 0.55, 0.65, 0.35 * b)
		face.draw_circle(Vector2(-eye_dx * 1.45, eye_y + eh * 1.3), r * 0.11, blush)
		face.draw_circle(Vector2(eye_dx * 1.45, eye_y + eh * 1.3), r * 0.11, blush)
	var m := Vector2(0, eye_y + eh * 1.75) + look_off * 0.6
	var mw: float = maxf(1.8, r * 0.045)
	if style == STYLE_BIRD:
		face.draw_colored_polygon(PackedVector2Array([m + Vector2(-r * 0.07, -r * 0.06), m + Vector2(r * 0.07, -r * 0.06), m + Vector2(0, r * 0.04)]), Color(1.0, 0.78, 0.5, 0.9 * b))
		return
	match e:
		"giggle", "happy", "encouraged":
			face.draw_arc(m + Vector2(0, -r * 0.04), r * 0.13, 0.15, PI - 0.15, 14, ink, mw, true)
		"playful":
			face.draw_arc(m + Vector2(0, -r * 0.04), r * 0.11, 0.15, PI - 0.15, 14, ink, mw, true)
			face.draw_circle(m + Vector2(r * 0.03, r * 0.08), r * 0.035, Color(1.0, 0.55, 0.65, 0.9 * b))
		"surprised", "dizzy":
			_ellipse(m + Vector2(0, r * 0.02), r * 0.06, r * 0.08, ink)
		"curious":
			_ellipse(m + Vector2(0, r * 0.01), r * 0.035, r * 0.04, ink)
		"worried":
			face.draw_arc(m + Vector2(0, r * 0.10), r * 0.09, PI + 0.4, TAU - 0.4, 10, ink, mw, true)
		"sleepy":
			face.draw_circle(m, r * 0.03, ink)
		"shy":
			face.draw_arc(m, r * 0.06, 0.4, PI - 0.4, 10, ink, mw, true)
		_:
			face.draw_arc(m + Vector2(0, -r * 0.03), r * 0.09, 0.35, PI - 0.35, 12, ink, mw, true)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	face.draw_colored_polygon(pts, col)
