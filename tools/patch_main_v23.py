#!/usr/bin/env python3
"""The Light V2.3 - patch scripts/Main.gd in place.
  python3 patch_main_v23.py check   -> verify every anchor exists (no changes)
  python3 patch_main_v23.py apply   -> apply the V2.3 changes
Idempotent: running apply on an already-patched file changes nothing harmful."""
import re, sys

P = "scripts/Main.gd"
mode = sys.argv[1] if len(sys.argv) > 1 else "check"
s = open(P, encoding="utf-8").read()
problems = []


def need(cond, what):
    if not cond:
        problems.append(what)


already = "func entry_page() -> String:" in s

A_LANG2 = 'const Lang2 = preload("res://scripts/Lang2.gd")\n'
A_T = '\tif l != "en" and Lang2.S.has(key):\n'
A_DB = 'var db_url: String = ""\n'
A_READY = '\trandomize()\n\tload_profile()\n'
A_PAGES = '\t"sleep": preload("res://scripts/pages/SleepPage.gd"),\n'
A_INTRO = '\tif str(profile.get("name", "")) == "" or str(profile.get("fire", "")) == "":\n\t\tgo("setup")\n\telse:\n\t\tgo("home")\n'
A_TICK0 = "func _shake_tick(delta: float) -> void:\n"
A_TICK1 = "func _next_shake_line() -> String:\n"
A_SHAKE0 = "func shake_moment() -> void:\n"
A_WEB = "# ------------------------------------------------------------------ web bridge\n"

need(A_LANG2 in s, "Lang2 preload (V2.0+)")
need('const HeartUI = preload("res://scripts/HeartUI.gd")' in s, "HeartUI preload (V2.0+)")
need(re.search(r'const VERSION := "[^"]*"', s) is not None, "VERSION constant")
need("func confirm(" in s, "confirm()")
need("func go(n: String)" in s, "go()")
need("func save_profile()" in s, "save_profile()")
need("func apply_settings()" in s, "apply_settings()")
need(A_WEB in s, "web bridge section marker")
if not already:
    need(A_T in s, "t() Lang2 translation line")
    need(A_DB in s, "db_url variable")
    need(A_READY in s, "randomize/load_profile in _ready")
    need(A_PAGES in s, "PAGES sleep entry")
    need(A_INTRO in s, "_intro routing block")
    need(A_TICK0 in s and A_TICK1 in s and s.index(A_TICK0) < s.index(A_TICK1), "_shake_tick function")
    need(A_SHAKE0 in s and s.index(A_SHAKE0) < s.index(A_WEB), "shake_moment function")

if problems:
    print("MAIN.GD CHECK FAILED - missing: " + "; ".join(problems))
    sys.exit(3)
if mode == "check":
    print("Main.gd anchors OK" + (" (already V2.3)" if already else ""))
    sys.exit(0)

s = re.sub(r'const VERSION := "[^"]*"', 'const VERSION := "2.3.0"', s, count=1)

if not already:
    s = s.replace(A_LANG2, A_LANG2 + 'const Lang3 = preload("res://scripts/Lang3.gd")\n', 1)
    s = s.replace(A_T, '\tif l != "en" and Lang3.S.has(key):\n\t\tvar arr3: Array = Lang3.S[key]\n\t\ts = str(arr3[0]) if l == "bn" else str(arr3[1])\n\telif l != "en" and Lang2.S.has(key):\n', 1)
    s = s.replace(A_DB, A_DB + "var _defaults: Dictionary = {}\n", 1)
    s = s.replace(A_READY, '\trandomize()\n\t_defaults = profile.duplicate(true)\n\tload_profile()\n', 1)
    s = s.replace(A_PAGES, A_PAGES + '\t"heart": preload("res://scripts/pages/HeartPage.gd"),\n', 1)
    s = s.replace(A_INTRO, '\tif str(profile.get("name", "")) == "" or str(profile.get("fire", "")) == "":\n\t\tgo("setup")\n\telse:\n\t\tgo(entry_page())\n', 1)

    i0 = s.index(A_TICK0)
    i1 = s.index(A_TICK1)
    new_tick = '''func _shake_tick(delta: float) -> void:
	# V2.3: intentional shakes only. Needs 4 strong jolts within 1 s; cooldown afterwards; My Light only.
	_shake_cool = maxf(0.0, _shake_cool - delta)
	if (page_name != "mylight" and page_name != "interact") or dialog != null:
		_shake_hits.clear()
		return
	var a: Vector3 = Input.get_accelerometer()
	if a == Vector3.ZERO:
		return
	var tn: float = now_s()
	var dev: float = absf(a.length() - 9.81)
	var jerk: float = (a - _acc_prev).length()
	var first: bool = _acc_prev == Vector3.ZERO
	_acc_prev = a
	if first or _shake_cool > 0.0:
		_shake_hits.clear()
		return
	if dev > 9.0 or jerk > 18.0:
		if _shake_hits.is_empty() or tn - float(_shake_hits[_shake_hits.size() - 1]) > 0.09:
			_shake_hits.append(tn)
	while _shake_hits.size() > 0 and tn - float(_shake_hits[0]) > 1.0:
		_shake_hits.remove_at(0)
	if _shake_hits.size() >= 4:
		_shake_hits.clear()
		_shake_cool = 2.0
		shake_moment()


'''
    s = s[:i0] + new_tick + s[i1:]

    j0 = s.index(A_SHAKE0)
    j1 = s.index(A_WEB)
    new_shake = '''func shake_moment() -> void:
	# V2.3: no popup. My Light reuses its own instruction line; Play only wobbles the Light.
	if page == null or not is_instance_valid(page):
		return
	var accepted: bool = false
	if page.has_method("on_shake"):
		accepted = bool(page.call("on_shake"))
	elif page_name == "interact":
		accepted = true
	if not accepted:
		return
	_shake_cool = 6.0
	light.shake(1.1)
	light.set_expr("dizzy", 1.4)
	haptic_named("shake")
	audio.fx("whoosh", -8.0, 0.9)
	get_tree().create_timer(1.4).timeout.connect(_shake_settle)


func _shake_settle() -> void:
	if light == null:
		return
	light.set_expr("encouraged", 2.4)
	light.pulse(0.4)
	audio.fx("coo", -8.0)
	haptic(50, 0.45)


# ------------------------------------------------------------------ V2.3: daily heart routing + reset
## Home on normal days; the dedicated Your Heart page on the first opening of a new day.
func entry_page() -> String:
	HeartUI.migrate(self)
	if HeartUI.answered_today(self) or str(get_meta("heart_asked_day", "")) == today():
		return "home"
	return "heart"


## Settings -> Reset Game (after confirmation). Clears ONLY local profile data; never touches
## bundled assets, user MP3 files, project files or cloud ratings.
func reset_game() -> void:
	close_dialog()
	if audio != null:
		audio.sleep_stop(0.0)
		audio.muted_all = 0.0
	var fresh: Dictionary = _defaults.duplicate(true) if not _defaults.is_empty() else {}
	if fresh.is_empty():
		for k in profile.keys():
			var v = profile[k]
			if v is Dictionary:
				fresh[k] = {}
			elif v is Array:
				fresh[k] = []
			elif v is bool:
				fresh[k] = true
			elif v is int or v is float:
				fresh[k] = 0
			else:
				fresh[k] = ""
	profile = fresh
	profile["visits"] = 1
	for mk in ["heart_asked_day", "shake_last"]:
		if has_meta(mk):
			remove_meta(mk)
	_shake_bag.clear()
	_shake_hits.clear()
	save_profile()
	apply_settings()
	light.asleep_amt = 0.0
	light.warmth = 0.0
	light.target_brightness = 1.0
	sky_hope_target = 0.0
	sky_calm_target = 0.0
	sky_intensity = 1.0
	go("setup")
	toast_msg(t("The Light has been reset."), 2.4)


'''
    s = s[:j0] + new_shake + s[j1:]

    s = s.replace('\tstep("shake")\n\tgo("home")\n', '\tstep("shake")\n\tgo("mylight")\n', 1)
    s = s.replace('"quiet", "sleep", "settings"]:', '"quiet", "sleep", "heart", "settings"]:', 1)

open(P, "w", encoding="utf-8").write(s)
print("Main.gd patched to V2.3")
