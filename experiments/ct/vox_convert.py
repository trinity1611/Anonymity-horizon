"""Convert VoxPopuli English (facebook/voxpopuli, en, Parquet: validation, test and the downloaded train shards) to
16 kHz mono 16-bit FLAC in a LibriSpeech-style layout, keeping only speakers with at least --min-clips clips:

    <out>/LibriSpeech/voxpopuli/<spk>/0/<spk>-0-<audio_id>.flac      (+ <spk>-0.trans.txt, conversion_report.json)

A clip that appears in several files (same audio_id) is written once. Audio not at 16 kHz is resampled with
scipy.signal.resample_poly. Reads the parquet files only.
  python -I vox_convert.py <parquet dir> <out dir> [--min-clips 28]
"""
from __future__ import annotations

import argparse
import collections
import glob
import io
import json
import math
import os
import re
import sys


def main(argv=None) -> int:
    import numpy as np
    import pyarrow.parquet as pq
    import soundfile as sf
    from scipy.signal import resample_poly
    ap = argparse.ArgumentParser()
    ap.add_argument("parquet_dir")
    ap.add_argument("out_dir")
    ap.add_argument("--min-clips", type=int, default=28)
    a = ap.parse_args(argv)
    files = sorted(glob.glob(os.path.join(a.parquet_dir, "*.parquet")))
    if not files:
        sys.exit("no parquet files")
    count = collections.Counter()
    seen = set()
    for f in files:
        t = pq.read_table(f, columns=["speaker_id", "audio_id"]).to_pydict()
        for s, u in zip(t["speaker_id"], t["audio_id"]):
            if (s, u) not in seen:
                seen.add((s, u))
                count[s] += 1
    keep = {s for s, v in count.items() if v >= a.min_clips and s not in ("", "None", None)}
    print(f"vox: {len(count)} speakers, keeping {len(keep)} with >= {a.min_clips} clips", flush=True)
    written, per, trans, resampled = set(), {}, collections.defaultdict(list), 0
    for f in files:
        pf = pq.ParquetFile(f)
        for b in pf.iter_batches(batch_size=256, columns=["speaker_id", "audio_id", "audio", "normalized_text"]):
            d = b.to_pydict()
            for s, u, au, txt in zip(d["speaker_id"], d["audio_id"], d["audio"], d["normalized_text"]):
                if s not in keep or u in written:
                    continue
                w, sr = sf.read(io.BytesIO(au["bytes"]), dtype="float64")
                if w.ndim > 1:
                    w = w.mean(1)
                if sr != 16000:
                    g = math.gcd(16000, sr)
                    w = resample_poly(w, 16000 // g, sr // g)
                    resampled += 1
                pk = float(np.max(np.abs(w))) if len(w) else 0.0
                if pk > 1.0:
                    w = w / pk
                od = os.path.join(a.out_dir, "LibriSpeech", "voxpopuli", s, "0")
                os.makedirs(od, exist_ok=True)
                uid = f"{s}-0-" + re.sub(r"[^A-Za-z0-9._-]", "-", u)      # VoxPopuli ids contain ':'
                sf.write(os.path.join(od, uid + ".flac"), w, 16000, subtype="PCM_16", format="FLAC")
                trans[s].append(f"{uid} {(txt or '').upper()}".rstrip())
                p = per.setdefault(s, {"clips": 0, "seconds": 0.0, "clips_3_20s": 0})
                p["clips"] += 1
                p["seconds"] += len(w) / 16000
                p["clips_3_20s"] += int(3.0 <= len(w) / 16000 <= 20.0)
                written.add(u)
        print(f"vox: {os.path.basename(f)} done, {len(written)} clips written", flush=True)
    for s, lines in trans.items():
        with open(os.path.join(a.out_dir, "LibriSpeech", "voxpopuli", s, "0", f"{s}-0.trans.txt"), "w", encoding="utf-8") as fh:
            fh.write("\n".join(sorted(lines)) + "\n")
    rep = {"source": "huggingface.co/datasets/facebook/voxpopuli (en): " + ", ".join(os.path.basename(f) for f in files),
           "clips": len(written), "speakers": len(per), "resampled": resampled,
           "speakers_with_28_clips_3_20s": sum(v["clips_3_20s"] >= 28 for v in per.values()), "per_speaker": per}
    with open(os.path.join(a.out_dir, "LibriSpeech", "voxpopuli", "conversion_report.json"), "w", encoding="utf-8") as fh:
        json.dump(rep, fh, indent=1)
    print(f"vox: done: {len(written)} clips, {len(per)} speakers, {rep['speakers_with_28_clips_3_20s']} with >= 28 clips "
          f"of 3-20 s; resampled {resampled}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
