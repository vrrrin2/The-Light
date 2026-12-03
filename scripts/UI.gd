extends RefCounted
## Shared minimal UI helpers for The Light.

const IconScript = preload("res://scripts/Icon.gd")
const CardScript = preload("res://scripts/Card.gd")
const ScrollScript = preload("res://scripts/TouchScroll.gd")

const C_TEXT := Color(0.91, 0.95, 1.0)
const C_MUTED := Color(0.64, 0.71, 0.82)
const C_FAINT := Color(0.64, 0.71, 0.82, 0.6)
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
	b.add_theme_stylebox_override("normal", box(bg, bd, 40, 1, 22, 16))
	b.add_theme_stylebox_override("hover", box(Color(bg.r, bg.g, bg.b, bg.a + 0.04), bd, 40, 1, 22, 16))
	b.add_theme_stylebox_override("pressed", box(Color(bg.r, bg.g, bg.b, bg.a + 0.12), Color(bd.r, bd.g, bd.b, 0.9), 40, 1, 22, 16))
	b.add_theme_stylebox_override("disabled", box(Color(bg.r, bg.g, bg.b, bg.a * 0.5), Color(bd.r, bd.g, bd.b, 0.06), 40, 1, 22, 16))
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
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	b.add_theme_stylebox_override("disabled", box(Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.05), int(btn_size * 0.5), 1, 0, 0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic: Control = icon(icon_name, btn_size * 0.5, color)
	b.add_child(ic)
	ic.set_anchors_preset(Control.PRESET_CENTER)
	ic.offset_left = -btn_size * 0.25
	ic.offset_top = -btn_size * 0.25
	ic.offset_right = btn_size * 0.25
	ic.offset_bottom = btn_size * 0.25
	return b


## A tappable card that grows with its text, so taglines always fit inside the box.
static func card(title: String, sub: String, icon_name: String, accent: Color) -> Control:
	var c: Control = CardScript.new()
	c.call("build_row", title, sub, icon_name, accent)
	return c


static func tile(title: String, icon_name: String, accent: Color) -> Control:
	var c: Control = CardScript.new()
	c.call("build_tile", title, icon_name, accent)
	return c


## A vertical scroll area that scrolls reliably with a finger on Android and mobile web.
static func scroll_area() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var helper: Node = ScrollScript.new()
	sc.add_child(helper)
	helper.call("attach", sc)
	return sc


static func line_edit(placeholder: String, max_len: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.max_length = max_len
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(0, 86)
	e.add_theme_font_size_override("font_size", 30)
	e.add_theme_color_override("font_color", C_TEXT)
	e.add_theme_color_override("font_placeholder_color", Color(0.64, 0.71, 0.82, 0.45))
	e.add_theme_color_override("caret_color", C_ACCENT)
	e.add_theme_stylebox_override("normal", box(Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.12), 30, 1, 26, 12))
	e.add_theme_stylebox_override("focus", box(Color(1, 1, 1, 0.07), Color(0.55, 0.85, 1.0, 0.55), 30, 1, 26, 12))
	e.add_theme_stylebox_override("read_only", box(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.06), 30, 1, 26, 12))
	return e


static func slider(min_v: float, max_v: float, step_v: float, value: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step_v
	s.value = value
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(0, 64)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.10)
	track.set_corner_radius_all(6)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.55, 0.85, 1.0, 0.55)
	fill.set_corner_radius_all(6)
	fill.content_margin_top = 5
	fill.content_margin_bottom = 5
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var img := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(40):
		for x in range(40):
			var d: float = Vector2(x - 19.5, y - 19.5).length()
			if d < 17.0:
				img.set_pixel(x, y, Color(0.9, 0.97, 1.0, clampf(17.0 - d, 0.0, 1.0)))
	var tex := ImageTexture.create_from_image(img)
	s.add_theme_icon_override("grabber", tex)
	s.add_theme_icon_override("grabber_highlight", tex)
	return s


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
