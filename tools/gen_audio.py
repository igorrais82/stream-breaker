"""Procedural sound effects for Stream Breaker.
Usage: python tools/gen_audio.py
Outputs 16-bit mono WAV files into assets/audio.
The soundtrack loop (music_loop.ogg) is built separately by tools/gen_music.py.
"""
import os
import wave
import numpy as np
from scipy import signal

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
os.makedirs(OUT, exist_ok=True)
RNG = np.random.default_rng(4242)


def tt(dur):
    return np.arange(int(SR * dur)) / SR


def norm(x, peak=0.9):
    m = np.max(np.abs(x))
    if m < 1e-9:
        return x
    return x / m * peak


def fade(x, a=0.004, b=0.01):
    n = len(x)
    na, nb = min(n, int(SR * a)), min(n, int(SR * b))
    if na > 0:
        x[:na] *= np.linspace(0, 1, na)
    if nb > 0:
        x[-nb:] *= np.linspace(1, 0, nb)
    return x


def noise(dur):
    return RNG.standard_normal(int(SR * dur))


def bp(x, lo, hi, order=3):
    sos = signal.butter(order, [lo, hi], btype="band", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def lp(x, f, order=3):
    sos = signal.butter(order, f, btype="low", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def hp(x, f, order=3):
    sos = signal.butter(order, f, btype="high", fs=SR, output="sos")
    return signal.sosfilt(sos, x)


def chirp(f0, f1, dur, curve=1.0):
    t = tt(dur)
    k = (t / dur) ** curve
    f = f0 + (f1 - f0) * k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def square(freq, dur, duty=0.5):
    t = tt(dur)
    if np.isscalar(freq):
        ph = (freq * t) % 1.0
    else:
        ph = (np.cumsum(freq) / SR) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def saw(freq, dur):
    t = tt(dur)
    if np.isscalar(freq):
        ph = (freq * t) % 1.0
    else:
        ph = (np.cumsum(freq) / SR) % 1.0
    return ph * 2 - 1


def make_partial(f0, f1, dur, decay, curve=1.0):
    t = tt(dur)
    f = f0 + (f1 - f0) * (t / dur) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * decay)


def write(name, x, peak=0.9, loop=False):
    x = np.asarray(x, dtype=np.float64)
    if loop:
        x = norm(x, peak)
    else:
        x = fade(norm(x, peak), 0.003, 0.012)
    data = np.int16(np.clip(x, -1, 1) * 32767)
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print("wrote", name, round(len(x) / SR, 3), "s")


def layer(parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[:len(p)] += p
    return out


# ---------------------------------------------------------------- UI
def gen_ui():
    t = tt(0.06)
    x = square(1040 + 380 * (t / 0.06), 0.06, 0.3) * np.exp(-t * 46)
    x += 0.3 * np.sin(2 * np.pi * 2080 * t) * np.exp(-t * 60)
    write("ui_click.wav", x, 0.55)

    # equip / swap
    t = tt(0.18)
    x = bp(noise(0.18), 700, 2600) * np.exp(-t * 35) * 0.6
    c = chirp(560, 210, 0.18, 0.7) * np.exp(-t * 18) * 0.5
    layer_x = layer([x, c])
    thud = make_partial(150, 80, 0.12, 30) * 0.5
    layer_x[:len(thud)] += thud
    write("equip.wav", layer_x, 0.65)


# ---------------------------------------------------------------- Hammer
def gen_hammer():
    d = 0.27
    t = tt(d)
    n = bp(noise(d), 250, 1500, 2)
    sweep_env = np.sin(np.pi * np.clip(t / 0.16, 0, 1)) * np.exp(-t * 7.5)
    whoosh = n * sweep_env
    # doppler-ish pitch drop with filtered noise
    whoosh += 0.15 * bp(noise(d), 900, 3400, 2) * np.exp(-((t - 0.13) / 0.045) ** 2)
    write("hammer_swing.wav", whoosh, 0.65)

    d = 0.42
    t = tt(d)
    thump = make_partial(135, 42, d, 15, 0.55) * 1.0
    thump += 0.5 * make_partial(72, 36, d, 11) 
    body = bp(noise(d), 500, 2800, 2) * np.exp(-t * 22) * 0.9
    crunch = bp(noise(d), 1800, 5200, 2) * np.exp(-t * 38) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 38 * t))) * 0.45
    clang = np.sin(2 * np.pi * 410 * t) * np.exp(-t * 24) * 0.35 + np.sin(2 * np.pi * 1230 * t) * np.exp(-t * 40) * 0.22
    x = layer([thump, body, crunch])
    x[:len(clang)] += clang
    x = np.tanh(x * 1.6)
    write("hammer_hit.wav", x, 0.95)


def gen_drill():
    d = 0.5
    t = tt(d)
    motor = saw(110, d) * 0.55 + square(220, d, 0.35) * 0.25 + np.sin(2 * np.pi * 55 * t) * 0.35
    motor = bp(motor, 160, 3600, 2)
    whine = np.sin(2 * np.pi * 1800 * t + 0.4 * np.sin(2 * np.pi * 30 * t)) * 0.16
    n = bp(noise(d), 1400, 5200, 2) * (0.55 + 0.45 * np.sin(2 * np.pi * 28 * t)) * 0.45
    grind = np.sign(np.sin(2 * np.pi * 110 * t)) * 0.22
    x = motor * 0.8 + whine + n + bp(grind, 300, 2400, 2)
    x = np.tanh(x * 1.4)
    # circular crossfade for seamless loop
    k = int(SR * 0.03)
    x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k)
    x = x[:-k]
    write("drill_loop.wav", x, 0.62, loop=True)


# ---------------------------------------------------------------- Destruction
def gen_debris():
    d = 0.62
    t = tt(d)
    n = bp(noise(d), 350, 2400, 2)
    am = np.zeros_like(t)
    for _ in range(12):
        c = RNG.uniform(0.0, 0.42)
        w = RNG.uniform(0.012, 0.045)
        am += RNG.uniform(0.35, 1.0) * np.exp(-((t - c) / w) ** 2)
    x = n * am * np.exp(-t * 5.0)
    x += 0.5 * bp(noise(d), 1800, 5000, 2) * np.exp(-t * 15) * am
    thud = make_partial(95, 50, d, 18) * np.exp(-t * 10) * 0.55
    x = layer([x, thud])
    x = np.tanh(x * 1.2)
    write("debris.wav", x, 0.8)


def gen_collapse():
    d = 2.5
    t = tt(d)
    rumble = lp(noise(d), 170, 3) * (0.6 + 0.4 * np.sin(2 * np.pi * 2.3 * t + 0.4)) * np.exp(-t * 1.3)
    rumble *= 3.0
    crackle = np.zeros_like(t)
    for _ in range(34):
        c = RNG.uniform(0.0, 1.9) ** 1.4
        w = RNG.uniform(0.008, 0.06)
        f_lo = RNG.uniform(250, 900)
        f_hi = RNG.uniform(1800, 4800)
        burst = bp(noise(d), f_lo, f_hi, 2) * np.exp(-((t - c) / w) ** 2) * RNG.uniform(0.15, 0.55) * np.exp(-c * 0.9)
        crackle += burst
    boom = make_partial(75, 32, d, 4.5, 0.4) * 1.2
    x = layer([rumble, crackle, boom])
    x = np.tanh(x * 1.25)
    write("collapse.wav", x, 0.95)


def gen_glass():
    d = 0.55
    t = tt(d)
    x = hp(noise(d), 2800, 2) * np.exp(-t * 12) * 0.6
    for _ in range(18):
        c = RNG.uniform(0.0, 0.26)
        f = RNG.uniform(2300, 5600)
        dur = RNG.uniform(0.06, 0.24)
        tt2 = tt(dur)
        ping = np.sin(2 * np.pi * f * tt2 + RNG.uniform(0, 6)) * np.exp(-tt2 * RNG.uniform(18, 42)) * RNG.uniform(0.12, 0.38)
        i = int(c * SR)
        if i + len(ping) <= len(x):
            x[i:i + len(ping)] += ping
    x += bp(noise(d), 1200, 3500, 2) * np.exp(-t * 20) * 0.3
    write("glass.wav", x, 0.85)


def gen_prop_break():
    d = 0.5
    t = tt(d)
    wood = bp(noise(d), 320, 1700, 2) * np.exp(-t * 14) * 1.2
    am = np.zeros_like(t)
    for _ in range(7):
        c = RNG.uniform(0.0, 0.2)
        am += np.exp(-((t - c) / 0.018) ** 2) * RNG.uniform(0.4, 1.0)
    snap = bp(noise(d), 1400, 4500, 2) * am * np.exp(-t * 18) * 0.8
    thud = make_partial(115, 52, d, 17, 0.6) * 1.1
    x = layer([wood, snap, thud])
    x = np.tanh(x * 1.3)
    write("prop_break.wav", x, 0.9)


def gen_explosion():
    d = 1.7
    t = tt(d)
    sub = make_partial(95, 26, d, 4.2, 0.45) * 1.5 + make_partial(58, 24, d, 2.8) * 0.9
    blast = lp(noise(d), 1500, 2) * np.exp(-t * 4.0) * 2.2
    rumble = lp(noise(d), 120, 3) * np.exp(-t * 1.4) * 3.5
    crack = hp(noise(d), 2200, 2) * np.exp(-t * 26) * 0.9
    debris = np.zeros_like(t)
    for _ in range(26):
        c = RNG.uniform(0.12, 1.1)
        w = RNG.uniform(0.008, 0.04)
        band = bp(noise(d), RNG.uniform(300, 900), RNG.uniform(1800, 4500), 2)
        debris += band * np.exp(-((t - c) / w) ** 2) * RNG.uniform(0.1, 0.3) * np.exp(-c * 1.8)
    x = layer([sub, blast, rumble, crack, debris])
    x = np.tanh(x * 1.45)
    write("explosion.wav", x, 0.98)


# ---------------------------------------------------------------- Stream / UI rewards
def gen_stream():
    # donation coin chime
    notes = [(0.0, 1046.5), (0.075, 1318.5), (0.15, 1568.0), (0.24, 2093.0)]
    x = np.zeros(int(SR * 0.85))
    for st, f in notes:
        t = tt(0.5)
        tone = 0.55 * np.sin(2 * np.pi * f * t) + 0.22 * square(f * 0.5, 0.5, 0.25) * 0.5
        env = np.exp(-t * 7.5) * (1 - np.exp(-t * 500))
        i = int(st * SR)
        x[i:i + len(tone)] += (tone * env)[:len(x) - i]
    write("donate.wav", x, 0.72)

    # task complete
    seq = [(0.0, 523.25), (0.085, 659.25), (0.17, 783.99), (0.255, 1046.5), (0.37, 1318.5)]
    x = np.zeros(int(SR * 1.05))
    for i, (st, f) in enumerate(seq):
        t = tt(0.55 if i < len(seq) - 1 else 0.68)
        p = square(f, len(t) / SR, 0.25) * 0.32 + np.sin(2 * np.pi * f * t) * 0.5 + np.sin(2 * np.pi * f * 2 * t) * 0.16
        env = np.exp(-t * (6.5 if i < len(seq) - 1 else 4.0)) * (1 - np.exp(-t * 400))
        s = int(st * SR)
        x[s:s + len(t)] += (p * env)[:len(x) - s]
    write("task_complete.wav", x, 0.72)

    # task fail
    x = np.zeros(int(SR * 0.55))
    for st, f, dur in [(0.0, 392.0, 0.16), (0.13, 311.1, 0.16), (0.26, 207.65, 0.28)]:
        t = tt(dur)
        p = (square(f, dur, 0.4) * 0.35 + np.sin(2 * np.pi * f * t) * 0.5) * np.exp(-t * 9)
        s = int(st * SR)
        x[s:s + len(t)] += p
    write("task_fail.wav", x, 0.55)


def gen_boosts():
    d = 0.62
    t = tt(d)
    f = 170 + 330 * np.exp(-t * 5) * np.abs(np.sin(2 * np.pi * 11 * t)) + 120 * np.exp(-t * 3.5)
    boing = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 5.5)
    twang = bp(noise(d), 900, 3200, 2) * np.exp(-t * 22) * 0.35
    x = layer([boing, twang])
    write("trampoline.wav", x, 0.8)

    d = 0.45
    t = tt(d)
    x = bp(noise(d), 900, 4200, 2) * (1 - np.exp(-t * 80)) * np.exp(-t * 9.5)
    for st, fr in [(0.03, 420), (0.09, 610), (0.16, 380)]:
        b = tt(0.09)
        bub = np.sin(2 * np.pi * (fr + 350 * b / 0.09) * b) * np.exp(-b * 26) * 0.4
        s = int(st * SR)
        x[s:s + len(b)] += bub
    write("splash.wav", x, 0.65)

    d = 0.48
    t = tt(d)
    f = 280 * (4.2 ** (t / d))
    p = saw(f, d) * 0.4 + square(f * 0.5, d, 0.3) * 0.22
    p = lp(p, 3600, 2) * (1 - np.exp(-t * 60)) * np.exp(-t * 5)
    shimmer = np.sin(2 * np.pi * 1700 * t) * 0.18 * np.sin(2 * np.pi * 14 * t) ** 2
    x = layer([p, shimmer])
    write("boost.wav", x, 0.65)


# ---------------------------------------------------------------- Ambient
def gen_loops():
    # rain loop (3 seconds, crossfaded ends)
    d = 3.0
    t = tt(d)
    r = bp(noise(d), 1100, 5200, 2) * 0.9 + bp(noise(d), 250, 900, 2) * 0.3
    r *= 0.72 + 0.16 * np.sin(2 * np.pi * t * 0.66) + 0.08 * np.sin(2 * np.pi * t * 1.33 + 1.0)
    # a few drops
    for _ in range(16):
        c = RNG.uniform(0, d)
        i = int(c * SR)
        nb = int(0.006 * SR)
        if i + nb < len(r):
            r[i:i + nb] += RNG.uniform(0.2, 0.5) * hp(RNG.standard_normal(nb), 2500) * np.linspace(1, 0, nb)
    k = int(SR * 0.25)
    r[:k] = r[:k] * np.linspace(0, 1, k) + r[-k:] * np.linspace(1, 0, k)
    r = r[:-k]
    write("rain_loop.wav", r, 0.5, loop=True)

    # Music (music_loop.ogg) is no longer generated here: the main theme
    # "STREAM BREAKER (On Air Anthem)" is built from 12 stems, rendered in
    # FL Studio and mastered by tools/gen_music.py.


def gen_misc():
    # landing thud
    d = 0.18
    t = tt(d)
    x = make_partial(110, 55, d, 28, 0.6) * 0.8 + bp(noise(d), 250, 1200, 2) * np.exp(-t * 40) * 0.4
    write("land.wav", x, 0.55)
    # tackle/ad whoosh maybe reuse boost
    # structural wood creak when piece detaches
    d = 0.45
    t = tt(d)
    f = 240 + 130 * np.sin(2 * np.pi * 3.2 * t) * np.exp(-t * 3)
    x = bp(saw(f, d), 180, 1600, 2) * np.exp(-t * 6) * 0.45
    x += bp(noise(d), 400, 2200, 2) * np.exp(-((t - 0.16) / 0.05) ** 2) * 0.5
    write("creak.wav", x, 0.55)


def _loop_crossfade(x, sec=0.06):
    k = int(SR * sec)
    x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k)
    return x[:-k]


def gen_extra():
    # Реактивная струя джетпака (петля)
    d = 0.84
    t = tt(d)
    low = lp(noise(d), 160, 2) * 2.4
    body = bp(noise(d), 380, 2800, 2) * 0.9
    hiss = hp(noise(d), 4200, 2) * 0.5
    mod = 0.82 + 0.13 * np.sin(2 * np.pi * 13.3 * t + 0.6) + 0.05 * np.sin(2 * np.pi * 47.0 * t)
    jet = (low + body * mod + hiss * (0.75 + 0.25 * np.sin(2 * np.pi * 21.0 * t))) * 0.9
    jet = _loop_crossfade(jet)
    write("jet_loop.wav", jet, 0.62, loop=True)

    # Треск огня (петля)
    d = 2.4
    t = tt(d)
    base = lp(noise(d), 240, 2) * 1.7 * (0.75 + 0.25 * np.sin(2 * np.pi * 2.5 * t))
    hiss = bp(noise(d), 900, 4800, 2) * 0.35 * (0.6 + 0.4 * np.sin(2 * np.pi * 1.25 * t + 1.0))
    crack = np.zeros_like(t)
    for _ in range(44):
        c = RNG.uniform(0, d - 0.1)
        w = RNG.uniform(0.003, 0.018)
        f1 = RNG.uniform(700, 2400)
        f2 = RNG.uniform(3200, 6200)
        burst = bp(noise(d), f1, f2, 2) * np.exp(-((t - c) / w) ** 2) * RNG.uniform(0.18, 0.75)
        crack += burst
    fire = base + hiss + crack
    fire = _loop_crossfade(fire, 0.12)
    write("fire_loop.wav", fire, 0.58, loop=True)

    # C-4: установка (шлепок скотча), тиканье, серия писков перед взрывом
    d = 0.2
    t = tt(d)
    place = bp(noise(d), 500, 3200, 2) * np.exp(-t * 28) * 0.8
    slap = make_partial(170, 70, d, 26) * 0.7
    place = layer([place, slap])
    write("c4_place.wav", place, 0.7)

    x = np.zeros(int(SR * 0.08))
    t = tt(0.08)
    x[:len(t)] += (square(1850, 0.08, 0.4) * 0.35 + np.sin(2 * np.pi * 1850 * t) * 0.4) * np.exp(-t * 28)
    write("c4_tick.wav", x, 0.5)

    x = np.zeros(int(SR * 0.52))
    for st, f in [(0.0, 1250.0), (0.11, 1250.0), (0.22, 1600.0), (0.32, 2100.0)]:
        t = tt(0.12)
        tone = (square(f, 0.12, 0.5) * 0.35 + np.sin(2 * np.pi * f * t) * 0.45) * np.exp(-t * 16)
        s = int(st * SR)
        x[s:s + len(t)] += tone[:len(x) - s]
    write("c4_beep.wav", x, 0.65)

    # Урон игроку
    d = 0.3
    t = tt(d)
    hurt = make_partial(115, 48, d, 20, 0.6) * 1.0 + bp(noise(d), 260, 1700, 2) * np.exp(-t * 26) * 0.8
    hurt += bp(noise(d), 1200, 3400, 2) * np.exp(-((t - 0.04) / 0.03) ** 2) * 0.35
    write("hurt.wav", np.tanh(hurt * 1.3), 0.8)


def gen_weapons_story():
    # Пистолет: резкий хлопок + низкий удар + затвор.
    d = 0.26
    t = tt(d)
    crack = bp(noise(d), 900, 5200, 2) * np.exp(-t * 55) * 1.15
    thump = make_partial(165, 55, d, 28, 0.6) * 1.0
    click = bp(noise(d), 2500, 6500, 2) * np.exp(-((t - 0.095) / 0.012) ** 2) * 0.3
    tail = lp(noise(d), 900, 2) * np.exp(-t * 11) * 0.22
    write("pistol_shot.wav", np.tanh((crack + thump + click + tail) * 1.4), 0.82)

    # РПГ: запуск ракеты — низкий хлопок, свист и шипение.
    d = 0.8
    t = tt(d)
    thump = make_partial(125, 44, d, 13, 0.6) * 1.0
    whoosh = bp(noise(d), 280, 2600, 2) * np.exp(-t * 4.0) * 0.9
    hiss = bp(noise(d), 1300, 5200, 2) * np.exp(-t * 13) * 0.65
    whine = chirp(190, 980, d, 0.6) * np.exp(-t * 2.4) * 0.26
    write("rocket_launch.wav", np.tanh((thump + whoosh + hiss + whine) * 1.25), 0.84)

    # Лазер: петля луча и шипящее попадание.
    d = 0.5
    t = tt(d)
    hum = np.sin(2 * np.pi * 55 * t) * 0.4 + saw(110, d) * 0.3 + saw(220.6, d) * 0.18
    buzz = bp(noise(d), 1700, 5200, 2) * 0.35 * (0.72 + 0.28 * np.sin(2 * np.pi * 31.0 * t))
    laser = _loop_crossfade(hum + buzz, 0.02)
    write("laser_loop.wav", laser, 0.5, loop=True)

    d = 0.09
    t = tt(d)
    sizzle = bp(noise(d), 2400, 7200, 2) * np.exp(-t * 42) * 0.9 + square(2300, d, 0.3) * 0.22 * np.exp(-t * 30)
    write("laser_hit.wav", sizzle, 0.55)

    # Монетка за покупку/донат.
    x = np.zeros(int(SR * 0.34))
    for st, f in [(0.0, 1568.0), (0.075, 2093.0)]:
        t = tt(0.24)
        ping = (np.sin(2 * np.pi * f * t) * 0.6 + np.sin(2 * np.pi * f * 2 * t) * 0.25) * np.exp(-t * 16)
        s = int(st * SR)
        x[s:s + len(t)] += ping[:len(x) - s]
    write("coin.wav", x, 0.65)

    # Дружелюбный писк К.У.Б.
    x = np.zeros(int(SR * 0.4))
    pos = 0
    for dur, f0, f1 in [(0.09, 660.0, 980.0), (0.07, 980.0, 860.0), (0.12, 880.0, 1320.0)]:
        t = tt(dur)
        c = chirp(f0, f1, dur, 0.8)
        seg = (c * 0.55 + square((f0 + f1) * 0.5, dur, 0.35) * 0.12) * np.minimum(1.0, t * 60) * np.exp(-t * 7)
        x[pos:pos + len(seg)] += seg
        pos += int((dur + 0.015) * SR)
    write("kub_beep.wav", x, 0.6)

    # Мягкий «пуф» перелистывания слайда.
    d = 0.14
    t = tt(d)
    pop = chirp(330, 640, d, 0.7) * np.exp(-t * 22) * 0.7 + bp(noise(d), 1200, 4200, 2) * np.exp(-t * 50) * 0.25
    write("story_pop.wav", pop, 0.55)


def _loop_crossfade(x, k):
    """Бесшовная петля: начало плавно подмешивает хвост, хвост отбрасывается."""
    k = min(k, len(x) // 2)
    f = np.linspace(0.0, 1.0, k)
    x = x.copy()
    x[:k] = x[:k] * f + x[-k:] * (1.0 - f)
    return x[:-k]


def gen_plane_loops():
    # Ветер и разгерметизация: широкополосный шум с воющими полосами и медленной пульсацией.
    dur = 3.0
    t = tt(dur)
    wind = bp(noise(dur), 170, 950, 2) * 0.75 + bp(noise(dur), 900, 3400, 2) * 0.3 + hp(noise(dur), 3000, 2) * 0.08
    wind *= 0.72 + 0.2 * np.sin(2 * np.pi * t * 0.67) + 0.1 * np.sin(2 * np.pi * t * 2.0 + 0.9)
    wind = _loop_crossfade(wind, int(SR * 0.35))
    write("wind_loop.wav", wind, 0.82, loop=True)

    # Гул двигателей лайнера: низкие гармоники 60/120/180 Гц + мягкий реактивный шум.
    dur2 = 3.0
    t2 = tt(dur2)
    eng = 0.46 * np.sin(2 * np.pi * 60.0 * t2) + 0.24 * np.sin(2 * np.pi * 120.0 * t2 + 0.5) + 0.12 * np.sin(2 * np.pi * 180.0 * t2 + 1.1)
    eng *= 0.88 + 0.1 * np.sin(2 * np.pi * t2 * 1.33)
    eng += lp(noise(dur2), 380, 2) * 0.42 + bp(noise(dur2), 380, 2100, 2) * 0.16
    # Бесшовная петля: хвост плавно перетекает в начало, гармоники 60/120/180 Гц сохраняют фазу.
    eng = _loop_crossfade(eng, int(SR * 0.3))
    write("plane_loop.wav", eng, 0.8, loop=True)


if __name__ == "__main__":
    gen_extra()
    gen_weapons_story()
    gen_ui()
    gen_hammer()
    gen_drill()
    gen_debris()
    gen_collapse()
    gen_glass()
    gen_prop_break()
    gen_explosion()
    gen_stream()
    gen_boosts()
    gen_loops()
    gen_plane_loops()
    gen_misc()
    print("Done ->", OUT)
