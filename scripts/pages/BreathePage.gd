extends Control
## Breathe: guided breathing. The Light grows as you breathe in and softens as you breathe out.
## You can FEEL it: vibration builds while breathing in, one firm tap on hold, fades while breathing out.

const UI = preload("res://scripts/UI.gd")
const Words = preload("res://scripts/Words.gd")

const PATTERNS := [
	{"name": "Calm", "desc": "In 4 · Out 6", "steps": [["in", 4.0], ["out", 6.0]]},
	{"name": "Box", "desc": "In 4 · Hold 4 · Out 4 · Hold 4", "steps": [["in", 4.0], ["hold", 4.0], ["out", 4.0], ["hold", 4.0]]},
	{"name": "Relax", "desc": "In 4 · Hold 7 · Out 8", "steps": [["in", 4.0], ["hold", 7.0], ["out", 8.0]]},
	{"name": "Balance", "desc": "In 5 · Out 5", "steps": [["in", 5.0], ["out", 5.0]]},
]
const MINUTES := [1, 3, 5]
const SMALL := 0.6
const BIG := 1.6

var main
var state: String = "menu"
var sel: int = 0
var min_sel: int = 1
var menu_box: VBoxContainer
var run_box: Control
var done_box: VBoxContainer
var pattern_btns: Array = []
var min_btns: Array = []
var phase_label: Label
var count_label: Label
var remain_label: Label
var done_title: Label
var done_sub: Label
var fx: Node2D
var steps: Array = []
var phase_i: int = 0
var phase_t: float = 0.0
var total_t: float = 0.0
var total_len: float = 60.0
var cur_scale: float = SMALL
var speed: float = 1.0
var hap_t: float = 0.0
var card_line: String = ""


func setup(m) -> void:
	main = m
	main.back_button(self)
	main.title_label(self, main.t("Breathe"))
	fx = Node2D.new()
	add_child(fx)
	fx.draw.connect(_draw_fx)
	menu_box = VBoxContainer.new()
	add_child(menu_box)
	UI.place(menu_box, 0.0, 0.34, 1.0, 1.0, 50.0, 0.0, -50.0, -30.0)
	menu_box.add_theme_constant_override("separation", 14)
	menu_box.add_child(UI.label(main.t("Choose a rhythm"), 24, UI.C_MUTED))
	for i in range(PATTERNS.size()):
		var pd: Dictionary = PATTERNS[i]
		var b: Button = main.pill("%s   ·   %s" % [main.t(str(pd["name"])), main.t(str(pd["desc"]))], 23, i == sel)
		b.custom_minimum_size = Vector2(0, 76)
		menu_box.add_child(b)
		b.pressed.connect(_pick_pattern.bind(i))
		pattern_btns.append(b)
	menu_box.add_child(UI.label(main.t("For how long?"), 24, UI.C_MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	menu_box.add_child(row)
	for i in range(MINUTES.size()):
		var mb: Button = main.pill("%d %s" % [int(MINUTES[i]), main.t("min")], 24, i == min_sel)
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 72)
		row.add_child(mb)
		mb.pressed.connect(_pick_minutes.bind(i))
		min_btns.append(mb)
	var start_b: Button = main.pill(main.t("Begin"), 29, true)
	start_b.custom_minimum_size = Vector2(0, 88)
	menu_box.add_child(start_b)
	start_b.pressed.connect(_begin)
	menu_box.add_child(UI.label(main.t("You will feel the rhythm through gentle vibration."), 20, UI.C_FAINT))
	run_box = Control.new()
	run_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(run_box)
	run_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	phase_label = UI.label("", 42, UI.C_TEXT)
	run_box.add_child(phase_label)
	UI.place(phase_label, 0.0, 0.76, 1.0, 0.76, 40.0, -44.0, -40.0, 40.0)
	count_label = UI.label("", 29, UI.C_MUTED)
	run_box.add_child(count_label)
	UI.place(count_label, 0.0, 0.76, 1.0, 0.76, 40.0, 44.0, -40.0, 90.0)
	remain_label = UI.label("", 20, UI.C_FAINT)
	run_box.add_child(remain_label)
	UI.place(remain_label, 0.0, 1.0, 1.0, 1.0, 40.0, -100.0, -40.0, -56.0)
	run_box.visible = false
	done_box = VBoxContainer.new()
	add_child(done_box)
	UI.place(done_box, 0.0, 0.56, 1.0, 0.56, 64.0, 0.0, -64.0, 0.0)
	done_box.add_theme_constant_override("separation", 16)
	done_title = UI.label("", 36, UI.C_TEXT)
	done_box.add_child(done_title)
	done_sub = UI.label("", 24, UI.C_MUTED)
	done_box.add_child(done_sub)
	var again: Button = main.pill(main.t("Again"), 27, true)
	done_box.add_child(again)
	again.pressed.connect(_begin)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	done_box.add_child(row2)
	var card_b: Button = main.pill(main.t("Save card"), 25, false)
	card_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(card_b)
	card_b.pressed.connect(func() -> void: main.save_card(card_line))
	var back_b: Button = main.pill(main.t("Done"), 25, false)
	back_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(back_b)
	back_b.pressed.connect(_to_menu)
	done_box.visible = false
	_to_menu()


func _pick_pattern(i: int) -> void:
	sel = i
	for k in range(pattern_btns.size()):
		UI.style_pill(pattern_btns[k], k == sel)


func _pick_minutes(i: int) -> void:
	min_sel = i
	for k in range(min_btns.size()):
		UI.style_pill(min_btns[k], k == min_sel)


func _to_menu() -> void:
	state = "menu"
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.20))
	main.light.size_mul = 0.9
	main.light.wander = true
	main.light.wander_radius = 16.0
	main.light.breathe_speed = 0.7
	main.light.set_base("calm")
	menu_box.visible = true
	run_box.visible = false
	done_box.visible = false
	main.sky_calm_target = 0.3
	main.audio.pad_db = -10.0


func _begin() -> void:
	var pd: Dictionary = PATTERNS[sel]
	steps = pd["steps"]
	total_len = float(MINUTES[min_sel]) * 60.0
	phase_i = 0
	phase_t = 0.0
	total_t = 0.0
	cur_scale = SMALL
	state = "run"
	menu_box.visible = false
	done_box.visible = false
	run_box.visible = true
	var v: Vector2 = main.vs()
	main.light.wander = false
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.44))
	main.light.size_mul = SMALL
	main.light.breathe_speed = 0.0
	main.sky_calm_target = 1.0
	main.audio.pad_db = -8.0
	_enter_phase()


func _enter_phase() -> void:
	var kind: String = steps[phase_i][0]
	var text: String = "Breathe in"
	hap_t = 0.0
	if kind == "out":
		text = "Breathe out"
		main.light.set_base("love")
		main.audio.fx("bowl", -6.0, 0.84)
	elif kind == "in":
		main.light.set_base("calm")
		main.audio.fx("bowl", -5.0, 1.0)
	else:
		text = "Hold"
		main.light.set_base("love")
		main.audio.note(2, -12.0)
		main.haptic(130, 0.8)
	phase_label.text = main.t(text)
	phase_label.modulate.a = 0.0
	create_tween().tween_property(phase_label, "modulate:a", 1.0, 0.6)


func _process(delta: float) -> void:
	fx.queue_redraw()
	if state != "run":
		return
	var d: float = delta * speed
	phase_t += d
	total_t += d
	var kind: String = steps[phase_i][0]
	var dur: float = float(steps[phase_i][1])
	var f: float = clampf(phase_t / dur, 0.0, 1.0)
	var e: float = 0.5 - 0.5 * cos(f * PI)
	if kind == "in":
		cur_scale = lerpf(SMALL, BIG, e)
	elif kind == "out":
		cur_scale = lerpf(BIG, SMALL, e)
	main.light.size_mul = cur_scale
	main.light.cur_size = cur_scale
	hap_t -= d
	if hap_t <= 0.0 and kind != "hold":
		if kind == "in":
			hap_t = lerpf(0.6, 0.22, f)
			main.haptic(int(lerpf(35.0, 90.0, f)), lerpf(0.45, 1.0, f))
		else:
			hap_t = lerpf(0.25, 0.75, f)
			main.haptic(int(lerpf(90.0, 30.0, f)), lerpf(1.0, 0.35, f))
	count_label.text = str(int(ceil(maxf(0.0, dur - phase_t))))
	var left: int = int(ceil(maxf(0.0, total_len - total_t)))
	remain_label.text = "%d:%02d  ·  %s" % [left / 60, left % 60, main.t("back to stop")]
	if phase_t >= dur:
		phase_t -= dur
		phase_i = (phase_i + 1) % steps.size()
		if phase_i == 0 and total_t >= total_len:
			_finish()
			return
		_enter_phase()


func _finish() -> void:
	state = "done"
	run_box.visible = false
	done_box.visible = true
	done_box.modulate.a = 0.0
	create_tween().tween_property(done_box, "modulate:a", 1.0, 0.6)
	var mins: float = total_t / 60.0
	main.profile["breath_min"] = float(main.profile.get("breath_min", 0.0)) + mins
	main.journal_add("b", mins)
	var rm: int = maxi(1, int(round(mins)))
	done_title.text = main.t("Well done, {name}.")
	done_sub.text = "%s %d %s" % [main.t("You breathed with {fire} for"), rm, main.t("min")]
	card_line = main.line(Words.CARD)
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.32))
	main.light.size_mul = 1.0
	main.light.breathe_speed = 0.6
	main.light.set_expr("encouraged", 2.0)
	main.light.burst(14)
	main.audio.fx("chimes", -6.0)
	main.haptic_named("happy")
	main.game_finished()


func _draw_fx() -> void:
	if state != "run" or main == null:
		return
	var lp: Vector2 = main.light.position
	var dur: float = float(steps[phase_i][1])
	var r: float = 240.0
	fx.draw_arc(lp, r, 0.0, TAU, 96, Color(1, 1, 1, 0.05), 2.0, true)
	fx.draw_arc(lp, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(phase_t / dur, 0.0, 1.0), 96, Color(0.72, 0.92, 1.0, 0.35), 3.0, true)


func on_back() -> bool:
	if state == "run" or state == "done":
		if state == "run" and total_t > 20.0:
			main.profile["breath_min"] = float(main.profile.get("breath_min", 0.0)) + total_t / 60.0
			main.journal_add("b", total_t / 60.0)
		_to_menu()
		return true
	return false


func on_exit() -> void:
	main.sky_calm_target = 0.0


func autotest() -> void:
	_pick_pattern(1)
	_pick_minutes(0)
	speed = 40.0
	_begin()
	await main.wait(2.2)
	speed = 1.0
	main.close_dialog()
