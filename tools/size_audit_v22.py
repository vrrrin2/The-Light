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
