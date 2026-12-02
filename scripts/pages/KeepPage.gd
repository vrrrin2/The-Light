extends Control
## Keep It Alive: energy arrives from the left or right - tap that side to feed your light.

const UI = preload("res://scripts/UI.gd")
const OrbScript = preload("res://scripts/Orb.gd")

const STAGES := [
	{"at": 0, "name": "Seed", "core": Color(0.86, 0.93, 1.0), "aura": Color(0.45, 0.70, 1.0)},
	{"at": 10, "name": "Glow", "core": Color(0.86, 0.98, 1.0), "aura": Color(0.35, 0.86, 1.0)},
	{"at": 25, "name": "Flame", "core": Color(1.0, 0.94, 0.82), "aura": Color(1.0, 0.70, 0.42)},
	{"at": 50, "name": "Aura", "core": Color(0.98, 0.92, 1.0), "aura": Color(0.74, 0.56, 1.0)},
	{"at": 100, "name": "Star", "core": Color(1.0, 1.0, 0.95), "aura": Color(1.0, 0.86, 0.56)},
	{"at": 200, "name": "Radiance", "core": Color(1.0, 1.0, 1.0), "aura": Color(0.9, 0.9, 1.0)},
]
const MELODY := [0, 2, 4, 2, 3, 5, 4, 6, 5, 7, 6, 8, 7, 9, 8, 6]

var main
var state: String = "ready"
var score: int = 0
var streak: int = 0
var max_streak: int = 0
var energy: float = 60.0
var orbs: Array = []
var spawn_t: float = 0.6
var elapsed: float = 0.0
var calm_t: float = 0.0
var wave_y: float = -100.0
var stage: int = 0
var correct: int = 0
var wrong: int = 0
var missed: int = 0
var switches: int = 0
var last_side: int = 0
var easy: float = 1.0
var hold_index: int = -1
var hold_side: int = 0
var orb_tex: GradientTexture2D
var fx: Node2D

var score_label: Label
var best_label: Label
var ready_box: VBoxContainer
var over_box: VBoxContainer
var pause_box: VBoxContainer
var pause_btn: Button
var back_btn: Button
var over_score: Label
var over_best: Label
var over_desc: Label
var ui_nodes: Array = []
var _ready_pulse: float = 0.0


func setup(m) -> void:
	main = m
	orb_tex = UI.soft_tex(128, 0.18, false)
	var age: int = int(main.profile.get("age", 0))
	if age > 0 and age < 10:
		easy = 1.25
	elif age > 0 and age < 14:
		easy = 1.12
	elif age >= 60:
		easy = 1.10
	fx = Node2D.new()
	add_child(fx)
	fx.draw.connect(_draw_fx)

	back_btn = main.back_button(self)
	ui_nodes.append(back_btn)
	pause_btn = main.icon_button("pause", 84.0)
	add_child(pause_btn)
	UI.place(pause_btn, 1.0, 0.0, 1.0, 0.0, -112.0, 44.0, -28.0, 128.0)
	pause_btn.pressed.connect(_pause)
	pause_btn.visible = false
	ui_nodes.append(pause_btn)

	score_label = UI.label("0", 76, UI.C_TEXT)
	add_child(score_label)
	UI.place(score_label, 0.25, 0.0, 0.75, 0.0, 0.0, 40.0, 0.0, 140.0)
	best_label = UI.label("Best %d" % int(main.profile.get("best", 0)), 22, UI.C_FAINT)
	add_child(best_label)
	UI.place(best_label, 0.25, 0.0, 0.75, 0.0, 0.0, 136.0, 0.0, 170.0)

	ready_box = VBoxContainer.new()
	add_child(ready_box)
	UI.place(ready_box, 0.0, 0.68, 1.0, 0.68, 60.0, 0.0, -60.0, 300.0)
	ready_box.add_theme_constant_override("separation", 14)
	ready_box.add_child(UI.label("Energy arrives from the left or right.", 28, UI.C_TEXT))
	ready_box.add_child(UI.label("Tap that side to feed your light.", 28, UI.C_TEXT))
	ready_box.add_child(UI.label("Golden light? Press and hold.", 24, UI.C_WARM))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 20)
	ready_box.add_child(gap)
	ready_box.add_child(UI.label("Tap anywhere to begin", 30, UI.C_ACCENT))

	over_box = _panel_box()
	over_box.add_child(UI.label("Your light rests", 40, UI.C_TEXT))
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
	pause_box.add_child(UI.label("Your light is waiting.", 26, UI.C_MUTED))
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


func _panel_box() -> VBoxContainer:
	var b := VBoxContainer.new()
	add_child(b)
	UI.place(b, 0.0, 0.56, 1.0, 0.56, 90.0, 0.0, -90.0, 0.0)
	b.add_theme_constant_override("separation", 18)
	b.visible = false
	return b


func _reset() -> void:
	for d in orbs:
		var o: Node2D = d["node"]
		if is_instance_valid(o):
			o.queue_free()
	orbs.clear()
	score = 0
	streak = 0
	max_streak = 0
	energy = 60.0
	elapsed = 0.0
	calm_t = 0.0
	stage = 0
	correct = 0
	wrong = 0
	missed = 0
	switches = 0
	last_side = 0
	hold_index = -1
	spawn_t = 0.7
	state = "ready"
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.42))
	main.light.wander = true
	main.light.wander_radius = 10.0
	main.light.target_brightness = 1.0
	_apply_stage(0)
	score_label.text = "0"
	ready_box.visible = true
	over_box.visible = false
	pause_box.visible = false
	pause_btn.visible = false
	main.audio.pad_db = -18.0
	main.audio.pad2_db = -80.0
	main.sky_progress_target = 0.0


func _start() -> void:
	state = "play"
	ready_box.visible = false
	pause_btn.visible = true
	main.audio.fx("bowl", -14.0, 1.2)
	main.haptic(14, 0.3)
	main.audio.pad_db = -15.0


func _restart() -> void:
	_reset()
	_start()


func _pause() -> void:
	if state != "play":
		return
	state = "paused"
	pause_box.visible = true
	pause_btn.visible = false
	hold_index = -1


func _resume() -> void:
	if state != "paused":
		return
	pause_box.visible = false
	pause_btn.visible = true
	state = "play"


func on_back() -> bool:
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
		if main.over_ui(e.position, ui_nodes):
			return
		if e.pressed:
			_press(e.position, e.index)
		else:
			_release(e.index)


func _press(pos: Vector2, index: int) -> void:
	if state == "ready":
		_start()
		return
	if state != "play":
		return
	var side: int = -1 if pos.x < main.vs().x * 0.5 else 1
	main.ripple(pos, Color(0.7, 0.9, 1.0), 70.0, 0.6)
	var i: int = _oldest_on_side(side)
	if i == -1:
		_wrong_tap(side)
		return
	var d: Dictionary = orbs[i]
	if bool(d["gold"]):
		hold_index = index
		hold_side = side
		return
	_consume(i)


func _release(index: int) -> void:
	if index == hold_index:
		hold_index = -1
		for d in orbs:
			d["hold"] = 0.0
			var o: Node2D = d["node"]
			if is_instance_valid(o):
				o.set("hold_frac", 0.0)


func _oldest_on_side(side: int) -> int:
	var best_i: int = -1
	var best_age: float = -1.0
	for i in range(orbs.size()):
		var d: Dictionary = orbs[i]
		if int(d["side"]) == side and float(d["age"]) > best_age:
			best_age = float(d["age"])
			best_i = i
	return best_i


func _wrong_tap(side: int) -> void:
	wrong += 1
	streak = 0
	energy = maxf(0.0, energy - 4.0)
	main.audio.fx("fade", -22.0, 1.3, float(side) * 0.5)
	main.haptic(18, 0.15)
	main.light.target_brightness = 0.75
	_after_energy_change()


func _consume(i: int) -> void:
	var d: Dictionary = orbs[i]
	orbs.remove_at(i)
	var o: Node2D = d["node"]
	var gold: bool = bool(d["gold"])
	var side: int = int(d["side"])
	var lp: Vector2 = main.light.position
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(o, "position", lp, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(o, "scale", Vector2(0.35, 0.35), 0.24)
	tw.chain().tween_callback(o.queue_free)
	correct += 1
	streak += 1
	max_streak = maxi(max_streak, streak)
	score += 3 if gold else 1
	if last_side != 0 and side != last_side:
		switches += 1
	last_side = side
	energy = minf(100.0, energy + (16.0 if gold else 6.5))
	main.light.target_brightness = 1.0
	var note_i: int = MELODY[streak % MELODY.size()]
	main.audio.note(note_i, -9.0 if not gold else -6.0, float(side) * 0.45)
	main.audio.fx("whoosh", -20.0, randf_range(0.9, 1.1), float(side) * 0.4)
	if gold:
		main.audio.fx("bowl", -12.0, 1.25)
		main.haptic(30, 0.55)
	else:
		main.haptic(10, 0.25)
	get_tree().create_timer(0.22).timeout.connect(_absorb.bind(gold))
	score_label.text = str(score)
	_check_stage()
	if streak > 0 and streak % 30 == 0:
		_calm_wave()
	_after_energy_change()


func _absorb(gold: bool) -> void:
	if not is_inside_tree():
		return
	main.light.pulse(0.9 if gold else 0.45)
	main.light.burst(34 if gold else 10, Color(1.0, 0.9, 0.6) if gold else Color(1, 1, 1))


func _after_energy_change() -> void:
	var e: float = energy / 100.0
	main.light.size_mul = lerpf(0.42, 1.25, e)
	if streak >= 50:
		main.audio.pad2_db = -12.0
	elif streak >= 25:
		main.audio.pad2_db = -16.0
	elif streak >= 10:
		main.audio.pad2_db = -22.0
	else:
		main.audio.pad2_db = -80.0
	if energy <= 0.0 and state == "play":
		_game_over()


func _check_stage() -> void:
	var s: int = 0
	for i in range(STAGES.size()):
		var st: Dictionary = STAGES[i]
		if score >= int(st["at"]):
			s = i
	if s > stage:
		stage = s
		_apply_stage(s)
		var st2: Dictionary = STAGES[s]
		main.toast_msg("Your light is growing  ·  %s" % str(st2["name"]), 2.0)
		main.audio.fx("bowl", -10.0, 1.0)
		main.light.burst(48)
		main.haptic(20, 0.45)
		get_tree().create_timer(0.16).timeout.connect(func() -> void: main.haptic(20, 0.45))


func _apply_stage(s: int) -> void:
	var st: Dictionary = STAGES[s]
	main.light.set_palette(st["core"], st["aura"])
	main.light.hue_cycle = s >= 5
	main.sky_progress_target = float(s) / 5.0


func _calm_wave() -> void:
	calm_t = 6.0
	wave_y = -60.0
	main.sky_calm_target = 1.0
	main.toast_msg("breathe...", 3.0)
	main.audio.fx("bowl", -14.0, 0.9)


# ------------------------------------------------------------------ loop
func _process(delta: float) -> void:
	_ready_pulse += delta
	if state == "ready":
		ready_box.modulate.a = 0.75 + 0.25 * sin(_ready_pulse * 2.2)
	if state == "play":
		elapsed += delta
		var slow: float = 1.0
		if calm_t > 0.0:
			calm_t -= delta
			slow = 0.5
			wave_y += delta * main.vs().y / 5.5
			if calm_t <= 0.0:
				main.sky_calm_target = 0.0
		spawn_t -= delta * slow
		if spawn_t <= 0.0 and orbs.size() < 3:
			_spawn()
			spawn_t = _interval()
		var i: int = orbs.size() - 1
		while i >= 0:
			var d: Dictionary = orbs[i]
			var o: Node2D = d["node"]
			d["age"] = float(d["age"]) + delta * slow
			var life: float = float(d["life"])
			o.set("frac", 1.0 - float(d["age"]) / life)
			if bool(d["gold"]) and hold_index != -1 and int(d["side"]) == hold_side:
				d["hold"] = float(d["hold"]) + delta
				o.set("hold_frac", float(d["hold"]) / 0.5)
				if float(d["hold"]) >= 0.5:
					hold_index = -1
					_consume(i)
					i -= 1
					continue
			if float(d["age"]) >= life:
				orbs.remove_at(i)
				_expire(o, int(d["side"]))
			i -= 1
		if state == "play" and stage < 5:
			main.light.hue_cycle = false
	fx.queue_redraw()


func _interval() -> float:
	var d: float = clampf(1.35 - float(score) * 0.006, 0.48, 1.35) * easy
	return d


func _life() -> float:
	return clampf(2.4 - float(score) * 0.008, 1.05, 2.4) * easy


func _spawn() -> void:
	var v: Vector2 = main.vs()
	var side: int = -1 if randf() < 0.5 else 1
	var gold: bool = score > 15 and randf() < 0.08
	for d in orbs:
		if bool(d["gold"]):
			gold = false
	var o: Node2D = OrbScript.new()
	add_child(o)
	var c: Color = Color(1.0, 0.85, 0.5) if gold else Color(0.62, 0.88, 1.0)
	o.call("init", orb_tex, c, gold)
	var x: float = v.x * (0.17 if side < 0 else 0.83)
	var y: float = main.light.position.y + randf_range(-150.0, 170.0)
	o.position = Vector2(x + float(side) * 70.0, y)
	o.modulate.a = 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(o, "modulate:a", 1.0, 0.3)
	tw.tween_property(o, "position:x", x, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var life: float = _life() * (1.6 if gold else 1.0)
	orbs.append({"node": o, "side": side, "age": 0.0, "life": life, "gold": gold, "hold": 0.0})
	main.audio.fx("drop", -20.0, randf_range(0.85, 1.15), float(side) * 0.6)


func _expire(o: Node2D, side: int) -> void:
	missed += 1
	streak = 0
	energy = maxf(0.0, energy - 13.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(o, "modulate:a", 0.0, 0.5)
	tw.tween_property(o, "scale", Vector2(1.6, 1.6), 0.5)
	tw.chain().tween_callback(o.queue_free)
	main.audio.fx("fade", -16.0, 1.0, float(side) * 0.5)
	main.haptic(35, 0.18)
	main.light.target_brightness = 0.6
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_inside_tree() and state == "play":
			main.light.target_brightness = 1.0
	)
	_after_energy_change()


func _game_over() -> void:
	state = "over"
	pause_btn.visible = false
	hold_index = -1
	for d in orbs:
		var o: Node2D = d["node"]
		if is_instance_valid(o):
			var tw := create_tween()
			tw.tween_property(o, "modulate:a", 0.0, 0.4)
			tw.tween_callback(o.queue_free)
	orbs.clear()
	main.light.size_mul = 0.2
	main.light.target_brightness = 0.55
	main.audio.pad2_db = -80.0
	main.audio.fx("fade", -10.0, 0.8)
	main.sky_calm_target = 0.0
	var best: int = int(main.profile.get("best", 0))
	var is_new: bool = score > best
	if is_new:
		best = score
		main.profile["best"] = score
	main.profile["games"] = int(main.profile.get("games", 0)) + 1
	main.save_profile()
	best_label.text = "Best %d" % best
	over_score.text = str(score)
	over_best.text = "New best!" if is_new and score > 0 else "Best  %d" % best
	over_desc.text = "Today your light felt like  %s" % _descriptor()
	over_box.visible = true
	over_box.modulate.a = 0.0
	var tw2 := create_tween()
	tw2.tween_interval(0.5)
	tw2.tween_property(over_box, "modulate:a", 1.0, 0.6)


func _descriptor() -> String:
	var total: int = correct + wrong + missed
	var acc: float = float(correct) / float(maxi(1, total))
	if max_streak >= 40:
		return "Radiance"
	if acc >= 0.9 and correct >= 10:
		return "Harmony"
	if correct > 0 and float(switches) / float(correct) > 0.6:
		return "Flow"
	if elapsed > 120.0:
		return "Serenity"
	return "Spark"


func _draw_fx() -> void:
	if main == null:
		return
	var v: Vector2 = main.vs()
	var lp: Vector2 = main.light.position
	if state == "play" or state == "paused":
		var r: float = 120.0 * float(main.light.cur_size) + 30.0
		fx.draw_arc(lp, r, -PI * 0.5, -PI * 0.5 + TAU * energy / 100.0, 96, Color(1, 1, 1, 0.16), 2.0, true)
		var has_l: bool = false
		var has_r: bool = false
		for d in orbs:
			if int(d["side"]) < 0:
				has_l = true
			else:
				has_r = true
		if has_l:
			fx.draw_rect(Rect2(0, 0, 10, v.y), Color(0.6, 0.85, 1.0, 0.10))
		if has_r:
			fx.draw_rect(Rect2(v.x - 10, 0, 10, v.y), Color(0.6, 0.85, 1.0, 0.10))
	if calm_t > 0.0:
		var pts := PackedVector2Array()
		for k in range(41):
			var x: float = v.x * float(k) / 40.0
			pts.append(Vector2(x, wave_y + sin(x * 0.012 + elapsed * 1.5) * 26.0))
		fx.draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.35 * clampf(calm_t / 2.0, 0.0, 1.0)), 3.0, true)
	if state == "ready":
		var a: float = 0.18 + 0.1 * sin(_ready_pulse * 2.2)
		fx.draw_arc(Vector2(70, lp.y), 34.0, PI * 0.5, PI * 1.5, 24, Color(1, 1, 1, a), 2.0, true)
		fx.draw_arc(Vector2(v.x - 70, lp.y), 34.0, -PI * 0.5, PI * 0.5, 24, Color(1, 1, 1, a), 2.0, true)


# ------------------------------------------------------------------ autotest
func autotest() -> void:
	var v: Vector2 = main.vs()
	_press(Vector2(v.x * 0.5, v.y * 0.8), 0)
	_release(0)
	if state != "play":
		push_error("AUTOTEST keep: game did not start")
	var t: float = 0.0
	while t < 5.0:
		await main.wait(0.15)
		t += 0.15
		if orbs.size() > 0:
			var d: Dictionary = orbs[0]
			var side: int = int(d["side"])
			var p := Vector2(v.x * (0.2 if side < 0 else 0.8), v.y * 0.6)
			_press(p, 0)
			if bool(d["gold"]):
				await main.wait(0.7)
			_release(0)
	_press(Vector2(v.x * 0.1, v.y * 0.9), 0)
	_release(0)
	_calm_wave()
	score = 30
	_check_stage()
	on_back()
	if state != "paused":
		push_error("AUTOTEST keep: pause failed")
	await main.wait(0.2)
	on_back()
	await main.wait(0.6)
	_expire_all_for_test()
	await main.wait(0.8)
	if state != "over":
		push_error("AUTOTEST keep: game over not reached")
	_restart()
	await main.wait(0.4)


func _expire_all_for_test() -> void:
	energy = 0.0
	_after_energy_change()
