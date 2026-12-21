"""Convert VCTK 0.92 (Hugging Face's official Parquet conversion of VCTK-Corpus-0.92.zip, CSTR-Edinburgh/vctk,
refs/convert/parquet) to 16 kHz mono 16-bit FLAC in a LibriSpeech-style layout, microphone mic1 only:

    <out>/LibriSpeech/vctk/<spk>/0/<spk>-0-<utt>.flac       (+ <spk>-0.trans.txt, conversion_report.json)

Resampling 48 kHz -> 16 kHz with scipy.signal.resample_poly(x, 1, 3) (polyphase, anti-aliased, exact ratio).
  python -I vctk_convert.py <parquet dir> <out dir> [--workers 6]
Needs pyarrow, soundfile, scipy. Reads the parquet files only; never modifies them.
"""
from __future__ import annotations

import argparse
import glob
import io
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor


def convert_file(args):
    import numpy as np
    import pyarrow.parquet as pq
    import soundfile as sf
    from scipy.signal import resample_poly
    path, out_root = args
    t = pq.read_table(path, columns=["speaker_id", "audio", "file", "text"])
    done, skipped, per = 0, 0, {}
    trans = {}
    for spk, audio, fname, text in zip(*(t.column(c).to_pylist() for c in ("speaker_id", "audio", "file", "text"))):
        base = os.path.basename(fname)
        if not base.endswith("_mic1.flac"):
            continue
        utt = base[len(spk) + 1:-len("_mic1.flac")]
        w, sr = sf.read(io.BytesIO(audio["bytes"]), dtype="float64")
        if w.ndim > 1:
            w = w.mean(1)
        if sr != 48000:
            skipped += 1
            continue
        y = resample_poly(w, 1, 3)
        peak = float(np.max(np.abs(y))) if len(y) else 0.0
        if peak > 1.0:
            y = y / peak
        d = os.path.join(out_root, "LibriSpeech", "vctk", spk, "0")
        os.makedirs(d, exist_ok=True)
        uid = f"{spk}-0-{utt}"
        sf.write(os.path.join(d, uid + ".flac"), y, 16000, subtype="PCM_16", format="FLAC")
        trans.setdefault(spk, []).append(f"{uid} {text or ''}".rstrip())
        p = per.setdefault(spk, {"clips": 0, "seconds": 0.0, "clips_3_20s": 0})
        p["clips"] += 1
        p["seconds"] += len(y) / 16000
        p["clips_3_20s"] += int(3.0 <= len(y) / 16000 <= 20.0)
        done += 1
    return path, done, skipped, per, trans


def main(argv=None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("parquet_dir")
    ap.add_argument("out_dir")
    ap.add_argument("--workers", type=int, default=4)
    a = ap.parse_args(argv)
    files = sorted(glob.glob(os.path.join(a.parquet_dir, "*.parquet")))
    if not files:
        sys.exit(f"no parquet files in {a.parquet_dir}")
    per, trans, total, skipped = {}, {}, 0, 0
    with ProcessPoolExecutor(max_workers=a.workers) as ex:
        for path, n, s, p, tr in ex.map(convert_file, [(f, a.out_dir) for f in files]):
            total += n
            skipped += s
            for spk, v in p.items():
                q = per.setdefault(spk, {"clips": 0, "seconds": 0.0, "clips_3_20s": 0})
                for k in q:
                    q[k] += v[k]
            for spk, lines in tr.items():
                trans.setdefault(spk, []).extend(lines)
            print(f"vctk: {os.path.basename(path)}: {n} mic1 clips (total {total})", flush=True)
    for spk, lines in trans.items():
        d = os.path.join(a.out_dir, "LibriSpeech", "vctk", spk, "0")
        with open(os.path.join(d, f"{spk}-0.trans.txt"), "w", encoding="utf-8") as f:
            f.write("\n".join(sorted(lines)) + "\n")
    rep = {"source": "huggingface.co/datasets/CSTR-Edinburgh/vctk refs/convert/parquet (VCTK-Corpus-0.92)",
           "mic": "mic1", "sample_rate": 16000, "resampler": "scipy.signal.resample_poly(x, 1, 3)",
           "clips": total, "skipped_non_48k": skipped, "speakers": len(per),
           "speakers_with_28_clips_3_20s": sum(v["clips_3_20s"] >= 28 for v in per.values()), "per_speaker": per}
    with open(os.path.join(a.out_dir, "LibriSpeech", "vctk", "conversion_report.json"), "w", encoding="utf-8") as f:
        json.dump(rep, f, indent=1)
    print(f"vctk: done: {total} clips, {len(per)} speakers, "
          f"{rep['speakers_with_28_clips_3_20s']} with >= 28 clips of 3-20 s; skipped {skipped}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
