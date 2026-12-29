"""Build an FL Studio project from the rendered stems and render it with FL Studio.

The project is created from FL Studio's own factory templates so the binary
format is always valid for the installed version:

* ``Templates/Minimal/Basic/Basic.flp`` supplies the channel rack (4 Sampler
  channels, header, project options).
* ``Templates/Utility/Create a chord progression/Create a chord progression.flp``
  supplies a valid arrangement/playlist event (80-byte FL 24 playlist records).

Each stem gets its own Sampler channel, a pattern containing one long C5 note
and a full-length pattern clip on its own playlist track.  FL Studio 2026 then
renders the song through its normal command line batch renderer (``/R``).
"""
from __future__ import annotations

import copy
import shutil
import subprocess
import time
from pathlib import Path

import numpy as np
import soundfile as sf


def _install_pyflp_compat() -> None:
    """Work around PyFLP 2.2.1 + Python 3.12 memberless EventEnum issue."""
    from pyflp import _events

    meta = type(_events.EventEnum)
    if getattr(meta, "_sb_compat", False):
        return
    orig = meta.__call__

    def call(cls, value, names=None, *args, **kwargs):
        if names is None and not cls._member_names_:
            return cls._missing_(value)
        if names is None:
            return orig(cls, value, *args, **kwargs)
        return orig(cls, value, names, *args, **kwargs)

    meta.__call__ = call
    meta._sb_compat = True


def _fl_data_dir() -> Path:
    candidates = [
        Path(r"C:\Program Files\Image-Line\FL Studio 2026\Data"),
        Path(r"C:\Program Files\Image-Line\FL Studio 2025\Data"),
        Path(r"C:\Program Files\Image-Line\FL Studio 2024\Data"),
    ]
    for c in candidates:
        if (c / "Templates" / "Minimal" / "Basic" / "Basic.flp").exists():
            return c
    raise FileNotFoundError("FL Studio templates not found (looked for FL Studio 2024-2026)")


def find_fl_exe() -> Path:
    for ver in ("2026", "2025", "2024"):
        p = Path(rf"C:\Program Files\Image-Line\FL Studio {ver}\FL64.exe")
        if p.exists():
            return p
    raise FileNotFoundError("FL64.exe not found in C:\\Program Files\\Image-Line")


def build_flp(project_dir: Path, meta: dict, verbose: bool = True) -> Path:
    """Create the native FL Studio project for the song described by meta/song.json."""
    _install_pyflp_compat()
    import pyflp
    import flpkit
    from pyflp import _events
    from pyflp._events import EventEnum
    from pyflp.channel import ChannelID
    from pyflp.types import RGBA

    project_dir = Path(project_dir).resolve()
    stems_dir = project_dir / "stems"
    data = _fl_data_dir()
    base = data / "Templates" / "Minimal" / "Basic" / "Basic.flp"
    chords = data / "Templates" / "Utility" / "Create a chord progression" / "Create a chord progression.flp"
    out = project_dir / meta.get("flp_name", "StreamBreaker_OnAirAnthem.flp")
    shutil.copyfile(base, out)

    proj = pyflp.parse(out)
    events = proj.events
    seq = list(events)

    # project metadata
    meta_text = {
        194: meta["title"],
        206: meta.get("genre", "Electro / Chiptune / Big Beat"),
        207: "Stream Breaker OST",
        195: (f"{meta.get('subtitle', meta['title'])}. {meta['bpm']:g} BPM, {meta['bars']} bars, seamless loop. "
              "Each track is a 48 kHz / 24-bit stem synthesized by tools/sb_music and summed in FL Studio; "
              "original soundtrack generated for Stream Breaker."),
    }
    for e in seq:
        if e.id.value in meta_text:
            e.value = meta_text[e.id.value]

    C_NEW = EventEnum(ChannelID.New)
    start = next(i for i, e in enumerate(seq) if e.id == C_NEW)
    arr = next(i for i, e in enumerate(seq) if e.id.value == 99)
    idxs = [i for i in range(start, arr) if seq[i].id == C_NEW] + [arr]
    block0 = [copy.deepcopy(seq[i]) for i in range(idxs[0], idxs[1])]

    stems = meta["stems"]

    def configure(block, idx: int, stem: dict):
        r, g, b = stem["color"]
        for e in block:
            if e.id == C_NEW:
                e.value = idx
            elif e.id.value == 203:  # PluginID.Name
                e.value = stem["name"]
            elif e.id.value == 196:  # ChannelID.SamplePath
                e.value = str((stems_dir / stem["file"]).resolve())
            elif e.id.value == 128:  # ChannelID.Color
                e.value = RGBA(r / 255.0, g / 255.0, b / 255.0, 0.0)
        return block

    # the four Sampler channels that already exist in Basic.flp
    for j in range(min(4, len(stems))):
        configure(seq[idxs[j]:idxs[j + 1]], j, stems[j])

    # additional Sampler channels cloned from the first template channel
    for j in range(4, len(stems)):
        blk = configure(copy.deepcopy(block0), j, stems[j])
        arr_now = next(i for i, e in enumerate(list(events)) if e.id.value == 99)
        for off, e in enumerate(blk):
            events.insert(arr_now + off, e)

    # inject a non-empty FL 24 arrangement playlist to use as record template
    cproj = pyflp.parse(chords)
    c_playlist = [ie.e for ie in cproj.events.lst if ie.e.id.value == 233][0]
    pidx = next(i for i, e in enumerate(list(events)) if e.id.value == 233)
    events.remove(EventEnum(233))
    events.insert(pidx, copy.deepcopy(c_playlist))
    pyflp.save(proj, out)

    chk = flpkit.read(out)
    if len(chk.channels) != len(stems):
        raise RuntimeError(f"FLP channel count mismatch: {len(chk.channels)} != {len(stems)}")

    # Notes + arrangement via raw-surgery flpkit (verified by readback).
    # All stems are triggered by one full-length note each inside pattern 1.
    # (Pattern 1 already exists in Basic.flp; brand-new patterns created by
    # raw splicing are not picked up reliably by FL's renderer, while adding
    # more channels to the existing pattern is rock solid.)
    total_beats = float(meta["beats"])
    for c in range(len(stems)):
        notes = flpkit.write_notes(
            out,
            [flpkit.NoteSpec(key=60, start=0.0, length=total_beats, velocity=1.0, pan=0.5)],
            pattern=1, channel=c, mode="replace",
        )
        mine = [n for n in notes if n.channel == c and n.pattern == 1]
        if not mine:
            raise RuntimeError(f"FLP note write failed for channel {c}")
    clips = [flpkit.ClipSpec(pattern=1, track=1, start=0.0, length=total_beats)]
    flpkit.write_playlist(out, clips, mode="replace")
    flpkit.set_tempo(out, float(meta["bpm"]))

    # final readback validation
    final = flpkit.read(out)
    if abs(float(final.tempo) - float(meta["bpm"])) > 0.01:
        raise RuntimeError(f"FLP tempo readback failed: {final.tempo}")
    if len(final.playlist) != 1:
        raise RuntimeError(f"FLP playlist readback failed: {len(final.playlist)} clips")
    item = final.playlist[0]
    if item.pattern != 1 or item.track != 1 or item.length != meta["beats"] * meta["ppq"]:
        raise RuntimeError(f"FLP clip mismatch: {item}")
    notes_ok = {(n.pattern, n.channel, n.length) for n in final.notes}
    for c in range(len(stems)):
        if (1, c, meta["beats"] * meta["ppq"]) not in notes_ok:
            raise RuntimeError(f"FLP note readback failed for channel {c}")
    if verbose:
        print(f"[flp] {out.name}: {len(stems)} sampler tracks, pattern 1 clip ({total_beats:g} beats), tempo {final.tempo} BPM, PPQ {final.ppq}")
    return out


def _kill_fl_processes() -> None:
    """FL's command line renderer must own the session; close stale FL64 instances."""
    try:
        subprocess.run(["taskkill", "/F", "/IM", "FL64.exe"], capture_output=True, timeout=15)
    except Exception:
        pass
    time.sleep(0.7)


def render_with_fl(flp_path: Path, wav_path: Path, timeout_s: float = 300.0, verbose: bool = True) -> Path:
    """Render .flp to 48 kHz / 16-bit / stereo WAV using FL Studio's /R batch mode.

    FL's command-line renderer splits the ``/R<filename>`` argument on spaces,
    so the render is always produced in a space-free temporary directory first
    and then moved to the requested destination.  (The .flp path itself may
    contain spaces; FL opens it correctly as the final argument.)
    """
    import os
    import tempfile

    flp_path = Path(flp_path).resolve()
    wav_path = Path(wav_path).resolve()
    wav_path.parent.mkdir(parents=True, exist_ok=True)
    if wav_path.exists():
        wav_path.unlink()
    fl_exe = find_fl_exe()
    _kill_fl_processes()
    # FL treats the /R basename as a sub-folder relative to the project folder
    # in this build (e.g. /Rsb_render.wav -> <project_dir>/sb_render/<flp_stem>.wav),
    # so use a unique tag and locate the freshly written WAV afterwards.
    tag = "sb_music_render_tmp"
    proj_dir = flp_path.parent
    t_start = time.time() - 2.0
    cmd = [str(fl_exe), "/Ewav", f"/R{tag}.wav", str(flp_path)]
    if verbose:
        print("[fl] " + " ".join(f'"{c}"' if " " in c else c for c in cmd))
    proc = subprocess.Popen(cmd, cwd=str(fl_exe.parent))
    timed_out = False
    try:
        proc.wait(timeout=timeout_s)
    except subprocess.TimeoutExpired:
        timed_out = True
        proc.kill()
    # locate the fresh WAV FL wrote relative to the project folder (the renderer
    # creates "<project_dir>/<tag>/<project_name>.wav" for /R<tag>.wav)
    candidate = None
    deadline = time.time() + (5.0 if not timed_out else 0.0)
    search_dirs = [proj_dir, proj_dir.parent]
    while True:
        cands = []
        for sd in search_dirs:
            for p in sd.rglob("*.wav"):
                try:
                    if "stems" in p.parts or p.resolve() == wav_path or p.resolve() == (proj_dir / "reference_sum.wav").resolve():
                        continue
                    st = p.stat()
                    if st.st_size > 100000 and st.st_mtime >= t_start:
                        cands.append((st.st_mtime, st.st_size, p))
                except OSError:
                    pass
        if cands:
            cands.sort(reverse=True)
            candidate = cands[0][2]
            # wait until the size stops growing
            s1 = candidate.stat().st_size
            time.sleep(0.4)
            if candidate.stat().st_size == s1:
                break
        if time.time() > deadline:
            break
        time.sleep(0.4)
    if timed_out:
        raise RuntimeError("FL Studio render timed out")
    if candidate is None:
        raise RuntimeError(f"FL Studio did not produce a render (exit code {proc.returncode})")
    wav_path.parent.mkdir(parents=True, exist_ok=True)
    for _ in range(20):
        try:
            os.replace(str(candidate), str(wav_path))
            break
        except PermissionError:
            time.sleep(0.25)
    else:
        shutil.copyfile(str(candidate), str(wav_path))
        candidate.unlink(missing_ok=True)
    # tidy up the temporary folder FL created next to the project
    cdir = candidate.parent
    try:
        if cdir not in (proj_dir, proj_dir.parent) and cdir.exists() and not any(cdir.iterdir()):
            cdir.rmdir()
    except OSError:
        pass
    info = sf.info(str(wav_path))
    if verbose:
        print(f"[fl] rendered {wav_path.name}: {info.frames} frames, {info.samplerate} Hz, {info.channels} ch, {info.subtype}, {info.frames / info.samplerate:.3f} s")
    return wav_path


def load_render(path: Path, n_expected: int, sr: int = 48000) -> np.ndarray:
    """Read FL's 16-bit WAV render as float64 (n_expected, 2), trimming the remainder tail."""
    x, fs = sf.read(str(path), dtype="float64", always_2d=True)
    if fs != sr:
        raise RuntimeError(f"FL render sample rate {fs} != {sr}")
    if x.shape[1] == 1:
        x = np.repeat(x, 2, axis=1)
    x = x[:, :2]
    if len(x) < n_expected:
        x = np.concatenate([x, np.zeros((n_expected - len(x), 2))], axis=0)
    return x[:n_expected].copy()


if __name__ == "__main__":
    import json
    import sys

    pdir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("music/StreamBreaker_OnAirAnthem")
    meta = json.loads((pdir / "song.json").read_text(encoding="utf-8"))
    flp = build_flp(pdir, meta)
    render_with_fl(flp, pdir / "render" / "FL_render.wav")
