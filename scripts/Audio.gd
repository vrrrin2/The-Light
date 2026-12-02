extends Node
## Meditation sound: bells, singing bowl, water, chimes and two soft pads.
## Pads restart themselves if a platform ignores looping (web sample playback).

var players: Array[AudioStreamPlayer] = []
var idx: int = 0
var notes: Array[AudioStream] = []
var sfx: Dictionary = {}
var pad: AudioStreamPlayer
var pad2: AudioStreamPlayer
var sound_on: bool = true
var music_on: bool = true
var pad_db: float = -9.0
var pad2_db: float = -80.0
var muted_all: float = 0.0


func _ready() -> void:
	for i in range(10):
		var path: String = "res://audio/note_%d.wav" % i
		if ResourceLoader.exists(path):
			notes.append(load(path))
	for k in ["drop", "whoosh", "fade", "heart", "bowl", "chimes"]:
		var p2: String = "res://audio/%s.wav" % k
		if ResourceLoader.exists(p2):
			sfx[k] = load(p2)
	for i in range(14):
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		players.append(pl)
	pad = _make_pad("res://audio/pad.wav")
	pad2 = _make_pad("res://audio/pad2.wav")
	print("Audio: %d notes, %d effects" % [notes.size(), sfx.size()])


func _make_pad(path: String) -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	add_child(pl)
	pl.volume_db = -60.0
	if ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		if st is AudioStreamWAV:
			var w: AudioStreamWAV = st
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * float(w.mix_rate))
		pl.stream = st
	return pl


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
	if sfx.has(fx_name):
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


func _process(delta: float) -> void:
	var t1: float = pad_db if music_on else -60.0
	var t2: float = pad2_db if music_on else -60.0
	if muted_all > 0.0:
		t1 = lerpf(t1, -60.0, muted_all)
		t2 = -60.0
	_pad_tick(pad, t1, delta, 12.0)
	_pad_tick(pad2, t2, delta, 10.0)


func _pad_tick(pl: AudioStreamPlayer, target: float, delta: float, rate: float) -> void:
	if pl == null or pl.stream == null:
		return
	pl.volume_db = move_toward(pl.volume_db, target, delta * rate)
	if target > -59.0 and not pl.playing:
		pl.play()
	elif target <= -59.0 and pl.volume_db <= -59.0 and pl.playing:
		pl.stop()
