extends Node
## Meditation sound: soft chimes, singing bowl, water, a low drone and an airy shimmer.

var players: Array[AudioStreamPlayer] = []
var idx: int = 0
var notes: Array[AudioStream] = []
var sfx: Dictionary = {}
var pad: AudioStreamPlayer
var pad2: AudioStreamPlayer
var sound_on: bool = true
var music_on: bool = true
var pad_db: float = -16.0
var pad2_db: float = -80.0


func _ready() -> void:
	_make_bus("SfxL", -0.45)
	_make_bus("SfxC", 0.0)
	_make_bus("SfxR", 0.45)
	for i in range(10):
		var path: String = "res://audio/note_%d.wav" % i
		if ResourceLoader.exists(path):
			notes.append(load(path))
	for k in ["drop", "whoosh", "fade", "heart", "bowl", "chimes"]:
		var p2: String = "res://audio/%s.wav" % k
		if ResourceLoader.exists(p2):
			sfx[k] = load(p2)
	for i in range(12):
		var pl := AudioStreamPlayer.new()
		pl.bus = "SfxC"
		add_child(pl)
		players.append(pl)
	pad = _make_pad("res://audio/pad.wav")
	pad2 = _make_pad("res://audio/pad2.wav")


func _make_bus(bus_name: String, pan: float) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var i: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")
	if absf(pan) > 0.01:
		var pe := AudioEffectPanner.new()
		pe.pan = pan
		AudioServer.add_bus_effect(i, pe)


func _make_pad(path: String) -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	add_child(pl)
	pl.volume_db = -80.0
	if ResourceLoader.exists(path):
		var st: AudioStream = load(path)
		if st is AudioStreamWAV:
			var w: AudioStreamWAV = st
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * float(w.mix_rate))
		pl.stream = st
		pl.play()
	return pl


func play(st: AudioStream, vol: float = -6.0, pitch: float = 1.0, pan: float = 0.0) -> void:
	if not sound_on or st == null or players.is_empty():
		return
	var pl: AudioStreamPlayer = players[idx]
	idx = (idx + 1) % players.size()
	pl.stream = st
	pl.volume_db = vol
	pl.pitch_scale = clampf(pitch, 0.25, 4.0)
	if pan < -0.2:
		pl.bus = "SfxL"
	elif pan > 0.2:
		pl.bus = "SfxR"
	else:
		pl.bus = "SfxC"
	pl.play()


func note(i: int, vol: float = -10.0, pan: float = 0.0, pitch: float = 1.0) -> void:
	if notes.is_empty():
		return
	play(notes[clampi(i, 0, notes.size() - 1)], vol, pitch, pan)


func fx(fx_name: String, vol: float = -10.0, pitch: float = 1.0, pan: float = 0.0) -> void:
	if sfx.has(fx_name):
		play(sfx[fx_name], vol, pitch, pan)


func chord(base: int, vol: float = -13.0) -> void:
	note(base, vol)
	note(base + 2, vol - 3.0)
	note(base + 4, vol - 5.0)


func _process(delta: float) -> void:
	var t1: float = pad_db if music_on else -80.0
	var t2: float = pad2_db if music_on else -80.0
	if pad != null:
		pad.volume_db = move_toward(pad.volume_db, t1, delta * 10.0)
	if pad2 != null:
		pad2.volume_db = move_toward(pad2.volume_db, t2, delta * 8.0)
