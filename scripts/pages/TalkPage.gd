extends Control
## Talk with Nur: AI replies (Google Gemini, free) that are positive, motivating and peaceful.
## Works offline too, with Nur's own short lines.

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
var note_label: Label
var typing_row: Control = null
var busy: bool = false
var last_pick: Dictionary = {}
var history: Array = []
var pending_fallback: String = ""
var _kb_offset: float = 0.0
var _typing_t: float = 0.0


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, 120.0))
	main.light.size_mul = 0.5
	main.light.wander = true
	main.light.wander_radius = 8.0
	main.light.stiffness = 10.0
	main.light.set_base("calm")
	main.audio.pad_db = -20.0
	ui_nodes.append(main.back_button(self))
	main.ai.replied.connect(_on_ai)

	chips = HBoxContainer.new()
	add_child(chips)
	UI.place(chips, 0.0, 0.0, 1.0, 0.0, 24.0, 210.0, -24.0, 290.0)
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
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 24.0, 306.0, -24.0, -184.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)

	note_label = UI.label("", 19, Color(0.62, 0.69, 0.80, 0.45))
	add_child(note_label)
	UI.place(note_label, 0.0, 1.0, 1.0, 1.0, 30.0, -176.0, -30.0, -140.0)
	if main.ai.available():
		note_label.text = "Nur's replies are written by Google Gemini AI. Please don't share private details."
	else:
		note_label.text = "Offline mode: Nur replies with its own short lines."

	bar = HBoxContainer.new()
	add_child(bar)
	UI.place(bar, 0.0, 1.0, 1.0, 1.0, 24.0, -132.0, -24.0, -36.0)
	bar.add_theme_constant_override("separation", 14)
	input = UI.line_edit("Write to Nur...", 400)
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
		hello = "হ্যালো %s, আমি নূর। আমি এখানে আছি। আজ মনটা কেমন?" % main.player_name()
	else:
		hello = "Hi %s, I'm Nur. I'm here with you. How are you feeling today?" % main.player_name()
	_reply_local(hello, 0.6)


func _lang() -> String:
	return str(main.profile.get("lang", "auto"))


func on_exit() -> void:
	if main.ai.replied.is_connected(_on_ai):
		main.ai.replied.disconnect(_on_ai)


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
	var fallback: String = _pick(kind + ("_bn" if use_bn else "_en"), pool)
	var ask: String = label_text
	match kind:
		"low":
			ask = "I'm feeling low. Please comfort me and share a very short uplifting story."
		"happy":
			ask = "I'm happy today! Celebrate with me and help me keep this feeling."
		"energy":
			ask = "I need energy and motivation. Give me a short, gentle push to start."
	if use_bn:
		ask += " (Reply in Bangla.)"
	_ask(ask, label_text, fallback)


func _on_send() -> void:
	var text: String = input.text.strip_edges()
	if text == "" or busy:
		return
	input.text = ""
	_add_bubble(text, true)
	var local: Array = _offline(text)
	if str(local[0]) == "crisis":
		history.append({"me": true, "text": text})
		_reply_local(str(local[1]), -1.0)
		return
	_ask(text, text, str(local[1]))


func _ask(prompt_text: String, shown_text: String, fallback: String) -> void:
	busy = true
	pending_fallback = fallback
	history.append({"me": true, "text": prompt_text})
	while history.size() > 12:
		history.pop_front()
	_show_typing()
	if main.ai.available():
		var sys_text: String = main.ai.system_prompt(main.player_name(), int(main.profile.get("age", 0)), _lang())
		main.ai.ask(history, sys_text)
	else:
		await main.wait(clampf(0.6 + float(fallback.length()) * 0.008, 0.8, 1.8))
		if is_inside_tree():
			_on_ai("")
	var _unused: String = shown_text


func _on_ai(text: String) -> void:
	if not is_inside_tree() or not busy:
		return
	var reply: String = text
	if reply == "":
		reply = pending_fallback
	history.append({"me": false, "text": reply})
	_hide_typing()
	_add_bubble(reply, false)
	_react()
	busy = false


func _react() -> void:
	main.light.pulse(0.4)
	main.light.set_expr("happy", 1.2)
	main.audio.note(randi_range(4, 7), -18.0)
	main.haptic(10, 0.25)


func _offline(text: String) -> Array:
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
		var found: bool = false
		for w in entry[1]:
			var ws: String = w
			if ws.length() <= 3:
				found = tokens.has(ws)
			else:
				found = low.find(ws) != -1
			if found:
				banglish = Words.BANGLISH.has(ws)
				break
		if found:
			cat = c
			break
	var lang: String = _lang()
	var use_bn: bool = lang == "bn" or (lang == "auto" and (has_bengali or banglish))
	var pool: Array = Words.REPLY_BN[cat] if use_bn else Words.REPLY_EN[cat]
	return [cat, _pick(cat + ("_bn" if use_bn else "_en"), pool)]


func _tokens(s: String) -> PackedStringArray:
	var clean: String = s
	for p in [".", ",", "!", "?", ";", ":", "\"", "'", "(", ")", "।"]:
		clean = clean.replace(p, " ")
	return clean.split(" ", false)


func _pick(key: String, pool: Array) -> String:
	if pool.is_empty():
		return "..."
	var last: int = int(last_pick.get(key, -1))
	var i: int = randi() % pool.size()
	if pool.size() > 1 and i == last:
		i = (i + 1) % pool.size()
	last_pick[key] = i
	return str(pool[i]).replace("{name}", main.player_name())


func _reply_local(text: String, delay: float) -> void:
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
	history.append({"me": false, "text": text})
	_react()
	busy = false


func _show_typing() -> void:
	_hide_typing()
	typing_row = _make_row("·  ·  ·", false)
	main.light.breathe_speed = 3.0
	main.light.set_base("calm")
	_scroll_down()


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
	var lab: Label = UI.label(text, 27, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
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


func _process(delta: float) -> void:
	var kb: int = DisplayServer.virtual_keyboard_get_height()
	var target: float = 0.0
	if kb > 0:
		var win_h: float = float(DisplayServer.window_get_size().y)
		if win_h > 0.0:
			target = float(kb) * main.vs().y / win_h
	_kb_offset = lerpf(_kb_offset, target, 0.3)
	bar.offset_top = -132.0 - _kb_offset
	bar.offset_bottom = -36.0 - _kb_offset
	note_label.offset_top = -176.0 - _kb_offset
	note_label.offset_bottom = -140.0 - _kb_offset
	scroll.offset_bottom = -184.0 - _kb_offset
	if typing_row != null:
		_typing_t += delta
		if _typing_t > 30.0:
			_typing_t = 0.0
			_on_ai("")
	else:
		_typing_t = 0.0


func autotest() -> void:
	await main.wait(1.0)
	_on_chip("low", "Feeling low")
	await main.wait(2.5)
	for msg in ["hello", "I feel so sad", "আমার মন খারাপ", "mon kharap lagche", "I want to die", "thank you"]:
		while busy:
			await main.wait(0.2)
		input.text = msg
		_on_send()
		await main.wait(0.3)
	while busy:
		await main.wait(0.2)
	if list.get_child_count() < 8:
		push_error("AUTOTEST talk: too few messages")
