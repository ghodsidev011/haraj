#!/usr/bin/env python3
"""Generate simple, flat, cheerful sound effects for Haraj (offline, no assets needed).

Usage:  python3 tools/gen_sfx.py
Writes WAV files into assets/sfx/.  Pure standard library.
"""
import math
import os
import random
import struct
import wave

RATE = 44100
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sfx")


# Loudness balance (RMS target in dBFS). Effects play at 0 dB by default and music at -5 dB
# (music averages about -22 dB in game). Interface sounds sit lower; win/rare are the loudest.
TARGET_RMS_DB = {
    "tap": -29.0,
    "click": -22.0,
    "tick": -27.0,
    "bid": -20.0,
    "pass": -24.0,
    "pop": -20.0,
    "open": -19.0,
    "win": -17.0,
    "rare": -16.0,
    "lose": -21.0,
    "coin": -19.0,
    "bad": -20.0,
    "levelup": -16.0,
}
PEAK_LIMIT = 0.94


def write_wav(name, samples):
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name + ".wav")
    peak = max(1e-9, max(abs(s) for s in samples))
    rms = max(1e-9, math.sqrt(sum(s * s for s in samples) / len(samples)))
    target = 10.0 ** (TARGET_RMS_DB.get(name, -20.0) / 20.0)
    scale = target / rms
    if peak * scale > PEAK_LIMIT:
        scale = PEAK_LIMIT / peak
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples))
    print("wrote", name, "rms=%.1f dB peak=%.1f dB" % (20 * math.log10(rms * scale), 20 * math.log10(peak * scale)))


def silence(sec):
    return [0.0] * int(RATE * sec)


def tone(freq, sec, amp=0.6, decay=6.0, wave_type="sine", glide_to=None, delay=0.0):
    n = int(RATE * sec)
    out = [0.0] * int(RATE * delay)
    phase = 0.0
    for i in range(n):
        t = i / RATE
        f = freq if glide_to is None else freq + (glide_to - freq) * (i / n)
        phase += 2 * math.pi * f / RATE
        if wave_type == "sine":
            v = math.sin(phase)
        elif wave_type == "triangle":
            v = 2 / math.pi * math.asin(math.sin(phase))
        else:  # soft square
            v = math.tanh(3.0 * math.sin(phase)) * 0.8
        env = min(1.0, t / 0.004) * math.exp(-decay * t)
        out.append(amp * env * v)
    return out


def noise_sweep(sec, amp=0.5, f0=300.0, f1=2400.0, seed=7):
    rnd = random.Random(seed)
    n = int(RATE * sec)
    out = []
    phase = 0.0
    prev = 0.0
    for i in range(n):
        t = i / n
        f = f0 + (f1 - f0) * t
        phase += 2 * math.pi * f / RATE
        # crude band-passed noise: white noise ring-modulated by a sweeping sine
        v = rnd.uniform(-1, 1) * (0.35 + 0.65 * math.sin(phase) ** 2)
        v = 0.75 * v + 0.25 * prev
        prev = v
        env = math.sin(math.pi * t) ** 1.4
        out.append(amp * env * v)
    return out


def mix(*tracks):
    length = max(len(t) for t in tracks)
    out = [0.0] * length
    for t in tracks:
        for i, v in enumerate(t):
            out[i] += v
    return out


def bell(freq, sec, amp=0.5, decay=5.0, delay=0.0, bright=0.25):
    base = tone(freq, sec, amp, decay, "sine", delay=delay)
    hi = tone(freq * 2, sec, amp * bright, decay * 1.8, "sine", delay=delay)
    hi3 = tone(freq * 3, sec, amp * bright * 0.5, decay * 2.5, "sine", delay=delay)
    return mix(base, hi, hi3)


def main():
    # tap: soft finger-touch "tock" for every button down (very light)
    write_wav("tap", mix(tone(520, 0.04, 0.5, decay=70),
                         tone(260, 0.05, 0.25, decay=55, delay=0.0),
                         noise_sweep(0.025, 0.12, 900, 1800, seed=3)))

    # click: short confirm click for main actions
    write_wav("click", tone(720, 0.055, 0.6, decay=55))

    # bid: friendly rising two-note "you raised the price"
    write_wav("bid", mix(tone(660, 0.075, 0.55, decay=22, wave_type="triangle"),
                         tone(990, 0.11, 0.6, decay=18, wave_type="triangle", delay=0.065)))

    # pass: gentle falling note
    write_wav("pass", tone(420, 0.2, 0.5, decay=9, wave_type="triangle", glide_to=250))

    # tick: preview countdown
    write_wav("tick", tone(1350, 0.045, 0.45, decay=70))

    # pop: item pops out of the container
    write_wav("pop", tone(380, 0.11, 0.6, decay=16, wave_type="sine", glide_to=1050))

    # open: swoosh + sparkle when the lid opens
    sparkle = mix(bell(784, 0.25, 0.35, 9, delay=0.30),
                  bell(1047, 0.25, 0.35, 9, delay=0.37),
                  bell(1319, 0.3, 0.35, 8, delay=0.44))
    write_wav("open", mix(noise_sweep(0.42, 0.55, 250, 2600), sparkle))

    # win: short happy fanfare for a normal item
    fanfare = mix(
        bell(523.25, 0.5, 0.45, 6, delay=0.0),
        bell(659.25, 0.5, 0.45, 6, delay=0.10),
        bell(783.99, 0.5, 0.45, 6, delay=0.20),
        bell(1046.5, 0.8, 0.5, 4, delay=0.30),
        bell(1318.5, 0.8, 0.28, 4.5, delay=0.38),
    )
    write_wav("win", fanfare)

    # rare: bigger fanfare for rare / legendary finds
    rare = mix(
        bell(523.25, 0.4, 0.4, 7, delay=0.0),
        bell(659.25, 0.4, 0.4, 7, delay=0.08),
        bell(783.99, 0.4, 0.4, 7, delay=0.16),
        bell(1046.5, 0.4, 0.42, 7, delay=0.24),
        bell(1318.5, 0.4, 0.42, 7, delay=0.32),
        bell(1568.0, 1.0, 0.5, 3.2, delay=0.42),
        bell(1318.5, 1.0, 0.32, 3.5, delay=0.50),
        bell(1046.5, 1.0, 0.32, 3.5, delay=0.58),
    )
    write_wav("rare", rare)

    # lose: two soft descending notes, not scary
    write_wav("lose", mix(tone(392, 0.22, 0.5, decay=7, wave_type="triangle"),
                          tone(294, 0.42, 0.55, decay=5, wave_type="triangle", delay=0.20)))

    # coin: cash register style blip
    write_wav("coin", mix(bell(1318.5, 0.16, 0.5, 22, delay=0.0),
                          bell(1760.0, 0.3, 0.5, 14, delay=0.07)))

    # bad: sour low buzz for damaged / fake lots
    write_wav("bad", mix(tone(233, 0.28, 0.5, 6, wave_type="softsquare"),
                         tone(196, 0.5, 0.5, 4, wave_type="softsquare", glide_to=130, delay=0.16)))

    # levelup: bright rising four-note chime when the player reaches a new level
    levelup = mix(
        bell(587.33, 0.3, 0.4, 8, delay=0.0),
        bell(783.99, 0.3, 0.4, 8, delay=0.09),
        bell(987.77, 0.3, 0.4, 8, delay=0.18),
        bell(1174.66, 0.7, 0.45, 5, delay=0.27),
        bell(1567.98, 0.7, 0.25, 5.5, delay=0.35),
    )
    write_wav("levelup", levelup)


if __name__ == "__main__":
    main()
