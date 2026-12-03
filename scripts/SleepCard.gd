extends PanelContainer
## A Sleep track card. Grows with its text (titles wrap cleanly), shows a soft selected glow,
## and only fires on a real tap - never after a scrolling drag.

signal pressed

const UI = preload("res://scripts/UI.gd")
const TouchScroll = preload("res://scripts/TouchScroll.gd")

var accent: Color = Color(0.55, 0.85, 1.0)
var selected: bool = false
var available: bool = true
var _pressing: bool = false
var _down_global: Vector2 = Vector2.ZERO
var _down_ms: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func build(title: String, sub: String, icon_name: String, acc: Color, avail: bool) -> void:
	accent = acc
	available = avail
	custom_minimum_size = Vector2(0, 104)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	var ic: Control = UI.icon(icon_name, 50, Color(acc, 1.0 if avail else 0.4))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	col.add_child(UI.label(title, 26, UI.C_TEXT if avail else UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	if sub != "":
		col.add_child(UI.label(sub, 19, UI.C_MUTED if avail else UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	_restyle()


func set_selected(on: bool) -> void:
	selected = on
	_restyle()


func _restyle() -> void:
	var bg: Color = Color(1, 1, 1, 0.045)
	var bd: Color = Color(1, 1, 1, 0.09)
	if selected:
		bg = Color(accent.r, accent.g, accent.b, 0.12)
		bd = Color(accent.r, accent.g, accent.b, 0.42)
	if _pressing:
		bg.a += 0.06
	var sb: StyleBoxFlat = UI.box(bg, bd, 30, 1, 24, 18)
	if selected:
		sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.16)
		sb.shadow_size = 12
	add_theme_stylebox_override("panel", sb)
	modulate.a = 1.0 if available else 0.62


func cancel_press() -> void:
	if _pressing:
		_pressing = false
		_restyle()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_pressing = true
			_down_global = mb.global_position
			_down_ms = Time.get_ticks_msec()
			_restyle()
		else:
			var was: bool = _pressing
			_pressing = false
			_restyle()
			var scrolled: bool = TouchScroll.last_scroll_ms > _down_ms
			if was and not scrolled and Rect2(Vector2.ZERO, size).has_point(mb.position) and mb.global_position.distance_to(_down_global) < 30.0:
				pressed.emit()
	elif event is InputEventMouseMotion and _pressing:
		var mm: InputEventMouseMotion = event
		if mm.global_position.distance_to(_down_global) > 30.0:
			cancel_press()
