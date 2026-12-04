extends Control
## My Light: Play, Breathe or Talk. Shake the phone for a steadying moment.
## V2.3: the shake response REUSES the existing instruction Label - same anchors, same offsets,
## no popup, no box. Instruction fades out -> bold glowing message ~3.5 s -> instruction returns.

const UI = preload("res://scripts/UI.gd")
const ShakeWords = preload("res://scripts/ShakeWords.gd")

const HOLD := 3.6

var main
var ui_nodes: Array = []
var hint: Label
var hint_text: String = ""
var _shake_busy: bool = false
var _showing_msg: bool = false
var _shake_tw: Tween = null
var _bold: FontVariation = null
var _t: float = 0.0


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.30))
	main.light.size_mul = 1.25
	main.light.wander = true
	main.light.wander_radius = 30.0
	ui_nodes.append(main.back_button(self))
	main.title_label(self, main.t("My Light"))
	var a: float = main.aff_norm()
	var mood: String = "{fire} is curious about you."
	main.light.set_base("curious")
	if a > 0.75:
		mood = "{fire} glows warmer when you are near."
		main.light.set_base("love")
	elif a > 0.4:
		mood = "{fire} knows you now."
		main.light.set_base("happy")
	elif a > 0.1:
		mood = "{fire} is getting to know you."
		main.light.set_base("calm")
	var ml: Label = UI.label(main.t(mood), 24, UI.C_MUTED)
	add_child(ml)
	UI.place(ml, 0.0, 0.5, 1.0, 0.5, 40.0, -36.0, -40.0, 30.0)
	var row := HBoxContainer.new()
	add_child(row)
	UI.place(row, 0.0, 0.58, 1.0, 0.58, 32.0, 0.0, -32.0, 260.0)
	row.add_theme_constant_override("separation", 16)
	var items: Array = [
		["Play", "touch", Color(0.55, 0.85, 1.0), "interact"],
		["Breathe", "breath", Color(0.62, 1.0, 0.88), "breathe"],
		["Talk", "chat", Color(1.0, 0.86, 0.62), "talk"],
	]
	var i: int = 0
	for it in items:
		var c: Control = UI.tile(main.t(str(it[0])), str(it[1]), it[2])
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(c)
		var target: String = it[3]
		c.connect("pressed", func() -> void:
			main.tap_feedback()
			main.go(target)
		)
		ui_nodes.append(c)
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.1 + 0.1 * float(i))
		tw.tween_property(c, "modulate:a", 1.0, 0.45)
		i += 1
	# The existing shake instruction line. Its rect never changes.
	hint_text = main.t("Feeling shaky? Shake your phone gently.")
	hint = UI.label(hint_text, 21, UI.C_FAINT)
	add_child(hint)
	UI.place(hint, 0.0, 1.0, 1.0, 1.0, 40.0, -130.0, -40.0, -60.0)
	hint.add_theme_constant_override("shadow_offset_x", 0)
	hint.add_theme_constant_override("shadow_offset_y", 0)
	_style_hint()


func _bold_font() -> FontVariation:
	if _bold == null:
		_bold = FontVariation.new()
		var base: Font = main.get_theme_default_font()
		if base == null:
			base = ThemeDB.fallback_font
		_bold.base_font = base
		_bold.variation_embolden = 0.75
		if base != null and not base.fallbacks.is_empty():
			_bold.fallbacks = base.fallbacks
	return _bold


func _style_hint() -> void:
	_showing_msg = false
	hint.text = hint_text
	hint.remove_theme_font_override("font")
	hint.add_theme_font_size_override("font_size", 21)
	hint.add_theme_color_override("font_color", UI.C_FAINT)
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	hint.add_theme_constant_override("shadow_outline_size", 0)


func _style_msg(text: String) -> void:
	_showing_msg = true
	hint.text = text
	hint.add_theme_font_override("font", _bold_font())
	hint.add_theme_font_size_override("font_size", 23)
	hint.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	hint.add_theme_color_override("font_shadow_color", Color(0.55, 0.80, 1.0, 0.45))
	hint.add_theme_constant_override("shadow_outline_size", 10)


func _pick_line() -> String:
	var arr: Array = ShakeWords.LINES.get(main.lang(), ShakeWords.LINES["en"])
	var last: int = int(main.get_meta("shake_last", -1))
	var idx: int = randi() % arr.size()
	if arr.size() > 1 and idx == last:
		idx = (idx + 1 + randi() % (arr.size() - 1)) % arr.size()
	main.set_meta("shake_last", idx)
	return str(arr[idx]).replace("{name}", main.player_name()).replace("{fire}", main.fire_name())


## Called by Main when a genuine shake is detected. Returns false while a message is still running.
func on_shake() -> bool:
	if _shake_busy or not is_inside_tree() or main.page != self:
		return false
	_shake_busy = true
	var text: String = _pick_line()
	_shake_tw = create_tween()
	_shake_tw.tween_property(hint, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_callback(func() -> void: _style_msg(text))
	_shake_tw.tween_property(hint, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_interval(HOLD)
	_shake_tw.tween_property(hint, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_callback(_style_hint)
	_shake_tw.tween_property(hint, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_callback(func() -> void: _shake_busy = false)
	return true


func shake_busy() -> bool:
	return _shake_busy


func _process(delta: float) -> void:
	if _showing_msg:
		_t += delta
		hint.add_theme_color_override("font_shadow_color", Color(0.55, 0.80, 1.0, 0.34 + 0.14 * sin(_t * 2.4)))


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed and not main.over_ui(e.position, ui_nodes) and e.position.distance_to(main.light.position) < main.light.hit_radius():
			main.light.set_expr("giggle", 1.0)
			main.light.pulse(0.5)
			main.audio.fx("giggle", -6.0)
			main.haptic_named("giggle")


func on_back() -> bool:
	return false


func on_exit() -> void:
	if _shake_tw != null and _shake_tw.is_valid():
		_shake_tw.kill()
	_shake_busy = false


func autotest() -> void:
	var r0: Rect2 = hint.get_rect()
	if not on_shake():
		push_error("AUTOTEST shake: first shake refused")
	if on_shake():
		push_error("AUTOTEST shake: messages stacked")
	await main.wait(1.2)
	if hint.text == hint_text:
		push_error("AUTOTEST shake: message not shown")
	if hint.get_rect() != r0:
		push_error("AUTOTEST shake: instruction moved")
	await main.wait(5.0)
	if hint.text != hint_text:
		push_error("AUTOTEST shake: instruction not restored")
