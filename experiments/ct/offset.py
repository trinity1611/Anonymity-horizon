"""C3: the offset c derived from the Gaussian identification model (docs/PREREGISTRATION_C3.md).

    V(N) = E[(1 - p(t, D))^(N-1)],   p(t, D) = P(||t - c'||^2 < D | t, D)
    t = mu + xi/sqrt(n),  D = ||xi/sqrt(n) - zeta/sqrt(e)||^2,  mu ~ N(0, Lambda),  c' ~ N(0, Lambda + I/e)
    log N_c^model solves V = 0.5 (same grid and interpolation as the observed transitions); c^model = log N_c^model - I.
No free parameter: the spectrum Lambda comes from development speakers exactly as in C1/C2.
"""
from __future__ import annotations

import csv
import json
import math
from pathlib import Path

import numpy as np

from . import analysis as A

R_OUT, M_COMP, SEED = 6000, 6000, 20261209
FIXED_C = 0.8206441390031702
MAE_MAX, K_MARGIN, MIN_CELLS = 0.30, 0.05, 20


def model_curve(lam: np.ndarray, n: int, npop, rng, e: int = A.E_ENROL, R: int = R_OUT, M: int = M_COMP):
    """Model success V(N) on the grid, and the per-draw competitor-win probabilities p."""
    lam = np.asarray(lam, float)
    k = len(lam)
    xi = rng.standard_normal((R, k))
    ze = rng.standard_normal((R, k))
    t = rng.standard_normal((R, k)) * np.sqrt(lam) + xi / math.sqrt(n)
    D = ((xi / math.sqrt(n) - ze / math.sqrt(e)) ** 2).sum(1)
    cp = rng.standard_normal((M, k)) * np.sqrt(lam + 1.0 / e)
    c2 = (cp ** 2).sum(1)
    p = np.empty(R)
    for i in range(0, R, 500):
        tt = t[i:i + 500]
        d = (tt ** 2).sum(1)[:, None] - 2 * tt @ cp.T + c2[None, :]
        p[i:i + 500] = (d < D[i:i + 500, None]).mean(1)
    return [float(np.mean((1 - p) ** (N - 1))) for N in npop], p


def _load(p: Path) -> dict:
    with np.load(p, allow_pickle=False) as z:
        return {k: z[k] for k in z.files}


def experiment_cells(name: str, root: Path, rng, R: int = R_OUT, M: int = M_COMP, ks=A.KS, ns=A.NS,
                     reps=A.REPS, log=print) -> list[dict]:
    """Model prediction for every cell of one experiment, joined with its observed evaluation transitions."""
    dev, ev = _load(root / "features" / "dev.npz"), _load(root / "features" / "eval.npz")
    obs = {(r["rep"], int(r["k"]), float(r["c"]), int(r["n"])): r
           for r in csv.DictReader(open(root / "analysis" / "cells.csv", encoding="utf-8")) if r["split"] == "eval"}
    res = json.loads((root / "analysis" / "results.json").read_text())
    n_eval = len(np.unique(ev["speaker"]))
    npop = [N for N in A.NPOP + [48] if N <= n_eval]
    rows = []
    for rep in reps:
        b0 = res["scores"][rep].get("fitted_on_dev", {}).get("B0_constant", float("nan"))
        g = A.geometry(dev, rep)
        Zd = (dev[f"{rep}_mean"] - g["mu"]) @ g["W"]
        for k in ks:
            Yd = Zd @ g["B"][:, :k]
            Bm, Vw = A.manova(Yd, dev["speaker"])
            wbar = float(np.trace(Vw) / k)
            for cn in A.CS:
                lam = A.spectrum(Bm, Vw, cn * wbar)
                for n in ns:
                    V, p = model_curve(lam, n, npop, rng, R=R, M=M)
                    st, lnc = A.transition(V, npop)
                    I = A.predicted_I(lam, n)
                    o = obs.get((rep, k, cn, n), {})
                    pmed = float(np.median(p))
                    rows.append({"experiment": name, "rep": rep, "k": k, "c": cn, "n": n, "I": I,
                                 "model_status": st, "logNc_model": lnc, "c_model": lnc - I if st == "bracketed" else float("nan"),
                                 "obs_status": o.get("status", "missing"), "logNc_obs": float(o.get("logNc", "nan") or "nan"),
                                 "B0": b0, "p_median": pmed,
                                 "S4_log_ln2": math.log(math.log(2)),
                                 "S4_minus_logp_minus_I": (-math.log(pmed) - I) if pmed > 0 else float("nan")})
        log(f"ct offset: {name} {rep} done")
    return rows


def _mae(a, b) -> float:
    return float(np.mean(np.abs(np.asarray(a) - np.asarray(b))))


def summarize(rows: list[dict], rep: str, label: str) -> dict:
    sel = [r for r in rows if r["rep"] == rep and r["model_status"] == "bracketed" and r["obs_status"] == "bracketed"]
    if not sel:
        return {"n_cells": 0}
    obs = np.array([r["logNc_obs"] for r in sel])
    M = np.array([r["logNc_model"] for r in sel])
    K = np.array([r["I"] + FIXED_C for r in sel])
    B = np.array([r["B0"] for r in sel])
    out = {"set": label, "n_cells": len(sel), "MAE": {"M_derived": _mae(M, obs), "K_I_plus_0.82": _mae(K, obs),
                                                       "B0": _mae(B, obs)},
           "mean_c_model": float(np.mean([r["c_model"] for r in sel])),
           "mean_c_observed": float(np.mean(obs - np.array([r["I"] for r in sel]))),
           "corr_model_obs": float(np.corrcoef(M, obs)[0, 1]) if len(sel) > 2 else float("nan")}
    rng = np.random.default_rng(SEED + 1)
    d = []
    for _ in range(A.N_BOOT):
        j = rng.integers(0, len(sel), len(sel))
        d.append(_mae(B[j], obs[j]) - _mae(M[j], obs[j]))
    out["B0_minus_M_ci95"] = [float(np.quantile(d, 0.025)), float(np.quantile(d, 0.975))]
    s4 = [r for r in sel if not math.isnan(r["S4_minus_logp_minus_I"])]
    if s4:
        out["S4_decomposition_mean"] = {"log_ln2": math.log(math.log(2)),
                                        "minus_logp_minus_I": float(np.mean([r["S4_minus_logp_minus_I"] for r in s4])),
                                        "remainder": float(np.mean([r["c_model"] - math.log(math.log(2))
                                                                    - r["S4_minus_logp_minus_I"] for r in s4]))}
    return out


def run(c1: Path, c2: Path, out: Path, R: int = R_OUT, M: int = M_COMP, ks=A.KS, ns=A.NS, log=print) -> dict:
    out.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    rows = experiment_cells("C1", c1, rng, R, M, ks, ns, log=log) + experiment_cells("C2", c2, rng, R, M, ks, ns, log=log)
    res = {"preregistration": "docs/PREREGISTRATION_C3.md",
           "primary_wavlm_pooled": summarize(rows, "wavlm", "C1+C2"),
           "S2_logmel_pooled": summarize(rows, "logmel", "C1+C2"),
           "S3": {e: summarize([r for r in rows if r["experiment"] == e], "wavlm", e) for e in ("C1", "C2")}}
    p = res["primary_wavlm_pooled"]
    if p.get("n_cells", 0) < MIN_CELLS:
        verdict = "UNINFORMATIVE"
    else:
        m = p["MAE"]
        verdict = "PASS" if (m["M_derived"] <= MAE_MAX and m["M_derived"] <= m["K_I_plus_0.82"] + K_MARGIN
                             and m["M_derived"] < m["B0"] and p["B0_minus_M_ci95"][0] > 0) else "FAIL"
    res["decision"] = {"C3_primary": verdict}
    with open(out / "offset_cells.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    (out / "results.json").write_text(json.dumps(res, indent=2, default=float), encoding="utf-8")
    log(f"ct offset decision: {res['decision']}")
    return res


def run_one(root: Path, name: str, out: Path, R: int = R_OUT, M: int = M_COMP, ks=A.KS, ns=A.NS,
            prereg: str = "docs/PREREGISTRATION_VCTK.md", log=print) -> dict:
    """The derived-offset test (C3 rule) on one experiment folder (features/ + analysis/)."""
    out.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    rows = experiment_cells(name, root, rng, R, M, ks, ns, log=log)
    res = {"preregistration": prereg, "primary_wavlm": summarize(rows, "wavlm", name),
           "S1_logmel": summarize(rows, "logmel", name)}

    def verdict(p):
        if p.get("n_cells", 0) < MIN_CELLS:
            return "UNINFORMATIVE"
        m = p["MAE"]
        return "PASS" if (m["M_derived"] <= MAE_MAX and m["M_derived"] <= m["K_I_plus_0.82"] + K_MARGIN
                          and m["M_derived"] < m["B0"] and p["B0_minus_M_ci95"][0] > 0) else "FAIL"
    res["decision"] = {"derived_rule(wavlm)": verdict(res["primary_wavlm"]),
                       "S1_derived_rule(logmel)": verdict(res["S1_logmel"])}
    with open(out / "offset_cells.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    (out / "results.json").write_text(json.dumps(res, indent=2, default=float), encoding="utf-8")
    log(f"ct offset decision ({name}): {res['decision']}")
    return res
