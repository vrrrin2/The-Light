extends Node2D
const UIHelper = preload("res://scripts/UI.gd")
## An energy orb in Keep It Alive. Shows its remaining time as a thin ring.

var frac: float = 1.0
var hold_frac: float = 0.0
var col: Color = Color(0.6, 0.85, 1.0)
var gold: bool = false
var t: float = 0.0
var spr_glow: Sprite2D
var spr_core: Sprite2D


func init(tex: Texture2D, c: Color, is_gold: bool) -> void:
	col = c
	gold = is_gold
	t = randf() * 10.0
	spr_glow = Sprite2D.new()
	spr_glow.texture = tex
	spr_glow.material = UIHelper.add_material()
	spr_glow.modulate = Color(c, 0.5)
	add_child(spr_glow)
	spr_core = Sprite2D.new()
	spr_core.texture = tex
	spr_core.material = UIHelper.add_material()
	spr_core.modulate = Color(1, 1, 1, 0.95)
	add_child(spr_core)


func _process(delta: float) -> void:
	t += delta
	var base: float = 1.15 if gold else 0.85
	var b: float = 1.0 + 0.07 * sin(t * 4.0)
	if spr_glow != null:
		spr_glow.scale = Vector2.ONE * base * b
		spr_core.scale = Vector2.ONE * (0.30 if gold else 0.22) * (1.0 + 0.05 * sin(t * 6.0))
	queue_redraw()


func _draw() -> void:
	var r: float = 50.0 if gold else 40.0
	draw_arc(Vector2.ZERO, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(frac, 0.0, 1.0), 56, Color(col, 0.38), 2.0, true)
	if hold_frac > 0.0:
		draw_arc(Vector2.ZERO, r + 9.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(hold_frac, 0.0, 1.0), 56, Color(1.0, 0.9, 0.62, 0.95), 4.0, true)
