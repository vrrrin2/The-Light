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
	var s: float = minf(size.x, size.y)
	if s <= 2.0:
		s = minf(custom_minimum_size.x, custom_minimum_size.y)
	if s <= 2.0:
		return
	var c: Vector2 = size * 0.5
	if size.x <= 2.0:
		c = custom_minimum_size * 0.5
	var r: float = s * 0.40
	var w: float = maxf(2.0, s * 0.055)
	match icon:
		"spark":
			_spark(c, r, w)
		"orb":
			draw_arc(c, r, 0.0, TAU, 64, color, w, true)
			draw_circle(c, r * 0.36, Color(color, 0.95))
			draw_arc(c, r * 0.66, -2.3, -1.0, 24, Color(color, 0.55), w * 0.8, true)
		"moon":
			_moon(c, r, w)
		"gear":
			draw_arc(c, r * 0.58, 0.0, TAU, 48, color, w, true)
			draw_arc(c, r * 0.20, 0.0, TAU, 24, color, w, true)
			for i in range(8):
				var a: float = TAU * float(i) / 8.0
				var d := Vector2(cos(a), sin(a))
				draw_line(c + d * r * 0.70, c + d * r * 0.98, color, w * 1.5, true)
		"back":
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.25, -r * 0.62), c + Vector2(-r * 0.38, 0.0), c + Vector2(r * 0.25, r * 0.62)]), color, w, true)
		"chev":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.2, -r * 0.5), c + Vector2(r * 0.3, 0.0), c + Vector2(-r * 0.2, r * 0.5)]), color, w, true)
		"breath":
			for k in range(3):
				var pts := PackedVector2Array()
				var yoff: float = (float(k) - 1.0) * r * 0.55
				for i in range(25):
					var f: float = float(i) / 24.0
					pts.append(c + Vector2(-r + 2.0 * r * f, yoff + sin(f * TAU) * r * 0.14))
				draw_polyline(pts, Color(color, 1.0 - float(k) * 0.25), w, true)
		"chat":
			_chat(c, r, w)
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
		"home":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.75, -r * 0.05), c + Vector2(0.0, -r * 0.75), c + Vector2(r * 0.75, -r * 0.05)]), color, w, true)
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.55, -r * 0.2), c + Vector2(-r * 0.55, r * 0.7), c + Vector2(r * 0.55, r * 0.7), c + Vector2(r * 0.55, -r * 0.2)]), color, w, true)
		"close":
			draw_line(c + Vector2(-r * 0.5, -r * 0.5), c + Vector2(r * 0.5, r * 0.5), color, w, true)
			draw_line(c + Vector2(r * 0.5, -r * 0.5), c + Vector2(-r * 0.5, r * 0.5), color, w, true)
		"heart":
			_heart(c, r, w)
		"sun":
			draw_arc(c, r * 0.38, 0.0, TAU, 40, color, w, true)
			for i in range(8):
				var a2: float = TAU * float(i) / 8.0
				var d2 := Vector2(cos(a2), sin(a2))
				draw_line(c + d2 * r * 0.62, c + d2 * r * 0.92, color, w, true)
		"cloud":
			draw_arc(c + Vector2(-r * 0.32, r * 0.1), r * 0.36, PI * 0.5, PI * 1.5, 24, color, w, true)
			draw_arc(c + Vector2(r * 0.05, -r * 0.12), r * 0.44, PI * 1.05, PI * 1.95, 24, color, w, true)
			draw_arc(c + Vector2(r * 0.42, r * 0.12), r * 0.34, PI * 1.5, PI * 2.5, 24, color, w, true)
			draw_line(c + Vector2(-r * 0.32, r * 0.46), c + Vector2(r * 0.42, r * 0.46), color, w, true)
		_:
			draw_arc(c, r, 0.0, TAU, 48, color, w, true)


func _spark(c: Vector2, r: float, w: float) -> void:
	var pts := PackedVector2Array()
	for i in range(9):
		var a: float = -PI * 0.5 + TAU * float(i) / 8.0
		var rr: float = r if i % 2 == 0 else r * 0.26
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_polyline(pts, color, w, true)
	draw_circle(c, r * 0.10, color)


func _moon(c: Vector2, r: float, w: float) -> void:
	var c1: Vector2 = c
	var r1: float = r * 0.92
	var c2: Vector2 = c + Vector2(r * 0.42, -r * 0.28)
	var r2: float = r * 0.78
	var d: float = c1.distance_to(c2)
	var a: float = (r1 * r1 - r2 * r2 + d * d) / (2.0 * d)
	var h: float = sqrt(maxf(0.0, r1 * r1 - a * a))
	var dir: Vector2 = (c2 - c1) / d
	var p: Vector2 = c1 + dir * a
	var perp := Vector2(-dir.y, dir.x)
	var i1: Vector2 = p + perp * h
	var base: float = (c1 - c2).angle()
	var half1: float = absf(wrapf((i1 - c1).angle() - base, -PI, PI))
	draw_arc(c1, r1, base - half1, base + half1, 48, color, w, true)
	var half2: float = absf(wrapf((i1 - c2).angle() - base, -PI, PI))
	draw_arc(c2, r2, base - half2, base + half2, 40, color, w, true)


func _chat(c: Vector2, r: float, w: float) -> void:
	var x0: float = c.x - r * 0.85
	var x1: float = c.x + r * 0.85
	var y0: float = c.y - r * 0.6
	var y1: float = c.y + r * 0.4
	var k: float = r * 0.3
	var pts := PackedVector2Array()
	var corners := [Vector2(x1 - k, y0 + k), Vector2(x1 - k, y1 - k), Vector2(x0 + k, y1 - k), Vector2(x0 + k, y0 + k)]
	var starts := [-PI * 0.5, 0.0, PI * 0.5, PI]
	for ci in range(4):
		var cc: Vector2 = corners[ci]
		var st: float = starts[ci]
		for j in range(7):
			var a: float = st + (PI * 0.5) * float(j) / 6.0
			pts.append(cc + Vector2(cos(a), sin(a)) * k)
	pts.append(pts[0])
	draw_polyline(pts, color, w, true)
	draw_polyline(PackedVector2Array([Vector2(c.x - r * 0.35, y1), Vector2(c.x - r * 0.55, y1 + r * 0.42), Vector2(c.x - r * 0.05, y1)]), color, w, true)
	for i in range(3):
		draw_circle(Vector2(c.x - r * 0.35 + r * 0.35 * float(i), c.y - r * 0.1), w * 0.75, color)


func _heart(c: Vector2, r: float, w: float) -> void:
	var pts := PackedVector2Array()
	for i in range(49):
		var t: float = TAU * float(i) / 48.0
		var x: float = 16.0 * pow(sin(t), 3.0)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		pts.append(c + Vector2(x, y) * (r / 17.0))
	draw_polyline(pts, color, w, true)
