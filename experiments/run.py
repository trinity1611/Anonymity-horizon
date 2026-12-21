"""Combined-theory experiments (docs/PREREGISTRATION_C1.md).

  python -I run.py extract --root <dir containing LibriSpeech/> --subset dev-clean --out feats/dev.npz --stats [--device cuda]
  python -I run.py extract --root ... --subset test-clean --out feats/eval.npz [--device cuda]
  python -I run.py analyse --dev feats/dev.npz --eval feats/eval.npz --out results/c1
  python -I run.py smoke --root <dir> --out <dir>   (laptop plumbing test: 12 dev-clean speakers split 6/6, few populations)
Models are read from $GC_ASSETS (default ~/voice-anon-assets), offline.
"""
from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
os.environ.setdefault("HF_HUB_OFFLINE", "1")
os.environ.setdefault("TRANSFORMERS_OFFLINE", "1")


def _load(p: Path) -> dict:
    import numpy as np
    with np.load(p, allow_pickle=False) as z:
        return {k: z[k] for k in z.files}


def main(argv=None) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("command", choices=["extract", "analyse", "smoke", "smoke-c2", "offset", "smoke-offset",
                                        "nonlinear", "smoke-nonlinear", "offset-one", "nonlinear-one", "audio", "smoke-audio"])
    ap.add_argument("--max-utt", type=int, default=None)
    ap.add_argument("--min-utt", type=int, default=None)
    ap.add_argument("--train", help="C4b: train-clean-100 features (npz) for the control decoder")
    ap.add_argument("--root-exp", help="offset-one / nonlinear-one: experiment folder (features/ + analysis/)")
    ap.add_argument("--name", default="VCTK")
    ap.add_argument("--prereg", default="docs/PREREGISTRATION_C2.md")
    ap.add_argument("--c1", help="C3: C1 results folder (features/ + analysis/)")
    ap.add_argument("--c2dir", help="C3: C2 results folder (features/ + analysis/)")
    ap.add_argument("--half", choices=["dev", "eval"], help="C2: seeded speaker half of the subset")
    ap.add_argument("--c2", action="store_true", help="C2 analysis: c fixed from C1 (docs/PREREGISTRATION_C2.md)")
    ap.add_argument("--root")
    ap.add_argument("--subset")
    ap.add_argument("--out")
    ap.add_argument("--stats", action="store_true")
    ap.add_argument("--device", default="cpu")
    ap.add_argument("--dev")
    ap.add_argument("--eval")
    a = ap.parse_args(argv)
    assets = Path(os.path.expanduser(os.environ.get("GC_ASSETS") or "~/voice-anon-assets"))
    from ct import analysis, features
    if a.command == "extract":
        out = Path(a.out)
        if out.exists():
            raise FileExistsError(f"{out} exists; delete it to re-extract")
        kw = {}
        if a.max_utt:
            kw["max_utt"] = a.max_utt
        if a.min_utt:
            kw["min_utt"] = a.min_utt
        print(features.extract(Path(a.root), a.subset, out, assets, a.device, a.stats, half=a.half, **kw))
    elif a.command == "analyse":
        out = Path(a.out)
        if (out / "results.json").exists():
            raise FileExistsError(f"{out / 'results.json'} exists")
        if a.c2:
            analysis.run(_load(Path(a.dev)), _load(Path(a.eval)), out, npop=analysis.NPOP + [48],
                         fixed_c=analysis.C2_FIXED_C, prereg=a.prereg)
        else:
            analysis.run(_load(Path(a.dev)), _load(Path(a.eval)), out)
    elif a.command == "offset":
        from ct import offset
        out = Path(a.out)
        if (out / "results.json").exists():
            raise FileExistsError(f"{out / 'results.json'} exists")
        offset.run(Path(a.c1), Path(a.c2dir), out)
    elif a.command == "smoke-offset":
        from ct import offset
        offset.run(Path(a.c1), Path(a.c2dir), Path(a.out), R=600, M=600, ks=[4, 8], ns=[1, 4])
    elif a.command == "nonlinear":
        from ct import nonlinear
        out = Path(a.out)
        if (out / "results.json").exists():
            raise FileExistsError(f"{out / 'results.json'} exists")
        nonlinear.run(Path(a.c1), Path(a.c2dir), out, train=_load(Path(a.train)) if a.train else None)
    elif a.command == "smoke-nonlinear":
        from ct import nonlinear
        nonlinear.run(Path(a.c1), Path(a.c2dir), Path(a.out), R_pop=20, ks=[8], deltas=[0.2], ns=[1, 4], steps=50,
                      train=_load(Path(a.train)) if a.train else None)
    elif a.command == "offset-one":
        from ct import offset
        out = Path(a.out)
        if (out / "results.json").exists():
            raise FileExistsError(f"{out / 'results.json'} exists")
        offset.run_one(Path(a.root_exp), a.name, out, prereg=a.prereg)
    elif a.command == "nonlinear-one":
        from ct import nonlinear
        out = Path(a.out)
        if (out / "results.json").exists():
            raise FileExistsError(f"{out / 'results.json'} exists")
        nonlinear.run_one(Path(a.root_exp), a.name, out, train=_load(Path(a.train)) if a.train else None,
                          prereg=a.prereg)
    elif a.command in ("audio", "smoke-audio"):
        from ct import audio
        kdir = Path(os.path.expanduser(os.environ.get("CT_KNNVC") or "~/voice-anon-assets/knnvc"))
        audio.run(Path(a.root), Path(a.out), kdir, assets, a.device, smoke=(a.command == "smoke-audio"))
    elif a.command == "smoke-c2":
        out = Path(a.out)
        out.mkdir(parents=True, exist_ok=True)
        dv, ev = out / "smoke2_dev.npz", out / "smoke2_eval.npz"
        if not dv.exists():
            features.extract(Path(a.root), "dev-clean", dv, assets, a.device, True, max_utt=30, speakers=slice(0, 12),
                             half="dev")
        if not ev.exists():
            features.extract(Path(a.root), "dev-clean", ev, assets, a.device, False, max_utt=30, speakers=slice(0, 12),
                             half="eval")
        analysis.NS = [1, 4]
        analysis.run(_load(dv), _load(ev), out / "c2_smoke", R=20, ks=[4, 8], npop=[2, 3, 4, 6],
                     fixed_c=analysis.C2_FIXED_C, prereg="docs/PREREGISTRATION_C2.md")
    else:
        out = Path(a.out)
        out.mkdir(parents=True, exist_ok=True)
        dv, ev = out / "smoke_dev.npz", out / "smoke_eval.npz"
        if not dv.exists():
            features.extract(Path(a.root), "dev-clean", dv, assets, a.device, True, max_utt=30, speakers=slice(0, 6))
        if not ev.exists():
            features.extract(Path(a.root), "dev-clean", ev, assets, a.device, False, max_utt=30, speakers=slice(6, 12))
        analysis.NS, analysis.NPOP = [1, 4], [2, 3, 4, 6]
        analysis.run(_load(dv), _load(ev), out / "c1_smoke", R=20, ks=[4, 8])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
