"""Short musical stingers for Stream Breaker.

Generated at 48 kHz in stereo, softly mastered and written as 44.1 kHz / 16-bit
WAV files into assets/audio:
    stinger_start.wav    - "LIVE! ON AIR" stream-start fanfare (~2.8 s)
    stinger_victory.wav  - contract complete / destroyed / tutorial done (~4.3 s)
    stinger_fail.wav     - contract failed / potracheno: sad trombone (~3.3 s)
    stinger_trend.wav    - viral moment / clip trend: bright ascending sparkle (~2.6 s)
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

from .dsp import (
    SR, TWO_PI, midi_to_hz, add_at_sec, add_into, to_pan, fade_edges, normalize_peak,
    drive, reverb_full, stereo_delay, make_reverb_ir, hp, lp, bp, peak_eq, saw_osc, pulse_osc,
    env_perc, env_adsr, n_of, db_to_lin, peak_db, rms_db,
)
from . import voices as vc

OUT_SR = 44100


def _new(dur: float) -> np.ndarray:
    return np.zeros((n_of(dur), 2), dtype=np.float64)


def _to_out(name: str, x: np.ndarray, out_dir: Path, peak_db_target: float = -1.2, reverb_wet: float = 0.14) -> Path:
    """Reverb glue, soft-limit, downsample 48k -> 44.1k and write 16-bit stereo WAV."""
    ir = make_reverb_ir(1.8, decay=3.3, predelay=0.016, damp=0.5, seed=777)
    y = x + reverb_full(x, ir, reverb_wet, loop=False)
    y = hp(y, 35.0, 2)
    y = fade_edges(y, 0.002, 0.12)
    pk = float(np.max(np.abs(y)))
    y = y / max(pk, 1e-9) * db_to_lin(peak_db_target)
    y = np.tanh(y * 1.02) / 1.02
    pk = float(np.max(np.abs(y)))
    y = y / max(pk, 1e-9) * db_to_lin(peak_db_target)
    y44 = signal.resample_poly(y, OUT_SR, SR, axis=0)
    pk = float(np.max(np.abs(y44)))
    if pk > 0.0:
        y44 = y44 / pk * db_to_lin(peak_db_target)
    out_dir.mkdir(parents=True, exist_ok=True)
    path = out_dir / f"{name}.wav"
    sf.write(str(path), np.clip(y44, -1.0, 1.0).astype(np.float32), OUT_SR, subtype="PCM_16")
    return path


def _jingle(buf: np.ndarray, t0: float, notes: list[int], vel: float = 0.8, step: float = 0.095, dur: float = 0.75) -> None:
    for i, n in enumerate(notes):
        g = vel * (0.8 + 0.06 * i)
        b = vc.fm_bell(n, dur, 2.01, 3.2, 5.5, g)
        cp = vc.chip_pluck(n, 0.12, 0.25, g * 0.9, 15.0)
        if len(cp) > len(b):
            b = np.concatenate([b, np.zeros(len(cp) - len(b))])
        b[: len(cp)] += 0.3 * cp
        add_at_sec(buf, to_pan(b, -0.25 + 0.17 * i), t0 + i * step, 1.0)


def _kick(buf: np.ndarray, t: float, vel: float = 1.0, seed: int = 1) -> None:
    add_at_sec(buf, vc.kick(52.0, 170.0, 34.0, 5.2, 0.5, 0.45, 1.85, seed), t, vel * 0.85)


def _snare(buf: np.ndarray, t: float, vel: float = 0.9, clap: bool = True) -> None:
    add_at_sec(buf, vc.snare(0.28, 190.0, 0.55, 0.9, 3), t, vel * 0.65)
    if clap:
        add_at_sec(buf, to_pan(vc.clap(0.34, 4, 1.0), -0.18), t, vel * 0.36)
        add_at_sec(buf, to_pan(vc.clap(0.34, 5, 1.06), 0.2), t + 0.004, vel * 0.32)


def _hat(buf: np.ndarray, t: float, vel: float = 0.5, open_hat: bool = False, seed: int = 10) -> None:
    s = vc.hat_open(0.4, 11.0, seed) if open_hat else vc.hat_closed(0.08, 72.0, seed)
    add_at_sec(buf, to_pan(s, 0.15), t, vel)


def _roll(dur: float, step: float = 0.0625, v0: float = 0.2, v1: float = 0.9) -> list[tuple[float, float]]:
    n = max(1, int(dur / step))
    return [(i * step, v0 + (v1 - v0) * (i / max(1, n - 1)) ** 1.5) for i in range(n)]


def _chord(buf: np.ndarray, t0: float, dur: float, notes: list[int], vel: float = 1.0, bright: float = 1.0,
           lead: bool = False) -> None:
    for n in notes:
        s = vc.lead_note(n, dur, vel * (0.95 if n == notes[-1] else 0.8), bright, 0.013, 0.28, 100 + n, 1.1)
        add_at_sec(buf, s, t0, 0.72)
    ss = vc.supersaw_chord(notes, dur, 0.015, 0.2, 0.85, 0.2, 1500.0, 5600.0 * bright, 0.75, 7, 16.0, vel, 200 + len(notes), 1.1)
    add_at_sec(buf, ss, t0, 0.95)
    for n in notes[-3:]:
        br = vc.brass_note(n, min(dur, 0.5), vel * 0.85, "stab" if dur < 0.7 else "sustain", 300 + n)
        add_at_sec(buf, br, t0, 1.0)


def _sub_bass(buf: np.ndarray, t0: float, dur: float, note: int, vel: float = 0.85) -> None:
    s = vc.bass_note(note, dur, 0, vel, "drive", True)
    add_at_sec(buf, s, t0, 1.0)


# =========================================================================== #
#  START — "LIVE! ON AIR"
# =========================================================================== #
def build_start() -> np.ndarray:
    T = 3.0
    music = _new(T); drums = _new(T); fx = _new(T); vox = _new(T)
    # riser + snare roll into the hit at 0.72 s
    hit = 0.72
    add_at_sec(fx, vc.riser(hit, 320.0, 8500.0, True, 501), 0.0, 0.72)
    add_at_sec(fx, vc.reverse_crash(0.95, 502), hit - 0.95, 0.7)
    for st, v in _roll(hit, 0.0625, 0.18, 0.72):
        _snare(drums, st, v * 0.55, clap=False)
    # hit chord Dm(add9): D F A E
    notes = [62, 65, 69, 74, 76]
    _kick(drums, hit, 1.0)
    _snare(drums, hit, 0.9)
    add_at_sec(drums, vc.crash(1.8, 2.6, 503), hit, 0.85)
    add_at_sec(fx, vc.sub_boom(1.0, 76.0, 33.0, 3.3), hit, 0.7)
    _chord(music, hit, 0.5, notes, 0.9, 0.95)
    _sub_bass(music, hit, 0.4, 38, 0.85)
    # "hey!" + jingle
    for n in (69, 74):
        add_at_sec(vox, to_pan(vc.vox_chop(n, 0.28, "hey", 0.9, 504 + n), -0.25 if n == 69 else 0.25), hit + 0.01, 1.0)
    _jingle(fx, hit + 0.16, [84, 88, 91, 96], 0.82, 0.075, 0.6)
    # final lift: F major hit + held lead A5, 1.62 s
    lift = 1.62
    fch = [57, 60, 65, 69, 72]
    _kick(drums, lift, 0.92)
    _snare(drums, lift, 0.8)
    add_at_sec(drums, vc.crash(1.5, 2.8, 505), lift, 0.72)
    _chord(music, lift, 0.95, fch, 0.85, 1.0)
    add_at_sec(music, vc.lead_note(81, 0.85, 0.95, 1.03, 0.014, 0.25, 506, 1.0), lift, 1.1)
    add_at_sec(music, vc.chip_lead(93, 0.8, 0.25, 0.8, 1.0), lift, 0.9)
    add_at_sec(music, vc.bass_note(41, 0.8, 0, 0.8, "drive", True), lift, 1.0)
    add_at_sec(fx, vc.sub_boom(0.9, 70.0, 34.0, 3.6), lift, 0.55)
    add_at_sec(fx, vc.downlifter(1.0, 507), lift, 0.42)
    # quick percussive fill
    for i, tt_ in enumerate((lift - 0.24, lift - 0.12, lift - 0.06)):
        _snare(drums, tt_, 0.5 + 0.15 * i, clap=False)
    # mix
    mix = music * 0.95 + drums * 1.0 + fx * 0.95 + vox * 1.2
    # trim tail cleanly
    return _tail(mix, T)


def _tail(x: np.ndarray, seconds: float) -> np.ndarray:
    n = n_of(seconds)
    if len(x) < n:
        x = np.concatenate([x, np.zeros((n - len(x), 2))], axis=0)
    x = x[:n].copy()
    k = n_of(0.18)
    x[-k:] *= (np.linspace(1.0, 0.0, k) ** 1.6)[:, None]
    return x


# =========================================================================== #
#  VICTORY — golden fanfare in D major
# =========================================================================== #
def build_victory() -> np.ndarray:
    T = 4.4
    beat = 0.4
    music = _new(T); drums = _new(T); fx = _new(T); vox = _new(T)
    D = [50, 57, 62, 66, 69, 74]
    G = [55, 59, 62, 67, 71, 74]
    A = [57, 61, 64, 69, 73]
    Dhi = [62, 66, 69, 74, 78]

    def t(b: float) -> float:
        return b * beat

    # intro pickup: reverse crash + roll + jingle
    add_at_sec(fx, vc.reverse_crash(0.9, 511), 0.0, 0.72)
    add_at_sec(fx, vc.riser(0.75, 300.0, 8000.0, True, 512), 0.0, 0.55)
    for st, v in _roll(0.38, 0.0475, 0.18, 0.72):
        _snare(drums, st, v * 0.55, clap=False)
    # chord + rhythm hits
    _kick(drums, 0.0, 1.0); _snare(drums, 0.0, 0.8)
    add_at_sec(drums, vc.crash(2.0, 2.6, 513), 0.0, 0.9)
    _chord(music, 0.0, 0.55, D[1:], 0.95, 1.0)
    _sub_bass(music, 0.0, 0.9, 38, 0.82)
    # drums for the fanfare: beat 1, 1.5, 2 (A), 2.5 (D final)
    for bb, sn in ((1.0, True), (1.5, False), (2.0, True)):
        _kick(drums, t(bb), 0.88)
        if sn:
            _snare(drums, t(bb), 0.82)
    for k in range(0, 8):
        _hat(drums, t(k * 0.5), 0.42 if k % 2 else 0.52, open_hat=(k % 2 == 1), seed=20 + k)
    # melody: A D F# A(hold) | B A | E A | D(hold)
    lead_notes = [(0.0, 0.5, 69), (0.5, 0.5, 74), (1.0, 0.5, 78), (1.5, 1.0, 81),
                  (2.5, 0.5, 83), (3.0, 0.5, 81), (3.5, 0.5, 76), (4.0, 0.5, 81), (4.5, 1.9, 86)]
    # note: beats 4.5..6.4 => 1.8..2.56 s, chord changes at beat 4 (1.6 s, G), 5 (2.0 s, A), 6 (2.4 s, D)
    Gt = t(4.0); At = t(5.0); Dt = t(6.0)
    _chord(music, Gt, 0.42, G[1:], 0.85, 1.0)
    _sub_bass(music, Gt, 0.36, 43, 0.8)
    _chord(music, At, 0.42, A, 0.9, 1.0)
    _sub_bass(music, At, 0.36, 45, 0.8)
    _kick(drums, At, 0.9); _snare(drums, Dt, 0.95)
    _kick(drums, Dt, 1.0)
    add_at_sec(drums, vc.crash(2.2, 2.4, 514), Dt, 1.0)
    add_at_sec(fx, vc.sub_boom(1.3, 78.0, 34.0, 3.0), Dt, 0.85)
    add_at_sec(fx, vc.downlifter(1.6, 515), Dt, 0.5)
    _chord(music, Dt, 1.5, [62, 66, 69, 74], 0.72, 1.05)
    # brass swells on the final chord
    for n in (62, 66, 69, 74):
        add_at_sec(music, vc.brass_note(n, 1.5, 0.95, "sustain", 520 + n), Dt, 1.05)
    # choir "ahh" on the final D major chord
    t_ch = vc.formant_choir([62, 66, 69, 74], 1.55, "ah", 0.12, 0.45, 0.95, 525)
    add_at_sec(vox, t_ch, Dt, 1.25)
    # lead + chip + harmony
    for i, (b0, dd, note) in enumerate(lead_notes):
        art = 0.9
        s = vc.lead_note(note, max(0.08, dd * beat * art), 1.0, 1.06, 0.016 if dd >= 0.5 else 0.006, 0.3, 530 + i, 1.08)
        add_at_sec(music, s, t(b0), 1.12)
        add_at_sec(music, to_pan(vc.chip_lead(note + 12, max(0.07, dd * beat * 0.8), 0.25, 0.82, 1.0 if dd >= 0.5 else 0.0), 0.2 if i % 2 else -0.2), t(b0), 0.95)
        if note >= 74:
            h = {74: 69, 78: 74, 81: 76, 83: 79, 86: 81, 76: 71, 69: 66}.get(note, note - 4)
            add_at_sec(music, vc.lead_note(h, max(0.08, dd * beat * art), 0.72, 0.86, 0.012, 0.18, 560 + i, 0.8), t(b0), 0.85)
    # snare roll into the final chord + tom pickups
    for st, v in _roll(0.4, 0.05, 0.25, 0.85):
        _snare(drums, t(6.0) - 0.4 + st, v * 0.6, clap=False)
    for i, tt_ in enumerate((Dt - 0.33, Dt - 0.22, Dt - 0.11)):
        add_at_sec(drums, to_pan(vc.tom((140.0, 175.0, 215.0)[i], 0.3, 540 + i), -0.35 + 0.35 * i), tt_, 0.7 + 0.08 * i)
    # D-major coin jingle + bells
    _jingle(fx, Dt + 0.04, [86, 90, 93, 98], 0.9, 0.085, 0.85)
    for k, (dt, nn) in enumerate(((0.0, 98), (0.3, 93), (0.6, 98), (0.95, 102))):
        add_at_sec(fx, to_pan(vc.fm_bell(nn, 0.8, 3.01, 3.2, 5.5, 0.5), -0.4 + 0.25 * k), Dt + dt, 0.8)
    # taiko-ish closing toms
    for i, (dt, f) in enumerate(((0.0, 150.0), (0.22, 125.0), (0.44, 105.0))):
        add_at_sec(drums, to_pan(vc.tom(f, 0.42, 550 + i), -0.2 + 0.2 * i), Dt + dt, 0.9 - 0.08 * i)
    add_at_sec(fx, vc.crash(2.0, 2.0, 551), Dt + 0.44, 0.45)
    mix = music * 0.95 + drums * 1.0 + fx * 0.9 + vox * 1.05
    return _tail(mix, T)


# =========================================================================== #
#  FAIL — sad trombone + deflating boing
# =========================================================================== #
def _sad_trombone(note: int, dur: float, vel: float = 1.0, fall: float = 0.0, vib: float = 0.004, seed: int = 1) -> np.ndarray:
    rng = np.random.default_rng(seed)
    rel = 0.08
    n = n_of(dur + rel)
    t = np.arange(n) / SR
    f0 = midi_to_hz(note)
    u = np.clip((t - dur * 0.55) / (dur * 0.45 + rel), 0.0, 1.0)
    f = f0 * (1.0 + (2.0 ** (-0.5 / 12.0) - 1.0) * np.exp(-t * 30.0))
    f = f * (1.0 - 0.006 * np.sin(TWO_PI * 5.2 * t) * np.clip((t - 0.08) / 0.15, 0, 1) * vib / 0.004)
    f = f * (2.0 ** (-fall * (u ** 1.7) / 12.0))
    raw = saw_osc(f * 0.996, n, SR, 0.2) + saw_osc(f * 1.005, n, SR, 0.6) + 0.6 * pulse_osc(f, n, 0.38, SR, 0.4)
    env = env_adsr(n, 0.035, 0.12, 0.72, rel, SR)
    bright = lp(raw, 1500.0, 2)
    bright = peak_eq(bright, 560.0, 3.0, 1.2)
    bright = peak_eq(bright, 1350.0, 3.8, 1.4)
    y = drive(bright * env * 0.55, 1.2)
    # nasal "wah" formant sweep follows the note
    wah = signal.lfilter(*signal.iirpeak(820.0 + 140.0 * np.mean(u), 2.2, fs=SR), raw) * env * 0.35
    y = y + wah
    return fade_edges(np.stack([y, y], axis=1) * (vel * 0.34), 0.002, 0.025)


def build_fail() -> np.ndarray:
    T = 3.4
    music = _new(T); drums = _new(T); fx = _new(T)
    # woodblock ticks / dun
    for i, tt_ in enumerate((0.02, 0.38, 0.72)):
        add_at_sec(fx, vc.woodblock(720.0 + 120.0 * i, 601 + i), tt_, 0.55)
    # tuba "wah" notes
    for i, tt_ in enumerate((0.04, 0.40, 0.74)):
        add_at_sec(music, to_pan(vc.tuba_note((38, 37, 36)[i], 0.28, 0.82), -0.12), tt_, 1.0)
    # sad trombone: A3, G#3, G3, F#3 (held, falls)
    notes = [(0.04, 57, 0.33, 0.0), (0.40, 56, 0.33, 0.0), (0.74, 55, 0.35, 0.2), (1.12, 54, 1.35, 1.6)]
    for i, (tt_, n, d, fall) in enumerate(notes):
        s = _sad_trombone(n, d, 1.0 if i < 3 else 1.08, fall, 0.004 if i == 3 else 0.002, 610 + i)
        add_at_sec(music, s, tt_, 1.15)
        # brass layer on top for body
        b = vc.brass_note(n - 12, d, 0.82 if i < 3 else 0.9, "stab" if i < 3 else "swell", 620 + i)
        add_at_sec(music, b, tt_, 1.0)
    # deflating slide / boing after the trombone
    add_at_sec(fx, vc.boing(0.62, 150.0), 2.42, 0.85)
    add_at_sec(fx, vc.slide_whistle(0.75, 520.0, 170.0, 0.4), 2.05, 0.5)
    add_at_sec(fx, vc.downlifter(1.6, 631), 1.5, 0.42)
    add_at_sec(fx, vc.sub_boom(0.9, 58.0, 30.0, 3.4), 2.78, 0.55)
    # final low "dun"
    add_at_sec(drums, to_pan(vc.tom(85.0, 0.4, 641), 0.0), 2.76, 0.8)
    add_at_sec(drums, vc.woodblock(480.0, 642), 2.78, 0.65)
    # dry comedic cue: only light reverb
    mix = music * 1.0 + drums * 0.95 + fx * 0.95
    # add a warm sub layer under the held trombone
    add_at_sec(mix, vc.bass_note(30, 1.2, 0, 0.55, "sub"), 1.12, 0.7)
    return _tail(mix, T)


# =========================================================================== #
#  TREND — viral moment sparkle (Bb -> C -> F)
# =========================================================================== #
def build_trend() -> np.ndarray:
    T = 2.8
    music = _new(T); drums = _new(T); fx = _new(T); vox = _new(T)
    add_at_sec(fx, vc.riser(0.62, 400.0, 9000.0, True, 701), 0.0, 0.62)
    add_at_sec(fx, vc.reverse_crash(0.85, 702), 0.0, 0.62)
    for st, v in _roll(0.36, 0.045, 0.2, 0.72):
        _snare(drums, st, v * 0.5, clap=False)
    # high chip arpeggio rising through the first beats
    arp_notes = [77, 81, 84, 89, 84, 89, 93, 96, 98, 101]
    for i, n in enumerate(arp_notes):
        tt_ = 0.12 + i * 0.085
        add_at_sec(music, to_pan(vc.chip_lead(n, 0.09, 0.125, 0.7, 0.0), 0.25 if i % 2 else -0.25), tt_, 0.9)
    # chords Bb (0.5), C (0.92), F (1.34)
    Bb = [58, 62, 65, 70, 74]; C = [60, 64, 67, 72, 76]; F = [57, 60, 65, 69, 72, 77]
    h1 = 0.5; h2 = 0.92; h3 = 1.34
    _chord(music, h1, 0.38, Bb[1:], 0.82, 0.95)
    _chord(music, h2, 0.38, C[1:], 0.86, 1.0)
    _chord(music, h3, 1.25, F[1:], 0.95, 1.08)
    _sub_bass(music, h1, 0.33, 34, 0.75)
    _sub_bass(music, h2, 0.33, 36, 0.78)
    _sub_bass(music, h3, 1.1, 41, 0.85)
    # melody: D5 F5 A5 C6 | D6
    for i, (bt, dd, n) in enumerate(((0.0, 0.2, 74), (0.21, 0.2, 77), (0.42, 0.2, 81), (0.63, 0.2, 84), (0.86, 0.3, 86), (1.18, 1.1, 89))):
        tt_ = 0.30 + bt
        if i < 4:
            add_at_sec(music, vc.lead_note(n, dd, 0.86, 1.0, 0.006, 0.2, 710 + i, 1.0), tt_, 0.95)
        else:
            add_at_sec(music, vc.lead_note(n, 1.15, 0.95, 1.05, 0.015, 0.25, 710 + i, 1.0), tt_, 1.05)
        add_at_sec(music, to_pan(vc.chip_lead(n + 12, dd * 0.85, 0.25, 0.78, 0.6), 0.18 if i % 2 else -0.18), tt_, 0.9)
    # final chord at 1.34 s
    _kick(drums, h3, 1.0); _snare(drums, h3, 0.9)
    add_at_sec(drums, vc.crash(1.8, 2.6, 703), h3, 0.9)
    add_at_sec(fx, vc.sub_boom(1.0, 74.0, 34.0, 3.2), h3, 0.75)
    add_at_sec(fx, vc.downlifter(1.2, 704), h3, 0.45)
    for k in range(8):
        _hat(drums, 0.48 + k * 0.1, 0.42 if k % 2 == 0 else 0.34, open_hat=(k == 7), seed=30 + k)
    for bb, tt_ in ((0.12, 0.05), (0.24, 0.10)):
        _kick(drums, 0.5 + bb, 0.7); _snare(drums, 0.5 + bb, 0.7)
    # F major coin jingle + bright bell sparkles
    _jingle(fx, h3 + 0.02, [84, 89, 93, 96], 0.88, 0.085, 0.8)
    for k, (dt, nn) in enumerate(((0.0, 96), (0.22, 101), (0.44, 96), (0.68, 101), (0.95, 105))):
        add_at_sec(fx, to_pan(vc.fm_bell(nn, 0.7, 3.01, 3.0, 6.0, 0.48), -0.4 + 0.2 * k), h3 + dt, 0.85)
    # choir "ahh" on F major
    ch = vc.formant_choir([60, 65, 69, 72, 77], 1.15, "ah", 0.1, 0.35, 0.86, 720)
    add_at_sec(vox, ch, h3, 1.1)
    for n, g in ((69, 0.8), (72, 0.85)):
        add_at_sec(vox, to_pan(vc.vox_chop(n, 0.28, "hey", 0.84, 730 + n), -0.2 if n == 69 else 0.2), h3, 1.0)
    # closing sparkle roll
    for k, tt_ in enumerate((h3 + 0.25, h3 + 0.37, h3 + 0.49, h3 + 0.61)):
        add_at_sec(fx, to_pan(vc.fm_bell(98 + (k % 2) * 3, 0.5, 2.0, 2.4, 7.0, 0.4), 0.3 if k % 2 else -0.3), tt_, 0.8)
    mix = music * 0.95 + drums * 1.0 + fx * 0.9 + vox * 1.1
    return _tail(mix, T)


def build_all(out_dir: Path, verbose: bool = True) -> dict:
    out_dir = Path(out_dir)
    paths = {}
    for name, fn, peak in (("stinger_start", build_start, -1.2), ("stinger_victory", build_victory, -1.1),
                           ("stinger_fail", build_fail, -1.2), ("stinger_trend", build_trend, -1.2)):
        x = fn()
        p = _to_out(name, x, out_dir, peak, 0.10 if name == "stinger_fail" else 0.14)
        info = sf.info(str(p))
        paths[name] = p
        if verbose:
            print(f"[stinger] {p.name}: {info.duration:.2f}s, {info.samplerate} Hz, peak {peak} dBFS", flush=True)
    return paths
