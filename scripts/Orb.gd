extends Node2D
## A drop of light in Keep It Alive. Kinds: tap, gold (hold), drift (swipe), shadow (leave it), twin.

const UIHelper = preload("res://scripts/UI.gd")

var frac: float = 1.0
var hold_frac: float = 0.0
var col: Color = Color(0.6, 0.85, 1.0)
var kind: String = "tap"
var t: float = 0.0
var spr: Sprite2D


func init(tex: Texture2D, c: Color, k: String) -> void:
	col = c
	kind = k
	t = randf() * 10.0
	spr = Sprite2D.new()
	spr.texture = tex
	if kind != "shadow":
		spr.material = UIHelper.add_material()
	spr.modulate = Color(c, 0.55 if kind != "shadow" else 0.45)
	add_child(spr)


func _process(delta: float) -> void:
	t += delta
	var base: float = 0.62
	if kind == "gold":
		base = 0.8
	elif kind == "shadow":
		base = 0.7
	if spr != null:
		spr.scale = Vector2.ONE * base * (1.0 + 0.05 * sin(t * 2.4))
	queue_redraw()


func _draw() -> void:
	var r: float = 34.0
	if kind == "gold":
		r = 42.0
	if kind == "shadow":
		for i in range(3):
			var a: float = t * 0.8 + float(i) * TAU / 3.0
			draw_arc(Vector2(cos(a), sin(a)) * 6.0, 18.0 + float(i) * 5.0, a, a + 2.4, 18, Color(0.55, 0.58, 0.68, 0.35), 3.0, true)
		return
	draw_circle(Vector2.ZERO, r * 0.32, Color(col.lerp(Color(1, 1, 1), 0.35), 0.75))
	draw_arc(Vector2.ZERO, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(frac, 0.0, 1.0), 48, Color(col, 0.32), 2.0, true)
	if kind == "twin":
		draw_arc(Vector2.ZERO, r + 8.0, 0.0, TAU, 48, Color(col, 0.22), 1.5, true)
	if hold_frac > 0.0:
		draw_arc(Vector2.ZERO, r + 9.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(hold_frac, 0.0, 1.0), 48, Color(1.0, 0.9, 0.65, 0.8), 4.0, true)
