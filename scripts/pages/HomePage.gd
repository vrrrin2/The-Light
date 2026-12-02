extends Control
## Home: the fire greets you by name, asks about your heart once a day, and offers three paths.

const UI = preload("res://scripts/UI.gd")
const Words = preload("res://scripts/Words.gd")

var main
var ui_nodes: Array = []
var mood_box: VBoxContainer
var sub_label: Label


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
	var g: Label = UI.label("%s, %s" % [main.t(greet), main.player_name()], 36, UI.C_TEXT)
	add_child(g)
	UI.place(g, 0.0, 0.32, 1.0, 0.32, 40.0, -40.0, -40.0, 20.0)
	var sub_text: String = main.line(Words.WELCOME_BACK) if int(main.profile.get("visits", 0)) > 1 else main.t("{fire} is here with you.")
	sub_label = UI.label(sub_text, 24, UI.C_MUTED)
	add_child(sub_label)
	UI.place(sub_label, 0.0, 0.32, 1.0, 0.32, 40.0, 22.0, -40.0, 100.0)

	var list := VBoxContainer.new()
	add_child(list)
	UI.place(list, 0.0, 0.43, 1.0, 1.0, 40.0, 0.0, -40.0, -150.0)
	list.add_theme_constant_override("separation", 18)

	if str(main.profile.get("mood_day", "")) != main.today():
		mood_box = VBoxContainer.new()
		mood_box.add_theme_constant_override("separation", 10)
		list.add_child(mood_box)
		mood_box.add_child(UI.label(main.t("How is your heart today?"), 25, UI.C_WARM))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		mood_box.add_child(row)
		for md in [["happy", "Happy"], ["calm", "Calm"], ["heavy", "Heavy"]]:
			var key: String = md[0]
			var b: Button = main.pill(main.t(str(md[1])), 24, false)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size = Vector2(0, 70)
			row.add_child(b)
			b.pressed.connect(_mood.bind(key))
		ui_nodes.append(mood_box)

	var cards: Array = [
		["Keep It Alive", "Help {fire} grow from a spark to a sun.", "flame", Color(0.55, 0.82, 1.0), "keep"],
		["My Light", "Play  ·  Breathe  ·  Talk with {fire}", "touch", Color(0.55, 0.92, 0.88), "mylight"],
		["Quiet Together", "No goals. {fire} stays with you.", "moon", Color(0.78, 0.72, 1.0), "quiet"],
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
		tw.tween_interval(0.12 + 0.1 * float(i))
		tw.tween_property(c, "modulate:a", 1.0, 0.45)
		i += 1

	var gear: Button = main.icon_button("gear", 84.0)
	add_child(gear)
	UI.place(gear, 0.0, 1.0, 0.0, 1.0, 36.0, -128.0, 120.0, -44.0)
	gear.pressed.connect(func() -> void: main.go("settings"))
	ui_nodes.append(gear)
	var best: int = int(main.profile.get("best", 0))
	if best > 0:
		var bl: Label = UI.label("%s  %d" % [main.t("Best"), best], 23, UI.C_FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
		add_child(bl)
		UI.place(bl, 0.5, 1.0, 1.0, 1.0, 0.0, -110.0, -44.0, -62.0)
	if main.is_web:
		var fs: Label = UI.label(main.t("Double-tap for full screen"), 19, Color(0.64, 0.71, 0.82, 0.35))
		add_child(fs)
		UI.place(fs, 0.25, 1.0, 0.75, 1.0, 0.0, -50.0, 0.0, -14.0)


func _mood(key: String) -> void:
	main.profile["mood_day"] = main.today()
	main.save_profile()
	main.journal_add("mood_" + key, 1.0)
	var pool: Dictionary = Words.MOOD_REPLY[key]
	sub_label.text = main.line(pool)
	main.light.set_expr("love" if key == "heavy" else "happy", 2.5)
	main.light.pulse(0.5)
	main.audio.fx("chimes", -8.0)
	main.haptic_named("happy")
	if mood_box != null:
		var tw := create_tween()
		tw.tween_property(mood_box, "modulate:a", 0.0, 0.4)
		tw.tween_callback(mood_box.queue_free)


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
		main.audio.note(randi_range(3, 7), -8.0)
		main.haptic_named("giggle")


func on_back() -> bool:
	return false


func autotest() -> void:
	_poke(main.light.position)
	if mood_box != null:
		_mood("calm")
	await main.wait(0.4)
