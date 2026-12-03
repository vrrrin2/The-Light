extends Node
## Meditation sound: chimes, bowl, water, character voices, two soft pads, and a separate sleep player.
## Each sound has a short cooldown so quick gestures never stack into noise.

const COOLDOWN := {"giggle": 0.18, "sparkle": 0.3, "purr": 0.5, "coo": 0.35, "whee": 0.3, "shy": 0.4, "yawn": 0.8, "wake": 0.6, "surprise": 0.3, "heart": 0.5, "drop": 0.06, "whoosh": 0.15, "bowl": 0.25, "chimes": 0.3, "fade": 0.2}

var players: Array[AudioStreamPlayer] = []
var idx: int = 0
var notes: Array[AudioStream] = []
var sfx: Dictionary = {}
var last_play: Dictionary = {}
var pad: AudioStreamPlayer
var pad2: AudioStreamPlayer
var sleep: AudioStreamPlayer
var sound_on: bool = true
var music_on: bool = true
var pad_db: float = -9.0
var pad2_db: float = -80.0
var muted_all: float = 0.0
var sleep_target_db: float = -6.0
var sleep_fade: float = 1.0
var sleep_fade_target: float = 1.0
var sleep_fade_rate: float = 1.0
var sleep_queue: Array = []
var sleep_loop: bool = false


func _ready() -> void:
	for i in range(10):
		var path: String = "res://audio/note_%d.wav" % i
		if ResourceLoader.exists(path):
			notes.append(load(path))
	for k in ["drop", "whoosh", "fade", "heart", "bowl", "chimes", "giggle", "sparkle", "purr", "coo", "whee", "shy", "yawn", "wake", "surprise"]:
		var p2: String = "res://audio/%s.wav" % k
		if ResourceLoader.exists(p2):
			sfx[k] = load(p2)
	for i in range(14):
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		players.append(pl)
	pad = _make_pad("res://audio/pad.wav")
	pad2 = _make_pad("res://audio/pad2.wav")
	sleep = AudioStreamPlayer.new()
	add_child(sleep)
	sleep.finished.connect(_on_sleep_finished)


func _make_pad(path: String) -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	add_child(pl)
	pl.volume_db = -60.0
	if ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		_set_loop(st, true)
		pl.stream = st
	return pl


func _set_loop(st: AudioStream, on: bool) -> void:
	if st is AudioStreamWAV:
		var w: AudioStreamWAV = st
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD if on else AudioStreamWAV.LOOP_DISABLED
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * float(w.mix_rate))
	elif st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = on
	elif st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = on


func play(st: AudioStream, vol: float = -6.0, pitch: float = 1.0) -> void:
	if not sound_on or st == null or players.is_empty():
		return
	var pl: AudioStreamPlayer = players[idx]
	idx = (idx + 1) % players.size()
	pl.stream = st
	pl.volume_db = vol
	pl.pitch_scale = clampf(pitch, 0.25, 4.0)
	pl.play()


func note(i: int, vol: float = -6.0, _pan: float = 0.0, pitch: float = 1.0) -> void:
	if notes.is_empty():
		return
	play(notes[clampi(i, 0, notes.size() - 1)], vol, pitch)


func fx(fx_name: String, vol: float = -6.0, pitch: float = 1.0, _pan: float = 0.0) -> void:
	if not sfx.has(fx_name):
		return
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	var cd: float = float(COOLDOWN.get(fx_name, 0.05))
	if now - float(last_play.get(fx_name, -10.0)) < cd:
		return
	last_play[fx_name] = now
	play(sfx[fx_name], vol, pitch)


func chord(base: int, vol: float = -8.0) -> void:
	note(base, vol)
	note(base + 2, vol - 2.0)
	note(base + 4, vol - 4.0)


func test() -> void:
	var was: bool = sound_on
	sound_on = true
	fx("bowl", -2.0)
	chord(2, -5.0)
	sound_on = was


# ------------------------------------------------------------------ sleep player
## streams: one or more streams played in order (a playlist). loop: repeat the whole list.
func sleep_play(streams: Array, loop: bool, vol_db: float) -> void:
	sleep.stop()
	sleep_queue = streams.duplicate()
	sleep_loop = loop
	sleep_target_db = vol_db
	sleep_fade = 0.0
	sleep_fade_target = 1.0
	sleep_fade_rate = 0.5
	_next_sleep()


func _next_sleep() -> void:
	if sleep_queue.is_empty():
		return
	var st: AudioStream = sleep_queue[0]
	var single: bool = sleep_queue.size() == 1
	_set_loop(st, sleep_loop and single)
	sleep.stream = st
	sleep.volume_db = _sleep_db()
	sleep.play()


func _on_sleep_finished() -> void:
	if sleep_queue.size() > 1:
		var first = sleep_queue.pop_front()
		if sleep_loop:
			sleep_queue.append(first)
		_next_sleep()
	elif sleep_loop and not sleep_queue.is_empty():
		_next_sleep()


func sleep_pause(paused: bool) -> void:
	sleep.stream_paused = paused


func sleep_is_playing() -> bool:
	return sleep.playing and not sleep.stream_paused


func sleep_stop(fade_s: float = 0.0) -> void:
	if fade_s <= 0.0:
		sleep.stop()
		sleep_queue.clear()
		sleep_fade = 0.0
		sleep_fade_target = 0.0
	else:
		sleep_fade_target = 0.0
		sleep_fade_rate = 1.0 / fade_s


func sleep_set_volume(vol_db: float) -> void:
	sleep_target_db = vol_db


func _sleep_db() -> float:
	if not sound_on or sleep_fade <= 0.001:
		return -60.0
	return sleep_target_db + linear_to_db(sleep_fade)


func _process(delta: float) -> void:
	var t1: float = pad_db if music_on else -60.0
	var t2: float = pad2_db if music_on else -60.0
	if muted_all > 0.0:
		t1 = lerpf(t1, -60.0, muted_all)
		t2 = -60.0
	if sleep.playing:
		t1 = -60.0
		t2 = -60.0
	_pad_tick(pad, t1, delta, 12.0)
	_pad_tick(pad2, t2, delta, 10.0)
	sleep_fade = move_toward(sleep_fade, sleep_fade_target, delta * sleep_fade_rate)
	if sleep.playing:
		sleep.volume_db = _sleep_db()
		if sleep_fade_target <= 0.0 and sleep_fade <= 0.001:
			sleep.stop()
			sleep_queue.clear()


func _pad_tick(pl: AudioStreamPlayer, target: float, delta: float, rate: float) -> void:
	if pl == null or pl.stream == null:
		return
	pl.volume_db = move_toward(pl.volume_db, target, delta * rate)
	if target > -59.0 and not pl.playing:
		pl.play()
	elif target <= -59.0 and pl.volume_db <= -59.0 and pl.playing:
		pl.stop()
