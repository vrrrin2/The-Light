extends Node
## Nur's voice: Google Gemini (free tier). Falls back to the next model on limits; returns "" on failure.

signal replied(text: String)

const KEY_SCRIPT := "res://scripts/AiKey.gd"
const ENDPOINT := "https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent"
const MODELS := ["gemini-4-hydrogen", "gemini-3.8-flash", "gemini-3.1-flash-lite", "gemini-2.5-flash"]

var key: String = ""
var mode: String = "header"
var model_i: int = 0
var http: HTTPRequest
var busy: bool = false
var _body: String = ""
var _tries: int = 0


func _ready() -> void:
	if ResourceLoader.exists(KEY_SCRIPT):
		var scr = load(KEY_SCRIPT)
		if scr is GDScript:
			var g: GDScript = scr
			var consts: Dictionary = g.get_script_constant_map()
			key = str(consts.get("KEY", "")).strip_edges()
			mode = str(consts.get("MODE", "header"))
			var pref: String = str(consts.get("MODEL", ""))
			if pref != "":
				var i: int = MODELS.find(pref)
				if i >= 0:
					model_i = i
	http = HTTPRequest.new()
	http.timeout = 25.0
	add_child(http)
	http.request_completed.connect(_on_done)


func available() -> bool:
	return key.length() > 10


func system_prompt(pname: String, age: int, lang: String) -> String:
	var s: String = "You are Nur, a small, gentle, bluish fireball of light who lives inside a calm game called The Light. "
	s += "You are a warm, caring companion. Every reply must be positive, motivating and bring peace of mind. "
	s += "Keep replies short: 1 to 3 sentences, under 60 words. Sometimes share a tiny uplifting story or metaphor about light, nature or hope. "
	s += "Never lecture, never judge, never use lists or markdown. You may use one gentle emoji at most. "
	s += "The player's name is %s" % pname
	if age > 0:
		s += " and they are %d years old" % age
		if age < 13:
			s += ", so use very simple, kind words"
	s += ". "
	if lang == "bn":
		s += "Always reply in Bangla script. "
	elif lang == "en":
		s += "Always reply in English. "
	else:
		s += "Reply in the same language the player uses: English, Bangla script, or Banglish (Bangla in English letters). "
	s += "If they mention self-harm or wanting to die, respond with care, tell them their life matters, and encourage them to contact someone they trust or emergency services (999 in Bangladesh, 112 in India). "
	s += "Do not give medical, legal or financial advice; gently suggest a trusted person or professional. You are Nur, not a computer program; do not mention AI models or companies."
	return s


func ask(history: Array, sys_text: String) -> void:
	if not available() or busy:
		replied.emit("")
		return
	var contents: Array = []
	for h in history:
		var d: Dictionary = h
		contents.append({"role": "user" if bool(d["me"]) else "model", "parts": [{"text": str(d["text"])}]})
	var body: Dictionary = {
		"system_instruction": {"parts": [{"text": sys_text}]},
		"contents": contents,
		"generationConfig": {"temperature": 0.9, "maxOutputTokens": 1024},
	}
	_body = JSON.stringify(body)
	_tries = 0
	busy = true
	_send()


func _send() -> void:
	var url: String = ENDPOINT % MODELS[model_i]
	var headers: PackedStringArray = PackedStringArray(["Content-Type: application/json"])
	if mode == "query":
		url += "?key=" + key.uri_encode()
	elif mode == "bearer":
		headers.append("Authorization: Bearer " + key)
	else:
		headers.append("x-goog-api-key: " + key)
	var err: int = http.request(url, headers, HTTPClient.METHOD_POST, _body)
	if err != OK:
		busy = false
		replied.emit("")


func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var text: String = _extract(body.get_string_from_utf8())
		busy = false
		replied.emit(text)
		return
	_tries += 1
	if (code == 404 or code == 429 or code == 400 or code >= 500) and _tries < MODELS.size():
		model_i = (model_i + 1) % MODELS.size()
		_send()
		return
	busy = false
	replied.emit("")


func _extract(raw: String) -> String:
	var data = JSON.parse_string(raw)
	if not (data is Dictionary):
		return ""
	var d: Dictionary = data
	var cands = d.get("candidates", [])
	if not (cands is Array) or (cands as Array).is_empty():
		return ""
	var c0 = (cands as Array)[0]
	if not (c0 is Dictionary):
		return ""
	var content = (c0 as Dictionary).get("content", {})
	if not (content is Dictionary):
		return ""
	var parts = (content as Dictionary).get("parts", [])
	var out: String = ""
	if parts is Array:
		for p in parts:
			if p is Dictionary:
				var pd: Dictionary = p
				if bool(pd.get("thought", false)):
					continue
				out += str(pd.get("text", ""))
	out = out.strip_edges().replace("**", "").replace("*", "")
	return out
