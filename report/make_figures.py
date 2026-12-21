"""Figures for the Anonymity Horizon report (report/main.tex).

Reads only result files already in Combined-theory/results (C1, C2, C3) and numbers recorded in docs/RESULTS_*.md.
    python -I make_figures.py            (run from this folder; writes figures/*.pdf)
"""
import csv
import math
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

HERE = Path(__file__).resolve().parent
RES = HERE.parent / "results"
OUT = HERE / "figures"
OUT.mkdir(exist_ok=True)
C_FIXED = 0.8206441390031702
NAVY, ORANGE, GREY, GREEN, RED = "#14213D", "#C46A1B", "#8A8F98", "#2E7D32", "#B23A3A"
plt.rcParams.update({"font.size": 10, "axes.spines.top": False, "axes.spines.right": False,
                     "savefig.bbox": "tight", "figure.dpi": 150})


def rows(p):
    with open(p, newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def floor_plot():
    """The privacy floor I* as a function of the angle, for several distortion budgets."""
    sigma, tau = 1.0, 0.5
    th = np.linspace(0, 90, 400)
    fig, ax = plt.subplots(1, 2, figsize=(9.5, 3.4))
    for d, col in [(0.0, NAVY), (0.01, ORANGE), (0.05, GREY)]:
        phi = math.acos(1 - d)
        ell = np.clip(np.cos(np.radians(th) + phi), 0, None)
        ax[0].plot(th, 0.5 * np.log(1 + sigma**2 * ell**2 / tau**2), color=col, lw=2, label=f"δ = {d:g}")
    ax[0].set_xlabel("angle θ between speaker and content direction (degrees)")
    ax[0].set_ylabel("floor I* (nats)")
    ax[0].set_title("One release: the floor shrinks as θ grows", fontsize=10)
    ax[0].legend(frameon=False)
    n = np.arange(1, 65)
    for t_deg, col in [(30, NAVY), (45, ORANGE), (60, GREY)]:
        k = math.cos(math.radians(t_deg))
        ax[1].plot(n, 0.5 * np.log(1 + n * sigma**2 * k**2 / tau**2), color=col, lw=2, label=f"θ = {t_deg}°")
    ax[1].set_xscale("log", base=2)
    ax[1].set_xlabel("number of releases n (log scale)")
    ax[1].set_ylabel("floor Iₙ* (nats)")
    ax[1].set_title("n releases: the floor grows like ½ log n", fontsize=10)
    ax[1].legend(frameon=False)
    fig.savefig(OUT / "floor.pdf")
    plt.close(fig)


def horizon_plot():
    """Success curves V(N) for one mechanism and the horizon where they cross 1/2 (C1, WavLM, evaluation)."""
    R = [r for r in rows(RES / "c1" / "curves.csv")
         if r["rep"] == "wavlm" and r["split"] == "eval" and r["k"] == "16" and float(r["c"]) == 1.0]
    fig, ax = plt.subplots(figsize=(6, 3.6))
    for n, col in zip(["1", "2", "4", "8"], [NAVY, ORANGE, GREEN, GREY]):
        pts = sorted((int(r["N"]), float(r["V"])) for r in R if r["n"] == n)
        ax.plot([math.log(p[0]) for p in pts], [p[1] for p in pts], "o-", color=col, ms=3.5, lw=1.6, label=f"n = {n}")
    ax.axhline(0.5, color=RED, ls="--", lw=1)
    ax.text(2.6, 0.55, "success = ½", color=RED, fontsize=9)
    ax.set_xlabel("log N   (N = number of candidate speakers)")
    ax.set_ylabel("top-1 identification success V(N)")
    ax.set_title("Content projection k = 16, noise c′ = 1 (LibriSpeech test-clean)", fontsize=10)
    ax.legend(frameon=False, title="releases")
    ax.set_ylim(0, 1.02)
    fig.savefig(OUT / "horizon_curves.pdf")
    plt.close(fig)


def scatter(path, title, fname, lines):
    R = [r for r in rows(path) if r["rep"] == "wavlm" and r["split"] == "eval" and r["status"] == "bracketed"]
    x = np.array([float(r["I_pred"]) for r in R]); y = np.array([float(r["logNc"]) for r in R])
    fig, ax = plt.subplots(figsize=(4.6, 4.2))
    ax.scatter(x, y, s=16, color=NAVY, alpha=0.8, label="evaluation cells")
    g = np.linspace(0, max(x.max(), y.max()) + 0.2, 10)
    for off, col, lab in lines:
        ax.plot(g, g + off, color=col, lw=1.6, ls="--" if off == 0 else "-", label=lab)
    ax.set_xlabel("information I from development speakers (nats)")
    ax.set_ylabel("observed log N_c (held-out speakers)")
    ax.set_title(title, fontsize=10)
    ax.legend(frameon=False, fontsize=8, loc="upper left")
    fig.savefig(OUT / fname)
    plt.close(fig)


def derived_plot():
    R = [r for r in rows(RES / "c3" / "offset_cells.csv")
         if r["rep"] == "wavlm" and r["model_status"] == "bracketed" and r["obs_status"] == "bracketed"]
    fig, ax = plt.subplots(figsize=(4.6, 4.2))
    for e, col, lab in [("C1", NAVY, "C1: test-clean"), ("C2", ORANGE, "C2: test-other")]:
        S = [r for r in R if r["experiment"] == e]
        ax.scatter([float(r["logNc_model"]) for r in S], [float(r["logNc_obs"]) for r in S], s=16, color=col,
                   alpha=0.8, label=f"{lab} ({len(S)} cells)")
    g = np.linspace(0, 4, 10)
    ax.plot(g, g, color=GREY, ls="--", lw=1.4, label="perfect prediction")
    ax.set_xlabel("derived horizon log N_c (zero fitted constants)")
    ax.set_ylabel("observed log N_c")
    ax.set_title("C3: derived horizon vs observation", fontsize=10)
    ax.legend(frameon=False, fontsize=8, loc="upper left")
    fig.savefig(OUT / "c3_derived.pdf")
    plt.close(fig)


def summary_plot():
    """Mean absolute error of every primary rule against its constant baseline (numbers from docs/RESULTS_*.md)."""
    T = [("C1 primary\nlog N_c = I", 0.766, 0.504, 0.50, False),
         ("C2 primary\nI + c, c fixed", 0.242, 0.558, 0.30, True),
         ("C3 primary\nderived", 0.196, 0.530, 0.30, True),
         ("VCTK V-P1\nI + c, c fixed", 0.089, 0.482, 0.30, True),
         ("VCTK V-P2\nderived", 0.162, 0.482, 0.30, False),
         ("VoxPopuli X-P1\nI + c, c fixed", 0.147, 0.555, 0.30, True),
         ("VoxPopuli X-P2\nderived", 0.139, 0.555, 0.30, True)]
    fig, ax = plt.subplots(figsize=(9.6, 3.6))
    xs = np.arange(len(T))
    ax.bar(xs - 0.18, [t[1] for t in T], 0.36, color=[GREEN if t[4] else RED for t in T], label="the theory's rule")
    ax.bar(xs + 0.18, [t[2] for t in T], 0.36, color=GREY, label="constant baseline B0")
    for i, t in enumerate(T):
        ax.plot([i - 0.38, i + 0.02], [t[3], t[3]], color="black", lw=1.2)
        ax.text(i - 0.18, t[1] + 0.02, ("PASS" if t[4] else "FAIL"), ha="center", fontsize=8,
                color=GREEN if t[4] else RED, weight="bold")
    ax.plot([], [], color="black", lw=1.2, label="preregistered MAE limit")
    ax.set_xticks(xs); ax.set_xticklabels([t[0] for t in T], fontsize=8)
    ax.set_ylabel("mean absolute error (nats)")
    ax.legend(frameon=False, fontsize=8, loc="upper right")
    ax.set_title("Preregistered primary tests: error of the theory's rule vs the constant baseline (WavLM)", fontsize=10)
    fig.savefig(OUT / "summary_mae.pdf")
    plt.close(fig)


def nonlinear_plot():
    """Mean margin (observed - floor) of in-class and control mechanisms (numbers from RESULTS_C4, C4B, VCTK)."""
    L = [("NL-T\n(C4)", 0.312, NAVY), ("NL-R\n(C4)", 0.328, NAVY), ("NL-T\n(C4b)", 0.336, NAVY),
         ("NL-R\n(C4b)", 0.327, NAVY), ("control O\n(C4)", 0.18, ORANGE), ("control O2\n(C4b)", 0.04, ORANGE),
         ("control O\n(VCTK)", -0.088, ORANGE), ("control O2\n(VCTK)", 0.034, ORANGE)]
    fig, ax = plt.subplots(figsize=(8.6, 3.3))
    xs = np.arange(len(L))
    ax.bar(xs, [l[1] for l in L], 0.6, color=[l[2] for l in L])
    ax.axhline(0, color="black", lw=1)
    ax.axhline(-0.30, color=RED, ls="--", lw=1)
    ax.text(len(L) - 0.5, -0.27, "violation line: floor − 0.30", color=RED, fontsize=8, ha="right")
    ax.set_xticks(xs); ax.set_xticklabels([l[0] for l in L], fontsize=8)
    ax.set_ylabel("mean margin: observed − floor (nats)")
    ax.set_ylim(-0.4, 0.45)
    ax.set_title("Nonlinear in-class mechanisms (navy) never went below the floor; controls (orange) barely reached it",
                 fontsize=10)
    fig.savefig(OUT / "nonlinear_margins.pdf")
    plt.close(fig)


if __name__ == "__main__":
    floor_plot()
    horizon_plot()
    scatter(RES / "c1" / "cells.csv", "C1: LibriSpeech test-clean", "c1_scatter.pdf",
            [(0.0, RED, "preregistered rule log N_c = I (FAIL)"), (C_FIXED, GREEN, "I + 0.82 (secondary)")])
    scatter(RES / "c2" / "cells.csv", "C2: LibriSpeech test-other", "c2_scatter.pdf",
            [(0.0, RED, "zero-constant rule log N_c = I"), (C_FIXED, GREEN, "I + 0.82, fixed in advance (PASS)")])
    derived_plot()
    summary_plot()
    nonlinear_plot()
    print("figures:", sorted(p.name for p in OUT.glob("*.pdf")))
