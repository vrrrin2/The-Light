#!/usr/bin/env bash
# =====================================================================
#  THE LIGHT  -  V2.2  -  GitHub Codespaces upgrade script
#  Godot 4.7.2 | Portrait | Android APK + Web
#  Upgrades the working V2.0 project in place. Never pushes. Never triggers GitHub Actions.
#
#  chmod +x The_Light_V2_2.sh && ./The_Light_V2_2.sh
#
#  Options:
#    --test        also run the full headless autotest (Home/Heart/Sleep/all pages)
#    --web         also export the Web build locally and print its REAL measured size
#    --deploy      with --web: also deploy that Web build to your existing Firebase site
#    --keep-32bit  keep the 32-bit Android library (bigger APK, supports very old phones)
# =====================================================================
set -Eeuo pipefail

APP_VERSION="2.2.0"
APK_CODE="11"
GODOT_VERSION="4.7.2"
RUN_TEST=0
DO_WEB=0
DO_DEPLOY=0
KEEP32=0
for a in "$@"; do
  case "$a" in
    --test) RUN_TEST=1 ;;
    --web) DO_WEB=1 ;;
    --deploy) DO_DEPLOY=1 ;;
    --keep-32bit) KEEP32=1 ;;
  esac
done

say()  { printf '\n\033[1;36m> %s\033[0m\n' "$*"; }
ok()   { printf '\033[1;32m  [ok] %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m  [!] %s\033[0m\n' "$*"; }
die()  { printf '\n\033[1;31m[X] %s\033[0m\n' "$*"; exit 1; }
hsize() { python3 -c "import sys;n=float(sys.argv[1]);u=['B','KB','MB','GB'];i=0
while n>=1024 and i<3: n/=1024;i+=1
print(('%.1f %s'%(n,u[i])) if i else '%d B'%n)" "$1"; }
dsize() { if [ -e "$1" ]; then du -sb "$1" 2>/dev/null | cut -f1; else echo 0; fi; }

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
[ -n "$ROOT" ] || die "Please run this inside your The-Light repository folder in Codespaces."
cd "$ROOT"
for t in python3 curl unzip git tar du; do command -v "$t" >/dev/null 2>&1 || die "Missing tool: $t"; done
REMOTE="$(git remote get-url origin 2>/dev/null || true)"
case "$REMOTE" in
  *The-Light*|*the-light*) ok "Repository: $REMOTE" ;;
  *) warn "Remote is '$REMOTE' (expected vrrrin2/The-Light). Continuing because the project files will be checked next." ;;
esac

# ============================ 1. PRE-FLIGHT ============================
say "1. Checking that the V2.0 project is present"
need() { [ -f "$1" ] && grep -q -- "$2" "$1"; }
MISSING=""
need project.godot "run/main_scene" || MISSING="$MISSING project.godot"
need export_presets.cfg 'name="Android"' || MISSING="$MISSING export_presets.cfg(Android)"
need export_presets.cfg 'name="Web"' || MISSING="$MISSING export_presets.cfg(Web)"
need scripts/Main.gd "Lang2" || MISSING="$MISSING Main.gd(V2.0)"
need scripts/Main.gd "func _dialog_shell" || MISSING="$MISSING Main.gd(_dialog_shell)"
need scripts/Main.gd "func _outer" || MISSING="$MISSING Main.gd(_outer)"
need scripts/Main.gd "func journal_add" || MISSING="$MISSING Main.gd(journal_add)"
need scripts/Main.gd "var page" || MISSING="$MISSING Main.gd(page)"
need scripts/Main.gd '"sleep": preload' || MISSING="$MISSING Main.gd(sleep)"
need scripts/Main.gd "func open_heart" || MISSING="$MISSING Main.gd(open_heart)"
need scripts/UI.gd "func scroll_area" || MISSING="$MISSING UI.gd(scroll_area)"
need scripts/UI.gd "func slider" || MISSING="$MISSING UI.gd(slider)"
need scripts/TouchScroll.gd "last_scroll_ms" || MISSING="$MISSING TouchScroll.gd"
need scripts/Audio.gd "func sleep_play" || MISSING="$MISSING Audio.gd(sleep_play)"
need scripts/Audio.gd "func sleep_is_playing" || MISSING="$MISSING Audio.gd(sleep_is_playing)"
need scripts/Light.gd "asleep_amt" || MISSING="$MISSING Light.gd(asleep_amt)"
need scripts/Icon.gd '"heart"' || MISSING="$MISSING Icon.gd(heart)"
need scripts/Words.gd "WELCOME_BACK" || MISSING="$MISSING Words.gd"
[ -f scripts/HeartUI.gd ] || MISSING="$MISSING HeartUI.gd"
[ -f scripts/pages/SleepPage.gd ] || MISSING="$MISSING SleepPage.gd"
[ -f scripts/pages/HomePage.gd ] || MISSING="$MISSING HomePage.gd"
for f in soft_rain_thunder meditation ocean rainforest distant_thunder night_crickets; do
  [ -f "audio/sleep/$f.wav" ] || MISSING="$MISSING audio/sleep/$f.wav"
done
if [ -n "$MISSING" ]; then
  die "V2.2 upgrades the working V2.0 project. Missing:$MISSING. Run TheLight_V2_0.sh first. Nothing was changed."
fi
ok "V2.0 project found"

# ============================ 2. BACKUP ============================
say "2. Backing up everything this script can change"
TS="$(date +%Y%m%d_%H%M%S)"
mkdir -p .tl_backup .tl_logs
touch .tl_backup/.gdignore .tl_logs/.gdignore
BACKUP=".tl_backup/before_v2_2_$TS.tgz"
MOVED=".tl_backup/v2_2_moved_$TS"
BK=(scripts tools project.godot export_presets.cfg)
[ -f .gitignore ] && BK+=(.gitignore)
while IFS= read -r f; do BK+=("$f"); done < <(find audio assets -name '*.import' 2>/dev/null | sort)
tar -czf "$BACKUP" "${BK[@]}"
ok "Backup: $BACKUP"
NEW_FILES=(scripts/Lang2.gd scripts/HeartUI.gd scripts/SleepCard.gd scripts/pages/SleepPage.gd scripts/pages/HomePage.gd tools/size_audit_v22.py)
restore_files() {
  warn "Restoring your previous files..."
  rm -rf scripts
  rm -f tools/size_audit_v22.py
  tar -xzf "$BACKUP"
  tar -tzf "$BACKUP" > .tl_logs/v2_2_backup_list.txt 2>/dev/null || true
  for f in "${NEW_FILES[@]}"; do if ! grep -qx "$f" .tl_logs/v2_2_backup_list.txt; then rm -f "$f"; fi; done
  if [ -d "$MOVED" ]; then
    (cd "$MOVED" && find . -type f) | while IFS= read -r f; do
      mkdir -p "$(dirname "${f#./}")"; mv "$MOVED/${f#./}" "${f#./}"
    done
    rm -rf "$MOVED"
  fi
  ok "Previous files restored."
}
on_err() {
  local code=$?
  trap - ERR
  restore_files
  die "Stopped at line $1 (exit $code). Your project was restored. Nothing was pushed."
}
trap 'on_err $LINENO' ERR
fail() { trap - ERR; restore_files; die "$1 Your project was restored."; }

say "Writing V2.2 files"
mkdir -p scripts/pages tools
cat > 'scripts/Lang2.gd' <<'TL_V22_EOF_00'
extends RefCounted
## V2.x UI text in Bangla and Banglish. Checked before Lang.gd. Key = English. Value = [Bangla, Banglish].

const S := {
	"Al-Mulk": ["সূরা আল-মুলক", "Surah Al-Mulk"],
	"Apr": ["এপ্রিল", "Apr"],
	"Aug": ["আগস্ট", "Aug"],
	"Ayatul Kursi": ["আয়াতুল কুরসি", "Ayatul Kursi"],
	"Bed Time Bangla Story": ["ঘুমের বাংলা গল্প", "Ghumer Bangla golpo"],
	"Bed Time Islamic Story": ["ঘুমের ইসলামিক গল্প", "Ghumer Islamic golpo"],
	"Bed Time Story": ["ঘুমের গল্প", "Ghumer golpo"],
	"Dec": ["ডিসে", "Dec"],
	"Distant Thunder": ["দূরের বজ্রধ্বনি", "Durer bojrodhoni"],
	"Feb": ["ফেব্রু", "Feb"],
	"Good": ["ভালো", "Bhalo"],
	"Heavy": ["ভারী", "Bhari"],
	"Hopeful": ["আশাবাদী", "Ashabadi"],
	"How are you feeling today, {name}?": ["আজ কেমন লাগছে, {name}?", "Aj kemon lagche, {name}?"],
	"How are you today?": ["আজ কেমন আছ?", "Aj kemon acho?"],
	"Jan": ["জানু", "Jan"],
	"Jul": ["জুলাই", "Jul"],
	"Jun": ["জুন", "Jun"],
	"Law of Success": ["ল অব সাকসেস", "Law of Success"],
	"Low": ["মন খারাপ", "Mon kharap"],
	"Mar": ["মার্চ", "Mar"],
	"May": ["মে", "May"],
	"Meditation": ["ধ্যান", "Dhyan"],
	"Natural Sound": ["প্রকৃতির শব্দ", "Prokritir shobdo"],
	"Night Crickets": ["রাতের ঝিঁঝিঁ", "Raater jhijhi"],
	"No entries yet. Your daily heart notes will appear here.": ["এখনো কিছু নেই। তোমার প্রতিদিনের মনের নোট এখানে থাকবে।", "Ekhono kichu nei. Tomar protidiner moner note ekhane thakbe."],
	"Not installed yet": ["এখনো যোগ করা হয়নি", "Ekhono jog kora hoyni"],
	"Not now": ["এখন না", "Ekhon na"],
	"Nov": ["নভে", "Nov"],
	"Ocean Waves": ["সমুদ্রের ঢেউ", "Shomudrer dheu"],
	"Oct": ["অক্টো", "Oct"],
	"Peaceful": ["শান্তিময়", "Shantimoy"],
	"Podcast": ["পডকাস্ট", "Podcast"],
	"Quran": ["কুরআন", "Quran"],
	"Rager Oshudh": ["রাগের ওষুধ", "Rager Oshudh"],
	"Rainforest Ambience": ["বৃষ্টিবনের আবহ", "Brishtiboner aboho"],
	"Rizik": ["রিজিক", "Rizik"],
	"Seamless loop": ["একটানা বাজবে", "Ektana bajbe"],
	"Sep": ["সেপ্টে", "Sep"],
	"Soft Rain with Thunder": ["মৃদু বৃষ্টি ও বজ্র", "Mridu brishti o bojro"],
	"Start Sleep": ["ঘুম শুরু", "Ghum shuru"],
	"Sukumar Ray": ["সুকুমার রায়", "Sukumar Ray"],
	"Surah Ar-Rahman": ["সূরা আর-রহমান", "Surah Ar-Rahman"],
	"Tap a sound to listen.": ["শুনতে একটা শব্দ ছুঁয়ে দাও।", "Shunte ekta shobdo chuye dao."],
	"The Ant and the Grasshopper": ["পিঁপড়া আর ফড়িং", "Pipra ar Phoring"],
	"The Three Quls": ["তিন কুল", "Tin Qul"],
	"This track is not installed yet.": ["এই অডিওটা এখনো যোগ করা হয়নি।", "Ei audio ta ekhono jog kora hoyni."],
	"Timer": ["টাইমার", "Timer"],
	"Tired": ["ক্লান্ত", "Klanto"],
	"Today": ["আজ", "Aj"],
	"Volume": ["শব্দ", "Volume"],
	"Wake": ["জেগে ওঠো", "Jege utho"],
	"Your Heart": ["তোমার মন", "Tomar mon"],
}
TL_V22_EOF_00
cat > 'scripts/HeartUI.gd' <<'TL_V22_EOF_01'
extends RefCounted
## Your Heart (V2.2): one centred popup on the first opening of each local day, and a simple diary.
## The popup lives on the overlay layer, so the Home page underneath never moves or resizes.
## After an answer, the supportive line is shown in the EXISTING Home tagline (see HomePage.show_heart_line).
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
const REPLY := {
	"Peaceful": {"en": "Keep this calm close today.", "bn": "আজ এই শান্তিটা কাছে রেখো।", "bl": "Aj ei shanti ta kache rekho."},
	"Good": {"en": "That makes your Light glow brighter.", "bn": "এতে তোমার আলো আরও উজ্জ্বল হলো।", "bl": "Ete tomar alo aro ujjol holo."},
	"Hopeful": {"en": "Hold on to that hope. It is light.", "bn": "আশাটা ধরে রাখো। ওটাই আলো।", "bl": "Asha ta dhore rakho. Otai alo."},
	"Tired": {"en": "Rest is allowed. Go gently today.", "bn": "বিশ্রাম নেওয়া যায়। আজ ধীরে চলো।", "bl": "Bishram neowa jay. Aj dhire cholo."},
	"Low": {"en": "Take today gently. Your Light is with you.", "bn": "আজ নিজের সাথে কোমল থেকো। তোমার আলো পাশে আছে।", "bl": "Aj nijer shathe komol theko. Tomar alo pashe ache."},
	"Heavy": {"en": "You don't carry it alone. Your Light is here.", "bn": "একা বইতে হবে না। তোমার আলো পাশে আছে।", "bl": "Eka boite hobe na. Tomar alo pashe ache."},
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


## Shows the daily question at most once per app session per day, and never after it was answered.
static func maybe_ask(m) -> void:
	migrate(m)
	if answered_today(m) or m.dialog_open():
		return
	if str(m.get_meta("heart_asked_day", "")) == m.today():
		return
	m.set_meta("heart_asked_day", m.today())
	ask(m)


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


static func reply_for(m, state: String) -> String:
	var r: Dictionary = REPLY.get(state, REPLY["Low"])
	return str(r.get(m.lang(), r["en"])).replace("{name}", m.player_name())


static func _answer_box(col: Color, alpha: float) -> StyleBoxFlat:
	return UI.box(Color(col.r, col.g, col.b, alpha), Color(col.r, col.g, col.b, 0.36), 34, 1, 16, 14)


## The daily question: one compact, centred, rounded popup above the unchanged Home page.
static func ask(m) -> void:
	m.close_dialog()
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	m.overlay.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.03, 0.45)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	var w: float = minf(620.0, m.vs().x - 64.0)
	card.custom_minimum_size = Vector2(w, 0)
	var sb: StyleBoxFlat = UI.box(Color(0.07, 0.11, 0.21, 0.96), Color(0.55, 0.85, 1.0, 0.24), 40, 1, 32, 30)
	sb.shadow_color = Color(0.35, 0.62, 1.0, 0.18)
	sb.shadow_size = 24
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	card.add_child(box)
	var ic: Control = UI.icon("heart", 54, Color(1.0, 0.70, 0.78))
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ic)
	box.add_child(UI.label(m.t("How are you feeling today, {name}?"), 29, UI.C_TEXT))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	box.add_child(grid)
	for st in STATES:
		var state: String = st
		var col: Color = COLORS[state]
		var b := Button.new()
		b.text = m.t(state)
		b.focus_mode = Control.FOCUS_NONE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 74)
		b.add_theme_font_size_override("font_size", 25)
		b.add_theme_stylebox_override("normal", _answer_box(col, 0.07))
		b.add_theme_stylebox_override("hover", _answer_box(col, 0.11))
		b.add_theme_stylebox_override("pressed", _answer_box(col, 0.22))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(cn, col.lerp(Color(1, 1, 1), 0.55))
		grid.add_child(b)
		b.pressed.connect(func() -> void: _answer(m, root, card, state))
	var later := Button.new()
	later.text = m.t("Not now")
	later.flat = true
	later.focus_mode = Control.FOCUS_NONE
	later.add_theme_font_size_override("font_size", 21)
	for cn2 in ["font_color", "font_hover_color", "font_pressed_color"]:
		later.add_theme_color_override(cn2, UI.C_FAINT)
	box.add_child(later)
	later.pressed.connect(func() -> void: _close(m, root, card))
	m.dialog = root
	root.modulate.a = 0.0
	card.pivot_offset = Vector2(w * 0.5, 260.0)
	card.scale = Vector2(0.96, 0.96)
	var tw: Tween = m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(card, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	m.light.set_expr("curious", 2.0)


static func _close(m, root: Control, card: Control) -> void:
	if m.dialog == root:
		m.dialog = null
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in root.get_children():
		if c is Control:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw: Tween = m.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(card, "scale", Vector2(0.97, 0.97), 0.35)
	tw.chain().tween_callback(root.queue_free)


static func _answer(m, root: Control, card: Control, state: String) -> void:
	if root.has_meta("done"):
		return
	root.set_meta("done", true)
	record(m, state)
	m.light.set_expr(str(EXPR[state]), 2.6)
	m.light.pulse(0.4)
	m.audio.fx("coo", -8.0)
	m.haptic_named("happy")
	_close(m, root, card)
	var line: String = reply_for(m, state)
	var pg = m.page
	if pg != null and is_instance_valid(pg) and pg.has_method("show_heart_line"):
		pg.call("show_heart_line", line)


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
TL_V22_EOF_01
cat > 'scripts/SleepCard.gd' <<'TL_V22_EOF_02'
extends PanelContainer
## A Sleep track card. Grows with its text (titles wrap cleanly), shows a soft selected glow,
## and only fires on a real tap - never after a scrolling drag.

signal pressed

const UI = preload("res://scripts/UI.gd")
const TouchScroll = preload("res://scripts/TouchScroll.gd")

var accent: Color = Color(0.55, 0.85, 1.0)
var selected: bool = false
var available: bool = true
var _pressing: bool = false
var _down_global: Vector2 = Vector2.ZERO
var _down_ms: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func build(title: String, sub: String, icon_name: String, acc: Color, avail: bool) -> void:
	accent = acc
	available = avail
	custom_minimum_size = Vector2(0, 104)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	var ic: Control = UI.icon(icon_name, 50, Color(acc, 1.0 if avail else 0.4))
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	row.add_child(col)
	col.add_child(UI.label(title, 26, UI.C_TEXT if avail else UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	if sub != "":
		col.add_child(UI.label(sub, 19, UI.C_MUTED if avail else UI.C_FAINT, HORIZONTAL_ALIGNMENT_LEFT))
	_restyle()


func set_selected(on: bool) -> void:
	selected = on
	_restyle()


func _restyle() -> void:
	var bg: Color = Color(1, 1, 1, 0.045)
	var bd: Color = Color(1, 1, 1, 0.09)
	if selected:
		bg = Color(accent.r, accent.g, accent.b, 0.12)
		bd = Color(accent.r, accent.g, accent.b, 0.42)
	if _pressing:
		bg.a += 0.06
	var sb: StyleBoxFlat = UI.box(bg, bd, 30, 1, 24, 18)
	if selected:
		sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.16)
		sb.shadow_size = 12
	add_theme_stylebox_override("panel", sb)
	modulate.a = 1.0 if available else 0.62


func cancel_press() -> void:
	if _pressing:
		_pressing = false
		_restyle()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_pressing = true
			_down_global = mb.global_position
			_down_ms = Time.get_ticks_msec()
			_restyle()
		else:
			var was: bool = _pressing
			_pressing = false
			_restyle()
			var scrolled: bool = TouchScroll.last_scroll_ms > _down_ms
			if was and not scrolled and Rect2(Vector2.ZERO, size).has_point(mb.position) and mb.global_position.distance_to(_down_global) < 30.0:
				pressed.emit()
	elif event is InputEventMouseMotion and _pressing:
		var mm: InputEventMouseMotion = event
		if mm.global_position.distance_to(_down_global) > 30.0:
			cancel_press()
TL_V22_EOF_02
cat > 'scripts/pages/SleepPage.gd' <<'TL_V22_EOF_03'
extends Control
## Sleep (V2.2): Natural Sound -> Bed Time Story -> Quran.
## Tap a card to listen. "Start Sleep" hides every menu so only the Light remains, softly dimmed,
## while the chosen audio continues. Timer: default 10 min, 2-20 min; at the end the audio fades
## and the Light settles to sleep. Story/Quran MP3s are supplied by the player (see the script summary).
## The page ends with the control panel - there is no extra label or invisible node below it.

const UI = preload("res://scripts/UI.gd")
const SleepCard = preload("res://scripts/SleepCard.gd")

const CATS := ["Natural Sound", "Bed Time Story", "Quran"]
const NATURE_DIR := "res://assets/audio/sleep/nature/"
const STORY_DIR := "res://assets/audio/sleep/stories/"
const QURAN_DIR := "res://assets/audio/sleep/quran/"
const EXTS := ["mp3", "ogg", "wav"]
const ACCENTS := [Color(0.55, 0.85, 1.0), Color(1.0, 0.86, 0.62), Color(0.62, 1.0, 0.88)]

const NATURAL := [
	{"id": "soft_rain_thunder", "title": "Soft Rain with Thunder", "icon": "wave", "gen": "res://audio/sleep/soft_rain_thunder.wav"},
	{"id": "meditation", "title": "Meditation", "icon": "breath", "gen": "res://audio/sleep/meditation.wav"},
	{"id": "ocean_waves", "title": "Ocean Waves", "icon": "wave", "gen": "res://audio/sleep/ocean.wav"},
	{"id": "rainforest", "title": "Rainforest Ambience", "icon": "bird", "gen": "res://audio/sleep/rainforest.wav"},
	{"id": "distant_thunder", "title": "Distant Thunder", "icon": "wave", "gen": "res://audio/sleep/distant_thunder.wav"},
	{"id": "night_crickets", "title": "Night Crickets", "icon": "moon", "gen": "res://audio/sleep/night_crickets.wav"},
]
const STORIES := [
	{"id": "story_ant_and_grasshopper", "title": "The Ant and the Grasshopper", "sub": "Bed Time Bangla Story", "by": ""},
	{"id": "story_rager_oshudh", "title": "Rager Oshudh", "sub": "Bed Time Bangla Story", "by": "Sukumar Ray"},
	{"id": "story_rizik", "title": "Rizik", "sub": "Bed Time Islamic Story", "by": ""},
	{"id": "podcast_law_of_success", "title": "Law of Success", "sub": "Podcast", "by": ""},
]
const QURAN := [
	{"id": "quran_al_mulk", "title": "Al-Mulk", "sub": "Surah 67", "legacy": "al_mulk"},
	{"id": "quran_three_quls", "title": "The Three Quls", "sub": "Al-Ikhlas · Al-Falaq · An-Nas", "legacy": "three_quls"},
	{"id": "quran_ayatul_kursi", "title": "Ayatul Kursi", "sub": "Al-Baqarah 2:255", "legacy": "ayatul_kursi"},
	{"id": "quran_ar_rahman", "title": "Surah Ar-Rahman", "sub": "Surah 55", "legacy": "ar_rahman"},
]

var main
var mode: String = "setup"
var cat: int = 0
var setup_root: Control
var dim: ColorRect
var tab_btns: Array = []
var scroll: ScrollContainer
var list: VBoxContainer
var cards: Dictionary = {}
var now_label: Label
var play_btn: Button
var play_icon: Control
var vol_slider: HSlider
var timer_label: Label
var timer_slider: HSlider
var start_btn: Button
var wake_btn: Button
var cur_id: String = ""
var cur_title: String = ""
var cur_stream: AudioStream = null
var cur_loop: bool = true
var left_s: float = 0.0
var total_s: float = 600.0
var was_playing: bool = false
var _switch_token: int = 0
var _wake_t: float = 0.0
var _rest_pos: Vector2 = Vector2.ZERO


func setup(m) -> void:
	main = m
	var v: Vector2 = main.vs()
	dim = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.0)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_root = Control.new()
	setup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(setup_root)
	setup_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_rest_pos = Vector2(v.x * 0.5, 214.0)
	main.light.go_to(_rest_pos)
	main.light.size_mul = 0.55
	main.light.wander = true
	main.light.wander_radius = 12.0
	main.light.wander_speed = 0.5
	main.light.breathe_speed = 0.7
	main.light.set_base("calm")
	main.audio.pad_db = -60.0
	main.sky_calm_target = 1.0

	main.back_button(setup_root)
	main.title_label(setup_root, main.t("Sleep"))

	var tabs := HBoxContainer.new()
	setup_root.add_child(tabs)
	UI.place(tabs, 0.0, 0.0, 1.0, 0.0, 22.0, 300.0, -22.0, 376.0)
	tabs.add_theme_constant_override("separation", 10)
	for i in range(CATS.size()):
		var b: Button = main.pill(main.t(str(CATS[i])), 21, false)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 76)
		tabs.add_child(b)
		tab_btns.append(b)
		b.pressed.connect(_show_cat.bind(i))

	scroll = UI.scroll_area()
	setup_root.add_child(scroll)
	UI.place(scroll, 0.0, 0.0, 1.0, 1.0, 26.0, 392.0, -26.0, -392.0)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)

	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.09, 0.17, 0.86), Color(1, 1, 1, 0.08), 32, 1, 24, 18))
	setup_root.add_child(pc)
	UI.place(pc, 0.0, 1.0, 1.0, 1.0, 22.0, -378.0, -22.0, -22.0)
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 12)
	pc.add_child(panel)

	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 16)
	panel.add_child(r1)
	play_btn = main.icon_button("play", 72.0)
	r1.add_child(play_btn)
	play_icon = play_btn.get_child(0)
	play_btn.pressed.connect(_toggle_play)
	now_label = UI.label(main.t("Tap a sound to listen."), 22, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	now_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(now_label)

	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 14)
	panel.add_child(r2)
	var vl: Label = UI.label(main.t("Volume"), 21, UI.C_MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	vl.custom_minimum_size = Vector2(170, 0)
	r2.add_child(vl)
	vol_slider = UI.slider(0.0, 1.0, 0.05, clampf(float(main.profile.get("sleep_vol", 0.8)), 0.0, 1.0))
	vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r2.add_child(vol_slider)
	vol_slider.value_changed.connect(_on_volume)

	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 14)
	panel.add_child(r3)
	timer_label = UI.label("", 21, UI.C_TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	timer_label.custom_minimum_size = Vector2(170, 0)
	r3.add_child(timer_label)
	timer_slider = UI.slider(2.0, 20.0, 1.0, float(clampi(int(main.profile.get("sleep_min", 10)), 2, 20)))
	timer_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r3.add_child(timer_slider)
	timer_slider.value_changed.connect(_on_timer_value)

	start_btn = main.pill(main.t("Start Sleep"), 27, true)
	start_btn.custom_minimum_size = Vector2(0, 80)
	panel.add_child(start_btn)
	start_btn.pressed.connect(_start_sleep)

	# Active sleep: only a small Wake button, created hidden and shown after a tap.
	wake_btn = main.pill(main.t("Wake"), 24, false)
	add_child(wake_btn)
	UI.place(wake_btn, 0.5, 1.0, 0.5, 1.0, -110.0, -130.0, 110.0, -56.0)
	wake_btn.visible = false
	wake_btn.pressed.connect(_wake)

	_on_timer_value(timer_slider.value)
	_update_controls()
	_show_cat(clampi(int(main.profile.get("sleep_cat", 0)), 0, 2))


# ------------------------------------------------------------------ audio files
func _find(base: String) -> AudioStream:
	for e in EXTS:
		var p: String = "%s.%s" % [base, e]
		if ResourceLoader.exists(p):
			var st = load(p)
			if st is AudioStream:
				return st
	return null


func _has(base: String) -> bool:
	for e in EXTS:
		if ResourceLoader.exists("%s.%s" % [base, e]):
			return true
	return false


func _available(c: int, d: Dictionary) -> bool:
	var id: String = str(d["id"])
	match c:
		0:
			return _has(NATURE_DIR + id) or ResourceLoader.exists(str(d["gen"]))
		1:
			return _has(STORY_DIR + id)
		_:
			return _has(QURAN_DIR + id) or _has("res://audio/quran/" + str(d["legacy"]))


func _stream(c: int, d: Dictionary) -> AudioStream:
	var id: String = str(d["id"])
	match c:
		0:
			var st: AudioStream = _find(NATURE_DIR + id)
			if st == null and ResourceLoader.exists(str(d["gen"])):
				var g = load(str(d["gen"]))
				if g is AudioStream:
					st = g
			return st
		1:
			return _find(STORY_DIR + id)
		_:
			var q: AudioStream = _find(QURAN_DIR + id)
			if q == null:
				q = _find("res://audio/quran/" + str(d["legacy"]))
			return q


func _items(c: int) -> Array:
	return [NATURAL, STORIES, QURAN][clampi(c, 0, 2)]


func _sub(c: int, d: Dictionary, avail: bool) -> String:
	if not avail:
		return main.t("Not installed yet")
	match c:
		0:
			return main.t("Seamless loop")
		1:
			var s: String = main.t(str(d["sub"]))
			if str(d["by"]) != "":
				s += "  ·  " + main.t(str(d["by"]))
			return s
		_:
			return str(d["sub"])


# ------------------------------------------------------------------ list
func _show_cat(i: int) -> void:
	cat = clampi(i, 0, CATS.size() - 1)
	main.profile["sleep_cat"] = cat
	main.save_profile()
	for k in range(tab_btns.size()):
		UI.style_pill(tab_btns[k], k == cat)
	for c in list.get_children():
		c.queue_free()
	cards.clear()
	scroll.scroll_vertical = 0
	var acc: Color = ACCENTS[cat]
	var icons: Array = ["wave", "book", "star"]
	for it in _items(cat):
		var d: Dictionary = it
		var avail: bool = _available(cat, d)
		var card: PanelContainer = SleepCard.new()
		card.call("build", main.t(str(d["title"])), _sub(cat, d, avail), str(d.get("icon", icons[cat])), acc, avail)
		card.call("set_selected", str(d["id"]) == cur_id)
		list.add_child(card)
		cards[str(d["id"])] = card
		var ci: int = cat
		card.connect("pressed", func() -> void: _select(ci, d))


func _restyle_cards() -> void:
	for k in cards.keys():
		var c = cards[k]
		if is_instance_valid(c):
			c.call("set_selected", str(k) == cur_id)


# ------------------------------------------------------------------ playback
func _select(c: int, d: Dictionary) -> void:
	if mode != "setup":
		return
	var id: String = str(d["id"])
	main.tap_feedback()
	if id == cur_id and cur_stream != null:
		_toggle_play()
		return
	if not _available(c, d):
		main.toast_msg(main.t("This track is not installed yet."), 2.6)
		main.haptic_named("wrong")
		return
	var st: AudioStream = _stream(c, d)
	if st == null:
		main.toast_msg(main.t("This track is not installed yet."), 2.6)
		return
	cur_id = id
	cur_title = main.t(str(d["title"]))
	cur_stream = st
	cur_loop = c == 0
	main.profile["sleep_track"] = id
	main.save_profile()
	now_label.text = cur_title
	now_label.add_theme_color_override("font_color", UI.C_TEXT)
	_restyle_cards()
	main.light.set_expr("love", 1.2)
	if not bool(main.profile.get("sound", true)):
		main.toast_msg(main.t("Sound is off. Turn it on in Settings."))
	_play_current()


func _play_current() -> void:
	if cur_stream == null:
		return
	_switch_token += 1
	var tok: int = _switch_token
	if main.audio.sleep.playing:
		main.audio.sleep_stop(0.35)
		await main.wait(0.4)
		if tok != _switch_token or not is_inside_tree():
			return
	main.audio.sleep_play([cur_stream], cur_loop, _vol_db())
	_update_controls()


func _toggle_play() -> void:
	if cur_stream == null:
		main.toast_msg(main.t("Tap a sound to listen."))
		return
	if main.audio.sleep.stream_paused:
		main.audio.sleep_pause(false)
	elif main.audio.sleep.playing:
		main.audio.sleep_pause(true)
	else:
		_play_current()
	_update_controls()


func _update_controls() -> void:
	var playing: bool = cur_stream != null and main.audio.sleep_is_playing()
	play_icon.set("icon", "pause" if playing else "play")


func _vol_db() -> float:
	return linear_to_db(maxf(0.001, float(vol_slider.value))) - 4.0


func _on_volume(v: float) -> void:
	main.profile["sleep_vol"] = v
	main.audio.sleep_set_volume(_vol_db())
	main.save_profile()


func _on_timer_value(v: float) -> void:
	var mins: int = clampi(int(round(v)), 2, 20)
	main.profile["sleep_min"] = mins
	main.save_profile()
	timer_label.text = "%s  %d %s" % [main.t("Timer"), mins, main.t("min")]


# ------------------------------------------------------------------ active sleep
func _start_sleep() -> void:
	if mode != "setup":
		return
	if cur_stream == null:
		_select(0, NATURAL[0])
		if cur_stream == null:
			return
	elif main.audio.sleep.stream_paused:
		main.audio.sleep_pause(false)
	elif not main.audio.sleep.playing:
		_play_current()
	mode = "sleeping"
	start_btn.disabled = true
	total_s = float(clampi(int(round(timer_slider.value)), 2, 20)) * 60.0
	left_s = total_s
	var tw := create_tween()
	tw.tween_property(setup_root, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		if mode != "setup":
			setup_root.visible = false
	)
	var v: Vector2 = main.vs()
	main.light.go_to(Vector2(v.x * 0.5, v.y * 0.46))
	main.light.stiffness = 2.5
	main.light.damping = 2.6
	main.light.size_mul = 1.15
	main.light.wander = true
	main.light.wander_center = Vector2(v.x * 0.5, v.y * 0.46)
	main.light.wander_radius = 10.0
	main.light.wander_speed = 0.3
	main.light.breathe_speed = 0.45
	main.light.asleep_amt = 0.85
	main.light.target_brightness = 0.9
	main.light.set_base("love")
	main.sky_intensity = 0.7
	main.haptic(40, 0.4)


func _settle() -> void:
	mode = "settled"
	main.audio.sleep_stop(10.0)
	main.light.set_base("sleepy")
	main.light.set_expr("sleepy", 0.1)
	main.light.target_brightness = 0.3
	main.light.breathe_speed = 0.3


func _wake() -> void:
	if mode == "setup":
		return
	var settled: bool = mode == "settled"
	mode = "setup"
	_switch_token += 1
	wake_btn.visible = false
	start_btn.disabled = false
	setup_root.visible = true
	create_tween().tween_property(setup_root, "modulate:a", 1.0, 0.8)
	main.light.go_to(_rest_pos)
	main.light.stiffness = 16.0
	main.light.damping = 5.5
	main.light.size_mul = 0.55
	main.light.wander_radius = 12.0
	main.light.wander_speed = 0.5
	main.light.breathe_speed = 0.7
	main.light.asleep_amt = 0.0
	main.light.target_brightness = 1.0
	main.light.set_base("calm")
	main.light.set_expr("encouraged", 2.0)
	main.sky_intensity = 1.0
	main.audio.fx("wake", -10.0)
	main.haptic_named("happy")
	if settled:
		cur_stream = null
		cur_id = ""
		now_label.text = main.t("Tap a sound to listen.")
		now_label.add_theme_color_override("font_color", UI.C_MUTED)
		_restyle_cards()
	_update_controls()


func _input(event: InputEvent) -> void:
	if not is_processing_input() or main.dialog_open() or mode == "setup":
		return
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if not e.pressed:
			return
		if wake_btn.visible and wake_btn.get_global_rect().has_point(e.position):
			return
		_wake_t = 4.0
		if not wake_btn.visible:
			wake_btn.visible = true
			wake_btn.modulate.a = 0.0
			create_tween().tween_property(wake_btn, "modulate:a", 0.85, 0.5)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var target_dim: float = 0.0
	if mode == "sleeping":
		left_s = maxf(0.0, left_s - delta)
		var f: float = clampf(1.0 - left_s / maxf(1.0, total_s), 0.0, 1.0)
		target_dim = 0.45 + 0.25 * f
		main.light.target_brightness = lerpf(0.9, 0.5, f)
		if left_s <= 0.0:
			_settle()
	elif mode == "settled":
		target_dim = 0.8
	dim.color.a = move_toward(dim.color.a, target_dim, delta * 0.12)
	if _wake_t > 0.0:
		_wake_t -= delta
		if _wake_t <= 0.0 and wake_btn.visible:
			var tw := create_tween()
			tw.tween_property(wake_btn, "modulate:a", 0.0, 0.6)
			tw.tween_callback(func() -> void: wake_btn.visible = false)
	if mode == "setup" and cur_stream != null:
		var want: String = "pause" if main.audio.sleep_is_playing() else "play"
		if str(play_icon.get("icon")) != want:
			_update_controls()


func on_app_pause() -> void:
	was_playing = main.audio.sleep_is_playing()
	if was_playing:
		main.audio.sleep_pause(true)


func on_app_resume() -> void:
	if was_playing and mode != "settled":
		main.audio.sleep_pause(false)
	was_playing = false


func on_back() -> bool:
	if mode != "setup":
		_wake()
		return true
	return false


func on_exit() -> void:
	_switch_token += 1
	main.audio.sleep_stop(1.2)
	main.light.asleep_amt = 0.0
	main.light.target_brightness = 1.0
	main.sky_intensity = 1.0
	main.sky_calm_target = 0.0
	main.save_profile()


func autotest() -> void:
	_show_cat(0)
	_select(0, NATURAL[1])
	await main.wait(0.6)
	_select(0, NATURAL[3])
	await main.wait(0.6)
	_toggle_play()
	_toggle_play()
	_show_cat(1)
	_select(1, STORIES[0])
	_show_cat(2)
	_select(2, QURAN[0])
	_show_cat(0)
	_select(0, NATURAL[0])
	await main.wait(0.6)
	timer_slider.value = 2.0
	_start_sleep()
	await main.wait(1.5)
	if setup_root.visible:
		push_error("AUTOTEST sleep: menus still visible")
	left_s = 0.05
	await main.wait(0.3)
	if mode != "settled":
		push_error("AUTOTEST sleep: timer did not settle")
	_wake()
	await main.wait(0.3)
TL_V22_EOF_03
cat > 'scripts/pages/HomePage.gd' <<'TL_V22_EOF_04'
extends Control
## Home (V2.2): the Light greets you by name and offers three calm paths.
## Small secondary controls sit together at the bottom: Sleep | Settings | Heart.
## Your Heart never changes this layout: the daily question is a popup on the overlay layer,
## and its reply temporarily reuses the EXISTING tagline Label below the greeting.

const UI = preload("res://scripts/UI.gd")
const Words = preload("res://scripts/Words.gd")
const HeartUI = preload("res://scripts/HeartUI.gd")

var main
var ui_nodes: Array = []
var tagline: Label
var normal_tagline: String = ""
var _tag_tween: Tween = null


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
	normal_tagline = main.line(Words.WELCOME_BACK) if int(main.profile.get("visits", 0)) > 1 else main.t("{fire} is here with you.")
	tagline = UI.label(normal_tagline, 23, UI.C_MUTED)
	tagline.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	tagline.clip_text = true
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

	HeartUI.migrate(main)
	if not HeartUI.answered_today(main):
		get_tree().create_timer(1.3).timeout.connect(_ask_heart)


func _ask_heart() -> void:
	if is_inside_tree() and main.page == self and not main.dialog_open():
		HeartUI.maybe_ask(main)


## Shows a supportive line in the EXISTING tagline position for ~3.5 s, then restores the normal tagline.
## Only text and opacity change - the Label keeps its anchors, offsets and size, so nothing moves.
func show_heart_line(text: String) -> void:
	if tagline == null or not is_instance_valid(tagline):
		return
	if _tag_tween != null and _tag_tween.is_valid():
		_tag_tween.kill()
	var heart_col: Color = Color(1.0, 0.86, 0.72)
	_tag_tween = create_tween()
	_tag_tween.tween_property(tagline, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_tag_tween.tween_callback(func() -> void:
		tagline.text = text
		tagline.add_theme_color_override("font_color", heart_col)
	)
	_tag_tween.tween_property(tagline, "modulate:a", 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	_tag_tween.tween_interval(3.5)
	_tag_tween.tween_property(tagline, "modulate:a", 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	_tag_tween.tween_callback(func() -> void:
		tagline.text = normal_tagline
		tagline.add_theme_color_override("font_color", UI.C_MUTED)
	)
	_tag_tween.tween_property(tagline, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)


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
	await main.wait(1.6)
	main.close_dialog()
	var r0: Rect2 = tagline.get_rect()
	HeartUI.record(main, "Hopeful")
	if not HeartUI.answered_today(main):
		push_error("AUTOTEST heart: answer not saved")
	show_heart_line(HeartUI.reply_for(main, "Hopeful"))
	await main.wait(1.2)
	if tagline.get_rect() != r0:
		push_error("AUTOTEST heart: tagline moved")
	if tagline.text == normal_tagline:
		push_error("AUTOTEST heart: tagline not replaced")
	await main.wait(4.8)
	if tagline.text != normal_tagline:
		push_error("AUTOTEST heart: tagline not restored")
	HeartUI.show_history(main)
	await main.wait(0.3)
	main.close_dialog()
TL_V22_EOF_04
cat > 'tools/size_audit_v22.py' <<'TL_V22_EOF_05'
#!/usr/bin/env python3
"""The Light V2.2 - project size audit and safe optimizer.

  python3 tools/size_audit_v22.py audit  <report.txt>      measure only (no changes)
  python3 tools/size_audit_v22.py optimize <moved_dir>      apply SAFE changes, print what changed

Safe changes only:
  * WAV import settings -> Godot QOA compression (compress/mode=2). Source files are untouched;
    only the imported/exported copy gets smaller. Quality: QOA is near-transparent for ambience.
  * Long MP3/OGG (Story/Quran/podcast): loop off (already streamed by Godot - no recompression).
  * Exact-duplicate audio (same bytes) in OLD legacy folders (audio/quran, audio/stories) that also
    exist in assets/audio/sleep/ is MOVED (not deleted) into <moved_dir> outside the export.
  * Old generated loops that no script references any more are MOVED (not deleted) into <moved_dir>.
Nothing referenced by any .gd/.tscn/.tres/.cfg/.godot file is ever moved.
"""
import hashlib, os, re, shutil, sys

SKIP_DIRS = {".git", ".godot", "build", ".tl_backup", ".tl_logs", "node_modules", ".firebase"}
AUDIO = {".mp3", ".ogg", ".wav"}
IMAGE = {".png", ".jpg", ".jpeg", ".webp", ".svg"}
FONT = {".ttf", ".otf", ".woff", ".woff2"}
TEXT_REF = {".gd", ".tscn", ".tres", ".cfg", ".godot", ".gdshader"}


def human(n):
    for u in ("B", "KB", "MB", "GB"):
        if n < 1024 or u == "GB":
            return ("%.1f %s" % (n, u)) if u != "B" else ("%d B" % n)
        n /= 1024.0


def walk(root="."):
    for dp, dns, fns in os.walk(root):
        rel = os.path.relpath(dp, root)
        parts = [] if rel == "." else rel.split(os.sep)
        if parts and parts[0] in SKIP_DIRS:
            dns[:] = []
            continue
        if os.path.exists(os.path.join(dp, ".gdignore")) and rel != ".":
            dns[:] = []
            continue
        dns[:] = [d for d in dns if d not in SKIP_DIRS]
        for f in fns:
            p = os.path.join(dp, f)
            if os.path.isfile(p):
                yield os.path.normpath(p)


def md5(p):
    h = hashlib.md5()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def dir_size(p):
    t = 0
    for dp, _d, fns in os.walk(p):
        for f in fns:
            fp = os.path.join(dp, f)
            if os.path.isfile(fp):
                t += os.path.getsize(fp)
    return t


def refs_text():
    buf = []
    for p in walk("."):
        if os.path.splitext(p)[1] in TEXT_REF and not p.endswith(".import"):
            try:
                buf.append(open(p, encoding="utf-8", errors="ignore").read())
            except OSError:
                pass
    return "\n".join(buf)


def audit(out_path):
    files = [p for p in walk(".") if not p.endswith(".import")]
    sizes = {p: os.path.getsize(p) for p in files}
    total = sum(sizes.values())
    cat = {"audio": 0, "image": 0, "font": 0, "script": 0, "other": 0}
    for p, s in sizes.items():
        e = os.path.splitext(p)[1].lower()
        if e in AUDIO:
            cat["audio"] += s
        elif e in IMAGE:
            cat["image"] += s
        elif e in FONT:
            cat["font"] += s
        elif e in (".gd", ".tscn", ".tres", ".gdshader", ".cfg", ".godot"):
            cat["script"] += s
        else:
            cat["other"] += s
    folders = {}
    for p, s in sizes.items():
        d = os.path.dirname(p)
        parts = d.split(os.sep) if d else ["(root)"]
        sub = os.sep.join(parts[:3])
        folders[sub] = folders.get(sub, 0) + s
    imported = dir_size(".godot/imported") if os.path.isdir(".godot/imported") else 0
    by_hash = {}
    for p in files:
        if os.path.splitext(p)[1].lower() in AUDIO | IMAGE | FONT and sizes[p] > 0:
            by_hash.setdefault(md5(p), []).append(p)
    dups = [v for v in by_hash.values() if len(v) > 1]
    stems = {}
    for p in files:
        b, e = os.path.splitext(p)
        if e.lower() in AUDIO:
            stems.setdefault(b, []).append(e.lower())
    multi_fmt = {b: e for b, e in stems.items() if len(e) > 1}
    wav_long = [p for p in files if p.lower().endswith(".wav") and sizes[p] > 600 * 1024]
    hidden = []
    if os.path.isdir("assets"):
        for dp, dns, fns in os.walk("assets"):
            if os.path.exists(os.path.join(dp, ".gdignore")):
                hidden.append((dp, dir_size(dp)))
                dns[:] = []
    L = []
    L.append("Project content (excluding .git, .godot cache, build, backups, Godot-ignored folders): %s" % human(total))
    L.append("  Audio  %s | Images %s | Fonts %s | Scripts/scenes %s | Other %s" % (human(cat["audio"]), human(cat["image"]), human(cat["font"]), human(cat["script"]), human(cat["other"])))
    L.append("Godot imported cache (what gets packed into APK/Web): %s" % (human(imported) if imported else "not imported yet"))
    L.append("Largest files:")
    for p, s in sorted(sizes.items(), key=lambda x: -x[1])[:12]:
        L.append("  %9s  %s" % (human(s), p))
    L.append("Largest folders:")
    for p, s in sorted(folders.items(), key=lambda x: -x[1])[:8]:
        L.append("  %9s  %s" % (human(s), p))
    L.append("Exact duplicate media (same bytes): %d group(s)" % len(dups))
    for g in dups[:10]:
        L.append("  %s" % "  ==  ".join(g))
    L.append("Same audio in several formats: %d" % len(multi_fmt))
    for b, e in list(multi_fmt.items())[:10]:
        L.append("  %s  %s" % (b, ",".join(e)))
    L.append("Large uncompressed WAV files: %d" % len(wav_long))
    for p in wav_long[:12]:
        L.append("  %9s  %s" % (human(sizes[p]), p))
    if hidden:
        L.append("Already hidden from Godot (NOT exported) inside assets/:")
        for dp, s in hidden:
            L.append("  %9s  %s" % (human(s), dp))
    text = "\n".join(L)
    open(out_path, "w").write(text + "\n")
    print(text)
    print("TOTAL_BYTES=%d IMPORTED_BYTES=%d" % (total, imported))


def set_import_param(path, key, value):
    s = open(path, encoding="utf-8").read()
    pat = re.compile(r"^%s=.*$" % re.escape(key), re.M)
    if pat.search(s):
        new = pat.sub("%s=%s" % (key, value), s, count=1)
    elif "[params]" in s:
        new = s.replace("[params]\n", "[params]\n\n%s=%s\n" % (key, value), 1)
    else:
        return False
    if new != s:
        open(path, "w", encoding="utf-8").write(new)
        return True
    return False


def optimize(moved_dir):
    changes = []
    refs = refs_text()
    # 1. WAV -> QOA compressed import (sources untouched)
    n_qoa = 0
    for p in walk("."):
        if p.lower().endswith(".wav.import"):
            if set_import_param(p, "compress/mode", "2"):
                n_qoa += 1
    if n_qoa:
        changes.append("WAV import compression set to QOA for %d file(s) (source WAVs unchanged)" % n_qoa)
    # 2. Long MP3/OGG: never loop stories/Quran (they are streamed, not recompressed)
    n_mp3 = 0
    for p in walk("."):
        low = p.lower()
        if (low.endswith(".mp3.import") or low.endswith(".ogg.import")) and ("stories" in low or "quran" in low):
            if set_import_param(p, "loop", "false"):
                n_mp3 += 1
    if n_mp3:
        changes.append("Story/Quran import loop turned off for %d file(s)" % n_mp3)
    # 3. Duplicate legacy audio -> moved out of the project
    new_dir = os.path.join("assets", "audio", "sleep")
    new_hashes = {}
    if os.path.isdir(new_dir):
        for p in walk(new_dir):
            if os.path.splitext(p)[1].lower() in AUDIO:
                new_hashes[md5(p)] = p
    for legacy in (os.path.join("audio", "quran"), os.path.join("audio", "stories")):
        if not os.path.isdir(legacy):
            continue
        for p in list(walk(legacy)):
            if os.path.splitext(p)[1].lower() not in AUDIO:
                continue
            h = md5(p)
            if h in new_hashes and ("res://" + p.replace(os.sep, "/")) not in refs:
                _move(p, moved_dir)
                changes.append("Moved duplicate %s (same as %s)" % (p, new_hashes[h]))
    # 4. Old generated loops no longer referenced anywhere
    for old in ("audio/sleep/rain.wav", "audio/sleep/storm.wav"):
        if os.path.isfile(old) and ("res://" + old) not in refs:
            _move(old, moved_dir)
            changes.append("Moved unused old loop %s" % old)
    if not changes:
        changes.append("No safe size changes were needed")
    for c in changes:
        print("CHANGE: " + c)


def _move(p, moved_dir):
    dst = os.path.join(moved_dir, p)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.move(p, dst)
    if os.path.isfile(p + ".import"):
        shutil.move(p + ".import", dst + ".import")


if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in ("audit", "optimize"):
        print(__doc__)
        sys.exit(2)
    if sys.argv[1] == "audit":
        audit(sys.argv[2])
    else:
        optimize(sys.argv[2])
TL_V22_EOF_05
ok "6 files written (Heart popup, Home tagline, Sleep page, translations, size tool)"

# ============================ 3. SIZE AUDIT (BEFORE) ============================
say "3. Size audit BEFORE optimization (measured, nothing changed yet)"
IMPORTED_BEFORE=$(dsize .godot/imported)
python3 tools/size_audit_v22.py audit .tl_logs/v2_2_size_before.txt | sed 's/^/  /'
BEFORE_TOTAL=$(grep -o 'TOTAL_BYTES=[0-9]*' .tl_logs/v2_2_size_before.txt 2>/dev/null | cut -d= -f2 || true)
[ -n "$BEFORE_TOTAL" ] || BEFORE_TOTAL=$(python3 tools/size_audit_v22.py audit /dev/null | grep -o 'TOTAL_BYTES=[0-9]*' | cut -d= -f2)

# ============================ 4. USER AUDIO PATHS ============================
say "4. Story / Quran folders (your own MP3 files)"
mkdir -p assets/audio/sleep/nature assets/audio/sleep/stories assets/audio/sleep/quran
rm -f assets/audio/sleep/.gdignore assets/audio/.gdignore
[ -d assets ] && rm -f assets/.gdignore
cat > assets/audio/sleep/stories/ADD_FILES_HERE.txt <<'TXT'
Bed Time Story MP3 files - EXACT names:
  story_ant_and_grasshopper.mp3   The Ant and the Grasshopper (Bed Time Bangla Story)
  story_rager_oshudh.mp3          Rager Oshudh by Sukumar Ray (Bed Time Bangla Story)
  story_rizik.mp3                 Rizik (Bed Time Islamic Story)
  podcast_law_of_success.mp3      Law of Success (Podcast)
Replace a file any time with the same name, then run ./The_Light_V2_2.sh again.
TXT
cat > assets/audio/sleep/quran/ADD_FILES_HERE.txt <<'TXT'
Quran MP3 files - EXACT names:
  quran_al_mulk.mp3        Al-Mulk
  quran_three_quls.mp3     The Three Quls (Al-Ikhlas, Al-Falaq, An-Nas in one file)
  quran_ayatul_kursi.mp3   Ayatul Kursi
  quran_ar_rahman.mp3      Surah Ar-Rahman
Replace a file any time with the same name, then run ./The_Light_V2_2.sh again.
TXT
count_audio() { ls "$1" 2>/dev/null | grep -Ei '\.(mp3|ogg|wav)$' | wc -l || true; }
ok "Found: Stories $(count_audio assets/audio/sleep/stories)/4, Quran $(count_audio assets/audio/sleep/quran)/4"

# ============================ 5. MAIN.GD / VERSION ============================
say "5. Version $APP_VERSION and About"
python3 - <<'PYEOF'
import re, sys
p = "scripts/Main.gd"
s = open(p, encoding="utf-8").read()
s2, n = re.subn(r'const VERSION := "[^"]*"', 'const VERSION := "2.2.0"', s, count=1)
if n != 1:
    print("PATCH FAILED: VERSION"); sys.exit(3)
if '"heart_today_date"' not in s2 and '"heart_log": [],' in s2:
    s2 = s2.replace('"heart_log": [],', '"heart_log": [], "heart_today_date": "", "heart_today_state": "",', 1)
open(p, "w", encoding="utf-8").write(s2)
print("  Main.gd: VERSION 2.2.0 (About shows it automatically)")
PYEOF
sed -i -E 's/^config\/version="[^"]*"/config\/version="2.2.0"/' project.godot
sed -i -E "s/^version\/code=[0-9]+/version\/code=$APK_CODE/; s/^version\/name=\"[^\"]*\"/version\/name=\"$APP_VERSION\"/" export_presets.cfg
ok "Version $APP_VERSION (Android build code $APK_CODE)"

# ============================ 6. SAFE SIZE OPTIMIZATION ============================
say "6. Safe size optimization"
python3 tools/size_audit_v22.py optimize "$MOVED" | sed 's/^CHANGE: /  [change] /'
python3 - "$KEEP32" <<'PYEOF'
import re, sys
keep32 = sys.argv[1] == "1"
p = "export_presets.cfg"
s = open(p, encoding="utf-8").read()
ex = "build/*, keys/*, tools/*, .tl_backup/*, .tl_logs/*, assets/_old_files/*, *.md, *.txt, *.sh, *.zip, *.psd, *.xcf, *.blend, *.kra"
s = re.sub(r'^exclude_filter="[^"]*"', 'exclude_filter="%s"' % ex, s, flags=re.M)
s = re.sub(r'^include_filter="[^"]*"', 'include_filter=""', s, flags=re.M)
if not keep32:
    s = re.sub(r'^architectures/armeabi-v7a=true', 'architectures/armeabi-v7a=false', s, flags=re.M)
s = re.sub(r'^architectures/arm64-v8a=false', 'architectures/arm64-v8a=true', s, flags=re.M)
open(p, "w", encoding="utf-8").write(s)
print("  [change] Export filters: backups, logs, tools, notes and source archives are never packed")
print("  [change] Android: %s" % ("32-bit + 64-bit kept (--keep-32bit)" if keep32 else "64-bit (arm64-v8a) only - removes the second copy of the Godot engine; every phone from about 2017 on is 64-bit"))
PYEOF
ok "Optimization applied (sources kept; moved files are in $MOVED)"

# ============================ 7. GODOT CHECKS ============================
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
say "7. Checking with Godot $GODOT_VERSION (re-import with new settings, scripts, resources)"
rm -rf .godot/imported
timeout 600 "$GD_BIN" --headless --path . --import > .tl_logs/v2_2_import.log 2>&1 || true
if grep -qE "SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource" .tl_logs/v2_2_import.log; then
  trap - ERR
  grep -nE "SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error|Failed to load|Failed loading|at: " .tl_logs/v2_2_import.log | head -30 || true
  restore_files
  die "Godot found a problem, so your project was restored. Please send me a screenshot of the lines above."
fi
ok "All scripts compile and all resources import"
timeout 90 "$GD_BIN" --headless --path . --quit-after 300 > .tl_logs/v2_2_boot.log 2>&1 || true
if grep -qE "SCRIPT ERROR|SHADER ERROR|Invalid call|Invalid access|Invalid assignment" .tl_logs/v2_2_boot.log; then
  trap - ERR
  grep -nE "SCRIPT ERROR|SHADER ERROR|Invalid|at: " .tl_logs/v2_2_boot.log | head -30 || true
  restore_files
  die "The game hit an error while starting, so your project was restored. Please send me a screenshot of the lines above."
fi
ok "Game starts without errors"
if [ "$RUN_TEST" -eq 1 ]; then
  say "Full autotest (all pages, Heart popup + tagline, Sleep timer)"
  timeout 360 "$GD_BIN" --headless --path . -- --autotest > .tl_logs/v2_2_autotest.log 2>&1 || true
  if ! grep -q "AUTOTEST PASS" .tl_logs/v2_2_autotest.log || grep -qE "SCRIPT ERROR|AUTOTEST STUCK|ERROR: AUTOTEST" .tl_logs/v2_2_autotest.log; then
    trap - ERR
    grep -nE "SCRIPT ERROR|Invalid|ERROR|at: " .tl_logs/v2_2_autotest.log | head -30 || true
    tail -10 .tl_logs/v2_2_autotest.log || true
    restore_files
    die "Autotest failed, so your project was restored."
  fi
  ok "Autotest passed"
fi
trap - ERR

# ============================ 8. SIZE AFTER ============================
say "8. Size AFTER optimization (measured)"
python3 tools/size_audit_v22.py audit .tl_logs/v2_2_size_after.txt > /dev/null
AFTER_TOTAL=$(grep -o 'TOTAL_BYTES=[0-9]*' .tl_logs/v2_2_size_after.txt 2>/dev/null | cut -d= -f2 || true)
[ -n "$AFTER_TOTAL" ] || AFTER_TOTAL=$(python3 tools/size_audit_v22.py audit /dev/null | grep -o 'TOTAL_BYTES=[0-9]*' | cut -d= -f2)
IMPORTED_AFTER=$(dsize .godot/imported)
echo "  Project content:     $(hsize "$BEFORE_TOTAL")  ->  $(hsize "$AFTER_TOTAL")"
if [ "$IMPORTED_BEFORE" -gt 0 ]; then
  echo "  Packed asset data:   $(hsize "$IMPORTED_BEFORE")  ->  $(hsize "$IMPORTED_AFTER")   (Godot imported cache = what goes into APK/Web)"
else
  echo "  Packed asset data:   $(hsize "$IMPORTED_AFTER")   (no earlier cache to compare)"
fi
MP3B=$(find assets/audio/sleep -iname '*.mp3' -o -iname '*.ogg' 2>/dev/null | xargs -r du -cb 2>/dev/null | tail -1 | cut -f1); MP3B=${MP3B:-0}
echo "  Your Story/Quran MP3s: $(hsize "$MP3B")  (packed as-is - they add exactly this to APK and Web)"

WEB_URL=""
WEB_SIZE=""
if [ "$DO_WEB" -eq 1 ]; then
  say "Web export (local, measured)"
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
    "$GD_BIN" --headless --path . --export-release "Web" build/web/index.html > .tl_logs/v2_2_web_export.log 2>&1 || true
    if [ -s build/web/index.html ] && ls build/web/*.wasm >/dev/null 2>&1; then
      WEB_SIZE="$(hsize "$(dsize build/web)")"
      ok "Web export built: $WEB_SIZE (build/web)"
    else
      tail -15 .tl_logs/v2_2_web_export.log || true
      warn "Web export did not finish - the game files are fine."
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
      warn "firebase.json not found - deploy skipped (the local Web build is in build/web)."
    fi
  fi
fi

printf '\n\033[1;32m=====================================================\033[0m\n'
printf '\033[1;32m  THE LIGHT V2.2 - upgrade complete (nothing pushed)\033[0m\n'
printf '\033[1;32m=====================================================\033[0m\n'
echo "  Backup:            $BACKUP"
echo "  Moved (not deleted): $MOVED"
echo "  Size reports:      .tl_logs/v2_2_size_before.txt  and  .tl_logs/v2_2_size_after.txt"
if [ -n "$WEB_SIZE" ]; then echo "  Web export size:   $WEB_SIZE (measured)"; else echo "  Web export size:   not built (run with --web to measure)"; fi
echo "  APK size:          not built here - build it on GitHub when you are ready"
[ -n "$WEB_URL" ] && echo "  Web:               $WEB_URL"
echo
echo "  Your MP3 files (exact names):"
echo "   assets/audio/sleep/stories/story_ant_and_grasshopper.mp3"
echo "   assets/audio/sleep/stories/story_rager_oshudh.mp3"
echo "   assets/audio/sleep/stories/story_rizik.mp3"
echo "   assets/audio/sleep/stories/podcast_law_of_success.mp3"
echo "   assets/audio/sleep/quran/quran_al_mulk.mp3"
echo "   assets/audio/sleep/quran/quran_three_quls.mp3"
echo "   assets/audio/sleep/quran/quran_ayatul_kursi.mp3"
echo "   assets/audio/sleep/quran/quran_ar_rahman.mp3"
echo
echo "  When you are happy, build the APK yourself (one GitHub Actions run):"
echo "   git add -A && git commit -m \"The Light v$APP_VERSION\" && git push"
