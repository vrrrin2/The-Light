#!/usr/bin/env python3
"""The Light - generates calm audio and the app icon using only the Python standard library."""
import math, os, random, struct, wave, zlib, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
AUD = os.path.join(ROOT, "audio")
ART = os.path.join(ROOT, "art")
os.makedirs(AUD, exist_ok=True)
os.makedirs(ART, exist_ok=True)
SR = 22050
random.seed(7)


def write_wav(name, samples, peak=0.85):
    m = max(1e-9, max(abs(s) for s in samples))
    g = peak / m
    data = bytearray()
    for s in samples:
        v = int(max(-1.0, min(1.0, s * g)) * 32767)
        data += struct.pack("<h", v)
    with wave.open(os.path.join(AUD, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(data))


def reverb(x, wet=0.28):
    """Small Schroeder reverb: 4 combs + 2 allpasses. Gives chimes a soft, spacious tail."""
    n = len(x)
    out = [0.0] * n
    for d, fb in ((1116, 0.80), (1188, 0.79), (1277, 0.78), (1356, 0.77)):
        d = int(d * SR / 44100)
        buf = [0.0] * n
        for i in range(n):
            y = x[i] + (buf[i - d] * fb if i >= d else 0.0)
            buf[i] = y
            out[i] += y * 0.25
    for d, g in ((556, 0.5), (441, 0.5)):
        d = int(d * SR / 44100)
        y = [0.0] * n
        for i in range(n):
            xd = out[i - d] if i >= d else 0.0
            yd = y[i - d] if i >= d else 0.0
            y[i] = -g * out[i] + xd + g * yd
        out = y
    return [x[i] * (1.0 - wet) + out[i] * wet for i in range(n)]


def chime(freq, dur=1.7):
    n = int(SR * dur)
    s = []
    for i in range(n):
        t = i / SR
        a = min(1.0, t / 0.006) * math.exp(-t * 2.6)
        v = (math.sin(2 * math.pi * freq * t)
             + 0.22 * math.sin(2 * math.pi * freq * 2.0 * t) * math.exp(-t * 3.5)
             + 0.07 * math.sin(2 * math.pi * freq * 2.76 * t) * math.exp(-t * 5.0)
             + 0.05 * math.sin(2 * math.pi * freq * 3.0 * t) * math.exp(-t * 6.0))
        s.append(v * a)
    return reverb(s, 0.3)


# Pentatonic notes (C major pentatonic, warm register)
NOTES = [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25, 783.99, 880.00]
for i, f in enumerate(NOTES):
    write_wav("note_%d.wav" % i, chime(f), 0.7)

# Water drop
n = int(SR * 0.5)
s = []
for i in range(n):
    t = i / SR
    f = 620 + 900 * math.exp(-t * 38)
    a = min(1.0, t / 0.002) * math.exp(-t * 11)
    s.append(math.sin(2 * math.pi * f * t) * a)
write_wav("drop.wav", reverb(s, 0.25), 0.55)

# Soft whoosh (filtered noise swell)
n = int(SR * 0.7)
s = []
lp = 0.0
for i in range(n):
    t = i / SR
    env = math.sin(math.pi * min(1.0, t / 0.7)) ** 2
    cut = 0.04 + 0.10 * env
    lp += cut * (random.uniform(-1, 1) - lp)
    s.append(lp * env)
write_wav("whoosh.wav", s, 0.35)

# Gentle fading tone for a miss (never a buzzer)
n = int(SR * 1.4)
s = []
for i in range(n):
    t = i / SR
    f = 329.63 if t < 0.22 else 261.63
    a = min(1.0, t / 0.01) * math.exp(-t * 2.2)
    s.append((math.sin(2 * math.pi * f * t) + 0.15 * math.sin(2 * math.pi * f * 2 * t)) * a)
write_wav("fade.wav", reverb(s, 0.35), 0.45)

# Heartbeat (lub-dub)
n = int(SR * 0.9)
s = []
for i in range(n):
    t = i / SR
    v = 0.0
    for start, amp in ((0.0, 1.0), (0.22, 0.7)):
        tt = t - start
        if tt >= 0:
            v += amp * math.sin(2 * math.pi * (55 + 25 * math.exp(-tt * 30)) * tt) * math.exp(-tt * 16) * min(1.0, tt / 0.004)
    s.append(v)
write_wav("heart.wav", s, 0.6)

# Singing bowl (breathing cue)
n = int(SR * 3.2)
s = []
for i in range(n):
    t = i / SR
    a = min(1.0, t / 0.03) * math.exp(-t * 1.1)
    v = (math.sin(2 * math.pi * 196.0 * t)
         + 0.5 * math.sin(2 * math.pi * 197.4 * t)
         + 0.25 * math.sin(2 * math.pi * 196.0 * 2.71 * t) * math.exp(-t * 1.5)
         + 0.12 * math.sin(2 * math.pi * 196.0 * 5.2 * t) * math.exp(-t * 2.5))
    s.append(v * a)
write_wav("bowl.wav", reverb(s, 0.25), 0.6)

# Seamless ambient pads (frequencies rounded so every partial completes whole cycles in the loop)
L = 16.0
def loopf(f):
    return round(f * L) / L

def pad(freqs, amps, lfo_cycles, name, peak):
    n = int(SR * L)
    s = []
    fs = [loopf(f) for f in freqs]
    for i in range(n):
        t = i / SR
        v = 0.0
        for k, (f, a) in enumerate(zip(fs, amps)):
            l = 0.6 + 0.4 * math.sin(2 * math.pi * (lfo_cycles[k % len(lfo_cycles)] / L) * t + k * 1.7)
            v += a * l * (math.sin(2 * math.pi * f * t) + 0.12 * math.sin(2 * math.pi * 2 * f * t))
        s.append(v)
    write_wav(name, s, peak)

pad([130.81, 196.00, 293.66, 329.63], [1.0, 0.7, 0.45, 0.35], [1, 2, 3, 2], "pad.wav", 0.5)
pad([440.00, 659.25, 587.33, 783.99], [0.6, 0.45, 0.35, 0.25], [2, 3, 1, 4], "pad2.wav", 0.35)


# ---------- Icon (pure Python PNG) ----------
def write_png(path, w, h, pixel):
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        for x in range(w):
            r, g, b, a = pixel(x, y)
            raw += bytes((r, g, b, a))
    def chunk(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)

def clamp8(v):
    return max(0, min(255, int(v)))

def bg_px(x, y, w, h):
    u, v = x / w, y / h
    top = (6, 11, 26)
    bot = (14, 22, 46)
    r = top[0] + (bot[0] - top[0]) * v
    g = top[1] + (bot[1] - top[1]) * v
    b = top[2] + (bot[2] - top[2]) * v
    d = math.hypot(u - 0.5, v - 0.5)
    halo = math.exp(-d * d * 10.0)
    return (r + 40 * halo, g + 70 * halo, b + 110 * halo)

def light_px(x, y, w, h):
    u, v = x / w - 0.5, y / h - 0.5
    d = math.hypot(u, v)
    core = math.exp(-(d / 0.055) ** 2)
    aura = math.exp(-(d / 0.12) ** 2)
    glow = math.exp(-(d / 0.26) ** 2)
    ring = math.exp(-((d - 0.33) / 0.006) ** 2) * 0.35
    r = 255 * core + 70 * aura + 22 * glow + 120 * ring
    g = 250 * core + 170 * aura + 70 * glow + 190 * ring
    b = 245 * core + 235 * aura + 150 * glow + 255 * ring
    a = min(1.0, core + aura * 0.9 + glow * 0.55 + ring)
    return r, g, b, a

def icon_full(x, y, w=512, h=512):
    br, bgc, bb = bg_px(x, y, w, h)
    lr, lg, lb, la = light_px(x, y, w, h)
    return (clamp8(br + lr), clamp8(bgc + lg), clamp8(bb + lb), 255)

def icon_bg(x, y, w=432, h=432):
    r, g, b = bg_px(x, y, w, h)
    return (clamp8(r), clamp8(g), clamp8(b), 255)

def icon_fg(x, y, w=432, h=432):
    # Adaptive icons keep only the inner ~66%, so the light is drawn smaller here.
    u, v = (x / w - 0.5) / 0.62 + 0.5, (y / h - 0.5) / 0.62 + 0.5
    lr, lg, lb, la = light_px(u * w, v * h, w, h)
    if la <= 0.002:
        return (0, 0, 0, 0)
    return (clamp8(lr / max(la, 0.2)), clamp8(lg / max(la, 0.2)), clamp8(lb / max(la, 0.2)), clamp8(la * 255))

write_png(os.path.join(ROOT, "icon.png"), 512, 512, icon_full)
write_png(os.path.join(ART, "icon_bg.png"), 432, 432, icon_bg)
write_png(os.path.join(ART, "icon_fg.png"), 432, 432, icon_fg)
print("ASSETS OK")
