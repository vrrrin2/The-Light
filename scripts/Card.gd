extends PanelContainer
## A tappable card whose height follows its text (no overflow, even in Bangla).

signal pressed

const IconScript = preload("res://scripts/Icon.gd")

var accent: Color = Color(0.55, 0.85, 1.0)
var _sb_normal: StyleBoxFlat
var _sb_down: StyleBoxFlat
var _down: bool = false
var _down_pos: Vector2 = Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _styles(pad_h: int, pad_v: int) -> void:
	_sb_normal = _box(Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.10), pad_h, pad_v)
	_sb_down = _box(Color(accent.r, accent.g, accent.b, 0.14), Color(accent.r, accent.g, accent.b, 0.55), pad_h, pad_v)
	add_theme_stylebox_override("panel", _sb_normal)


func _box(bg: Color, bd: Color, ph: int, pv: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bd
	s.set_border_width_all(1)
	s.set_corner_radius_all(36)
	s.content_margin_left = ph
	s.content_margin_right = ph
	s.content_margin_top = pv
	s.content_margin_bottom = pv
	s.anti_aliasing = true
	return s


func _lab(text: String, fs: int, col: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _ic(n: String, s: float, c: Color) -> Control:
	var ic: Control = IconScript.new()
	ic.set("icon", n)
	ic.set("color", c)
	ic.custom_minimum_size = Vector2(s, s)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic


func build_row(title: String, sub: String, icon_name: String, acc: Color) -> void:
	accent = acc
	_styles(28, 24)
	custom_minimum_size = Vector2(0, 140)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 24)
	add_child(row)
	var ic: Control = _ic(icon_name, 76, acc)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	col.add_child(_lab(title, 32, Color(0.91, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT))
	col.add_child(_lab(sub, 22, Color(0.64, 0.71, 0.82), HORIZONTAL_ALIGNMENT_LEFT))
	var chev: Control = _ic("chev", 30, Color(1, 1, 1, 0.35))
	chev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chev)


func build_tile(title: String, icon_name: String, acc: Color) -> void:
	accent = acc
	_styles(10, 26)
	custom_minimum_size = Vector2(0, 210)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 16)
	add_child(col)
	var ic: Control = _ic(icon_name, 80, acc)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(ic)
	col.add_child(_lab(title, 27, Color(0.91, 0.95, 1.0), HORIZONTAL_ALIGNMENT_CENTER))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_down = true
			_down_pos = mb.position
			add_theme_stylebox_override("panel", _sb_down)
		else:
			add_theme_stylebox_override("panel", _sb_normal)
			if _down and Rect2(Vector2.ZERO, size).has_point(mb.position) and mb.position.distance_to(_down_pos) < 40.0:
				pressed.emit()
			_down = false
	elif event is InputEventMouseMotion and _down:
		var mm: InputEventMouseMotion = event
		if mm.position.distance_to(_down_pos) > 40.0:
			_down = false
			add_theme_stylebox_override("panel", _sb_normal)
