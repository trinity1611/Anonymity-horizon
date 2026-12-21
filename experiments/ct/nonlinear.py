"""C4: nonlinear content-preserving anonymisers at population level (docs/PREREGISTRATION_C4.md).

In-class:  m(y) = (1 - d/2) y + (d/2) phi(y),  phi = W2 tanh(W1 y + b),  ||W1||, ||W2|| <= 1
           => ||Dm|| <= 1 and ||Dm - I|| <= d everywhere.   NL-T: phi trained to minimise the speaker Fisher ratio.
Control O: m(z) = B_k^T z - R (z - B_k B_k^T z)   (content kept exactly, but amplifying).
Floor:     C3 model transition at lambda_floor = eig(Sigma_B, Sigma_W + tau^2/(1-d)^2 I) (in-class),
           and at the delta = 0 projection spectrum (control).
"""
from __future__ import annotations

import csv
import json
import math
from pathlib import Path

import numpy as np

from . import analysis as A
from . import offset as O

KS = [8, 16, 24]
CS = [0.0, 1.0]
DELTAS = [0.1, 0.2, 0.4]
HIDDEN, STEPS, LR, SEED = 64, 1500, 0.01, 20261210
TOL, MAX_FRAC, MIN_CELLS, CONTROL_FRAC = 0.30, 0.05, 20, 0.5


def _torch():
    import torch
    torch.set_num_threads(int(__import__("os").environ.get("OMP_NUM_THREADS", "4")))
    return torch


def _renorm(torch, W):
    with torch.no_grad():
        s = torch.linalg.matrix_norm(W, ord=2)
        if s > 1:
            W.div_(s)


def make_phi(k: int, trained: bool, Y: np.ndarray, spk: np.ndarray, delta: float, tau2: float, seed: int,
             steps: int = STEPS):
    """Returns (W1, b, W2) as numpy arrays with spectral norms <= 1."""
    torch = _torch()
    g = torch.Generator().manual_seed(seed)
    W1 = torch.randn(HIDDEN, k, generator=g, dtype=torch.float64) / math.sqrt(k)
    b = torch.zeros(HIDDEN, dtype=torch.float64)
    W2 = torch.randn(k, HIDDEN, generator=g, dtype=torch.float64) / math.sqrt(HIDDEN)
    _renorm(torch, W1); _renorm(torch, W2)
    if trained:
        W1.requires_grad_(True); b.requires_grad_(True); W2.requires_grad_(True)
        Yt = torch.as_tensor(Y, dtype=torch.float64)
        ids = np.unique(spk)
        onehot = torch.as_tensor((spk[:, None] == ids[None, :]).astype(np.float64))
        cnt = onehot.sum(0)
        opt = torch.optim.Adam([W1, b, W2], lr=LR)
        eye = torch.eye(k, dtype=torch.float64)
        for _ in range(steps):
            out = (1 - delta / 2) * Yt + (delta / 2) * torch.tanh(Yt @ W1.T + b) @ W2.T
            means = (onehot.T @ out) / cnt[:, None]
            grand = out.mean(0)
            R = out - onehot @ means
            Sw = R.T @ R / (len(out) - len(ids))
            D = means - grand
            Sb = (D * (cnt / cnt.sum())[:, None]).T @ D
            J = torch.trace(torch.linalg.solve(Sw + (tau2 + 1e-6) * eye, Sb))
            opt.zero_grad()
            J.backward()
            opt.step()
            _renorm(torch, W1); _renorm(torch, W2)
    return W1.detach().numpy(), b.detach().numpy(), W2.detach().numpy()


def apply_nl(Y: np.ndarray, W1, b, W2, delta: float) -> np.ndarray:
    return (1 - delta / 2) * Y + (delta / 2) * np.tanh(Y @ W1.T + b) @ W2.T


def check_nl(Y: np.ndarray, W1, b, W2, delta: float, n: int = 500) -> dict:
    """Spectral norms and the largest ||Dm - I|| and ||Dm|| over development points."""
    k = Y.shape[1]
    worst_dev, worst_norm = 0.0, 0.0
    for y in Y[:n]:
        g = 1 - np.tanh(W1 @ y + b) ** 2
        J = (1 - delta / 2) * np.eye(k) + (delta / 2) * (W2 * g[None, :]) @ W1
        worst_dev = max(worst_dev, float(np.linalg.norm(J - np.eye(k), 2)))
        worst_norm = max(worst_norm, float(np.linalg.norm(J, 2)))
    return {"normW1": float(np.linalg.norm(W1, 2)), "normW2": float(np.linalg.norm(W2, 2)),
            "max_norm_Dm_minus_I": worst_dev, "max_norm_Dm": worst_norm, "delta": delta}


def decoder(Zd: np.ndarray, sd: np.ndarray, Bk: np.ndarray):
    """Ridge map R (k x d) predicting the speaker-mean of y = B_k^T z from the non-content part of z."""
    ids = np.unique(sd)
    P = Zd - (Zd @ Bk) @ Bk.T
    Xm = np.stack([P[sd == s].mean(0) for s in ids])
    Ym = np.stack([(Zd[sd == s] @ Bk).mean(0) for s in ids])
    mx, my = Xm.mean(0), Ym.mean(0)
    Xc, Yc = Xm - mx, Ym - my
    alpha = 0.1 * np.trace(Xc.T @ Xc) / Xc.shape[1]
    R = Yc.T @ Xc @ np.linalg.inv(Xc.T @ Xc + alpha * np.eye(Xc.shape[1]))
    return R, mx


def apply_decoder(Z: np.ndarray, Bk: np.ndarray, R: np.ndarray, mx: np.ndarray) -> np.ndarray:
    P = Z - (Z @ Bk) @ Bk.T
    return Z @ Bk - (P - mx) @ R.T


Q_SPK = 30


def decoder2(Zt: np.ndarray, st: np.ndarray, Bk: np.ndarray, q: int = Q_SPK):
    """C4b control O2: top-q speaker-LDA directions of the non-content part, fitted on many training speakers;
    ridge from their mean coordinates to the mean content coordinates."""
    ids = np.unique(st)
    P = Zt - (Zt @ Bk) @ Bk.T
    Pm = np.stack([P[st == s].mean(0) for s in ids])
    Pc = Pm - Pm.mean(0)
    w, V = np.linalg.eigh(Pc.T @ Pc / len(ids))
    Aq = V[:, np.argsort(w)[::-1][:q]]
    Sm = Pm @ Aq
    Ym = np.stack([(Zt[st == s] @ Bk).mean(0) for s in ids])
    sbar = Sm.mean(0)
    Sc, Yc = Sm - sbar, Ym - Ym.mean(0)
    alpha = 0.1 * np.trace(Sc.T @ Sc) / q
    R = Yc.T @ Sc @ np.linalg.inv(Sc.T @ Sc + alpha * np.eye(q))
    return Aq, R, sbar


def apply_decoder2(Z: np.ndarray, Bk: np.ndarray, Aq, R, sbar) -> np.ndarray:
    P = Z - (Z @ Bk) @ Bk.T
    return Z @ Bk - (P @ Aq - sbar) @ R.T


def attack(Yd, sd, Ye, se, tau2, npop, R_pop, rng, ns):
    Bm, Vw = A.manova(Yd, sd)
    T = A._inv_sqrt(A._shrunk(Vw) + tau2 * np.eye(Yd.shape[1]))
    return A.curves(Ye, se, T, math.sqrt(tau2), ns, npop, R_pop, rng)


def floor_transition(lam, n, npop, rng):
    V, _ = O.model_curve(lam, n, npop, rng)
    return A.transition(V, npop)


def run_dataset(name: str, root: Path, rng, out_checks: list, R_pop: int = A.R_POP, ks=KS, deltas=DELTAS,
                ns=A.NS, steps: int = STEPS, reps=A.REPS, log=print, train: dict | None = None) -> list[dict]:
    dev, ev = O._load(root / "features" / "dev.npz"), O._load(root / "features" / "eval.npz")
    sd, se = dev["speaker"], ev["speaker"]
    npop = [N for N in A.NPOP if N <= len(np.unique(se))]
    rows = []
    for rep in reps:
        g = A.geometry(dev, rep)
        Zd = (dev[f"{rep}_mean"] - g["mu"]) @ g["W"]
        Ze = (ev[f"{rep}_mean"] - g["mu"]) @ g["W"]
        for k in ks:
            Bk = g["B"][:, :k]
            Yd, Ye = Zd @ Bk, Ze @ Bk
            Bm, Vw = A.manova(Yd, sd)
            wbar = float(np.trace(Vw) / k)
            for cn in CS:
                tau2 = cn * wbar
                lam0 = A.spectrum(Bm, Vw, tau2)
                # control O (decoder), compared with the delta = 0 projection floor
                Rm, mx = decoder(Zd, sd, Bk)
                Od, Oe = apply_decoder(Zd, Bk, Rm, mx), apply_decoder(Ze, Bk, Rm, mx)
                cv = attack(Od, sd, Oe, se, tau2, npop, R_pop, rng, ns)
                Dm_norm = float(np.linalg.norm(np.hstack([np.eye(k), -Rm]), 2))
                for n in ns:
                    st, lnc = A.transition(cv[n], npop)
                    fst, fl = floor_transition(lam0, n, npop, rng)
                    rows.append({"dataset": name, "rep": rep, "mech": "O_decoder", "k": k, "c": cn, "delta": 0.0,
                                 "n": n, "status": st, "logNc": lnc, "floor_status": fst, "floor_logNc": fl,
                                 "margin": lnc - fl, "class": "out", "norm_Dm": Dm_norm})
                if train is not None:                       # C4b control O2
                    Zt = (train[f"{rep}_mean"] - g["mu"]) @ g["W"]
                    Aq, R2, sbar = decoder2(Zt, train["speaker"], Bk)
                    O2d, O2e = apply_decoder2(Zd, Bk, Aq, R2, sbar), apply_decoder2(Ze, Bk, Aq, R2, sbar)
                    cv = attack(O2d, sd, O2e, se, tau2, npop, R_pop, rng, ns)
                    n2 = float(np.linalg.norm(np.hstack([np.eye(k), -R2 @ Aq.T @ (np.eye(Bk.shape[0]) - Bk @ Bk.T)]), 2))
                    for n in ns:
                        st, lnc = A.transition(cv[n], npop)
                        fst, fl = floor_transition(lam0, n, npop, rng)
                        rows.append({"dataset": name, "rep": rep, "mech": "O2_decoder", "k": k, "c": cn,
                                     "delta": 0.0, "n": n, "status": st, "logNc": lnc, "floor_status": fst,
                                     "floor_logNc": fl, "margin": lnc - fl, "class": "out2", "norm_Dm": n2})
                for delta in deltas:
                    lam_f = A.spectrum(Bm, Vw, tau2 / (1 - delta) ** 2)
                    fl_n = {n: floor_transition(lam_f, n, npop, rng) for n in ns}
                    for mech, trained in (("NL_T", True), ("NL_R", False)):
                        seed = SEED + 1000 * k + int(100 * delta) + int(10 * cn) + (0 if trained else 7)
                        W1, b, W2 = make_phi(k, trained, Yd, sd, delta, tau2, seed, steps)
                        chk = check_nl(Yd, W1, b, W2, delta)
                        out_checks.append({"dataset": name, "rep": rep, "mech": mech, "k": k, "c": cn, **chk})
                        Md, Me = apply_nl(Yd, W1, b, W2, delta), apply_nl(Ye, W1, b, W2, delta)
                        cv = attack(Md, sd, Me, se, tau2, npop, R_pop, rng, ns)
                        for n in ns:
                            st, lnc = A.transition(cv[n], npop)
                            fst, fl = fl_n[n]
                            rows.append({"dataset": name, "rep": rep, "mech": mech, "k": k, "c": cn, "delta": delta,
                                         "n": n, "status": st, "logNc": lnc, "floor_status": fst, "floor_logNc": fl,
                                         "margin": lnc - fl, "class": "in", "norm_Dm": chk["max_norm_Dm"]})
                log(f"ct C4: {name} {rep} k={k} c={cn} done")
    return rows


def _valid(r):
    return r["status"] == "bracketed" and r["floor_status"] == "bracketed"


def decide(rows: list[dict], rep: str, ctrl: str = "out") -> dict:
    inc = [r for r in rows if r["rep"] == rep and r["class"] == "in" and _valid(r)]
    ctl = [r for r in rows if r["rep"] == rep and r["class"] == ctrl and _valid(r)]
    viol = [r for r in inc if r["margin"] < -TOL]
    cbelow = [r for r in ctl if r["margin"] < -TOL]
    p1n, p2n = len(inc), len(ctl)
    p1 = "PASS" if (p1n >= MIN_CELLS and len(viol) <= MAX_FRAC * p1n) else "FAIL"
    p2 = "PASS" if (p2n > 0 and len(cbelow) >= CONTROL_FRAC * p2n) else "FAIL"
    s2 = {}
    for mech in ("NL_T", "NL_R"):
        m = [r["margin"] for r in inc if r["mech"] == mech]
        s2[mech] = {"n": len(m), "mean_margin": float(np.mean(m)) if m else float("nan")}
    s3 = {}
    for d in DELTAS:
        m = [r["margin"] for r in inc if r["delta"] == d]
        s3[str(d)] = float(np.mean(m)) if m else float("nan")
    return {"P1_in_class_cells": p1n, "P1_violations": len(viol), "P1_violation_list": viol, "P1": p1,
            "P2_control_cells": p2n, "P2_below_floor": len(cbelow),
            "P2_mean_margin": float(np.mean([r["margin"] for r in ctl])) if ctl else float("nan"), "P2": p2,
            "verdict_P1": p1 if p2 == "PASS" else "UNINFORMATIVE", "S2_mean_margin_by_mech": s2,
            "S3_mean_margin_by_delta": s3}


def run(c1: Path, c2: Path, out: Path, R_pop: int = A.R_POP, ks=KS, deltas=DELTAS, ns=A.NS, steps: int = STEPS,
        log=print, train: dict | None = None) -> dict:
    out.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    checks: list = []
    rows = run_dataset("C1", c1, rng, checks, R_pop, ks, deltas, ns, steps, log=log, train=train) + \
        run_dataset("C2", c2, rng, checks, R_pop, ks, deltas, ns, steps, log=log, train=train)
    ctrl = "out2" if train is not None else "out"
    res = {"preregistration": "docs/PREREGISTRATION_C4B.md" if train is not None else "docs/PREREGISTRATION_C4.md",
           "control": "O2 (train-clean-100 decoder)" if train is not None else "O (dev decoder)",
           "primary_wavlm": decide(rows, "wavlm", ctrl), "S1_logmel": decide(rows, "logmel", ctrl),
           "S5_old_control_O_wavlm": {k: v for k, v in decide(rows, "wavlm", "out").items()
                                      if k.startswith("P2")} if train is not None else None,
           "S4_constraint_checks": {"max_norm_Dm": max(c["max_norm_Dm"] for c in checks),
                                    "max_norm_Dm_minus_I_over_delta": max(c["max_norm_Dm_minus_I"] / c["delta"] for c in checks),
                                    "max_normW": max(max(c["normW1"], c["normW2"]) for c in checks)}}
    p = res["primary_wavlm"]
    res["decision"] = {"C4_P1(wavlm)": p["verdict_P1"], "C4_P2_control(wavlm)": p["P2"],
                       "S1_P1(logmel)": res["S1_logmel"]["verdict_P1"]}
    with open(out / "c4_cells.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader(); w.writerows(rows)
    with open(out / "c4_checks.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(checks[0]), lineterminator="\n")
        w.writeheader(); w.writerows(checks)
    (out / "results.json").write_text(json.dumps(res, indent=2, default=float), encoding="utf-8")
    log(f"ct C4 decision: {res['decision']}")
    return res


def run_one(root: Path, name: str, out: Path, train: dict | None = None, R_pop: int = A.R_POP, ks=KS,
            deltas=DELTAS, ns=A.NS, steps: int = STEPS, log=print, prereg: str = "docs/PREREGISTRATION_VCTK.md") -> dict:
    """C4-style nonlinear mechanisms on one experiment folder; descriptive (no verdict) for corpus replications."""
    out.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(SEED)
    checks: list = []
    rows = run_dataset(name, root, rng, checks, R_pop, ks, deltas, ns, steps, log=log, train=train)
    res = {"preregistration": f"{prereg} (S4, descriptive only)",
           "wavlm_control_O": decide(rows, "wavlm", "out"),
           "wavlm_control_O2": decide(rows, "wavlm", "out2") if train is not None else None,
           "logmel_control_O": decide(rows, "logmel", "out"),
           "constraint_checks": {"max_norm_Dm": max(c["max_norm_Dm"] for c in checks),
                                 "max_norm_Dm_minus_I_over_delta": max(c["max_norm_Dm_minus_I"] / c["delta"] for c in checks)}}
    with open(out / "c4_cells.csv", "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    (out / "results.json").write_text(json.dumps(res, indent=2, default=float), encoding="utf-8")
    log(f"ct C4 descriptive ({name}) done")
    return res
