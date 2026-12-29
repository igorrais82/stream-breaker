"""Build the extra Stream Breaker soundtrack content.

Generated products:
  * assets/audio/music_menu.ogg        - «VIBESTREAM Tonight» (menu / hubs / prologue / tutorial)
  * assets/audio/music_sandbox.ogg     - «Builder's Playground» (sandbox hub + free play)
  * assets/audio/stinger_start.wav     - LIVE! ON AIR
  * assets/audio/stinger_victory.wav   - contract complete / destroyed / tutorial finished
  * assets/audio/stinger_fail.wav      - contract failed / ПОТРАЧЕНО (sad trombone)
  * assets/audio/stinger_trend.wav     - viral moment / clip trend sparkle
  * music/VibestreamTonight/           - FL Studio project, stems, master, exports
  * music/BuildersPlayground/          - FL Studio project, stems, master, exports

Usage:
    python tools/gen_music_extra.py                 # full rebuild (stems -> FL Studio -> master)
    python tools/gen_music_extra.py --skip-synth    # reuse stems, rebuild FLP + render + master
    python tools/gen_music_extra.py --stingers-only # only regenerate the four short WAV stingers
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

from sb_music import extra_tracks, fl_project, master as ms, stingers  # noqa: E402

TRACKS = [
    {
        "dir": "music/VibestreamTonight",
        "builder": extra_tracks.build_menu_stems,
        "asset": "music_menu.ogg",
        "base": "VibestreamTonight",
        "target_lufs": -14.0,
        "title": "VIBESTREAM Tonight",
        "mp3": True,
    },
    {
        "dir": "music/BuildersPlayground",
        "builder": extra_tracks.build_sandbox_stems,
        "asset": "music_sandbox.ogg",
        "base": "BuildersPlayground",
        "target_lufs": -12.0,
        "title": "Builder's Playground",
        "mp3": True,
    },
]


def process_track(cfg: dict, skip_synth: bool, verbose: bool = True) -> None:
    pdir = ROOT / cfg["dir"]
    stems_dir = pdir / "stems"
    render_path = pdir / "render" / "FL_render.wav"
    song_json = pdir / "song.json"
    if not skip_synth or not song_json.exists():
        if verbose:
            print(f"=== Synthesizing {cfg['title']} ===", flush=True)
        t0 = time.time()
        _, meta = cfg["builder"](stems_dir, verbose=True)
        if verbose:
            print(f"[synth] {cfg['title']}: {time.time() - t0:.0f}s", flush=True)
    meta = json.loads(song_json.read_text(encoding="utf-8"))

    if verbose:
        print(f"=== FL Studio project + render: {cfg['title']} ===", flush=True)
    flp = fl_project.build_flp(pdir, meta, verbose=verbose)
    fl_project.render_with_fl(flp, render_path, verbose=verbose)

    if verbose:
        print(f"=== Mastering {cfg['title']} ===", flush=True)
    ref = pdir / "reference_sum.wav"
    n_expected = int(round(meta["duration_sec"] * meta["sample_rate"]))
    raw, render_info = ms.import_fl_render(render_path, n_expected, ref if ref.exists() else None, verbose=verbose)
    master, stats = ms.master_audio(raw, target_lufs=cfg["target_lufs"], verbose=verbose)
    paths = ms.export_deliverables(master, pdir, base_name=cfg["base"], title=cfg["title"], make_mp3=cfg["mp3"], verbose=verbose)
    ff_master = ms.measure_with_ffmpeg(paths["master_wav"])
    ff_ogg = ms.measure_with_ffmpeg(paths["ogg"])
    seam = ms.seam_report(master)
    meta["render"] = render_info
    meta["master"] = dict(stats)
    meta["master"]["ffmpeg_master"] = ff_master
    meta["master"]["ffmpeg_ogg"] = ff_ogg
    meta["seam"] = seam
    meta["exports"] = {k: str(p.relative_to(ROOT)).replace("\\", "/") for k, p in paths.items()}
    song_json.write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8")
    dst = ROOT / "assets" / "audio" / cfg["asset"]
    shutil.copyfile(paths["ogg"], dst)
    if ref.exists():
        ref.unlink()
    if verbose:
        print(f"[master] ffmpeg: {ff_master}", flush=True)
        print(f"[install] {dst.relative_to(ROOT)} ({dst.stat().st_size / 1e6:.2f} MB)", flush=True)


def main() -> int:
    ap = argparse.ArgumentParser(description="Build extra Stream Breaker music + stingers")
    ap.add_argument("--skip-synth", action="store_true")
    ap.add_argument("--stingers-only", action="store_true")
    ap.add_argument("--skip-stingers", action="store_true")
    args = ap.parse_args()
    t_all = time.time()
    if not args.skip_stingers:
        print("=== Stingers ===", flush=True)
        paths = stingers.build_all(ROOT / "assets" / "audio", verbose=True)
        out_dir = ROOT / "music" / "Stingers"
        out_dir.mkdir(parents=True, exist_ok=True)
        for p in paths.values():
            shutil.copyfile(p, out_dir / p.name)
    if args.stingers_only:
        print(f"[done] stingers in {time.time() - t_all:.0f}s", flush=True)
        return 0
    for cfg in TRACKS:
        process_track(cfg, args.skip_synth, verbose=True)
    print(f"[done] extra music + stingers in {time.time() - t_all:.0f}s", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
