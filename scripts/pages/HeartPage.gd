extends Control
## Your Heart (V2.3): a dedicated daily check-in between the player and the Light.
## Shown INSTEAD of Home on the first opening of a new local day - Home is never built behind it.
## Flow: one question -> choose -> Light reacts -> random supportive tagline + "Tap to enter the game"
##       -> tap enters Home at once, or Home opens automatically 3 seconds after the tagline appears.

const UI = preload("res://scripts/UI.gd")
const HeartUI = preload("res://scripts/HeartUI.gd")

const AUTO_ENTER := 3.0

var main
var state: String = "ask"
var question: Label
var grid: GridContainer
var answer_btns: Dictionary = {}
var not_now: Button
var tagline: Label
var tap_label: Label
var chosen: String = ""
var _enter_left: float = -1.0
var _reply_age: float = 0.0
var _t: float = 0.0
var _entering: bool = false


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.28))
	main.light.size_mul = 1.15
	main.light.wander = true
	main.light.wander_radius = 14.0
	main.light.wander_speed = 0.6
	main.light.breathe_speed = 0.8
	main.light.set_base("curious")
	main.light.set_expr("happy", 1.4)
	main.sky_calm_target = 0.6
	main.audio.pad_db = -11.0

	question = UI.label(main.t("How is your heart today, {name}?"), 32, UI.C_TEXT)
	add_child(question)
	UI.place(question, 0.0, 0.45, 1.0, 0.45, 48.0, -60.0, -48.0, 36.0)
	question.modulate.a = 0.0

	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	UI.place(grid, 0.0, 0.52, 1.0, 0.52, 56.0, 0.0, -56.0, 290.0)
	var i: int = 0
	for st in HeartUI.STATES:
		var s: String = st
		var b: Button = _answer_button(s)
		grid.add_child(b)
		answer_btns[s] = b
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.75 + 0.07 * float(i))
		tw.tween_property(b, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		i += 1

	not_now = Button.new()
	not_now.text = main.t("Not now")
	not_now.flat = true
	not_now.focus_mode = Control.FOCUS_NONE
	not_now.add_theme_font_size_override("font_size", 20)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		not_now.add_theme_color_override(cn, Color(0.64, 0.71, 0.82, 0.45))
	add_child(not_now)
	UI.place(not_now, 0.3, 1.0, 0.7, 1.0, 0.0, -110.0, 0.0, -56.0)
	not_now.pressed.connect(_skip)
	not_now.modulate.a = 0.0

	tagline = UI.label("", 31, Color(1.0, 0.95, 0.88))
	add_child(tagline)
	UI.place(tagline, 0.0, 0.54, 1.0, 0.54, 56.0, -70.0, -56.0, 50.0)
	tagline.add_theme_color_override("font_shadow_color", Color(1.0, 0.85, 0.6, 0.0))
	tagline.add_theme_constant_override("shadow_offset_x", 0)
	tagline.add_theme_constant_override("shadow_offset_y", 0)
	tagline.add_theme_constant_override("shadow_outline_size", 10)
	tagline.modulate.a = 0.0
	tap_label = UI.label(main.t("Tap to enter the game"), 21, Color(0.64, 0.71, 0.82))
	add_child(tap_label)
	UI.place(tap_label, 0.0, 0.54, 1.0, 0.54, 56.0, 62.0, -56.0, 104.0)
	tap_label.modulate.a = 0.0

	var tw2 := create_tween()
	tw2.tween_interval(0.35)
	tw2.tween_property(question, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	tw2.parallel().tween_property(not_now, "modulate:a", 1.0, 1.2).set_delay(0.9)


func _answer_style(col: Color, alpha: float, border: float) -> StyleBoxFlat:
	var sb: StyleBoxFlat = UI.box(Color(col.r, col.g, col.b, alpha), Color(col.r, col.g, col.b, border), 40, 1, 16, 14)
	return sb


func _answer_button(s: String) -> Button:
	var col: Color = HeartUI.COLORS[s]
	var b := Button.new()
	b.text = main.t(s)
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 82)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_stylebox_override("normal", _answer_style(col, 0.07, 0.32))
	b.add_theme_stylebox_override("hover", _answer_style(col, 0.11, 0.42))
	b.add_theme_stylebox_override("pressed", _answer_style(col, 0.24, 0.70))
	b.add_theme_stylebox_override("disabled", _answer_style(col, 0.24, 0.70))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(cn, col.lerp(Color(1, 1, 1), 0.55))
	b.button_down.connect(func() -> void:
		if state != "ask":
			return
		main.haptic(22, 0.35)
		main.light.look(b.get_global_rect().get_center(), 1.2)
		main.light.set_palette(main.theme_data()["core"], (main.theme_data()["aura"] as Color).lerp(col, 0.25))
	)
	b.pressed.connect(func() -> void: _choose(s))
	return b


func _choose(s: String) -> void:
	if state != "ask":
		return
	state = "reply"
	chosen = s
	var col: Color = HeartUI.COLORS[s]
	HeartUI.record(main, s)
	main.set_meta("heart_asked_day", main.today())
	for k in answer_btns.keys():
		var b: Button = answer_btns[k]
		b.disabled = true
		var tw := create_tween()
		tw.tween_property(b, "modulate:a", 0.0, 0.25 if str(k) != s else 0.6).set_trans(Tween.TRANS_SINE)
	var tq := create_tween()
	tq.tween_property(question, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	tq.parallel().tween_property(not_now, "modulate:a", 0.0, 0.3)
	tq.tween_callback(func() -> void:
		grid.visible = false
		not_now.visible = false
	)
	# The Light answers: soft colour shift, expression, gentle rise and one calm ring.
	var lt = main.light
	var v: Vector2 = main.vs()
	lt.go_to(Vector2(v.x * 0.5, v.y * 0.34))
	lt.wander_radius = 8.0
	lt.set_palette(main.theme_data()["core"], (main.theme_data()["aura"] as Color).lerp(col, 0.38))
	lt.set_base(str(HeartUI.EXPR[s]))
	lt.set_expr(str(HeartUI.EXPR[s]) if s != "Good" else "giggle", 2.4)
	lt.pulse(0.5)
	lt.burst(10, col)
	if s == "Hopeful" or s == "Good":
		lt.warmth = clampf(float(lt.warmth) + 0.25, 0.0, 1.0)
	main.ripple(lt.position, col, 230.0, 1.8, 2.0)
	main.audio.fx("coo", -7.0)
	if s == "Low" or s == "Heavy" or s == "Tired":
		main.haptic_named("heart")
	else:
		main.haptic_named("happy")
	get_tree().create_timer(0.9).timeout.connect(_show_reply)


func _show_reply() -> void:
	if not is_inside_tree() or main.page != self or _entering:
		return
	tagline.text = HeartUI.pick_tagline(main, chosen)
	var tw := create_tween()
	tw.tween_property(tagline, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(tap_label, "modulate:a", 0.75, 0.6).set_trans(Tween.TRANS_SINE)
	_reply_age = 0.0
	_enter_left = AUTO_ENTER


func _skip() -> void:
	if state != "ask":
		return
	main.set_meta("heart_asked_day", main.today())
	_enter()


func _enter() -> void:
	if _entering or main.page != self:
		return
	_entering = true
	_enter_left = -1.0
	main.audio.fx("drop", -14.0)
	main.go("home")


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open() or _entering:
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if not e.pressed:
			return
		if state == "reply" and _enter_left >= 0.0 and _reply_age > 0.35:
			_enter()
			get_viewport().set_input_as_handled()
		elif state == "ask" and e.position.distance_to(main.light.position) < main.light.hit_radius():
			main.light.set_expr("giggle", 0.9)
			main.light.pulse(0.4)
			main.audio.fx("giggle", -8.0)
			main.haptic_named("giggle")


func _process(delta: float) -> void:
	_t += delta
	if state == "reply" and _enter_left >= 0.0:
		_reply_age += delta
		_enter_left -= delta
		var g: float = 0.28 + 0.14 * sin(_t * 2.2)
		tagline.add_theme_color_override("font_shadow_color", Color(1.0, 0.85, 0.6, g))
		tap_label.modulate.a = 0.55 + 0.2 * sin(_t * 2.6)
		if _enter_left <= 0.0:
			_enter()


func on_back() -> bool:
	if state == "ask":
		main.set_meta("heart_asked_day", main.today())
	_enter()
	return true


func on_exit() -> void:
	_enter_left = -1.0
	main.sky_calm_target = 0.0


func autotest() -> void:
	await main.wait(1.2)
	_choose("Hopeful")
	await main.wait(1.4)
	if tagline.text == "" or tagline.modulate.a <= 0.0:
		push_error("AUTOTEST heart page: tagline missing")
	if not HeartUI.answered_today(main):
		push_error("AUTOTEST heart page: answer not saved")
	_enter_left = 99.0
