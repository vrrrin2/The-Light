#!/usr/bin/env python3
"""The Light - all built-in sounds (Python standard library only, original and royalty-free).
Gesture voices, meditation chimes, and four seamless sleep loops: rain, meditation, ocean, storm."""
import math, os, random, struct, wave, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
AUD = os.path.join(ROOT, "audio")
SLP = os.path.join(AUD, "sleep")
os.makedirs(AUD, exist_ok=True)
os.makedirs(SLP, exist_ok=True)
SR = 22050
random.seed(7)


def write_wav(path, samples, peak=0.9):
    m = max(1e-9, max(abs(s) for s in samples))
    g = peak / m
    data = bytearray()
    for s in samples:
        data += struct.pack("<h", int(max(-1.0, min(1.0, s * g)) * 32767))
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(data))


def A(name):
    return os.path.join(AUD, name)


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


def glide(f0, f1, dur, vib=0.0, harm=0.25, att=0.02, rel_pow=1.0):
    """A soft voice-like glide (cute character sounds)."""
    n = int(SR * dur)
    s = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        k = t / dur
        f = f0 + (f1 - f0) * (k * k * (3 - 2 * k)) + vib * math.sin(2 * math.pi * 7.0 * t) * f0 * 0.03
        ph += 2 * math.pi * f / SR
        env = min(1.0, t / att) * (1.0 - k) ** rel_pow
        s.append((math.sin(ph) + harm * math.sin(2 * ph) + harm * 0.4 * math.sin(3 * ph)) * env)
    return s


def concat(*parts, gap=0.0):
    out = []
    for p in parts:
        out += p + [0.0] * int(SR * gap)
    return out


# ---------------- chimes (pentatonic C5..A6)
NOTES = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50, 1174.66, 1318.51, 1567.98, 1760.00]
for i, f in enumerate(NOTES):
    write_wav(A("note_%d.wav" % i), bell(f), 0.85)

# ---------------- effects
n = int(SR * 0.5)
write_wav(A("drop.wav"), reverb([math.sin(2 * math.pi * (900 + 1300 * math.exp(-(i / SR) * 28)) * (i / SR)) * min(1.0, (i / SR) / 0.002) * math.exp(-(i / SR) * 10) for i in range(n)], 0.3), 0.8)

n = int(SR * 0.9)
s = []
lp = 0.0
for i in range(n):
    t = i / SR
    env = math.sin(math.pi * min(1.0, t / 0.9)) ** 2
    lp += 0.25 * (random.uniform(-1, 1) - lp)
    s.append(lp * env)
write_wav(A("whoosh.wav"), s, 0.55)

n = int(SR * 1.6)
s = []
for i in range(n):
    t = i / SR
    f = 659.25 if t < 0.28 else 523.25
    a = min(1.0, t / 0.01) * math.exp(-t * 2.0)
    s.append((math.sin(2 * math.pi * f * t) + 0.3 * math.sin(4 * math.pi * f * t)) * a)
write_wav(A("fade.wav"), reverb(s, 0.35), 0.7)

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
write_wav(A("heart.wav"), s, 0.85)

n = int(SR * 4.0)
s = []
for i in range(n):
    t = i / SR
    a = min(1.0, t / 0.04) * math.exp(-t * 0.85)
    f = 392.0
    s.append((math.sin(2 * math.pi * f * t) + 0.6 * math.sin(2 * math.pi * (f + 1.6) * t)
              + 0.45 * math.sin(2 * math.pi * f * 2.71 * t) * math.exp(-t * 1.0)
              + 0.25 * math.sin(2 * math.pi * f * 5.15 * t) * math.exp(-t * 1.8)) * a)
write_wav(A("bowl.wav"), reverb(s, 0.25), 0.85)

n = int(SR * 3.0)
s = [0.0] * n
for k, f in enumerate((1046.5, 1318.5, 1568.0, 1174.7, 1760.0)):
    st = int(SR * (k * 0.16 + random.uniform(0, 0.05)))
    for i in range(st, n):
        t = (i - st) / SR
        s[i] += 0.6 * (math.sin(2 * math.pi * f * t) + 0.3 * math.sin(2 * math.pi * f * 2.76 * t) * math.exp(-t * 4)) * min(1.0, t / 0.004) * math.exp(-t * 2.4)
write_wav(A("chimes.wav"), reverb(s, 0.35), 0.75)

# ---------------- character voices (one per gesture emotion)
write_wav(A("giggle.wav"), reverb(concat(glide(880, 1150, 0.09, 0.5), glide(950, 1250, 0.09, 0.5), glide(1050, 1400, 0.12, 0.5), gap=0.035), 0.2), 0.75)
s = [0.0] * int(SR * 1.4)
for k in range(9):
    st = int(SR * (k * 0.07 + random.uniform(0, 0.03)))
    f = random.choice((1568.0, 1760.0, 2093.0, 2349.3, 2637.0))
    for i in range(st, len(s)):
        t = (i - st) / SR
        s[i] += 0.4 * math.sin(2 * math.pi * f * t) * min(1.0, t / 0.003) * math.exp(-t * 7.0)
write_wav(A("sparkle.wav"), reverb(s, 0.35), 0.7)
n = int(SR * 1.2)
write_wav(A("purr.wav"), [(math.sin(2 * math.pi * 330 * (i / SR)) + 0.4 * math.sin(2 * math.pi * 660 * (i / SR))) * (0.55 + 0.45 * math.sin(2 * math.pi * 22 * (i / SR))) * math.sin(math.pi * (i / n)) for i in range(n)], 0.6)
write_wav(A("coo.wav"), reverb(glide(760, 560, 0.7, 0.3, 0.3, 0.06), 0.3), 0.7)
write_wav(A("whee.wav"), reverb(glide(520, 1500, 0.6, 0.2, 0.2, 0.02, 0.6), 0.25), 0.7)
write_wav(A("shy.wav"), reverb(concat(glide(900, 760, 0.16, 0.3), glide(760, 620, 0.22, 0.3), gap=0.05), 0.3), 0.65)
write_wav(A("yawn.wav"), reverb(glide(640, 360, 1.1, 0.15, 0.45, 0.15, 1.4), 0.35), 0.6)
write_wav(A("wake.wav"), reverb(concat(bell(784, 0.25)[:int(SR * 0.18)], bell(988, 0.25)[:int(SR * 0.18)], bell(1175, 0.9)), 0.3), 0.75)
write_wav(A("surprise.wav"), reverb(glide(700, 1100, 0.22, 0.0, 0.3, 0.01, 0.8), 0.2), 0.7)

# ---------------- meditation pads
L = 16.0
def loopf(f, LL):
    return round(f * LL) / LL

def pad(freqs, amps, lfo, path, peak, LL=16.0):
    n = int(SR * LL)
    s = []
    fs = [loopf(f, LL) for f in freqs]
    for i in range(n):
        t = i / SR
        v = 0.0
        for k, (f, a) in enumerate(zip(fs, amps)):
            l = 0.6 + 0.4 * math.sin(2 * math.pi * (lfo[k % len(lfo)] / LL) * t + k * 1.7)
            v += a * l * (math.sin(2 * math.pi * f * t) + 0.18 * math.sin(2 * math.pi * 2 * f * t))
        s.append(v)
    write_wav(path, s, peak)
    return s

pad([261.63, 329.63, 392.00, 523.25, 659.25], [1.0, 0.7, 0.8, 0.45, 0.25], [1, 2, 1, 3, 2], A("pad.wav"), 0.75)
pad([523.25, 659.25, 783.99, 1046.5], [0.6, 0.45, 0.4, 0.2], [2, 3, 1, 4], A("pad2.wav"), 0.6)


# ---------------- seamless sleep loops
def seamless(gen, seconds, xfade=2.0):
    """Generate seconds+xfade, then crossfade the tail into the head so the loop has no click."""
    n = int(SR * seconds)
    x = int(SR * xfade)
    s = gen(n + x)
    out = s[:n]
    for i in range(x):
        k = i / x
        out[i] = s[i] * k + s[n + i] * (1.0 - k)
    return out


def noise_rain(total, heavy=0.0):
    out = [0.0] * total
    lp1 = lp2 = 0.0
    for i in range(total):
        w = random.uniform(-1, 1)
        lp1 += 0.45 * (w - lp1)
        lp2 += 0.02 * (lp1 - lp2)
        out[i] = (lp1 - lp2) * (0.55 + 0.25 * heavy)
    drops = int(total / SR * (14 + 30 * heavy))
    for _ in range(drops):
        st = random.randrange(total)
        f = random.uniform(1800, 4200)
        amp = random.uniform(0.05, 0.22)
        for j in range(int(SR * 0.03)):
            if st + j >= total:
                break
            t = j / SR
            out[st + j] += amp * math.sin(2 * math.pi * f * t) * math.exp(-t * 160)
    return out


def ocean(total):
    out = [0.0] * total
    lp = lp2 = 0.0
    period = 8.0
    for i in range(total):
        t = i / SR
        w = random.uniform(-1, 1)
        lp += 0.12 * (w - lp)
        lp2 += 0.01 * (lp - lp2)
        ph = (t % period) / period
        swell = (math.sin(math.pi * min(1.0, ph / 0.55)) ** 2) if ph < 0.55 else max(0.0, 1.0 - (ph - 0.55) / 0.45) ** 3 * 0.35
        out[i] = (lp - lp2 * 0.6) * (0.18 + 0.82 * swell)
    return out


def storm(total):
    base = noise_rain(total, 1.0)
    rum = 0.0
    rum2 = 0.0
    for i in range(total):
        t = i / SR
        w = random.uniform(-1, 1)
        rum += 0.004 * (w - rum)
        rum2 += 0.03 * (w - rum2)
        base[i] += rum * 9.0 * (0.6 + 0.4 * math.sin(2 * math.pi * t / 10.0)) + rum2 * 0.08
    for at in (4.5, 14.0):
        st = int(SR * at)
        lp = 0.0
        for j in range(int(SR * 3.5)):
            if st + j >= total:
                break
            t = j / SR
            w = random.uniform(-1, 1)
            lp += (0.25 if t < 0.15 else 0.03) * (w - lp)
            env = min(1.0, t / 0.02) * math.exp(-t * 1.3)
            base[st + j] += lp * env * 2.2 + 0.25 * math.sin(2 * math.pi * 180 * t) * env * math.exp(-t * 3.0)
    return base


def meditation(total):
    LL = total / SR
    out = [0.0] * total
    freqs = [196.0, 293.66, 392.0, 587.33]
    fs = [round(f * 24.0) / 24.0 for f in freqs]
    for i in range(total):
        t = i / SR
        v = 0.0
        for k, f in enumerate(fs):
            v += (0.55 - 0.1 * k) * (0.7 + 0.3 * math.sin(2 * math.pi * t / 24.0 * (k + 1) + k)) * math.sin(2 * math.pi * f * t)
        out[i] = v * 0.35
    for st_s, f in ((0.0, 392.0), (8.0, 523.25), (16.0, 440.0)):
        st = int(SR * st_s)
        for j in range(int(SR * 9.0)):
            idx = (st + j) % total
            t = j / SR
            a = min(1.0, t / 0.04) * math.exp(-t * 0.5)
            out[idx] += a * (math.sin(2 * math.pi * f * t) + 0.5 * math.sin(2 * math.pi * (f + 1.4) * t) + 0.3 * math.sin(2 * math.pi * f * 2.71 * t) * math.exp(-t)) * 0.5
    return out


write_wav(os.path.join(SLP, "rain.wav"), seamless(lambda n: noise_rain(n, 0.0), 20.0), 0.8)
write_wav(os.path.join(SLP, "ocean.wav"), seamless(ocean, 24.0), 0.8)
write_wav(os.path.join(SLP, "storm.wav"), seamless(storm, 22.0), 0.85)
write_wav(os.path.join(SLP, "meditation.wav"), meditation(int(SR * 24.0)), 0.8)
print("ASSETS OK")
