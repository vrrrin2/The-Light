extends Control
## Talk: a fire that listens. No internet needed. It reflects what you share, asks you to tell more,
## and gently offers calm. Two quick moods: Feeling happy / Feeling low.

const UI = preload("res://scripts/UI.gd")
const Words = preload("res://scripts/Words.gd")

var main
var ui_nodes: Array = []
var scroll: ScrollContainer
var list: VBoxContainer
var input: LineEdit
var bar: HBoxContainer
var listen_label: Label
var typing_row: Control = null
var action_row: HBoxContainer = null
var busy: bool = false
var mood: String = ""
var turns: int = 0
var last: Dictionary = {}
var _kb_offset: float = 0.0
var _listen_t: float = 0.0


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, 228.0))
	main.light.size_mul = 0.55
	main.light.wander = true
	main.light.wander_radius = 8.0
	main.light.stiffness = 10.0
	main.light.set_base("calm")
	main.audio.pad_db = -12.0
	ui_nodes.append(main.back_button(self))
	main.title_label(self, main.t("Talk with {fire}"))

	var chips := HBoxContainer.new()
	add_child(chips)
	UI.place(chips, 0.0, 0.0, 1.0, 0.0, 24.0, 310.0, -24.0, 390.0)
	chips.add_theme_constant_override("separation", 12)
	for cd in [["happy", "Feeling happy"], ["low", "Feeling low"]]:
		var kind: String = cd[0]
		var b: Button = main.pill(main.t(str(cd[1])), 25, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		chips.add_child(b)
		b.pressed.connect(_on_chip.bind(kind, b.text))
	ui_nodes.append(chips)

	scroll = ScrollContainer.new()
	add_child(scroll)
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 22.0, 404.0, -22.0, -186.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)

	listen_label = UI.label(main.t("{fire} is listening..."), 22, UI.C_ACCENT)
	add_child(listen_label)
	UI.place(listen_label, 0.0, 1.0, 1.0, 1.0, 30.0, -178.0, -30.0, -138.0)
	listen_label.modulate.a = 0.0

	bar = HBoxContainer.new()
	add_child(bar)
	UI.place(bar, 0.0, 1.0, 1.0, 1.0, 22.0, -130.0, -22.0, -36.0)
	bar.add_theme_constant_override("separation", 12)
	input = UI.line_edit(main.t("Tell {fire} anything..."), 500)
	input.alignment = HORIZONTAL_ALIGNMENT_LEFT
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.add_theme_font_size_override("font_size", 27)
	bar.add_child(input)
	var send_b: Button = main.icon_button("send", 94.0)
	bar.add_child(send_b)
	send_b.pressed.connect(_on_send)
	input.text_submitted.connect(func(_t: String) -> void: _on_send())
	input.text_changed.connect(_on_typing)
	ui_nodes.append(bar)

	_say([main.line(Words.TALK["hello"])], 0.7)


func on_back() -> bool:
	if input.has_focus():
		input.release_focus()
		DisplayServer.virtual_keyboard_hide()
	return false


# ------------------------------------------------------------------ the listening conversation
func _on_typing(_t: String) -> void:
	_listen_t = 1.6
	main.light.look(Vector2(main.vs().x * 0.5, main.vs().y), 1.6)


func _pick(key: String) -> String:
	var pool: Dictionary = Words.TALK[key]
	return _pick_pool(key, pool)


func _pick_pool(key: String, pool: Dictionary) -> String:
	var arr: Array = pool.get(main.lang(), pool.get("en", []))
	if arr.is_empty():
		return ""
	var i: int = randi() % arr.size()
	if arr.size() > 1 and int(last.get(key, -1)) == i:
		i = (i + 1) % arr.size()
	last[key] = i
	return str(arr[i]).replace("{fire}", main.fire_name()).replace("{name}", main.player_name())


func _on_chip(kind: String, label_text: String) -> void:
	if busy:
		return
	mood = kind
	turns = 0
	_clear_actions()
	_bubble(label_text, true)
	if kind == "happy":
		main.light.set_base("happy")
		_say([_pick("open_happy"), _pick("ask_happy")], -1.0)
	else:
		main.light.set_base("love")
		_say([_pick("open_low"), _pick("ask_low")], -1.0)


func _on_send() -> void:
	var text: String = input.text.strip_edges()
	if text == "" or busy:
		return
	input.text = ""
	_listen_t = 0.0
	_clear_actions()
	_bubble(text, true)
	turns += 1
	var low: String = " " + text.to_lower() + " "
	if _has_any(low, Words.CRISIS_WORDS):
		main.haptic(80, 0.6)
		_say([_pick("crisis")], -1.0)
		return
	if mood == "":
		if _has_any(low, Words.LOW_WORDS):
			mood = "low"
			main.light.set_base("love")
		elif _has_any(low, Words.HAPPY_WORDS):
			mood = "happy"
			main.light.set_base("happy")
	if _has_any(low, Words.THANK_WORDS):
		_say([_pick("thanks")], -1.0)
		return
	if turns == 1 and text.length() < 16 and _has_any(low, Words.GREET_WORDS):
		_say([_pick("greet")], -1.0)
		return
	var parts: Array = []
	var topic: String = _topic(low)
	if topic != "":
		parts.append(_pick_pool("t_" + topic, Words.TOPIC_LINES[topic]))
	elif text.length() > 140:
		parts.append(_pick("long"))
	elif text.length() < 14:
		parts.append(_pick("short"))
	elif mood == "happy":
		parts.append(_pick("reflect_happy"))
	elif mood == "low":
		parts.append(_pick("reflect_low"))
	else:
		parts.append(_pick("listen") + " " + _pick("reflect"))
	var offer: bool = false
	if turns >= 6 and turns % 6 == 0:
		parts.append(_pick("close"))
	elif mood != "happy" and turns % 3 == 0:
		parts.append(_pick("breathe_offer"))
		offer = true
	elif randf() < 0.8:
		parts.append(_pick("ask_happy") if mood == "happy" and randf() < 0.5 else _pick("more"))
	await _say(parts, -1.0)
	if offer and is_inside_tree():
		_offer_actions()


func _has_any(low: String, words: Array) -> bool:
	for w in words:
		var ws: String = str(w)
		if ws.length() <= 3:
			if low.find(" " + ws + " ") != -1 or low.find(" " + ws + ",") != -1 or low.find(" " + ws + ".") != -1:
				return true
		elif low.find(ws) != -1:
			return true
	return false


func _topic(low: String) -> String:
	for k in Words.TOPICS.keys():
		if _has_any(low, Words.TOPICS[k]):
			return str(k)
	return ""


## Fire replies one bubble at a time, like someone thinking before speaking.
func _say(parts: Array, first_delay: float) -> void:
	busy = true
	var first: bool = true
	for p in parts:
		var txt: String = str(p)
		if txt == "":
			continue
		_show_typing()
		var d: float = first_delay if first and first_delay >= 0.0 else clampf(0.7 + float(txt.length()) * 0.012, 0.9, 2.2)
		first = false
		await main.wait(d)
		if not is_inside_tree():
			return
		_hide_typing()
		_bubble(txt, false)
		main.light.pulse(0.35)
		main.light.set_expr("love" if mood == "low" else "happy", 1.0)
		main.audio.note(randi_range(3, 6), -12.0)
		main.haptic(25, 0.35)
	busy = false


func _offer_actions() -> void:
	_clear_actions()
	action_row = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	list.add_child(action_row)
	var a: Button = main.pill(main.t("Breathe together"), 24, true)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(a)
	a.pressed.connect(func() -> void: main.go("breathe"))
	var b: Button = main.pill(main.t("Keep talking"), 24, false)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(b)
	b.pressed.connect(func() -> void:
		_clear_actions()
		_say([_pick("more")], 0.6)
	)
	_scroll_down()


func _clear_actions() -> void:
	if action_row != null and is_instance_valid(action_row):
		action_row.queue_free()
	action_row = null


func _show_typing() -> void:
	_hide_typing()
	typing_row = _make_row("·  ·  ·", false)
	main.light.breathe_speed = 2.5
	_scroll_down()


func _hide_typing() -> void:
	if typing_row != null and is_instance_valid(typing_row):
		typing_row.queue_free()
	typing_row = null
	main.light.breathe_speed = 1.0


func _bubble(text: String, mine: bool) -> void:
	var row: Control = _make_row(text, mine)
	row.modulate.a = 0.0
	create_tween().tween_property(row, "modulate:a", 1.0, 0.35)
	_scroll_down()


func _make_row(text: String, mine: bool) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_child(row)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if mine:
		panel.add_theme_stylebox_override("panel", UI.box(Color(0.55, 0.85, 1.0, 0.14), Color(0.55, 0.85, 1.0, 0.30), 28, 1, 24, 14))
	else:
		panel.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.10), 28, 1, 24, 14))
	var lab: Label = UI.label(text, 26, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	var f: Font = main.get_theme_default_font()
	var max_w: float = maxf(240.0, main.vs().x - 44.0 - 110.0 - 48.0)
	var w: float = max_w
	if f != null:
		w = minf(max_w, f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 10.0)
	lab.custom_minimum_size = Vector2(maxf(40.0, w), 0)
	panel.add_child(lab)
	if mine:
		row.add_child(spacer)
		row.add_child(panel)
	else:
		row.add_child(panel)
		row.add_child(spacer)
	return row


func _scroll_down() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


func _process(delta: float) -> void:
	var kb: int = DisplayServer.virtual_keyboard_get_height()
	var target: float = 0.0
	if kb > 0:
		var win_h: float = float(DisplayServer.window_get_size().y)
		if win_h > 0.0:
			target = float(kb) * main.vs().y / win_h
	_kb_offset = lerpf(_kb_offset, target, 0.3)
	bar.offset_top = -130.0 - _kb_offset
	bar.offset_bottom = -36.0 - _kb_offset
	listen_label.offset_top = -178.0 - _kb_offset
	listen_label.offset_bottom = -138.0 - _kb_offset
	scroll.offset_bottom = -186.0 - _kb_offset
	_listen_t = maxf(0.0, _listen_t - delta)
	var la: float = 1.0 if _listen_t > 0.0 else 0.0
	listen_label.modulate.a = move_toward(listen_label.modulate.a, la, delta * 3.0)
	if _listen_t > 0.0:
		main.light.set_expr("calm", 0.3)


func autotest() -> void:
	await main.wait(1.0)
	_on_chip("low", "Feeling low")
	while busy:
		await main.wait(0.2)
	for msg in ["my work is so stressful", "hi", "I feel alone", "thank you", "মন খারাপ", "ok"]:
		input.text = msg
		_on_send()
		while busy:
			await main.wait(0.2)
