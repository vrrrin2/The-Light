#!/usr/bin/env python3
"""The Light - meditation sounds tuned for phone speakers (Python standard library only).
Phone speakers cannot play deep bass, so every sound lives between ~300 Hz and 3 kHz and is normalised loud."""
import math, os, random, struct, wave, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
AUD = os.path.join(ROOT, "audio")
os.makedirs(AUD, exist_ok=True)
SR = 22050
random.seed(7)


def write_wav(name, samples, peak=0.9):
    m = max(1e-9, max(abs(s) for s in samples))
    g = peak / m
    data = bytearray()
    for s in samples:
        data += struct.pack("<h", int(max(-1.0, min(1.0, s * g)) * 32767))
    with wave.open(os.path.join(AUD, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(data))


def reverb(x, wet=0.3):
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


def bell(freq, dur=2.2, bright=1.0):
    n = int(SR * dur)
    s = []
    for i in range(n):
        t = i / SR
        a = min(1.0, t / 0.008) * math.exp(-t * 1.9)
        v = (math.sin(2 * math.pi * freq * t)
             + 0.45 * math.sin(2 * math.pi * freq * 2.0 * t) * math.exp(-t * 2.5) * bright
             + 0.25 * math.sin(2 * math.pi * freq * 3.01 * t) * math.exp(-t * 3.5) * bright
             + 0.12 * math.sin(2 * math.pi * freq * 4.2 * t) * math.exp(-t * 5.0) * bright)
        s.append(v * a)
    return reverb(s, 0.3)


# C major pentatonic, C5..E6 (bright, clear on small speakers)
NOTES = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50, 1174.66, 1318.51, 1567.98, 1760.00]
for i, f in enumerate(NOTES):
    write_wav("note_%d.wav" % i, bell(f), 0.85)

# Water drop
n = int(SR * 0.5)
s = []
for i in range(n):
    t = i / SR
    f = 900 + 1300 * math.exp(-t * 28)
    a = min(1.0, t / 0.002) * math.exp(-t * 10)
    s.append(math.sin(2 * math.pi * f * t) * a)
write_wav("drop.wav", reverb(s, 0.3), 0.8)

# Soft air whoosh (band-limited noise)
n = int(SR * 0.9)
s = []
lp = 0.0
hp = 0.0
for i in range(n):
    t = i / SR
    env = math.sin(math.pi * min(1.0, t / 0.9)) ** 2
    x = random.uniform(-1, 1)
    lp += 0.25 * (x - lp)
    hp = lp - hp * 0.0
    s.append(lp * env)
write_wav("whoosh.wav", s, 0.55)

# Gentle descending tone
n = int(SR * 1.6)
s = []
for i in range(n):
    t = i / SR
    f = 659.25 if t < 0.28 else 523.25
    a = min(1.0, t / 0.01) * math.exp(-t * 2.0)
    s.append((math.sin(2 * math.pi * f * t) + 0.3 * math.sin(4 * math.pi * f * t)) * a)
write_wav("fade.wav", reverb(s, 0.35), 0.7)

# Heartbeat (soft knock with audible overtone)
n = int(SR * 0.8)
s = []
for i in range(n):
    t = i / SR
    v = 0.0
    for start, amp in ((0.0, 1.0), (0.22, 0.65)):
        tt = t - start
        if tt >= 0:
            env = math.exp(-tt * 22) * min(1.0, tt / 0.003)
            v += amp * env * (math.sin(2 * math.pi * 330 * tt) * 0.6 + math.sin(2 * math.pi * 165 * tt))
    s.append(v)
write_wav("heart.wav", s, 0.85)

# Singing bowl (Tibetan-style, with beating partials)
n = int(SR * 4.0)
s = []
for i in range(n):
    t = i / SR
    a = min(1.0, t / 0.04) * math.exp(-t * 0.85)
    f = 392.0
    v = (math.sin(2 * math.pi * f * t)
         + 0.6 * math.sin(2 * math.pi * (f + 1.6) * t)
         + 0.45 * math.sin(2 * math.pi * f * 2.71 * t) * math.exp(-t * 1.0)
         + 0.25 * math.sin(2 * math.pi * f * 5.15 * t) * math.exp(-t * 1.8))
    s.append(v * a)
write_wav("bowl.wav", reverb(s, 0.25), 0.85)

# Wind chimes
n = int(SR * 3.0)
s = [0.0] * n
for k, f in enumerate((1046.5, 1318.5, 1568.0, 1174.7, 1760.0)):
    st = int(SR * (k * 0.16 + random.uniform(0, 0.05)))
    for i in range(st, n):
        t = (i - st) / SR
        s[i] += 0.6 * (math.sin(2 * math.pi * f * t) + 0.3 * math.sin(2 * math.pi * f * 2.76 * t) * math.exp(-t * 4)) * min(1.0, t / 0.004) * math.exp(-t * 2.4)
write_wav("chimes.wav", reverb(s, 0.35), 0.75)

# Seamless meditation pads (each partial completes whole cycles in the loop)
L = 16.0
def loopf(f):
    return round(f * L) / L

def pad(freqs, amps, lfo, name, peak):
    n = int(SR * L)
    s = []
    fs = [loopf(f) for f in freqs]
    for i in range(n):
        t = i / SR
        v = 0.0
        for k, (f, a) in enumerate(zip(fs, amps)):
            l = 0.6 + 0.4 * math.sin(2 * math.pi * (lfo[k % len(lfo)] / L) * t + k * 1.7)
            v += a * l * (math.sin(2 * math.pi * f * t) + 0.18 * math.sin(2 * math.pi * 2 * f * t))
        s.append(v)
    write_wav(name, s, peak)

pad([261.63, 329.63, 392.00, 523.25, 659.25], [1.0, 0.7, 0.8, 0.45, 0.25], [1, 2, 1, 3, 2], "pad.wav", 0.75)
pad([523.25, 659.25, 783.99, 1046.5], [0.6, 0.45, 0.4, 0.2], [2, 3, 1, 4], "pad2.wav", 0.6)
print("ASSETS OK")
