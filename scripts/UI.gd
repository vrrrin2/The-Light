extends RefCounted
## Shared minimal UI helpers for The Light.

const IconScript = preload("res://scripts/Icon.gd")

const C_TEXT := Color(0.91, 0.95, 1.0)
const C_MUTED := Color(0.62, 0.69, 0.80)
const C_FAINT := Color(0.62, 0.69, 0.80, 0.55)
const C_ACCENT := Color(0.55, 0.85, 1.0)
const C_WARM := Color(1.0, 0.86, 0.62)


static func box(bg: Color, border: Color, radius: int, bw: int = 1, pad_h: int = 24, pad_v: int = 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	s.anti_aliasing = true
	s.corner_detail = 12
	return s


static func label(text: String, font_size: int, color: Color = C_TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func style_pill(b: Button, primary: bool) -> void:
	var bg: Color = Color(1, 1, 1, 0.055)
	var bd: Color = Color(1, 1, 1, 0.16)
	var fc: Color = C_TEXT
	if primary:
		bg = Color(0.55, 0.85, 1.0, 0.16)
		bd = Color(0.55, 0.85, 1.0, 0.6)
		fc = Color(0.93, 0.98, 1.0)
	b.add_theme_stylebox_override("normal", box(bg, bd, 44, 1, 36, 18))
	b.add_theme_stylebox_override("hover", box(Color(bg.r, bg.g, bg.b, bg.a + 0.04), bd, 44, 1, 36, 18))
	b.add_theme_stylebox_override("pressed", box(Color(bg.r, bg.g, bg.b, bg.a + 0.12), Color(bd.r, bd.g, bd.b, 0.9), 44, 1, 36, 18))
	b.add_theme_stylebox_override("disabled", box(Color(bg.r, bg.g, bg.b, bg.a * 0.5), Color(bd.r, bd.g, bd.b, 0.06), 44, 1, 36, 18))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fc)
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
	b.add_theme_color_override("font_focus_color", fc)
	b.add_theme_color_override("font_disabled_color", C_FAINT)


static func pill(text: String, font_size: int = 30, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", font_size)
	style_pill(b, primary)
	return b


static func icon(icon_name: String, icon_size: float, color: Color = C_TEXT) -> Control:
	var ic: Control = IconScript.new()
	ic.set("icon", icon_name)
	ic.set("color", color)
	ic.custom_minimum_size = Vector2(icon_size, icon_size)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return ic


static func icon_button(icon_name: String, btn_size: float = 88.0, color: Color = C_TEXT) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(btn_size, btn_size)
	b.add_theme_stylebox_override("normal", box(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.10), int(btn_size * 0.5), 1, 0, 0))
	b.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.14), int(btn_size * 0.5), 1, 0, 0))
	b.add_theme_stylebox_override("pressed", box(Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.25), int(btn_size * 0.5), 1, 0, 0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic: Control = icon(icon_name, btn_size * 0.5, color)
	b.add_child(ic)
	ic.set_anchors_preset(Control.PRESET_CENTER)
	ic.offset_left = -btn_size * 0.25
	ic.offset_top = -btn_size * 0.25
	ic.offset_right = btn_size * 0.25
	ic.offset_bottom = btn_size * 0.25
	return b


static func card(title: String, sub: String, icon_name: String, accent: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 150)
	b.add_theme_stylebox_override("normal", box(Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.10), 36, 1, 30, 20))
	b.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.14), 36, 1, 30, 20))
	b.add_theme_stylebox_override("pressed", box(Color(accent.r, accent.g, accent.b, 0.14), Color(accent.r, accent.g, accent.b, 0.55), 36, 1, 30, 20))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 34
	row.offset_right = -30
	row.offset_top = 0
	row.offset_bottom = 0
	row.add_theme_constant_override("separation", 28)
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(84, 84)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ring)
	var ic: Control = icon(icon_name, 84, accent)
	ring.add_child(ic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	col.add_child(label(title, 34, C_TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	col.add_child(label(sub, 23, C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var chev: Control = icon("chev", 34, Color(1, 1, 1, 0.35))
	chev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chev)
	return b


static func line_edit(placeholder: String, max_len: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.max_length = max_len
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(0, 88)
	e.add_theme_font_size_override("font_size", 32)
	e.add_theme_color_override("font_color", C_TEXT)
	e.add_theme_color_override("font_placeholder_color", Color(0.62, 0.69, 0.80, 0.45))
	e.add_theme_color_override("caret_color", C_ACCENT)
	e.add_theme_stylebox_override("normal", box(Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.12), 30, 1, 28, 14))
	e.add_theme_stylebox_override("focus", box(Color(1, 1, 1, 0.07), Color(0.55, 0.85, 1.0, 0.55), 30, 1, 28, 14))
	e.add_theme_stylebox_override("read_only", box(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.06), 30, 1, 28, 14))
	return e


static func place(c: Control, al: float, at: float, ar: float, ab: float, ol: float = 0.0, ot: float = 0.0, orr: float = 0.0, ob: float = 0.0) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = orr
	c.offset_bottom = ob


static func soft_tex(px: int, hard: float = 0.15, soft: bool = false) -> GradientTexture2D:
	var g := Gradient.new()
	if soft:
		g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.0)])
	else:
		g.offsets = PackedFloat32Array([0.0, hard, 0.55, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.width = px
	tx.height = px
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	return tx


static func add_material() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m
