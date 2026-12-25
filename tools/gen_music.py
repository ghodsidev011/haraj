#!/usr/bin/env python3
"""سازندهٔ موسیقی پس‌زمینهٔ بازی «حراج» (بدون هیچ کتابخانهٔ بیرونی).

دو قطعهٔ کوتاه و لوپ‌شدنی می‌سازد:
  - menu.ogg: آرام، برای منو (کمانچه/سنتور ساده + صدای بم)
  - auction.ogg: کمی تندتر و ضربی، برای صحنهٔ حراج
اجرا:  python3 tools/gen_music.py
خروجی WAV موقت در /tmp ساخته و با ffmpeg به assets/music/*.ogg تبدیل می‌شود.
"""
import math
import os
import random
import struct
import subprocess
import sys
import wave

SR = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "music")
TMP_DIR = "/tmp/haraj_music"


def pluck(freq, duration, amp=0.25, decay=3.2, detune=0.002):
    """یک نت زهی ساده با هارمونیک‌های میرا."""
    n = int(SR * duration)
    out = [0.0] * n
    if freq <= 0:
        return out
    harmonics = [(1.0, 1.0), (2.0, 0.42), (3.0, 0.22), (4.0, 0.12), (5.0, 0.06)]
    for h, ha in harmonics:
        f = freq * h * (1.0 + detune * (h - 1))
        if f > SR / 2 - 100:
            continue
        w = 2.0 * math.pi * f / SR
        env_h = decay * (1.0 + 0.35 * (h - 1))
        for i in range(n):
            t = i / SR
            out[i] += ha * math.sin(w * i) * math.exp(-env_h * t)
    # حملهٔ کوتاه برای اینکه کلیک نشود
    attack = int(SR * 0.008)
    for i in range(min(attack, n)):
        out[i] *= i / attack
    release = int(SR * 0.02)
    for i in range(min(release, n)):
        out[n - 1 - i] *= i / release
    return [x * amp for x in out]


def drone(freq, duration, amp=0.08):
    n = int(SR * duration)
    out = [0.0] * n
    w1 = 2.0 * math.pi * freq / SR
    w2 = 2.0 * math.pi * (freq * 1.5) / SR
    fade = int(SR * 0.8)
    for i in range(n):
        env = 1.0
        if i < fade:
            env = i / fade
        elif i > n - fade:
            env = (n - i) / fade
        out[i] = amp * env * (math.sin(w1 * i) + 0.35 * math.sin(w2 * i))
    return out


def soft_drum(duration=0.22, amp=0.32, pitch=68.0):
    n = int(SR * duration)
    out = [0.0] * n
    w = 2.0 * math.pi * pitch / SR
    for i in range(n):
        t = i / SR
        freq_env = w * (1.0 + 0.6 * math.exp(-t * 30.0))
        out[i] = amp * math.sin(freq_env * i) * math.exp(-t * 14.0)
    return out


def tick(duration=0.06, amp=0.12):
    n = int(SR * duration)
    out = [0.0] * n
    rnd = random.Random(7)
    for i in range(n):
        t = i / SR
        out[i] = amp * (rnd.random() * 2 - 1) * math.exp(-t * 90.0)
    return out


def mix_into(buf, samples, start):
    if start < 0:
        samples = samples[-start:]
        start = 0
    end = min(len(buf), start + len(samples))
    for i in range(max(0, start), end):
        buf[i] += samples[i - start]


def normalize(buf, peak=0.85):
    m = max(1e-9, max(abs(x) for x in buf))
    k = peak / m
    return [x * k for x in buf]


def fade_edges(buf, seconds=0.08):
    n = int(SR * seconds)
    for i in range(min(n, len(buf))):
        buf[i] *= i / n
        buf[len(buf) - 1 - i] *= i / n


def write_wav(path, buf):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = bytearray()
        for x in buf:
            v = int(max(-1.0, min(1.0, x)) * 32767)
            frames += struct.pack("<h", v)
        w.writeframes(bytes(frames))


def make_track(name, bpm, seconds, scale, pattern, bass, drum_pattern=None, seed=1):
    rnd = random.Random(seed)
    beat = 60.0 / bpm
    total = int(SR * seconds)
    buf = [0.0] * total
    # صدای بم (drone) با فرکانس پایه
    mix_into(buf, drone(scale[0] / 2.0, seconds, 0.07), 0)
    # ملودی: هر خانه از الگو یک نت یا سکوت
    steps_per_bar = 8
    step_len = beat / 2.0
    n_steps = int(seconds / step_len)
    for s in range(n_steps):
        idx = pattern[s % len(pattern)]
        if idx is None:
            continue
        freq = scale[idx % len(scale)]
        # کمی تغییر اکتاو برای تنوع
        if s % len(pattern) >= len(pattern) - 2 and rnd.random() < 0.35:
            freq *= 2.0
        dur = step_len * rnd.uniform(2.6, 3.4)
        amp = rnd.uniform(0.16, 0.24)
        mix_into(buf, pluck(freq, dur, amp, decay=rnd.uniform(2.4, 3.6)), int(s * step_len * SR))
    # خط بم: هر دو ضرب یک نت کوتاه
    bass_every = 4
    for s in range(0, n_steps, bass_every):
        idx = bass[s % len(bass)]
        if idx is None:
            continue
        freq = scale[idx % len(scale)] / 2.0
        mix_into(buf, pluck(freq, beat * 2.2, 0.20, decay=2.0), int(s * step_len * SR))
    # ضرب (اختیاری)
    if drum_pattern:
        for s in range(n_steps):
            hit = drum_pattern[s % len(drum_pattern)]
            if hit == 1:
                mix_into(buf, soft_drum(0.22, 0.26, 64.0), int(s * step_len * SR))
            elif hit == 2:
                mix_into(buf, tick(0.05, 0.10), int(s * step_len * SR))
    buf = normalize(buf, 0.82)
    fade_edges(buf, 0.05)
    os.makedirs(TMP_DIR, exist_ok=True)
    wav_path = os.path.join(TMP_DIR, name + ".wav")
    write_wav(wav_path, buf)
    os.makedirs(OUT_DIR, exist_ok=True)
    ogg_path = os.path.join(OUT_DIR, name + ".ogg")
    subprocess.check_call(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path,
                           "-c:a", "libvorbis", "-q:a", "3", ogg_path])
    print("music:", ogg_path, os.path.getsize(ogg_path), "bytes")


def main():
    # گام شور (نزدیک به موسیقی ایرانی): ر، می‌کرن، فا، سل، لا، سی‌بمل، دو
    scale = [293.66, 311.13, 349.23, 392.00, 440.00, 466.16, 523.25, 587.33]
    # منو: آرام و کشیده
    menu_pattern = [0, None, 2, 3, None, 4, None, 3, 2, None, 1, 0, None, None, 3, 2,
                    4, None, 5, 4, None, 3, 2, None, 1, None, 0, None, 2, 1, None, None]
    menu_bass = [0, None, 3, None, 0, None, 4, None]
    make_track("menu", 72, 34.0, scale, menu_pattern, menu_bass, None, seed=3)

    # حراج: کمی تندتر با ضرب خفیف
    auction_scale = [293.66, 311.13, 349.23, 392.00, 440.00, 466.16, 523.25, 587.33]
    auction_pattern = [0, 2, 3, 4, None, 3, 2, 4, 5, None, 4, 3, 2, None, 1, 0,
                       2, 3, 4, None, 5, 4, None, 3, 2, 1, 0, None, 2, None, 0, None]
    auction_bass = [0, None, 0, None, 3, None, 4, None]
    drum = [1, 2, 0, 2, 1, 0, 2, 2]
    make_track("auction", 92, 32.0, auction_scale, auction_pattern, auction_bass, drum, seed=11)


if __name__ == "__main__":
    sys.exit(main())
