"""Composition + stem renderer for the Stream Breaker main theme.

Track: "STREAM BREAKER (On Air Anthem)"
Tempo: 150 BPM, 4/4, 88 bars (2:20.8), D minor -> E minor final hook -> rewind.

The 13 stems written by this module are loaded into an FL Studio project
(see fl_project.py) where FL Studio 2026 sums the tracks and renders the mix.
"""
from __future__ import annotations

import json
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import soundfile as sf

from .dsp import (
    SR, TWO_PI, midi_to_hz, db_to_lin, lin_to_db, n_of, stereo, to_pan, pan_gains,
    add_into, add_at_sec, fade_edges, env_perc, env_adsr, saw_osc, pulse_osc,
    sine_osc, lp, hp, bp, peak_eq, shelf, resonant, drive, reverb_full,
    stereo_delay, chorus, sidechain_env, make_reverb_ir, normalize_peak,
    rms_db, peak_db, hz_ratio,
)
from . import voices as vc

# --------------------------------------------------------------------------- #
#  Musical constants
# --------------------------------------------------------------------------- #
BPM = 150.0
BEAT = 60.0 / BPM          # 0.4 s
BAR = 4.0 * BEAT           # 1.6 s
BARS = 88
TOTAL_BEATS = BARS * 4     # 352 beats
SONG_SEC = BARS * BAR      # 140.8 s
N = int(round(SONG_SEC * SR))
PPQ = 96

SECTIONS = {
    "intro": (0, 8),
    "verse": (8, 24),
    "hook1": (24, 40),
    "break": (40, 48),
    "hook2": (48, 64),
    "bridge": (64, 72),
    "hook3": (72, 84),
    "rewind": (84, 88),
}

CHORDS = {
    "Dm": [57, 62, 65, 69, 74],
    "Bb": [58, 62, 65, 70, 74],
    "C":  [60, 64, 67, 72, 76],
    "F":  [57, 60, 65, 69, 72],
    "Gm": [55, 58, 62, 67, 70],
    "A":  [57, 61, 64, 69, 73],
    "B7": [59, 63, 66, 69, 71],
}
ROOT_SUB = {"Dm": 38, "Bb": 34, "C": 36, "F": 41, "Gm": 43, "A": 45, "B7": 47}
CHORD_BY_NAME = {k: tuple(v) for k, v in CHORDS.items()}

# (chord, transpose in semitones) for every bar of the song
BARS_CH: list[tuple[str, int]] = []
_plan = [
    ("intro", ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Bb", "C"], 0),
    ("verse", ["Dm", "Bb", "F", "C", "Dm", "Bb", "C", "C",
               "Dm", "Bb", "F", "C", "Bb", "C", "Dm", "Dm"], 0),
    ("hook1", ["Bb", "C", "Dm", "Dm", "Bb", "C", "F", "F",
               "Bb", "C", "Dm", "Dm", "Bb", "C", "F", "C"], 0),
    ("break", ["Bb", "Bb", "C", "C", "Dm", "Dm", "Gm", "A"], 0),
    ("hook2", ["Bb", "C", "Dm", "Dm", "Bb", "C", "F", "F",
               "Bb", "C", "Dm", "Dm", "Bb", "C", "F", "C"], 0),
    ("bridge", ["Dm", "Dm", "Bb", "C", "Dm", "F", "Gm", "B7"], 0),
    ("hook3", ["Bb", "C", "Dm", "Dm", "Bb", "C", "F", "F",
               "Bb", "C", "Dm", "Dm"], 2),
    ("rewind", ["Dm", "Bb", "C", "A"], 0),
]
for _name, _chs, _tr in _plan:
    BARS_CH.extend([(c, _tr) for c in _chs])
assert len(BARS_CH) == BARS

SECTION_OF_BAR = {}
for _name, _chs, _tr in _plan:
    _s = sum(len(x[1]) for x in _plan[: [p[0] for p in _plan].index(_name)])
    for _b in range(_s, _s + len(_chs)):
        SECTION_OF_BAR[_b] = _name


def chord_notes(bar: int, lo: int = 0, hi: int = 5) -> list[int]:
    name, tr = BARS_CH[bar]
    return [n + tr for n in CHORDS[name][lo:hi]]


def chord_root_sub(bar: int) -> int:
    name, tr = BARS_CH[bar]
    return ROOT_SUB[name] + tr


def bar_t(bar: int, beat: float = 0.0) -> float:
    return (bar * 4.0 + beat) * BEAT


def t_idx(bar: int, beat: float = 0.0) -> int:
    return int(round(bar_t(bar, beat) * SR)) % N


def state_of(bar: int) -> str:
    return SECTION_OF_BAR[bar % BARS]


# --------------------------------------------------------------------------- #
#  Themes
# --------------------------------------------------------------------------- #
# Hero hook in D minor, 16 bars.  Each bar: (beat, duration_beats, midi)
HOOK_MELODY: list[list[tuple[float, float, int]]] = [
    [(0.0, .5, 69), (.5, .5, 74), (1.0, .75, 77), (1.75, .25, 76), (2.0, .5, 74), (2.5, .5, 72), (3.0, .5, 74), (3.5, .5, 77)],
    [(0.0, .75, 79), (.75, .25, 76), (1.0, .5, 72), (1.5, .5, 76), (2.0, .5, 79), (2.5, .5, 81), (3.0, .5, 79), (3.5, .5, 76)],
    [(0.0, .75, 81), (.75, .25, 77), (1.0, .5, 74), (1.5, .5, 77), (2.0, .75, 81), (2.75, .25, 84), (3.0, .5, 81), (3.5, .5, 77)],
    [(0.0, .5, 79), (.5, .5, 77), (1.0, .5, 76), (1.5, .5, 74), (2.0, 1.5, 74)],
    [(0.0, .5, 69), (.5, .5, 74), (1.0, .75, 77), (1.75, .25, 79), (2.0, .5, 81), (2.5, .5, 82), (3.0, .5, 81), (3.5, .5, 79)],
    [(0.0, .5, 76), (.5, .5, 79), (1.0, .75, 84), (1.75, .25, 82), (2.0, .5, 81), (2.5, .5, 79), (3.0, .5, 76), (3.5, .5, 79)],
    [(0.0, 1.0, 81), (1.0, .5, 84), (1.5, .5, 81), (2.0, .5, 77), (2.5, .5, 81), (3.0, .5, 84), (3.5, .5, 86)],
    [(0.0, .75, 84), (.75, .25, 81), (1.0, .5, 77), (1.5, .5, 79), (2.0, 1.5, 81)],
    [(0.0, .5, 69), (.5, .5, 74), (1.0, .75, 77), (1.75, .25, 76), (2.0, .5, 74), (2.5, .5, 72), (3.0, .5, 74), (3.5, .5, 77)],
    [(0.0, .75, 79), (.75, .25, 76), (1.0, .5, 72), (1.5, .5, 76), (2.0, .5, 79), (2.5, .5, 81), (3.0, .5, 79), (3.5, .5, 76)],
    [(0.0, .75, 81), (.75, .25, 77), (1.0, .5, 74), (1.5, .5, 77), (2.0, .75, 81), (2.75, .25, 84), (3.0, .5, 81), (3.5, .5, 77)],
    [(0.0, .5, 79), (.5, .5, 77), (1.0, .5, 76), (1.5, .5, 74), (2.0, 1.25, 74)],
    [(0.0, .5, 69), (.5, .5, 74), (1.0, .75, 77), (1.75, .25, 79), (2.0, .5, 81), (2.5, .5, 82), (3.0, .5, 81), (3.5, .5, 79)],
    [(0.0, .5, 76), (.5, .5, 79), (1.0, .75, 84), (1.75, .25, 82), (2.0, .5, 81), (2.5, .5, 79), (3.0, .5, 76), (3.5, .5, 79)],
    [(0.0, 1.0, 81), (1.0, .5, 84), (1.5, .5, 81), (2.0, .5, 77), (2.5, .5, 81), (3.0, .5, 84), (3.5, .5, 86)],
    [(0.0, .75, 84), (.75, .25, 82), (1.0, .5, 81), (1.5, .5, 79), (2.0, .5, 76), (2.5, .5, 79), (3.0, .5, 84), (3.5, .5, 81)],
]

# Light 8-bar verse answer riff (bars 16-23)
VERSE_RIFF: list[list[tuple[float, float, int]]] = [
    [(0.0, .5, 69), (.5, .5, 74), (1.0, .5, 77), (1.5, .5, 76), (2.0, .75, 74), (2.75, .25, 69), (3.0, .5, 72), (3.5, .5, 74)],
    [(0.0, .5, 74), (.5, .5, 77), (1.0, .5, 82), (1.5, .5, 81), (2.0, 1.0, 77), (3.0, .5, 74), (3.5, .5, 77)],
    [(0.0, .5, 72), (.5, .5, 77), (1.0, .5, 81), (1.5, .5, 79), (2.0, .5, 77), (2.5, .5, 76), (3.0, .5, 77), (3.5, .5, 81)],
    [(0.0, .75, 79), (.75, .25, 76), (1.0, .5, 72), (1.5, .5, 74), (2.0, .75, 76), (2.75, .25, 79), (3.0, .5, 76)],
    [(0.0, .5, 69), (.5, .5, 74), (1.0, .5, 77), (1.5, .5, 76), (2.0, .75, 74), (2.75, .25, 69), (3.0, .5, 72), (3.5, .5, 74)],
    [(0.0, .5, 74), (.5, .5, 77), (1.0, .5, 82), (1.5, .5, 84), (2.0, .75, 82), (2.75, .25, 81), (3.0, .5, 77), (3.5, .5, 74)],
    [(0.0, .5, 76), (.5, .5, 79), (1.0, .75, 84), (1.75, .25, 82), (2.0, .5, 81), (2.5, .5, 79), (3.0, .75, 76)],
    [(0.0, .5, 74), (.5, .5, 77), (1.0, .5, 81), (1.5, .5, 79), (2.0, .5, 77), (2.5, .5, 76), (3.0, 1.0, 74)],
]

# Closing motif for the 4-bar rewind (bars 84-87)
REWIND_MELODY: list[list[tuple[float, float, int]]] = [
    [(0.0, .5, 69), (.5, .5, 74), (1.0, .5, 77), (1.5, 1.0, 81), (2.5, .5, 79), (3.0, .5, 77), (3.5, .5, 76)],
    [(0.0, .5, 74), (.5, .5, 77), (1.0, .5, 82), (1.5, 1.0, 81), (2.5, .5, 79), (3.0, 1.0, 77)],
    [(0.0, .5, 76), (.5, .5, 79), (1.0, .75, 84), (1.75, .25, 82), (2.0, .5, 81), (2.5, .5, 79), (3.0, .5, 76), (3.5, .5, 74)],
    [(0.0, .75, 73), (.75, .25, 76), (1.0, .75, 81), (1.75, .25, 79), (2.0, .5, 76), (2.5, .5, 73), (3.0, 1.0, 69)],
]


def phrase_events(start_bar: int, phrase: list[list[tuple[float, float, int]]], transpose: int = 0,
                  vel: float = 1.0, legato: float = 0.90):
    """Yield (abs_bar, beat, dur_beats, midi, vel)."""
    for i, bar_notes in enumerate(phrase):
        for beat, dur, note in bar_notes:
            yield (start_bar + i, beat, dur, note + transpose, vel)


# =========================================================================== #
#  DRUMS
# =========================================================================== #
def build_drums(out_dir: Path | None = None, verbose: bool = True):
    """Render kick / snare / hats / cymbals-perc stems. Returns stems + kick times."""
    rng = np.random.default_rng(101)
    bufs = {k: np.zeros((N, 2), dtype=np.float64) for k in ("kick", "snare", "hats", "perc")}
    kick_times: list[float] = []

    # cached one-shots ------------------------------------------------------
    c_kick = vc.kick(52.0, 172.0, 34.0, 5.2, 0.55, 0.45, 1.9, 1)
    c_kick_soft = vc.kick_soft(47.0, 0.5, 2)
    c_snare = vc.snare(0.30, 190.0, 0.55, 0.9, 3)
    c_snare_ghost = vc.snare(0.16, 205.0, 0.35, 0.7, 33) * 0.55
    c_clap_a = vc.clap(0.36, 4, 1.0)
    c_clap_b = vc.clap(0.36, 44, 1.08)
    c_rim = vc.rimshot(5)
    c_wood = vc.woodblock(1150.0, 6)
    c_ch = [vc.hat_closed(0.085, 70.0, 10 + i, 0.98 + 0.03 * i) for i in range(4)]
    c_oh = [vc.hat_open(0.42, 11.0, 21 + i) for i in range(2)]
    c_shaker = [vc.shaker(0.11, 0.012, 34.0, 31 + i) for i in range(2)]
    c_tamb = [vc.tambourine(0.24, 41 + i) for i in range(2)]
    c_ride = vc.ride(1.0, 15)
    c_crash = [vc.crash(2.2, 2.6, 16 + i) for i in range(2)]
    c_choke = vc.crash_choke(0.38, 18)
    c_toms = [vc.tom(f, 0.36, 19 + i) for i, f in enumerate((165.0, 128.0, 98.0))]
    c_cow = vc.cowbell(545.0, 0.25, 20)
    c_cow_hi = vc.cowbell(690.0, 0.22, 55)

    def K(bar, beat, vel=1.0, style="main", duck=True, off=0.0):
        t = bar_t(bar, beat) + off
        smp = c_kick if style == "main" else c_kick_soft
        add_into(bufs["kick"], smp, int(round(t * SR)) % N, vel * 0.80)
        if duck:
            kick_times.append(t % SONG_SEC)

    def SN(bar, beat, vel=1.0, ghost=False, clap=False, clap_gain=0.85, off=0.0):
        t = bar_t(bar, beat) + off
        smp = c_snare_ghost if ghost else c_snare
        add_into(bufs["snare"], smp, int(round(t * SR)) % N, vel * 0.64)
        if clap and not ghost:
            add_into(bufs["snare"], to_pan(c_clap_a, -0.18), int(round(t * SR)) % N, vel * clap_gain * 0.42)
            add_into(bufs["snare"], to_pan(c_clap_b, 0.22), int(round((t + 0.004) * SR)) % N, vel * clap_gain * 0.38)

    def HAT(bar, beat, vel=0.8, kind="c", pan=0.12, variant=None):
        t = bar_t(bar, beat) + rng.uniform(-0.0022, 0.0022)
        idx = int(variant if variant is not None else rng.integers(0, 4))
        smp = c_ch[idx] if kind == "c" else c_oh[idx % 2]
        add_into(bufs["hats"], to_pan(smp, pan), int(round(t * SR)) % N, vel)

    def SHAKE(bar, beat, vel=0.5, pan=-0.3, variant=0):
        t = bar_t(bar, beat) + rng.uniform(-0.002, 0.002)
        add_into(bufs["hats"], to_pan(c_shaker[variant % 2], pan), int(round(t * SR)) % N, vel)

    def PERC(bar, beat, sample, vel=0.8, pan=0.0, off=0.0):
        t = bar_t(bar, beat) + off
        s = sample if sample.ndim == 2 else to_pan(sample, pan)
        add_into(bufs["perc"], s, int(round(t * SR)) % N, vel)

    def CRASH(bar, beat, vel=1.0, variant=0, choke=False):
        smp = c_choke if choke else c_crash[variant % 2]
        add_into(bufs["perc"], smp, t_idx(bar, beat), vel)
        if choke:
            pass

    def HAT16(bar, pattern=(0.9, 0.45, 0.62, 0.4), open_vel=0.0, pan_alt=True, swing=0.0):
        for s in range(16):
            beat = s * 0.25 + (swing if s % 2 == 1 else 0.0)
            v = pattern[s % len(pattern)]
            HAT(bar, beat, v, "c", pan=(0.14 if (s % 2 == 0 or not pan_alt) else -0.12))

    def TOM_FILL(bar, start_beat=3.0, step=0.25, pattern=(0, 1, 2, 1, 0, 2), vel=0.85):
        for i, ti in enumerate(pattern):
            beat = start_beat + i * step
            if beat >= 4.0:
                break
            PERC(bar, beat, c_toms[ti], vel * (0.8 + 0.05 * i), pan=(-0.45 + 0.45 * ti))

    def SNARE_ROLL(bar, start_beat, end_beat, v0=0.25, v1=0.95, div=4, step=0.25):
        n_steps = int(round((end_beat - start_beat) / step))
        for i in range(n_steps):
            u = i / max(1, n_steps - 1)
            beat = start_beat + i * step
            SN(bar, beat, v0 + (v1 - v0) * (u ** 1.5), ghost=(div >= 4 and i % 2 == 0 and u < 0.75))
            if div >= 4 and u > 0.45:
                # 32nd-note second layer for the last part of the roll
                SN(bar, beat + step * 0.5, (v0 + (v1 - v0) * u) * 0.55, ghost=True)

    # ===================================================================== #
    #  INTRO (bars 0-7)
    # ===================================================================== #
    for b in (0, 1):
        K(b, 0.0, 0.62, "soft")
        K(b, 2.0, 0.55, "soft")
        SN(b, 1.0, 0.38, ghost=True)
        SN(b, 2.0, 0.55, clap=True, clap_gain=0.35)
        for s, beat in enumerate((0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5)):
            HAT(b, beat + 0.5, 0.38 + 0.08 * (s % 2), "c", pan=0.15)
        PERC(b, 0.0, c_wood, 0.55, -0.3)
        PERC(b, 2.5, c_wood, 0.45, 0.3)
    for b in (2, 3):
        for beat in range(4):
            K(b, beat, 0.7, "soft")
        SN(b, 1.0, 0.5, clap=True, clap_gain=0.4)
        SN(b, 3.0, 0.55, clap=True, clap_gain=0.45)
        HAT16(b, (0.55, 0.3, 0.4, 0.28))
        for beat in (0.5, 1.5, 2.5, 3.5):
            HAT(b, beat, 0.35, "o", pan=-0.1)
        PERC(b, 0.5, c_wood, 0.4, 0.35)
    for b in range(4, 8):
        for beat in range(4):
            K(b, beat, 0.82 if beat in (0, 2) else 0.75, "main")
        SN(b, 1.0, 0.8, clap=True, clap_gain=0.7)
        SN(b, 3.0, 0.85, clap=True, clap_gain=0.75)
        HAT16(b, (0.72, 0.38, 0.52, 0.34), swing=0.0)
        for beat in (0.5, 1.5, 2.5, 3.5):
            HAT(b, beat, 0.5, "o", pan=-0.15)
        if b >= 6:
            for beat in (0.0, 1.0, 2.0, 3.0):
                PERC(b, beat, c_ride, 0.34, -0.25)
            for beat in (0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5):
                SHAKE(b, beat, 0.28, pan=-0.3, variant=(int(beat * 2) % 2))
        if b == 7:
            SNARE_ROLL(7, 3.0, 4.0, 0.2, 0.62, 2, 0.25)
            TOM_FILL(7, 3.5, 0.125, (1, 1, 2), 0.5)
        if b == 5:
            SN(b, 3.75, 0.4, ghost=True)
    CRASH(4, 0.0, 0.55, 0)
    CRASH(0, 0.0, 0.45, 1, choke=True)

    # ===================================================================== #
    #  VERSE (bars 8-23)
    # ===================================================================== #
    for b in range(8, 24):
        second = b >= 16
        for beat in range(4):
            K(b, beat, 0.92 if beat in (0, 2) else 0.86, "main")
        if second and b % 2 == 0:
            K(b, 2.75, 0.5, "main", duck=False)
        SN(b, 1.0, 0.9, clap=True, clap_gain=0.82)
        SN(b, 3.0, 0.92, clap=True, clap_gain=0.85)
        if second:
            SN(b, 3.75, 0.38, ghost=True)
            if b % 4 == 3:
                SN(b, 1.75, 0.32, ghost=True)
        HAT16(b, (0.82, 0.4, 0.58, 0.36))
        for beat in (0.5, 1.5, 2.5, 3.5):
            HAT(b, beat, 0.5 if not second else 0.58, "o", pan=-0.16)
        if second:
            for s in range(16):
                SHAKE(b, s * 0.25, 0.30 if s % 4 else 0.4, pan=-0.32, variant=s % 2)
            for beat in (0.5, 1.5, 2.5, 3.5):
                PERC(b, beat, c_tamb[s%2], 0.40, 0.36)
            for beat in (0.0, 1.0, 2.0, 3.0):
                PERC(b, beat, c_ride, 0.26, -0.28)
            PERC(b, 1.5, c_cow, 0.42, 0.3)
            PERC(b, 3.5, c_cow_hi, 0.36, 0.25)
        if b == 15:
            TOM_FILL(15, 3.25, 0.125, (0, 1, 2), 0.62)
            SNARE_ROLL(15, 3.0, 4.0, 0.22, 0.6, 2, 0.25)
    CRASH(8, 0.0, 0.85, 0)
    CRASH(16, 0.0, 0.65, 1)
    # big fill into Hook 1 (bar 23)
    SNARE_ROLL(23, 2.0, 4.0, 0.22, 0.98, 4, 0.125)
    TOM_FILL(23, 3.0, 0.125, (0, 0, 1, 1, 2, 2, 1, 2), 0.9)
    CRASH(23, 3.5, 0.55, 1, choke=True)

    # ===================================================================== #
    #  HOOK helpers
    # ===================================================================== #
    def hook_bar(b, energy=1.0, second_half=False, final=False):
        # kick: four on the floor + a little push before beat 3
        for beat in range(4):
            K(b, beat, (0.98 if beat in (0, 2) else 0.92) * energy, "main")
        K(b, 2.75, 0.52 * energy, "main", duck=False)
        SN(b, 1.0, 0.97 * energy, clap=True, clap_gain=0.95)
        SN(b, 3.0, 0.98 * energy, clap=True, clap_gain=0.95)
        if second_half or final:
            SN(b, 1.75, 0.36 * energy, ghost=True)
            SN(b, 3.75, 0.4 * energy, ghost=True)
            if b % 2 == 1:
                SN(b, 2.75, 0.3 * energy, ghost=True)
        HAT16(b, (0.9, 0.46, 0.66, 0.42))
        for beat in (0.5, 1.5, 2.5, 3.5):
            HAT(b, beat, 0.72 * energy, "o", pan=-0.18)
        for beat in (0.0, 1.0, 2.0, 3.0):
            PERC(b, beat, c_ride, 0.38 * energy, -0.3)
        for s in range(16):
            SHAKE(b, s * 0.25, (0.34 if s % 4 else 0.46) * energy, pan=-0.34, variant=s % 2)
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            PERC(b, beat, c_tamb[i % 2], 0.46 * energy, 0.38)
        # cowbell "clonk" on the off-beat 8ths in alternate bars
        PERC(b, 1.5, c_cow, 0.42 * energy, 0.3)
        PERC(b, 3.5, c_cow_hi, 0.38 * energy, 0.24)
        if second_half:
            PERC(b, 0.75, c_cow_hi, 0.28 * energy, -0.25)
            PERC(b, 2.75, c_cow, 0.26 * energy, -0.2)
        if final:
            for beat in (0.25, 0.75, 1.25, 1.75, 2.25, 2.75, 3.25, 3.75):
                SHAKE(b, beat, 0.24, pan=0.32, variant=1)

    # ===================================================================== #
    #  HOOK 1 (bars 24-39)
    # ===================================================================== #
    for b in range(24, 40):
        hook_bar(b, energy=1.0, second_half=(b >= 32), final=False)
    CRASH(24, 0.0, 1.0, 0)
    CRASH(24, 0.0, 0.55, 1, choke=True)
    CRASH(32, 0.0, 0.95, 1)
    CRASH(36, 0.0, 0.5, 0, choke=True)
    TOM_FILL(31, 3.0, 0.125, (0, 1, 2, 0, 1, 2, 2, 2), 0.9)
    SNARE_ROLL(31, 3.5, 4.0, 0.35, 0.75, 2, 0.25)
    # fill into the break (bar 39): stop the groove for the last 2 beats
    SNARE_ROLL(39, 2.0, 4.0, 0.25, 0.95, 4, 0.125)
    TOM_FILL(39, 3.0, 0.125, (0, 1, 2, 1, 0, 1, 2, 2), 0.95)

    # ===================================================================== #
    #  BREAK (bars 40-47)
    # ===================================================================== #
    for b in range(40, 44):
        # half-time, broken-beat groove
        K(b, 0.0, 0.88, "main")
        K(b, 2.25, 0.62, "soft")
        K(b, 2.75, 0.55, "main", duck=False)
        SN(b, 2.0, 0.88, clap=True, clap_gain=0.8)
        SN(b, 3.75, 0.35, ghost=True)
        PERC(b, 0.0, c_rim, 0.55, 0.3)
        PERC(b, 1.5, c_wood, 0.45, -0.35)
        PERC(b, 3.0, c_rim, 0.42, -0.25)
        for beat in (0.0, 1.0, 2.5, 3.5):
            HAT(b, beat, 0.55, "c", pan=0.15)
        HAT(b, 1.5, 0.48, "o", pan=-0.15)
        HAT16(b, (0.28, 0.16, 0.22, 0.14), swing=0.045)
        for s in range(0, 16, 2):
            SHAKE(b, s * 0.25 + 0.02, 0.28, pan=-0.32, variant=(s // 2) % 2)
        PERC(b, 0.0, c_ride, 0.45, -0.28)
        PERC(b, 2.0, c_cow, 0.36, 0.28)
    CRASH(40, 0.0, 0.72, 1)
    # build back up in bars 44-47
    for b in range(44, 48):
        if b < 46:
            for beat in range(4):
                K(b, beat, 0.78 + 0.05 * (b - 44), "main" if beat in (0, 2) else "soft")
            SN(b, 1.0, 0.72, clap=True, clap_gain=0.7)
            SN(b, 3.0, 0.78, clap=True, clap_gain=0.72)
            HAT16(b, (0.6, 0.3, 0.42, 0.28))
            for beat in (0.5, 1.5, 2.5, 3.5):
                HAT(b, beat, 0.42, "o", pan=-0.15)
            for s in range(0, 16, 2):
                SHAKE(b, s * 0.25, 0.28, pan=-0.3, variant=s % 2)
            PERC(b, 1.5, c_cow, 0.34, 0.28)
            PERC(b, 3.5, c_cow_hi, 0.34, 0.25)
        else:
            # 46-47: four-on-floor + accelerating snare roll
            for beat in range(4):
                K(b, beat, 0.92, "main")
            K(b, 2.75, 0.46, "main", duck=False)
            if b == 46:
                SN(b, 1.0, 0.86, clap=True, clap_gain=0.85)
                SN(b, 3.0, 0.88, clap=True, clap_gain=0.88)
                HAT16(b, (0.78, 0.4, 0.56, 0.36))
                for beat in (0.5, 1.5, 2.5, 3.5):
                    HAT(b, beat, 0.55, "o", pan=-0.15)
            SNARE_ROLL(b, 0.0 if b == 46 else 0.0, 4.0, 0.28 if b == 46 else 0.4, 1.0, 4 if b == 47 else 2, 0.125 if b == 47 else 0.25)
            if b == 46:
                SNARE_ROLL(46, 2.0, 4.0, 0.2, 0.55, 4, 0.25)
        if b == 45:
            SNARE_ROLL(45, 3.0, 4.0, 0.2, 0.5, 2, 0.25)
    CRASH(48, 0.0, 1.0, 1)
    TOM_FILL(47, 3.0, 0.125, (0, 1, 2, 2, 1, 2, 2, 2), 0.95)

    # ===================================================================== #
    #  HOOK 2 (bars 48-63)
    # ===================================================================== #
    for b in range(48, 64):
        hook_bar(b, energy=1.04, second_half=(b >= 56), final=(b >= 56))
    CRASH(48, 0.0, 1.0, 0)
    CRASH(48, 0.0, 0.5, 1, choke=True)
    CRASH(56, 0.0, 1.0, 1)
    CRASH(60, 0.0, 0.55, 0, choke=True)
    TOM_FILL(55, 3.0, 0.125, (0, 1, 2, 0, 1, 2, 2, 2), 0.92)
    SNARE_ROLL(55, 3.5, 4.0, 0.32, 0.8, 2, 0.25)
    SNARE_ROLL(63, 2.0, 4.0, 0.25, 0.94, 4, 0.125)
    TOM_FILL(63, 3.0, 0.125, (0, 1, 2, 1, 0, 1, 2, 2), 0.95)

    # ===================================================================== #
    #  BRIDGE (bars 64-71) - funky breakbeat then build
    # ===================================================================== #
    for b in range(64, 68):
        # broken beat: 0, 1.5, 2.5 (kick), snare 1 & 3 with ghost notes
        K(b, 0.0, 0.95, "main")
        K(b, 1.5, 0.72, "main", duck=False)
        K(b, 2.5, 0.86, "main")
        K(b, 3.25, 0.5, "soft", duck=False)
        SN(b, 1.0, 0.92, clap=True, clap_gain=0.85)
        SN(b, 3.0, 0.95, clap=True, clap_gain=0.88)
        SN(b, 1.75, 0.34, ghost=True)
        SN(b, 2.75, 0.34, ghost=True)
        SN(b, 3.75, 0.42, ghost=True)
        # swung hats
        for s in range(16):
            swing = 0.055 if s % 2 == 1 else 0.0
            beat = s * 0.25 + swing
            HAT(b, beat, (0.82, 0.35, 0.56, 0.34)[s % 4], "c", pan=(0.15 if s % 2 == 0 else -0.12))
        HAT(b, 0.5, 0.52, "o", pan=-0.16)
        HAT(b, 2.0, 0.42, "o", pan=-0.16)
        HAT(b, 3.25, 0.36, "o", pan=0.12)
        for s in range(0, 16, 2):
            SHAKE(b, s * 0.25 + (0.04 if s % 4 == 2 else 0.0), 0.32, pan=-0.32, variant=s % 2)
        PERC(b, 0.0, c_ride, 0.42, -0.28)
        PERC(b, 1.5, c_ride, 0.32, -0.28)
        PERC(b, 1.5, c_cow, 0.42, 0.3)
        PERC(b, 3.5, c_cow_hi, 0.38, 0.24)
    CRASH(64, 0.0, 0.95, 0)
    for b in range(68, 72):
        for beat in range(4):
            K(b, beat, 0.9 + 0.02 * (b - 68), "main")
        K(b, 2.75, 0.46, "main", duck=False)
        SN(b, 1.0, 0.9, clap=True, clap_gain=0.85)
        SN(b, 3.0, 0.92, clap=True, clap_gain=0.88)
        if b >= 69:
            SN(b, 1.75, 0.34, ghost=True)
            SN(b, 3.75, 0.36, ghost=True)
        HAT16(b, (0.84, 0.42, 0.6, 0.38))
        for beat in (0.5, 1.5, 2.5, 3.5):
            HAT(b, beat, 0.56, "o", pan=-0.16)
        for s in range(0, 16, 2):
            SHAKE(b, s * 0.25, 0.28, pan=-0.32, variant=s % 2)
        PERC(b, 0.0, c_ride, 0.34, -0.28)
        PERC(b, 2.0, c_ride, 0.3, -0.28)
        PERC(b, 1.5, c_cow, 0.36, 0.3)
    CRASH(68, 0.0, 0.65, 1)
    SNARE_ROLL(70, 2.0, 4.0, 0.22, 0.72, 4, 0.125)
    SNARE_ROLL(71, 0.0, 4.0, 0.3, 1.0, 4, 0.125)
    TOM_FILL(71, 3.0, 0.125, (0, 1, 2, 2, 1, 2, 2, 2), 0.95)

    # ===================================================================== #
    #  HOOK 3 (bars 72-83) - final, everything on 11
    # ===================================================================== #
    for b in range(72, 84):
        hook_bar(b, energy=1.06, second_half=(b >= 76), final=True)
    CRASH(72, 0.0, 1.0, 1)
    CRASH(72, 0.0, 0.55, 0, choke=True)
    CRASH(76, 0.0, 0.92, 0)
    CRASH(80, 0.0, 1.0, 1)
    CRASH(80, 0.0, 0.5, 0, choke=True)
    TOM_FILL(75, 3.0, 0.125, (0, 1, 2, 0, 1, 2, 2, 2), 0.92)
    SNARE_ROLL(75, 3.5, 4.0, 0.32, 0.8, 2, 0.25)
    TOM_FILL(79, 3.0, 0.125, (0, 1, 2, 0, 1, 2, 2, 2), 0.94)
    SNARE_ROLL(79, 3.5, 4.0, 0.34, 0.82, 2, 0.25)
    # final fill (bar 83)
    SNARE_ROLL(83, 1.0, 4.0, 0.22, 1.0, 4, 0.125)
    TOM_FILL(83, 2.0, 0.125, (0, 1, 2, 0, 1, 2, 2, 2, 0, 1, 2, 2, 1, 2, 2, 2), 0.98)

    # ===================================================================== #
    #  REWIND (bars 84-87) - strut back down to the top of the loop
    # ===================================================================== #
    for b in (84, 85):
        for beat in range(4):
            K(b, beat, 0.94 if beat in (0, 2) else 0.88, "main")
        SN(b, 1.0, 0.92, clap=True, clap_gain=0.88)
        SN(b, 3.0, 0.94, clap=True, clap_gain=0.9)
        SN(b, 3.75, 0.38, ghost=True)
        HAT16(b, (0.85, 0.42, 0.6, 0.38))
        for beat in (0.5, 1.5, 2.5, 3.5):
            HAT(b, beat, 0.58, "o", pan=-0.16)
        for s in range(0, 16, 2):
            SHAKE(b, s * 0.25, 0.3, pan=-0.32, variant=s % 2)
        PERC(b, 0.0, c_ride, 0.35, -0.28)
        PERC(b, 2.0, c_ride, 0.32, -0.28)
        PERC(b, 1.5, c_cow, 0.4, 0.3)
        PERC(b, 3.5, c_cow_hi, 0.36, 0.24)
    CRASH(84, 0.0, 0.95, 0)
    CRASH(84, 0.0, 0.45, 1, choke=True)
    for beat in range(4):
        K(86, beat, 0.88, "main")
    SN(86, 1.0, 0.88, clap=True, clap_gain=0.82)
    SN(86, 3.0, 0.9, clap=True, clap_gain=0.85)
    HAT16(86, (0.82, 0.4, 0.58, 0.36))
    for beat in (0.5, 1.5, 2.5, 3.5):
        HAT(86, beat, 0.52, "o", pan=-0.16)
    SNARE_ROLL(86, 2.0, 4.0, 0.22, 0.86, 4, 0.125)
    # bar 87: rolling fill back into bar 0
    for beat in range(4):
        K(87, beat, 0.9, "main")
    SN(87, 1.0, 0.9, clap=True, clap_gain=0.85)
    SNARE_ROLL(87, 0.0, 4.0, 0.35, 1.0, 4, 0.125)
    TOM_FILL(87, 2.0, 0.125, (0, 1, 2, 0, 1, 2, 2, 2, 0, 1, 2, 2, 1, 2, 2, 2), 0.98)
    for beat in (0.5, 1.5, 2.5):
        HAT(87, beat, 0.4, "c", pan=0.15)

    # ---------------------------------------------------------------------- #
    #  Stem polish (light bus processing, still pre-master)
    # ---------------------------------------------------------------------- #
    bufs["kick"] = drive(bufs["kick"] * 1.04, 1.15)
    # snare / clap bus: tighten lows, add air
    bufs["snare"] = hp(bufs["snare"], 95.0, 2)
    bufs["snare"] = drive(bufs["snare"] * 1.05, 1.18)
    bufs["snare"] = shelf(bufs["snare"], 5200.0, 2.0, True)
    bufs["hats"] = hp(bufs["hats"], 320.0, 2)
    bufs["hats"] = shelf(bufs["hats"], 7200.0, 2.0, True)
    bufs["perc"] = hp(bufs["perc"], 130.0, 2)
    bufs["perc"] = shelf(bufs["perc"], 6500.0, 1.5, True)
    # tame peaks gently
    for k in bufs:
        bufs[k] = np.tanh(bufs[k] * 1.1) / 1.1
    return bufs, kick_times


# =========================================================================== #
#  BASS
# =========================================================================== #
FUNK_A = [(0, 1.5, 0, 1.0, True), (3, 0.5, 0, 0.55, False), (6, 0.75, 12, 0.82, False),
          (8, 0.9, 0, 0.9, False), (10, 0.5, 7, 0.75, False), (11, 0.5, 0, 0.65, False),
          (14, 1.0, 12, 0.86, True), (15, 0.5, 10, 0.6, False)]
FUNK_B = [(0, 1.25, 0, 1.0, True), (2, 0.5, 0, 0.6, False), (3, 0.5, 12, 0.7, False),
          (6, 0.5, 7, 0.8, False), (8, 1.0, 0, 0.9, False), (10, 0.5, 12, 0.8, False),
          (11, 0.5, 0, 0.65, False), (13, 0.5, 7, 0.65, False), (14, 1.0, 12, 0.86, True),
          (15, 0.5, 7, 0.65, False)]
FUNK_TURN = [(0, 1.0, 0, 1.0, True), (2, 0.5, 0, 0.55, False), (3, 0.5, 12, 0.68, False),
             (4, 0.5, 0, 0.6, False), (6, 0.75, 7, 0.76, False), (8, 0.75, 0, 0.86, False),
             (9, 0.5, 12, 0.66, False), (10, 0.5, 7, 0.66, False), (11, 0.5, 0, 0.56, False),
             (12, 0.75, 12, 0.78, False), (14, 0.5, 10, 0.68, False), (15, 0.5, 12, 0.85, True)]
DRIVE_A = [(0, 0.5, 0, 1.0, True), (1, 0.25, 0, 0.45, False), (2, 0.5, 0, 0.9, False), (3, 0.25, 12, 0.55, False),
           (4, 0.5, 0, 0.92, False), (5, 0.25, 0, 0.45, False), (6, 0.5, 0, 0.9, False), (7, 0.25, 12, 0.6, False),
           (8, 0.5, 0, 1.0, True), (9, 0.25, 0, 0.45, False), (10, 0.5, 0, 0.9, False), (11, 0.25, 12, 0.55, False),
           (12, 0.5, 0, 0.92, False), (13, 0.25, 0, 0.45, False), (14, 0.5, 7, 0.9, False), (15, 0.25, 12, 0.65, False)]
DRIVE_B = [(0, 0.5, 0, 1.0, True), (1, 0.25, 0, 0.45, False), (2, 0.5, 0, 0.9, False), (3, 0.25, 12, 0.58, False),
           (4, 0.5, 0, 0.92, False), (5, 0.25, 0, 0.45, False), (6, 0.5, 12, 0.86, False), (7, 0.25, 7, 0.55, False),
           (8, 0.5, 0, 1.0, True), (9, 0.25, 0, 0.45, False), (10, 0.5, 0, 0.9, False), (11, 0.25, 12, 0.58, False),
           (12, 0.45, 0, 0.95, False), (13, 0.25, 7, 0.5, False), (14, 0.5, 12, 0.9, True), (15, 0.25, 12, 0.68, False)]
ACID_1 = [(i, 0.92, off, vel, acc) for i, (off, vel, acc) in enumerate([
    (0, 1.0, True), (0, 0.65, False), (12, 0.78, False), (0, 0.8, True),
    (7, 0.7, False), (10, 0.72, False), (0, 0.85, True), (12, 0.76, False),
    (0, 0.95, True), (7, 0.68, False), (0, 0.78, False), (12, 0.82, True),
    (10, 0.7, False), (7, 0.7, False), (12, 0.8, True), (0, 0.74, False),
])]


def build_bass(kick_times: list[float], verbose: bool = True) -> np.ndarray:
    buf = np.zeros((N, 2), dtype=np.float64)

    def B(bar: int, step: float, dur_steps: float, semitone: int, vel: float = 1.0,
          accent: bool = False, style: str = "funk", gap: float = 0.014, slide: int | None = None):
        beat = step * 0.25
        dur_s = max(0.045, dur_steps * 0.25 * BEAT - gap)
        root = chord_root_sub(bar)
        sig = vc.bass_note(root, dur_s, semitone, vel, style, accent, slide)
        add_into(buf, sig, t_idx(bar, beat), 1.0)

    def play(bar: int, pattern, style="funk", vscale=1.0, trans=0):
        for step, dur_steps, semi, vel, acc in pattern:
            B(bar, step, dur_steps, semi + trans, vel * vscale, acc, style)

    # ---------------- intro (0-7)
    for b in (0, 1):
        B(b, 0, 14, 0, 0.9, False, "sub", gap=0.05)
        B(b, 6, 1.25, 12, 0.5, False, "funk")
        if b == 1:
            B(b, 14, 0.75, 7, 0.5, False, "funk")
    sparse = [(0, 1.2, 0, 0.9, True), (4, 0.5, 12, 0.65, False), (6, 0.75, 7, 0.7, False),
              (8, 1.0, 0, 0.85, False), (12, 0.75, 12, 0.75, False), (14, 0.75, 7, 0.65, False),
              (15, 0.5, 0, 0.55, False)]
    for b in (2, 3):
        play(b, sparse, "funk", 0.88)
    for b in range(4, 8):
        play(b, FUNK_A if b % 2 == 0 else FUNK_B, "funk", 0.88)
        B(b, 0, 12, 0, 0.35, False, "sub", gap=0.05)

    # ---------------- verse (8-23)
    for b in range(8, 24):
        pat = FUNK_TURN if b in (15, 23) else (FUNK_A if b % 2 == 0 else FUNK_B)
        vs = 0.95 if b < 16 else 1.04
        play(b, pat, "funk", vs)
        # continuous sub underneath the funky mid-bass
        B(b, 0, 15, 0, 0.36 if b < 16 else 0.42, False, "sub", gap=0.04)
    # breath before Hook 1: slide pickup
    B(23, 15, 0.75, 12, 0.9, True, "drive")

    # ---------------- hook helper
    def hook_bass(b: int, energy: float = 1.0, variant_b: bool = False, extra_sub: float = 0.42):
        pat = DRIVE_B if variant_b else DRIVE_A
        play(b, pat, "drive", energy)
        B(b, 0, 15, 0, extra_sub * energy, False, "sub", gap=0.04)

    # hook 1 (24-39)
    for b in range(24, 40):
        hook_bass(b, 1.0, variant_b=(b % 4 == 3), extra_sub=0.40)
    B(39, 14, 1.5, 12, 0.9, True, "drive")
    # hook 2 (48-63)
    for b in range(48, 64):
        hook_bass(b, 1.05, variant_b=(b % 4 == 3), extra_sub=0.40)
    B(63, 14, 1.5, 12, 0.95, True, "drive")

    # ---------------- break (40-47)
    for b in range(40, 44):
        B(b, 0, 9.5, 0, 0.95, False, "sub", gap=0.05)
        B(b, 10, 5.5, 0, 0.85, False, "sub", gap=0.05)
        B(b, 4, 0.9, 0, 0.62, False, "funk")
        B(b, 10, 0.75, 12, 0.56, False, "funk")
        B(b, 14, 0.75, 7, 0.5, False, "funk")
    build_44 = [(0, 1.5, 0, 0.9, True), (6, 0.75, 0, 0.66, False), (8, 1.0, 0, 0.82, False),
                (10, 0.5, 7, 0.66, False), (12, 0.5, 12, 0.72, False), (14, 1.0, 0, 0.82, False)]
    for b in (44, 45):
        play(b, build_44, "drive", 0.86 + 0.05 * (b - 44))
    for b in (46, 47):
        for s in range(0, 16, 2):
            semi = 12 if (s // 2) % 2 == 1 else 0
            v = 0.82 + 0.03 * (s / 2) + (0.08 if b == 47 else 0.0)
            B(b, s, 0.5, semi, min(1.05, v), s in (0, 8), "drive")
        # 16th-note push in the second half of bar 47
        if b == 47:
            for k, s in enumerate(range(8, 16)):
                semi = [0, 0, 7, 7, 12, 12, 12, 12][k]
                B(b, s, 0.28, semi, 0.72 + 0.04 * k, k >= 6, "drive", gap=0.005)

    # ---------------- bridge (64-71): acid breakbeat -> build
    for b in range(64, 68):
        play(b, ACID_1, "acid", 1.0)
        B(b, 0, 14, 0, 0.42, False, "sub", gap=0.04)
    for b in range(68, 71):
        hook_bass(b, 0.98, variant_b=(b % 2 == 1), extra_sub=0.38)
    run_71 = [(i, 0.32, off, 0.82 + 0.015 * i, i % 4 == 0) for i, off in enumerate(
        [0, 0, 0, 7, 0, 7, 0, 12, 0, 0, 7, 7, 12, 12, 12, 12])]
    play(71, run_71, "drive", 1.02)
    B(71, 14, 1.2, 24, 0.95, True, "drive")

    # ---------------- hook 3 (72-83), up a whole tone
    for b in range(72, 84):
        hook_bass(b, 1.06, variant_b=(b % 4 == 3), extra_sub=0.42)
    B(83, 14, 1.5, 12, 0.95, True, "drive")

    # ---------------- rewind (84-87)
    play(84, FUNK_B, "funk", 1.05)
    B(84, 0, 15, 0, 0.42, False, "sub", gap=0.04)
    play(85, FUNK_A, "funk", 1.05)
    B(85, 0, 15, 0, 0.42, False, "sub", gap=0.04)
    play(86, FUNK_B, "funk", 1.03)
    B(86, 0, 15, 0, 0.42, False, "sub", gap=0.04)
    for s in range(0, 12, 2):
        B(87, s, 0.5, 0, 0.92, s in (0, 8), "drive")
    # A major pickup run on the last beat: A - C# - E - A
    for k, (s, semi) in enumerate(((12, 0), (13, 4), (14, 7), (15, 12))):
        B(87, s, 0.26, semi, 0.84 + 0.04 * k, k >= 2, "drive", gap=0.004)

    # sidechain + polish
    duck = sidechain_env(N, kick_times, depth=0.24, tau=0.10)
    buf *= duck[:, None]
    buf = hp(buf, 28.0, 2)
    buf = drive(buf * 1.03, 1.10)
    return buf


# =========================================================================== #
#  CHORDS (supersaw pads, pluck stabs, Karplus-Strong funk guitar)
# =========================================================================== #
def _ks_strum(notes: list[int], dur: float, vel: float, pan: float, seed: int,
              damp: float = 0.56, decay: float = 0.978, strum: float = 0.006) -> np.ndarray:
    """Double-tracked style KS strum of a few chord tones."""
    total = n_of(dur + strum * len(notes) + 0.02)
    out = np.zeros((total, 2))
    for k, note in enumerate(notes):
        s = vc.ks_pluck(midi_to_hz(note), dur + 0.02, damp, decay, vel, seed + k * 13)
        off = int(k * strum * SR)
        add_into(out, to_pan(s, pan), off, 1.0, wrap=False)
    return out


def build_chords(kick_times: list[float], verbose: bool = True) -> np.ndarray:
    pad = np.zeros((N, 2), dtype=np.float64)
    plk = np.zeros((N, 2), dtype=np.float64)
    gtr = np.zeros((N, 2), dtype=np.float64)

    def PAD(bar, beat, dur_beats, notes, lo, hi, vel, attack=0.04, decay=0.25, sustain=0.84,
            release=0.22, env_amt=0.62, voices=5, detune=13.0, width=1.0, seed=1, buf=None):
        sig = vc.supersaw_chord(notes, dur_beats * BEAT - 0.015, attack, decay, sustain, release,
                                lo, hi, env_amt, voices, detune, vel, seed, width)
        add_into(pad if buf is None else buf, sig, t_idx(bar, beat), 1.0)

    def PLK(bar, beat, dur_beats, notes, cutoff, vel, decay=12.0, pulse=0.35, seed=1, buf=None):
        sig = vc.pluck_chord(notes, max(0.05, dur_beats * BEAT - 0.012), cutoff, decay, vel, seed, pulse)
        add_into(plk if buf is None else buf, sig, t_idx(bar, beat), 1.0)

    def STRUM(bar, beat, notes, dur_beats, vel, pan_l=-0.42, pan_r=0.42, seed=1, damp=0.56, decay=0.978, buf=None):
        dur = dur_beats * BEAT
        a = _ks_strum(notes, dur, vel, pan_l, seed, damp, decay)
        b = _ks_strum(notes, dur, vel * 0.9, pan_r, seed + 101, damp, decay, 0.008)
        t0 = int(round(bar_t(bar, beat) * SR))
        add_into(gtr if buf is None else buf, a, t0, 1.0)
        add_into(gtr if buf is None else buf, b, t0 + 96, 1.0)

    # ---------------- pads through the whole song
    for b in range(0, 8):
        notes = chord_notes(b, 0, 4)
        PAD(b, 0.0, 4.0, notes, 680.0 + 70.0 * b, 1650.0 + 230.0 * b, 0.66 + 0.045 * b,
            attack=0.10, decay=0.35, sustain=0.9, release=0.32, env_amt=0.52, voices=5, detune=14, width=0.95, seed=10 + b)
    for b in range(8, 24):
        notes = chord_notes(b, 0, 4)
        second = b >= 16
        PAD(b, 0.0, 4.0, notes, 1080.0 + (80 if second else 0), 2850.0 + (350 if second else 0),
            0.72 + (0.06 if second else 0), attack=0.032, decay=0.24, sustain=0.83, release=0.2,
            env_amt=0.62, voices=5, detune=13, width=1.0, seed=20 + b)
    for b in range(24, 40):
        notes = chord_notes(b, 0, 4)
        second = b >= 32
        PAD(b, 0.0, 4.0, notes, 1500.0 + (120 if second else 0), 5150.0 + (450 if second else 0),
            0.9 + (0.06 if second else 0), attack=0.022, decay=0.22, sustain=0.86, release=0.17,
            env_amt=0.74, voices=7, detune=16, width=1.06, seed=30 + b)
    for b in range(40, 44):
        notes = chord_notes(b, 0, 4)
        PAD(b, 0.0, 4.0, notes, 820.0, 2150.0, 0.76, attack=0.10, decay=0.4, sustain=0.92,
            release=0.38, env_amt=0.5, voices=5, detune=14, width=1.05, seed=40 + b)
    for b in (44, 45):
        notes = chord_notes(b, 0, 4)
        PAD(b, 0.0, 4.0, notes, 1000.0, 2850.0 + 300 * (b - 44), 0.8, attack=0.05, decay=0.3,
            sustain=0.9, release=0.25, env_amt=0.6, voices=5, detune=15, width=1.02, seed=44 + b)
    for b in (46, 47):
        notes = chord_notes(b, 0, 4)
        PAD(b, 0.0, 4.0, notes, 1300.0, 3700.0 + 900 * (b - 46), 0.86, attack=0.03, decay=0.22,
            sustain=0.9, release=0.16, env_amt=0.72, voices=6, detune=16, width=1.04, seed=46 + b)
    for b in range(48, 64):
        notes = chord_notes(b, 0, 4)
        second = b >= 56
        PAD(b, 0.0, 4.0, notes, 1600.0 + (100 if second else 0), 5400.0 + (600 if second else 0),
            0.93 + (0.05 if second else 0), attack=0.02, decay=0.22, sustain=0.87, release=0.16,
            env_amt=0.76, voices=7, detune=17, width=1.08, seed=50 + b)
        if second:
            PAD(b, 0.0, 4.0, [n + 12 for n in notes[-2:]], 2600.0, 7200.0, 0.32, attack=0.03,
                decay=0.2, sustain=0.8, release=0.18, env_amt=0.7, voices=5, detune=14, width=1.1, seed=150 + b)
    for b in range(64, 68):
        notes = chord_notes(b, 0, 4)
        PAD(b, 0.0, 4.0, notes, 1300.0, 3900.0, 0.82, attack=0.022, decay=0.18, sustain=0.76,
            release=0.13, env_amt=0.7, voices=5, detune=15, width=1.04, seed=60 + b)
    for b in range(68, 72):
        notes = chord_notes(b, 0, 4)
        PAD(b, 0.0, 4.0, notes, 1500.0 + 60 * (b - 68), 4700.0 + 380 * (b - 68), 0.88 + 0.02 * (b - 68),
            attack=0.022, decay=0.2, sustain=0.84, release=0.15, env_amt=0.74, voices=6, detune=16, width=1.06, seed=68 + b)
    for b in range(72, 84):
        notes = chord_notes(b, 0, 4)
        PAD(b, 0.0, 4.0, notes, 1750.0, 6300.0, 0.97, attack=0.02, decay=0.2, sustain=0.88,
            release=0.16, env_amt=0.79, voices=7, detune=17, width=1.1, seed=70 + b)
        PAD(b, 0.0, 4.0, [n + 12 for n in notes[-2:]], 2800.0, 7600.0, 0.36, attack=0.025,
            decay=0.2, sustain=0.82, release=0.17, env_amt=0.72, voices=5, detune=14, width=1.1, seed=170 + b)
    for b in range(84, 88):
        notes = chord_notes(b, 0, 4)
        PAD(b, 0.0, 4.0, notes, 1400.0 + 80 * (b - 84), 4400.0 + 200 * (b - 84), 0.88 if b < 87 else 0.92,
            attack=0.03 if b < 87 else 0.02, decay=0.22, sustain=0.86, release=0.2 if b < 87 else 0.3,
            env_amt=0.72, voices=6, detune=16, width=1.06, seed=80 + b)
    # bar 87: swell on A major back into the D minor loop
    PAD(87, 0.0, 4.0, [n + 12 for n in chord_notes(87, 1, 4)], 1500.0, 6200.0, 0.42, attack=0.4,
        decay=0.3, sustain=0.9, release=0.3, env_amt=0.8, voices=5, detune=16, width=1.1, seed=187)

    # ---------------- pluck chords / stabs
    for b in (2, 3):
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            PLK(b, beat, 0.32, chord_notes(b, 1, 4), 2100.0, 0.55, 13.0, 0.3, 200 + b * 5 + i)
    for b in range(4, 8):
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            PLK(b, beat, 0.32, chord_notes(b, 1, 4), 2500.0 + 100 * i, 0.68, 12.0, 0.34, 210 + b * 5 + i)
    for b in range(8, 24):
        second = b >= 16
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            v = (0.78 if second else 0.72) * (1.0 if i % 2 == 0 else 0.86)
            PLK(b, beat, 0.34, chord_notes(b, 1, 4), 2750.0 + (250 if second else 0), v, 12.0, 0.36, 220 + b * 7 + i)
        PLK(b, 2.75, 0.28, chord_notes(b, 2, 5), 2600.0, 0.46 if not second else 0.54, 13.0, 0.3, 260 + b)
        if second:
            PLK(b, 3.75, 0.28, chord_notes(b, 2, 5), 2900.0, 0.48, 13.0, 0.3, 270 + b)
    for b in range(24, 40):
        second = b >= 32
        stabs = [(0.0, 0.75, 1.0, 4200.0), (1.5, 0.5, 0.84, 3900.0), (2.5, 0.75, 0.92, 4300.0)]
        if second:
            stabs.append((3.5, 0.32, 0.8, 4500.0))
        for i, (beat, dur, v, cutoff) in enumerate(stabs):
            notes = chord_notes(b, 0, 4) if beat in (0.0, 2.5) else chord_notes(b, 1, 4)
            PLK(b, beat, dur, notes, cutoff + (250 if second else 0), v, 8.2, 0.4, 300 + b * 7 + i)
    for b in range(40, 44):
        for i, beat in enumerate((1.5, 3.5)):
            PLK(b, beat, 0.6, chord_notes(b, 1, 4), 1700.0, 0.5, 7.0, 0.25, 340 + b * 3 + i)
    for b in (44, 45):
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            PLK(b, beat, 0.34, chord_notes(b, 1, 4), 2500.0 + 200 * (b - 44), 0.64 + 0.05 * (b - 44), 11.0, 0.3, 350 + b * 5 + i)
    for b in (46, 47):
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            PLK(b, beat, 0.34, chord_notes(b, 1, 4), 3100.0 + 500 * (b - 46) + 100 * i, 0.74 + 0.04 * (b - 46), 10.5, 0.32, 360 + b * 5 + i)
    for b in range(48, 64):
        second = b >= 56
        stabs = [(0.0, 0.75, 1.0, 4300.0), (1.5, 0.5, 0.86, 4000.0), (2.5, 0.75, 0.94, 4400.0),
                 (3.5, 0.32, 0.82, 4600.0)]
        if second:
            stabs.append((0.75, 0.28, 0.62, 4600.0))
        for i, (beat, dur, v, cutoff) in enumerate(stabs):
            notes = chord_notes(b, 0, 4) if beat in (0.0, 2.5) else chord_notes(b, 1, 4)
            PLK(b, beat, dur, notes, cutoff + (250 if second else 0), v, 8.2, 0.4, 400 + b * 7 + i)
    for b in range(64, 68):
        for i, (beat, dur, v) in enumerate(((0.75, 0.3, 0.72), (1.5, 0.3, 0.8), (2.25, 0.3, 0.68),
                                            (3.0, 0.3, 0.82), (3.5, 0.3, 0.7))):
            PLK(b, beat, dur, chord_notes(b, 1, 4), 3000.0 + 150 * i, v, 10.0, 0.36, 440 + b * 7 + i)
    for b in range(68, 72):
        stabs = [(0.0, 0.6, 0.94, 3600.0 + 250 * (b - 68)), (1.5, 0.5, 0.82, 3400.0 + 250 * (b - 68)),
                 (2.5, 0.65, 0.9, 3700.0 + 250 * (b - 68)), (3.5, 0.32, 0.8, 4000.0 + 250 * (b - 68))]
        for i, (beat, dur, v, cutoff) in enumerate(stabs):
            notes = chord_notes(b, 0, 4) if beat in (0.0, 2.5) else chord_notes(b, 1, 4)
            PLK(b, beat, dur, notes, cutoff, v, 8.8, 0.4, 450 + b * 7 + i)
    for b in range(72, 84):
        stabs = [(0.0, 0.75, 1.0, 4500.0), (0.75, 0.28, 0.66, 4700.0), (1.5, 0.5, 0.88, 4200.0),
                 (2.5, 0.75, 0.96, 4600.0), (3.25, 0.28, 0.64, 4700.0), (3.5, 0.32, 0.85, 4800.0)]
        for i, (beat, dur, v, cutoff) in enumerate(stabs):
            notes = chord_notes(b, 0, 4) if beat in (0.0, 2.5) else chord_notes(b, 1, 4)
            PLK(b, beat, dur, notes, cutoff + 200, v, 8.2, 0.42, 500 + b * 7 + i)
    for b in range(84, 88):
        if b < 87:
            stabs = [(0.5, 0.34, 0.82, 3200.0), (1.5, 0.34, 0.76, 3100.0), (2.5, 0.34, 0.82, 3200.0),
                     (3.5, 0.34, 0.84, 3300.0)]
        else:
            stabs = [(0.0, 0.55, 0.95, 3600.0), (1.5, 0.42, 0.85, 3700.0), (2.5, 0.5, 0.9, 3900.0), (3.5, 0.32, 0.88, 4200.0)]
        for i, (beat, dur, v, cutoff) in enumerate(stabs):
            PLK(b, beat, dur, chord_notes(b, 1, 4), cutoff, v, 10.0, 0.36, 540 + b * 7 + i)

    # ---------------- Karplus-Strong funk guitar layer
    for b in range(8, 24):
        second = b >= 16
        notes = [n + 12 for n in chord_notes(b, 1, 4)]
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            v = (0.9 if i % 2 == 0 else 0.72) * (1.06 if second else 0.94)
            STRUM(b, beat, notes, 0.3, v, seed=600 + b * 11 + i, damp=0.58, decay=0.974)
        if second:
            STRUM(b, 1.75, [notes[1], notes[2]], 0.2, 0.5, seed=680 + b, damp=0.68, decay=0.955)
            STRUM(b, 3.75, [notes[1], notes[2]], 0.2, 0.52, seed=690 + b, damp=0.68, decay=0.955)
    for b in range(24, 40):
        second = b >= 32
        notes = [n + 12 for n in chord_notes(b, 1, 4)]
        beats = (0.5, 1.5, 2.5, 3.5) if not second else (0.25, 0.5, 1.25, 1.5, 2.25, 2.5, 3.25, 3.5)
        for i, beat in enumerate(beats):
            v = (0.82 if i % 2 == 0 else 0.66) * (1.05 if second else 0.95)
            STRUM(b, beat, notes, 0.26, v, seed=700 + b * 13 + i, damp=0.6, decay=0.97)
    for b in range(48, 64):
        second = b >= 56
        notes = [n + 12 for n in chord_notes(b, 1, 4)]
        for s in range(1, 16, 2):  # every offbeat 16th
            beat = s * 0.25
            v = (0.8 if s in (3, 7, 11, 15) else 0.62) * (1.07 if second else 0.97)
            if not second and s in (1, 9):
                continue
            STRUM(b, beat, notes if s in (3, 11) else notes[1:], 0.22, v, seed=760 + b * 17 + s, damp=0.64, decay=0.965)
    for b in range(64, 68):
        notes = [n + 12 for n in chord_notes(b, 1, 4)]
        for s, v in ((1, 0.7), (3, 0.85), (5, 0.6), (6, 0.78), (9, 0.66), (11, 0.86), (13, 0.62), (14, 0.76)):
            STRUM(b, s * 0.25, notes if s in (3, 11) else notes[1:], 0.22, v, seed=800 + b * 19 + s, damp=0.66, decay=0.962)
    for b in range(68, 72):
        notes = [n + 12 for n in chord_notes(b, 1, 4)]
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            STRUM(b, beat, notes, 0.26, 0.82 if b < 71 else 0.9, seed=840 + b * 13 + i, damp=0.6, decay=0.97)
    for b in range(72, 84):
        notes = [n + 12 for n in chord_notes(b, 1, 4)]
        for s in range(16):
            beat = s * 0.25 + (0.0 if s % 2 == 0 else 0.0)
            kind = s % 4
            v = (0.82, 0.52, 0.7, 0.58)[kind]
            if s in (0, 8):
                # skip the downbeat where the big stab hits
                v *= 0.35
            STRUM(b, beat, notes if s % 4 == 2 else notes[1:], 0.2, v * 1.05, seed=860 + b * 17 + s, damp=0.64, decay=0.962)
    for b in range(84, 88):
        notes = [n + 12 for n in chord_notes(b, 1, 4)]
        for i, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            STRUM(b, beat, notes, 0.28, 0.84, seed=900 + b * 13 + i, damp=0.6, decay=0.97)
        if b >= 86:
            STRUM(b, 3.75, notes[1:], 0.2, 0.58, seed=950 + b, damp=0.68, decay=0.955)

    # ---------------- sidechain + space
    duck = sidechain_env(N, kick_times, depth=0.37, tau=0.125)
    pad *= duck[:, None]
    plk *= (1.0 - 0.55 * (1.0 - duck))[:, None]
    # reverbs / delays
    ir_hall = make_reverb_ir(2.6, decay=2.6, predelay=0.022, damp=0.6, seed=71)
    ir_room = make_reverb_ir(0.9, decay=6.0, predelay=0.008, damp=0.5, seed=72)
    pad_w = reverb_full(pad, ir_hall, wet=0.25)
    plk_w = reverb_full(plk, ir_room, wet=0.12) + stereo_delay(plk, BEAT * 0.75, 0.3, 3, 0.12, True, 5000.0)
    gtr_w = reverb_full(gtr, ir_room, wet=0.10)
    out = pad * 0.95 + pad_w + plk * 0.98 + plk_w + gtr * 0.95 + gtr_w
    out = hp(out, 80.0, 2)
    out = drive(out * 1.02, 1.05)
    return out


# =========================================================================== #
#  ARP & PLUCKS (chiptune arpeggio, FM bells, Rhodes chords)
# =========================================================================== #
ARP_P1 = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 4, 3, 2, 1]
ARP_P2 = [0, 2, 1, 3, 2, 4, 3, 2, 0, 2, 1, 3, 4, 3, 2, 1]
ARP_UP = [0, 1, 2, 3, 4, 5, 4, 3, 2, 3, 4, 5, 4, 3, 2, 1]
ARP_P4 = [0, 1, 3, 2, 1, 2, 4, 3, 2, 3, 5, 4, 3, 4, 5, 4]  # built for 6-tone lists
ARP_8 = [0, 2, 4, 3, 1, 3, 4, 2]
ARP_BR = [0, None, 2, 3, None, 1, 2, None, 0, None, 3, 2, 1, None, 2, 3]


def arp_tones(bar: int) -> list[int]:
    out = set()
    for n in chord_notes(bar, 0, 5):
        for octv in (0, 12, 24, 36):
            v = n + octv
            if 70 <= v <= 94:
                out.add(v)
    return sorted(out)


def build_arp(kick_times: list[float], verbose: bool = True) -> np.ndarray:
    chip = np.zeros((N, 2), dtype=np.float64)
    bell = np.zeros((N, 2), dtype=np.float64)
    rhodes = np.zeros((N, 2), dtype=np.float64)
    rng = np.random.default_rng(202)

    def CH(bar, step, idx, tones, vel, duty=0.125, dur_s=0.085, decay=12.0, pan=None, octv=0, buf=None):
        t = tones[min(idx, len(tones) - 1)] + octv
        sig = vc.chip_pluck(t, dur_s, duty, vel, decay)
        p = (0.28 if int(step) % 2 == 0 else -0.28) if pan is None else pan
        add_into(chip if buf is None else buf, to_pan(sig, p), t_idx(bar, step * 0.25), 1.0)

    def BELL(bar, beat, note, vel=0.7, dur=0.5, ratio=3.01, index=3.4, decay=8.0, pan=0.0, buf=None):
        sig = vc.fm_bell(note, dur, ratio, index, decay, vel)
        add_into(bell if buf is None else buf, to_pan(sig, pan), t_idx(bar, beat), 1.0)

    def RH(bar, beat, notes, dur_beats, vel=0.8, gap=0.0, buf=None, octv=0):
        t0 = t_idx(bar, beat)
        for k, n in enumerate(notes):
            sig = vc.rhodes_note(n + octv, dur_beats * BEAT - 0.02, vel * (1.0 if k < len(notes) - 1 else 0.86), 2.1)
            to = to_pan(sig, -0.32 + 0.64 * (k / max(1, len(notes) - 1)))
            add_into(rhodes if buf is None else buf, to, t0 + int((0.022 * k + gap) * SR), 1.0)

    # ---------------- intro
    for b in (0, 1):
        tones = arp_tones(b)
        for k, step in enumerate(range(0, 16, 2)):
            CH(b, step, ARP_8[k], tones, 0.62 + 0.03 * k, 0.125, 0.16, 11.0)
        for k, beat in enumerate((0.0, 1.0, 2.5, 3.5)):
            BELL(b, beat, tones[(k * 2 + 1) % len(tones)] + 12, 0.55, 0.55, 3.01, 3.0, 7.0, pan=(-0.3 if k % 2 else 0.3))
    for b in (2, 3):
        tones = arp_tones(b)
        for k, step in enumerate(range(0, 16, 2)):
            CH(b, step, ARP_8[k], tones, 0.72, 0.125, 0.16, 10.5)
        for k, beat in enumerate((0.0, 1.0, 2.0, 3.0)):
            BELL(b, beat, tones[(k + 2) % len(tones)] + 12, 0.5, 0.45, 3.01, 3.0, 8.0, pan=(-0.28 if k % 2 else 0.28))
    for b in range(4, 8):
        tones = arp_tones(b)
        pat = ARP_P1 if b % 2 == 0 else ARP_P2
        for s in range(16):
            v = (0.74 if s % 4 == 0 else 0.56) + 0.02 * (b - 4)
            octv = 12 if s in (6, 14) and len(tones) < 6 else 0
            CH(b, s, pat[s], tones, v, 0.125, 0.085, 12.0, octv=octv)
        for k, step in enumerate((2, 6, 10, 14)):
            BELL(b, step * 0.25, tones[(k + 1) % len(tones)] + 12, 0.42 + 0.03 * (b - 4), 0.38, 3.01, 3.0, 9.0,
                 pan=(-0.35 if k % 2 else 0.35))
    # ---------------- verse
    for b in range(8, 16):
        tones = arp_tones(b)
        pat = ARP_P1 if b % 2 == 0 else ARP_P2
        for s in range(16):
            acc = s in (0, 3, 6, 8, 11, 14)
            v = 0.62 if acc else (0.42 if s % 2 else 0.5)
            CH(b, s, pat[s], tones, v, 0.125, 0.08, 13.0)
        for k, step in enumerate((2, 10)):
            BELL(b, step * 0.25, tones[(k + 2) % len(tones)] + 12, 0.36, 0.34, 3.01, 3.0, 10.0, pan=(-0.3 if k else 0.3))
    for b in range(16, 24):
        tones = arp_tones(b)
        pat = ARP_P2 if b % 2 == 0 else ARP_P4
        for s in range(16):
            acc = s in (0, 3, 6, 8, 11, 14)
            v = 0.72 if acc else (0.48 if s % 2 else 0.58)
            octv = 12 if (s in (5, 13) and max(tones) + 12 <= 100) else 0
            CH(b, s, pat[s], tones, v, 0.125, 0.08, 12.0, octv=octv)
        for k, step in enumerate((2, 6, 10, 14)):
            BELL(b, step * 0.25, tones[(k + 1) % len(tones)] + 12, 0.42, 0.36, 3.01, 3.2, 9.5,
                 pan=(-0.3 if k % 2 else 0.3))
    # ---------------- hook 1
    for b in range(24, 40):
        tones = arp_tones(b)
        second = b >= 32
        pat = ARP_P1 if b % 2 == 0 else ARP_P4
        for s in range(16):
            acc = s in (0, 4, 8, 12)
            v = (0.84 if acc else (0.58 if s % 2 == 0 else 0.64)) * (1.03 if second else 1.0)
            ch_s = s if len(tones) >= 6 else min(pat[s], len(tones) - 1)
            CH(b, s, ch_s, tones, v, 0.125, 0.08, 11.5)
        for k, step in enumerate((2, 6, 10, 14)):
            BELL(b, step * 0.25, tones[(k + 2) % len(tones)] + (12 if max(tones) < 95 else 0), 0.5, 0.4, 3.01, 3.3, 9.0,
                 pan=(-0.36 if k % 2 else 0.36))
        if second:
            for s in range(0, 16, 2):
                CH(b, s, ARP_8[s // 2], tones, 0.5, 0.25, 0.14, 10.5, octv=12, pan=(-0.2 if s % 4 else 0.2))
    # ---------------- break
    for b in range(40, 44):
        tones = arp_tones(b)
        notes = chord_notes(b, 1, 4)
        RH(b, 0.0, notes, 2.3, 0.86, 0.0, octv=0)
        RH(b, 2.5, notes, 1.3, 0.74, 0.035, octv=0)
        RH(b, 3.5, [notes[-1]], 0.5, 0.55, 0.0, octv=12)
        # sparse glassy arpeggio in the background
        for k, beat in enumerate((0.0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5)):
            if k in (1, 3, 6):
                BELL(b, beat, tones[(k + 1) % len(tones)] + 12, 0.52, 0.6, 2.0, 2.6, 6.5,
                     pan=(-0.4 if k % 2 else 0.4))
        if b == 43:
            for s in range(8, 16):
                CH(b, s, (s - 8) % len(tones), tones, 0.45 + 0.03 * (s - 8), 0.25, 0.08, 12.0)
    for b in (44, 45):
        tones = arp_tones(b)
        notes = chord_notes(b, 1, 4)
        RH(b, 0.0, notes, 1.9, 0.8, 0.0)
        RH(b, 2.5, notes, 1.3, 0.72, 0.03)
        for k, step in enumerate(range(0, 16, 2)):
            CH(b, step, ARP_8[k], tones, 0.66 + 0.03 * (b == 45), 0.125, 0.15, 11.0)
        for k, step in enumerate((2, 6, 10, 14)):
            BELL(b, step * 0.25, tones[(k + 1) % len(tones)] + 12, 0.42, 0.4, 3.01, 3.0, 9.0, pan=(-0.3 if k % 2 else 0.3))
    for b in (46, 47):
        tones = arp_tones(b)
        for s in range(16):
            u = s / 15.0
            idx = int(u * (len(tones) - 1) * 0.6 + (s % 4) * 0.7) % len(tones)
            v = 0.58 + 0.38 * u + (0.06 if b == 47 else 0.0)
            CH(b, s, idx, tones, min(1.08, v), 0.125 if s % 2 == 0 else 0.25, 0.08, 10.5)
        if b == 47:
            for s in range(8, 16):
                CH(b, s, (len(tones) - 1 - (15 - s) % 4), tones, 0.62 + 0.04 * (s - 8), 0.25, 0.07, 10.5, octv=12)
    # ---------------- hook 2
    for b in range(48, 64):
        tones = arp_tones(b)
        second = b >= 56
        pat = ARP_P2 if b % 2 == 0 else ARP_P4
        for s in range(16):
            acc = s in (0, 4, 8, 12)
            v = (0.88 if acc else (0.6 if s % 2 == 0 else 0.67)) * (1.04 if second else 1.0)
            CH(b, s, min(pat[s], len(tones) - 1), tones, v, 0.125, 0.08, 11.0)
        for k, step in enumerate((2, 6, 10, 14)):
            BELL(b, step * 0.25, tones[(k + 2) % len(tones)] + (12 if max(tones) < 95 else 0), 0.52, 0.4,
                 3.01, 3.4, 8.5, pan=(-0.36 if k % 2 else 0.36))
        for s in range(0, 16, 2):
            CH(b, s, ARP_8[s // 2], tones, 0.48 + (0.06 if second else 0), 0.25, 0.14, 10.5, octv=12,
               pan=(-0.22 if s % 4 else 0.22))
        if second:
            for s in (3, 7, 11, 15):
                CH(b, s, ARP_P2[s], tones, 0.52, 0.125, 0.07, 12.0, octv=12)
    # ---------------- bridge
    for b in range(64, 68):
        tones = arp_tones(b)
        pat = [0, None, 2, 3, None, 1, 2, None, 0, None, 3, 2, 1, None, 2, 3]
        for s, idx in enumerate(pat):
            if idx is None:
                continue
            v = 0.74 if s in (0, 8) else 0.56
            CH(b, s, min(idx, len(tones) - 1), tones, v, 0.25, 0.085, 11.5)
        for k, step in enumerate((3, 11)):
            BELL(b, step * 0.25, tones[(k + 2) % len(tones)] + 12, 0.42, 0.36, 3.01, 3.0, 9.5, pan=(-0.3 if k else 0.3))
    for b in range(68, 71):
        tones = arp_tones(b)
        pat = ARP_P1 if b % 2 == 0 else ARP_P2
        for s in range(16):
            v = 0.78 if s % 4 == 0 else 0.58 + 0.015 * (b - 68)
            CH(b, s, min(pat[s], len(tones) - 1), tones, v, 0.125, 0.08, 11.5)
        for k, step in enumerate((2, 6, 10, 14)):
            BELL(b, step * 0.25, tones[(k + 2) % len(tones)] + 12, 0.46, 0.38, 3.01, 3.2, 9.0, pan=(-0.3 if k % 2 else 0.3))
    tones = arp_tones(71)
    for s in range(16):
        u = s / 15.0
        idx = min(len(tones) - 1, int(u * (len(tones) - 1) + 0.001))
        CH(71, s, idx, tones, 0.68 + 0.36 * u, 0.125 if s % 2 == 0 else 0.25, 0.08, 10.5)
        if s >= 8:
            BELL(71, s * 0.25, tones[idx] + 12, 0.45 + 0.2 * u, 0.32, 3.01, 3.2, 9.0, pan=(-0.3 if s % 2 else 0.3))
    # ---------------- hook 3 (up a tone)
    for b in range(72, 84):
        tones = arp_tones(b)
        second = b >= 76
        pat = ARP_P1 if b % 2 == 0 else ARP_P4
        for s in range(16):
            acc = s in (0, 4, 8, 12)
            v = (0.92 if acc else (0.63 if s % 2 == 0 else 0.7)) * (1.03 if second else 1.0)
            CH(b, s, min(pat[s], len(tones) - 1), tones, v, 0.125, 0.08, 11.0)
        for k, step in enumerate((2, 6, 10, 14)):
            BELL(b, step * 0.25, tones[(min(k + 2, len(tones) - 1))] + (12 if max(tones) < 95 else 0), 0.55, 0.4,
                 3.01, 3.45, 8.5, pan=(-0.36 if k % 2 else 0.36))
        for s in range(0, 16, 2):
            CH(b, s, ARP_8[s // 8 * 4 + (s // 2) % 4], tones, 0.52 + (0.07 if second else 0), 0.25, 0.14, 10.5, octv=12,
               pan=(-0.22 if s % 4 else 0.22))
        if second:
            for s in (3, 7, 11, 15):
                CH(b, s, ARP_P2[s], tones, 0.56, 0.125, 0.07, 12.0, octv=12)
    # ---------------- rewind
    for b in range(84, 88):
        tones = arp_tones(b)
        pat = ARP_P2 if b % 2 == 0 else ARP_P1
        for s in range(16):
            acc = s in (0, 4, 8, 12)
            v = 0.86 if acc else 0.6
            CH(b, s, min(pat[s], len(tones) - 1), tones, v, 0.125, 0.08, 11.5)
        for k, step in enumerate((2, 6, 10, 14)):
            BELL(b, step * 0.25, tones[(k + 2) % len(tones)] + (12 if max(tones) < 95 else 0), 0.5, 0.38, 3.01, 3.2, 9.0,
                 pan=(-0.32 if k % 2 else 0.32))
    tones = arp_tones(87)
    for s in range(8, 16):
        idx = min(len(tones) - 1, int((s - 8) / 7.0 * (len(tones) - 1)))
        CH(87, s, idx, tones, 0.62 + 0.06 * (s - 8), 0.25, 0.075, 11.0, octv=12)

    # ---------------- space + balance
    duck = sidechain_env(N, kick_times, depth=0.25, tau=0.10)
    chip *= duck[:, None]
    bell *= (1.0 - 0.5 * (1.0 - duck))[:, None]
    # chiptune stereo delay + plate reverb, Rhodes gets warm chorus and plate
    ir_plate = make_reverb_ir(1.9, decay=3.4, predelay=0.014, damp=0.48, seed=73)
    ir_small = make_reverb_ir(1.2, decay=4.6, predelay=0.012, damp=0.55, seed=74)
    chip_mix = chip + stereo_delay(chip, BEAT * 0.75, 0.30, 3, 0.155, True, 5200.0) + reverb_full(chip, ir_plate, 0.085)
    bell_mix = bell + stereo_delay(bell, BEAT * 1.0, 0.34, 4, 0.20, True, 4500.0) + reverb_full(bell, ir_small, 0.22)
    rh_mix = chorus(rhodes, 10.0, 2.6, 0.31, 0.30) + reverb_full(rhodes, ir_small, 0.20)
    out = chip_mix * 0.92 + bell_mix * 1.0 + rh_mix * 1.0
    out = hp(out, 120.0, 2)
    out = drive(out * 1.02, 1.05)
    return out


# =========================================================================== #
#  LEAD (hero lead, chip doubling, harmony)
# =========================================================================== #
def harmony_below(bar: int, note_abs: int) -> int:
    name, tr = BARS_CH[bar % BARS]
    tones = sorted({n + tr for n in CHORDS[name]} | {n + tr + 12 for n in CHORDS[name]})
    below = [c for c in tones if 3 <= note_abs - c <= 8]
    if below:
        return max(below)
    below = [c for c in tones if 2 <= note_abs - c <= 12]
    return max(below) if below else note_abs - 5


def build_lead(verbose: bool = True) -> np.ndarray:
    hero = np.zeros((N, 2), dtype=np.float64)
    chip = np.zeros((N, 2), dtype=np.float64)
    harm = np.zeros((N, 2), dtype=np.float64)
    lowd = np.zeros((N, 2), dtype=np.float64)
    rng = np.random.default_rng(303)
    seed_counter = [1000]

    def add_notes(start_bar: int, phrase, transpose: int = 0, vel: float = 1.0, bright: float = 1.0,
                  hero_on: bool = True, chip_on: bool = True, chip_vel: float = 0.82, chip_oct: int = 12,
                  harm_on: bool = False, harm_vel: float = 0.58, low_on: bool = False, low_vel: float = 0.34,
                  legato: float = 0.9, chip_duty: float = 0.25, bridge_run: bool = False):
        for i, (bar, beat, dur_beats, note, _v) in enumerate(phrase_events(start_bar, phrase, transpose, vel)):
            seed_counter[0] += 1
            sd = seed_counter[0] * 7 + i
            dur_s = dur_beats * BEAT
            abs_note = note  # phrase_events already applied transpose
            # articulation: slightly detached short notes, held long notes, tiny fade before next hit
            art = legato if dur_beats < 0.75 else 0.94
            hdur = max(0.06, dur_s * art - 0.012)
            if hero_on:
                vib = 0.015 if dur_beats >= 0.75 else (0.009 if dur_beats >= 0.45 else 0.004)
                sco = 0.32 if dur_beats >= 0.45 else 0.18
                sig = vc.lead_note(abs_note, hdur, vel, bright, vib, sco, sd, width=1.0)
                add_into(hero, sig, t_idx(bar, beat), 1.0)
            if chip_on:
                cdur = max(0.05, dur_s * 0.8)
                csig = vc.chip_lead(abs_note + chip_oct, cdur, chip_duty, vel * chip_vel,
                                    1.0 if dur_beats >= 0.45 else 0.0)
                pan = 0.18 if i % 2 == 0 else -0.18
                add_into(chip, to_pan(csig, pan), t_idx(bar, beat), 1.0)
            if harm_on:
                h_note = harmony_below(bar, abs_note) if not bridge_run else abs_note - 7
                hs = vc.lead_note(h_note, hdur, vel * harm_vel, bright * 0.82, 0.012, 0.18, sd + 3, width=0.7)
                hs[:, 0] *= 1.06
                hs[:, 1] *= 0.86
                add_into(harm, hs, t_idx(bar, beat), 1.0)
            if low_on:
                ls = vc.lead_note(abs_note - 12, hdur, vel * low_vel, bright * 0.72, 0.010, 0.12, sd + 5, width=0.55)
                add_into(lowd, ls, t_idx(bar, beat), 1.0)

    # ---------------- intro teaser (bars 6-7): the hook motif on a toy chip lead
    teaser = HOOK_MELODY[:2]
    for i, (bar, beat, dur_beats, note, _v) in enumerate(phrase_events(6, teaser, 0, 0.5)):
        sig = vc.chip_lead(note, dur_beats * BEAT * 0.82, 0.125, 0.62, 1.0 if dur_beats >= 0.45 else 0.0)
        add_into(chip, to_pan(sig, 0.15 if i % 2 == 0 else -0.15), t_idx(bar, beat), 1.0)

    # ---------------- verse: light hero answer in bars 16-23
    add_notes(16, VERSE_RIFF, 0, vel=0.76, bright=0.82, hero_on=True, chip_on=False,
              harm_on=False, legato=0.90)
    # a quiet chip echo layer for the second half of the verse riff
    for i, (bar, beat, dur_beats, note, _v) in enumerate(phrase_events(20, VERSE_RIFF[4:], 0, 0.74)):
        sig = vc.chip_lead(note + 12, dur_beats * BEAT * 0.8, 0.125, 0.5, 0.8 if dur_beats >= 0.45 else 0.0)
        add_into(chip, to_pan(sig, -0.15 if i % 2 == 0 else 0.15), t_idx(bar, beat), 1.0)

    # ---------------- hook 1 (24-39)
    add_notes(24, HOOK_MELODY[:8], 0, vel=0.98, bright=1.0, hero_on=True, chip_on=False, harm_on=False)
    add_notes(32, HOOK_MELODY[8:], 0, vel=1.0, bright=1.0, hero_on=True, chip_on=True, chip_vel=0.74,
              harm_on=True, harm_vel=0.45, chip_oct=12)

    # ---------------- hook 2 (48-63)
    add_notes(48, HOOK_MELODY, 0, vel=1.02, bright=1.04, hero_on=True, chip_on=True, chip_vel=0.84,
              harm_on=True, harm_vel=0.55, low_on=False)

    # ---------------- bridge pickup run (bars 70-71) into the modulated hook
    bridge_pickup = [
        [(0.0, .5, 71), (.5, .5, 75), (1.0, .5, 78), (1.5, .5, 81), (2.0, 1.0, 83), (3.0, .5, 81), (3.5, .5, 78)],
        [(0.0, .5, 78), (.5, .5, 81), (1.0, .5, 83), (1.5, .5, 87), (2.0, .5, 83), (2.5, .5, 81), (3.0, .5, 78), (3.5, .5, 83)],
    ]
    add_notes(70, bridge_pickup, 0, vel=0.92, bright=1.0, hero_on=True, chip_on=True, chip_vel=0.8, harm_on=False)

    # ---------------- hook 3 (72-83), up a tone, maximal
    hook3 = [HOOK_MELODY[i] for i in range(12)]
    add_notes(72, hook3[:4], 2, vel=1.04, bright=1.05, hero_on=True, chip_on=True, chip_vel=0.86,
              harm_on=True, harm_vel=0.5, low_on=True, low_vel=0.30)
    add_notes(76, hook3[4:], 2, vel=1.06, bright=1.08, hero_on=True, chip_on=True, chip_vel=0.9,
              harm_on=True, harm_vel=0.62, low_on=True, low_vel=0.36)
    # high chip harmony a third above in the last four bars for extra lift (simple diatonic-ish)
    for i, (bar, beat, dur_beats, note, _v) in enumerate(phrase_events(80, HOOK_MELODY[8:12], 2, 0.96)):
        if note + 4 <= 91:
            sig = vc.chip_lead(note + 4, dur_beats * BEAT * 0.72, 0.125, 0.58, 0.9 if dur_beats >= 0.45 else 0.0)
            add_into(chip, to_pan(sig, -0.24 if i % 2 == 0 else 0.24), t_idx(bar, beat), 1.0)

    # ---------------- rewind (84-87)
    add_notes(84, REWIND_MELODY, 0, vel=1.0, bright=1.0, hero_on=True, chip_on=True, chip_vel=0.82,
              harm_on=True, harm_vel=0.48, low_on=True, low_vel=0.26, legato=0.92)
    # tiny musical "ta-da" bell is in the candy stem; lead finishes on a held A.

    # ---------------- delay / reverb / mix
    ir_lead = make_reverb_ir(2.4, decay=2.9, predelay=0.02, damp=0.5, seed=75)
    ir_chip = make_reverb_ir(1.5, decay=4.2, predelay=0.012, damp=0.5, seed=76)
    hero_wet = reverb_full(hero, ir_lead, 0.17) + stereo_delay(hero, BEAT * 0.75, 0.30, 3, 0.14, True, 4800.0)
    chip_wet = reverb_full(chip, ir_chip, 0.12) + stereo_delay(chip, BEAT * 0.5, 0.28, 3, 0.17, True, 5500.0)
    harm_wet = reverb_full(harm, ir_lead, 0.14)
    low_wet = reverb_full(lowd, ir_lead, 0.08)
    out = (hero + hero_wet * 0.9) + (chip + chip_wet * 0.85) * 0.74 + (harm + harm_wet) * 0.9 + (lowd + low_wet) * 0.9
    out = hp(out, 120.0, 2)
    out = shelf(out, 7200.0, 1.6, True)
    out = drive(out * 1.05, 1.10)
    return out


# =========================================================================== #
#  BRASS & CHOPS (brass stabs/swells, tuba oom-pah, formant vox chops)
# =========================================================================== #
def build_brass(kick_times: list[float], verbose: bool = True) -> np.ndarray:
    brass = np.zeros((N, 2), dtype=np.float64)
    tuba = np.zeros((N, 2), dtype=np.float64)
    vox = np.zeros((N, 2), dtype=np.float64)
    seed_counter = [3000]

    def BR(bar, beat, dur_beats, notes, vel=0.8, style="stab", spread=0.5, buf=None):
        dur_s = dur_beats * BEAT
        for k, note in enumerate(notes):
            seed_counter[0] += 1
            s = vc.brass_note(note, max(0.05, dur_s - 0.01), vel, style, seed_counter[0])
            p = 0.0 if len(notes) == 1 else (-spread + 2.0 * spread * k / (len(notes) - 1))
            if style in ("stab", "swell", "sustain"):
                # brass_note is slightly wide already; add a touch more spread per chord voice
                s = s.copy()
                l, r = pan_gains(p)
                s[:, 0] *= 1.0 + 0.28 * (l - 0.707)
                s[:, 1] *= 1.0 + 0.28 * (r - 0.707)
            add_into(brass if buf is None else buf, s, t_idx(bar, beat), 1.0)

    def TB(bar, beat, dur_beats, note_midi, vel=0.85):
        s = vc.tuba_note(note_midi, max(0.06, dur_beats * BEAT - 0.01), vel)
        add_into(tuba, to_pan(s, -0.08), t_idx(bar, beat), 1.0)

    def VX(bar, beat, dur_beats, notes, vowel="hey", vel=0.85, spread=0.35):
        dur_s = dur_beats * BEAT
        for k, note in enumerate(notes):
            seed_counter[0] += 1
            s = vc.vox_chop(note, max(0.06, dur_s - 0.008), vowel, vel, seed_counter[0], 0.22)
            p = 0.0 if len(notes) == 1 else (-spread + 2.0 * spread * k / (len(notes) - 1))
            add_into(vox, to_pan(s, p), t_idx(bar, beat), 1.0)

    # ---------------- intro: cheeky oom-pah enters at bar 4
    for b in range(4, 8):
        root = chord_root_sub(b) + 12
        for beat in (0.0, 2.0):
            TB(b, beat, 0.62, root, 0.82 if b >= 6 else 0.68)
        for beat in (1.5, 3.5):
            BR(b, beat, 0.30, chord_notes(b, 1, 4), 0.6 if b >= 6 else 0.5, "stab")
        if b >= 6:
            BR(b, 0.0, 0.26, chord_notes(b, 2, 5), 0.42, "stab")
            VX(b, 3.5, 0.26, chord_notes(b, 3, 5), "hey", 0.5)

    # ---------------- verse (8-23): oom-pah groove
    for b in range(8, 24):
        second = b >= 16
        root = chord_root_sub(b) + 12
        for beat in (0.0, 2.0):
            TB(b, beat, 0.62, root, 0.86)
        for beat in (1.5, 3.5):
            BR(b, beat, 0.30, chord_notes(b, 1, 4), 0.72, "stab")
        if second:
            BR(b, 0.75, 0.24, chord_notes(b, 2, 5), 0.52, "stab")
            BR(b, 2.75, 0.24, chord_notes(b, 3, 5), 0.56, "stab")
            TB(b, 3.25, 0.32, root, 0.66)
            VX(b, 3.5, 0.24, chord_notes(b, 3, 5), "hey", 0.6)
        if b in (15, 23):
            # little brass pickup run into the next section
            run_notes = [74, 77, 81, 84] if b == 15 else [74, 76, 77, 81]
            for k, (beat, n) in enumerate(zip((3.0 - 0.75, 3.25 - 0.75, 3.5 - 0.75, 3.75 - 0.75), run_notes)):
                if k == 0:
                    TB(b, 2.75, 0.26, root, 0.72)
                BR(b, beat, 0.24, [n], 0.62 + 0.06 * k, "stab", spread=0.0)

    # ---------------- hook 1 (24-39)
    for b in range(24, 40):
        second = b >= 32
        # brass swells on the downbeat of every 4th bar
        if b % 4 == 0 or b in (36, 38):
            BR(b, 0.0, 1.6, chord_notes(b, 1, 4), 0.52 if b < 32 else 0.6, "sustain")
        BR(b, 0.5, 0.26, chord_notes(b, 2, 5), 0.64, "stab")
        BR(b, 1.5, 0.28, chord_notes(b, 1, 4), 0.76, "stab")
        BR(b, 2.5, 0.26, chord_notes(b, 2, 5), 0.68, "stab")
        BR(b, 3.5, 0.28, chord_notes(b, 1, 4), 0.78, "stab")
        if second:
            BR(b, 0.75, 0.22, chord_notes(b, 2, 5), 0.56, "stab")
            BR(b, 2.75, 0.22, chord_notes(b, 3, 5), 0.58, "stab")
        # vocal "hey!" / "oh!" call and response
        VX(b, 1.5, 0.28, chord_notes(b, 3, 5), "hey", 0.82)
        VX(b, 3.5, 0.28, chord_notes(b, 3, 5), "hey", 0.86)
        if second:
            VX(b, 2.5, 0.32, chord_notes(b, 2, 5), "oh", 0.68)
            if b % 2 == 1:
                VX(b, 0.5, 0.26, chord_notes(b, 3, 5), "oh", 0.62)

    # ---------------- break (40-47)
    for b in range(40, 44):
        if b == 40:
            VX(b, 0.0, 1.5, chord_notes(b, 1, 4), "oh", 0.84, spread=0.45)
            VX(b, 2.25, 0.7, chord_notes(b, 2, 5), "oh", 0.62)
        else:
            BR(b, 0.0, 1.8, chord_notes(b, 1, 4), 0.6, "swell")
            VX(b, 2.5, 0.6, chord_notes(b, 2, 5), "oh", 0.66)
            VX(b, 3.5, 0.26, chord_notes(b, 3, 5), "hey", 0.58)
        if b == 43:
            for k, beat in enumerate((0.75, 1.25, 1.75, 2.25)):
                BR(b, beat, 0.22, chord_notes(b, 2, 5), 0.5 + 0.06 * k, "stab")
    for b in (44, 45):
        root = chord_root_sub(b) + 12
        TB(b, 0.0, 0.55, root, 0.7)
        TB(b, 2.0, 0.55, root, 0.7)
        for k, beat in enumerate((0.75, 1.5, 2.25, 3.0, 3.5)):
            BR(b, beat, 0.25, chord_notes(b, 1 + (k % 2), 4 + (k % 2)), 0.6 + 0.04 * k, "stab")
        VX(b, 1.5, 0.26, chord_notes(b, 3, 5), "hey", 0.66 + 0.05 * (b - 44))
        VX(b, 3.5, 0.26, chord_notes(b, 3, 5), "hey", 0.7 + 0.05 * (b - 44))
    for b in (46, 47):
        root = chord_root_sub(b) + 12
        for beat in (0.0, 1.0, 2.0, 3.0):
            TB(b, beat, 0.5, root, 0.82)
        if b == 46:
            for k, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
                BR(b, beat, 0.26, chord_notes(b, 1, 4), 0.76, "stab")
            VX(b, 1.5, 0.26, chord_notes(b, 3, 5), "hey", 0.78)
            VX(b, 3.5, 0.26, chord_notes(b, 3, 5), "hey", 0.82)
        else:
            BR(b, 0.0, 1.9, chord_notes(b, 1, 4), 0.78, "swell")
            for k, beat in enumerate((0.75, 1.25, 1.75, 2.25, 2.75, 3.25, 3.5, 3.75)):
                BR(b, beat, 0.2, chord_notes(b, 2, 5), 0.6 + 0.06 * k, "stab")
            VX(b, 1.5, 0.26, chord_notes(b, 3, 5), "hey", 0.85)
            VX(b, 3.0, 0.26, chord_notes(b, 3, 5), "hey", 0.9)
            VX(b, 3.5, 0.26, chord_notes(b, 3, 5), "hey", 0.94)

    # ---------------- hook 2 (48-63)
    for b in range(48, 64):
        second = b >= 56
        if b % 4 == 0 or b in (52, 60):
            BR(b, 0.0, 1.6, chord_notes(b, 1, 4), 0.58 if not second else 0.64, "sustain")
        BR(b, 0.5, 0.26, chord_notes(b, 2, 5), 0.68, "stab")
        BR(b, 1.5, 0.28, chord_notes(b, 1, 4), 0.82, "stab")
        BR(b, 2.5, 0.26, chord_notes(b, 2, 5), 0.74, "stab")
        BR(b, 3.5, 0.28, chord_notes(b, 1, 4), 0.84, "stab")
        BR(b, 0.75, 0.22, chord_notes(b, 2, 5), 0.56, "stab")
        BR(b, 2.75, 0.22, chord_notes(b, 3, 5), 0.58, "stab")
        if second:
            BR(b, 3.0, 0.2, chord_notes(b, 2, 5), 0.62, "stab")
            BR(b, 3.75, 0.22, chord_notes(b, 3, 5), 0.64, "stab")
        VX(b, 1.5, 0.28, chord_notes(b, 3, 5), "hey", 0.88)
        VX(b, 3.5, 0.28, chord_notes(b, 3, 5), "hey", 0.92)
        VX(b, 2.5, 0.32, chord_notes(b, 2, 5), "oh" if b % 2 == 0 else "ah", 0.72)
        if b % 2 == 1:
            VX(b, 0.5, 0.26, chord_notes(b, 3, 5), "oh", 0.68)

    # ---------------- bridge (64-71)
    for b in range(64, 68):
        root = chord_root_sub(b) + 12
        for beat, d, v in ((0.0, 0.5, 0.86), (1.5, 0.4, 0.7), (2.5, 0.5, 0.82), (3.25, 0.32, 0.62)):
            TB(b, beat, d, root, v)
        for k, (beat, dur, v) in enumerate(((0.75, 0.24, 0.72), (1.5, 0.26, 0.8), (2.25, 0.24, 0.7),
                                            (3.0, 0.26, 0.82), (3.5, 0.26, 0.76))):
            BR(b, beat, dur, chord_notes(b, 1 + (k % 2), 4 + (k % 2)), v, "stab")
        VX(b, 2.5, 0.26, chord_notes(b, 3, 5), "hey", 0.72)
        if b % 2 == 1:
            VX(b, 3.5, 0.26, chord_notes(b, 3, 5), "oh", 0.68)
    for b in range(68, 71):
        for k, beat in enumerate((0.5, 1.5, 2.5, 3.5)):
            BR(b, beat, 0.26, chord_notes(b, 1, 4), 0.8 + 0.03 * (b - 68), "stab")
        VX(b, 1.5, 0.26, chord_notes(b, 2, 5), "hey", 0.78 + 0.04 * (b - 68))
        VX(b, 3.5, 0.26, chord_notes(b, 2, 5), "hey", 0.82 + 0.04 * (b - 68))
    # bar 70-71: B7 dominant swell + pickup run
    BR(70, 2.0, 1.8, chord_notes(70, 1, 4), 0.76, "swell")
    BR(71, 0.0, 2.2, chord_notes(71, 1, 4), 0.86, "swell")
    BR(71, 2.0, 1.8, [n + 12 for n in chord_notes(71, 1, 4)], 0.72, "swell")
    VX(71, 1.0, 0.8, chord_notes(71, 2, 5), "oh", 0.86)
    for k, (beat, note) in enumerate(((3.0, 71), (3.25, 75), (3.5, 78), (3.75, 83))):
        BR(71, beat, 0.22, [note], 0.7 + 0.08 * k, "stab", spread=0.0)
    VX(71, 3.5, 0.26, [78, 83], "hey", 0.92)

    # ---------------- hook 3 (72-83), up a whole tone
    for b in range(72, 84):
        second = b >= 76
        if b % 4 == 0 or b in (78, 82):
            BR(b, 0.0, 1.6, chord_notes(b, 1, 4), 0.66, "sustain")
        BR(b, 0.0, 0.3, chord_notes(b, 2, 5), 0.72, "stab")
        BR(b, 0.5, 0.26, chord_notes(b, 2, 5), 0.72, "stab")
        BR(b, 1.5, 0.28, chord_notes(b, 1, 4), 0.86, "stab")
        BR(b, 2.5, 0.26, chord_notes(b, 2, 5), 0.78, "stab")
        BR(b, 3.5, 0.28, chord_notes(b, 1, 4), 0.88, "stab")
        BR(b, 0.75, 0.22, chord_notes(b, 2, 5), 0.6, "stab")
        BR(b, 2.75, 0.22, chord_notes(b, 3, 5), 0.62, "stab")
        if second:
            BR(b, 3.0, 0.2, chord_notes(b, 2, 5), 0.66, "stab")
            BR(b, 3.75, 0.22, chord_notes(b, 3, 5), 0.68, "stab")
        VX(b, 1.5, 0.28, chord_notes(b, 3, 5), "hey", 0.92)
        VX(b, 3.5, 0.28, chord_notes(b, 3, 5), "hey", 0.96)
        VX(b, 2.5, 0.32, chord_notes(b, 2, 5), "oh" if b % 2 == 0 else "ah", 0.76)
        if second or b % 2 == 1:
            VX(b, 0.5, 0.26, chord_notes(b, 3, 5), "oh", 0.7)

    # ---------------- rewind (84-87)
    for b in range(84, 87):
        root = chord_root_sub(b) + 12
        for beat in (0.0, 2.0):
            TB(b, beat, 0.6, root, 0.86)
        for beat in (1.5, 3.5):
            BR(b, beat, 0.28, chord_notes(b, 1, 4), 0.8, "stab")
        BR(b, 0.75, 0.22, chord_notes(b, 2, 5), 0.56, "stab")
        VX(b, 1.5, 0.26, chord_notes(b, 3, 5), "hey", 0.82)
        VX(b, 3.5, 0.26, chord_notes(b, 3, 5), "hey", 0.86)
        if b == 86:
            BR(b, 0.0, 1.2, chord_notes(b, 1, 4), 0.62, "swell")
            for k, beat in enumerate((2.5, 2.75, 3.0, 3.25, 3.5, 3.75)):
                BR(b, beat, 0.22, chord_notes(b, 2, 5), 0.62 + 0.05 * k, "stab")
    # bar 87: A major "ta-da" fanfare that hands back to D minor
    for k, beat in enumerate((0.0, 1.5, 2.5, 3.0, 3.5)):
        BR(87, beat, 0.34 if beat in (0.0, 1.5, 2.5) else 0.22, chord_notes(87, 1, 4), 0.78 + 0.04 * k, "stab")
    TB(87, 0.0, 0.55, chord_root_sub(87) + 12, 0.86)
    TB(87, 2.0, 0.5, chord_root_sub(87) + 12, 0.82)
    VX(87, 0.0, 0.35, chord_notes(87, 2, 5), "hey", 0.86)
    VX(87, 1.5, 0.3, chord_notes(87, 2, 5), "hey", 0.86)
    VX(87, 3.0, 0.28, chord_notes(87, 3, 5), "hey", 0.9)
    VX(87, 3.5, 0.28, chord_notes(87, 3, 5), "hey", 0.95)

    # ---------------- space + balance
    ir_room = make_reverb_ir(1.3, decay=4.4, predelay=0.012, damp=0.5, seed=77)
    ir_hall = make_reverb_ir(2.2, decay=3.0, predelay=0.02, damp=0.55, seed=78)
    brass_w = reverb_full(brass, ir_room, 0.16) + stereo_delay(brass, BEAT * 0.75, 0.25, 2, 0.08, True, 4800.0)
    vox_w = reverb_full(vox, ir_hall, 0.24) + stereo_delay(vox, BEAT * 0.5, 0.30, 3, 0.20, True, 5000.0)
    tuba_w = reverb_full(tuba, ir_room, 0.06)
    out = (brass + brass_w) * 1.0 + (vox + vox_w) * 1.18 + (tuba + tuba_w) * 0.95
    out = hp(out, 55.0, 2)
    out = drive(out * 1.02, 1.08)
    return out


# =========================================================================== #
#  PAD & ATMOSPHERE (warm pad bed, formant choir, airy noise)
# =========================================================================== #
def build_pad(kick_times: list[float], verbose: bool = True) -> np.ndarray:
    pad = np.zeros((N, 2), dtype=np.float64)
    choir = np.zeros((N, 2), dtype=np.float64)
    rng = np.random.default_rng(404)

    def WARM(bar, notes, lo, hi, vel, attack=0.08, release=0.3, seed=1, env_amt=0.46):
        sig = vc.supersaw_chord(notes, 4.0 * BEAT - 0.02, attack, 0.3, 0.92, release,
                                lo, hi, env_amt, 3, 10.0, vel, seed, 1.18)
        add_into(pad, sig, t_idx(bar, 0.0), 1.0)

    def CHOIR(bar, beat, dur_beats, notes, vowel, vel, attack=0.22, release=0.3, seed=1):
        sig = vc.formant_choir(notes, max(0.2, dur_beats * BEAT - 0.04), vowel, attack, release, vel, seed)
        add_into(choir, sig, t_idx(bar, beat), 1.0)

    # warm pad bed for the full loop (sections change colour)
    for b in range(0, 8):
        WARM(b, chord_notes(b, 0, 4), 620.0 + 55.0 * b, 1450.0 + 140.0 * b, 0.62 + 0.035 * b, 0.14, 0.34, 10 + b)
    for b in range(8, 24):
        second = b >= 16
        WARM(b, chord_notes(b, 0, 4), 860.0, 2150.0 + (220 if second else 0), 0.68 + (0.06 if second else 0),
             0.075, 0.25, 20 + b)
    for b in range(24, 40):
        second = b >= 32
        WARM(b, chord_notes(b, 0, 4), 1050.0, 3000.0 + (320 if second else 0), 0.8 + (0.05 if second else 0),
             0.055, 0.2, 30 + b, env_amt=0.5)
    for b in range(40, 44):
        WARM(b, chord_notes(b, 0, 4), 760.0, 1900.0, 0.8, 0.12, 0.4, 40 + b, env_amt=0.42)
    for b in (44, 45):
        WARM(b, chord_notes(b, 0, 4), 900.0, 2350.0 + 250 * (b - 44), 0.8, 0.07, 0.3, 44 + b)
    for b in (46, 47):
        WARM(b, chord_notes(b, 0, 4), 1100.0, 3000.0 + 500 * (b - 46), 0.84, 0.05, 0.22, 46 + b, env_amt=0.52)
    for b in range(48, 64):
        second = b >= 56
        WARM(b, chord_notes(b, 0, 4), 1100.0, 3200.0 + (360 if second else 0), 0.82 + (0.05 if second else 0),
             0.05, 0.2, 50 + b, env_amt=0.5)
        if second:
            WARM(b, [n + 12 for n in chord_notes(b, 2, 4)], 1500.0, 5200.0, 0.38, 0.08, 0.25, 150 + b)
    for b in range(64, 68):
        WARM(b, chord_notes(b, 0, 4), 980.0, 2900.0, 0.78, 0.04, 0.18, 60 + b, env_amt=0.5)
    for b in range(68, 72):
        WARM(b, chord_notes(b, 0, 4), 1080.0 + 50 * (b - 68), 3100.0 + 300 * (b - 68), 0.82 + 0.02 * (b - 68),
             0.045, 0.2, 68 + b, env_amt=0.52)
    for b in range(72, 84):
        second = b >= 76
        WARM(b, chord_notes(b, 0, 4), 1200.0, 3500.0 + (400 if second else 0), 0.86 + (0.05 if second else 0),
             0.045, 0.2, 70 + b, env_amt=0.54)
        WARM(b, [n + 12 for n in chord_notes(b, 2, 4)], 1600.0, 5600.0, 0.42 if second else 0.34, 0.07, 0.24, 170 + b)
    for b in range(84, 88):
        WARM(b, chord_notes(b, 0, 4), 1000.0 + 70 * (b - 84), 3000.0 + 150 * (b - 84), 0.82, 0.05, 0.25, 80 + b)

    # formant choir layers
    for b in range(40, 44):
        # long "ohh" pad chord on the downbeat of the breakdown
        CHOIR(b, 0.0, 2.4, chord_notes(b, 1, 4), "oh", 0.72, 0.28, 0.45, 240 + b)
        if b >= 42:
            CHOIR(b, 2.5, 1.4, chord_notes(b, 2, 5), "oh", 0.56, 0.15, 0.3, 250 + b)
    for b in (44, 45, 46, 47):
        CHOIR(b, 0.0, 3.7, chord_notes(b, 1, 4), "oh" if b < 46 else "ah", 0.64 + 0.06 * (b - 44), 0.14, 0.35, 260 + b)
    for b in range(48, 64):
        second = b >= 56
        CHOIR(b, 0.0, 3.8, chord_notes(b, 1, 4), "oh", 0.52 if not second else 0.62, 0.16, 0.3, 270 + b)
        if second:
            CHOIR(b, 0.0, 3.8, [n + 12 for n in chord_notes(b, 2, 4)], "ah", 0.46, 0.2, 0.3, 370 + b)
    for b in range(64, 68):
        CHOIR(b, 0.0, 3.6, chord_notes(b, 1, 4), "oh", 0.42, 0.16, 0.25, 280 + b)
    for b in range(68, 72):
        CHOIR(b, 0.0, 3.7, chord_notes(b, 1, 4), "oh" if b < 70 else "ah", 0.5 + 0.04 * (b - 68), 0.12, 0.28, 285 + b)
    for b in range(72, 84):
        second = b >= 76
        CHOIR(b, 0.0, 3.8, chord_notes(b, 1, 4), "ah", 0.6 + (0.07 if second else 0), 0.12, 0.28, 290 + b)
        CHOIR(b, 0.0, 3.8, [n + 12 for n in chord_notes(b, 2, 4)], "oh", 0.48 if second else 0.4, 0.16, 0.28, 390 + b)
    for b in range(84, 87):
        CHOIR(b, 0.0, 3.7, chord_notes(b, 1, 4), "oh", 0.5, 0.14, 0.3, 295 + b)
    CHOIR(87, 0.0, 3.6, chord_notes(87, 1, 4), "ah", 0.62, 0.12, 0.35, 299)
    CHOIR(87, 0.0, 3.6, [n + 12 for n in chord_notes(87, 2, 4)], "oh", 0.44, 0.2, 0.35, 399)

    # airy nocturnal noise bed (intro / breakdown / breath before the loop)
    air = np.zeros((N, 2), dtype=np.float64)
    for ch in range(2):
        nz = rng.standard_normal(N)
        nz = bp(nz, 2200.0, 7500.0, 2)
        bed = np.zeros(N)
        # only certain sections: intro 0-8, break 40-44, rewind end 87-88
        for (b0, b1, g) in ((0, 8, 0.9), (40, 44, 1.0), (86.5, 88, 0.7)):
            i0, i1 = int(bar_t(b0) * SR), int(bar_t(b1) * SR)
            i1 = min(N, i1)
            env = np.ones(i1 - i0)
            fade = int(0.5 * SR)
            env[:fade] = np.linspace(0, 1, fade) ** 1.5
            env[-fade:] = np.linspace(1, 0, fade) ** 1.5
            bed[i0:i1] = np.maximum(bed[i0:i1], env * g)
        # slow breathing motion
        tt = np.arange(N) / SR
        bed *= 0.62 + 0.25 * np.sin(TWO_PI * 0.11 * tt + ch * 0.7) + 0.13 * np.sin(TWO_PI * 0.27 * tt + 1.1)
        air[:, ch] = nz * bed
    air = hp(air, 900.0, 2)
    air = normalize_peak(air, -18.0)

    # sidechain + space
    duck = sidechain_env(N, kick_times, depth=0.42, tau=0.13)
    pad *= duck[:, None]
    choir *= (1.0 - 0.38 * (1.0 - duck))[:, None]
    air *= (1.0 - 0.4 * (1.0 - duck))[:, None]
    ir_hall = make_reverb_ir(3.0, decay=2.3, predelay=0.028, damp=0.62, seed=79)
    ir_choir = make_reverb_ir(2.8, decay=2.5, predelay=0.025, damp=0.52, seed=80)
    pad_w = reverb_full(pad, ir_hall, wet=0.30)
    choir_w = reverb_full(choir, ir_choir, wet=0.34)
    out = (pad + pad_w) * 0.96 + chorus(choir, 13.0, 3.2, 0.24, 0.28) * 0.95 + choir_w + air * 0.55
    out = hp(out, 75.0, 2)
    return out


# =========================================================================== #
#  FX (risers, downlifters, reverse crashes, impacts, cartoon rewind)
# =========================================================================== #
def build_fx(kick_times: list[float], verbose: bool = True) -> np.ndarray:
    buf = np.zeros((N, 2), dtype=np.float64)

    def ADD(sig, start_sec: float, gain: float = 1.0, wrap: bool = True):
        add_at_sec(buf, sig, start_sec, gain, wrap)

    # reverse crashes sucking into section boundaries -----------------------
    rc_specs = [(8, 1.8, 0.55, 17), (16, 0.9, 0.35, 18), (24, 2.2, 0.8, 19), (40, 1.5, 0.55, 20),
                (48, 2.5, 0.9, 21), (56, 1.6, 0.6, 22), (64, 1.5, 0.6, 23), (72, 2.5, 0.9, 24),
                (84, 1.2, 0.55, 25), (88, 1.8, 0.7, 26)]
    for boundary, dur, gain, seed in rc_specs:
        sig = vc.reverse_crash(dur, seed)
        ADD(sig, bar_t(boundary) - dur, gain)

    # risers ---------------------------------------------------------------
    riser_specs = [
        (6.0, 3.2, 250.0, 6500.0, 0.55, 41),
        (15.0, 1.6, 500.0, 8000.0, 0.42, 42),
        (21.5, 4.0, 220.0, 7000.0, 0.78, 43),
        (23.0, 1.6, 600.0, 9000.0, 0.5, 44),
        (45.0, 4.8, 200.0, 7000.0, 0.82, 45),
        (47.0, 1.6, 700.0, 9000.0, 0.62, 46),
        (54.5, 2.4, 300.0, 7500.0, 0.5, 47),
        (63.0, 1.6, 400.0, 8500.0, 0.5, 48),
        (69.0, 4.8, 180.0, 6500.0, 0.82, 49),
        (70.5, 2.4, 500.0, 9000.0, 0.62, 50),
        (83.0, 1.6, 600.0, 8500.0, 0.55, 51),
        (85.5, 4.0, 260.0, 7500.0, 0.72, 52),
        (87.0, 1.6, 700.0, 9500.0, 0.55, 53),
    ]
    for start_bar, dur, lo, hi, gain, seed in riser_specs:
        sig = vc.riser(dur, lo, hi, True, seed)
        ADD(sig, bar_t(start_bar), gain)

    # downlifters + sub booms at section starts ----------------------------
    dl_specs = [(8, 1.6, 0.42, 61), (24, 2.0, 0.68, 62), (40, 2.4, 0.86, 63), (48, 2.2, 0.72, 64),
                (56, 0.9, 0.42, 65), (64, 1.6, 0.58, 66), (72, 2.4, 0.86, 67), (84, 1.5, 0.66, 68)]
    for bar, dur, gain, seed in dl_specs:
        ADD(vc.downlifter(dur, seed), bar_t(bar), gain)
    boom_specs = [(8, 0.8, 0.35), (24, 1.1, 0.6), (40, 1.3, 0.78), (48, 1.2, 0.62),
                  (56, 0.8, 0.42), (64, 1.0, 0.5), (72, 1.25, 0.82), (84, 1.1, 0.62)]
    for bar, dur, gain in boom_specs:
        ADD(vc.sub_boom(dur, 74.0, 32.0, 3.2), bar_t(bar), gain)

    # rewind fun (bars 85.5-88): slide whistle, spring boing, tape zip -------
    ADD(vc.slide_whistle(0.9, 620.0, 1850.0, 0.28), bar_t(85.5), 0.8)
    ADD(vc.boing(0.52, 185.0), bar_t(86.5), 0.8)
    ADD(vc.vinyl_rewind(0.72), bar_t(87.3), 0.9)
    # tiny spring accents on other transitions for the comedy seal of approval
    ADD(vc.boing(0.34, 260.0), bar_t(39.25), 0.42)
    ADD(vc.boing(0.3, 300.0), bar_t(43.5), 0.34)
    ADD(vc.boing(0.32, 240.0), bar_t(71.25), 0.38)
    ADD(vc.boing(0.28, 320.0), bar_t(83.75), 0.34)

    # space + balance
    ir = make_reverb_ir(2.4, decay=2.8, predelay=0.02, damp=0.55, seed=81)
    buf = buf + reverb_full(buf, ir, wet=0.16)
    buf = hp(buf, 30.0, 2)
    buf = np.tanh(buf * 1.02) / 1.02
    return buf


# =========================================================================== #
#  EAR CANDY (VIBESTREAM jingle, chat blips, coin/donate chimes)
# =========================================================================== #
def _jingle(vel: float = 1.0, octave: int = 0, rewind_tag: bool = False) -> list[tuple[float, float, int, float]]:
    """(beat, dur_beats, midi, gain) for the 4-note VIBESTREAM coin jingle."""
    seq = [(0.0, 0.25, 84, 0.8), (0.25, 0.25, 88, 0.82), (0.5, 0.25, 91, 0.86), (0.75, 0.75, 96, 1.0)]
    if rewind_tag:
        seq = [(0.0, 0.25, 84, 0.8), (0.25, 0.25, 88, 0.85), (0.5, 0.25, 91, 0.9), (0.75, 0.25, 88, 0.8), (1.0, 1.0, 96, 1.0)]
    return [(b, d, n + octave, g * vel) for b, d, n, g in seq]


def build_candy(verbose: bool = True) -> np.ndarray:
    buf = np.zeros((N, 2), dtype=np.float64)
    rng = np.random.default_rng(505)

    def BELL(bar, beat, note, vel, dur=0.5, decay=7.5, ratio=3.01, index=3.2, pan=0.0, time_off=0.0):
        sig = vc.fm_bell(note, dur, ratio, index, decay, vel)
        cp = vc.chip_pluck(note, min(0.12, dur), 0.25, vel, 18.0)
        if len(cp) > len(sig):
            sig = np.concatenate([sig, np.zeros(len(cp) - len(sig))])
        sig[: len(cp)] += 0.25 * cp
        add_into(buf, to_pan(sig, pan), int(round((bar_t(bar, beat) + time_off) * SR)) % N, 1.0)

    def JINGLE(bar, beat, vel=1.0, octave=0, rewind_tag=False, pan_spread=0.25):
        for k, (b, d, n, g) in enumerate(_jingle(vel, octave, rewind_tag)):
            BELL(bar, beat + b, n, g * 0.9, 0.55 if k < 3 else 0.9, 7.0 if k < 3 else 5.0,
                 3.01, 3.2, pan=(-pan_spread if k % 2 == 0 else pan_spread))

    def BLIP(bar, step, note, vel=0.5, pan=0.0, dur=0.055, decay=52.0):
        n = n_of(dur + 0.04)
        t = np.arange(n) / SR
        f = midi_to_hz(note)
        y = np.sin(TWO_PI * np.cumsum(f * (1.0 + 0.06 * np.exp(-t * 60.0))) / SR) * 0.75
        y += 0.22 * pulse_osc(f, n, 0.25) * 0.6
        y *= np.exp(-t * decay) * (1 - np.exp(-t * 1500.0))
        add_into(buf, to_pan(fade_edges(y * 0.42 * vel, 0.0006, 0.01), pan), t_idx(bar, step * 0.25), 1.0)

    def COIN(bar, beat, vel=1.0, seed=1):
        """Fast ka-ching: two bright strikes + shimmer."""
        for k, (dt, note) in enumerate(((0.0, 91), (0.055, 96), (0.11, 100))):
            BELL(bar, beat, note, 0.8 * vel, 0.65, 6.0 + k, 2.0, 4.2, pan=(-0.2 + 0.2 * k), time_off=dt)
        n = n_of(0.3)
        t = np.arange(n) / SR
        sh = bp(rng.standard_normal(n), 5500.0, 14000.0, 2) * np.exp(-t * 28.0) * 0.35 * vel
        add_into(buf, to_pan(sh, 0.2), int(round(bar_t(bar, beat) * SR)) % N, 1.0)

    # ---------------- VIBESTREAM jingle placements
    JINGLE(0, 0.0, vel=0.9, octave=0, pan_spread=0.3)
    JINGLE(7, 0.0, vel=0.55, octave=0, pan_spread=0.35)
    JINGLE(23, 2.0, vel=0.82, octave=0, pan_spread=0.3)
    # break: slow, dreamy fragment
    for k, (beat, note) in enumerate(((0.5, 84), (1.25, 88), (2.0, 91), (2.75, 96))):
        BELL(40, beat, note, 0.62, 1.0, 5.0, 2.0, 2.8, pan=(-0.4 if k % 2 == 0 else 0.4))
    JINGLE(44, 0.5, vel=0.72, octave=0, pan_spread=0.32)
    JINGLE(47, 1.5, vel=0.86, octave=0, pan_spread=0.25)
    JINGLE(55, 2.0, vel=0.7, octave=0, pan_spread=0.3)
    JINGLE(63, 2.0, vel=0.84, octave=0, pan_spread=0.25)
    for k, (beat, note) in enumerate(((2.0, 84), (2.5, 88), (3.0, 91), (3.5, 96))):
        BELL(71, beat, note, 0.6 + 0.08 * k, 0.5, 6.0, 2.0, 3.0, pan=(-0.3 if k % 2 == 0 else 0.3))
    JINGLE(84, 0.0, vel=0.95, octave=0, rewind_tag=True, pan_spread=0.3)
    # final rewind "ta-da" in A major: E6 A6 C#7
    for k, (beat, note) in enumerate(((1.0, 88), (1.0, 93), (1.5, 97))):
        BELL(87, beat, note, 0.72, 0.7, 5.5, 2.0, 3.2, pan=(-0.25 + 0.25 * k), time_off=0.0)

    # ---------------- chat blips during the breakdown (bars 40-47)
    notes_pool = [84, 86, 88, 91, 93, 96, 98]
    for b in range(40, 48):
        density = 0.34 if b < 44 else (0.28 if b < 46 else 0.18)
        for s in range(16):
            if rng.random() < density:
                note = int(rng.choice(notes_pool))
                pan = float(rng.uniform(-0.65, 0.65))
                vel = float(rng.uniform(0.42, 0.72)) * (1.0 if b < 46 else 0.85)
                BLIP(b, s, note, vel, pan)
                if rng.random() < 0.28 and s < 15:
                    BLIP(b, s + 1, note + int(rng.choice((-2, 0, 2, 3))), vel * 0.8, -pan)
                if rng.random() < 0.18:
                    BLIP(b, s, note - 12, vel * 0.55, pan * 0.5, 0.07, 44.0)
        if b in (41, 45):
            COIN(b, 2.0 if b == 41 else 1.0, 0.8 if b == 41 else 0.7)
        if b == 43:
            COIN(b, 2.5, 0.62)
    # a couple of notification "pops" in the verse / rewind
    for bar, step, note, pan in ((8, 4, 93, 0.45), (12, 10, 96, -0.45), (16, 4, 91, 0.35),
                                 (20, 10, 98, -0.3), (84, 6, 96, 0.4), (85, 12, 93, -0.4)):
        BLIP(bar, step, note, 0.42, pan, 0.065, 42.0)

    # ---------------- delay / space
    ir = make_reverb_ir(1.8, decay=3.6, predelay=0.016, damp=0.48, seed=83)
    wet = reverb_full(buf, ir, 0.20) + stereo_delay(buf, BEAT * 0.5, 0.34, 4, 0.22, True, 5200.0)
    out = buf + wet
    out = hp(out, 260.0, 2)
    return out


# =========================================================================== #
#  Song assembly
# =========================================================================== #
# (file stem, FL channel name, colour RGB, mix gain before arrangement envelope)
STEMS: list[tuple[str, str, tuple[int, int, int], float]] = [
    ("01_KICK",            "KICK",              (255, 92, 84),   0.1188),
    ("02_SNARE_CLAP",      "SNARE & CLAP",      (255, 148, 64),  0.1858),
    ("03_HATS_SHAKER",     "HATS & SHAKER",     (255, 214, 92),  0.1534),
    ("04_CYMBALS_PERC",    "CYMBALS & PERC",    (190, 140, 255), 0.1728),
    ("05_BASS",            "BASS",              (255, 64, 150),  0.1426),
    ("06_CHORDS_STABS",    "CHORDS & GUITAR",   (64, 210, 255),  0.1231),
    ("07_ARP_BELLS",       "ARP & BELLS",       (64, 255, 180),  0.3564),
    ("08_LEAD",            "HERO LEAD",         (255, 240, 102), 0.1814),
    ("09_BRASS_CHOPS",     "BRASS & CHOPS",     (255, 170, 50),  0.1728),
    ("10_PAD_CHOIR",       "PAD & CHOIR",       (130, 120, 255), 0.1188),
    ("11_FX",              "FX & TRANSITIONS",  (190, 190, 205), 0.2916),
    ("12_EAR_CANDY",       "EAR CANDY & CHAT",  (120, 255, 140), 0.4320),
]

# Arrangement automation baked into every stem (linear gain curve in dB)
DYNAMICS_DB: list[tuple[float, float]] = [
    (0.0, -3.6), (3.0, -2.8), (7.4, -1.6), (8.0, -2.1), (15.4, -1.8), (23.4, -0.4),
    (24.0, 0.0), (39.3, 0.0), (40.0, -4.0), (43.5, -3.6), (45.5, -1.8), (47.4, -0.2),
    (48.0, 0.0), (63.2, 0.0), (64.0, -2.5), (69.5, -1.7), (71.5, -0.4), (72.0, 0.35),
    (83.0, 0.35), (84.0, -1.2), (87.2, -1.0), (87.9, -3.2), (88.0, -3.6),
]


def dynamics_envelope() -> np.ndarray:
    """Smooth section-level level automation across the song (length N)."""
    xs = np.array([k for k, _ in DYNAMICS_DB]) / BARS * N
    ys = np.array([v for _, v in DYNAMICS_DB])
    pos = np.arange(N, dtype=np.float64)
    idx = np.clip(np.searchsorted(xs, pos, side="right") - 1, 0, len(xs) - 2)
    x0, x1 = xs[idx], xs[idx + 1]
    u = np.clip((pos - x0) / np.maximum(1.0, x1 - x0), 0.0, 1.0)
    # cosine interpolation for click-free gain moves
    u = 0.5 - 0.5 * np.cos(np.pi * u)
    db = ys[idx] * (1.0 - u) + ys[idx + 1] * u
    return 10.0 ** (db / 20.0)


def build_stems(stems_dir: Path, verbose: bool = True, save_preview: bool = True):
    """Synthesize every stem, apply mix gains + arrangement automation, write WAVs."""
    stems_dir = Path(stems_dir)
    stems_dir.mkdir(parents=True, exist_ok=True)
    env = dynamics_envelope()

    def log(msg: str):
        if verbose:
            print(msg, flush=True)

    log("[music] rendering drums...")
    drums, kicks = build_drums(verbose=False)
    rendered: dict[str, np.ndarray] = {
        "01_KICK": drums["kick"],
        "02_SNARE_CLAP": drums["snare"],
        "03_HATS_SHAKER": drums["hats"],
        "04_CYMBALS_PERC": drums["perc"],
    }
    del drums

    for key, fn, needs_kicks in (
        ("05_BASS", build_bass, True),
        ("06_CHORDS_STABS", build_chords, True),
        ("07_ARP_BELLS", build_arp, True),
        ("08_LEAD", build_lead, False),
        ("09_BRASS_CHOPS", build_brass, True),
        ("10_PAD_CHOIR", build_pad, True),
        ("11_FX", build_fx, True),
        ("12_EAR_CANDY", build_candy, False),
    ):
        log(f"[music] rendering {key}...")
        rendered[key] = fn(kicks) if needs_kicks else fn()

    gains = {k: g for k, _, _, g in STEMS}
    names = {k: n for k, n, _, _ in STEMS}
    colors = {k: c for k, _, c, _ in STEMS}

    meta_stems = []
    preview = np.zeros((N, 2), dtype=np.float64)
    for key, name, color, gain in STEMS:
        buf = rendered.pop(key)
        if buf.shape != (N, 2):
            raise ValueError(f"{key}: unexpected shape {buf.shape}")
        if np.isnan(buf).any() or np.isinf(buf).any():
            raise ValueError(f"{key}: NaN/Inf in stem")
        buf = buf * (gain * env[:, None])
        if key == "11_FX":
            # keep stacked transition impacts polite in the pre-master
            buf = np.tanh(buf * 1.15) / 1.15
        if key == "12_EAR_CANDY":
            buf = np.tanh(buf * 1.10) / 1.10
        peak = float(np.max(np.abs(buf)))
        if peak > 0.98:
            buf *= 0.98 / peak
        path = stems_dir / f"{key}.wav"
        sf.write(str(path), buf.astype(np.float32), SR, subtype="PCM_24")
        preview += buf
        meta_stems.append({
            "file": path.name, "name": name, "color": list(color), "gain": gain,
            "peak_db": round(peak_db(buf), 2), "rms_db": round(rms_db(buf), 2),
            "duration": SONG_SEC,
        })
        log(f"[music]   {key}.wav  peak {peak_db(buf):6.2f} dB  rms {rms_db(buf):6.2f} dB")
    if save_preview:
        sf.write(str(stems_dir.parent / "reference_sum.wav"), preview.astype(np.float32), SR, subtype="FLOAT")
    meta = {
        "title": "STREAM BREAKER (On Air Anthem)",
        "bpm": BPM, "bars": BARS, "beats": TOTAL_BEATS, "ppq": PPQ, "sample_rate": SR,
        "duration_sec": SONG_SEC, "sections": {k: {"start_bar": v[0], "end_bar": v[1]} for k, v in SECTIONS.items()},
        "stems": meta_stems, "preview_peak_db": round(peak_db(preview), 2), "preview_rms_db": round(rms_db(preview), 2),
    }
    (stems_dir.parent / "song.json").write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8")
    return preview, meta
