extends Control
## Talk: mood chips with short inspiring stories, plus a gentle offline chat in English or Bangla.

const UI = preload("res://scripts/UI.gd")
const Words = preload("res://scripts/Words.gd")

var main
var ui_nodes: Array = []
var scroll: ScrollContainer
var list: VBoxContainer
var input: LineEdit
var send_b: Button
var bar: HBoxContainer
var chips: HBoxContainer
var typing_row: Control = null
var busy: bool = false
var last_pick: Dictionary = {}
var _kb_offset: float = 0.0


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, 118.0))
	main.light.size_mul = 0.42
	main.light.wander = true
	main.light.wander_radius = 8.0
	main.light.stiffness = 10.0
	main.audio.pad_db = -19.0
	ui_nodes.append(main.back_button(self))

	chips = HBoxContainer.new()
	add_child(chips)
	UI.place(chips, 0.0, 0.0, 1.0, 0.0, 24.0, 206.0, -24.0, 286.0)
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 12)
	var bn: bool = _lang() == "bn"
	var chip_defs: Array = [
		["low", "মন খারাপ" if bn else "Feeling low"],
		["happy", "আমি খুশি" if bn else "I'm happy"],
		["energy", "শক্তি দরকার" if bn else "Need energy"],
	]
	for cd in chip_defs:
		var b: Button = main.pill(cd[1], 23, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		b.clip_text = true
		chips.add_child(b)
		b.pressed.connect(_on_chip.bind(str(cd[0]), str(cd[1])))
	ui_nodes.append(chips)

	scroll = ScrollContainer.new()
	add_child(scroll)
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 24.0, 304.0, -24.0, -150.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)

	bar = HBoxContainer.new()
	add_child(bar)
	UI.place(bar, 0.0, 1.0, 1.0, 1.0, 24.0, -132.0, -24.0, -36.0)
	bar.add_theme_constant_override("separation", 14)
	input = UI.line_edit("Write to your light...", 300)
	input.alignment = HORIZONTAL_ALIGNMENT_LEFT
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.add_theme_font_size_override("font_size", 28)
	bar.add_child(input)
	send_b = main.icon_button("send", 96.0)
	bar.add_child(send_b)
	send_b.pressed.connect(_on_send)
	input.text_submitted.connect(func(_t: String) -> void: _on_send())
	ui_nodes.append(bar)

	var hello: String
	if _lang() == "bn":
		hello = "হ্যালো %s। আমি এখানে আছি। আজ মনটা কেমন?" % main.player_name()
	else:
		hello = "Hi %s. I'm here. How are you feeling today?" % main.player_name()
	_reply_later(hello, 0.6)


func _lang() -> String:
	return str(main.profile.get("lang", "auto"))


func on_back() -> bool:
	if input.has_focus():
		input.release_focus()
		DisplayServer.virtual_keyboard_hide()
	return false


# ------------------------------------------------------------------ chat
func _on_chip(kind: String, label_text: String) -> void:
	if busy:
		return
	_add_bubble(label_text, true)
	var use_bn: bool = _lang() == "bn"
	var pool: Array = Words.MOOD_BN[kind] if use_bn else Words.MOOD_EN[kind]
	_reply_later(_pick(kind + ("_bn" if use_bn else "_en"), pool), -1.0)


func _on_send() -> void:
	var text: String = input.text.strip_edges()
	if text == "" or busy:
		return
	input.text = ""
	_add_bubble(text, true)
	_reply_later(_respond(text), -1.0)


func _respond(text: String) -> String:
	var low: String = text.to_lower()
	var has_bengali: bool = false
	for ch in text:
		var code: int = ch.unicode_at(0)
		if code >= 0x0980 and code <= 0x09FF:
			has_bengali = true
			break
	var tokens: PackedStringArray = _tokens(low)
	var cat: String = "default"
	var banglish: bool = false
	for entry in Words.KEYWORDS:
		var c: String = entry[0]
		var words: Array = entry[1]
		var found: bool = false
		for w in words:
			var ws: String = w
			if ws.length() <= 3:
				if tokens.has(ws):
					found = true
			elif low.find(ws) != -1:
				found = true
			if found:
				if Words.BANGLISH.has(ws):
					banglish = true
				break
		if found:
			cat = c
			break
	var lang: String = _lang()
	var use_bn: bool = lang == "bn" or (lang == "auto" and (has_bengali or banglish))
	var pool: Array = Words.REPLY_BN[cat] if use_bn else Words.REPLY_EN[cat]
	var line: String = _pick(cat + ("_bn" if use_bn else "_en"), pool)
	if cat == "crisis":
		main.haptic(30, 0.3)
	return line


func _tokens(s: String) -> PackedStringArray:
	var clean: String = s
	for p in [".", ",", "!", "?", ";", ":", "\"", "'", "(", ")", "।"]:
		clean = clean.replace(p, " ")
	var out := PackedStringArray()
	for t in clean.split(" ", false):
		out.append(t)
	return out


func _pick(key: String, pool: Array) -> String:
	if pool.is_empty():
		return "..."
	var last: int = int(last_pick.get(key, -1))
	var i: int = randi() % pool.size()
	if pool.size() > 1 and i == last:
		i = (i + 1) % pool.size()
	last_pick[key] = i
	var s: String = pool[i]
	return s.replace("{name}", main.player_name())


func _reply_later(text: String, delay: float) -> void:
	busy = true
	var d: float = delay
	if d < 0.0:
		d = clampf(0.6 + float(text.length()) * 0.008, 0.8, 1.9)
	_show_typing()
	await main.wait(d)
	if not is_inside_tree():
		return
	_hide_typing()
	_add_bubble(text, false)
	main.light.pulse(0.6)
	main.audio.note(randi_range(4, 7), -16.0)
	main.haptic(8, 0.2)
	busy = false


func _show_typing() -> void:
	_hide_typing()
	typing_row = _make_row("·  ·  ·", false)
	main.light.breathe_speed = 3.0


func _hide_typing() -> void:
	if typing_row != null and is_instance_valid(typing_row):
		typing_row.queue_free()
	typing_row = null
	main.light.breathe_speed = 1.0


func _add_bubble(text: String, mine: bool) -> void:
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
		panel.add_theme_stylebox_override("panel", UI.box(Color(0.55, 0.85, 1.0, 0.14), Color(0.55, 0.85, 1.0, 0.30), 30, 1, 26, 16))
	else:
		panel.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.10), 30, 1, 26, 16))
	var lab: Label = UI.label(text, 27, UI.C_TEXT if not mine else Color(0.92, 0.98, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	var f: Font = main.get_theme_default_font()
	var max_w: float = maxf(240.0, main.vs().x - 48.0 - 140.0 - 52.0)
	var w: float = max_w
	if f != null:
		w = minf(max_w, f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 8.0)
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


func _process(_delta: float) -> void:
	# keep the input bar above the on-screen keyboard (Android)
	var kb: int = DisplayServer.virtual_keyboard_get_height()
	var target: float = 0.0
	if kb > 0:
		var win_h: float = float(DisplayServer.window_get_size().y)
		if win_h > 0.0:
			target = float(kb) * main.vs().y / win_h
	_kb_offset = lerpf(_kb_offset, target, 0.3)
	bar.offset_top = -132.0 - _kb_offset
	bar.offset_bottom = -36.0 - _kb_offset
	scroll.offset_bottom = -150.0 - _kb_offset


func autotest() -> void:
	await main.wait(1.0)
	_on_chip("low", "Feeling low")
	await main.wait(2.2)
	_on_chip("happy", "I'm happy")
	await main.wait(2.2)
	_on_chip("energy", "Need energy")
	await main.wait(2.2)
	for msg in ["hello", "I feel so sad and alone", "আমার মন খারাপ", "mon kharap lagche", "I'm stressed about exams", "thank you", "random words here"]:
		input.text = msg
		_on_send()
		await main.wait(2.2)
	main.profile["lang"] = "bn"
	_on_chip("energy", "শক্তি দরকার")
	await main.wait(2.2)
	main.profile["lang"] = "auto"
	if list.get_child_count() < 10:
		push_error("AUTOTEST talk: too few messages")
