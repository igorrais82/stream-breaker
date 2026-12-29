"""DSP toolkit for the Stream Breaker soundtrack.

Pure NumPy / SciPy synthesis: band-limited oscillators, drum voices, filters,
impulse reverbs, delays, sidechain shaping and small mixing helpers.  All
functions work at 48 kHz (the stems are later summed and rendered by FL Studio).
"""
from __future__ import annotations

import numpy as np
from scipy import signal

SR = 48000
TWO_PI = 2.0 * np.pi


# --------------------------------------------------------------------------- #
#  Utilities
# --------------------------------------------------------------------------- #
def midi_to_hz(note: float) -> float:
    return 440.0 * (2.0 ** ((note - 69.0) / 12.0))


def db_to_lin(db: float) -> float:
    return float(10.0 ** (db / 20.0))


def lin_to_db(x: float) -> float:
    return float(20.0 * np.log10(max(abs(x), 1e-12)))


def t_arr(dur: float, sr: int = SR) -> np.ndarray:
    return np.arange(max(1, int(round(dur * sr)))) / sr


def n_of(dur: float, sr: int = SR) -> int:
    return max(1, int(round(dur * sr)))


def stereo(x: np.ndarray) -> np.ndarray:
    """Return an (n, 2) float64 array."""
    x = np.asarray(x, dtype=np.float64)
    if x.ndim == 1:
        return np.stack([x, x], axis=1)
    return x


def pan_gains(pan: float) -> tuple[float, float]:
    """Equal-power pan, pan in [-1, 1]."""
    pan = float(np.clip(pan, -1.0, 1.0))
    a = (pan + 1.0) * np.pi / 4.0
    return float(np.cos(a)), float(np.sin(a))


def to_pan(x: np.ndarray, pan: float = 0.0) -> np.ndarray:
    l, r = pan_gains(pan)
    return np.stack([x * l, x * r], axis=1)


def fade_edges(x: np.ndarray, a: float = 0.002, r: float = 0.01, sr: int = SR) -> np.ndarray:
    x = np.array(x, dtype=np.float64, copy=True)
    na, nr = min(len(x) // 2, int(a * sr)), min(len(x) // 2, int(r * sr))
    if na > 1:
        ramp = np.linspace(0.0, 1.0, na)
        if x.ndim == 2:
            x[:na] *= ramp[:, None]
        else:
            x[:na] *= ramp
    if nr > 1:
        ramp = np.linspace(1.0, 0.0, nr)
        if x.ndim == 2:
            x[-nr:] *= ramp[:, None]
        else:
            x[-nr:] *= ramp
    return x


# --------------------------------------------------------------------------- #
#  Band-limited oscillators (PolyBLEP)
# --------------------------------------------------------------------------- #
def _phase_dt(freq, n: int, phase: float, sr: int):
    if np.isscalar(freq):
        dt = float(freq) / sr
        ph = (phase + dt * np.arange(n)) % 1.0
        return ph, np.full(n, dt)
    f = np.asarray(freq, dtype=np.float64)
    if len(f) != n:
        raise ValueError("frequency array length mismatch")
    dt = f / sr
    ph = (phase + np.cumsum(dt)) % 1.0
    return ph, dt


def _poly_blep(t: np.ndarray, dt: np.ndarray) -> np.ndarray:
    y = np.zeros_like(t)
    m = t < dt
    x = t[m] / dt[m]
    y[m] = x + x - x * x - 1.0
    m = t > 1.0 - dt
    x = (t[m] - 1.0) / dt[m]
    y[m] = x * x + x + x + 1.0
    return y


def saw_osc(freq, n: int, sr: int = SR, phase: float = 0.0) -> np.ndarray:
    ph, dt = _phase_dt(freq, n, phase, sr)
    return 2.0 * ph - 1.0 - _poly_blep(ph, dt)


def pulse_osc(freq, n: int, duty: float = 0.5, sr: int = SR, phase: float = 0.0) -> np.ndarray:
    ph, dt = _phase_dt(freq, n, phase, sr)
    ph2 = (ph + duty) % 1.0
    s1 = 2.0 * ph - 1.0 - _poly_blep(ph, dt)
    s2 = 2.0 * ph2 - 1.0 - _poly_blep(ph2, dt)
    return 0.5 * (s1 - s2)


def sine_osc(freq, n: int, sr: int = SR, phase: float = 0.0) -> np.ndarray:
    if np.isscalar(freq):
        ph = phase + float(freq) * np.arange(n) / sr
    else:
        ph = phase + np.cumsum(np.asarray(freq, dtype=np.float64)) / sr
    return np.sin(TWO_PI * ph)


def tri_osc(freq, n: int, sr: int = SR, phase: float = 0.0) -> np.ndarray:
    ph, _ = _phase_dt(freq, n, phase, sr)
    return 1.0 - 4.0 * np.abs(ph - 0.5)


# --------------------------------------------------------------------------- #
#  Envelopes
# --------------------------------------------------------------------------- #
def env_perc(n: int, attack: float = 0.002, decay: float = 8.0, sr: int = SR) -> np.ndarray:
    t = np.arange(n) / sr
    a = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    return a * np.exp(-t * decay)


def env_adsr(n: int, attack: float, decay: float, sustain: float, release: float,
             sr: int = SR, curve: float = 1.0) -> np.ndarray:
    """ADSR where the note-off happens at n - release."""
    na = max(1, int(attack * sr))
    nd = max(1, int(decay * sr))
    nr = max(1, int(release * sr))
    nr = min(nr, max(1, n - 2))
    ng = max(1, n - nr)
    t = np.arange(n) / sr
    env = np.ones(n) * sustain
    # attack
    a_end = min(na, n)
    env[:a_end] = np.linspace(0.0, 1.0, a_end, endpoint=False) ** curve
    # decay
    if na < n:
        d_end = min(na + nd, n)
        k = (np.arange(d_end - na) / max(1, nd))
        env[na:d_end] = sustain + (1.0 - sustain) * (1.0 - k) ** 2
    # sustain until note-off
    t_off = ng
    if t_off < n:
        rel0 = env[max(0, t_off - 1)]
        env[t_off:] = rel0 * (np.linspace(1.0, 0.0, n - t_off) ** 1.6)
    # smooth tiny edges to avoid clicks
    if n > 8:
        env[:3] *= np.linspace(0.0, 1.0, 3)
        env[-3:] *= np.linspace(1.0, 0.0, 3)
    return env


def env_swell(n: int, peak_pos: float = 0.6, sr: int = SR) -> np.ndarray:
    t = np.linspace(0.0, 1.0, n)
    a = np.clip(t / max(peak_pos, 1e-3), 0, 1) ** 2.2
    r = np.clip((1 - t) / max(1 - peak_pos, 1e-3), 0, 1) ** 1.4
    return np.minimum(a, r)


# --------------------------------------------------------------------------- #
#  Filters
# --------------------------------------------------------------------------- #
def _sos(kind: str, freq, order: int, sr: int = SR):
    return signal.butter(order, freq, btype=kind, fs=sr, output="sos")


def lp(x, cutoff, order: int = 4, sr: int = SR):
    cutoff = float(np.clip(cutoff, 20.0, sr * 0.48))
    return signal.sosfilt(_sos("low", cutoff, order, sr), x, axis=0)


def hp(x, cutoff, order: int = 4, sr: int = SR):
    cutoff = float(np.clip(cutoff, 15.0, sr * 0.48))
    return signal.sosfilt(_sos("high", cutoff, order, sr), x, axis=0)


def bp(x, lo, hi, order: int = 2, sr: int = SR):
    lo = float(np.clip(lo, 20.0, sr * 0.45))
    hi = float(np.clip(hi, lo * 1.05, sr * 0.48))
    return signal.sosfilt(_sos("band", [lo, hi], order, sr), x, axis=0)


def peak_eq(x, freq: float, gain_db: float, q: float = 1.0, sr: int = SR):
    """RBJ peaking EQ biquad."""
    a = 10.0 ** (gain_db / 40.0)
    w0 = TWO_PI * freq / sr
    alpha = np.sin(w0) / (2.0 * q)
    b0 = 1 + alpha * a
    b1 = -2 * np.cos(w0)
    b2 = 1 - alpha * a
    a0 = 1 + alpha / a
    a1 = -2 * np.cos(w0)
    a2 = 1 - alpha / a
    b = np.array([b0, b1, b2]) / a0
    aa = np.array([1.0, a1 / a0, a2 / a0])
    return signal.lfilter(b, aa, x, axis=0)


def shelf(x, freq: float, gain_db: float, high: bool = True, sr: int = SR):
    a = 10.0 ** (gain_db / 40.0)
    w0 = TWO_PI * freq / sr
    cosw, sinw = np.cos(w0), np.sin(w0)
    alpha = sinw / 2.0 * np.sqrt(2.0)
    sq = 2.0 * np.sqrt(a) * alpha
    if high:
        b0 = a * ((a + 1) + (a - 1) * cosw + sq)
        b1 = -2 * a * ((a - 1) + (a + 1) * cosw)
        b2 = a * ((a + 1) + (a - 1) * cosw - sq)
        a0 = (a + 1) - (a - 1) * cosw + sq
        a1 = 2 * ((a - 1) - (a + 1) * cosw)
        a2 = (a + 1) - (a - 1) * cosw - sq
    else:
        b0 = a * ((a + 1) - (a - 1) * cosw + sq)
        b1 = 2 * a * ((a - 1) - (a + 1) * cosw)
        b2 = a * ((a + 1) - (a - 1) * cosw - sq)
        a0 = (a + 1) + (a - 1) * cosw + sq
        a1 = -2 * ((a - 1) + (a + 1) * cosw)
        a2 = (a + 1) + (a - 1) * cosw - sq
    b = np.array([b0, b1, b2]) / a0
    aa = np.array([1.0, a1 / a0, a2 / a0])
    return signal.lfilter(b, aa, x, axis=0)


def resonant(x, freq: float, q: float = 8.0, sr: int = SR):
    """Resonant band-pass (constant peak gain)."""
    b, a = signal.iirpeak(freq, q, fs=sr)
    return signal.lfilter(b, a, x, axis=0)


def comb(x, delay_s: float, feedback: float, mix: float = 0.35, sr: int = SR):
    d = max(1, int(delay_s * sr))
    a = np.zeros(d + 1)
    a[0] = 1.0
    a[d] = -feedback
    y = signal.lfilter([1.0], a, x, axis=0)
    return (1 - mix) * x + mix * y


# --------------------------------------------------------------------------- #
#  Reverb / delay / chorus
# --------------------------------------------------------------------------- #
def make_reverb_ir(dur: float = 2.2, decay: float = 3.8, predelay: float = 0.018,
                   damp: float = 0.55, seed: int = 11, sr: int = SR) -> np.ndarray:
    """Smooth stereo hall/plate impulse response (n, 2), unit-ish energy."""
    rng = np.random.default_rng(seed)
    n = n_of(dur, sr)
    t = np.arange(n) / sr
    noise = rng.standard_normal((n, 2))
    # two-stage damping: dark body with brighter early sizzle
    body = lp(noise, 4200.0 * (1.0 - 0.35 * damp), order=2)
    air = bp(noise, 1800.0, 9500.0, order=2)
    ir = body * np.exp(-t * decay)[:, None] + 0.35 * air * np.exp(-t * decay * 2.4)[:, None]
    # gentle fade-in (diffusion) and fade-out
    fi = int(0.012 * sr)
    ir[:fi] *= np.linspace(0.0, 1.0, fi)[:, None] ** 1.5
    fo = int(0.12 * sr)
    ir[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None] ** 2
    # sparse early reflections
    er = np.zeros((n, 2))
    for k, ms in enumerate((11, 19, 27, 41, 53, 71)):
        pos = int((0.004 + ms * 0.0005) * sr)
        gain = 0.55 / (1 + k * 0.55)
        ch = k % 2
        if pos < n:
            er[pos, ch] += gain
            er[pos + int(0.0007 * sr * (1 + ch)), 1 - ch] += gain * 0.6
    ir = 0.8 * ir + 0.45 * er
    # low cut the tail to keep the low end tight
    ir = hp(ir, 180.0, order=2)
    pre = int(predelay * sr)
    ir = np.concatenate([np.zeros((pre, 2)), ir], axis=0)
    ir /= np.sqrt(np.sum(ir ** 2, axis=0, keepdims=True)).mean()
    return ir


def reverb_full(x: np.ndarray, ir: np.ndarray, wet: float = 0.25, loop: bool = True) -> np.ndarray:
    """Convolution reverb. If loop, fold the tail back into the start."""
    x = stereo(x)
    out = np.zeros_like(x)
    for ch in range(2):
        w = signal.fftconvolve(x[:, ch], ir[:, ch], mode="full")
        if loop:
            m = len(x)
            tail = w[m:]
            w = w[:m].copy()
            while len(tail) > 0:
                k = min(len(tail), m)
                w[:k] += tail[:k]
                tail = tail[k:]
            out[:, ch] = w
        else:
            out[:, ch] = w[: len(x)]
    return out * wet


def stereo_delay(x: np.ndarray, delay_s: float, feedback: float = 0.42, taps: int = 5,
                 mix: float = 0.25, pingpong: bool = True, damp: float = 4500.0,
                 loop: bool = True, sr: int = SR) -> np.ndarray:
    """Clean tempo delay; returns only the wet signal (stereo)."""
    x = stereo(x)
    n = len(x)
    d = max(1, int(round(delay_s * sr)))
    wet = np.zeros_like(x)
    cur = x.copy()
    for k in range(1, taps + 1):
        cur = lp(cur, damp, order=2)
        shift = d * k
        if shift >= n and loop:
            shift %= n
        if loop:
            shifted = np.roll(cur, shift, axis=0)
        else:
            shifted = np.zeros_like(cur)
            if shift < n:
                shifted[shift:] = cur[: n - shift]
        if pingpong:
            shifted = shifted[:, ::-1] if k % 2 else shifted
        wet += shifted * (feedback ** (k - 1))
    return wet * mix


def chorus(x: np.ndarray, base_ms: float = 12.0, depth_ms: float = 3.0,
           rate: float = 0.35, mix: float = 0.35, sr: int = SR) -> np.ndarray:
    """Stereo modulated-delay chorus (uses linear interpolation)."""
    x = stereo(x)
    n = len(x)
    t = np.arange(n) / sr
    out = np.zeros_like(x)
    max_d = int((base_ms + depth_ms + 2) * sr / 1000.0)
    padded = np.concatenate([x, np.zeros((max_d, 2))], axis=0)
    idx = np.arange(n)
    for ch in range(2):
        phase = TWO_PI * rate * t + (0.0 if ch == 0 else np.pi * 0.5)
        d = (base_ms + depth_ms * np.sin(phase)) * sr / 1000.0
        pos = idx + d
        i0 = np.floor(pos).astype(np.int64)
        frac = pos - i0
        y = padded[i0, ch] * (1 - frac) + padded[i0 + 1, ch] * frac
        out[:, ch] = y
    return (1.0 - mix) * x + mix * out


# --------------------------------------------------------------------------- #
#  Sidechain, saturation, mixing
# --------------------------------------------------------------------------- #
def sidechain_env(n: int, kick_times: list[float], depth: float = 0.35, tau: float = 0.11,
                  attack: float = 0.002, sr: int = SR) -> np.ndarray:
    """Gain envelope that dips by `depth` at every kick and recovers exponentially."""
    g = np.ones(n, dtype=np.float64)
    length = int(min(0.6, tau * 7) * sr)
    t = np.arange(length) / sr
    dip = 1.0 - depth * np.exp(-t / tau)
    rise = int(attack * sr)
    dip[:rise] = 1.0 - depth * np.linspace(0.0, 1.0, max(1, rise))[: len(dip[:rise])]
    for kt in kick_times:
        s = int(round((kt - attack) * sr))
        if s < 0:
            s = 0
        e = min(n, s + length)
        if e > s:
            g[s:e] = np.minimum(g[s:e], dip[: e - s])
    return g


def drive(x: np.ndarray, amount: float = 1.5) -> np.ndarray:
    """Normalized tanh waveshaping."""
    return np.tanh(x * amount) / np.tanh(amount)


def add_into(buf: np.ndarray, sig: np.ndarray, start: int, gain: float = 1.0, wrap: bool = True) -> None:
    """Mix sig (mono or stereo) into stereo buf at sample index start."""
    if sig.ndim == 1:
        sig = stereo(sig)
    if gain != 1.0:
        sig = sig * gain
    n = len(buf)
    m = len(sig)
    if start >= n:
        if wrap:
            start %= n
        else:
            return
    if start < 0:
        sig = sig[-start:]
        m = len(sig)
        start = 0
    pos = 0
    while pos < m:
        room = n - start
        take = min(room, m - pos)
        buf[start:start + take] += sig[pos:pos + take]
        pos += take
        start = 0
        if not wrap:
            break


def add_at_sec(buf: np.ndarray, sig: np.ndarray, sec: float, gain: float = 1.0, wrap: bool = True) -> None:
    add_into(buf, sig, int(round(sec * SR)), gain, wrap)


def normalize_peak(x: np.ndarray, peak_db: float = -1.0) -> np.ndarray:
    p = float(np.max(np.abs(x)))
    if p < 1e-12:
        return x
    return x * (db_to_lin(peak_db) / p)


def rms_db(x: np.ndarray) -> float:
    return float(10.0 * np.log10(max(float(np.mean(x ** 2)), 1e-20)))


def peak_db(x: np.ndarray) -> float:
    return float(20.0 * np.log10(max(float(np.max(np.abs(x))), 1e-20)))


def hz_ratio(semitones: float) -> float:
    return 2.0 ** (semitones / 12.0)


# --------------------------------------------------------------------------- #
#  Simple percussion / FX generators
# --------------------------------------------------------------------------- #
def noise_burst(dur: float, lo: float, hi: float, attack: float, decay: float,
                rng: np.random.Generator, order: int = 2, sr: int = SR) -> np.ndarray:
    n = n_of(dur, sr)
    x = rng.standard_normal(n)
    x = bp(x, lo, hi, order, sr)
    return x * env_perc(n, attack, decay, sr)
