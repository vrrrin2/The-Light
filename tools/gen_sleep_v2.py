#!/usr/bin/env python3
"""The Light V2.0 - four extra seamless sleep loops (original, royalty-free, standard library only).
Writes into audio/sleep/: soft_rain_thunder.wav, rainforest.wav, distant_thunder.wav, night_crickets.wav"""
import math, os, random, struct, wave, sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else "."
OUT = os.path.join(ROOT, "audio", "sleep")
os.makedirs(OUT, exist_ok=True)
SR = 22050
random.seed(21)


def write_wav(name, samples, peak=0.8):
    m = max(1e-9, max(abs(s) for s in samples))
    g = peak / m
    data = bytearray()
    for s in samples:
        data += struct.pack("<h", int(max(-1.0, min(1.0, s * g)) * 32767))
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(data))


def seamless(gen, seconds, xfade=2.0):
    n = int(SR * seconds)
    x = int(SR * xfade)
    s = gen(n + x)
    out = s[:n]
    for i in range(x):
        k = i / x
        out[i] = s[i] * k + s[n + i] * (1.0 - k)
    return out


def rain_bed(total, amount):
    out = [0.0] * total
    lp1 = lp2 = 0.0
    for i in range(total):
        w = random.uniform(-1, 1)
        lp1 += 0.42 * (w - lp1)
        lp2 += 0.02 * (lp1 - lp2)
        out[i] = (lp1 - lp2) * 0.55 * amount
    drops = int(total / SR * 22 * amount)
    for _ in range(drops):
        st = random.randrange(total)
        f = random.uniform(1800, 4000)
        amp = random.uniform(0.04, 0.18) * amount
        for j in range(int(SR * 0.03)):
            if st + j >= total:
                break
            t = j / SR
            out[st + j] += amp * math.sin(2 * math.pi * f * t) * math.exp(-t * 160)
    return out


def add_roll(buf, at_s, strength, length=4.0):
    """A soft, far-away thunder roll (no sharp crack)."""
    st = int(SR * at_s)
    lp = lp2 = 0.0
    for j in range(int(SR * length)):
        if st + j >= len(buf):
            break
        t = j / SR
        w = random.uniform(-1, 1)
        lp += 0.012 * (w - lp)
        lp2 += 0.05 * (w - lp2)
        env = min(1.0, t / 0.6) * math.exp(-t * 1.1) * (0.75 + 0.25 * math.sin(2 * math.pi * 1.7 * t))
        buf[st + j] += strength * env * (lp * 14.0 + lp2 * 0.35 + 0.18 * math.sin(2 * math.pi * 150 * t) * math.exp(-t * 2.0))


def soft_rain_thunder(total):
    b = rain_bed(total, 0.8)
    add_roll(b, 6.0, 0.9)
    add_roll(b, 16.5, 0.6, 3.5)
    return b


def distant_thunder(total):
    b = rain_bed(total, 0.25)
    rum = 0.0
    for i in range(total):
        t = i / SR
        rum += 0.006 * (random.uniform(-1, 1) - rum)
        b[i] += rum * 3.0 * (0.6 + 0.4 * math.sin(2 * math.pi * t / 11.0))
    add_roll(b, 2.5, 1.0, 5.0)
    add_roll(b, 10.5, 0.75, 4.5)
    add_roll(b, 17.0, 0.55, 3.5)
    return b


def rainforest(total):
    b = rain_bed(total, 0.35)
    lp = 0.0
    for i in range(total):
        t = i / SR
        lp += 0.05 * (random.uniform(-1, 1) - lp)
        b[i] += lp * 0.25 * (0.6 + 0.4 * math.sin(2 * math.pi * t / 7.0))
    for _ in range(int(total / SR * 1.3)):
        st = random.randrange(total)
        f0 = random.uniform(1700, 2600)
        f1 = f0 * random.uniform(1.15, 1.5)
        notes = random.randint(2, 4)
        pos = st
        for _k in range(notes):
            dur = random.uniform(0.07, 0.14)
            ph = 0.0
            for j in range(int(SR * dur)):
                if pos + j >= total:
                    break
                t = j / SR
                k = t / dur
                f = f0 + (f1 - f0) * k + f0 * 0.04 * math.sin(2 * math.pi * 28 * t)
                ph += 2 * math.pi * f / SR
                b[pos + j] += 0.16 * math.sin(ph) * math.sin(math.pi * k)
            pos += int(SR * (dur + random.uniform(0.04, 0.09)))
    for at in (3.0, 13.0):
        st = int(SR * at)
        for j in range(int(SR * 0.9)):
            if st + j >= total:
                break
            t = j / SR
            env = math.sin(math.pi * min(1.0, t / 0.9)) ** 2
            b[st + j] += 0.12 * env * math.sin(2 * math.pi * 520 * t)
    return b


def night_crickets(total):
    b = [0.0] * total
    lp = lp2 = 0.0
    for i in range(total):
        w = random.uniform(-1, 1)
        lp += 0.03 * (w - lp)
        lp2 += 0.003 * (w - lp2)
        b[i] = lp * 0.25 + lp2 * 0.8
    crickets = [(4300.0, 0.95, 0.30), (4700.0, 1.25, 0.20), (3900.0, 1.6, 0.14)]
    for f, period, amp in crickets:
        t0 = random.uniform(0, period)
        while t0 < total / SR:
            for p in range(3):
                st = int(SR * (t0 + p * 0.032))
                for j in range(int(SR * 0.02)):
                    if st + j >= total:
                        break
                    t = j / SR
                    b[st + j] += amp * math.sin(2 * math.pi * f * t) * math.sin(math.pi * t / 0.02)
            t0 += period * random.uniform(0.9, 1.1)
    return b


write_wav("soft_rain_thunder.wav", seamless(soft_rain_thunder, 22.0), 0.82)
write_wav("distant_thunder.wav", seamless(distant_thunder, 22.0), 0.82)
write_wav("rainforest.wav", seamless(rainforest, 20.0), 0.78)
write_wav("night_crickets.wav", seamless(night_crickets, 20.0), 0.7)
print("SLEEP V2 SOUNDS OK")
