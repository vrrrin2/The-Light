extends Control
## Minimal line icons drawn in code, so they stay sharp at every size.

var icon: String = "orb":
	set(v):
		icon = v
		queue_redraw()
var color: Color = Color(0.91, 0.95, 1.0):
	set(v):
		color = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var sz: Vector2 = size
	if sz.x <= 2.0:
		sz = custom_minimum_size
	var s: float = minf(sz.x, sz.y)
	if s <= 2.0:
		return
	var c: Vector2 = sz * 0.5
	var r: float = s * 0.40
	var w: float = maxf(2.0, s * 0.055)
	match icon:
		"flame":
			var fp := PackedVector2Array()
			for i in range(33):
				var a2: float = TAU * float(i) / 32.0
				var x: float = sin(a2)
				var y: float = -cos(a2)
				var p := Vector2(x * r * 0.62, y * r * 0.55)
				if y < 0.0:
					var k: float = -y
					p = Vector2(x * r * 0.62 * (1.0 - 0.6 * pow(k, 1.6)), -k * r * 0.55 * (1.0 + 0.9 * pow(k, 1.6)))
				fp.append(c + Vector2(0, r * 0.3) + p)
			draw_polyline(fp, color, w, true)
		"orb":
			draw_arc(c, r * 0.62, 0.0, TAU, 40, color, w, true)
			draw_arc(c, r * 0.95, -0.6, 0.9, 20, Color(color, 0.6), w, true)
			draw_circle(c + Vector2(r * 0.85, -r * 0.45), w * 1.1, color)
		"bird":
			draw_arc(c + Vector2(0, r * 0.15), r * 0.45, 0.0, TAU, 32, color, w, true)
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.4, 0), c + Vector2(-r * 0.95, -r * 0.45), c + Vector2(-r * 0.6, r * 0.1)]), color, w, true)
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.4, 0), c + Vector2(r * 0.95, -r * 0.45), c + Vector2(r * 0.6, r * 0.1)]), color, w, true)
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.1, -r * 0.28), c + Vector2(0, -r * 0.8), c + Vector2(r * 0.1, -r * 0.28)]), color, w, true)
		"moon":
			draw_arc(c, r * 0.9, PI * 0.35, PI * 1.65, 40, color, w, true)
			draw_arc(c + Vector2(r * 0.42, 0), r * 0.62, PI * 0.62, PI * 1.38, 30, color, w, true)
		"gear":
			draw_arc(c, r * 0.58, 0.0, TAU, 48, color, w, true)
			draw_arc(c, r * 0.20, 0.0, TAU, 24, color, w, true)
			for i in range(8):
				var a3: float = TAU * float(i) / 8.0
				var d := Vector2(cos(a3), sin(a3))
				draw_line(c + d * r * 0.70, c + d * r * 0.98, color, w * 1.5, true)
		"heart":
			var hp := PackedVector2Array()
			for i in range(49):
				var th: float = TAU * float(i) / 48.0
				var hx: float = 16.0 * pow(sin(th), 3.0)
				var hy: float = -(13.0 * cos(th) - 5.0 * cos(2.0 * th) - 2.0 * cos(3.0 * th) - cos(4.0 * th))
				hp.append(c + Vector2(hx, hy) * (r / 17.0))
			draw_polyline(hp, color, w, true)
		"back":
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.25, -r * 0.62), c + Vector2(-r * 0.38, 0.0), c + Vector2(r * 0.25, r * 0.62)]), color, w, true)
		"chev":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.2, -r * 0.5), c + Vector2(r * 0.3, 0.0), c + Vector2(-r * 0.2, r * 0.5)]), color, w, true)
		"breath":
			for k2 in range(3):
				var bp := PackedVector2Array()
				var yoff: float = (float(k2) - 1.0) * r * 0.55
				for i in range(25):
					var f: float = float(i) / 24.0
					bp.append(c + Vector2(-r + 2.0 * r * f, yoff + sin(f * TAU) * r * 0.14))
				draw_polyline(bp, Color(color, 1.0 - float(k2) * 0.25), w, true)
		"chat":
			draw_arc(c + Vector2(0, -r * 0.1), r * 0.8, 0.0, TAU, 48, color, w, true)
			draw_line(c + Vector2(-r * 0.45, r * 0.55), c + Vector2(-r * 0.7, r * 0.95), color, w, true)
			for i in range(3):
				draw_circle(c + Vector2(-r * 0.35 + r * 0.35 * float(i), -r * 0.1), w * 0.8, color)
		"touch":
			draw_circle(c, r * 0.2, color)
			draw_arc(c, r * 0.52, 0.0, TAU, 48, Color(color, 0.75), w, true)
			draw_arc(c, r * 0.9, 0.0, TAU, 64, Color(color, 0.38), w, true)
		"send":
			draw_line(c + Vector2(-r * 0.7, 0.0), c + Vector2(r * 0.6, 0.0), color, w, true)
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.1, -r * 0.55), c + Vector2(r * 0.7, 0.0), c + Vector2(r * 0.1, r * 0.55)]), color, w, true)
		"pause":
			draw_line(c + Vector2(-r * 0.3, -r * 0.55), c + Vector2(-r * 0.3, r * 0.55), color, w * 1.3, true)
			draw_line(c + Vector2(r * 0.3, -r * 0.55), c + Vector2(r * 0.3, r * 0.55), color, w * 1.3, true)
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, -r * 0.6), c + Vector2(r * 0.6, 0), c + Vector2(-r * 0.35, r * 0.6)]), color)
		"stop":
			draw_rect(Rect2(c - Vector2(r * 0.48, r * 0.48), Vector2(r * 0.96, r * 0.96)), color, true)
		"help":
			draw_arc(c + Vector2(0, -r * 0.25), r * 0.38, PI * 1.0, PI * 2.4, 24, color, w, true)
			draw_line(c + Vector2(r * 0.05, r * 0.05), c + Vector2(0, r * 0.32), color, w, true)
			draw_circle(c + Vector2(0, r * 0.62), w * 0.75, color)
		"chart":
			draw_line(c + Vector2(-r * 0.8, r * 0.8), c + Vector2(r * 0.8, r * 0.8), color, w, true)
			draw_line(c + Vector2(-r * 0.5, r * 0.8), c + Vector2(-r * 0.5, r * 0.1), color, w * 1.6, true)
			draw_line(c + Vector2(0, r * 0.8), c + Vector2(0, -r * 0.6), color, w * 1.6, true)
			draw_line(c + Vector2(r * 0.5, r * 0.8), c + Vector2(r * 0.5, -r * 0.15), color, w * 1.6, true)
		"lantern":
			draw_line(c + Vector2(-r * 0.25, -r * 0.85), c + Vector2(r * 0.25, -r * 0.85), color, w, true)
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.35, -r * 0.7), c + Vector2(-r * 0.55, r * 0.1), c + Vector2(-r * 0.35, r * 0.75), c + Vector2(r * 0.35, r * 0.75), c + Vector2(r * 0.55, r * 0.1), c + Vector2(r * 0.35, -r * 0.7), c + Vector2(-r * 0.35, -r * 0.7)]), color, w, true)
			draw_circle(c + Vector2(0, r * 0.1), r * 0.14, color)
		"star":
			var sp := PackedVector2Array()
			for i in range(11):
				var a4: float = -PI * 0.5 + TAU * float(i) / 10.0
				var rr: float = r if i % 2 == 0 else r * 0.42
				sp.append(c + Vector2(cos(a4), sin(a4)) * rr)
			draw_polyline(sp, color, w, true)
		"book":
			draw_polyline(PackedVector2Array([c + Vector2(0, -r * 0.55), c + Vector2(-r * 0.85, -r * 0.7), c + Vector2(-r * 0.85, r * 0.6), c + Vector2(0, r * 0.75), c + Vector2(r * 0.85, r * 0.6), c + Vector2(r * 0.85, -r * 0.7), c + Vector2(0, -r * 0.55), c + Vector2(0, r * 0.75)]), color, w, true)
		"wave":
			for k3 in range(2):
				var wp := PackedVector2Array()
				for i in range(25):
					var f2: float = float(i) / 24.0
					wp.append(c + Vector2(-r + 2.0 * r * f2, (float(k3) - 0.5) * r * 0.7 + sin(f2 * TAU * 1.5) * r * 0.2))
				draw_polyline(wp, color, w, true)
		"card":
			draw_rect(Rect2(c - Vector2(r * 0.7, r * 0.85), Vector2(r * 1.4, r * 1.7)), color, false, w)
			draw_circle(c + Vector2(0, -r * 0.2), r * 0.22, color)
			draw_line(c + Vector2(-r * 0.4, r * 0.4), c + Vector2(r * 0.4, r * 0.4), color, w, true)
		_:
			draw_arc(c, r, 0.0, TAU, 48, color, w, true)
