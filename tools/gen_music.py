"""Stream Breaker soundtrack builder ("STREAM BREAKER (On Air Anthem)").

Pipeline
--------
1. tools/sb_music/score.py   - composes and synthesizes 12 musical stems (48 kHz / 24-bit).
2. tools/sb_music/fl_project.py - builds a native FL Studio 2026 project (.flp)
   with all stems loaded as Sampler tracks and renders it through FL's batch renderer.
3. tools/sb_music/master.py  - masters the FL render (EQ, soft-knee shaping,
   look-ahead true-peak limiter) and exports WAV / OGG / MP3.
4. Copies the game-ready OGG loop to assets/audio/music_loop.ogg.

Usage:
    python tools/gen_music.py                 # full rebuild (needs FL Studio 2026 + ffmpeg)
    python tools/gen_music.py --skip-synth    # reuse stems, rebuild FLP + FL render + master
    python tools/gen_music.py --skip-fl       # reuse existing FL render, remaster + export
    python tools/gen_music.py --skip-master   # stems + FLP + FL render only
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(Path(__file__).resolve().parent))

from sb_music import score, fl_project, master as ms  # noqa: E402


def main() -> int:
    ap = argparse.ArgumentParser(description="Build the Stream Breaker main theme")
    ap.add_argument("--skip-synth", action="store_true", help="reuse existing stems in music/.../stems")
    ap.add_argument("--skip-fl", action="store_true", help="reuse existing FL render")
    ap.add_argument("--skip-master", action="store_true", help="stop after FL render")
    ap.add_argument("--target-lufs", type=float, default=ms.TARGET_LUFS)
    args = ap.parse_args()

    pdir = ROOT / "music" / "StreamBreaker_OnAirAnthem"
    stems_dir = pdir / "stems"
    flp_path = pdir / "StreamBreaker_OnAirAnthem.flp"
    render_path = pdir / "render" / "FL_render.wav"
    t_all = time.time()

    if not args.skip_synth:
        print("=== 1/4 Synthesizing stems ===", flush=True)
        preview, meta = score.build_stems(stems_dir, verbose=True)
        print(f"[synth] done in {time.time() - t_all:.0f}s: peak {meta['preview_peak_db']} dBFS, rms {meta['preview_rms_db']} dBFS", flush=True)
    meta = json.loads((pdir / "song.json").read_text(encoding="utf-8"))

    if not args.skip_fl:
        print("=== 2/4 Building FL Studio project + rendering ===", flush=True)
        flp = fl_project.build_flp(pdir, meta, verbose=True)
        fl_project.render_with_fl(flp, render_path, verbose=True)
    elif not render_path.exists():
        raise FileNotFoundError(f"--skip-fl given but {render_path} does not exist")

    if args.skip_master:
        print(f"[done] FL render ready: {render_path}")
        return 0

    print("=== 3/4 Mastering + exporting ===", flush=True)
    ref = pdir / "reference_sum.wav"
    raw, render_info = ms.import_fl_render(render_path, score.N, ref if ref.exists() else None, verbose=True)
    master, stats = ms.master_audio(raw, target_lufs=args.target_lufs, verbose=True)
    paths = ms.export_deliverables(master, pdir, verbose=True)
    ff_master = ms.measure_with_ffmpeg(paths["master_wav"])
    ff_ogg = ms.measure_with_ffmpeg(paths["ogg"])
    seam = ms.seam_report(master)
    print(f"[master] ffmpeg master: {ff_master}", flush=True)
    print(f"[master] ffmpeg ogg   : {ff_ogg}", flush=True)
    ms.print_sections(master, meta["sections"])

    prev_render = dict(meta.get("render", {}))
    if "reference_correlation" not in render_info and "reference_correlation" in prev_render:
        # --skip-fl remasters reuse the render; keep the validation from the last FL run
        for k in ("reference_gain_db", "reference_correlation", "reference_residual_db"):
            render_info[k] = prev_render[k]
    meta["render"] = render_info
    meta["master"] = dict(stats)
    meta["master"]["ffmpeg_master"] = ff_master
    meta["master"]["ffmpeg_ogg"] = ff_ogg
    meta["seam"] = seam
    meta["exports"] = {k: str(p.relative_to(ROOT)).replace("\\", "/") for k, p in paths.items()}
    (pdir / "song.json").write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8")

    print("=== 4/4 Installing the game loop ===", flush=True)
    audio_dir = ROOT / "assets" / "audio"
    audio_dir.mkdir(parents=True, exist_ok=True)
    dst_ogg = audio_dir / "music_loop.ogg"
    shutil.copyfile(paths["ogg"], dst_ogg)
    for old in (audio_dir / "music_loop.wav", audio_dir / "music_loop.wav.import"):
        if old.exists():
            old.unlink()
    if ref.exists():
        ref.unlink()
    print(f"[install] {dst_ogg.relative_to(ROOT)}  ({dst_ogg.stat().st_size / 1e6:.2f} MB)", flush=True)
    print(f"[done] full pipeline finished in {time.time() - t_all:.0f}s", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
