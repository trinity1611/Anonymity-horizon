"""C1 analysis, exactly as frozen in docs/PREREGISTRATION_C1.md.

Development speakers (dev-clean) give the geometry: frame whitening, content subspaces B_k (character LDA), the
MANOVA spectrum of the projected utterance vectors and the attacker's metric. The prediction
I = ½ Σ log(1 + n_eff λ_j) uses no attack outcome. Identification curves are measured on both speaker sets; the
primary test compares predicted and observed transitions on the held-out evaluation speakers (test-clean).
"""
from __future__ import annotations

import csv
import json
import math
import time
from pathlib import Path

import numpy as np

SHRINK = 0.1
KS = [4, 8, 16, 24]
CS = [0.0, 0.25, 1.0, 4.0]
NS = [1, 2, 4, 8]
NPOP = [2, 3, 4, 6, 8, 12, 16, 24, 32, 40]
E_ENROL = 20
R_POP = 200
TAU = 0.5
N_BOOT = 2000
SEED = 20261205
REPS = ("wavlm", "logmel")
PRIMARY = "wavlm"


def _shrunk(C: np.ndarray, s: float = SHRINK) -> np.ndarray:
    d = C.shape[0]
    return (1 - s) * C + s * (np.trace(C) / d) * np.eye(d)


def _inv_sqrt(C: np.ndarray) -> np.ndarray:
    w, V = np.linalg.eigh(C)
    return V @ np.diag(1.0 / np.sqrt(np.maximum(w, 1e-12))) @ V.T


def geometry(dev: dict, rep: str, kmax: int = max(KS)) -> dict:
    """Whitening (total frame covariance, shrinkage) and character-LDA content directions from development stats."""
    n = float(dev[f"{rep}_n"])
    mu = dev[f"{rep}_s1"] / n
    C = dev[f"{rep}_s2"] / n - np.outer(mu, mu)
    W = _inv_sqrt(_shrunk(C))
    cn, cs = dev[f"{rep}_cn"], dev[f"{rep}_cs"]
    keep = cn > 0
    m_c = cs[keep] / cn[keep, None]
    m = cs[keep].sum(0) / cn[keep].sum()
    D = (m_c - m) @ W
    Sb = (D * (cn[keep] / cn[keep].sum())[:, None]).T @ D
    w, V = np.linalg.eigh(Sb)
    B = V[:, np.argsort(w)[::-1][:kmax]]
    return {"mu": mu, "W": W, "B": B, "n_classes": int(keep.sum())}


def manova(Y: np.ndarray, spk: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """One-way random-effects MANOVA, method of moments: (Sigma_B, Sigma_W)."""
    ids = np.unique(spk)
    N, a = len(Y), len(ids)
    grand = Y.mean(0)
    Sw = np.zeros((Y.shape[1],) * 2)
    Sb = np.zeros_like(Sw)
    sizes = []
    for s in ids:
        Ys = Y[spk == s]
        ms = Ys.mean(0)
        R = Ys - ms
        Sw += R.T @ R
        Sb += len(Ys) * np.outer(ms - grand, ms - grand)
        sizes.append(len(Ys))
    sizes = np.array(sizes, float)
    Vw = Sw / (N - a)
    k0 = (N - (sizes ** 2).sum() / N) / (a - 1)
    Bm = (Sb / (a - 1) - Vw) / k0
    return Bm, Vw


def spectrum(Bm: np.ndarray, Vw: np.ndarray, tau2: float) -> np.ndarray:
    from scipy.linalg import eigh
    lam = eigh(Bm, _shrunk(Vw) + tau2 * np.eye(len(Vw)), eigvals_only=True)
    return np.clip(lam, 0.0, None)


def n_eff(n: int, e: int = E_ENROL) -> float:
    return n * e / (n + e)


def predicted_I(lam: np.ndarray, n: int) -> float:
    return float(0.5 * np.sum(np.log1p(n_eff(n) * lam)))


def curves(Y: np.ndarray, spk: np.ndarray, T: np.ndarray, tau: float, ns, npop, R: int, rng) -> dict:
    """Mean closed-set top-1 success V(N) for each n (Mahalanobis nearest centroid, fresh release noise)."""
    ids = np.unique(spk)
    per = [Y[spk == s] for s in ids]
    S, k = len(ids), Y.shape[1]
    out = {}
    for n in ns:
        V = []
        for N in npop:
            if N > S:
                V.append(float("nan"))
                continue
            acc = 0.0
            for _ in range(R):
                chosen = rng.choice(S, N, replace=False)
                X = np.stack([per[c][rng.choice(len(per[c]), E_ENROL + n, replace=False)] for c in chosen])
                if tau > 0:
                    X = X + tau * rng.standard_normal(X.shape)
                cen = X[:, :E_ENROL].mean(1) @ T
                tst = X[:, E_ENROL:].mean(1) @ T
                d = (tst ** 2).sum(1)[:, None] - 2 * tst @ cen.T + (cen ** 2).sum(1)[None, :]
                acc += float(np.mean(d.argmin(1) == np.arange(N)))
            V.append(acc / R)
        out[n] = V
    return out


def transition(V: list[float], npop) -> tuple[str, float]:
    """('bracketed', log N_c) | ('left', nan) | ('right', nan): first crossing below TAU, interpolated in log N."""
    pts = [(N, v) for N, v in zip(npop, V) if not math.isnan(v)]
    if not pts:
        return "none", float("nan")
    if pts[0][1] < TAU:
        return "left", float("nan")
    for (N0, v0), (N1, v1) in zip(pts, pts[1:]):
        if v1 < TAU <= v0:
            f = (v0 - TAU) / (v0 - v1)
            return "bracketed", math.log(N0) + f * (math.log(N1) - math.log(N0))
    return "right", float("nan")


def run(dev: dict, ev: dict, out: Path, R: int = R_POP, ks=KS, log=print, npop=None, fixed_c: dict | None = None,
        prereg: str = "docs/PREREGISTRATION_C1.md") -> dict:
    npop = list(npop or NPOP)
    out.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    t0 = time.time()
    cells, curve_rows, refs = [], [], {}
    for rep in REPS:
        g = geometry(dev, rep)
        Zd = (dev[f"{rep}_mean"] - g["mu"]) @ g["W"]
        Ze = (ev[f"{rep}_mean"] - g["mu"]) @ g["W"]
        sd, se = dev["speaker"], ev["speaker"]
        npop_d = [N for N in npop if N <= len(np.unique(sd))]
        npop_e = [N for N in npop if N <= len(np.unique(se))]
        # identity reference (not scored)
        Bm, Vw = manova(Zd, sd)
        lam0 = spectrum(Bm, Vw, 0.0)
        T0 = _inv_sqrt(_shrunk(Vw))
        refs[rep] = {"I_pred": {n: predicted_I(lam0, n) for n in NS},
                     "curve_eval": curves(Ze, se, T0, 0.0, NS, npop_e, max(20, R // 10), rng)}
        for k in ks:
            Bk = g["B"][:, :k]
            Yd, Ye = Zd @ Bk, Ze @ Bk
            Bm, Vw = manova(Yd, sd)
            wbar = float(np.trace(Vw) / k)
            for c in CS:
                tau2 = c * wbar
                lam = spectrum(Bm, Vw, tau2)
                T = _inv_sqrt(_shrunk(Vw) + tau2 * np.eye(k))
                cd = curves(Yd, sd, T, math.sqrt(tau2), NS, npop_d, R, rng)
                ce = curves(Ye, se, T, math.sqrt(tau2), NS, npop_e, R, rng)
                for n in NS:
                    I = predicted_I(lam, n)
                    for split, cv, npop in (("dev", cd, npop_d), ("eval", ce, npop_e)):
                        status, lnc = transition(cv[n], npop)
                        cells.append({"rep": rep, "k": k, "c": c, "n": n, "n_eff": n_eff(n), "split": split,
                                      "I_pred": I, "status": status, "logNc": lnc,
                                      "logN_max": math.log(max(npop)), "lam_sum": float(lam.sum()),
                                      "lam_max": float(lam.max())})
                        for N, v in zip(npop, cv[n]):
                            curve_rows.append({"rep": rep, "k": k, "c": c, "n": n, "split": split, "N": N, "V": v})
                log(f"ct: {rep} k={k} c={c}: lam_max={lam.max():.3f}  I(n=1..8)="
                    f"{[round(predicted_I(lam, n), 2) for n in NS]}  ({time.time() - t0:.0f} s)")
    res = decide(cells) if fixed_c is None else decide_fixed(cells, fixed_c)
    res["identity_reference"] = refs
    res["preregistration"] = prereg
    res["n_speakers"] = {"dev": int(len(np.unique(dev["speaker"]))), "eval": int(len(np.unique(ev["speaker"])))}
    res["n_utterances"] = {"dev": int(len(dev["speaker"])), "eval": int(len(ev["speaker"]))}
    for name, rows in (("cells.csv", cells), ("curves.csv", curve_rows)):
        with open(out / name, "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
            w.writeheader()
            w.writerows(rows)
    (out / "results.json").write_text(json.dumps(res, indent=2, default=float), encoding="utf-8")
    log(f"ct decision: {res['decision']}")
    return res


def _mae(pred, obs) -> float:
    return float(np.mean(np.abs(np.asarray(pred) - np.asarray(obs))))


def score_rep(cells: list[dict], rep: str, rng) -> dict:
    dev = [c for c in cells if c["rep"] == rep and c["split"] == "dev" and c["status"] == "bracketed"]
    ev = [c for c in cells if c["rep"] == rep and c["split"] == "eval"]
    br = [c for c in ev if c["status"] == "bracketed"]
    out = {"n_bracketed_eval": len(br), "n_bracketed_dev": len(dev),
           "censored_eval": {s: sum(c["status"] == s for c in ev) for s in ("left", "right")}}
    # side correctness of censored cells (S2)
    side = [(c["I_pred"] < math.log(2)) if c["status"] == "left" else (c["I_pred"] > c["logN_max"])
            for c in ev if c["status"] in ("left", "right")]
    out["censored_side_correct"] = f"{sum(side)}/{len(side)}"
    if not dev:
        out["note"] = "no bracketed development cells: baselines cannot be fitted"
        return out
    b0 = float(np.mean([c["logNc"] for c in dev]))
    cr = float(np.median([c["logNc"] - (c["k"] / 2) * math.log(c["n_eff"]) for c in dev]))
    ci = float(np.median([c["logNc"] - c["I_pred"] for c in dev]))
    out["fitted_on_dev"] = {"B0_constant": b0, "B1_rank_law_c": cr, "S3_I_plus_c": ci}
    if not br:
        return out
    obs = np.array([c["logNc"] for c in br])
    pI = np.array([c["I_pred"] for c in br])
    p0 = np.full(len(br), b0)
    p1 = np.array([(c["k"] / 2) * math.log(c["n_eff"]) + cr for c in br])
    p3 = pI + ci
    out["MAE"] = {"I_raw": _mae(pI, obs), "B0_constant": _mae(p0, obs), "B1_rank_law": _mae(p1, obs),
                  "S3_I_plus_c": _mae(p3, obs)}
    d0, d1 = [], []
    for _ in range(N_BOOT):
        j = rng.integers(0, len(br), len(br))
        d0.append(_mae(p0[j], obs[j]) - _mae(pI[j], obs[j]))
        d1.append(_mae(p1[j], obs[j]) - _mae(pI[j], obs[j]))
    out["diff_ci95"] = {"B0_minus_I": [float(np.quantile(d0, 0.025)), float(np.quantile(d0, 0.975))],
                        "B1_minus_I": [float(np.quantile(d1, 0.025)), float(np.quantile(d1, 0.975))]}
    out["corr_pred_obs"] = float(np.corrcoef(pI, obs)[0, 1]) if len(br) > 2 else float("nan")
    # S4: rank-law slopes (descriptive)
    slopes = []
    for k in KS:
        for c in CS:
            pts = [x for x in br if x["k"] == k and x["c"] == c]
            if len(pts) >= 2:
                x = np.log([p["n_eff"] for p in pts])
                so = np.polyfit(x, [p["logNc"] for p in pts], 1)[0]
                sp = np.polyfit(x, [p["I_pred"] for p in pts], 1)[0]
                slopes.append({"k": k, "c": c, "slope_obs": float(so), "slope_I": float(sp)})
    out["S4_slopes"] = slopes
    return out


C2_FIXED_C = {"wavlm": 0.8206441390031702, "logmel": 1.1175023961572133}   # from C1 development speakers
C2_MAE_MAX = 0.30


def score_fixed(cells: list[dict], rep: str, c: float, rng) -> dict:
    """C2 (docs/PREREGISTRATION_C2.md): prediction I + c with c fixed in advance; baselines fitted on development."""
    dev = [x for x in cells if x["rep"] == rep and x["split"] == "dev" and x["status"] == "bracketed"]
    ev = [x for x in cells if x["rep"] == rep and x["split"] == "eval"]
    br = [x for x in ev if x["status"] == "bracketed"]
    out = {"fixed_c": c, "n_bracketed_eval": len(br), "n_bracketed_dev": len(dev),
           "censored_eval": {s: sum(x["status"] == s for x in ev) for s in ("left", "right")}}
    side = [(x["I_pred"] + c < math.log(2)) if x["status"] == "left" else (x["I_pred"] + c > x["logN_max"])
            for x in ev if x["status"] in ("left", "right")]
    out["censored_side_correct"] = f"{sum(side)}/{len(side)}"
    if not dev or not br:
        out["note"] = "too few bracketed cells for baselines or scoring"
        return out
    b0 = float(np.mean([x["logNc"] for x in dev]))
    c1 = float(np.median([x["logNc"] - (x["k"] / 2) * math.log(x["n_eff"]) for x in dev]))
    out["fitted_on_dev"] = {"B0_constant": b0, "B1_rank_law_c": c1,
                            "S2_c_refit": float(np.median([x["logNc"] - x["I_pred"] for x in dev]))}
    obs = np.array([x["logNc"] for x in br])
    pI = np.array([x["I_pred"] for x in br])
    pc = pI + c
    p0 = np.full(len(br), b0)
    p1 = np.array([(x["k"] / 2) * math.log(x["n_eff"]) + c1 for x in br])
    out["MAE"] = {"I_plus_fixed_c": _mae(pc, obs), "B0_constant": _mae(p0, obs), "B1_rank_law": _mae(p1, obs),
                  "S4_I_zero_constant": _mae(pI, obs)}
    d0, d1 = [], []
    for _ in range(N_BOOT):
        j = rng.integers(0, len(br), len(br))
        d0.append(_mae(p0[j], obs[j]) - _mae(pc[j], obs[j]))
        d1.append(_mae(p1[j], obs[j]) - _mae(pc[j], obs[j]))
    out["diff_ci95"] = {"B0_minus_pred": [float(np.quantile(d0, 0.025)), float(np.quantile(d0, 0.975))],
                        "B1_minus_pred": [float(np.quantile(d1, 0.025)), float(np.quantile(d1, 0.975))]}
    out["corr_I_obs"] = float(np.corrcoef(pI, obs)[0, 1]) if len(br) > 2 else float("nan")
    out["mean_error_obs_minus_pred"] = float(np.mean(obs - pc))
    return out


def _verdict_fixed(s: dict) -> str:
    if s["n_bracketed_eval"] < 6 or "MAE" not in s:
        return "UNINFORMATIVE"
    m, ci = s["MAE"], s["diff_ci95"]
    ok = (m["I_plus_fixed_c"] <= C2_MAE_MAX and m["I_plus_fixed_c"] < m["B0_constant"]
          and m["I_plus_fixed_c"] < m["B1_rank_law"] and ci["B0_minus_pred"][0] > 0 and ci["B1_minus_pred"][0] > 0)
    return "PASS" if ok else "FAIL"


def decide_fixed(cells: list[dict], fixed_c: dict) -> dict:
    rng = np.random.default_rng(SEED + 2)
    res = {"scores": {rep: score_fixed(cells, rep, fixed_c[rep], rng) for rep in REPS}}
    res["decision"] = {"C2_primary(wavlm)": _verdict_fixed(res["scores"][PRIMARY]),
                       "S1(logmel)": _verdict_fixed(res["scores"]["logmel"])}
    return res


def decide(cells: list[dict]) -> dict:
    rng = np.random.default_rng(SEED + 1)
    res = {"scores": {rep: score_rep(cells, rep, rng) for rep in REPS}}
    p = res["scores"][PRIMARY]
    if p["n_bracketed_eval"] < 6 or "MAE" not in p:
        verdict = "UNINFORMATIVE"
    else:
        m, ci = p["MAE"], p["diff_ci95"]
        ok = (m["I_raw"] < m["B0_constant"] and m["I_raw"] < m["B1_rank_law"] and ci["B0_minus_I"][0] > 0
              and ci["B1_minus_I"][0] > 0 and m["I_raw"] <= 0.5)
        verdict = "PASS" if ok else "FAIL"
    s = res["scores"]["logmel"]
    if s["n_bracketed_eval"] < 6 or "MAE" not in s:
        s1 = "UNINFORMATIVE"
    else:
        m, ci = s["MAE"], s["diff_ci95"]
        s1 = "PASS" if (m["I_raw"] < m["B0_constant"] and m["I_raw"] < m["B1_rank_law"] and ci["B0_minus_I"][0] > 0
                        and ci["B1_minus_I"][0] > 0 and m["I_raw"] <= 0.5) else "FAIL"
    res["decision"] = {"C1_primary(wavlm)": verdict, "S1(logmel)": s1}
    return res
