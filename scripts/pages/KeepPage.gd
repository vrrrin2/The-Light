extends Control
## Keep It Alive: feed Nur drops of light. Nur grows Spark -> Ember -> Flame -> Glow -> Star -> Sun,
## and every stage adds one new, calm move.

const UI = preload("res://scripts/UI.gd")
const OrbScript = preload("res://scripts/Orb.gd")

const STAGES := [
	{"at": 0, "name": "Spark", "size": 0.55, "core": Color(0.78, 0.90, 1.0), "aura": Color(0.38, 0.62, 1.0), "new": "Tap the side where light appears."},
	{"at": 12, "name": "Ember", "size": 0.68, "core": Color(0.80, 0.94, 1.0), "aura": Color(0.36, 0.74, 1.0), "new": "New: swipe through drifting light."},
	{"at": 30, "name": "Flame", "size": 0.82, "core": Color(0.80, 0.98, 1.0), "aura": Color(0.32, 0.82, 0.95), "new": "New: press and hold golden light."},
	{"at": 55, "name": "Glow", "size": 0.96, "core": Color(0.82, 1.0, 0.96), "aura": Color(0.34, 0.86, 0.82), "new": "New: leave the grey shadows alone."},
	{"at": 90, "name": "Star", "size": 1.10, "core": Color(0.96, 0.98, 0.90), "aura": Color(0.55, 0.84, 0.80), "new": "New: twin lights - tap both sides together."},
	{"at": 140, "name": "Sun", "size": 1.25, "core": Color(1.0, 0.95, 0.84), "aura": Color(0.95, 0.78, 0.52), "new": "New: when the ring appears, hold and breathe."},
]
const MELODY := [0, 2, 4, 2, 3, 5, 4, 6, 5, 7, 6, 8, 7, 9, 8, 6]
const GUIDE := [
	["Tap", "Light appears left or right. Tap that side."],
	["Swipe", "Drifting light floats across. Swipe through it."],
	["Hold", "Golden light: press and hold that side."],
	["Leave", "Grey shadows: don't tap that side. Let them fade."],
	["Both", "Twin lights: tap left and right together."],
	["Breathe", "A ring around Nur: hold anywhere until it fills."],
	["Grow", "Feed Nur to grow: Spark, Ember, Flame, Glow, Star, Sun."],
]

var main
var state: String = "ready"
var score: int = 0
var streak: int = 0
var max_streak: int = 0
var energy: float = 70.0
var orbs: Array = []
var spawn_t: float = 0.8
var elapsed: float = 0.0
var stage: int = 0
var correct: int = 0
var missed: int = 0
var easy: float = 1.0
var orb_tex: GradientTexture2D
var fx: Node2D
var pair_seq: int = 0
var intro_pause: float = 0.0

# touches
var hold_idx: int = -1
var hold_side: int = 0
var drag_last: Dictionary = {}
var trails: Array = []

# breath ring event (Sun stage)
var breath_on: bool = false
var breath_fill: float = 0.0
var breath_left: float = 0.0
var breath_holding: int = -1
var breath_next: float = 12.0

var score_label: Label
var stage_label: Label
var ready_box: VBoxContainer
var over_box: VBoxContainer
var pause_box: VBoxContainer
var pause_btn: Button
var help_btn: Button
var over_score: Label
var over_best: Label
var over_desc: Label
var ui_nodes: Array = []
var _pulse_t: float = 0.0


func setup(m) -> void:
	main = m
	orb_tex = UI.soft_tex(128, 0.18, false)
	var age: int = int(main.profile.get("age", 0))
	if age > 0 and age < 10:
		easy = 1.25
	elif age > 0 and age < 14:
		easy = 1.12
	elif age >= 60:
		easy = 1.12
	fx = Node2D.new()
	add_child(fx)
	fx.draw.connect(_draw_fx)

	ui_nodes.append(main.back_button(self))
	pause_btn = main.icon_button("pause", 84.0)
	add_child(pause_btn)
	UI.place(pause_btn, 1.0, 0.0, 1.0, 0.0, -112.0, 44.0, -28.0, 128.0)
	pause_btn.pressed.connect(_pause)
	pause_btn.visible = false
	ui_nodes.append(pause_btn)
	help_btn = main.icon_button("help", 84.0)
	add_child(help_btn)
	UI.place(help_btn, 1.0, 0.0, 1.0, 0.0, -112.0, 44.0, -28.0, 128.0)
	help_btn.pressed.connect(_show_guide)
	ui_nodes.append(help_btn)

	score_label = UI.label("0", 72, UI.C_TEXT)
	add_child(score_label)
	UI.place(score_label, 0.25, 0.0, 0.75, 0.0, 0.0, 40.0, 0.0, 136.0)
	stage_label = UI.label("", 22, UI.C_FAINT)
	add_child(stage_label)
	UI.place(stage_label, 0.1, 0.0, 0.9, 0.0, 0.0, 132.0, 0.0, 168.0)

	ready_box = VBoxContainer.new()
	add_child(ready_box)
	UI.place(ready_box, 0.0, 0.68, 1.0, 0.68, 60.0, 0.0, -60.0, 300.0)
	ready_box.add_theme_constant_override("separation", 14)
	ready_box.add_child(UI.label("Light appears on the left or right.", 28, UI.C_TEXT))
	ready_box.add_child(UI.label("Tap that side to feed Nur.", 28, UI.C_TEXT))
	ready_box.add_child(UI.label("New moves unlock as Nur grows.", 24, UI.C_WARM))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	ready_box.add_child(gap)
	ready_box.add_child(UI.label("Tap anywhere to begin", 30, UI.C_ACCENT))

	over_box = _panel_box()
	over_box.add_child(UI.label("Nur is resting", 40, UI.C_TEXT))
	over_score = UI.label("0", 96, UI.C_TEXT)
	over_box.add_child(over_score)
	over_best = UI.label("", 26, UI.C_MUTED)
	over_box.add_child(over_best)
	over_desc = UI.label("", 26, UI.C_WARM)
	over_box.add_child(over_desc)
	var again: Button = main.pill("Begin again", 32, true)
	again.custom_minimum_size = Vector2(0, 92)
	over_box.add_child(again)
	again.pressed.connect(_restart)
	var home_b: Button = main.pill("Home", 30, false)
	home_b.custom_minimum_size = Vector2(0, 84)
	over_box.add_child(home_b)
	home_b.pressed.connect(func() -> void: main.go("home"))
	ui_nodes.append(over_box)

	pause_box = _panel_box()
	pause_box.add_child(UI.label("Paused", 44, UI.C_TEXT))
	pause_box.add_child(UI.label("Nur is waiting for you.", 26, UI.C_MUTED))
	var res: Button = main.pill("Resume", 32, true)
	res.custom_minimum_size = Vector2(0, 92)
	pause_box.add_child(res)
	res.pressed.connect(_resume)
	var home2: Button = main.pill("Home", 30, false)
	home2.custom_minimum_size = Vector2(0, 84)
	pause_box.add_child(home2)
	home2.pressed.connect(func() -> void: main.go("home"))
	ui_nodes.append(pause_box)

	_reset()
	if not bool(main.profile.get("keep_seen", false)):
		main.profile["keep_seen"] = true
		main.save_profile()
		_show_guide()


func _panel_box() -> VBoxContainer:
	var b := VBoxContainer.new()
	add_child(b)
	UI.place(b, 0.0, 0.58, 1.0, 0.58, 90.0, 0.0, -90.0, 0.0)
	b.add_theme_constant_override("separation", 18)
	b.visible = false
	return b


func _show_guide() -> void:
	if state == "play":
		_pause()
	main.guide("How to play", GUIDE)


func _reset() -> void:
	for d in orbs:
		var o: Node2D = d["node"]
		if is_instance_valid(o):
			o.queue_free()
	orbs.clear()
	score = 0
	streak = 0
	max_streak = 0
	energy = 70.0
	elapsed = 0.0
	stage = 0
	correct = 0
	missed = 0
	hold_idx = -1
	breath_on = false
	breath_fill = 0.0
	breath_holding = -1
	breath_next = 12.0
	spawn_t = 0.8
	intro_pause = 0.0
	state = "ready"
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.44))
	main.light.wander = true
	main.light.wander_radius = 10.0
	main.light.target_brightness = 1.0
	main.light.set_base("calm")
	_apply_stage(0)
	score_label.text = "0"
	ready_box.visible = true
	over_box.visible = false
	pause_box.visible = false
	pause_btn.visible = false
	help_btn.visible = true
	main.audio.pad_db = -19.0
	main.audio.pad2_db = -80.0
	main.sky_progress_target = 0.0


func _start() -> void:
	state = "play"
	ready_box.visible = false
	pause_btn.visible = true
	help_btn.visible = false
	main.audio.fx("bowl", -14.0, 1.1)
	main.haptic_named("happy")
	main.light.set_expr("happy", 1.0)
	main.audio.pad_db = -16.0


func _restart() -> void:
	_reset()
	_start()


func _pause() -> void:
	if state != "play":
		return
	state = "paused"
	pause_box.visible = true
	pause_btn.visible = false
	help_btn.visible = true
	hold_idx = -1
	breath_holding = -1


func _resume() -> void:
	if state != "paused":
		return
	pause_box.visible = false
	pause_btn.visible = true
	help_btn.visible = false
	state = "play"


func on_back() -> bool:
	if main.dialog_open():
		return false
	if state == "play":
		_pause()
		return true
	if state == "paused":
		_resume()
		return true
	return false


func on_app_pause() -> void:
	_pause()


func on_exit() -> void:
	main.save_profile()


# ------------------------------------------------------------------ input
func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed:
			if main.over_ui(e.position, ui_nodes):
				return
			_press(e.position, e.index)
		else:
			_release(e.index)
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		_drag(d.position, d.index)


func _press(pos: Vector2, index: int) -> void:
	if state == "ready":
		_start()
		return
	if state != "play":
		return
	drag_last[index] = pos
	main.light.look(pos)
	if breath_on:
		breath_holding = index
		main.haptic(10, 0.3)
		return
	var side: int = -1 if pos.x < main.vs().x * 0.5 else 1
	main.ripple(pos, Color(0.7, 0.9, 1.0), 60.0, 0.7, 1.5)
	var i: int = _oldest_on_side(side)
	if i == -1:
		_empty_tap()
		return
	var d: Dictionary = orbs[i]
	var k: String = d["kind"]
	if k == "gold":
		hold_idx = index
		hold_side = side
	elif k == "shadow":
		_touch_shadow(i)
	elif k == "twin":
		d["touched"] = elapsed
		var j: int = _partner(i)
		if j != -1 and elapsed - float(orbs[j]["touched"]) < 0.45:
			_consume_twin(int(d["pair"]))
		else:
			main.haptic(10, 0.3)
	else:
		_consume(i)


func _release(index: int) -> void:
	drag_last.erase(index)
	if index == hold_idx:
		hold_idx = -1
		for d in orbs:
			d["hold"] = 0.0
			var o: Node2D = d["node"]
			if is_instance_valid(o):
				o.set("hold_frac", 0.0)
	if index == breath_holding:
		breath_holding = -1


func _drag(pos: Vector2, index: int) -> void:
	if state != "play" or not drag_last.has(index):
		return
	var a: Vector2 = drag_last[index]
	drag_last[index] = pos
	if a.distance_to(pos) < 2.0:
		return
	trails.append({"a": a, "b": pos, "t": 0.5})
	var i: int = orbs.size() - 1
	while i >= 0:
		var d: Dictionary = orbs[i]
		if str(d["kind"]) == "drift":
			var o: Node2D = d["node"]
			var cp: Vector2 = Geometry2D.get_closest_point_to_segment(o.position, a, pos)
			if cp.distance_to(o.position) < 62.0:
				_consume(i)
		i -= 1


func _oldest_on_side(side: int) -> int:
	var best_i: int = -1
	var best_age: float = -1.0
	for i in range(orbs.size()):
		var d: Dictionary = orbs[i]
		if str(d["kind"]) == "drift":
			continue
		if int(d["side"]) == side and float(d["age"]) > best_age:
			best_age = float(d["age"])
			best_i = i
	return best_i


func _partner(i: int) -> int:
	var pid: int = int(orbs[i]["pair"])
	for j in range(orbs.size()):
		if j != i and int(orbs[j]["pair"]) == pid:
			return j
	return -1


func _empty_tap() -> void:
	energy = maxf(0.0, energy - 2.0)
	main.audio.fx("drop", -24.0, 0.8)
	main.haptic_named("wrong")
	_after_energy_change()


func _touch_shadow(i: int) -> void:
	var d: Dictionary = orbs[i]
	orbs.remove_at(i)
	var o: Node2D = d["node"]
	var tw := create_tween()
	tw.tween_property(o, "modulate:a", 0.0, 0.4)
	tw.tween_callback(o.queue_free)
	streak = 0
	energy = maxf(0.0, energy - 9.0)
	main.light.set_expr("surprised", 1.0)
	main.audio.fx("fade", -16.0, 1.0)
	main.haptic_named("miss")
	_after_energy_change()


func _consume(i: int) -> void:
	var d: Dictionary = orbs[i]
	orbs.remove_at(i)
	var o: Node2D = d["node"]
	var k: String = d["kind"]
	var side: int = int(d["side"])
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(o, "position", main.light.position, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(o, "scale", Vector2(0.3, 0.3), 0.28)
	tw.chain().tween_callback(o.queue_free)
	correct += 1
	streak += 1
	max_streak = maxi(max_streak, streak)
	var gain: int = 1
	var en: float = 7.0
	if k == "gold":
		gain = 3
		en = 16.0
	elif k == "drift":
		gain = 2
		en = 9.0
	score += gain
	energy = minf(100.0, energy + en)
	main.audio.note(MELODY[streak % MELODY.size()], -11.0 if k != "gold" else -9.0, float(side) * 0.4)
	if k == "gold":
		main.audio.fx("chimes", -14.0)
		main.haptic_named("gold")
	else:
		main.haptic_named("feed")
	get_tree().create_timer(0.26).timeout.connect(_absorb.bind(k == "gold"))
	_after_score()


func _consume_twin(pid: int) -> void:
	var i: int = orbs.size() - 1
	while i >= 0:
		if int(orbs[i]["pair"]) == pid:
			var o: Node2D = orbs[i]["node"]
			var tw := create_tween()
			tw.set_parallel(true)
			tw.tween_property(o, "position", main.light.position, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			tw.tween_property(o, "scale", Vector2(0.3, 0.3), 0.3)
			tw.chain().tween_callback(o.queue_free)
			orbs.remove_at(i)
		i -= 1
	correct += 2
	streak += 2
	max_streak = maxi(max_streak, streak)
	score += 4
	energy = minf(100.0, energy + 15.0)
	main.audio.chord(4, -12.0)
	main.haptic_seq([[0.0, 18, 0.5], [0.0, 18, 0.5], [0.12, 25, 0.6]])
	get_tree().create_timer(0.3).timeout.connect(_absorb.bind(true))
	_after_score()


func _absorb(big: bool) -> void:
	if not is_inside_tree():
		return
	main.light.pulse(0.6 if big else 0.3)
	main.light.set_expr("happy" if not big else "giggle", 0.7)
	if big:
		main.light.burst(14)


func _after_score() -> void:
	score_label.text = str(score)
	_check_stage()
	_after_energy_change()


func _after_energy_change() -> void:
	var e: float = energy / 100.0
	var st: Dictionary = STAGES[stage]
	var grow: float = 1.0 + (0.25 * breath_fill if breath_on else 0.0)
	main.light.size_mul = float(st["size"]) * lerpf(0.82, 1.08, e) * grow
	main.light.target_brightness = lerpf(0.7, 1.0, e)
	main.light.set_base("worried" if energy < 30.0 else "calm")
	if streak >= 40:
		main.audio.pad2_db = -14.0
	elif streak >= 15:
		main.audio.pad2_db = -20.0
	else:
		main.audio.pad2_db = -80.0
	if energy <= 0.0 and state == "play":
		_game_over()


func _check_stage() -> void:
	var s: int = 0
	for i in range(STAGES.size()):
		if score >= int(STAGES[i]["at"]):
			s = i
	if s > stage:
		stage = s
		_apply_stage(s)
		var st: Dictionary = STAGES[s]
		main.toast_msg("Nur grew into %s!   %s" % [str(st["name"]), str(st["new"])], 3.2)
		main.audio.fx("bowl", -11.0, 1.0)
		main.audio.fx("chimes", -15.0)
		main.light.set_expr("giggle", 2.0)
		main.light.burst(20)
		main.haptic_named("grow")
		intro_pause = 2.2
		energy = minf(100.0, energy + 10.0)


func _apply_stage(s: int) -> void:
	var st: Dictionary = STAGES[s]
	main.light.set_palette(st["core"], st["aura"])
	main.sky_progress_target = float(s) / 5.0
	var nxt: String = ""
	if s + 1 < STAGES.size():
		nxt = "   ·   %d to %s" % [int(STAGES[s + 1]["at"]) - score, str(STAGES[s + 1]["name"])]
	stage_label.text = str(st["name"]) + nxt


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	_pulse_t += delta
	if state == "ready":
		ready_box.modulate.a = 0.75 + 0.25 * sin(_pulse_t * 2.0)
	if state == "play":
		elapsed += delta
		energy = maxf(0.0, energy - delta * (0.6 + 0.25 * float(stage)))
		if stage + 1 < STAGES.size():
			stage_label.text = "%s   ·   %d to %s" % [str(STAGES[stage]["name"]), maxi(0, int(STAGES[stage + 1]["at"]) - score), str(STAGES[stage + 1]["name"])]
		if intro_pause > 0.0:
			intro_pause -= delta
		elif breath_on:
			_breath_tick(delta)
		else:
			spawn_t -= delta
			if stage >= 5:
				breath_next -= delta
			if breath_next <= 0.0 and orbs.is_empty():
				_breath_start()
			elif spawn_t <= 0.0 and _count() < 3:
				_spawn()
				spawn_t = _interval()
		_tick_orbs(delta)
		_after_energy_change()
	var k: int = trails.size() - 1
	while k >= 0:
		trails[k]["t"] = float(trails[k]["t"]) - delta
		if float(trails[k]["t"]) <= 0.0:
			trails.remove_at(k)
		k -= 1
	fx.queue_redraw()


func _count() -> int:
	return orbs.size()


func _tick_orbs(delta: float) -> void:
	var v: Vector2 = main.vs()
	var i: int = orbs.size() - 1
	while i >= 0:
		if i >= orbs.size():
			i -= 1
			continue
		var d: Dictionary = orbs[i]
		var o: Node2D = d["node"]
		d["age"] = float(d["age"]) + delta
		var life: float = float(d["life"])
		o.set("frac", 1.0 - float(d["age"]) / life)
		var k: String = d["kind"]
		if k == "drift":
			o.position += Vector2(d["vel"]) * delta
			o.position.y += sin(float(d["age"]) * 2.0) * 0.4
		if k == "twin" and float(d["touched"]) > -50.0 and elapsed - float(d["touched"]) > 0.45:
			d["touched"] = -100.0
		if k == "gold" and hold_idx != -1 and int(d["side"]) == hold_side:
			d["hold"] = float(d["hold"]) + delta
			o.set("hold_frac", float(d["hold"]) / 0.55)
			if int(float(d["hold"]) * 10.0) != int((float(d["hold"]) - delta) * 10.0):
				main.haptic(8, 0.25)
			if float(d["hold"]) >= 0.55:
				hold_idx = -1
				_consume(i)
				i -= 1
				continue
		var out: bool = k == "drift" and (o.position.x < -60.0 or o.position.x > v.x + 60.0)
		if float(d["age"]) >= life or out:
			orbs.remove_at(i)
			_expire(o, k, int(d["side"]))
		i -= 1


func _interval() -> float:
	return clampf(1.35 - elapsed * 0.004 - float(stage) * 0.07, 0.55, 1.35) * easy


func _life() -> float:
	return clampf(2.5 - float(stage) * 0.16 - elapsed * 0.002, 1.25, 2.5) * easy


func _pick_kind() -> String:
	var pool: Array = ["tap", "tap", "tap"]
	if stage >= 1:
		pool.append_array(["drift", "drift"])
	if stage >= 2:
		pool.append("gold")
	if stage >= 3:
		pool.append_array(["shadow", "shadow"])
	if stage >= 4:
		pool.append("twin")
	return pool[randi() % pool.size()]


func _side_has(kind: String, side: int) -> bool:
	for d in orbs:
		if str(d["kind"]) == kind and int(d["side"]) == side:
			return true
	return false


func _spawn() -> void:
	var v: Vector2 = main.vs()
	var k: String = _pick_kind()
	for d in orbs:
		if str(d["kind"]) == "gold" and k == "gold":
			k = "tap"
	if k == "twin" and _count() > 1:
		k = "tap"
	var side: int = -1 if randf() < 0.5 else 1
	if _side_has("shadow", side):
		side = -side
	if k == "shadow" and (_side_has("tap", side) or _side_has("gold", side) or _side_has("twin", side)):
		side = -side
		if _side_has("tap", side) or _side_has("gold", side) or _side_has("twin", side):
			k = "drift"
	if k == "twin":
		pair_seq += 1
		var y: float = main.light.position.y + randf_range(-120.0, 140.0)
		for sd in [-1, 1]:
			_make(k, int(sd), Vector2(v.x * (0.17 if int(sd) < 0 else 0.83), y), _life() * 1.3, Vector2.ZERO, pair_seq)
		main.audio.fx("drop", -20.0, 1.2)
		return
	if k == "drift":
		var dir: int = side
		var y2: float = main.light.position.y + randf_range(-320.0, 320.0)
		if absf(y2 - main.light.position.y) < 110.0:
			y2 += 160.0 * signf(y2 - main.light.position.y + 0.01)
		y2 = clampf(y2, 220.0, v.y - 200.0)
		var speed: float = randf_range(150.0, 210.0) / easy
		var start := Vector2(-50.0 if dir > 0 else v.x + 50.0, y2)
		_make(k, -dir, start, (v.x + 120.0) / speed + 0.2, Vector2(float(dir) * speed, 0.0), 0)
		main.audio.fx("whoosh", -22.0, 1.0, float(-dir) * 0.5)
		return
	var y3: float = main.light.position.y + randf_range(-160.0, 170.0)
	var life: float = _life()
	if k == "gold":
		life *= 1.6
	elif k == "shadow":
		life *= 1.2
	_make(k, side, Vector2(v.x * (0.17 if side < 0 else 0.83), y3), life, Vector2.ZERO, 0)
	if k != "shadow":
		main.audio.fx("drop", -21.0, randf_range(0.9, 1.1), float(side) * 0.6)


func _make(k: String, side: int, pos: Vector2, life: float, vel: Vector2, pair: int) -> void:
	var o: Node2D = OrbScript.new()
	add_child(o)
	var c: Color = Color(0.62, 0.86, 1.0)
	match k:
		"gold":
			c = Color(1.0, 0.86, 0.58)
		"drift":
			c = Color(0.62, 1.0, 0.92)
		"shadow":
			c = Color(0.45, 0.47, 0.55)
		"twin":
			c = Color(0.80, 0.78, 1.0)
	o.call("init", orb_tex, c, k)
	o.position = pos
	o.modulate.a = 0.0
	create_tween().tween_property(o, "modulate:a", 1.0, 0.35)
	orbs.append({"node": o, "kind": k, "side": side, "age": 0.0, "life": life, "hold": 0.0, "vel": vel, "pair": pair, "touched": -100.0})


func _expire(o: Node2D, k: String, side: int) -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(o, "modulate:a", 0.0, 0.6)
	tw.tween_property(o, "scale", Vector2(1.4, 1.4), 0.6)
	tw.chain().tween_callback(o.queue_free)
	if k == "shadow":
		score += 1
		score_label.text = str(score)
		main.audio.note(1, -20.0)
		_check_stage()
		return
	missed += 1
	streak = 0
	energy = maxf(0.0, energy - (7.0 if k == "drift" else 11.0))
	main.audio.fx("fade", -19.0, 1.0, float(side) * 0.5)
	main.haptic_named("miss")
	main.light.set_expr("worried", 0.8)
	_after_energy_change()


func _breath_start() -> void:
	breath_on = true
	breath_fill = 0.0
	breath_left = 8.0
	breath_next = randf_range(22.0, 30.0)
	main.toast_msg("Breathe with Nur... hold anywhere", 2.5)
	main.audio.fx("bowl", -12.0, 0.9)
	main.sky_calm_target = 1.0


func _breath_tick(delta: float) -> void:
	breath_left -= delta
	if breath_holding != -1:
		breath_fill = minf(1.0, breath_fill + delta / 3.0)
		if int(breath_fill * 6.0) != int((breath_fill - delta / 3.0) * 6.0):
			main.haptic(10, 0.15 + 0.4 * breath_fill)
	else:
		breath_fill = maxf(0.0, breath_fill - delta / 2.0)
	if breath_fill >= 1.0:
		breath_on = false
		breath_holding = -1
		score += 6
		energy = minf(100.0, energy + 25.0)
		main.light.set_expr("love", 2.0)
		main.light.burst(18)
		main.audio.chord(3, -11.0)
		main.haptic_seq([[0.0, 40, 0.5], [0.25, 30, 0.35], [0.5, 20, 0.2]])
		main.sky_calm_target = 0.0
		_after_score()
	elif breath_left <= 0.0:
		breath_on = false
		breath_holding = -1
		main.sky_calm_target = 0.0


func _game_over() -> void:
	state = "over"
	pause_btn.visible = false
	help_btn.visible = true
	hold_idx = -1
	breath_on = false
	for d in orbs:
		var o: Node2D = d["node"]
		if is_instance_valid(o):
			var tw := create_tween()
			tw.tween_property(o, "modulate:a", 0.0, 0.4)
			tw.tween_callback(o.queue_free)
	orbs.clear()
	main.light.size_mul = 0.5
	main.light.target_brightness = 0.7
	main.light.set_base("sleepy")
	main.audio.pad2_db = -80.0
	main.audio.fx("fade", -12.0, 0.8)
	main.haptic_seq([[0.0, 60, 0.3], [0.3, 40, 0.2], [0.6, 25, 0.1]])
	main.sky_calm_target = 0.0
	var best: int = int(main.profile.get("best", 0))
	var is_new: bool = score > best
	if is_new:
		best = score
		main.profile["best"] = score
	main.profile["games"] = int(main.profile.get("games", 0)) + 1
	main.save_profile()
	over_score.text = str(score)
	over_best.text = "New best!" if is_new and score > 0 else "Best  %d" % best
	over_desc.text = "Nur reached  %s  ·  %s" % [str(STAGES[stage]["name"]), _descriptor()]
	over_box.visible = true
	over_box.modulate.a = 0.0
	var tw2 := create_tween()
	tw2.tween_interval(0.6)
	tw2.tween_property(over_box, "modulate:a", 1.0, 0.6)


func _descriptor() -> String:
	var total: int = correct + missed
	var acc: float = float(correct) / float(maxi(1, total))
	if max_streak >= 40:
		return "Radiance"
	if acc >= 0.9 and correct >= 10:
		return "Harmony"
	if elapsed > 120.0:
		return "Serenity"
	return "Flow"


func _draw_fx() -> void:
	if main == null:
		return
	var v: Vector2 = main.vs()
	var lp: Vector2 = main.light.position
	for tr in trails:
		fx.draw_line(tr["a"], tr["b"], Color(0.7, 1.0, 0.95, 0.35 * float(tr["t"]) / 0.5), 6.0, true)
	if state == "play" or state == "paused":
		var r: float = 95.0 * float(main.light.cur_size) + 40.0
		fx.draw_arc(lp, r, 0.0, TAU, 96, Color(1, 1, 1, 0.05), 2.0, true)
		fx.draw_arc(lp, r, -PI * 0.5, -PI * 0.5 + TAU * energy / 100.0, 96, Color(0.75, 0.92, 1.0, 0.28), 3.0, true)
		if breath_on:
			var br: float = r + 30.0 + 60.0 * breath_fill
			fx.draw_arc(lp, br, 0.0, TAU, 96, Color(0.8, 1.0, 0.95, 0.20 + 0.3 * breath_fill), 3.0, true)
			fx.draw_arc(lp, r + 90.0, 0.0, TAU, 96, Color(1, 1, 1, 0.08), 1.5, true)
	if state == "ready":
		var a: float = 0.16 + 0.08 * sin(_pulse_t * 2.0)
		fx.draw_arc(Vector2(70, lp.y), 34.0, PI * 0.5, PI * 1.5, 24, Color(1, 1, 1, a), 2.0, true)
		fx.draw_arc(Vector2(v.x - 70, lp.y), 34.0, -PI * 0.5, PI * 0.5, 24, Color(1, 1, 1, a), 2.0, true)


# ------------------------------------------------------------------ autotest
func autotest() -> void:
	var v: Vector2 = main.vs()
	main.close_dialog()
	_press(Vector2(v.x * 0.5, v.y * 0.8), 0)
	_release(0)
	if state != "play":
		push_error("AUTOTEST keep: game did not start")
	score = 140
	_check_stage()
	intro_pause = 0.0
	var t: float = 0.0
	while t < 6.0:
		await main.wait(0.12)
		t += 0.12
		if breath_on:
			_press(v * 0.5, 0)
			await main.wait(3.2)
			_release(0)
			continue
		if orbs.size() > 0:
			var d: Dictionary = orbs[0]
			var k: String = d["kind"]
			var side: int = int(d["side"])
			var p := Vector2(v.x * (0.2 if side < 0 else 0.8), v.y * 0.6)
			if k == "drift":
				var o: Node2D = d["node"]
				_press(o.position + Vector2(0, -80), 1)
				_drag(o.position + Vector2(0, 80), 1)
				_release(1)
			elif k == "twin":
				_press(Vector2(v.x * 0.2, v.y * 0.6), 0)
				_press(Vector2(v.x * 0.8, v.y * 0.6), 1)
				_release(0)
				_release(1)
			elif k == "shadow":
				pass
			else:
				_press(p, 0)
				if k == "gold":
					await main.wait(0.7)
				_release(0)
	breath_next = 0.0
	await main.wait(0.4)
	on_back()
	if state != "paused":
		push_error("AUTOTEST keep: pause failed")
	on_back()
	energy = 0.0
	_after_energy_change()
	await main.wait(0.6)
	if state != "over":
		push_error("AUTOTEST keep: game over not reached")
	_restart()
	await main.wait(0.3)
