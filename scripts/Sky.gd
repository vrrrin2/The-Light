extends ColorRect
## Calm living background: gradient, slow mist, gentle stars, aurora, and a rising dawn of hope.

const SHADER_CODE := """
shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.016, 0.03, 0.07, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.04, 0.07, 0.15, 1.0);
uniform vec4 glow_color : source_color = vec4(0.35, 0.62, 1.0, 1.0);
uniform vec4 accent_color : source_color = vec4(0.55, 0.42, 0.95, 1.0);
uniform vec2 light_uv = vec2(0.5, 0.4);
uniform float aspect = 0.5625;
uniform float progress = 0.0;
uniform float intensity = 1.0;
uniform float calm = 0.0;
uniform float hope = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 uv = UV;
	float tm = TIME;
	vec3 col = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, uv.y));
	vec2 p = vec2(uv.x * aspect, uv.y);

	float m1 = vnoise(p * 3.0 + vec2(tm * 0.012, tm * 0.008));
	float m2 = vnoise(p * 6.5 - vec2(tm * 0.016, -tm * 0.010));
	col += glow_color.rgb * (m1 * 0.65 + m2 * 0.35) * (0.02 + 0.04 * progress + 0.03 * calm) * intensity;

	vec2 lp = vec2(light_uv.x * aspect, light_uv.y);
	float dl = distance(p, lp);
	col += glow_color.rgb * exp(-dl * dl * 10.0) * (0.06 + 0.04 * calm) * intensity;

	float band_y = 0.22 + 0.04 * sin(uv.x * 5.0 + tm * 0.06) + 0.02 * sin(uv.x * 11.0 - tm * 0.04);
	float bd = (uv.y - band_y) * 9.0;
	float aur = exp(-bd * bd) * smoothstep(0.35, 0.75, progress) * (0.5 + 0.5 * vnoise(vec2(uv.x * 8.0 + tm * 0.04, tm * 0.03)));
	col += mix(glow_color.rgb, accent_color.rgb, uv.x) * aur * 0.16 * intensity;

	// Dawn of hope: a warm horizon glow at the top that grows slowly
	float hy = uv.y - (0.02 - 0.10 * hope);
	float dawn = exp(-max(hy, 0.0) * (9.0 - 4.0 * hope)) * hope;
	vec3 dawn_col = mix(vec3(0.55, 0.75, 1.0), vec3(1.0, 0.78, 0.55), smoothstep(0.2, 1.0, hope));
	col += dawn_col * dawn * 0.32 * intensity;

	vec2 grid = p * 70.0;
	vec2 cell = floor(grid);
	vec2 fr = fract(grid) - vec2(0.5);
	float h = hash21(cell);
	float star = step(0.975, h);
	float tw = 0.6 + 0.4 * sin(tm * (0.4 + h * 1.0) + h * 40.0);
	vec2 off = vec2(hash21(cell + vec2(7.1, 7.1)), hash21(cell + vec2(3.7, 3.7))) - vec2(0.5);
	float sv = star * (1.0 - smoothstep(0.0, 0.12, length(fr - off * 0.6))) * tw;
	col += vec3(0.80, 0.90, 1.0) * sv * (0.25 + 0.3 * smoothstep(0.0, 0.4, progress)) * (1.0 - uv.y * 0.6) * intensity;

	vec2 vc = uv - vec2(0.5);
	col *= 1.0 - dot(vc, vc) * 0.55;
	COLOR = vec4(col, 1.0);
}
"""

var mat: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(0.03, 0.05, 0.1)
	var sh := Shader.new()
	sh.code = SHADER_CODE
	mat = ShaderMaterial.new()
	mat.shader = sh
	material = mat


func set_param(param: String, value: Variant) -> void:
	if mat != null:
		mat.set_shader_parameter(param, value)
