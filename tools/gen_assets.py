#!/usr/bin/env python3
"""The Light - generates meditation-style sounds (Python standard library only)."""
import math, os, random, struct, wave, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
AUD = os.path.join(ROOT, "audio")
os.makedirs(AUD, exist_ok=True)
SR = 22050
random.seed(7)


def write_wav(name, samples, peak=0.85):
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
    for d, fb in ((1116, 0.82), (1188, 0.81), (1277, 0.80), (1356, 0.79)):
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


def soft_chime(freq, dur=2.4):
    """Wind-chime / small bowl tone: soft attack, long gentle decay, few overtones."""
    n = int(SR * dur)
    s = []
    for i in range(n):
        t = i / SR
        a = min(1.0, t / 0.025) * math.exp(-t * 1.6)
        v = (math.sin(2 * math.pi * freq * t)
             + 0.30 * math.sin(2 * math.pi * freq * 1.003 * t)
             + 0.10 * math.sin(2 * math.pi * freq * 2.0 * t) * math.exp(-t * 3.0)
             + 0.04 * math.sin(2 * math.pi * freq * 2.76 * t) * math.exp(-t * 4.0))
        s.append(v * a)
    return reverb(s, 0.35)


# Pentatonic, warm register (meditation chimes)
NOTES = [196.00, 220.00, 261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 587.33, 659.25]
for i, f in enumerate(NOTES):
    write_wav("note_%d.wav" % i, soft_chime(f), 0.6)

# Soft water drop
n = int(SR * 0.6)
s = []
for i in range(n):
    t = i / SR
    f = 420 + 520 * math.exp(-t * 30)
    a = min(1.0, t / 0.004) * math.exp(-t * 9)
    s.append(math.sin(2 * math.pi * f * t) * a)
write_wav("drop.wav", reverb(s, 0.35), 0.45)

# Breath of wind
n = int(SR * 1.2)
s = []
lp = 0.0
for i in range(n):
    t = i / SR
    env = math.sin(math.pi * min(1.0, t / 1.2)) ** 2
    lp += (0.03 + 0.06 * env) * (random.uniform(-1, 1) - lp)
    s.append(lp * env)
write_wav("whoosh.wav", s, 0.30)

# Gentle descending tone (never a buzzer)
n = int(SR * 1.8)
s = []
for i in range(n):
    t = i / SR
    f = 293.66 if t < 0.3 else 220.0
    a = min(1.0, t / 0.03) * math.exp(-t * 1.8)
    s.append(math.sin(2 * math.pi * f * t) * a)
write_wav("fade.wav", reverb(s, 0.4), 0.35)

# Soft heartbeat
n = int(SR * 0.9)
s = []
for i in range(n):
    t = i / SR
    v = 0.0
    for start, amp in ((0.0, 1.0), (0.24, 0.6)):
        tt = t - start
        if tt >= 0:
            v += amp * math.sin(2 * math.pi * (52 + 18 * math.exp(-tt * 30)) * tt) * math.exp(-tt * 14) * min(1.0, tt / 0.008)
    s.append(v)
write_wav("heart.wav", s, 0.5)

# Singing bowl
n = int(SR * 4.0)
s = []
for i in range(n):
    t = i / SR
    a = min(1.0, t / 0.05) * math.exp(-t * 0.9)
    v = (math.sin(2 * math.pi * 174.0 * t)
         + 0.55 * math.sin(2 * math.pi * 175.3 * t)
         + 0.22 * math.sin(2 * math.pi * 174.0 * 2.71 * t) * math.exp(-t * 1.3)
         + 0.08 * math.sin(2 * math.pi * 174.0 * 5.2 * t) * math.exp(-t * 2.2))
    s.append(v * a)
write_wav("bowl.wav", reverb(s, 0.3), 0.55)

# Wind chimes cluster
n = int(SR * 3.0)
s = [0.0] * n
for k, f in enumerate((523.25, 659.25, 783.99, 587.33)):
    st = int(SR * (0.0 + k * 0.17 + random.uniform(0, 0.05)))
    for i in range(st, n):
        t = (i - st) / SR
        s[i] += 0.6 * math.sin(2 * math.pi * f * t) * min(1.0, t / 0.01) * math.exp(-t * 2.2)
write_wav("chimes.wav", reverb(s, 0.4), 0.4)

# Seamless drones (whole cycles in the loop length)
L = 16.0
def loopf(f):
    return round(f * L) / L

def drone(freqs, amps, lfo, name, peak):
    n = int(SR * L)
    s = []
    fs = [loopf(f) for f in freqs]
    for i in range(n):
        t = i / SR
        v = 0.0
        for k, (f, a) in enumerate(zip(fs, amps)):
            l = 0.65 + 0.35 * math.sin(2 * math.pi * (lfo[k % len(lfo)] / L) * t + k * 1.7)
            v += a * l * math.sin(2 * math.pi * f * t)
        s.append(v)
    write_wav(name, s, peak)

drone([110.0, 110.5, 165.0, 220.0, 330.0], [1.0, 0.8, 0.45, 0.30, 0.12], [1, 2, 1, 3, 2], "pad.wav", 0.45)
drone([440.0, 554.37, 659.25, 880.0], [0.5, 0.35, 0.3, 0.12], [2, 3, 1, 4], "pad2.wav", 0.25)


print("ASSETS OK")
