extends Control
## Home (V2.2): the Light greets you by name and offers three calm paths.
## Small secondary controls sit together at the bottom: Sleep | Settings | Heart.
## Your Heart never changes this layout: the daily question is a popup on the overlay layer,
## and its reply temporarily reuses the EXISTING tagline Label below the greeting.

const UI = preload("res://scripts/UI.gd")
const Words = preload("res://scripts/Words.gd")
const HeartUI = preload("res://scripts/HeartUI.gd")

var main
var ui_nodes: Array = []
var tagline: Label
var normal_tagline: String = ""
var _tag_tween: Tween = null


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.19))
	main.light.size_mul = 1.0
	main.light.wander = true
	main.light.wander_radius = 22.0
	main.light.set_base("calm")
	main.light.set_expr("happy", 1.4)

	var hour: int = int(Time.get_datetime_dict_from_system().get("hour", 12))
	var greet: String = "Hello"
	if hour >= 5 and hour < 12:
		greet = "Good morning"
	elif hour >= 12 and hour < 17:
		greet = "Good afternoon"
	elif hour >= 17 and hour < 22:
		greet = "Good evening"
	else:
		greet = "A quiet night"
	var g: Label = UI.label("%s, %s" % [main.t(greet), main.player_name()], 34, UI.C_TEXT)
	add_child(g)
	UI.place(g, 0.0, 0.32, 1.0, 0.32, 40.0, -40.0, -40.0, 14.0)
	normal_tagline = main.line(Words.WELCOME_BACK) if int(main.profile.get("visits", 0)) > 1 else main.t("{fire} is here with you.")
	tagline = UI.label(normal_tagline, 23, UI.C_MUTED)
	tagline.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tagline.clip_text = true
	add_child(tagline)
	UI.place(tagline, 0.0, 0.32, 1.0, 0.32, 40.0, 16.0, -40.0, 86.0)

	var list := VBoxContainer.new()
	add_child(list)
	UI.place(list, 0.0, 0.43, 1.0, 1.0, 40.0, 0.0, -40.0, -156.0)
	list.add_theme_constant_override("separation", 16)
	var cards: Array = [
		["Keep It Alive", "Help {fire} grow from a spark to a sun.", "flame", Color(0.55, 0.82, 1.0), "keep"],
		["My Light", "Play  ·  Breathe  ·  Talk with {fire}", "touch", Color(0.55, 0.92, 0.88), "mylight"],
		["Quiet Together", "No goals. {fire} stays with you.", "star", Color(0.78, 0.72, 1.0), "quiet"],
	]
	var i: int = 0
	for cd in cards:
		var c: Control = UI.card(main.t(str(cd[0])), main.t(str(cd[1])), str(cd[2]), cd[3])
		list.add_child(c)
		ui_nodes.append(c)
		var target: String = cd[4]
		c.connect("pressed", func() -> void:
			main.tap_feedback()
			main.go(target)
		)
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.12 + 0.08 * float(i))
		tw.tween_property(c, "modulate:a", 1.0, 0.45)
		i += 1

	var bar := HBoxContainer.new()
	add_child(bar)
	UI.place(bar, 0.0, 1.0, 0.0, 1.0, 32.0, -124.0, 32.0 + 76.0 * 3.0 + 20.0 * 2.0, -48.0)
	bar.add_theme_constant_override("separation", 20)
	var sleep_b: Button = main.icon_button("moon", 76.0)
	bar.add_child(sleep_b)
	sleep_b.pressed.connect(func() -> void: main.go("sleep"))
	var gear: Button = main.icon_button("gear", 76.0)
	bar.add_child(gear)
	gear.pressed.connect(func() -> void: main.go("settings"))
	var heart: Button = UI.icon_button("heart", 76.0, Color(1.0, 0.70, 0.78))
	heart.pressed.connect(main.tap_feedback)
	bar.add_child(heart)
	heart.pressed.connect(func() -> void: HeartUI.show_history(main))
	ui_nodes.append(bar)

	var best: int = int(main.profile.get("best", 0))
	if best > 0:
		var bl: Label = UI.label("%s  %d" % [main.t("Best"), best], 22, UI.C_FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
		add_child(bl)
		UI.place(bl, 0.55, 1.0, 1.0, 1.0, 0.0, -108.0, -40.0, -64.0)

	HeartUI.migrate(main)
	if not HeartUI.answered_today(main):
		get_tree().create_timer(1.3).timeout.connect(_ask_heart)


func _ask_heart() -> void:
	if is_inside_tree() and main.page == self and not main.dialog_open():
		HeartUI.maybe_ask(main)


## Shows a supportive line in the EXISTING tagline position for ~3.5 s, then restores the normal tagline.
## Only text and opacity change - the Label keeps its anchors, offsets and size, so nothing moves.
func show_heart_line(text: String) -> void:
	if tagline == null or not is_instance_valid(tagline):
		return
	if _tag_tween != null and _tag_tween.is_valid():
		_tag_tween.kill()
	var heart_col: Color = Color(1.0, 0.86, 0.72)
	_tag_tween = create_tween()
	_tag_tween.tween_property(tagline, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_tag_tween.tween_callback(func() -> void:
		tagline.text = text
		tagline.add_theme_color_override("font_color", heart_col)
	)
	_tag_tween.tween_property(tagline, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_tag_tween.tween_interval(3.5)
	_tag_tween.tween_property(tagline, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	_tag_tween.tween_callback(func() -> void:
		tagline.text = normal_tagline
		tagline.add_theme_color_override("font_color", UI.C_MUTED)
	)
	_tag_tween.tween_property(tagline, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed and not main.over_ui(e.position, ui_nodes):
			_poke(e.position)


func _poke(pos: Vector2) -> void:
	if pos.distance_to(main.light.position) < main.light.hit_radius():
		main.light.set_expr("giggle", 1.0)
		main.light.pulse(0.5)
		main.audio.fx("giggle", -6.0)
		main.haptic_named("giggle")


func on_back() -> bool:
	return false


func autotest() -> void:
	_poke(main.light.position)
	await main.wait(1.6)
	main.close_dialog()
	var r0: Rect2 = tagline.get_rect()
	HeartUI.record(main, "Hopeful")
	if not HeartUI.answered_today(main):
		push_error("AUTOTEST heart: answer not saved")
	show_heart_line(HeartUI.reply_for(main, "Hopeful"))
	await main.wait(1.2)
	if tagline.get_rect() != r0:
		push_error("AUTOTEST heart: tagline moved")
	if tagline.text == normal_tagline:
		push_error("AUTOTEST heart: tagline not replaced")
	await main.wait(4.8)
	if tagline.text != normal_tagline:
		push_error("AUTOTEST heart: tagline not restored")
	HeartUI.show_history(main)
	await main.wait(0.3)
	main.close_dialog()
