extends Node2D
## A soft expanding ring used for touch feedback.

var r: float = 8.0
var a: float = 0.5
var col: Color = Color(0.7, 0.9, 1.0)
var w: float = 2.0


func start(c: Color, max_r: float, dur: float, width: float = 2.0) -> void:
	col = c
	w = width
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "r", max_r, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "a", 0.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(col, a), w, true)
