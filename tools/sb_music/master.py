"""Mastering + export for the Stream Breaker main theme.

Input : FL Studio render (48 kHz / 16-bit stereo WAV, raw pre-master)
Chain : linear-phase-ish tone shaping (JUCE filters via pedalboard) -> loudness
        drive with a soft-knee peak shaper -> custom look-ahead brickwall limiter.
Output: 48 kHz / 24-bit master WAV, 44.1 kHz / 16-bit game WAV and OGG Vorbis.
"""
from __future__ import annotations

import json
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import lfilter, resample_poly

from .dsp import SR, peak_db, rms_db, reverb_full  # noqa: F401  (SR reused)

TARGET_LUFS = -10.5
CEILING_DB = -1.0


def _soft_clip(x: np.ndarray, knee_db: float = -4.0, ceiling_db: float = -1.2) -> np.ndarray:
    k = 10.0 ** (knee_db / 20.0)
    c = 10.0 ** (ceiling_db / 20.0)
    ax = np.abs(x)
    s = np.sign(x)
    y = np.where(ax <= k, ax, k + (c - k) * (1.0 - np.exp(-(ax - k) / (c - k))))
    return s * y


def lookahead_limit(x: np.ndarray, ceiling_db: float = -1.0, look_ms: float = 1.5,
                    release_ms: float = 85.0, sr: int = 48000,
                    peak_override: np.ndarray | None = None) -> np.ndarray:
    """Zero-latency look-ahead peak limiter (guaranteed sample ceiling).

    ``peak_override`` lets the caller supply a true-peak envelope (e.g. from
    4x oversampling) so inter-sample peaks are controlled as well.
    """
    cell = 10.0 ** (ceiling_db / 20.0)
    peak = np.max(np.abs(x), axis=1) if peak_override is None else np.asarray(peak_override, dtype=np.float64)
    need = np.minimum(1.0, cell / np.maximum(peak, 1e-12))
    L = max(2, int(sr * look_ms / 1000.0))
    ga = minimum_filter1d(need, size=L, mode="nearest")
    ga = np.concatenate([ga[L // 2:], np.full(L // 2, 1.0)])
    ga = np.minimum(ga, need)
    sm = uniform_filter1d(ga, size=max(2, L // 2), mode="nearest")
    gr = np.maximum(0.0, 1.0 - sm)
    a = 1.0 - np.exp(-1.0 / (release_ms / 1000.0 * sr))
    gr_rel = lfilter([a], [1.0, -(1.0 - a)], gr)
    g = 1.0 - np.maximum(gr, gr_rel)
    y = x * g[:, None]
    return np.clip(y, -cell, cell)


def _inter_sample_peaks(x: np.ndarray, factor: int = 4) -> np.ndarray:
    """Per-sample peak incl. inter-sample overs (4x polyphase oversampling)."""
    n = len(x)
    up = resample_poly(x, factor, 1, axis=0)
    m = len(up) // factor
    env = np.max(np.abs(up[: m * factor]).reshape(m, factor, 2), axis=(1, 2))
    if m < n:
        env = np.concatenate([env, np.max(np.abs(x[m:]), axis=1)])
    return env


def true_peak_limit(x: np.ndarray, ceiling_db: float = -1.1, sr: int = 48000) -> np.ndarray:
    """Iteratively limit 4x-oversampled (inter-sample) peaks to the ceiling."""
    cell = 10.0 ** (ceiling_db / 20.0)
    y = x
    for _ in range(4):
        env = _inter_sample_peaks(y)
        if float(np.max(env)) <= cell * 1.002:
            break
        y = lookahead_limit(y, ceiling_db, 1.5, 55.0, sr, peak_override=env)
    return y


def _tone_stage(x: np.ndarray, sr: int) -> np.ndarray:
    """Musical tone shaping before loudness: warm lows, clear mids, airy top."""
    try:
        from pedalboard import Pedalboard, HighpassFilter, LowShelfFilter, PeakFilter, HighShelfFilter
        board = Pedalboard([
            HighpassFilter(28.0),
            LowShelfFilter(95.0, gain_db=1.2, q=0.7),
            PeakFilter(380.0, gain_db=-0.8, q=1.0),
            PeakFilter(3100.0, gain_db=0.9, q=1.0),
            HighShelfFilter(8500.0, gain_db=1.6, q=0.7),
        ])
        return np.asarray(board(x, sr, reset=True), dtype=np.float64)
    except Exception:
        # Fallback: scipy peaking filters (if pedalboard is unavailable)
        from .dsp import hp, peak_eq, shelf
        y = hp(x, 28.0, 2)
        y = shelf(y, 95.0, 1.2, high=False)
        y = peak_eq(y, 380.0, -0.8, 1.0)
        y = peak_eq(y, 3100.0, 0.9, 1.0)
        y = shelf(y, 8500.0, 1.6, high=True)
        return y


def master_audio(x: np.ndarray, target_lufs: float = TARGET_LUFS, sr: int = 48000,
                 verbose: bool = True) -> tuple[np.ndarray, dict]:
    """Return mastered (n, 2) float64 audio + stats."""
    meter = pyln.Meter(sr)
    y = _tone_stage(x, sr)
    eq_lufs = float(meter.integrated_loudness(y))
    zz = y.copy()
    for _ in range(6):
        l = float(meter.integrated_loudness(zz))
        if abs(target_lufs - l) < 0.06:
            break
        zz = zz * 10.0 ** ((target_lufs - l) / 20.0)
        zz = _soft_clip(zz, -4.0, -1.3)
        zz = lookahead_limit(zz, -1.3, 1.5, 85.0, sr)
        zz = true_peak_limit(zz, -1.35, sr)
    # final tidy: trim DC, sample-peak safety, and a final true-peak guard
    zz = zz - zz.mean(axis=0, keepdims=True)
    zz = np.clip(zz, -10.0 ** (-1.4 / 20.0), 10.0 ** (-1.4 / 20.0))
    zz = true_peak_limit(zz, -1.35, sr)
    lufs = float(meter.integrated_loudness(zz))
    stats = {
        "target_lufs": target_lufs,
        "lufs_integrated": round(lufs, 2),
        "peak_dbfs": round(float(peak_db(zz)), 2),
        "true_peak_estimate_dbfs": round(float(20.0 * np.log10(np.max(_inter_sample_peaks(zz)) + 1e-12)), 2),
        "rms_dbfs": round(float(rms_db(zz)), 2),
        "crest_db": round(float(peak_db(zz) - rms_db(zz)), 2),
        "eq_stage_lufs": round(eq_lufs, 2),
    }
    if verbose:
        print(f"[master] LUFS {stats['lufs_integrated']}  peak {stats['peak_dbfs']} dBFS  "
              f"RMS {stats['rms_dbfs']}  crest {stats['crest_db']} dB", flush=True)
    return zz, stats


def _ffmpeg() -> str:
    exe = shutil.which("ffmpeg")
    if not exe:
        raise RuntimeError("ffmpeg not found on PATH")
    return exe


def export_deliverables(master48: np.ndarray, pdir: Path, base_name: str = "StreamBreaker_OnAirAnthem",
                        title: str = "STREAM BREAKER (On Air Anthem)", make_mp3: bool = True,
                        verbose: bool = True) -> dict:
    """Write master WAV/OGG deliverables (and optionally MP3) for a track."""
    pdir = Path(pdir).resolve()
    exports = pdir / "exports"
    exports.mkdir(parents=True, exist_ok=True)
    master_wav = exports / f"{base_name}_master_48k24.wav"
    sf.write(str(master_wav), master48.astype(np.float32), SR, subtype="PCM_24")
    game_wav = exports / f"{base_name}_44k16.wav"
    game_ogg = exports / f"{base_name}.ogg"
    game_mp3 = exports / f"{base_name}.mp3"
    ff = _ffmpeg()
    # 44.1 kHz / 16-bit stereo WAV (game loop version)
    subprocess.run([ff, "-y", "-v", "error", "-i", str(master_wav), "-ar", "44100", "-ac", "2",
                    "-c:a", "pcm_s16le", str(game_wav)], check=True)
    # OGG Vorbis q6 for game + distribution (tiny -0.8 dB trim keeps lossy
    # decode overshoot under 0 dBFS; the game track is attenuated anyway)
    subprocess.run([ff, "-y", "-v", "error", "-i", str(master_wav), "-ar", "44100", "-ac", "2",
                    "-af", "volume=-0.8dB", "-c:a", "libvorbis", "-q:a", "6", str(game_ogg)], check=True)
    out = {"master_wav": master_wav, "game_wav": game_wav, "ogg": game_ogg}
    if make_mp3:
        # MP3 320k for convenient listening
        subprocess.run([ff, "-y", "-v", "error", "-i", str(master_wav), "-ar", "48000", "-ac", "2",
                        "-af", "volume=-0.5dB", "-c:a", "libmp3lame", "-b:a", "320k", "-id3v2_version", "3",
                        "-metadata", f"title={title}",
                        "-metadata", "artist=Stream Breaker OST", str(game_mp3)], check=True)
        out["mp3"] = game_mp3
    return out


def measure_with_ffmpeg(path: Path) -> dict:
    """EBU R128 stats incl. true peak via ffmpeg ebur128."""
    ff = _ffmpeg()
    p = subprocess.run([ff, "-hide_banner", "-nostats", "-i", str(path), "-filter_complex", "ebur128=peak=true",
                        "-f", "null", "-"], capture_output=True, text=True, encoding="utf-8", errors="replace")
    txt = p.stderr
    out = {}
    idx = txt.rfind("Summary:")
    tail = txt[idx:] if idx >= 0 else txt[-1500:]
    for line in tail.splitlines():
        line = line.strip()
        if line.startswith("I:"):
            out["integrated_lufs"] = float(line.split()[1])
        elif line.startswith("LRA:"):
            out["lra_lu"] = float(line.split()[1])
        elif line.startswith("Peak:"):
            out["true_peak_dbfs"] = float(line.split()[1])
    return out


def import_fl_render(fl_wav: Path, n_expected: int, reference: Path | None = None, verbose: bool = True) -> tuple[np.ndarray, dict]:
    """Load FL render, verify it against the pre-FL reference sum, trim the tail."""
    x, sr = sf.read(str(fl_wav), dtype="float64", always_2d=True)
    if sr != SR:
        raise RuntimeError(f"FL render sample rate {sr} != {SR}")
    if x.shape[1] == 1:
        x = np.repeat(x, 2, axis=1)
    info = {"frames": int(len(x)), "trimmed_frames": int(max(0, len(x) - n_expected))}
    x = x[:n_expected].copy()
    if len(x) < n_expected:
        x = np.concatenate([x, np.zeros((n_expected - len(x), 2))], axis=0)
    if reference is not None and Path(reference).exists():
        ref, rsr = sf.read(str(reference), dtype="float64", always_2d=True)
        ref = ref[:n_expected]
        m = min(len(ref), len(x))
        g = float(np.sum(x[:m] * ref[:m]) / max(1e-12, np.sum(ref[:m] * ref[:m])))
        corr = float(np.corrcoef(x[:m].ravel(), ref[:m].ravel())[0, 1])
        res_rel = float(10.0 * np.log10(max(1e-20, np.mean((x[:m] - g * ref[:m]) ** 2)) / max(1e-20, np.mean((g * ref[:m]) ** 2))))
        info.update({"reference_gain_db": round(20.0 * np.log10(abs(g) + 1e-12), 3),
                     "reference_correlation": round(corr, 6), "reference_residual_db": round(res_rel, 2)})
        if verbose:
            print(f"[fl] vs reference: gain {info['reference_gain_db']} dB, corr {corr:.6f}, residual {res_rel:.1f} dB", flush=True)
        if corr < 0.995:
            raise RuntimeError(f"FL render does not match the reference sum (corr={corr:.4f})")
    return x, info


def seam_report(x: np.ndarray, sr: int = 48000) -> dict:
    """Check the loop boundary for an audible discontinuity."""
    a = x[-int(0.02 * sr):]
    b = x[:int(0.02 * sr)]
    jump = float(np.max(np.abs(x[0] - x[-1])))
    typical = float(np.sqrt(np.mean(x[-int(0.05 * sr):] ** 2)))
    # join energy compared to neighbouring RMS
    join = float(np.sqrt(np.mean((np.concatenate([a[-int(0.005 * sr):], b[:int(0.005 * sr)]])).astype(np.float64) ** 2)))
    return {"boundary_jump": round(jump, 5), "local_rms": round(typical, 5), "join_rms": round(join, 5)}


def print_sections(x: np.ndarray, sections: dict, sr: int = 48000, bar: float = 1.6) -> None:
    meter = pyln.Meter(sr)
    for name, v in sections.items():
        seg = x[int(v["start_bar"] * bar * sr):int(v["end_bar"] * bar * sr)]
        print(f"[master]   {name:7s} LUFS {meter.integrated_loudness(seg):6.2f}  peak {peak_db(seg):6.2f}", flush=True)


if __name__ == "__main__":
    pdir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("music/StreamBreaker_OnAirAnthem")
    meta = json.loads((pdir / "song.json").read_text(encoding="utf-8"))
    N = int(round(meta["duration_sec"] * meta["sample_rate"]))
    raw, info = import_fl_render(pdir / "render" / "FL_render.wav", N, pdir / "reference_sum.wav")
    master, stats = master_audio(raw)
    paths = export_deliverables(master, pdir)
    print(measure_with_ffmpeg(paths["master_wav"]))
