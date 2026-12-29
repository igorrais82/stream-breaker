"""Instrument voices for the Stream Breaker soundtrack (drums, basses, synths)."""
from __future__ import annotations

import numpy as np
from scipy import signal

from .dsp import (
    SR, TWO_PI, midi_to_hz, t_arr, n_of, stereo, to_pan, pan_gains, fade_edges,
    env_perc, env_adsr, saw_osc, pulse_osc, sine_osc, tri_osc, lp, hp, bp,
    peak_eq, shelf, resonant, drive, db_to_lin, hz_ratio,
)


# =========================================================================== #
#  DRUMS
# =========================================================================== #
def kick(fund: float = 52.0, start_f: float = 170.0, drop: float = 34.0,
         tau: float = 5.2, length: float = 0.55, click: float = 0.45,
         drive_amt: float = 1.9, seed: int = 1) -> np.ndarray:
    n = n_of(length)
    t = np.arange(n) / SR
    f = fund + (start_f - fund) * np.exp(-t * drop)
    ph = np.cumsum(f) / SR
    body = np.sin(TWO_PI * ph) * np.exp(-t * tau)
    body += 0.22 * np.sin(2 * TWO_PI * ph + 0.3) * np.exp(-t * tau * 2.3)
    body += 0.12 * np.sin(0.5 * TWO_PI * ph) * np.exp(-t * tau * 0.8)
    rng = np.random.default_rng(seed)
    cl = hp(rng.standard_normal(n), 1800.0, 2) * np.exp(-t * 230.0) * click
    cl += np.sin(TWO_PI * 3100.0 * t) * np.exp(-t * 330.0) * click * 0.35
    y = drive(body * 1.1 + cl * 0.5, drive_amt)
    y *= env_perc(n, 0.0015, 0.0)
    y = fade_edges(y, 0.0005, 0.025)
    return y


def kick_soft(fund: float = 48.0, length: float = 0.5, seed: int = 2) -> np.ndarray:
    """Rounded, lower-click kick for breakdown/verse intros."""
    n = n_of(length)
    t = np.arange(n) / SR
    f = fund + 95.0 * np.exp(-t * 24.0)
    ph = np.cumsum(f) / SR
    body = np.sin(TWO_PI * ph) * np.exp(-t * 4.3)
    body += 0.15 * np.sin(2 * TWO_PI * ph) * np.exp(-t * 9.0)
    rng = np.random.default_rng(seed)
    cl = lp(rng.standard_normal(n), 1500.0, 2) * np.exp(-t * 190.0) * 0.15
    y = drive(body + cl, 1.25)
    return fade_edges(y, 0.001, 0.03)


def snare(length: float = 0.32, tone: float = 188.0, body: float = 0.55,
          noise_amt: float = 0.9, seed: int = 3) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    nz = bp(rng.standard_normal(n), 1150.0, 7200.0, 2)
    nz2 = hp(rng.standard_normal(n), 5000.0, 2)
    env = np.exp(-t * 20.0) * (1 - np.exp(-t * 900.0))
    body_tone = np.sin(TWO_PI * np.cumsum(tone + 70.0 * np.exp(-t * 48.0)) / SR) * np.exp(-t * 27.0)
    body_tone += 0.35 * np.sin(TWO_PI * (tone * 1.78) * t) * np.exp(-t * 40.0)
    y = nz * env * noise_amt + 0.26 * nz2 * np.exp(-t * 55.0) + body_tone * body
    y = drive(y * 1.25, 1.9)
    return fade_edges(y, 0.0005, 0.02)


def clap(length: float = 0.36, seed: int = 4, bright: float = 1.0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k, (off, g, dec) in enumerate(((0.0, 0.7, 70.0), (0.012, 0.8, 62.0), (0.023, 0.7, 55.0), (0.034, 1.0, 23.0))):
        i = int(off * SR)
        tt = t[: n - i]
        burst = bp(rng.standard_normal(n - i), 800.0 * bright, 4500.0 * bright, 2) * np.exp(-tt * dec)
        out[i:] += burst * g
    out += bp(rng.standard_normal(n), 1300.0, 3600.0, 2) * np.exp(-t * 30.0) * 0.25
    out = drive(out * 0.75, 1.6)
    return fade_edges(out, 0.0005, 0.03)


def rimshot(seed: int = 5) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(0.09)
    t = np.arange(n) / SR
    y = np.sin(TWO_PI * 840.0 * t) * np.exp(-t * 95.0) * 0.6
    y += np.sin(TWO_PI * 1260.0 * t) * np.exp(-t * 120.0) * 0.35
    y += bp(rng.standard_normal(n), 1500.0, 6500.0, 2) * np.exp(-t * 160.0) * 0.75
    return fade_edges(drive(y, 1.4), 0.0004, 0.01)


def woodblock(freq: float = 1050.0, seed: int = 6) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(0.12)
    t = np.arange(n) / SR
    y = np.sin(TWO_PI * freq * t) * np.exp(-t * 70.0) + 0.4 * np.sin(TWO_PI * freq * 1.63 * t) * np.exp(-t * 95.0)
    y += bp(rng.standard_normal(n), 2000.0, 7000.0, 2) * np.exp(-t * 220.0) * 0.4
    return fade_edges(y, 0.0004, 0.012)


def _metal_source(n: int, rng: np.random.Generator, base: float = 440.0) -> np.ndarray:
    """Inharmonic metallic cluster (6 square partials) used for hats/cymbals."""
    t = np.arange(n) / SR
    ratios = (1.0, 1.342, 1.581, 1.873, 2.241, 2.784)
    x = np.zeros(n)
    for k, r in enumerate(ratios):
        f = base * r * (1.0 + 0.013 * (k % 2))
        # a zero-mean square approximation from sines (band limited, cheap)
        x += np.sin(TWO_PI * f * t + k * 0.7) * 0.5
        x += np.sin(TWO_PI * f * 2.0 * t + k * 1.1) * 0.22
    return x / len(ratios)


def hat_closed(length: float = 0.09, decay: float = 70.0, seed: int = 10, bright: float = 1.0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    metal = _metal_source(n, rng, 820.0)
    nz = rng.standard_normal(n)
    y = hp(nz, 7200.0 * bright, 3) * 0.95 + hp(metal, 6500.0 * bright, 2) * 0.55
    y *= np.exp(-t * decay) * (1 - np.exp(-t * 1800.0))
    y += bp(rng.standard_normal(n), 9000.0, 15000.0, 2)[:n] * np.exp(-t * decay * 1.7) * 0.3
    return fade_edges(y * 0.55, 0.0003, 0.008)


def hat_open(length: float = 0.42, decay: float = 11.0, seed: int = 11) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    metal = _metal_source(n, rng, 760.0)
    nz = rng.standard_normal(n)
    y = hp(nz, 6800.0, 3) * 0.9 + hp(metal, 6000.0, 2) * 0.6
    env = np.exp(-t * decay) * (1 - np.exp(-t * 500.0))
    env *= 0.85 + 0.15 * np.sin(TWO_PI * 7.0 * t)
    y *= env
    return fade_edges(y * 0.5, 0.0005, 0.04)


def shaker(length: float = 0.11, attack: float = 0.012, decay: float = 34.0, seed: int = 12) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    y = bp(rng.standard_normal(n), 3800.0, 11500.0, 2)
    env = np.clip(t / attack, 0, 1) * np.exp(-np.maximum(t - attack, 0) * decay)
    return fade_edges(y * env * 0.6, 0.001, 0.012)


def tambourine(length: float = 0.24, seed: int = 13) -> np.ndarray:
    rng = np.random.default_rng(14)
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    y = bp(rng.standard_normal(n), 5200.0, 12500.0, 2)
    env = np.exp(-t * 24.0) + 0.45 * np.exp(-((t - 0.045) / 0.012) ** 2)
    jingle = _metal_source(n, rng, 1450.0)
    return fade_edges((y + 0.5 * hp(jingle, 5500.0, 2)) * env * 0.5, 0.0008, 0.025)


def ride(length: float = 1.1, seed: int = 15) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    metal = _metal_source(n, rng, 930.0) + 0.6 * _metal_source(n, rng, 1480.0)
    y = hp(metal, 5200.0, 2) * 0.85 + bp(rng.standard_normal(n), 5500.0, 13000.0, 2) * 0.38
    y += 0.35 * np.sin(TWO_PI * 4230.0 * t) * np.exp(-t * 16.0)
    y *= np.exp(-t * 4.6) * (1 - np.exp(-t * 900.0))
    return fade_edges(y * 0.45, 0.0005, 0.08)


def crash(length: float = 2.1, decay: float = 2.6, seed: int = 16, bright: float = 1.0) -> np.ndarray:
    """Stereo crash cymbal."""
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for ch in range(2):
        metal = _metal_source(n, rng, 780.0 + 60.0 * ch)
        nz = rng.standard_normal(n)
        y = hp(nz, 3600.0 * bright, 2) * 1.0 + hp(metal, 3000.0 * bright, 2) * 0.6
        y = bp(y, 1800.0, 15000.0, 2)
        env = np.exp(-t * decay) * (1 - np.exp(-t * 1400.0))
        env *= 0.9 + 0.1 * np.exp(-t * 25.0) * np.sin(TWO_PI * 11.0 * t)
        out[:, ch] = y * env
    out *= 0.34
    out[:, 0] *= 1.04
    out[:, 1] *= 0.98
    return fade_edges(out, 0.0006, 0.08)


def reverse_crash(length: float = 1.4, seed: int = 17) -> np.ndarray:
    c = crash(length * 2.2, decay=5.0, seed=seed)
    c = c[: n_of(length * 1.6)][::-1].copy()
    n = n_of(length)
    t = np.linspace(0.0, 1.0, n)
    x = c[-n:] * (np.linspace(0.02, 1.0, n)[:, None] ** 2.6)
    return fade_edges(x, 0.01, 0.004)


def crash_choke(length: float = 0.35, seed: int = 18) -> np.ndarray:
    c = crash(1.0, decay=8.0, seed=seed)[: n_of(length)].copy()
    t = np.arange(len(c)) / SR
    c *= np.exp(-t * 8.0)[:, None]
    return fade_edges(c, 0.001, 0.03)


def tom(freq: float = 110.0, length: float = 0.36, seed: int = 19) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(length)
    t = np.arange(n) / SR
    f = freq * (1.0 + 0.75 * np.exp(-t * 26.0))
    y = np.sin(TWO_PI * np.cumsum(f) / SR) * np.exp(-t * 11.0)
    y += 0.3 * np.sin(TWO_PI * np.cumsum(f * 1.52) / SR) * np.exp(-t * 25.0)
    y += lp(rng.standard_normal(n), 1800.0, 2) * np.exp(-t * 140.0) * 0.3
    return fade_edges(drive(y, 1.3), 0.001, 0.03)


def cowbell(freq: float = 545.0, length: float = 0.25, seed: int = 20) -> np.ndarray:
    n = n_of(length)
    t = np.arange(n) / SR
    f1, f2 = freq, freq * 1.48
    y = pulse_osc(f1, n, 0.5) * 0.5 + pulse_osc(f2, n, 0.5) * 0.45
    y = bp(y, 560.0, 3600.0, 2)
    env = np.exp(-t * 17.0) * (1 - np.exp(-t * 800.0))
    return fade_edges(y * env * 0.7, 0.0005, 0.02)


# =========================================================================== #
#  BASS
# =========================================================================== #
def bass_note(root_sub: int, dur: float, semitone: int = 0, vel: float = 1.0,
              style: str = "funk", accent: bool = False, slide_from: int | None = None,
              sr: int = SR) -> np.ndarray:
    """Synth bass note.

    root_sub is the MIDI note of the sub layer (e.g. D2=38).  The mid layer
    plays an octave higher (+ optional interval `semitone` relative to sub).
    Returns a stereo signal (mostly centred, slight width in the mid layer).
    """
    rel = 0.045 if style != "sub" else 0.09
    n = n_of(dur + rel, sr)
    t = np.arange(n) / sr
    f0 = midi_to_hz(root_sub + semitone)
    f_mid = f0 * 4.0  # two octaves above the sub? no: sub=root, mid=root+12 => *2
    f_mid = f0 * 2.0
    f_sub = f0
    # pitch scoop / slide
    if slide_from is not None:
        fsub_ratio = hz_ratio(slide_from - semitone)  # slide_from is semitone offset at previous note
        start_mult = 2.0 ** (slide_from / 12.0)
        fsub = f0 * (1.0 + (start_mult - 1.0) * np.exp(-t * 32.0))
    else:
        fsub = np.full(n, f0)
    # sub layer
    sub = np.sin(TWO_PI * np.cumsum(fsub) / sr) * 0.95
    sub += 0.18 * np.sin(TWO_PI * np.cumsum(fsub * 2.0) / sr + 0.4)
    # mid layer: saw + pulse (+ octave saw for bite)
    fm = f_mid
    saw1 = saw_osc(fm * 1.002, n, sr, 0.13)
    saw2 = saw_osc(fm * 0.998, n, sr, 0.61)
    pul = pulse_osc(fm, n, 0.32, sr, 0.22)
    # envelope
    if style == "sub":
        env = env_adsr(n, 0.012, 0.15, 0.9, rel, sr)
        mid = np.zeros(n)
        out = sub * env * 0.9
        return stereo(out) * (0.55 * vel)
    attack = 0.003
    decay = 5.5 if style == "funk" else 8.0
    env = env_perc(n, attack, decay) * (0.72 if not accent else 0.95)
    env_tail = env_adsr(n, attack, 0.08, 0.6, rel, sr)
    bl = 0.55 * env + 0.45 * env_tail * np.exp(-t * 1.2)
    # dynamic filter approximation: dark/bright blend following env
    raw = saw1 * 0.55 + saw2 * 0.45 + pul * 0.35
    if style == "funk":
        lo, hi = 380.0 + 180.0 * vel, 1250.0 + (700.0 if accent else 250.0) * vel
        body_f = lp(raw, lo, 2, sr)
        bright_f = lp(raw, hi, 2, sr)
        fenv = np.exp(-t * (10.0 if not accent else 7.0))
        mid = body_f * (1.0 - 0.55 * fenv) + bright_f * (0.65 + 0.35 * fenv) * (0.55 + 0.5 * fenv)
        # pluck click for articulation
        click = bp(np.random.default_rng(100 + semitone).standard_normal(n), 1800.0, 5500.0, 2) * np.exp(-t * 260.0) * 0.35
        mid = mid * bl + click * (0.6 if accent else 0.35)
        mid = drive(mid * 0.85, 1.35)
    elif style == "acid":
        lo = 190.0 + 80.0 * vel
        hi = 900.0 + (1800.0 if accent else 700.0) * vel
        fenv = np.exp(-t * 11.0)
        dark = lp(raw, lo, 2, sr)
        bright = lp(raw, hi, 2, sr) + 1.6 * resonant(raw, hi * 0.75, 6.5, sr)
        mid = dark * (1 - 0.75 * fenv) + bright * (0.35 + 0.85 * fenv)
        mid = drive(mid * bl * 1.1, 2.2)
        sub *= 0.65
    else:  # drive / saw bass for hooks
        lo, hi = 520.0, 1650.0 + (650.0 if accent else 0.0) * vel
        fenv = np.exp(-t * 8.0)
        raw2 = raw + 0.35 * saw_osc(fm * 2.0, n, sr, 0.4) * np.exp(-t * 12.0)
        dark = lp(raw2, lo, 2, sr)
        bright = lp(raw2, hi, 2, sr) + 0.9 * peak_eq(raw2, 900.0, 6.0, 1.2, sr)
        mid = dark * (1 - 0.6 * fenv) + bright * (0.65 + 0.4 * fenv)
        mid = drive(mid * bl * 0.95, 1.7)
        click = bp(np.random.default_rng(200 + semitone).standard_normal(n), 2000.0, 6000.0, 2) * np.exp(-t * 300.0) * 0.25
        mid = mid + click * (0.5 if accent else 0.25)
    # de-click edges
    out = np.stack([mid * 0.56 + sub * 0.80 * (env_adsr(n, 0.004, 0.1, 0.92, rel, sr)),
                    mid * 0.56 + sub * 0.80 * (env_adsr(n, 0.004, 0.1, 0.92, rel, sr))], axis=1)
    # tiny stereo width on the upper layer only
    out[:, 0] += mid * 0.05
    out[:, 1] -= mid * 0.05
    return fade_edges(out * (0.55 * vel), 0.0012, 0.012)


# =========================================================================== #
#  POLY / CHORD SYNTHS
# =========================================================================== #
def _supersaw_core(freq: float, n: int, voices: int = 5, detune_cents: float = 12.0,
                   sr: int = SR, rng: np.random.Generator | None = None) -> np.ndarray:
    """Stereo detuned saw stack (n, 2)."""
    out = np.zeros((n, 2))
    rng = rng or np.random.default_rng(7)
    offs = np.linspace(-1.0, 1.0, voices) if voices > 1 else np.array([0.0])
    for i, o in enumerate(offs):
        cents = o * detune_cents + rng.uniform(-1.5, 1.5)
        f = freq * hz_ratio(cents / 100.0)
        ph = rng.uniform(0.0, 1.0)
        s = saw_osc(f, n, sr, ph)
        pan = o * 0.78 if voices > 1 else 0.0
        l, r = pan_gains(pan)
        out[:, 0] += s * l
        out[:, 1] += s * r
    out /= np.sqrt(voices)
    return out


def supersaw_chord(notes: list[int], dur: float, attack: float = 0.012, decay: float = 0.25,
                   sustain: float = 0.7, release: float = 0.18, cutoff_lo: float = 1400.0,
                   cutoff_hi: float = 6200.0, env_amt: float = 0.65, voices: int = 5,
                   detune_cents: float = 13.0, vel: float = 1.0, seed: int = 3,
                   width: float = 1.0, transpose_harm: float = 0.0) -> np.ndarray:
    """Wide detuned saw chord with an envelope-blended low-pass and ADSR."""
    rng = np.random.default_rng(seed)
    n = n_of(dur + release)
    raw = np.zeros((n, 2))
    for j, note in enumerate(notes):
        f = midi_to_hz(note)
        raw += _supersaw_core(f, n, voices, detune_cents, SR, rng) / np.sqrt(len(notes))
    # side width control (mid/side)
    mid = raw.mean(axis=1, keepdims=True)
    side = (raw - mid) * width
    raw = mid + side
    env = env_adsr(n, attack, decay, sustain, release, SR)
    fenv = env_adsr(n, max(0.002, attack * 0.6), max(0.05, decay * 0.7), sustain * 0.55, release, SR)
    dark = lp(raw, cutoff_lo, 2, SR)
    bright = lp(raw, cutoff_hi, 2, SR)
    out = dark * (1.0 - env_amt * (0.25 + 0.75 * fenv[:, None])) + bright * env_amt * (0.3 + 0.7 * fenv[:, None])
    out = out * env[:, None] * (vel * 0.42)
    return out


def pluck_chord(notes: list[int], dur: float, cutoff: float = 2400.0, decay: float = 11.0,
                vel: float = 1.0, seed: int = 4, pulse_amt: float = 0.35) -> np.ndarray:
    """Short bright chord stab / offbeat pluck."""
    rng = np.random.default_rng(seed)
    rel = 0.07
    n = n_of(dur + rel)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for j, note in enumerate(notes):
        f = midi_to_hz(note)
        s = saw_osc(f * 1.003, n, SR, rng.uniform(0, 1)) * 0.55
        s += saw_osc(f * 0.997, n, SR, rng.uniform(0, 1)) * 0.55
        s += pulse_osc(f, n, 0.28, SR, rng.uniform(0, 1)) * pulse_amt
        pan = (-0.45 if j % 2 == 0 else 0.45) * (0.6 + 0.4 * (j / max(1, len(notes) - 1)))
        l, r = pan_gains(pan)
        out[:, 0] += s * l
        out[:, 1] += s * r
    out /= np.sqrt(len(notes))
    env = env_perc(n, 0.003, decay) * 0.8 + env_adsr(n, 0.003, 0.08, 0.45, rel, SR) * 0.2
    fe = np.exp(-t * (decay * 0.8 + 2.0))
    dark = lp(out, cutoff * 0.45, 2, SR)
    bright = lp(out, cutoff, 2, SR) + 0.4 * resonant(out, cutoff * 0.8, 2.0, SR)
    y = (dark * (1 - 0.65 * fe[:, None]) + bright * (0.45 + 0.55 * fe[:, None])) * env[:, None]
    return y * (0.36 * vel)


def ks_pluck(freq: float, dur: float, damp: float = 0.5, decay: float = 0.994,
             vel: float = 1.0, seed: int = 5) -> np.ndarray:
    """Karplus-Strong plucked string, vectorised with an IIR comb."""
    n = n_of(dur)
    rng = np.random.default_rng(seed)
    L = max(2, int(round(SR / freq - damp)))
    exc = rng.standard_normal(n)
    exc = lp(exc, min(9000.0, freq * (6.0 + 7.0 * vel)), 2, SR)
    # short attack shaping so the string starts with a pick transient
    exc[: int(0.002 * SR)] *= np.linspace(1.0, 0.2, int(0.002 * SR))
    a = np.zeros(L + 2)
    a[0] = 1.0
    a[L] = -decay * (1.0 - damp)
    a[L + 1] = -decay * damp
    y = signal.lfilter([1.0], a, exc)
    y = hp(y, max(60.0, freq * 0.6), 2, SR)
    return fade_edges(y * 0.2 * vel, 0.0015, 0.03)


def fm_bell(note: float, dur: float = 1.2, ratio: float = 3.01, index: float = 4.0,
            decay: float = 4.5, vel: float = 1.0, sr: int = SR) -> np.ndarray:
    """Inharmonic two-operator FM bell / coin / glass pluck."""
    n = n_of(dur)
    t = np.arange(n) / sr
    f = midi_to_hz(note)
    # modulation index decays quickly: bright attack, mellow tail
    idx = index * np.exp(-t * (decay * 1.6 + 1.0))
    mod = np.sin(TWO_PI * f * ratio * t) * idx
    car = np.sin(TWO_PI * f * t + mod)
    car += 0.35 * np.sin(TWO_PI * f * 2.0 * t + 0.35 * idx * np.sin(TWO_PI * f * ratio * 1.41 * t))
    env = np.exp(-t * decay) * (1 - np.exp(-t * 900.0))
    return fade_edges(car * env * 0.35 * vel, 0.0005, 0.02)


def chip_pluck(note: float, dur: float, duty: float = 0.125, vel: float = 1.0,
               decay: float = 13.0, sr: int = SR) -> np.ndarray:
    """NES-flavoured pulse pluck."""
    n = n_of(dur + 0.03)
    t = np.arange(n) / sr
    f = midi_to_hz(note)
    p = pulse_osc(f, n, duty, sr, 0.1) * 0.75 + tri_osc(f, n, sr, 0.3) * 0.32
    env = env_perc(n, 0.0015, decay) * 0.75 + env_adsr(n, 0.002, 0.06, 0.35, 0.03, sr)[:n] * 0.25
    y = lp(p, 9000.0, 2, sr) * env
    return fade_edges(y * 0.3 * vel, 0.0005, 0.012)


def rhodes_note(note: float, dur: float, vel: float = 1.0, decay: float = 2.3,
                sr: int = SR) -> np.ndarray:
    """Warm FM electric-piano / DX-style bell tone for the breakdown."""
    n = n_of(dur + 0.35, sr)
    t = np.arange(n) / sr
    f = midi_to_hz(note)
    # body operator (FM) + tine partial
    idx = 1.45 * np.exp(-t * (decay + 2.5)) + 0.18
    body = np.sin(TWO_PI * f * t + idx * np.sin(TWO_PI * f * 1.0 * t))
    tine = np.sin(TWO_PI * f * 5.01 * t + 0.6 * np.exp(-t * 16.0) * np.sin(TWO_PI * f * 7.0 * t)) * np.exp(-t * 13.0) * 0.23
    y = body * np.exp(-t * decay) + tine
    env = (1.0 - np.exp(-t * 900.0)) * np.clip((dur + 0.35 - t) / 0.3, 0, 1) ** 1.3
    return fade_edges(y * env * 0.26 * vel, 0.0015, 0.03)


def chip_lead(note: float, dur: float, duty: float = 0.25, vel: float = 1.0,
              vib: float = 0.0, sr: int = SR) -> np.ndarray:
    """Game-console style lead with delayed vibrato."""
    n = n_of(dur + 0.06)
    t = np.arange(n) / sr
    f = midi_to_hz(note) * (1.0 + vib * 0.014 * np.sin(TWO_PI * 6.0 * t) * np.clip((t - 0.09) / 0.15, 0, 1))
    p = pulse_osc(f, n, duty, sr, 0.0) * 0.62 + pulse_osc(f * 1.003, n, 0.5, sr, 0.4) * 0.25
    env = env_adsr(n, 0.006, 0.12, 0.72, 0.05, sr)
    y = lp(p, 7600.0, 2, sr) * env
    return fade_edges(y * 0.28 * vel, 0.001, 0.012)


def lead_note(note: float, dur: float, vel: float = 1.0, bright: float = 1.0,
              vibrato: float = 0.014, scoop: float = 0.35, seed: int = 9,
              width: float = 1.0, sr: int = SR) -> np.ndarray:
    """Anthemic hero lead: detuned saws + hollow pulse with delayed vibrato."""
    rng = np.random.default_rng(seed)
    rel = 0.11
    n = n_of(dur + rel, sr)
    t = np.arange(n) / sr
    f0 = midi_to_hz(note)
    # pitch scoop from just below, delayed vibrato
    vib_env = np.clip((t - 0.10) / 0.22, 0.0, 1.0)
    vib = vibrato * np.sin(TWO_PI * 5.6 * t + 0.3) * vib_env
    f = f0 * (1.0 + (hz_ratio(-scoop) - 1.0) * np.exp(-t * 42.0)) * (1.0 + vib)
    out = np.zeros((n, 2))
    # saw stack
    for k, (cents, pan, g) in enumerate(((-9.0, -0.55, 0.7), (0.0, 0.0, 0.8), (8.0, 0.55, 0.7), (-4.0, 0.25, 0.45), (4.0, -0.25, 0.45))):
        ff = f * hz_ratio(cents / 100.0)
        s = saw_osc(ff, n, sr, rng.uniform(0, 1)) * g
        l, r = pan_gains(pan * width)
        out[:, 0] += s * l
        out[:, 1] += s * r
    out /= 2.0
    # hollow pulse + sub-octave triangle body
    pul = pulse_osc(f * 0.5, n, 0.5, sr, 0.15) * 0.26
    tri = tri_osc(f, n, sr, 0.4) * 0.25
    out[:, 0] += pul + tri * 0.9
    out[:, 1] += pul + tri * 0.9
    env = env_adsr(n, 0.008, 0.16, 0.82, rel, sr)
    # gentle brightness shaping: a little lowpass sweep at the attack
    fe = np.exp(-t * 8.0)
    lp1 = lp(out, 4200.0 * bright, 2, sr)
    lp2 = lp(out, 7000.0 * bright, 2, sr)
    y = lp1 * (1.0 - 0.45 * fe[:, None]) + lp2 * (0.45 + 0.35 * fe[:, None])
    # presence sparkle
    y = peak_eq(y, 2400.0, 2.2, 0.9, sr)
    return fade_edges(y * env[:, None] * (0.34 * vel), 0.001, 0.02)


def brass_note(note: float, dur: float, vel: float = 1.0, style: str = "stab",
               seed: int = 10, sr: int = SR) -> np.ndarray:
    """Synth brass (saw + pulse, formant peaks, pitch scoop) for stabs/swells."""
    rng = np.random.default_rng(seed)
    if style == "stab":
        attack, release, decay, sus, rel_t = 0.008, 0.09, 0.12, 0.52, 0.10
    elif style == "swell":
        attack, release, decay, sus, rel_t = 0.04, 0.16, 0.25, 0.85, 0.18
    else:
        attack, release, decay, sus, rel_t = 0.02, 0.2, 0.2, 0.88, 0.16
    n = n_of(dur + rel_t, sr)
    t = np.arange(n) / sr
    f0 = midi_to_hz(note)
    f = f0 * (1.0 + (hz_ratio(-0.45) - 1.0) * np.exp(-t * 38.0))
    if dur > 0.45:
        f = f * (1.0 + 0.008 * np.sin(TWO_PI * 5.2 * t) * np.clip((t - 0.12) / 0.2, 0, 1))
    raw = (saw_osc(f * 0.997, n, sr, 0.2) + saw_osc(f * 1.004, n, sr, 0.6) + saw_osc(f * 1.001, n, sr, 0.83)) * 0.38
    raw += pulse_osc(f, n, 0.38, sr, 0.45) * 0.22
    env = env_adsr(n, attack, decay, sus, rel_t, sr)
    if style == "stab":
        fenv = np.exp(-t * 14.0) * 0.8 + 0.2
    elif style == "swell":
        fenv = np.clip(t / max(0.001, attack + 0.12), 0, 1) ** 1.2 * 0.75 + 0.25
        fenv = fenv * np.clip((dur + rel_t - t) / max(0.02, rel_t), 0, 1) ** 0.5
    else:
        fenv = np.exp(-t * 6.0) * 0.6 + 0.4
    dark = lp(raw, 650.0, 2, sr) * 1.2
    bright = lp(raw, 3600.0, 2, sr) + 0.6 * peak_eq(raw, 1550.0, 5.0, 1.1, sr)
    y = dark * (1.0 - 0.72 * fenv) + bright * (0.25 + 0.75 * fenv)
    # brass formants
    y = peak_eq(y, 620.0, 2.4, 1.2, sr)
    y = peak_eq(y, 1900.0, 2.2, 1.3, sr)
    y = drive(y * 0.8, 1.2) * env
    # slight double-tracking width
    w = 0.07 * (saw_osc(f * 1.006, n, sr, 0.3) - raw) * env
    out = np.stack([y * 0.5 + w, y * 0.5 - w], axis=1) * 2.0
    return fade_edges(out * (0.34 * vel), 0.001, 0.02)


def tuba_note(note: float, dur: float, vel: float = 1.0, sr: int = SR) -> np.ndarray:
    """Comical oom-pah tuba / bassoon-ish bass stab."""
    rel = 0.07
    n = n_of(dur + rel, sr)
    t = np.arange(n) / sr
    f = midi_to_hz(note) * (1.0 + 0.03 * np.exp(-t * 30.0))
    raw = np.sin(TWO_PI * np.cumsum(f) / sr) * 0.8 + 0.3 * tri_osc(f, n, sr, 0.1) + 0.35 * saw_osc(f, n, sr, 0.3)
    raw = lp(raw, 420.0, 2, sr)
    raw = peak_eq(raw, 260.0, 3.5, 1.2, sr)
    env = env_adsr(n, 0.022, 0.08, 0.58, rel, sr)
    return fade_edges(drive(raw * env * 0.8, 1.15) * 0.34 * vel, 0.002, 0.02)


_VOWELS = {
    "eh": ((700.0, 7.0), (1700.0, 9.0), (2600.0, 11.0)),
    "oh": ((480.0, 7.0), (850.0, 9.0), (2500.0, 11.0)),
    "ah": ((800.0, 7.0), (1220.0, 9.0), (2750.0, 11.0)),
    "ee": ((330.0, 6.0), (2300.0, 10.0), (3000.0, 11.0)),
    "hey": ((620.0, 6.0), (1150.0, 8.0), (2550.0, 10.0)),
}


def vox_chop(note: float, dur: float, vowel: str = "hey", vel: float = 1.0,
             seed: int = 12, breath: float = 0.2, sr: int = SR) -> np.ndarray:
    """Short formant-synth vocal chop ('hey!', 'oh!', 'ah!')."""
    rng = np.random.default_rng(seed)
    rel = 0.045
    n = n_of(dur + rel, sr)
    t = np.arange(n) / sr
    f0 = midi_to_hz(note) * (1.0 - 0.025 * np.exp(-t * 22.0))
    # glottal source: saw + breath noise, slight vibrato
    src = saw_osc(f0, n, sr, 0.1) * 0.75 + pulse_osc(f0, n, 0.32, sr, 0.4) * 0.25
    src *= 1.0 + 0.05 * np.sin(TWO_PI * 5.8 * t)
    src += rng.standard_normal(n) * breath * 0.4
    y = np.zeros(n)
    forms = _VOWELS.get(vowel, _VOWELS["hey"])
    weights = (1.0, 0.65, 0.35)
    for (fc, q), w in zip(forms, weights):
        y += resonant(src, fc, q, sr) * w
    y += lp(src, 450.0, 2, sr) * 0.35
    # 'h' breath onset for "hey"
    if vowel == "hey":
        hb = bp(rng.standard_normal(n), 1400.0, 5200.0, 2) * np.exp(-t * 90.0) * 0.35
        y += hb
    env = env_adsr(n, 0.006, 0.09, 0.72, rel, sr)
    return fade_edges(y * env * 0.30 * vel, 0.001, 0.015)


def formant_choir(notes: list[int], dur: float, vowel: str = "ah", attack: float = 0.25,
                  release: float = 0.35, vel: float = 1.0, seed: int = 13, sr: int = SR) -> np.ndarray:
    """Wide 'ahh' synth choir pad built from formant filters."""
    rng = np.random.default_rng(seed)
    n = n_of(dur + release, sr)
    t = np.arange(n) / sr
    out = np.zeros((n, 2))
    forms = _VOWELS.get(vowel, _VOWELS["ah"])
    weights = (1.0, 0.7, 0.32)
    for j, note in enumerate(notes):
        f0 = midi_to_hz(note)
        for k in range(3):
            det = hz_ratio(rng.uniform(-11, 11) / 100.0)
            vib = 1.0 + 0.006 * np.sin(TWO_PI * (4.7 + 0.3 * k) * t + rng.uniform(0, 6))
            f = f0 * det * vib
            src = saw_osc(f, n, sr, rng.uniform(0, 1)) * 0.7 + pulse_osc(f, n, 0.4, sr, rng.uniform(0, 1)) * 0.18
            y = np.zeros(n)
            for (fc, q), w in zip(forms, weights):
                bw = 1.0 + 0.04 * k
                y += resonant(src, fc * bw * (1 + 0.015 * (j - 1)), q, sr) * w
            y += lp(src, 380.0, 2, sr) * 0.2
            pan = (k - 1) * 0.55 + (0.12 if j % 2 else -0.12)
            l, r = pan_gains(pan)
            out[:, 0] += y * l
            out[:, 1] += y * r
    out /= np.sqrt(len(notes) * 3.0)
    env = np.clip(t / attack, 0, 1) ** 1.6 * np.clip((dur + release - t) / release, 0, 1) ** 1.5
    return fade_edges(out * env[:, None] * 0.6 * vel, 0.005, 0.03)


def sub_boom(dur: float = 1.2, f0: float = 72.0, f1: float = 34.0, decay: float = 3.2, sr: int = SR) -> np.ndarray:
    n = n_of(dur, sr)
    t = np.arange(n) / sr
    f = f1 + (f0 - f1) * np.exp(-t * 9.0)
    y = np.sin(TWO_PI * np.cumsum(f) / sr) * np.exp(-t * decay)
    y += 0.25 * lp(np.random.default_rng(31).standard_normal(n), 180.0, 2) * np.exp(-t * decay * 1.6)
    return fade_edges(drive(y, 1.2), 0.002, 0.05)


def riser(dur: float, f_lo: float = 250.0, f_hi: float = 7500.0, tonal: bool = True,
          seed: int = 41, sr: int = SR) -> np.ndarray:
    """Stereo noise + tonal riser ending at its final sample."""
    rng = np.random.default_rng(seed)
    n = n_of(dur, sr)
    t = np.arange(n) / sr
    u = t / dur
    out = np.zeros((n, 2))
    for ch in range(2):
        nz = rng.standard_normal(n)
        # sweep simulated by progressively mixing fixed band-passed layers
        bands = [(f_lo, f_lo * 3.2), (f_lo * 2.0, f_lo * 7.0), (f_lo * 5.0, f_lo * 15.0), (f_lo * 10.0, min(f_hi * 1.8, 20000.0))]
        y = np.zeros(n)
        for k, (lo, hi) in enumerate(bands):
            c = np.clip(1.0 - np.abs(u * (len(bands) - 1) - k) * 1.25, 0.0, 1.0)
            y += bp(nz, lo, hi, 2, sr) * c
        out[:, ch] = y * (u ** 2.2)
    if tonal:
        f = 180.0 * (2.0 ** (u * 2.2))
        trem = 0.6 + 0.4 * np.sin(TWO_PI * (6.0 + 22.0 * u) * t)
        ton = (saw_osc(f, n, sr, 0.2) + saw_osc(f * 1.008, n, sr, 0.6)) * 0.5
        ton = lp(ton, 5000.0, 2, sr) * (u ** 2.4) * trem
        out[:, 0] += ton * 0.30
        out[:, 1] += ton * 0.30
    out *= 0.20
    # ensure last few samples end cleanly at the section boundary
    out[-int(0.004 * sr):] *= np.linspace(1.0, 0.0, int(0.004 * sr))[:, None]
    return out


def downlifter(dur: float = 2.0, seed: int = 42, sr: int = SR) -> np.ndarray:
    rng = np.random.default_rng(seed)
    n = n_of(dur, sr)
    t = np.arange(n) / sr
    u = t / dur
    out = np.zeros((n, 2))
    for ch in range(2):
        nz = rng.standard_normal(n)
        y = bp(nz, 500.0, 9000.0, 2, sr) * np.exp(-u * 3.2) * (1.0 - u) ** 1.2
        f = 900.0 * (2.0 ** (-u * 2.2))
        ton = lp(saw_osc(f, n, sr, 0.3) + saw_osc(f * 1.007, n, sr, 0.2), 3000.0, 2, sr) * np.exp(-u * 4.0) * 0.45
        out[:, ch] = y + ton
    out = hp(out, 160.0, 2, sr) * 0.28
    out[: int(0.004 * sr)] *= np.linspace(0.0, 1.0, int(0.004 * sr))[:, None]
    out[-int(0.03 * sr):] *= np.linspace(1.0, 0.0, int(0.03 * sr))[:, None]
    return out


def boing(dur: float = 0.55, f_base: float = 180.0, sr: int = SR) -> np.ndarray:
    """Cartoon spring 'boing'."""
    n = n_of(dur, sr)
    t = np.arange(n) / sr
    # decaying pitch wobble around a rising centre
    f = f_base * (1.0 + 0.9 * np.sin(TWO_PI * 13.0 * t) * np.exp(-t * 5.0) + 0.55 * np.exp(-t * 2.5))
    y = np.sin(TWO_PI * np.cumsum(f) / sr) * np.exp(-t * 5.2)
    y += 0.3 * np.sin(2 * TWO_PI * np.cumsum(f) / sr) * np.exp(-t * 8.0)
    return fade_edges(drive(y, 1.2) * 0.4, 0.002, 0.03)


def slide_whistle(dur: float = 0.9, f0: float = 620.0, f1: float = 1750.0, bend: float = 0.25, sr: int = SR) -> np.ndarray:
    """Comedic slide whistle: fast up-bend then slow slide."""
    n = n_of(dur, sr)
    t = np.arange(n) / sr
    u = t / dur
    f = f0 * (f1 / f0) ** (np.clip(u / bend, 0, 1) ** 0.8 * 0.72 + np.clip((u - bend) / (1 - bend), 0, 1) ** 1.5 * 0.28)
    f *= 1.0 + 0.012 * np.sin(TWO_PI * 7.0 * t)
    y = np.sin(TWO_PI * np.cumsum(f) / sr) * 0.8 + 0.16 * np.sin(TWO_PI * np.cumsum(f * 2.0) / sr)
    y += 0.12 * bp(np.random.default_rng(51).standard_normal(n), 2200.0, 6500.0, 2) * 0.5
    env = np.clip(t / 0.03, 0, 1) * np.clip((dur - t) / 0.08, 0, 1)
    return fade_edges(y * env * 0.32, 0.003, 0.02)


def vinyl_rewind(dur: float = 0.7, sr: int = SR) -> np.ndarray:
    """Short tape-rewind / zip-up effect used in the loop turnaround."""
    n = n_of(dur, sr)
    t = np.arange(n) / sr
    u = t / dur
    f = 140.0 * (2.0 ** (u * 2.6))
    src = saw_osc(f, n, sr, 0.2) + 0.4 * pulse_osc(f * 1.5, n, 0.3, sr, 0.1)
    y = bp(src, 350.0, 5000.0, 2, sr) * (u ** 1.2) * (1.0 - u ** 10)
    y += bp(np.random.default_rng(52).standard_normal(n), 900.0, 7000.0, 2, sr) * (u ** 2.0) * 0.25
    return fade_edges(y * 0.32, 0.005, 0.015)
