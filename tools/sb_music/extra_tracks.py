"""Additional original themes for Stream Breaker + short musical stingers.

* MENU    - «VIBESTREAM Tonight»   : 96 BPM, 40 bars (100 s), F major lounge / lo-fi city-pop.
* SANDBOX - «Builder's Playground» : 120 BPM, 32 bars (64 s), G major bouncy toy-funk.
* Stingers: start / victory / fail / trend (short WAV cues played on top of the loop).

Every loop is synthesized into stems, summed and rendered by FL Studio 2026
(see fl_project.py) and mastered by master.py, exactly like the main theme.
"""
from __future__ import annotations

import json
from pathlib import Path

import numpy as np
import soundfile as sf

from .dsp import (
    SR, TWO_PI, midi_to_hz, db_to_lin, add_into, add_at_sec, to_pan, pan_gains,
    fade_edges, n_of, lp, hp, bp, shelf, peak_eq, drive, reverb_full, stereo_delay,
    chorus, sidechain_env, make_reverb_ir, normalize_peak, rms_db, peak_db, env_perc,
    env_adsr, t_arr,
)
from . import voices as vc
from .score import _ks_strum


# =========================================================================== #
#  Helpers
# =========================================================================== #
class Track:
    def __init__(self, title: str, bpm: float, bars: int, key: str = "C"):
        self.title = title
        self.bpm = float(bpm)
        self.beat = 60.0 / self.bpm
        self.bar = 4.0 * self.beat
        self.bars = int(bars)
        self.beats = self.bars * 4
        self.dur = self.bars * self.bar
        self.N = int(round(self.dur * SR))
        self.key = key

    def t(self, bar: float, beat: float = 0.0) -> float:
        return (bar * 4.0 + beat) * self.beat

    def idx(self, bar: float, beat: float = 0.0) -> int:
        return int(round(self.t(bar, beat) * SR)) % self.N

    def dd(self, beats: float) -> float:
        return beats * self.beat


def balance_stems(stems: dict[str, np.ndarray], targets: dict[str, float], peak_cap: float = 0.89) -> float:
    """Scale every stem to a target full-track RMS (dBFS), then keep the sum under peak_cap."""
    for k, target in targets.items():
        if k not in stems:
            continue
        b = stems[k]
        cur = rms_db(b)
        if cur < -80:
            continue
        b *= db_to_lin(target - cur)
        pk = float(np.max(np.abs(b)))
        if pk > peak_cap:
            b *= peak_cap / pk
    total = np.sum(list(stems.values()), axis=0)
    pk = float(np.max(np.abs(total)))
    g = 1.0
    if pk > peak_cap:
        g = peak_cap / pk
        for k in stems:
            stems[k] *= g
    return g


def _reverb_mix(x: np.ndarray, wet_hall=0.2, wet_room=0.1, delay=None, hall_seed=11) -> np.ndarray:
    out = x.copy()
    if wet_hall > 0:
        ir = make_reverb_ir(2.6, decay=2.8, predelay=0.024, damp=0.58, seed=hall_seed)
        out += reverb_full(x, ir, wet=wet_hall)
    if wet_room > 0:
        ir2 = make_reverb_ir(1.1, decay=5.0, predelay=0.01, damp=0.5, seed=hall_seed + 1)
        out += reverb_full(x, ir2, wet=wet_room)
    if delay:
        d_time, fb, taps, mix = delay
        out += stereo_delay(x, d_time, fb, taps, mix, True, 5000.0)
    return out


# =========================================================================== #
#  MENU THEME — «VIBESTREAM Tonight»
# =========================================================================== #
M_TITLE = "VIBESTREAM Tonight"
M_BPM = 96.0
M_BARS = 40
M_CHORDS = {
    "Fmaj7": [53, 57, 60, 64, 69],
    "Dm7":   [50, 57, 60, 65, 69],
    "Gm7":   [55, 58, 62, 65, 70],
    "C7":    [48, 55, 58, 64, 67],
    "Bbmaj7": [58, 62, 65, 69, 74],
}
M_ROOTS = {"Fmaj7": 41, "Dm7": 38, "Gm7": 43, "C7": 36, "Bbmaj7": 34}
M_A = ["Fmaj7", "Dm7", "Gm7", "C7", "Fmaj7", "Dm7", "Bbmaj7", "C7"]
M_B = ["Dm7", "Gm7", "C7", "Fmaj7", "Bbmaj7", "Gm7", "C7", "C7"]
M_BARS_CH = (
    ["Fmaj7", "Fmaj7", "Dm7", "C7"] + M_A + M_B + M_A +
    ["Bbmaj7", "Gm7", "C7", "C7"] + M_B[:4] + ["Bbmaj7", "Gm7", "C7", "C7"]
)
assert len(M_BARS_CH) == M_BARS

M_MEL_A = [
    [(0.0, .5, 69), (.5, .5, 72), (1.0, 1.5, 76), (2.5, .5, 74), (3.0, 1.0, 72)],
    [(0.0, .75, 74), (.75, .25, 77), (1.0, 1.0, 76), (2.0, 1.0, 72), (3.0, 1.0, 69)],
    [(0.0, .5, 70), (.5, .5, 74), (1.0, 1.0, 79), (2.0, .5, 77), (2.5, .5, 74), (3.0, 1.0, 70)],
    [(0.0, .75, 72), (.75, .25, 76), (1.0, 1.5, 79), (2.5, .5, 76), (3.0, .5, 74), (3.5, .5, 72)],
    [(0.0, .5, 69), (.5, .5, 72), (1.0, 1.0, 76), (2.0, .75, 77), (2.75, .25, 76), (3.0, 1.0, 72)],
    [(0.0, .75, 74), (.75, .25, 77), (1.0, 1.0, 81), (2.0, 1.0, 79), (3.0, 1.0, 77)],
    [(0.0, .75, 74), (.75, .25, 77), (1.0, .75, 81), (1.75, .25, 79), (2.0, 1.0, 77), (3.0, .5, 74), (3.5, .5, 72)],
    [(0.0, 1.0, 76), (1.0, .5, 74), (1.5, .5, 72), (2.0, 1.5, 72)],
]
M_MEL_B = [
    [(0.0, .5, 69), (.5, .5, 74), (1.0, 1.0, 77), (2.0, .5, 76), (2.5, .5, 74), (3.0, 1.0, 69)],
    [(0.0, .5, 70), (.5, .5, 74), (1.0, 1.0, 79), (2.0, .75, 77), (2.75, .25, 74), (3.0, 1.0, 70)],
    [(0.0, .5, 72), (.5, .5, 76), (1.0, .75, 79), (1.75, .25, 82), (2.0, 1.0, 81), (3.0, 1.0, 79)],
    [(0.0, 1.5, 77), (1.5, .5, 76), (2.0, 1.5, 72), (3.5, .5, 69)],
    [(0.0, .5, 74), (.5, .5, 77), (1.0, 1.0, 81), (2.0, .5, 79), (2.5, .5, 77), (3.0, .5, 74), (3.5, .5, 72)],
    [(0.0, .5, 70), (.5, .5, 74), (1.0, 1.0, 79), (2.0, .5, 81), (2.5, .5, 79), (3.0, 1.0, 77)],
    [(0.0, 1.0, 76), (1.0, .5, 79), (1.5, .5, 76), (2.0, 1.5, 72)],
]
M_MEL_BREAK = [
    [(0.0, 1.5, 69), (1.5, .5, 74), (2.0, 1.2, 77)],
    [(0.0, .5, 74), (.5, .5, 77), (1.0, 1.2, 79)],
    [(0.0, 1.5, 76), (1.5, .5, 79), (2.0, 1.2, 76)],
    [(0.0, .5, 74), (.5, 1.0, 72)],
]
M_MEL_OUTRO = [
    [(0.0, .5, 74), (.5, .5, 77), (1.0, .5, 81), (1.5, .5, 79), (2.0, .5, 77), (2.5, .5, 74), (3.0, .5, 72), (3.5, .5, 74)],
    [(0.0, .5, 70), (.5, .5, 74), (1.0, 1.0, 79), (2.0, .5, 77), (2.5, .5, 74), (3.0, 1.0, 70)],
    [(0.0, .5, 72), (.5, .5, 76), (1.0, .5, 79), (1.5, .5, 76), (2.0, .5, 74), (2.5, .5, 72), (3.0, 1.0, 67)],
    [(0.0, .5, 67), (.5, .5, 72), (1.0, 1.5, 76)],
]


def _menu_section(bar: int) -> str:
    if bar < 4: return "intro"
    if bar < 12: return "A1"
    if bar < 20: return "B1"
    if bar < 28: return "A2"
    if bar < 32: return "break"
    if bar < 36: return "B2"
    return "outro"


def _menu_arp_tones(chord: str) -> list[int]:
    out = set()
    for n in M_CHORDS[chord][:4]:
        for o in (12, 24, 36):
            if 69 <= n + o <= 88:
                out.add(n + o)
    return sorted(out)


def build_menu_stems(stems_dir: Path, verbose: bool = True) -> tuple[np.ndarray, dict]:
    tr = Track(M_TITLE, M_BPM, M_BARS, "F major")
    N, beat_s = tr.N, tr.beat
    stems: dict[str, np.ndarray] = {}
    rng = np.random.default_rng(9601)

    # ---------------- DRUMS ------------------------------------------------
    kick = np.zeros((N, 2)); snare = np.zeros((N, 2)); hats = np.zeros((N, 2)); perc = np.zeros((N, 2))
    kicks: list[float] = []
    c_kick = vc.kick(50.0, 140.0, 28.0, 4.6, 0.5, 0.26, 1.55, 21)
    c_soft = vc.kick_soft(46.0, 0.48, 22)
    c_snare = vc.snare(0.26, 175.0, 0.42, 0.72, 23)
    c_ghost = vc.snare(0.14, 195.0, 0.3, 0.5, 24) * 0.55
    c_clap = vc.clap(0.34, 25, 0.9)
    c_rim = vc.rimshot(26)
    c_wood = vc.woodblock(920.0, 27)
    c_ch = [vc.hat_closed(0.085, 72.0, 30 + i, 0.95 + 0.03 * i) for i in range(4)]
    c_oh = [vc.hat_open(0.38, 12.5, 35 + i) for i in range(2)]
    c_sh = [vc.shaker(0.12, 0.014, 32.0, 40 + i) for i in range(2)]
    c_tamb = [vc.tambourine(0.24, 45 + i) for i in range(2)]
    c_ride = vc.ride(1.0, 46)
    c_crash = [vc.crash(2.0, 3.0, 47 + i) for i in range(2)]
    c_toms = [vc.tom(f, 0.33, 50 + i) for i, f in enumerate((160.0, 120.0, 92.0))]
    c_cow = vc.cowbell(520.0, 0.22, 53)

    def K(bar, beat, vel=0.8, soft=False, duck=True):
        t = tr.t(bar, beat)
        add_into(kick, c_soft if soft else c_kick, int(round(t * SR)) % N, vel)
        if duck: kicks.append(t % tr.dur)

    def SN(bar, beat, vel=0.7, clap=True, ghost=False, off=0.0):
        t = tr.t(bar, beat) + off
        add_into(snare, c_ghost if ghost else c_snare, int(round(t * SR)) % N, vel * (0.55 if ghost else 0.62))
        if clap and not ghost:
            add_into(snare, to_pan(c_clap, -0.2), int(round(t * SR)) % N, vel * 0.34)
            add_into(snare, to_pan(c_clap, 0.23), int(round((t + 0.006) * SR)) % N, vel * 0.28)

    def HAT(bar, beat, vel=0.5, kind="c", pan=0.12, var=None):
        t = tr.t(bar, beat) + rng.uniform(-0.002, 0.002)
        i = int(rng.integers(0, 4)) if var is None else var
        add_into(hats, to_pan(c_ch[i] if kind == "c" else c_oh[i % 2], pan), int(round(t * SR)) % N, vel)

    def SH(bar, beat, vel=0.28, pan=-0.28, var=0):
        add_into(hats, to_pan(c_sh[var % 2], pan), tr.idx(bar, beat + rng.uniform(-0.002, 0.002)), vel)

    def P(bar, beat, sample, vel=0.6, pan=0.0):
        add_into(perc, sample if sample.ndim == 2 else to_pan(sample, pan), tr.idx(bar, beat), vel)

    def groove(bar, level=1.0, busy=False, fill=0):
        swing = 0.045
        # drums: lazy boom-bap / two-step
        K(bar, 0.0, 0.82 * level)
        K(bar, 1.75, 0.58 * level, soft=True, duck=False)
        K(bar, 2.5, 0.76 * level)
        if busy and bar % 2 == 1:
            K(bar, 3.5, 0.46 * level, soft=True, duck=False)
        if busy and bar % 4 == 2:
            K(bar, 3.25, 0.34 * level, soft=True, duck=False)
        SN(bar, 1.0, 0.72 * level)
        SN(bar, 3.0, 0.78 * level)
        if busy:
            SN(bar, 2.25, 0.4 * level, ghost=True)
            if bar % 2 == 0:
                SN(bar, 3.75, 0.32 * level, ghost=True)
        # swung closed hats, 16th skeleton
        for s, v in enumerate((0.72, 0.0, 0.5, 0.3, 0.66, 0.0, 0.48, 0.3, 0.72, 0.0, 0.5, 0.34, 0.68, 0.0, 0.5, 0.36)):
            if v <= 0:
                continue
            off = swing if s % 2 == 1 else 0.0
            HAT(bar, s * 0.25 + off, v * level, "c", pan=(0.14 if s % 4 else 0.06))
        HAT(bar, 2.5, 0.36 * level, "o", pan=-0.16)
        if busy:
            HAT(bar, 1.5, 0.28 * level, "o", pan=-0.12)
        for s in range(16):
            off = swing if s % 2 == 1 else 0.0
            SH(bar, s * 0.25 + off, (0.3 if s % 4 == 0 else 0.22) * level, pan=-0.3, var=s % 2)
        P(bar, 1.0, to_pan(c_tamb[bar % 2], 0.34), 0.3 * level)
        P(bar, 3.0, to_pan(c_tamb[(bar + 1) % 2], 0.36), 0.28 * level)
        P(bar, 0.75, c_wood, 0.32 * level, -0.34)
        P(bar, 2.5, c_wood, 0.38 * level, 0.32)
        if busy:
            for bt in (0.0, 1.0, 2.0, 3.0):
                P(bar, bt, c_ride, 0.24 * level, -0.26)
            if bar % 2 == 1:
                P(bar, 3.5, c_cow, 0.24 * level, 0.28)
        if fill:
            steps = (3.0, 3.25, 3.5, 3.75) if fill == 1 else (2.5, 2.75, 3.0, 3.25, 3.5, 3.75)
            for i, bt in enumerate(steps):
                if fill == 1:
                    SN(bar, bt, 0.34 + 0.16 * i, clap=False, ghost=True)
                else:
                    P(bar, bt, c_toms[i % 3], 0.42 + 0.07 * i, -0.35 + 0.3 * (i % 3))

    # intro
    for b in range(4):
        if b == 0:
            for s in range(0, 16, 2):
                SH(b, s * 0.25, 0.22, -0.28, s % 2)
            P(b, 2.5, c_wood, 0.42, 0.3)
            P(b, 1.0, c_rim, 0.32, -0.25)
        elif b == 1:
            K(b, 0.0, 0.62, soft=True); K(b, 2.5, 0.5, soft=True)
            SN(b, 1.0, 0.42, clap=True); SN(b, 3.0, 0.46, clap=True)
            for s in range(0, 16, 2):
                HAT(b, s * 0.25 + (0.045 if (s // 2) % 2 else 0.0), 0.42, "c", pan=0.12)
                SH(b, s * 0.25, 0.24, -0.28, s % 2)
            P(b, 2.5, c_wood, 0.36, 0.3)
        else:
            groove(b, 0.78, busy=False)
    # main sections
    for b in range(4, 12):
        groove(b, 0.92, busy=False, fill=1 if b == 11 else 0)
    for b in range(12, 20):
        groove(b, 0.98, busy=True, fill=1 if b == 19 else 0)
    for b in range(20, 28):
        groove(b, 1.0, busy=True, fill=2 if b == 27 else 0)
    # break 28-31
    for b in range(28, 32):
        K(b, 0.0, 0.8 if b < 30 else 0.72, soft=False)
        K(b, 2.5, 0.66, soft=True, duck=False)
        if b >= 30:
            K(b, 1.75, 0.48, soft=True, duck=False)
            SN(b, 1.0, 0.5, clap=True)
        SN(b, 3.0, 0.66, clap=True)
        if b < 30:
            P(b, 0.0, c_rim, 0.42, 0.28)
            P(b, 1.5, c_wood, 0.36, -0.3)
            P(b, 3.75, c_rim, 0.3, -0.22)
        for s in range(0, 16, 2):
            HAT(b, s * 0.25 + (0.045 if (s // 2) % 2 else 0.0), 0.4 if b < 30 else 0.5, "c", pan=0.12)
            SH(b, s * 0.25, 0.22, -0.28, s % 2)
        if b >= 30:
            for s in range(0, 16):
                SH(b, s * 0.25 + 0.045 * (s % 2), 0.2 + 0.012 * (s + (b - 30) * 16), -0.25, s % 2)
            for bt in (3.0, 3.25, 3.5, 3.75):
                SN(b, bt, 0.28 + 0.12 * (bt - 3.0) * 4.0, clap=False, ghost=True)
    # B2 + outro
    for b in range(32, 36):
        groove(b, 1.02, busy=True, fill=1 if b == 35 else 0)
    for b in range(36, 40):
        groove(b, 0.94, busy=False, fill=1 if b == 39 else 0)
    # soft crashes / swells
    for bar, vel, var in ((4, 0.45, 0), (12, 0.55, 1), (20, 0.6, 0), (32, 0.62, 1), (36, 0.45, 0)):
        add_into(perc, c_crash[var], tr.idx(bar, 0.0), vel)
    add_into(perc, c_crash[0], tr.idx(39, 2.0), 0.35)
    kick = drive(hp(kick, 30.0, 2) * 1.03, 1.12)
    snare = drive(shelf(hp(snare, 90.0, 2), 5000.0, 1.5, True) * 1.03, 1.12)
    hats = shelf(hp(hats, 300.0, 2), 7300.0, 1.8, True)
    perc = shelf(hp(perc, 140.0, 2), 6500.0, 1.2, True)
    stems.update({"01_KICK": kick, "02_SNARE_CLAP": snare, "03_HATS_SHAKER": hats, "04_ROOM_CYMBALS": perc})

    # ---------------- BASS -------------------------------------------------
    bass = np.zeros((N, 2))

    def B(bar, step, dur_steps, semi, vel=0.9, accent=False, style="funk", gap=0.05, slide=None):
        root = M_ROOTS[M_BARS_CH[bar]]
        dur_s = max(0.08, dur_steps * 0.25 * beat_s - gap)
        sig = vc.bass_note(root, dur_s, semi, vel * 0.82, style, accent, slide)
        add_into(bass, sig, tr.idx(bar, step * 0.25), 1.0)

    m_funk_a = [(0, 7.0, 0, 0.92, True), (10, 1.6, 0, 0.62, False), (13, 0.75, 12, 0.6, False),
                (15, 0.9, 7, 0.52, False)]
    m_funk_b = [(0, 5.0, 0, 0.92, True), (6, 1.5, 0, 0.6, False), (8, 1.0, 12, 0.64, False),
                (11, 0.8, 7, 0.56, False), (14, 1.25, 12, 0.6, False), (15, 0.8, 10, 0.5, False)]
    for b in (2, 3):
        B(b, 0, 12, 0, 0.8, False, "sub", 0.1)
        B(b, 10, 1.2, 12, 0.45, False, "funk")
    for b in range(4, 40):
        sec = _menu_section(b)
        if sec == "break" and b < 30:
            B(b, 0, 9.0, 0, 0.8, False, "sub", 0.1)
            B(b, 10, 4.5, 0, 0.7, False, "sub", 0.1)
            B(b, 4, 1.0, 0, 0.48, False, "funk")
            B(b, 12, 0.8, 12, 0.46, False, "funk")
        else:
            pat = m_funk_a if b % 2 == 0 else m_funk_b
            if sec == "break":
                pat = [(0, 5.0, 0, 0.9, True), (6, 1.5, 0, 0.62, False), (8, 1.0, 12, 0.66, False),
                       (11, 0.75, 7, 0.58, False), (14, 1.25, 0, 0.66, False)]
            for step, ds, semi, vel, acc in pat:
                B(b, step, ds, semi, vel, acc, "funk")
            B(b, 0, 15, 0, 0.25, False, "sub", 0.1)
    bass *= sidechain_env(N, kicks, depth=0.18, tau=0.14)[:, None]
    bass = drive(hp(bass, 28.0, 2) * 1.02, 1.06)
    stems["05_BASS"] = bass

    # ---------------- RHODES KEYS -----------------------------------------
    rh = np.zeros((N, 2))

    def RH(bar, beat, dur_beats, vel=0.75, hi=False, top_only=False):
        notes = M_CHORDS[M_BARS_CH[bar]]
        if top_only:
            notes = [notes[-1] + (12 if hi else 0)]
        for k, n in enumerate(notes):
            sig = vc.rhodes_note(n + (12 if hi and k >= 3 else 0), max(0.15, tr.dd(dur_beats) - 0.05), vel * (0.95 if k < 2 else 0.82), 1.8)
            pan = -0.3 + 0.6 * k / max(1, len(notes) - 1)
            add_into(rh, to_pan(sig, pan), tr.idx(bar, beat) + int((0.02 * k) * SR), 1.0)

    for b in range(2, 40):
        sec = _menu_section(b)
        if sec == "break" and b < 30:
            RH(b, 0.0, 3.2, 0.74)
            RH(b, 2.75, 1.1, 0.5, top_only=True, hi=True)
        else:
            RH(b, 0.0, 2.1, 0.78)
            RH(b, 2.5, 1.25, 0.62)
            if sec in ("B1", "A2", "B2") and b % 2 == 1:
                RH(b, 3.75, 0.5, 0.42, top_only=True, hi=True)
    rh = chorus(rh, 11.0, 2.8, 0.3, 0.34)
    stems["06_RHODES"] = rh

    # ---------------- PAD --------------------------------------------------
    pad = np.zeros((N, 2))
    for b in range(0, 40):
        notes = [n for n in M_CHORDS[M_BARS_CH[b]][:4]]
        sec = _menu_section(b)
        lo = 620.0 + (b * 22.0 if sec == "intro" else 0.0) + (160.0 if sec in ("B1", "A2", "B2") else 0.0)
        hi = 1500.0 + (b * 80.0 if sec == "intro" else 0.0) + (450.0 if sec in ("B1", "A2", "B2") else 0.0)
        vel = 0.48 + (0.06 if sec in ("B1", "A2", "B2") else 0.0)
        sig = vc.supersaw_chord(notes, tr.dd(4.0) - 0.02, 0.16, 0.3, 0.9, 0.34, lo, hi, 0.42, 3, 9.0, vel, 120 + b, 1.18)
        add_into(pad, sig, tr.idx(b, 0.0))
    pad *= sidechain_env(N, kicks, depth=0.22, tau=0.14)[:, None]
    # pluck chord layer
    plk = np.zeros((N, 2))
    for b in range(4, 40):
        sec = _menu_section(b)
        if sec == "break" and b < 30:
            continue
        notes = M_CHORDS[M_BARS_CH[b]][1:5]
        for i, bt in enumerate((1.5, 3.5)):
            g = vc.pluck_chord(notes, tr.dd(0.32), 1550.0 + 150.0 * (i == 0), 10.0, 0.38, 300 + b * 3 + i, 0.18)
            add_into(plk, g, tr.idx(b, bt))
    plk *= (1.0 - 0.4 * (1.0 - sidechain_env(N, kicks, depth=0.2, tau=0.12)))[:, None]
    pad_ir = make_reverb_ir(2.8, decay=2.5, predelay=0.026, damp=0.62, seed=131)
    pad = pad + reverb_full(pad, pad_ir, 0.30)
    stems["07_PAD_STRINGS"] = pad + plk * 0.85

    # ---------------- ARP + BELLS -----------------------------------------
    arp = np.zeros((N, 2)); bells = np.zeros((N, 2))
    for b in range(40):
        sec = _menu_section(b)
        tones = _menu_arp_tones(M_BARS_CH[b])
        pat8 = [0, 2, 1, 3, 2, 4, 3, 2]
        if sec == "intro" and b == 0:
            continue
        for k, step in enumerate(range(0, 16, 2)):
            if sec in ("break",) and k in (2, 5):
                continue
            v = 0.42 if sec in ("intro", "break", "outro") else 0.52
            if sec in ("B1", "A2", "B2"):
                v += 0.06
            if step in (0, 8):
                v += 0.08
            sig = vc.chip_pluck(tones[min(pat8[k], len(tones) - 1)], 0.16, 0.25, v, 9.5)
            add_into(arp, to_pan(sig, 0.24 if k % 2 == 0 else -0.24), tr.idx(b, step * 0.25), 1.0)
        if sec in ("B1", "A2", "B2") or (sec == "intro" and b >= 2):
            for k, bt in enumerate((1.75, 3.25) if sec != "A1" else (3.25,)):
                note = tones[(k * 2 + int(b)) % len(tones)] + 12
                bsig = vc.fm_bell(note, 0.6, 2.0, 2.6, 7.5, 0.42)
                add_into(bells, to_pan(bsig, -0.35 if k % 2 == 0 else 0.35), tr.idx(b, bt), 1.0)
    arp = hp(arp, 160.0, 2) + stereo_delay(hp(arp, 160.0, 2), beat_s * 0.75, 0.32, 3, 0.20, True, 4800.0)
    arp += reverb_full(arp, make_reverb_ir(1.8, decay=3.8, predelay=0.014, damp=0.5, seed=133), 0.14)
    bells = bells + stereo_delay(bells, beat_s * 1.5, 0.36, 4, 0.24, True, 4600.0)
    bells += reverb_full(bells, make_reverb_ir(2.0, decay=3.4, predelay=0.018, damp=0.5, seed=134), 0.24)
    stems["08_ARP_BELLS"] = arp * 0.9 + bells * 1.0

    # ---------------- LEAD -------------------------------------------------
    hero = np.zeros((N, 2)); chip = np.zeros((N, 2)); rhl = np.zeros((N, 2))
    seedc = [7000]

    def add_mel(start_bar, phrase, vel=0.5, with_chip=True, with_rh=True, chip_add=0.42, bright=0.55, hero_vol=0.52):
        for i, bar_notes in enumerate(phrase):
            for bt, dur, note in bar_notes:
                seedc[0] += 1
                dur_s = tr.dd(dur)
                art = 0.92 if dur < 0.75 else 0.96
                hsig = vc.lead_note(note, max(0.08, dur_s * art - 0.02), vel, bright, 0.010 if dur >= 0.75 else 0.006, 0.10, seedc[0], 0.85)
                add_into(hero, hsig, tr.idx(start_bar + i, bt), hero_vol / 0.34 * 0.34)
                if with_chip:
                    cs = vc.chip_lead(note + 12, dur_s * 0.82, 0.25, vel * chip_add, 0.9 if dur >= 0.75 else 0.0)
                    add_into(chip, to_pan(cs, 0.16 if i % 2 == 0 else -0.16), tr.idx(start_bar + i, bt), 1.0)
                if with_rh:
                    rs = vc.rhodes_note(note, dur_s, vel * 0.74, 1.6)
                    add_into(rhl, to_pan(rs, -0.16), tr.idx(start_bar + i, bt), 1.0)

    # intro teaser (last two bars of A)
    for i, bar_notes in enumerate(M_MEL_A[:2]):
        for bt, dur, note in bar_notes:
            bsig = vc.fm_bell(note + 12, 0.8, 2.0, 2.2, 5.5, 0.42)
            add_into(chip, to_pan(bsig, 0.2 if i % 2 == 0 else -0.2), tr.idx(2 + i, bt), 0.75)
    add_mel(4, M_MEL_A, vel=0.5, with_chip=False, with_rh=True, hero_vol=0.5)
    add_mel(12, M_MEL_B, vel=0.52, with_chip=True, with_rh=True, chip_add=0.38, hero_vol=0.5)
    add_mel(20, M_MEL_A, vel=0.55, with_chip=True, with_rh=True, chip_add=0.46, hero_vol=0.54)
    add_mel(28, M_MEL_BREAK, vel=0.46, with_chip=False, with_rh=True, hero_vol=0.5)
    add_mel(32, M_MEL_B[:4], vel=0.55, with_chip=True, with_rh=True, chip_add=0.46, hero_vol=0.54)
    add_mel(36, M_MEL_OUTRO, vel=0.5, with_chip=True, with_rh=True, chip_add=0.4, hero_vol=0.5)
    hero = hero + reverb_full(hero, make_reverb_ir(2.4, decay=3.0, predelay=0.02, damp=0.55, seed=136), 0.22) + stereo_delay(hero, beat_s * 0.75, 0.28, 3, 0.12, True, 4500.0)
    chip = chip + stereo_delay(chip, beat_s * 0.75, 0.30, 3, 0.2, True, 4800.0) + reverb_full(chip, make_reverb_ir(1.8, decay=3.6, predelay=0.016, damp=0.5, seed=137), 0.16)
    rhl = chorus(rhl, 10.0, 2.4, 0.32, 0.25) + reverb_full(rhl, make_reverb_ir(1.6, decay=3.8, predelay=0.012, damp=0.55, seed=138), 0.16)
    stems["09_LEAD"] = hp(hero * 0.9 + chip * 0.8 + rhl * 0.95, 110.0, 2)

    # ---------------- FX + VINYL + CANDY ----------------------------------
    fx = np.zeros((N, 2))

    def JINGLE(bar, beat, vel=0.8, tag=False):
        seq = [(0.0, 0.25, 84, .8), (.25, .25, 88, .82), (.5, .25, 91, .86), (.75, .9, 96, 1.0)]
        if tag:
            seq = [(0.0, .25, 84, .8), (.25, .25, 88, .82), (.5, .25, 91, .86), (.75, .25, 88, .8), (1.0, 1.1, 96, 1.0)]
        for bt_off, dd, n, g in seq:
            sig = vc.fm_bell(n, 0.85 if g > .9 else 0.38, 2.0, 2.5, 5.5, vel * g * 0.65)
            sig = np.concatenate([sig, np.zeros(max(0, n_of(0.2) - len(sig)))])
            cp = vc.chip_pluck(n, 0.1, 0.25, vel * g * 0.5, 16.0)
            sig[: len(cp)] += 0.22 * cp
            add_into(fx, to_pan(sig, 0.2 if n % 2 else -0.2), tr.idx(bar, beat + bt_off), 1.0)

    JINGLE(0, 0.0, 0.85, tag=False)
    JINGLE(39, 2.0, 0.8, tag=True)
    JINGLE(3, 2.5, 0.5, tag=False)
    JINGLE(27, 2.5, 0.5, tag=False)
    # chat notification blips, sparse
    pool = [84, 88, 91, 93, 96]
    notif = [(1, 1.0), (5, 3.25), (9, 2.5), (13, 1.75), (17, 3.5), (21, 2.25), (24, 1.5), (29, 2.5), (33, 1.25), (37, 3.25), (39, 1.0)]
    for i, (bar, beat) in enumerate(notif):
        note = pool[i % len(pool)]
        nn = n_of(0.11); tt = np.arange(nn) / SR
        f = midi_to_hz(note)
        y = (np.sin(TWO_PI * f * tt) * 0.75 + 0.22 * vc.pulse_osc(f, nn, 0.25)) * np.exp(-tt * 42.0) * (1 - np.exp(-tt * 1400.0))
        add_into(fx, to_pan(fade_edges(y, 0.0006, 0.01), 0.45 if i % 2 else -0.45), tr.idx(bar, beat), 0.34)
    # soft reverse crashes / risers into sections
    for b, dur, g, seed in ((4, 1.6, .5, 141), (12, 1.7, .58, 142), (20, 1.8, .62, 143), (32, 1.9, .65, 144), (36, 1.4, .45, 145), (40, 1.8, .55, 146)):
        sig = vc.reverse_crash(dur, seed)
        add_at_sec(fx, sig, tr.t(b) - dur, g)
    for b, dur, g, seed in ((2.0, 5.0, .32, 147), (10.0, 5.0, .44, 148), (18.0, 5.0, .48, 149), (30.0, 5.0, .5, 150), (34.5, 3.75, .4, 151)):
        add_at_sec(fx, vc.riser(dur, 240.0, 5200.0, False, seed), tr.t(b), g)
    for b, dur, g, seed in ((4, 2.0, .35, 152), (12, 2.2, .42, 153), (20, 2.2, .42, 154), (32, 2.2, .45, 155)):
        add_at_sec(fx, vc.downlifter(dur, seed), tr.t(b), g)
        add_at_sec(fx, vc.sub_boom(0.9, 64.0, 34.0, 3.4), tr.t(b), 0.3)
    # vinyl crackle (circular)
    vinyl = np.zeros((N, 2))
    for _ in range(460):
        pos = int(rng.integers(0, N)); ln = int(rng.integers(8, 48))
        tt = np.arange(ln) / SR
        # band-limited click/pop
        f1 = rng.uniform(1300.0, 5200.0)
        click = np.sin(TWO_PI * f1 * tt + rng.uniform(0, 6.0)) * np.exp(-tt * rng.uniform(500.0, 1500.0)) * rng.uniform(0.15, 0.8)
        pan = rng.uniform(-0.7, 0.7)
        add_into(vinyl, to_pan(click, pan), pos, 1.0)
    # perfectly periodic hiss: random-phase spectrum inside 0.7-6.5 kHz, inverse FFT over the loop length
    n_freq = N // 2 + 1
    freqs = np.fft.rfftfreq(N, 1.0 / SR)
    band = (freqs >= 700.0) & (freqs <= 6500.0)
    hiss = np.zeros((N, 2))
    for chn in range(2):
        spec = np.zeros(n_freq, dtype=np.complex128)
        spec[band] = np.exp(1j * rng.uniform(0.0, TWO_PI, int(band.sum())))
        h = np.fft.irfft(spec, n=N)
        h /= max(1e-9, np.std(h))
        hiss[:, chn] = h * 0.022
    cycles = max(1, int(round(0.09 * tr.dur)))  # integer number of LFO cycles per loop
    tt = np.arange(N) / SR
    hiss *= (0.75 + 0.25 * np.sin(TWO_PI * cycles * tt / tr.dur))[:, None]
    vinyl = normalize_peak(vinyl, -22.0) + hiss * 0.6
    fx = fx + reverb_full(fx, make_reverb_ir(2.0, decay=3.4, predelay=0.018, damp=0.55, seed=156), 0.2)
    fx = hp(fx, 100.0, 2)
    stems["10_VINYL_FX_CANDY"] = fx + vinyl

    # ---------------- balance + write -------------------------------------
    targets = {"01_KICK": -24.5, "02_SNARE_CLAP": -29.0, "03_HATS_SHAKER": -35.0, "04_ROOM_CYMBALS": -32.0,
               "05_BASS": -26.0, "06_RHODES": -27.0, "07_PAD_STRINGS": -28.5, "08_ARP_BELLS": -34.0,
               "09_LEAD": -27.0, "10_VINYL_FX_CANDY": -33.0}
    g = balance_stems(stems, targets)
    names = {"01_KICK": ("KICK", (255, 92, 84)), "02_SNARE_CLAP": ("BRUSH SNARE & CLAP", (255, 148, 64)),
             "03_HATS_SHAKER": ("SWUNG HATS & SHAKER", (255, 214, 92)), "04_ROOM_CYMBALS": ("RIDE / CYMBALS / PERC", (190, 140, 255)),
             "05_BASS": ("WARM FUNK BASS", (255, 64, 150)), "06_RHODES": ("RHODES KEYS", (64, 210, 255)),
             "07_PAD_STRINGS": ("PAD & SOFT PLUCKS", (130, 120, 255)), "08_ARP_BELLS": ("CHIP ARP & BELLS", (64, 255, 180)),
             "09_LEAD": ("LOUNGE LEAD", (255, 240, 102)), "10_VINYL_FX_CANDY": ("VINYL, FX & CANDY", (190, 190, 205))}
    stems_dir.mkdir(parents=True, exist_ok=True)
    preview = np.zeros((N, 2)); meta_stems = []
    for key, buf in stems.items():
        peak = float(np.max(np.abs(buf)))
        if peak > 0.98: buf *= 0.98 / peak
        sf.write(str(stems_dir / f"{key}.wav"), buf.astype(np.float32), SR, subtype="PCM_24")
        preview += buf
        nm, col = names[key]
        meta_stems.append({"file": f"{key}.wav", "name": nm, "color": list(col), "gain": 1.0,
                           "peak_db": round(peak_db(buf), 2), "rms_db": round(rms_db(buf), 2), "duration": tr.dur})
    sf.write(str(stems_dir.parent / "reference_sum.wav"), preview.astype(np.float32), SR, subtype="FLOAT")
    meta = {
        "title": M_TITLE, "subtitle": "VIBESTREAM Tonight — меню, хабы и пролог",
        "bpm": tr.bpm, "bars": tr.bars, "beats": tr.beats, "ppq": 96, "sample_rate": SR,
        "duration_sec": tr.dur, "flp_name": "VibestreamTonight.flp",
        "genre": "Lo-fi city-pop / lounge electro", "key": tr.key,
        "sections": {"intro": (0, 4), "A1": (4, 12), "B1": (12, 20), "A2": (20, 28), "break": (28, 32), "B2": (32, 36), "outro": (36, 40)},
        "stems": meta_stems, "balance_scale": round(g, 4),
        "preview_peak_db": round(peak_db(preview), 2), "preview_rms_db": round(rms_db(preview), 2),
    }
    meta["sections"] = {k: {"start_bar": v[0], "end_bar": v[1]} for k, v in meta["sections"].items()}
    (stems_dir.parent / "song.json").write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8")
    if verbose:
        print(f"[menu] {len(stems)} stems -> {stems_dir}  preview peak {peak_db(preview):.2f} dBFS rms {rms_db(preview):.2f} dBFS", flush=True)
    return preview, meta


# =========================================================================== #
#  SANDBOX THEME — «Builder's Playground»
# =========================================================================== #
S_TITLE = "Builder's Playground"
S_BPM = 120.0
S_BARS = 32
S_CHORDS = {
    "G":  [55, 59, 62, 67, 71],
    "C":  [55, 60, 64, 67, 72],
    "D":  [57, 62, 66, 69, 74],
    "Em": [55, 59, 64, 67, 71],
    "Am": [57, 60, 64, 69, 72],
}
S_ROOTS = {"G": 43, "C": 36, "D": 38, "Em": 40, "Am": 45}
S_BARS_CH = (
    ["G", "G", "C", "D"] +
    ["G", "G", "C", "D", "G", "Em", "C", "D"] +
    ["Em", "C", "G", "D", "Em", "C", "Am", "D"] +
    ["G", "G", "C", "D", "G", "Em", "C", "D"] +
    ["G", "C", "D", "D"]
)
assert len(S_BARS_CH) == S_BARS

S_MEL_A = [
    [(0.0, .5, 67), (.5, .5, 71), (1.0, .5, 74), (1.5, .5, 79), (2.0, .5, 78), (2.5, .5, 76), (3.0, .5, 74)],
    [(0.0, .5, 71), (.5, .5, 74), (1.0, .75, 79), (1.75, .25, 81), (2.0, 1.0, 79), (3.0, .5, 74), (3.5, .5, 71)],
    [(0.0, .5, 72), (.5, .5, 76), (1.0, .5, 79), (1.5, .5, 76), (2.0, .5, 72), (2.5, .5, 74), (3.0, .5, 76), (3.5, .5, 79)],
    [(0.0, .75, 78), (.75, .25, 74), (1.0, .5, 69), (1.5, .5, 74), (2.0, .5, 78), (2.5, .5, 81), (3.0, .5, 78), (3.5, .5, 74)],
    [(0.0, .5, 79), (.5, .5, 78), (1.0, .5, 76), (1.5, .5, 74), (2.0, .5, 71), (2.5, .5, 74), (3.0, .5, 79)],
    [(0.0, .5, 76), (.5, .5, 79), (1.0, .5, 83), (1.5, .5, 81), (2.0, .75, 79), (2.75, .25, 76), (3.0, .5, 74), (3.5, .5, 76)],
    [(0.0, .5, 72), (.5, .5, 76), (1.0, .5, 79), (1.5, .5, 84), (2.0, .5, 83), (2.5, .5, 81), (3.0, .5, 79), (3.5, .5, 76)],
    [(0.0, .5, 74), (.5, .5, 78), (1.0, .75, 81), (1.75, .25, 79), (2.0, .5, 78), (2.5, .5, 76), (3.0, 1.0, 74)],
]
S_MEL_B = [
    [(0.0, .5, 71), (.5, .5, 76), (1.0, .5, 79), (1.5, .5, 83), (2.0, 1.0, 81), (3.0, 1.0, 79)],
    [(0.0, .5, 76), (.5, .5, 79), (1.0, .5, 84), (1.5, .5, 83), (2.0, .5, 79), (2.5, .5, 76), (3.0, 1.0, 79)],
    [(0.0, .5, 74), (.5, .5, 79), (1.0, .5, 83), (1.5, .5, 81), (2.0, 1.0, 79), (3.0, 1.0, 78)],
    [(0.0, .5, 81), (.5, .5, 78), (1.0, .5, 74), (1.5, .5, 76), (2.0, 1.0, 78), (3.0, 1.0, 81)],
    [(0.0, .75, 83), (.75, .25, 79), (1.0, .5, 76), (1.5, .5, 79), (2.0, .5, 83), (2.5, .5, 81), (3.0, .5, 79), (3.5, .5, 76)],
    [(0.0, .5, 79), (.5, .5, 76), (1.0, .5, 72), (1.5, .5, 76), (2.0, .5, 79), (2.5, .5, 81), (3.0, 1.0, 79)],
    [(0.0, .5, 69), (.5, .5, 72), (1.0, .5, 76), (1.5, .5, 81), (2.0, .5, 79), (2.5, .5, 76), (3.0, 1.0, 72)],
    [(0.0, .5, 74), (.5, .5, 78), (1.0, .5, 81), (1.5, .5, 83), (2.0, .5, 81), (2.5, .5, 78), (3.0, 1.0, 74)],
]
S_MEL_OUT = [
    [(0.0, .5, 79), (.5, .5, 78), (1.0, .5, 76), (1.5, .5, 74), (2.0, 1.0, 71)],
    [(0.0, .5, 72), (.5, .5, 76), (1.0, .5, 79), (1.5, .5, 76), (2.0, 1.0, 72)],
    [(0.0, .5, 74), (.5, .5, 78), (1.0, .5, 81), (1.5, .5, 83), (2.0, .5, 81), (2.5, .5, 78), (3.0, .5, 76), (3.5, .5, 74)],
    [(0.0, 1.0, 74), (1.0, .5, 71), (1.5, .5, 67), (2.0, 1.0, 67)],
]


def _sb_section(bar: int) -> str:
    if bar < 4: return "intro"
    if bar < 12: return "A1"
    if bar < 20: return "B1"
    if bar < 28: return "A2"
    return "outro"


def _sb_arp_tones(chord: str) -> list[int]:
    out = set()
    for n in S_CHORDS[chord][:4]:
        for o in (12, 24, 36):
            if 67 <= n + o <= 91:
                out.add(n + o)
    return sorted(out)


def build_sandbox_stems(stems_dir: Path, verbose: bool = True) -> tuple[np.ndarray, dict]:
    tr = Track(S_TITLE, S_BPM, S_BARS, "G major")
    N, beat_s = tr.N, tr.beat
    stems: dict[str, np.ndarray] = {}
    rng = np.random.default_rng(12001)

    # ---------------- DRUMS ------------------------------------------------
    kick = np.zeros((N, 2)); snare = np.zeros((N, 2)); hats = np.zeros((N, 2)); perc = np.zeros((N, 2))
    kicks: list[float] = []
    c_kick = vc.kick(53.0, 175.0, 36.0, 5.4, 0.5, 0.5, 1.85, 61)
    c_soft = vc.kick_soft(49.0, 0.45, 62)
    c_snare = vc.snare(0.28, 195.0, 0.55, 0.85, 63)
    c_ghost = vc.snare(0.13, 208.0, 0.35, 0.6, 64) * 0.55
    c_clap = vc.clap(0.35, 65, 1.02)
    c_clap2 = vc.clap(0.35, 66, 0.95)
    c_rim = vc.rimshot(67)
    c_wood = vc.woodblock(1180.0, 68)
    c_ch = [vc.hat_closed(0.085, 68.0, 70 + i, 1.0 + 0.03 * i) for i in range(4)]
    c_oh = [vc.hat_open(0.40, 11.5, 75 + i) for i in range(2)]
    c_sh = [vc.shaker(0.11, 0.011, 33.0, 80 + i) for i in range(2)]
    c_tamb = [vc.tambourine(0.24, 85 + i) for i in range(2)]
    c_ride = vc.ride(1.0, 86)
    c_crash = [vc.crash(2.0, 2.8, 87 + i) for i in range(2)]
    c_toms = [vc.tom(f, 0.34, 90 + i) for i, f in enumerate((172.0, 134.0, 100.0))]
    c_cow = vc.cowbell(560.0, 0.23, 93)
    c_wood_hi = vc.woodblock(1420.0, 94)

    def K(bar, beat, vel=0.9, soft=False, duck=True):
        t = tr.t(bar, beat)
        add_into(kick, c_soft if soft else c_kick, int(round(t * SR)) % N, vel * 0.82)
        if duck: kicks.append(t % tr.dur)

    def SN(bar, beat, vel=0.9, clap=True, ghost=False, off=0.0, cp=0.8):
        t = tr.t(bar, beat) + off
        add_into(snare, c_ghost if ghost else c_snare, int(round(t * SR)) % N, vel * (0.6 if ghost else 0.66))
        if clap and not ghost:
            add_into(snare, to_pan(c_clap, -0.18), int(round(t * SR)) % N, vel * 0.42 * cp)
            add_into(snare, to_pan(c_clap2, 0.22), int(round((t + 0.005) * SR)) % N, vel * 0.36 * cp)

    def HAT(bar, beat, vel=0.7, kind="c", pan=0.12, var=None):
        t = tr.t(bar, beat) + rng.uniform(-0.002, 0.002)
        i = int(rng.integers(0, 4)) if var is None else var
        add_into(hats, to_pan(c_ch[i] if kind == "c" else c_oh[i % 2], pan), int(round(t * SR)) % N, vel)

    def SH(bar, beat, vel=0.3, pan=-0.3, var=0):
        add_into(hats, to_pan(c_sh[var % 2], pan), tr.idx(bar, beat + rng.uniform(-0.002, 0.002)), vel)

    def P(bar, beat, sample, vel=0.7, pan=0.0):
        add_into(perc, sample if sample.ndim == 2 else to_pan(sample, pan), tr.idx(bar, beat), vel)

    def groove(bar, level=1.0, busy=False, fill=0, half=False):
        K(bar, 0.0, 0.96 * level)
        K(bar, 1.5, 0.78 * level)
        K(bar, 2.5, 0.9 * level)
        if busy and bar % 2 == 1:
            K(bar, 3.25, 0.42 * level, soft=True, duck=False)
        if busy and bar % 4 == 0:
            K(bar, 3.75, 0.36 * level, soft=True, duck=False)
        SN(bar, 1.0, 0.9 * level, cp=0.9)
        SN(bar, 3.0, 0.94 * level, cp=0.92)
        if busy:
            SN(bar, 2.25, 0.42 * level, ghost=True)
            SN(bar, 3.75, 0.38 * level, ghost=True, off=0.0)
        for s, v in enumerate((0.86, 0.0, 0.55, 0.38, 0.78, 0.0, 0.5, 0.36, 0.84, 0.0, 0.55, 0.4, 0.78, 0.0, 0.52, 0.38)):
            if v > 0:
                HAT(bar, s * 0.25, v * level, "c", pan=(0.14 if s % 4 else 0.06))
        for bt in (0.5, 1.5, 2.5, 3.5):
            HAT(bar, bt, (0.56 if bt in (0.5, 2.5) else 0.44) * level, "o", pan=-0.16)
        for s in range(16):
            SH(bar, s * 0.25, (0.32 if s % 4 == 0 else 0.24) * level, pan=-0.32, var=s % 2)
        for bt in (0.5, 1.5, 2.5, 3.5):
            P(bar, bt, to_pan(c_tamb[int(bt * 2) % 2], 0.37), 0.34 * level)
        # toy wooden percussion
        for bt, smp, v, pan in ((0.75, c_wood, 0.5, -0.34), (1.5, c_cow, 0.34, 0.3), (2.25, c_wood_hi, 0.44, 0.32),
                                (2.5, c_cow, 0.3, 0.25), (3.25, c_wood, 0.36, -0.3)):
            P(bar, bt, smp, v * level, pan)
        if busy:
            for bt in (0.0, 1.0, 2.0, 3.0):
                P(bar, bt, c_ride, 0.3 * level, -0.28)
        if fill:
            if fill == 1:
                steps = (3.0, 3.25, 3.5, 3.75)
                for i, bt in enumerate(steps):
                    SN(bar, bt, 0.36 + 0.17 * i, clap=False, ghost=True)
            else:
                steps = (2.0, 2.25, 2.5, 2.75, 3.0, 3.25, 3.5, 3.75)
                for i, bt in enumerate(steps):
                    if i < 3:
                        SN(bar, bt, 0.32 + 0.08 * i, clap=False, ghost=True)
                    else:
                        P(bar, bt, c_toms[(i - 3) % 3], 0.5 + 0.08 * (i - 3), -0.36 + 0.3 * ((i - 3) % 3))

    # intro 0-3
    for b in range(4):
        if b == 0:
            for bt in (0.5, 1.5, 2.5, 3.5):
                P(b, bt, c_wood, 0.55, -0.3 if b % 2 else 0.3)
            for bt in (1.0, 3.0):
                SN(b, bt, 0.6, cp=0.55)
            for s in range(0, 16, 2):
                SH(b, s * 0.25, 0.25, -0.3, s % 2)
        elif b == 1:
            for bt in (0.0, 2.5):
                K(b, bt, 0.64, soft=True)
            for bt in (1.0, 3.0):
                SN(b, bt, 0.72, cp=0.7)
            for bt in (0.5, 1.5, 2.5, 3.5):
                P(b, bt, c_wood, 0.5, 0.3 if bt in (0.5, 2.5) else -0.3)
        else:
            groove(b, 0.76, busy=False)
    # A1
    for b in range(4, 12):
        groove(b, 0.94, busy=False, fill=1 if b == 11 else 0)
    # B1
    for b in range(12, 20):
        groove(b, 1.0, busy=True, fill=2 if b == 19 else 0)
    # A2
    for b in range(20, 28):
        groove(b, 1.02, busy=True, fill=2 if b == 27 else 0)
    # outro
    for b in range(28, 32):
        groove(b, 0.95, busy=False, fill=2 if b == 31 else 0)
    # crashes
    for bar, vel, var in ((4, 0.8, 0), (12, 0.85, 1), (20, 0.92, 0), (28, 0.65, 1)):
        add_into(perc, c_crash[var], tr.idx(bar, 0.0), vel)
    add_into(perc, c_crash[0], tr.idx(31, 2.0), 0.4)
    kick = drive(hp(kick, 30.0, 2) * 1.04, 1.15)
    snare = drive(shelf(hp(snare, 95.0, 2), 5200.0, 1.8, True) * 1.04, 1.15)
    hats = shelf(hp(hats, 320.0, 2), 7200.0, 2.0, True)
    perc = shelf(hp(perc, 140.0, 2), 6500.0, 1.6, True)
    stems.update({"01_KICK": kick, "02_SNARE_CLAP": snare, "03_HATS_SHAKER": hats, "04_PERC_CYMBALS": perc})

    # ---------------- BASS + TUBA -----------------------------------------
    bass = np.zeros((N, 2)); tuba = np.zeros((N, 2))

    def B(bar, step, ds, semi, vel=0.9, acc=False, style="funk", gap=0.03):
        root = S_ROOTS[S_BARS_CH[bar]]
        sig = vc.bass_note(root, max(0.06, ds * 0.25 * beat_s - gap), semi, vel * 0.86, style, acc)
        add_into(bass, sig, tr.idx(bar, step * 0.25), 1.0)

    def TB(bar, beat, dur, vel=0.85):
        root = S_ROOTS[S_BARS_CH[bar]] + 12
        add_into(tuba, to_pan(vc.tuba_note(root, max(0.07, tr.dd(dur) - 0.01), vel), -0.06), tr.idx(bar, beat), 1.0)

    sb_a = [(0, 1.5, 0, 0.95, True), (3, 0.5, 0, 0.55, False), (6, 0.75, 12, 0.78, False),
            (8, 0.9, 0, 0.84, False), (10, 0.5, 7, 0.72, False), (11, 0.5, 0, 0.62, False),
            (14, 0.9, 12, 0.82, True), (15, 0.5, 7, 0.6, False)]
    sb_b = [(0, 1.25, 0, 0.95, True), (2, 0.5, 0, 0.58, False), (3, 0.5, 12, 0.68, False),
            (6, 0.5, 7, 0.76, False), (8, 1.0, 0, 0.86, False), (10, 0.5, 12, 0.78, False),
            (11, 0.5, 0, 0.62, False), (13, 0.5, 7, 0.64, False), (14, 0.9, 12, 0.84, True), (15, 0.5, 0, 0.6, False)]
    for b in range(2, 4):
        B(b, 0, 12, 0, 0.8, False, "sub", 0.08)
    for b in range(4, 32):
        sec = _sb_section(b)
        for step, ds, semi, vel, acc in (sb_a if b % 2 == 0 else sb_b):
            B(b, step, ds, semi, vel * (1.0 if sec != "intro" else 0.85), acc, "funk")
        B(b, 0, 15, 0, 0.28, False, "sub", 0.08)
        # tuba oom-pah (enters with the groove, sits out the quiet intro bar 0)
        if b >= 2:
            for bt in (0.0, 2.0):
                TB(b, bt, 0.55, 0.82 if b >= 4 else 0.68)
            if sec in ("B1", "A2") and b % 2 == 1:
                TB(b, 3.25, 0.3, 0.62)
    bass *= sidechain_env(N, kicks, depth=0.2, tau=0.1)[:, None]
    bass = drive(hp(bass, 28.0, 2) * 1.03, 1.1)
    stems["05_BASS"] = bass
    tuba = hp(tuba, 45.0, 2)
    stems["06_TUBA_BRASS"] = tuba

    # ---------------- CHORDS + UKULELE ------------------------------------
    pad = np.zeros((N, 2)); plk = np.zeros((N, 2)); gtr = np.zeros((N, 2)); stabs = np.zeros((N, 2), dtype=np.float64)
    for b in range(0, 32):
        sec = _sb_section(b)
        notes = S_CHORDS[S_BARS_CH[b]]
        lo = 780.0 + (90.0 if sec in ("B1", "A2") else 0.0)
        hi = 2500.0 + (700.0 if sec in ("B1", "A2") else 0.0)
        sig = vc.supersaw_chord(notes[:4], tr.dd(4.0) - 0.02, 0.04, 0.24, 0.84, 0.2, lo, hi, 0.58, 5, 12.0, 0.68, 200 + b, 1.05)
        add_into(pad, sig, tr.idx(b, 0.0))
        # bright off-beat plucks
        for i, bt in enumerate((0.5, 1.5, 2.5, 3.5)):
            if sec == "intro" and b < 2 and bt in (0.5, 2.5):
                continue
            v = (0.72 if sec in ("A1", "outro") else 0.8) * (1.0 if i % 2 == 0 else 0.86)
            g = vc.pluck_chord(notes[1:5], tr.dd(0.32), 2700.0 + 180.0 * i, 11.5, v, 400 + b * 5 + i, 0.4)
            add_into(plk, g, tr.idx(b, bt), 1.0)
        # strummed ukulele-ish KS chords, double-tracked
        upper = [n + 12 for n in notes[1:4]]
        for i, bt in enumerate((0.0, 1.5, 2.5, 3.5) if not (sec == "intro" and b == 0) else (1.5, 2.5)):
            v = 0.8 if i == 0 else 0.72
            if sec in ("B1", "A2"):
                v *= 1.08
            dur = 0.34 if i == 0 else 0.28
            a_str = _ks_strum(upper, tr.dd(dur), v, -0.42, 500 + b * 11 + i, 0.58, 0.974, 0.005)
            b_str = _ks_strum(upper, tr.dd(dur), v * 0.9, 0.42, 601 + b * 11 + i, 0.58, 0.974, 0.007)
            add_into(gtr, a_str, tr.idx(b, bt), 1.0)
            add_into(gtr, b_str, tr.idx(b, bt) + 96, 1.0)
        if sec in ("A1", "B1", "A2", "outro") and b >= 4:
            st = [(0.75, 0.24, 0.58), (2.25, 0.24, 0.54)] if sec != "A2" else [(0.75, 0.24, 0.62), (1.5, 0.26, 0.72), (2.75, 0.24, 0.62), (3.5, 0.26, 0.76)]
            for i, (bt, db, v) in enumerate(st):
                add_into(stabs, vc.brass_note(notes[2 + (i % 2)], tr.dd(db) - 0.01, v, "stab", 700 + b * 5 + i), tr.idx(b, bt), 1.0)
    duck = sidechain_env(N, kicks, depth=0.34, tau=0.11)
    pad *= duck[:, None]; plk *= (1 - 0.5 * (1 - duck))[:, None]; gtr *= np.sqrt(duck)[:, None]
    ir_hall = make_reverb_ir(2.2, decay=3.0, predelay=0.02, damp=0.58, seed=211)
    ir_room = make_reverb_ir(0.9, decay=5.5, predelay=0.009, damp=0.5, seed=212)
    ch = (pad + reverb_full(pad, ir_hall, 0.25) + plk + reverb_full(plk, ir_room, 0.1) + stereo_delay(plk, beat_s * 0.75, 0.28, 3, 0.1, True, 5200.0)) * 0.95
    ch += gtr + reverb_full(gtr, ir_room, 0.12)
    stabs = stabs + reverb_full(stabs, ir_room, 0.14) + stereo_delay(stabs, beat_s * 0.75, 0.26, 2, 0.08, True, 4800.0)
    stems["07_CHORDS_GUITAR"] = hp(ch, 90.0, 2)
    # brass + vocal chops share a dedicated buffer via 06_TUBA_BRASS? keep separate from tuba to balance:
    # we mix stabs and vox later into 06_TUBA_BRASS -> no: tuba + brass is natural, store in 06.
    vox = np.zeros((N, 2))
    for b in range(4, 32):
        sec = _sb_section(b)
        notes = S_CHORDS[S_BARS_CH[b]]
        if sec in ("B1", "A2", "outro") or (sec == "A1" and b >= 8):
            for i, bt in enumerate((1.5, 3.5) if sec in ("A1", "outro") else (0.5, 1.5, 3.5)):
                vowel = "hey" if i != 1 else ("oh" if b % 2 == 0 else "ah")
                vs = vc.vox_chop(notes[3 + (i % 2)], tr.dd(0.28) - 0.008, vowel, 0.7, 800 + b * 5 + i, 0.2)
                add_into(vox, to_pan(vs, -0.3 + 0.3 * i), tr.idx(b, bt), 1.0)
    vox = vox + reverb_full(vox, ir_hall, 0.22) + stereo_delay(vox, beat_s * 0.5, 0.3, 3, 0.16, True, 5000.0)
    stems["06_TUBA_BRASS"] = hp(tuba * 0.95 + stabs * 0.92 + vox * 1.1, 45.0, 2)
    stems["08_PAD"] = hp(pad * 0.7 + reverb_full(pad, ir_hall, 0.28) * 0.7, 80.0, 2)

    # ---------------- ARP + BELLS -----------------------------------------
    arp = np.zeros((N, 2)); bells = np.zeros((N, 2))
    p1 = [0, 1, 2, 3, 2, 1, 2, 3, 0, 1, 2, 3, 4, 3, 2, 1]
    p2 = [0, 2, 1, 3, 2, 4, 3, 2, 0, 2, 1, 3, 4, 3, 2, 1]
    for b in range(32):
        sec = _sb_section(b)
        tones = _sb_arp_tones(S_BARS_CH[b])
        if sec == "intro" and b == 0:
            continue
        if sec == "intro" or (sec == "outro" and b < 30):
            for k, step in enumerate(range(0, 16, 2)):
                idx = [0, 2, 1, 3, 2, 4, 3, 2][k] % len(tones)
                sig = vc.chip_pluck(tones[idx], 0.15, 0.125, 0.56, 10.5)
                add_into(arp, to_pan(sig, 0.24 if k % 2 == 0 else -0.24), tr.idx(b, step * 0.25), 1.0)
        else:
            pat = p1 if b % 2 == 0 else p2
            for s in range(16):
                v = (0.8 if s % 4 == 0 else 0.54) * (1.05 if sec == "A2" else 1.0)
                idx = pat[s] % len(tones)
                octv = 12 if (sec == "A2" and s in (6, 14)) else 0
                sig = vc.chip_pluck(tones[idx] + octv, 0.085, 0.125, v, 12.0)
                add_into(arp, to_pan(sig, 0.26 if s % 2 == 0 else -0.26), tr.idx(b, s * 0.25), 1.0)
        if b >= 2:
            for k, bt in enumerate((1.75, 3.25) if b >= 4 else (2.0, 3.0)):
                sig = vc.fm_bell(tones[(k + 2 + b) % len(tones)] + 12, 0.45, 3.01, 2.8, 8.0, 0.42)
                add_into(bells, to_pan(sig, -0.34 if k % 2 == 0 else 0.34), tr.idx(b, bt), 1.0)
    arp = hp(arp, 200.0, 2)
    arp = arp + stereo_delay(arp, beat_s * 0.75, 0.3, 3, 0.15, True, 5200.0) + reverb_full(arp, make_reverb_ir(1.4, decay=4.2, predelay=0.012, damp=0.5, seed=215), 0.1)
    bells = bells + stereo_delay(bells, beat_s * 1.0, 0.34, 4, 0.2, True, 4800.0) + reverb_full(bells, make_reverb_ir(1.6, decay=3.8, predelay=0.014, damp=0.5, seed=216), 0.2)
    stems["09_ARP_BELLS"] = arp * 0.9 + bells * 1.0

    # ---------------- LEAD -------------------------------------------------
    hero = np.zeros((N, 2)); chip = np.zeros((N, 2)); bell_lead = np.zeros((N, 2))
    seedc = [9000]

    def add_mel(start_bar, phrase, vel=0.82, bright=0.95, chip_vel=0.78, hero_vol=0.82, bell_double=False, chip_only=False):
        for i, bar_notes in enumerate(phrase):
            for bt, dur, note in bar_notes:
                seedc[0] += 1
                dur_s = tr.dd(dur)
                art = 0.9 if dur < 0.75 else 0.94
                if not chip_only:
                    hs = vc.lead_note(note, max(0.07, dur_s * art - 0.012), vel, bright, 0.014 if dur >= 0.5 else 0.006, 0.26, seedc[0], 1.0)
                    add_into(hero, hs, tr.idx(start_bar + i, bt), 1.0)
                cs = vc.chip_lead(note + 12, max(0.06, dur_s * 0.8), 0.25, chip_vel, 1.0 if dur >= 0.5 else 0.0)
                add_into(chip, to_pan(cs, 0.17 if i % 2 == 0 else -0.17), tr.idx(start_bar + i, bt), 1.0)
                if bell_double:
                    bs = vc.fm_bell(note + 24 if note + 24 <= 96 else note + 12, max(0.2, dur_s * 0.8), 3.01, 2.2, 7.0, 0.36)
                    add_into(bell_lead, to_pan(bs, -0.18 if i % 2 else 0.18), tr.idx(start_bar + i, bt), 1.0)

    # intro toy-box chip teaser (A motif, sparse)
    add_mel(0, S_MEL_A[:2] + S_MEL_A[4:6], vel=0.56, chip_vel=0.62, chip_only=True)
    add_mel(4, S_MEL_A, vel=0.8, bright=0.92, chip_vel=0.72, hero_vol=0.8)
    add_mel(12, S_MEL_B, vel=0.85, bright=0.96, chip_vel=0.8, hero_vol=0.84)
    add_mel(20, S_MEL_A, vel=0.88, bright=1.0, chip_vel=0.86, hero_vol=0.88, bell_double=True)
    add_mel(28, S_MEL_OUT, vel=0.84, bright=0.94, chip_vel=0.8, hero_vol=0.82, bell_double=True)
    ir_hall = make_reverb_ir(2.2, decay=3.1, predelay=0.02, damp=0.52, seed=217)
    ir_ch = make_reverb_ir(1.4, decay=4.3, predelay=0.012, damp=0.5, seed=218)
    hmix = hero * 0.82 + reverb_full(hero, ir_hall, 0.18) * 0.82 + stereo_delay(hero, beat_s * 0.75, 0.3, 3, 0.12, True, 5000.0) * 0.82
    cmix = chip * 0.74 + reverb_full(chip, ir_ch, 0.12) * 0.74 + stereo_delay(chip, beat_s * 0.5, 0.28, 3, 0.16, True, 5600.0) * 0.74
    bmix = bell_lead + stereo_delay(bell_lead, beat_s * 0.75, 0.3, 4, 0.2, True, 5200.0) + reverb_full(bell_lead, ir_ch, 0.2)
    stems["10_LEAD"] = hp(hmix * 0.8 + cmix * 0.72 + bmix * 0.8, 130.0, 2)

    # ---------------- FX + CANDY ------------------------------------------
    fx = np.zeros((N, 2))

    def JINGLE(bar, beat, vel=0.8, tag=False):
        seq = [(0.0, .25, 84, .8), (.25, .25, 88, .82), (.5, .25, 91, .86), (.75, .9, 96, 1.0)]
        if tag:
            seq = [(0.0, .25, 84, .8), (.25, .25, 88, .82), (.5, .25, 91, .86), (.75, .25, 88, .8), (1.0, 1.1, 96, 1.0)]
        for bt_off, dd, n, g in seq:
            sig = vc.fm_bell(n, 0.8 if g > .9 else 0.36, 2.0, 3.0, 6.0, vel * g * 0.6)
            cp = vc.chip_pluck(n, 0.1, 0.25, vel * g * 0.55, 16.0)
            if len(cp) > len(sig): sig = np.concatenate([sig, np.zeros(len(cp) - len(sig))])
            sig[: len(cp)] += 0.25 * cp
            add_into(fx, to_pan(sig, 0.2 if n % 2 else -0.2), tr.idx(bar, beat + bt_off), 1.0)

    JINGLE(0, 0.0, 0.85)
    JINGLE(2, 2.0, 0.5)
    JINGLE(11, 2.0, 0.8)
    JINGLE(27, 2.0, 0.8)
    JINGLE(31, 2.0, 0.85, tag=True)
    # reverse crashes into sections and a few cheeky cartoon accents
    for b, dur, g, seed in ((4, 1.5, .62, 221), (12, 1.5, .68, 222), (20, 1.5, .72, 223), (28, 1.2, .5, 224), (32, 1.5, .62, 225)):
        add_at_sec(fx, vc.reverse_crash(dur, seed), tr.t(b) - dur, g)
    for b, dur, g, seed in ((0.0, 3.8, .4, 226), (10.0, 3.8, .5, 227), (18.0, 3.8, .52, 228), (26.0, 3.8, .5, 229), (30.0, 3.8, .52, 230)):
        add_at_sec(fx, vc.riser(dur, 260.0, 6500.0, False, seed), tr.t(b), g)
    for b, dur, g, seed in ((4, 1.6, .42, 231), (12, 1.8, .5, 232), (20, 1.8, .52, 233), (28, 1.6, .42, 234)):
        add_at_sec(fx, vc.downlifter(dur, seed), tr.t(b), g)
        add_at_sec(fx, vc.sub_boom(0.9, 72.0, 34.0, 3.4), tr.t(b), 0.34)
    # cheeky slide whistle + boing
    add_at_sec(fx, vc.slide_whistle(0.6, 700.0, 1750.0, 0.3), tr.t(3, 2.0), 0.55)
    add_at_sec(fx, vc.boing(0.38, 210.0), tr.t(11, 3.0), 0.42)
    add_at_sec(fx, vc.slide_whistle(0.55, 900.0, 1700.0, 0.3), tr.t(19, 2.0), 0.48)
    add_at_sec(fx, vc.boing(0.34, 250.0), tr.t(27, 3.0), 0.42)
    add_at_sec(fx, vc.boing(0.4, 190.0), tr.t(31, 3.0), 0.48)
    # chat/candy pops
    for i, (bar, beat) in enumerate(((1, 2.5), (5, 3.5), (9, 1.25), (13, 3.0), (17, 2.25), (21, 1.0), (25, 3.5), (29, 1.5), (30, 3.0))):
        note = [88, 91, 93, 96, 91, 93, 96, 98, 91][i]
        nn = n_of(0.1); tt = np.arange(nn) / SR; f = midi_to_hz(note)
        y = (np.sin(TWO_PI * f * tt) * .75 + .25 * vc.pulse_osc(f, nn, .25)) * np.exp(-tt * 45.0) * (1 - np.exp(-tt * 1500.0))
        add_into(fx, to_pan(fade_edges(y, .0006, .01), .4 if i % 2 else -.4), tr.idx(bar, beat), 0.36)
    fx = hp(fx, 80.0, 2)
    stems["11_FX_CANDY"] = fx + reverb_full(fx, make_reverb_ir(1.8, decay=3.7, predelay=0.015, damp=0.55, seed=235), 0.16)

    # ---------------- balance + write -------------------------------------
    targets = {"01_KICK": -23.0, "02_SNARE_CLAP": -28.0, "03_HATS_SHAKER": -34.0, "04_PERC_CYMBALS": -31.0,
               "05_BASS": -25.5, "06_TUBA_BRASS": -27.5, "07_CHORDS_GUITAR": -27.5, "08_PAD": -31.0,
               "09_ARP_BELLS": -33.0, "10_LEAD": -26.5, "11_FX_CANDY": -34.0}
    g = balance_stems(stems, targets)
    names = {"01_KICK": ("STOMP KICK", (255, 92, 84)), "02_SNARE_CLAP": ("CLAP-STOMP SNARE", (255, 148, 64)),
             "03_HATS_SHAKER": ("HATS & SHAKER", (255, 214, 92)), "04_PERC_CYMBALS": ("TOY PERC & CYMBALS", (190, 140, 255)),
             "05_BASS": ("Bouncy Funk Bass".upper(), (255, 64, 150)), "06_TUBA_BRASS": ("TUBA, BRASS & CHOPS", (255, 170, 50)),
             "07_CHORDS_GUITAR": ("PLUCKS & UKULELE", (64, 210, 255)), "08_PAD": ("WARM PAD", (130, 120, 255)),
             "09_ARP_BELLS": ("CHIP ARP & BELLS", (64, 255, 180)), "10_LEAD": ("PLAYGROUND LEAD", (255, 240, 102)),
             "11_FX_CANDY": ("FX, JINGLES & CANDY", (190, 190, 205))}
    stems_dir.mkdir(parents=True, exist_ok=True)
    preview = np.zeros((N, 2)); meta_stems = []
    for key, buf in stems.items():
        peak = float(np.max(np.abs(buf)))
        if peak > 0.98: buf *= 0.98 / peak
        sf.write(str(stems_dir / f"{key}.wav"), buf.astype(np.float32), SR, subtype="PCM_24")
        preview += buf
        nm, col = names[key]
        meta_stems.append({"file": f"{key}.wav", "name": nm, "color": list(col), "gain": 1.0,
                           "peak_db": round(peak_db(buf), 2), "rms_db": round(rms_db(buf), 2), "duration": tr.dur})
    sf.write(str(stems_dir.parent / "reference_sum.wav"), preview.astype(np.float32), SR, subtype="FLOAT")
    meta = {
        "title": S_TITLE, "subtitle": "Builder's Playground — песочница и свободная игра",
        "bpm": tr.bpm, "bars": tr.bars, "beats": tr.beats, "ppq": 96, "sample_rate": SR,
        "duration_sec": tr.dur, "flp_name": "BuildersPlayground.flp",
        "genre": "Toy-funk / stomp-pop / chiptune", "key": tr.key,
        "sections": {"intro": (0, 4), "A1": (4, 12), "B1": (12, 20), "A2": (20, 28), "outro": (28, 32)},
        "stems": meta_stems, "balance_scale": round(g, 4),
        "preview_peak_db": round(peak_db(preview), 2), "preview_rms_db": round(rms_db(preview), 2),
    }
    meta["sections"] = {k: {"start_bar": v[0], "end_bar": v[1]} for k, v in meta["sections"].items()}
    (stems_dir.parent / "song.json").write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8")
    if verbose:
        print(f"[sandbox] {len(stems)} stems -> {stems_dir}  preview peak {peak_db(preview):.2f} dBFS rms {rms_db(preview):.2f} dBFS", flush=True)
    return preview, meta
