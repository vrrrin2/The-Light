#!/usr/bin/env bash
# =====================================================================
#  THE LIGHT  -  V2.3  -  GitHub Codespaces patch script
#  Godot 4.7.2 | Portrait | Android APK + Web
#  Upgrades the working V2.2 project in place.
#  Never pushes to GitHub. Never triggers GitHub Actions.
#
#  chmod +x The_Light_V2_3.sh && ./The_Light_V2_3.sh
#
#  Options:
#    --test     also run the full headless autotest (Heart page, shake, reset, all pages)
#    --web      also export the Web build locally and print its measured size
#    --deploy   with --web: also deploy that build to your existing Firebase site
# =====================================================================
set -Eeuo pipefail

APP_VERSION="2.3.0"
APK_CODE="12"
GODOT_VERSION="4.7.2"
RUN_TEST=0
DO_WEB=0
DO_DEPLOY=0
for a in "$@"; do
  case "$a" in
    --test) RUN_TEST=1 ;;
    --web) DO_WEB=1 ;;
    --deploy) DO_DEPLOY=1 ;;
  esac
done

say()  { printf '\n\033[1;36m> %s\033[0m\n' "$*"; }
ok()   { printf '\033[1;32m  [ok] %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m  [!] %s\033[0m\n' "$*"; }
die()  { printf '\n\033[1;31m[X] %s\033[0m\n' "$*"; exit 1; }
dsize() { if [ -e "$1" ]; then du -sb "$1" 2>/dev/null | cut -f1; else echo 0; fi; }
hsize() { python3 -c "import sys;n=float(sys.argv[1]);u=['B','KB','MB','GB'];i=0
while n>=1024 and i<3: n/=1024;i+=1
print(('%.1f %s'%(n,u[i])) if i else '%d B'%n)" "$1"; }

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
[ -n "$ROOT" ] || die "Please run this inside your The-Light repository folder in Codespaces."
cd "$ROOT"
for t in python3 curl unzip git tar du; do command -v "$t" >/dev/null 2>&1 || die "Missing tool: $t"; done
mkdir -p .tl_backup .tl_logs
touch .tl_backup/.gdignore .tl_logs/.gdignore

# ============================ 1. PRE-FLIGHT (nothing changed yet) ============================
say "1. Checking the V2.2 project"
need() { [ -f "$1" ] && grep -q -- "$2" "$1"; }
MISSING=""
need project.godot "run/main_scene" || MISSING="$MISSING project.godot"
need export_presets.cfg 'name="Android"' || MISSING="$MISSING export_presets(Android)"
need export_presets.cfg 'name="Web"' || MISSING="$MISSING export_presets(Web)"
need scripts/Main.gd "Lang2" || MISSING="$MISSING Main.gd(V2.x)"
need scripts/UI.gd "func scroll_area" || MISSING="$MISSING UI.gd"
need scripts/Light.gd "func shake" || MISSING="$MISSING Light.gd(shake)"
need scripts/Light.gd "asleep_amt" || MISSING="$MISSING Light.gd(asleep_amt)"
need scripts/Audio.gd "func sleep_stop" || MISSING="$MISSING Audio.gd"
need scripts/Words.gd "WELCOME_BACK" || MISSING="$MISSING Words.gd"
need scripts/Lang2.gd "const S" || MISSING="$MISSING Lang2.gd"
need scripts/pages/SleepPage.gd "Start Sleep" || MISSING="$MISSING SleepPage.gd(V2.2)"
need scripts/pages/SleepCard.gd "signal pressed" 2>/dev/null || need scripts/SleepCard.gd "signal pressed" || MISSING="$MISSING SleepCard.gd"
[ -f scripts/HeartUI.gd ] || MISSING="$MISSING HeartUI.gd"
[ -f scripts/pages/SetupPage.gd ] || MISSING="$MISSING SetupPage.gd"
[ -f scripts/pages/MyLightPage.gd ] || MISSING="$MISSING MyLightPage.gd"
[ -f scripts/pages/SettingsPage.gd ] || MISSING="$MISSING SettingsPage.gd"
[ -f scripts/pages/HomePage.gd ] || MISSING="$MISSING HomePage.gd"
if [ -n "$MISSING" ]; then
  die "V2.3 needs the working V2.2 project. Missing:$MISSING. Nothing was changed."
fi
mkdir -p tools
cat > tools/patch_main_v23.py <<'TL_V23_PATCH'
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
TL_V23_PATCH
if ! python3 tools/patch_main_v23.py check > .tl_logs/v2_3_check.log 2>&1; then
  cat .tl_logs/v2_3_check.log
  rm -f tools/patch_main_v23.py
  die "Main.gd is not the expected V2.2 version, so nothing was changed. Please send me a screenshot."
fi
ok "V2.2 project found ($(cat .tl_logs/v2_3_check.log))"

# ============================ 2. BACKUP ============================
say "2. Backing up"
TS="$(date +%Y%m%d_%H%M%S)"
BACKUP=".tl_backup/before_v2_3_$TS.tgz"
BK=(scripts project.godot export_presets.cfg)
[ -d tools ] && BK+=(tools)
tar -czf "$BACKUP" "${BK[@]}"
ok "Backup: $BACKUP"
restore_files() {
  warn "Restoring your V2.2 files..."
  rm -rf scripts
  tar -xzf "$BACKUP"
  ok "V2.2 restored."
}
on_err() {
  local code=$?
  trap - ERR
  restore_files
  die "Stopped at line $1 (exit $code). Your project was restored. Nothing was pushed."
}
trap 'on_err $LINENO' ERR

# ============================ 3. WRITE V2.3 FILES ============================
say "3. Writing V2.3 files"
mkdir -p scripts/pages
cat > 'scripts/Lang3.gd' <<'TL_V23_EOF_00'
extends RefCounted
## V2.3 UI text in Bangla and Banglish. Checked first. Key = English. Value = [Bangla, Banglish].

const S := {
	"How is your heart today, {name}?": ["আজ তোমার মনটা কেমন, {name}?", "Aj tomar mon ta kemon, {name}?"],
	"Not now": ["এখন না", "Ekhon na"],
	"Reset Game": ["গেম রিসেট", "Game reset"],
	"Reset The Light?": ["The Light রিসেট করবে?", "The Light reset korbe?"],
	"Start again from the beginning. Your sounds, stories and Quran files stay.": ["একদম শুরু থেকে আবার শুরু করো। তোমার শব্দ, গল্প আর কুরআনের ফাইল থেকে যাবে।", "Ekdom shuru theke abar shuru koro. Tomar shobdo, golpo ar Quran-er file theke jabe."],
	"Tap to enter the game": ["গেমে ঢুকতে ছুঁয়ে দাও", "Game-e dhukte chuye dao"],
	"The Light has been reset.": ["The Light রিসেট হয়েছে।", "The Light reset hoyeche."],
	"This will remove your saved progress and preferences and return The Light to its initial state.": ["এতে তোমার সেভ করা অগ্রগতি ও পছন্দগুলো মুছে যাবে, আর The Light শুরুর অবস্থায় ফিরে যাবে।", "Ete tomar save kora ogrogoti o pochondo gulo muche jabe, ar The Light shurur obosthay fire jabe."],
}
TL_V23_EOF_00
cat > 'scripts/ShakeWords.gd' <<'TL_V23_EOF_01'
extends RefCounted
## V2.3 shake messages for My Light: short lines for shaky, uncertain moments in life. Offline.

const LINES := {
	"en": [
		"When life shakes you, hold on to your light.",
		"You can bend without breaking.",
		"Even a shaken heart can find its rhythm again.",
		"The storm may shake you, but it does not define you.",
		"Breathe. Find your balance. Begin again.",
		"Some days shake us. We still move forward.",
		"Your ground may move. Your hope can remain.",
		"A shaky moment is not a shaky life.",
		"Pause. Breathe. You are still standing.",
		"Let the moment shake. Let your light stay steady.",
		"You have survived uncertain moments before.",
		"When everything feels unsteady, return to your light.",
		"Steady breath, steady heart.",
		"Roots grow deepest in the wind.",
		"This moment will pass. You will remain.",
		"Hold on. Morning always comes.",
	],
	"bn": [
		"জীবন যখন নাড়িয়ে দেয়, নিজের আলোটা ধরে রাখো।",
		"তুমি নুয়ে পড়তে পারো, তবু ভাঙবে না।",
		"নড়ে যাওয়া মনও আবার ছন্দ খুঁজে পায়।",
		"ঝড় তোমাকে নাড়াতে পারে, কিন্তু তোমার পরিচয় নয়।",
		"শ্বাস নাও। ভারসাম্য খোঁজো। আবার শুরু করো।",
		"কিছু দিন আমাদের নাড়িয়ে দেয়। তবু আমরা এগোই।",
		"মাটি সরে যেতে পারে। আশা থেকে যায়।",
		"টলমলে মুহূর্ত মানেই টলমলে জীবন নয়।",
		"থামো। শ্বাস নাও। তুমি এখনো দাঁড়িয়ে আছ।",
		"মুহূর্তটা কাঁপুক। তোমার আলো স্থির থাকুক।",
		"অনিশ্চিত সময় তুমি আগেও পার করেছ।",
		"সব অস্থির লাগলে, নিজের আলোর কাছে ফেরো।",
		"স্থির শ্বাস, স্থির মন।",
		"বাতাসেই শিকড় সবচেয়ে গভীরে যায়।",
		"এই মুহূর্ত চলে যাবে। তুমি থেকে যাবে।",
		"ধরে রাখো। সকাল আসবেই।",
	],
	"bl": [
		"Jibon jokhon nariye dey, nijer alo ta dhore rakho.",
		"Tumi nuye porte paro, tobu bhangbe na.",
		"Nore jawa mon-o abar chondo khuje pay.",
		"Jhor tomake narate pare, kintu tomar porichoy noy.",
		"Shash nao. Bharshammo khojo. Abar shuru koro.",
		"Kichu din amader nariye dey. Tobu amra egoi.",
		"Mati shore jete pare. Asha theke jay.",
		"Tolmole muhurto manei tolmole jibon noy.",
		"Thamo. Shash nao. Tumi ekhono dariye acho.",
		"Muhurto ta kapuk. Tomar alo sthir thakuk.",
		"Onishchito shomoy tumi ageo par korecho.",
		"Shob osthir lagle, nijer alor kache fero.",
		"Sthir shash, sthir mon.",
		"Batashei shikor shobcheye gobhire jay.",
		"Ei muhurto chole jabe. Tumi theke jabe.",
		"Dhore rakho. Shokal ashbei.",
	],
}
TL_V23_EOF_01
cat > 'scripts/HeartUI.gd' <<'TL_V23_EOF_02'
extends RefCounted
## Your Heart (V2.3): data, supportive taglines and the history list.
## The daily question itself is a dedicated page (scripts/pages/HeartPage.gd) - never an overlay on Home.
## Data: profile["heart_log"] = [{"date": "YYYY-MM-DD", "state": "Peaceful"}, ...] newest first.

const UI = preload("res://scripts/UI.gd")

const STATES := ["Peaceful", "Good", "Hopeful", "Tired", "Low", "Heavy"]
const COLORS := {
	"Peaceful": Color(0.55, 0.85, 1.0),
	"Good": Color(0.55, 0.95, 0.80),
	"Hopeful": Color(1.0, 0.86, 0.60),
	"Tired": Color(0.72, 0.74, 0.95),
	"Low": Color(0.62, 0.68, 0.88),
	"Heavy": Color(0.80, 0.64, 0.88),
}
const EXPR := {"Peaceful": "calm", "Good": "happy", "Hopeful": "encouraged", "Tired": "sleepy", "Low": "love", "Heavy": "love"}
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

const TAGLINES := {
	"Peaceful": {
		"en": ["Keep this calm close today.", "Peace looks beautiful on you.", "Carry this quiet light with you.", "Let today stay soft and steady."],
		"bn": ["আজ এই শান্তিটা কাছে রেখো।", "শান্তিতে তোমাকে সুন্দর লাগে।", "এই নীরব আলোটা সাথে রাখো।", "আজকের দিনটা নরম আর স্থির থাকুক।"],
		"bl": ["Aj ei shanti ta kache rekho.", "Shantite tomake shundor lage.", "Ei nirob alo ta shathe rakho.", "Ajker din ta norom ar sthir thakuk."],
	},
	"Good": {
		"en": ["That makes your Light glow brighter.", "Hold on to this good feeling.", "Your joy is a light for today.", "Let this goodness grow gently."],
		"bn": ["এতে তোমার আলো আরও উজ্জ্বল হলো।", "এই ভালো লাগাটা ধরে রাখো।", "তোমার আনন্দই আজকের আলো।", "এই ভালোটুকু ধীরে ধীরে বাড়ুক।"],
		"bl": ["Ete tomar alo aro ujjol holo.", "Ei bhalo laga ta dhore rakho.", "Tomar anondoi ajker alo.", "Ei bhalotuku dhire dhire baruk."],
	},
	"Hopeful": {
		"en": ["Hold on to that hope. It is light.", "Hope is the first light of morning.", "Small hopes grow into bright days.", "Keep walking toward your light."],
		"bn": ["আশাটা ধরে রাখো। ওটাই আলো।", "আশা হলো ভোরের প্রথম আলো।", "ছোট্ট আশা থেকেই উজ্জ্বল দিন আসে।", "তোমার আলোর দিকে হাঁটতে থাকো।"],
		"bl": ["Asha ta dhore rakho. Otai alo.", "Asha holo bhorer prothom alo.", "Chotto asha thekei ujjol din ashe.", "Tomar alor dike hatte thako."],
	},
	"Tired": {
		"en": ["Rest is allowed. Go gently today.", "Even the sun rests each night.", "Slow is still moving forward.", "Be soft with yourself today."],
		"bn": ["বিশ্রাম নেওয়া যায়। আজ ধীরে চলো।", "সূর্যও প্রতি রাতে বিশ্রাম নেয়।", "ধীরে চলাও এগিয়ে চলা।", "আজ নিজের সাথে নরম থেকো।"],
		"bl": ["Bishram neowa jay. Aj dhire cholo.", "Shurjo-o proti raate bishram ney.", "Dhire cholao egiye chola.", "Aj nijer shathe norom theko."],
	},
	"Low": {
		"en": ["Take today gently. Your Light is with you.", "Low days pass. You are not alone.", "One small breath at a time.", "Even a small light changes a dark room."],
		"bn": ["আজ নিজের সাথে কোমল থেকো। তোমার আলো পাশে আছে।", "মন খারাপের দিনও কেটে যায়। তুমি একা নও।", "একটু একটু করে শ্বাস নাও।", "ছোট্ট আলোও অন্ধকার ঘর বদলে দেয়।"],
		"bl": ["Aj nijer shathe komol theko. Tomar alo pashe ache.", "Mon kharaper din-o kete jay. Tumi eka nao.", "Ektu ektu kore shash nao.", "Chotto alo-o ondhokar ghor bodle dey."],
	},
	"Heavy": {
		"en": ["You don't carry it alone. Your Light is here.", "Set some of it down. Breathe.", "Heavy hearts still hold light.", "Let today be lighter, one step at a time."],
		"bn": ["একা বইতে হবে না। তোমার আলো পাশে আছে।", "কিছুটা নামিয়ে রাখো। শ্বাস নাও।", "ভারী মনেও আলো থাকে।", "একটা একটা পা ফেলে আজকের দিনটা হালকা হোক।"],
		"bl": ["Eka boite hobe na. Tomar alo pashe ache.", "Kichuta namiye rakho. Shash nao.", "Bhari mone-o alo thake.", "Ekta ekta pa fele ajker din ta halka hok."],
	},
}


## Makes old or missing save data safe, and converts a V1.1 heart check-in into one diary entry.
static func migrate(m) -> void:
	var p: Dictionary = m.profile
	var raw = p.get("heart_log", [])
	var log: Array = raw if raw is Array else []
	var old = p.get("heart", {})
	if old is Dictionary and not bool(p.get("heart_migrated", false)):
		var od: Dictionary = old
		var d: String = str(od.get("date", ""))
		if d.length() == 10:
			var sc: int = int(od.get("score", 8))
			var st: String = "Heavy"
			if sc >= 12:
				st = "Peaceful"
			elif sc >= 8:
				st = "Good"
			elif sc >= 4:
				st = "Tired"
			var exists: bool = false
			for e in log:
				if e is Dictionary and str((e as Dictionary).get("date", "")) == d:
					exists = true
			if not exists:
				log.append({"date": d, "state": st})
		p["heart_migrated"] = true
	var clean: Array = []
	var seen: Dictionary = {}
	for e in log:
		if not (e is Dictionary):
			continue
		var ed: Dictionary = e
		var dd: String = str(ed.get("date", ""))
		var ss: String = str(ed.get("state", ""))
		if dd.length() != 10 or not STATES.has(ss) or seen.has(dd):
			continue
		seen[dd] = true
		clean.append({"date": dd, "state": ss})
	clean.sort_custom(func(a, b) -> bool: return str(a["date"]) > str(b["date"]))
	while clean.size() > 400:
		clean.pop_back()
	p["heart_log"] = clean
	if not clean.is_empty():
		p["heart_today_date"] = str(clean[0]["date"])
		p["heart_today_state"] = str(clean[0]["state"])


static func answered_today(m) -> bool:
	for e in m.profile.get("heart_log", []):
		if e is Dictionary and str((e as Dictionary).get("date", "")) == m.today():
			return true
	return false


## Kept for compatibility: opens the dedicated Your Heart page.
static func maybe_ask(m) -> void:
	if not answered_today(m):
		ask(m)


static func ask(m) -> void:
	m.close_dialog()
	m.go("heart")


static func record(m, state: String) -> void:
	migrate(m)
	var log: Array = m.profile["heart_log"]
	var day: String = m.today()
	for i in range(log.size() - 1, -1, -1):
		if str((log[i] as Dictionary).get("date", "")) == day:
			log.remove_at(i)
	log.push_front({"date": day, "state": state})
	m.profile["heart_log"] = log
	m.profile["heart_today_date"] = day
	m.profile["heart_today_state"] = state
	m.save_profile()
	m.journal_add("heart", 1.0)


## One random supportive line for the chosen state, never the same line twice in a row.
static func pick_tagline(m, state: String) -> String:
	var pool: Dictionary = TAGLINES.get(state, TAGLINES["Low"])
	var arr: Array = pool.get(m.lang(), pool["en"])
	var last: String = str(m.profile.get("heart_last_line", ""))
	var idx: int = randi() % arr.size()
	if arr.size() > 1 and "%s:%d" % [state, idx] == last:
		idx = (idx + 1 + randi() % (arr.size() - 1)) % arr.size()
	m.profile["heart_last_line"] = "%s:%d" % [state, idx]
	m.save_profile()
	return str(arr[idx]).replace("{name}", m.player_name())


static func reply_for(m, state: String) -> String:
	return pick_tagline(m, state)


static func fmt_date(m, d: String) -> String:
	if d == m.today():
		return m.t("Today")
	var parts: PackedStringArray = d.split("-")
	if parts.size() != 3:
		return d
	var mi: int = clampi(int(parts[1]) - 1, 0, 11)
	var s: String = "%02d %s" % [int(parts[2]), m.t(str(MONTHS[mi]))]
	if parts[0] != m.today().substr(0, 4):
		s += " " + parts[0]
	return s


## Heart history: date - condition, newest first, scrolls safely, opens separately from Home.
static func show_history(m) -> void:
	migrate(m)
	var inner: VBoxContainer = m._dialog_shell(m.t("Your Heart"), "", 640.0)
	var log: Array = m.profile["heart_log"]
	if log.is_empty():
		inner.add_child(UI.label(m.t("No entries yet. Your daily heart notes will appear here."), 22, UI.C_MUTED))
	for e in log:
		var ed: Dictionary = e
		var st: String = str(ed["state"])
		var col: Color = COLORS.get(st, UI.C_ACCENT)
		var rowp := PanelContainer.new()
		rowp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rowp.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.04), Color(1, 1, 1, 0.07), 22, 1, 22, 14))
		inner.add_child(rowp)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 16)
		rowp.add_child(row)
		var dl: Label = UI.label(fmt_date(m, str(ed["date"])), 23, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		dl.custom_minimum_size = Vector2(170, 0)
		row.add_child(dl)
		var ic: Control = UI.icon("heart", 30, col)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var sl: Label = UI.label(m.t(st), 23, col.lerp(Color(1, 1, 1), 0.45), HORIZONTAL_ALIGNMENT_LEFT)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sl)
	var outer: VBoxContainer = m._outer(inner)
	if not answered_today(m):
		var ask_b: Button = m.pill(m.t("How are you today?"), 25, true)
		outer.add_child(ask_b)
		ask_b.pressed.connect(func() -> void: ask(m))
	var close_b: Button = m.pill(m.t("Close"), 25, false)
	outer.add_child(close_b)
	close_b.pressed.connect(Callable(m, "close_dialog"))
	m.light.set_expr("love", 1.5)
TL_V23_EOF_02
cat > 'scripts/pages/HeartPage.gd' <<'TL_V23_EOF_03'
extends Control
## Your Heart (V2.3): a dedicated daily check-in between the player and the Light.
## Shown INSTEAD of Home on the first opening of a new local day - Home is never built behind it.
## Flow: one question -> choose -> Light reacts -> random supportive tagline + "Tap to enter the game"
##       -> tap enters Home at once, or Home opens automatically 3 seconds after the tagline appears.

const UI = preload("res://scripts/UI.gd")
const HeartUI = preload("res://scripts/HeartUI.gd")

const AUTO_ENTER := 3.0

var main
var state: String = "ask"
var question: Label
var grid: GridContainer
var answer_btns: Dictionary = {}
var not_now: Button
var tagline: Label
var tap_label: Label
var chosen: String = ""
var _enter_left: float = -1.0
var _reply_age: float = 0.0
var _t: float = 0.0
var _entering: bool = false


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.28))
	main.light.size_mul = 1.15
	main.light.wander = true
	main.light.wander_radius = 14.0
	main.light.wander_speed = 0.6
	main.light.breathe_speed = 0.8
	main.light.set_base("curious")
	main.light.set_expr("happy", 1.4)
	main.sky_calm_target = 0.6
	main.audio.pad_db = -11.0

	question = UI.label(main.t("How is your heart today, {name}?"), 32, UI.C_TEXT)
	add_child(question)
	UI.place(question, 0.0, 0.45, 1.0, 0.45, 48.0, -60.0, -48.0, 36.0)
	question.modulate.a = 0.0

	grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	UI.place(grid, 0.0, 0.52, 1.0, 0.52, 56.0, 0.0, -56.0, 290.0)
	var i: int = 0
	for st in HeartUI.STATES:
		var s: String = st
		var b: Button = _answer_button(s)
		grid.add_child(b)
		answer_btns[s] = b
		b.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.75 + 0.07 * float(i))
		tw.tween_property(b, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
		i += 1

	not_now = Button.new()
	not_now.text = main.t("Not now")
	not_now.flat = true
	not_now.focus_mode = Control.FOCUS_NONE
	not_now.add_theme_font_size_override("font_size", 20)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		not_now.add_theme_color_override(cn, Color(0.64, 0.71, 0.82, 0.45))
	add_child(not_now)
	UI.place(not_now, 0.3, 1.0, 0.7, 1.0, 0.0, -110.0, 0.0, -56.0)
	not_now.pressed.connect(_skip)
	not_now.modulate.a = 0.0

	tagline = UI.label("", 31, Color(1.0, 0.95, 0.88))
	add_child(tagline)
	UI.place(tagline, 0.0, 0.54, 1.0, 0.54, 56.0, -70.0, -56.0, 50.0)
	tagline.add_theme_color_override("font_shadow_color", Color(1.0, 0.85, 0.6, 0.0))
	tagline.add_theme_constant_override("shadow_offset_x", 0)
	tagline.add_theme_constant_override("shadow_offset_y", 0)
	tagline.add_theme_constant_override("shadow_outline_size", 10)
	tagline.modulate.a = 0.0
	tap_label = UI.label(main.t("Tap to enter the game"), 21, Color(0.64, 0.71, 0.82))
	add_child(tap_label)
	UI.place(tap_label, 0.0, 0.54, 1.0, 0.54, 56.0, 62.0, -56.0, 104.0)
	tap_label.modulate.a = 0.0

	var tw2 := create_tween()
	tw2.tween_interval(0.35)
	tw2.tween_property(question, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	tw2.parallel().tween_property(not_now, "modulate:a", 1.0, 1.2).set_delay(0.9)


func _answer_style(col: Color, alpha: float, border: float) -> StyleBoxFlat:
	var sb: StyleBoxFlat = UI.box(Color(col.r, col.g, col.b, alpha), Color(col.r, col.g, col.b, border), 40, 1, 16, 14)
	return sb


func _answer_button(s: String) -> Button:
	var col: Color = HeartUI.COLORS[s]
	var b := Button.new()
	b.text = main.t(s)
	b.focus_mode = Control.FOCUS_NONE
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 82)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_stylebox_override("normal", _answer_style(col, 0.07, 0.32))
	b.add_theme_stylebox_override("hover", _answer_style(col, 0.11, 0.42))
	b.add_theme_stylebox_override("pressed", _answer_style(col, 0.24, 0.70))
	b.add_theme_stylebox_override("disabled", _answer_style(col, 0.24, 0.70))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.add_theme_color_override(cn, col.lerp(Color(1, 1, 1), 0.55))
	b.button_down.connect(func() -> void:
		if state != "ask":
			return
		main.haptic(22, 0.35)
		main.light.look(b.get_global_rect().get_center(), 1.2)
		main.light.set_palette(main.theme_data()["core"], (main.theme_data()["aura"] as Color).lerp(col, 0.25))
	)
	b.pressed.connect(func() -> void: _choose(s))
	return b


func _choose(s: String) -> void:
	if state != "ask":
		return
	state = "reply"
	chosen = s
	var col: Color = HeartUI.COLORS[s]
	HeartUI.record(main, s)
	main.set_meta("heart_asked_day", main.today())
	for k in answer_btns.keys():
		var b: Button = answer_btns[k]
		b.disabled = true
		var tw := create_tween()
		tw.tween_property(b, "modulate:a", 0.0, 0.25 if str(k) != s else 0.6).set_trans(Tween.TRANS_SINE)
	var tq := create_tween()
	tq.tween_property(question, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	tq.parallel().tween_property(not_now, "modulate:a", 0.0, 0.3)
	tq.tween_callback(func() -> void:
		grid.visible = false
		not_now.visible = false
	)
	# The Light answers: soft colour shift, expression, gentle rise and one calm ring.
	var lt = main.light
	var v: Vector2 = main.vs()
	lt.go_to(Vector2(v.x * 0.5, v.y * 0.34))
	lt.wander_radius = 8.0
	lt.set_palette(main.theme_data()["core"], (main.theme_data()["aura"] as Color).lerp(col, 0.38))
	lt.set_base(str(HeartUI.EXPR[s]))
	lt.set_expr(str(HeartUI.EXPR[s]) if s != "Good" else "giggle", 2.4)
	lt.pulse(0.5)
	lt.burst(10, col)
	if s == "Hopeful" or s == "Good":
		lt.warmth = clampf(float(lt.warmth) + 0.25, 0.0, 1.0)
	main.ripple(lt.position, col, 230.0, 1.8, 2.0)
	main.audio.fx("coo", -7.0)
	if s == "Low" or s == "Heavy" or s == "Tired":
		main.haptic_named("heart")
	else:
		main.haptic_named("happy")
	get_tree().create_timer(0.9).timeout.connect(_show_reply)


func _show_reply() -> void:
	if not is_inside_tree() or main.page != self or _entering:
		return
	tagline.text = HeartUI.pick_tagline(main, chosen)
	var tw := create_tween()
	tw.tween_property(tagline, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(tap_label, "modulate:a", 0.75, 0.6).set_trans(Tween.TRANS_SINE)
	_reply_age = 0.0
	_enter_left = AUTO_ENTER


func _skip() -> void:
	if state != "ask":
		return
	main.set_meta("heart_asked_day", main.today())
	_enter()


func _enter() -> void:
	if _entering or main.page != self:
		return
	_entering = true
	_enter_left = -1.0
	main.audio.fx("drop", -14.0)
	main.go("home")


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open() or _entering:
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if not e.pressed:
			return
		if state == "reply" and _enter_left >= 0.0 and _reply_age > 0.35:
			_enter()
			get_viewport().set_input_as_handled()
		elif state == "ask" and e.position.distance_to(main.light.position) < main.light.hit_radius():
			main.light.set_expr("giggle", 0.9)
			main.light.pulse(0.4)
			main.audio.fx("giggle", -8.0)
			main.haptic_named("giggle")


func _process(delta: float) -> void:
	_t += delta
	if state == "reply" and _enter_left >= 0.0:
		_reply_age += delta
		_enter_left -= delta
		var g: float = 0.28 + 0.14 * sin(_t * 2.2)
		tagline.add_theme_color_override("font_shadow_color", Color(1.0, 0.85, 0.6, g))
		tap_label.modulate.a = 0.55 + 0.2 * sin(_t * 2.6)
		if _enter_left <= 0.0:
			_enter()


func on_back() -> bool:
	if state == "ask":
		main.set_meta("heart_asked_day", main.today())
	_enter()
	return true


func on_exit() -> void:
	_enter_left = -1.0
	main.sky_calm_target = 0.0


func autotest() -> void:
	await main.wait(1.2)
	_choose("Hopeful")
	await main.wait(1.4)
	if tagline.text == "" or tagline.modulate.a <= 0.0:
		push_error("AUTOTEST heart page: tagline missing")
	if not HeartUI.answered_today(main):
		push_error("AUTOTEST heart page: answer not saved")
	_enter_left = 99.0
TL_V23_EOF_03
cat > 'scripts/pages/HomePage.gd' <<'TL_V23_EOF_04'
extends Control
## Home (V2.3): the Light greets you by name and offers three calm paths.
## Small secondary controls sit together at the bottom: Sleep | Settings | Heart.
## Your Heart is NOT shown here any more - it is a dedicated page opened before Home on a new day.

const UI = preload("res://scripts/UI.gd")
const Words = preload("res://scripts/Words.gd")
const HeartUI = preload("res://scripts/HeartUI.gd")

var main
var ui_nodes: Array = []
var tagline: Label


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.19))
	main.light.size_mul = 1.0
	main.light.wander = true
	main.light.wander_radius = 22.0
	main.light.set_base("calm")
	main.light.set_expr("happy", 1.4)

	var hour: int = int(Time.get_datetime_dict_from_system().get("hour", 12))
	var greet: String = "Hello"
	if hour >= 5 and hour < 12:
		greet = "Good morning"
	elif hour >= 12 and hour < 17:
		greet = "Good afternoon"
	elif hour >= 17 and hour < 22:
		greet = "Good evening"
	else:
		greet = "A quiet night"
	var g: Label = UI.label("%s, %s" % [main.t(greet), main.player_name()], 34, UI.C_TEXT)
	add_child(g)
	UI.place(g, 0.0, 0.32, 1.0, 0.32, 40.0, -40.0, -40.0, 14.0)
	var line: String = main.line(Words.WELCOME_BACK) if int(main.profile.get("visits", 0)) > 1 else main.t("{fire} is here with you.")
	tagline = UI.label(line, 23, UI.C_MUTED)
	tagline.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	add_child(tagline)
	UI.place(tagline, 0.0, 0.32, 1.0, 0.32, 40.0, 16.0, -40.0, 86.0)

	var list := VBoxContainer.new()
	add_child(list)
	UI.place(list, 0.0, 0.43, 1.0, 1.0, 40.0, 0.0, -40.0, -156.0)
	list.add_theme_constant_override("separation", 16)
	var cards: Array = [
		["Keep It Alive", "Help {fire} grow from a spark to a sun.", "flame", Color(0.55, 0.82, 1.0), "keep"],
		["My Light", "Play  ·  Breathe  ·  Talk with {fire}", "touch", Color(0.55, 0.92, 0.88), "mylight"],
		["Quiet Together", "No goals. {fire} stays with you.", "star", Color(0.78, 0.72, 1.0), "quiet"],
	]
	var i: int = 0
	for cd in cards:
		var c: Control = UI.card(main.t(str(cd[0])), main.t(str(cd[1])), str(cd[2]), cd[3])
		list.add_child(c)
		ui_nodes.append(c)
		var target: String = cd[4]
		c.connect("pressed", func() -> void:
			main.tap_feedback()
			main.go(target)
		)
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.12 + 0.08 * float(i))
		tw.tween_property(c, "modulate:a", 1.0, 0.45)
		i += 1

	var bar := HBoxContainer.new()
	add_child(bar)
	UI.place(bar, 0.0, 1.0, 0.0, 1.0, 32.0, -124.0, 32.0 + 76.0 * 3.0 + 20.0 * 2.0, -48.0)
	bar.add_theme_constant_override("separation", 20)
	var sleep_b: Button = main.icon_button("moon", 76.0)
	bar.add_child(sleep_b)
	sleep_b.pressed.connect(func() -> void: main.go("sleep"))
	var gear: Button = main.icon_button("gear", 76.0)
	bar.add_child(gear)
	gear.pressed.connect(func() -> void: main.go("settings"))
	var heart: Button = UI.icon_button("heart", 76.0, Color(1.0, 0.70, 0.78))
	heart.pressed.connect(main.tap_feedback)
	bar.add_child(heart)
	heart.pressed.connect(func() -> void: HeartUI.show_history(main))
	ui_nodes.append(bar)

	var best: int = int(main.profile.get("best", 0))
	if best > 0:
		var bl: Label = UI.label("%s  %d" % [main.t("Best"), best], 22, UI.C_FAINT, HORIZONTAL_ALIGNMENT_RIGHT)
		add_child(bl)
		UI.place(bl, 0.55, 1.0, 1.0, 1.0, 0.0, -108.0, -40.0, -64.0)


## If the app stays open past midnight, the next return shows Your Heart first.
func on_app_resume() -> void:
	if is_inside_tree() and main.page == self and not main.dialog_open() and main.entry_page() == "heart":
		main.go("heart")


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed and not main.over_ui(e.position, ui_nodes):
			_poke(e.position)


func _poke(pos: Vector2) -> void:
	if pos.distance_to(main.light.position) < main.light.hit_radius():
		main.light.set_expr("giggle", 1.0)
		main.light.pulse(0.5)
		main.audio.fx("giggle", -6.0)
		main.haptic_named("giggle")


func on_back() -> bool:
	return false


func autotest() -> void:
	_poke(main.light.position)
	await main.wait(0.4)
	HeartUI.show_history(main)
	await main.wait(0.3)
	main.close_dialog()
TL_V23_EOF_04
cat > 'scripts/pages/MyLightPage.gd' <<'TL_V23_EOF_05'
extends Control
## My Light: Play, Breathe or Talk. Shake the phone for a steadying moment.
## V2.3: the shake response REUSES the existing instruction Label - same anchors, same offsets,
## no popup, no box. Instruction fades out -> bold glowing message ~3.5 s -> instruction returns.

const UI = preload("res://scripts/UI.gd")
const ShakeWords = preload("res://scripts/ShakeWords.gd")

const HOLD := 3.6

var main
var ui_nodes: Array = []
var hint: Label
var hint_text: String = ""
var _shake_busy: bool = false
var _showing_msg: bool = false
var _shake_tw: Tween = null
var _bold: FontVariation = null
var _t: float = 0.0


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.30))
	main.light.size_mul = 1.25
	main.light.wander = true
	main.light.wander_radius = 30.0
	ui_nodes.append(main.back_button(self))
	main.title_label(self, main.t("My Light"))
	var a: float = main.aff_norm()
	var mood: String = "{fire} is curious about you."
	main.light.set_base("curious")
	if a > 0.75:
		mood = "{fire} glows warmer when you are near."
		main.light.set_base("love")
	elif a > 0.4:
		mood = "{fire} knows you now."
		main.light.set_base("happy")
	elif a > 0.1:
		mood = "{fire} is getting to know you."
		main.light.set_base("calm")
	var ml: Label = UI.label(main.t(mood), 24, UI.C_MUTED)
	add_child(ml)
	UI.place(ml, 0.0, 0.5, 1.0, 0.5, 40.0, -36.0, -40.0, 30.0)
	var row := HBoxContainer.new()
	add_child(row)
	UI.place(row, 0.0, 0.58, 1.0, 0.58, 32.0, 0.0, -32.0, 260.0)
	row.add_theme_constant_override("separation", 16)
	var items: Array = [
		["Play", "touch", Color(0.55, 0.85, 1.0), "interact"],
		["Breathe", "breath", Color(0.62, 1.0, 0.88), "breathe"],
		["Talk", "chat", Color(1.0, 0.86, 0.62), "talk"],
	]
	var i: int = 0
	for it in items:
		var c: Control = UI.tile(main.t(str(it[0])), str(it[1]), it[2])
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(c)
		var target: String = it[3]
		c.connect("pressed", func() -> void:
			main.tap_feedback()
			main.go(target)
		)
		ui_nodes.append(c)
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.1 + 0.1 * float(i))
		tw.tween_property(c, "modulate:a", 1.0, 0.45)
		i += 1
	# The existing shake instruction line. Its rect never changes.
	hint_text = main.t("Feeling shaky? Shake your phone gently.")
	hint = UI.label(hint_text, 21, UI.C_FAINT)
	add_child(hint)
	UI.place(hint, 0.0, 1.0, 1.0, 1.0, 40.0, -130.0, -40.0, -60.0)
	hint.add_theme_constant_override("shadow_offset_x", 0)
	hint.add_theme_constant_override("shadow_offset_y", 0)
	_style_hint()


func _bold_font() -> FontVariation:
	if _bold == null:
		_bold = FontVariation.new()
		var base: Font = main.get_theme_default_font()
		if base == null:
			base = ThemeDB.fallback_font
		_bold.base_font = base
		_bold.variation_embolden = 0.75
		if base != null and not base.fallbacks.is_empty():
			_bold.fallbacks = base.fallbacks
	return _bold


func _style_hint() -> void:
	_showing_msg = false
	hint.text = hint_text
	hint.remove_theme_font_override("font")
	hint.add_theme_font_size_override("font_size", 21)
	hint.add_theme_color_override("font_color", UI.C_FAINT)
	hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	hint.add_theme_constant_override("shadow_outline_size", 0)


func _style_msg(text: String) -> void:
	_showing_msg = true
	hint.text = text
	hint.add_theme_font_override("font", _bold_font())
	hint.add_theme_font_size_override("font_size", 23)
	hint.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	hint.add_theme_color_override("font_shadow_color", Color(0.55, 0.80, 1.0, 0.45))
	hint.add_theme_constant_override("shadow_outline_size", 10)


func _pick_line() -> String:
	var arr: Array = ShakeWords.LINES.get(main.lang(), ShakeWords.LINES["en"])
	var last: int = int(main.get_meta("shake_last", -1))
	var idx: int = randi() % arr.size()
	if arr.size() > 1 and idx == last:
		idx = (idx + 1 + randi() % (arr.size() - 1)) % arr.size()
	main.set_meta("shake_last", idx)
	return str(arr[idx]).replace("{name}", main.player_name()).replace("{fire}", main.fire_name())


## Called by Main when a genuine shake is detected. Returns false while a message is still running.
func on_shake() -> bool:
	if _shake_busy or not is_inside_tree() or main.page != self:
		return false
	_shake_busy = true
	var text: String = _pick_line()
	_shake_tw = create_tween()
	_shake_tw.tween_property(hint, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_callback(func() -> void: _style_msg(text))
	_shake_tw.tween_property(hint, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_interval(HOLD)
	_shake_tw.tween_property(hint, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_callback(_style_hint)
	_shake_tw.tween_property(hint, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_shake_tw.tween_callback(func() -> void: _shake_busy = false)
	return true


func shake_busy() -> bool:
	return _shake_busy


func _process(delta: float) -> void:
	if _showing_msg:
		_t += delta
		hint.add_theme_color_override("font_shadow_color", Color(0.55, 0.80, 1.0, 0.34 + 0.14 * sin(_t * 2.4)))


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open():
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed and not main.over_ui(e.position, ui_nodes) and e.position.distance_to(main.light.position) < main.light.hit_radius():
			main.light.set_expr("giggle", 1.0)
			main.light.pulse(0.5)
			main.audio.fx("giggle", -6.0)
			main.haptic_named("giggle")


func on_back() -> bool:
	return false


func on_exit() -> void:
	if _shake_tw != null and _shake_tw.is_valid():
		_shake_tw.kill()
	_shake_busy = false


func autotest() -> void:
	var r0: Rect2 = hint.get_rect()
	if not on_shake():
		push_error("AUTOTEST shake: first shake refused")
	if on_shake():
		push_error("AUTOTEST shake: messages stacked")
	await main.wait(1.2)
	if hint.text == hint_text:
		push_error("AUTOTEST shake: message not shown")
	if hint.get_rect() != r0:
		push_error("AUTOTEST shake: instruction moved")
	await main.wait(5.0)
	if hint.text != hint_text:
		push_error("AUTOTEST shake: instruction not restored")
TL_V23_EOF_05
cat > 'scripts/pages/SettingsPage.gd' <<'TL_V23_EOF_06'
extends Control
## Settings: you, your Light (name + style), language, feel, colour, Light Journal, Reset Game and About.

const UI = preload("res://scripts/UI.gd")

var main
var name_edit: LineEdit
var age_edit: LineEdit
var fire_edit: LineEdit
var style_btns: Array = []
var theme_btns: Array = []


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, 86.0))
	main.light.size_mul = 0.32
	main.light.set_base("calm")
	main.back_button(self)
	var fb: Button = main.icon_button("chart", 84.0)
	add_child(fb)
	UI.place(fb, 1.0, 0.0, 1.0, 0.0, -112.0, 44.0, -28.0, 128.0)
	fb.pressed.connect(Callable(main, "open_feedback"))

	var scroll: ScrollContainer = UI.scroll_area()
	add_child(scroll)
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 34.0, 150.0, -34.0, -12.0)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 14)
	scroll.add_child(col)
	col.add_child(UI.label(main.t("Settings"), 34, UI.C_TEXT))

	_section(col, "You")
	name_edit = UI.line_edit(main.t("Your name"), 18)
	name_edit.text = str(main.profile.get("name", ""))
	col.add_child(name_edit)
	age_edit = UI.line_edit(main.t("Your age"), 3)
	age_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	var age: int = int(main.profile.get("age", 0))
	age_edit.text = str(age) if age > 0 else ""
	col.add_child(age_edit)
	var save_b: Button = main.pill(main.t("Save"), 26, true)
	col.add_child(save_b)
	save_b.pressed.connect(_save_profile)

	_section(col, "Your light's name")
	fire_edit = UI.line_edit("Light", 16)
	fire_edit.text = main.fire_name()
	col.add_child(fire_edit)
	col.add_child(UI.label(main.t("Leave it empty to keep the name Light."), 19, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	var fsave: Button = main.pill(main.t("Use this name"), 25, false)
	col.add_child(fsave)
	fsave.pressed.connect(_set_fire)

	_section(col, "Style")
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 10)
	col.add_child(srow)
	for i in range(3):
		var b: Button = main.pill(main.t(str(main.style_names()[i])), 21, i == main.style_index())
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 96)
		srow.add_child(b)
		style_btns.append(b)
		b.pressed.connect(_pick_style.bind(i))

	_section(col, "Language")
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 10)
	col.add_child(lrow)
	for ld in [["en", "English"], ["bn", "বাংলা"], ["bl", "Banglish"]]:
		var code: String = ld[0]
		var b2: Button = main.pill(str(ld[1]), 24, main.lang() == code)
		b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lrow.add_child(b2)
		b2.pressed.connect(func() -> void:
			main.profile["lang"] = code
			main.save_profile()
			main.go("settings")
		)

	_section(col, "Feel")
	_toggle(col, "sound", "Sound effects")
	_toggle(col, "music", "Calm music")
	_toggle(col, "haptics", "Vibration")
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	col.add_child(trow)
	var ts: Button = main.pill(main.t("Test sound"), 23, false)
	ts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(ts)
	ts.pressed.connect(func() -> void: main.audio.test())
	var tv: Button = main.pill(main.t("Test vibration"), 23, false)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(tv)
	tv.pressed.connect(func() -> void: main.haptic_named("grow"))

	_section(col, "Colour")
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	col.add_child(crow)
	var ths: Array = main.themes()
	for i in range(ths.size()):
		var td: Dictionary = ths[i]
		var b3: Button = main.pill(main.t(str(td["name"])), 23, int(main.profile.get("theme", 0)) == i)
		b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		crow.add_child(b3)
		theme_btns.append(b3)
		b3.pressed.connect(_pick_theme.bind(i))

	_section(col, "Light Journal")
	var stars: Array = main.profile.get("stars", [])
	col.add_child(UI.label("%s %d  ·  %s %d  ·  %s %d %s  ·  %s %d %s" % [
		main.t("Best"), int(main.profile.get("best", 0)),
		main.t("Stars"), stars.size(),
		main.t("Breathing"), int(round(float(main.profile.get("breath_min", 0.0)))), main.t("min"),
		main.t("Together"), int(round(float(main.profile.get("quiet_min", 0.0)))), main.t("min"),
	], 22, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var jd: Dictionary = main.profile.get("journal", {})
	if not jd.is_empty():
		var days: Array = jd.keys()
		days.sort()
		days.reverse()
		var shown: int = 0
		for day in days:
			var e = jd[day]
			if not (e is Dictionary):
				continue
			var ed: Dictionary = e
			var parts: Array = []
			if float(ed.get("b", 0.0)) > 0.0:
				parts.append("%s %d %s" % [main.t("Breathed"), maxi(1, int(round(float(ed["b"])))), main.t("min")])
			if float(ed.get("q", 0.0)) >= 0.5:
				parts.append("%s %d %s" % [main.t("Together"), int(round(float(ed["q"]))), main.t("min")])
			if float(ed.get("g", 0.0)) > 0.0:
				parts.append("%s %d" % [main.t("Played"), int(ed["g"])])
			if float(ed.get("lantern", 0.0)) > 0.0:
				parts.append("%s %d" % [main.t("Lanterns"), int(ed["lantern"])])
			if float(ed.get("heart", 0.0)) > 0.0:
				parts.append(main.t("Heart check-in"))
			if parts.is_empty():
				continue
			col.add_child(UI.label("%s   ·   %s" % [str(day), "  ·  ".join(PackedStringArray(parts))], 20, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
			shown += 1
			if shown >= 7:
				break
	else:
		col.add_child(UI.label(main.t("Your calm days will appear here."), 21, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))

	_section(col, "Reset Game")
	col.add_child(UI.label(main.t("Start again from the beginning. Your sounds, stories and Quran files stay."), 19, UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	var rb: Button = main.pill(main.t("Reset Game"), 25, false)
	var rose := Color(1.0, 0.72, 0.76)
	rb.add_theme_stylebox_override("normal", UI.box(Color(rose.r, rose.g, rose.b, 0.05), Color(rose.r, rose.g, rose.b, 0.35), 40, 1, 22, 16))
	rb.add_theme_stylebox_override("hover", UI.box(Color(rose.r, rose.g, rose.b, 0.09), Color(rose.r, rose.g, rose.b, 0.45), 40, 1, 22, 16))
	rb.add_theme_stylebox_override("pressed", UI.box(Color(rose.r, rose.g, rose.b, 0.16), Color(rose.r, rose.g, rose.b, 0.6), 40, 1, 22, 16))
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		rb.add_theme_color_override(cn, rose)
	col.add_child(rb)
	rb.pressed.connect(_ask_reset)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	col.add_child(gap)
	var about := PanelContainer.new()
	about.add_theme_stylebox_override("panel", UI.box(Color(1, 1, 1, 0.04), Color(0.55, 0.85, 1.0, 0.18), 32, 1, 30, 28))
	col.add_child(about)
	var ab := VBoxContainer.new()
	ab.add_theme_constant_override("separation", 16)
	about.add_child(ab)
	ab.add_child(UI.label("About The Light", 31, UI.C_TEXT))
	ab.add_child(UI.label("The Light is a game about hope, love, and finding your way through darkness.", 23, UI.C_MUTED))
	ab.add_child(UI.label("Made by Yeamin Kabir Rintu", 23, UI.C_TEXT))
	ab.add_child(UI.label("Dedicated to my lovely wife, Ashfia Khanam Joty - the light of my life", 23, UI.C_WARM))
	ab.add_child(UI.label("Version %s" % main.version(), 19, UI.C_FAINT))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 60)
	col.add_child(pad)


func _section(col: VBoxContainer, text: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	col.add_child(gap)
	col.add_child(UI.label(main.t(text).to_upper(), 20, UI.C_ACCENT, HORIZONTAL_ALIGNMENT_LEFT))


func _toggle(col: VBoxContainer, key: String, text: String) -> void:
	var b := CheckButton.new()
	b.text = main.t(text)
	b.focus_mode = Control.FOCUS_NONE
	b.button_pressed = bool(main.profile.get(key, true))
	b.add_theme_font_size_override("font_size", 25)
	for cn in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(cn, UI.C_TEXT)
	for sn in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(sn, UI.box(Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.09), 26, 1, 24, 16))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(0, 78)
	col.add_child(b)
	b.toggled.connect(func(on: bool) -> void:
		main.profile[key] = on
		main.apply_settings()
		main.save_profile()
		if on:
			main.tap_feedback()
	)


func _ask_reset() -> void:
	main.confirm(main.t("Reset The Light?"), main.t("This will remove your saved progress and preferences and return The Light to its initial state."), main.t("Reset Game"), main.t("Cancel"), Callable(main, "reset_game"))


func _save_profile() -> void:
	var n: String = name_edit.text.strip_edges()
	var age: int = age_edit.text.strip_edges().to_int()
	if n == "":
		main.toast_msg(main.t("Please tell me your name."))
		return
	if age < 3 or age > 120:
		main.toast_msg(main.t("Please enter your age (3 to 120)."))
		return
	main.profile["name"] = n
	main.profile["age"] = age
	main.save_profile()
	name_edit.release_focus()
	age_edit.release_focus()
	main.toast_msg(main.t("Saved"))
	main.light.set_expr("happy", 1.2)


func _set_fire() -> void:
	var n: String = fire_edit.text.strip_edges()
	if n == "":
		n = "Light"
	fire_edit.text = n
	main.profile["fire"] = n
	main.save_profile()
	fire_edit.release_focus()
	main.light.set_expr("love", 2.0)
	main.light.burst(14)
	main.audio.fx("coo", -6.0)
	main.haptic_named("happy")
	main.toast_msg(main.t("Thank you for my name, {name}."))


func _pick_style(i: int) -> void:
	main.profile["style"] = i
	main.apply_settings()
	main.save_profile()
	main.light.set_expr("playful", 1.4)
	main.light.pulse(0.5)
	main.audio.fx("sparkle", -8.0)
	for k in range(style_btns.size()):
		UI.style_pill(style_btns[k], k == i)


func _pick_theme(i: int) -> void:
	main.profile["theme"] = i
	main.apply_settings()
	main.save_profile()
	main.light.set_expr("happy", 1.0)
	for k in range(theme_btns.size()):
		UI.style_pill(theme_btns[k], k == i)


func on_back() -> bool:
	return false


func autotest() -> void:
	_pick_theme(1)
	_pick_theme(0)
	_pick_style(2)
	_pick_style(0)
	fire_edit.text = ""
	_set_fire()
	await main.wait(0.2)
	_ask_reset()
	await main.wait(0.2)
	if not main.dialog_open():
		push_error("AUTOTEST reset: confirmation missing")
	main.close_dialog()
	if str(main.profile.get("name", "")) == "":
		push_error("AUTOTEST reset: cancel changed data")
	main.reset_game()
	if str(main.profile.get("name", "x")) != "" or main.page_name != "setup":
		push_error("AUTOTEST reset: data not cleared")
TL_V23_EOF_06
ok "7 files written: Your Heart page, Home, My Light shake, Settings reset, translations"

say "4. Patching Main.gd (Heart routing, shake, reset, version)"
python3 tools/patch_main_v23.py apply | sed 's/^/  /'
sed -i -E 's/^config\/version="[^"]*"/config\/version="2.3.0"/' project.godot
sed -i -E "s/^version\/code=[0-9]+/version\/code=$APK_CODE/; s/^version\/name=\"[^\"]*\"/version\/name=\"$APP_VERSION\"/" export_presets.cfg
ok "Version $APP_VERSION (Android build code $APK_CODE). V2.2 size settings untouched."

# ============================ 5. GODOT CHECKS ============================
get_godot() {
  GD_BIN="${TL_GODOT_BIN:-}"
  if [ -z "$GD_BIN" ]; then
    GD_DIR="$HOME/.cache/the-light/godot-$GODOT_VERSION"
    GD_BIN="$GD_DIR/godot"
    if [ ! -x "$GD_BIN" ]; then
      mkdir -p "$GD_DIR"
      echo "  downloading Godot $GODOT_VERSION (first time only)..."
      curl -fL --retry 3 -o "$GD_DIR/godot.zip" "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_linux.x86_64.zip"
      unzip -q -o "$GD_DIR/godot.zip" -d "$GD_DIR"
      mv "$GD_DIR/Godot_v${GODOT_VERSION}-stable_linux.x86_64" "$GD_BIN"
      chmod +x "$GD_BIN"
      rm -f "$GD_DIR/godot.zip"
    fi
  fi
}
get_godot
say "5. Checking with Godot $GODOT_VERSION"
timeout 600 "$GD_BIN" --headless --path . --import > .tl_logs/v2_3_import.log 2>&1 || true
if grep -qE "SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource" .tl_logs/v2_3_import.log; then
  trap - ERR
  grep -nE "SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load|Failed loading|at: " .tl_logs/v2_3_import.log | head -30 || true
  restore_files
  die "Godot found a problem, so V2.2 was restored. Please send me a screenshot of the lines above."
fi
ok "All scripts compile"
timeout 90 "$GD_BIN" --headless --path . --quit-after 300 > .tl_logs/v2_3_boot.log 2>&1 || true
if grep -qE "SCRIPT ERROR|SHADER ERROR|Invalid call|Invalid access|Invalid assignment" .tl_logs/v2_3_boot.log; then
  trap - ERR
  grep -nE "SCRIPT ERROR|SHADER ERROR|Invalid|at: " .tl_logs/v2_3_boot.log | head -30 || true
  restore_files
  die "The game hit an error while starting, so V2.2 was restored. Please send me a screenshot of the lines above."
fi
ok "Game starts without errors"
if [ "$RUN_TEST" -eq 1 ]; then
  say "Full autotest (Your Heart, shake reuse, reset, all pages)"
  SAVE="$HOME/.local/share/godot/app_userdata/The Light/the_light_save.json"
  [ -f "$SAVE" ] && cp "$SAVE" .tl_logs/codespace_save_before_test.json || true
  timeout 420 "$GD_BIN" --headless --path . -- --autotest > .tl_logs/v2_3_autotest.log 2>&1 || true
  [ -f .tl_logs/codespace_save_before_test.json ] && cp .tl_logs/codespace_save_before_test.json "$SAVE" || true
  if ! grep -q "AUTOTEST PASS" .tl_logs/v2_3_autotest.log || grep -qE "SCRIPT ERROR|AUTOTEST STUCK|ERROR: AUTOTEST" .tl_logs/v2_3_autotest.log; then
    trap - ERR
    grep -nE "SCRIPT ERROR|Invalid|ERROR|at: " .tl_logs/v2_3_autotest.log | head -30 || true
    tail -10 .tl_logs/v2_3_autotest.log || true
    restore_files
    die "Autotest failed, so V2.2 was restored."
  fi
  ok "Autotest passed"
fi
trap - ERR

# ============================ 6. OPTIONAL WEB ============================
WEB_URL=""
WEB_SIZE=""
if [ "$DO_WEB" -eq 1 ]; then
  say "6. Web export (local)"
  TPL="$HOME/.local/share/godot/export_templates/${GODOT_VERSION}.stable"
  WEB_OK=1
  if [ ! -f "$TPL/web_nothreads_release.zip" ]; then
    echo "  downloading Godot export templates (first time only)..."
    TPZ="$HOME/.cache/the-light/templates.tpz"
    if curl -fL --retry 3 -o "$TPZ" "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/Godot_v${GODOT_VERSION}-stable_export_templates.tpz"; then
      mkdir -p "$TPL" "$HOME/.cache/the-light/tpl"
      unzip -q -o "$TPZ" 'templates/version.txt' 'templates/web_nothreads_*' -d "$HOME/.cache/the-light/tpl" && cp "$HOME/.cache/the-light/tpl/templates/"* "$TPL/" || WEB_OK=0
      rm -rf "$TPZ" "$HOME/.cache/the-light/tpl"
    else
      WEB_OK=0
    fi
  fi
  if [ "$WEB_OK" -eq 1 ]; then
    rm -rf build/web && mkdir -p build/web
    "$GD_BIN" --headless --path . --export-release "Web" build/web/index.html > .tl_logs/v2_3_web_export.log 2>&1 || true
    if [ -s build/web/index.html ] && ls build/web/*.wasm >/dev/null 2>&1; then
      WEB_SIZE="$(hsize "$(dsize build/web)")"
      ok "Web export built: $WEB_SIZE (build/web)"
    else
      tail -15 .tl_logs/v2_3_web_export.log || true
      warn "Web export did not finish - the V2.3 game files are fine."
      WEB_OK=0
    fi
  fi
  if [ "$WEB_OK" -eq 1 ] && [ "$DO_DEPLOY" -eq 1 ]; then
    FB="npx -y firebase-tools@latest"
    if [ -f firebase.json ] && [ -f .firebaserc ]; then
      if ! $FB projects:list >/dev/null 2>&1; then
        echo "  Firebase sign-in: open the link, sign in (same Google account), paste the code here."
        $FB login --no-localhost || true
      fi
      HPROJ="$(python3 -c "import json;print(json.load(open('.firebaserc'))['projects']['default'])" 2>/dev/null || true)"
      SITE="$(python3 -c "import json;print(json.load(open('firebase.json'))['hosting'].get('site',''))" 2>/dev/null || true)"
      if [ -n "$HPROJ" ] && [ -n "$SITE" ] && $FB deploy --only hosting --project "$HPROJ" --non-interactive; then
        WEB_URL="https://$SITE.web.app"; ok "Web is live: $WEB_URL"
      else
        warn "Firebase deploy failed - send me a screenshot of the lines above."
      fi
    else
      warn "firebase.json not found - deploy skipped (local build is in build/web)."
    fi
  fi
fi

printf '\n\033[1;32m=====================================================\033[0m\n'
printf '\033[1;32m  THE LIGHT V2.3 - patch complete (nothing pushed)\033[0m\n'
printf '\033[1;32m=====================================================\033[0m\n'
echo "  Backup:   $BACKUP"
echo "  Version:  $APP_VERSION (Android build code $APK_CODE)"
echo "  New:      Your Heart daily page  ·  My Light shake line  ·  Settings > Reset Game"
if [ -n "$WEB_SIZE" ]; then echo "  Web size: $WEB_SIZE (measured)"; fi
[ -n "$WEB_URL" ] && echo "  Web:      $WEB_URL"
echo "  Logs:     .tl_logs/v2_3_*.log"
echo
if [ "$DO_DEPLOY" -eq 0 ]; then
  echo "  Update the web:   ./The_Light_V2_3.sh --web --deploy"
fi
echo "  Build the APK (one GitHub Actions run, when you are happy):"
echo "     git add -A && git commit -m \"The Light v$APP_VERSION\" && git push"
