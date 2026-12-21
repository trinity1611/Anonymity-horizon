# The Anonymity Horizon

**Predicting how many speakers it takes to hide a voice.**

A voice anonymiser must hide *who* is speaking while keeping *what* is said. This project shows that the angle
between the speaker direction and the content direction of a speech representation fixes:

1. **a privacy floor**: no smooth, non-amplifying, content-preserving anonymiser can leak less than
   I* = ½ log(1 + σ²ℓ²/τ²) nats, with ℓ = cos(θ + φ) and cos φ = 1 − δ;
2. **its growth with releases**: after n releases the floor is the spectral information I_n = ½ Σ_j log(1 + n λ_j),
   with λ_j = σ² cos²θ_j / τ²;
3. **the anonymity horizon**: the crowd size N_c beyond which an attacker can no longer pick the speaker out,
   log N_c = I + c, with c derived from a Gaussian identification model.

Results 1 and 2 and the algebra of 3 are machine-checked in Lean 4 (54 theorems, no `sorry`, standard axioms only).
Every empirical claim was tested under a preregistration frozen before the data were touched.

**Start here:** [`report/main.pdf`](report/main.pdf), the full write-up (problem, definitions, theorems, hypotheses,
experiments, results, verdicts).

## Contents

| Path | What |
|---|---|
| `report/` | The write-up: `main.tex`, `main.pdf`, `figures/`, and `make_figures.py`, which draws the figures from `results/` |
| `Lean Proofs/` | The Lean 4 project. `CTProofs/` holds the horizon theorems; `GCProofs/` the floor theorems they build on |
| `Lean Proofs/dependencies.txt` | All 54 theorems used to prove the stated results, computed by `Dependencies.lean` (`Uses.lean`: which result uses which lemma) |
| `docs/PREREGISTRATION_*.md` | The preregistrations, exactly as frozen (their MD5 checksums are printed in the cluster job logs) |
| `docs/RESULTS_*.md` | The results of each experiment, with the preregistered verdicts |
| `docs/COMBINED_THEORY.md` | The theory note written before the experiments |
| `experiments/` | Code: `run.py` (command line) and `ct/` (features, analysis, derived horizon, nonlinear mechanisms, audio experiment, corpus converters) |
| `cluster/` | The Slurm jobs that ran each experiment |
| `results/` | Per-cell results of C1, C2 and C3 |

## Experiments and verdicts

| Experiment | Hypothesis | Verdict |
|---|---|---|
| C1, LibriSpeech clean | horizon at log N_c = I (zero constant) | FAIL (shape right, r = 0.96; offset ≈ 0.8) |
| C2, LibriSpeech other | log N_c = I + c, c fixed in advance | PASS (MAE 0.242) |
| C3, C1 + C2 | c derived, zero fitted constants | PASS (MAE 0.196) |
| C4, C4b | nonlinear in-class anonymisers stay above the floor | UNINFORMATIVE ×2 (0 / 428 violations; control too weak) |
| VCTK V-P1 | calibrated horizon on a new corpus | PASS (MAE 0.089) |
| VCTK V-P2 | derived horizon on a new corpus | FAIL by 0.023 nats (MAE 0.162, r = 0.995) |
| VoxPopuli X-P1 | calibrated horizon on a third corpus | PASS (MAE 0.147) |
| VoxPopuli X-P2 | derived horizon on a third corpus | PASS (MAE 0.139, r = 0.993) |
| A1 | the horizon on real anonymised audio (kNN-VC vocoder, ECAPA attacker) | running |

## Rebuilding

**Lean proofs.** Needs elan. In `Lean Proofs/`: `lake exe cache get` (downloads the prebuilt Mathlib), then
`lake build GCProofs CTProofs`, then `lake env lean CTProofs/Audit.lean` to print each theorem's axioms.
`build.ps1` is the Windows script used here; it copies the sources into a Lean project outside OneDrive.

**Experiments.** `python experiments/run.py <command>`, see `cluster/*.sbatch` for the exact invocations. Models
and corpora are not included; they are read from local folders:

| Asset | Source |
|---|---|
| LibriSpeech dev-clean, test-clean, dev-other, test-other, train-clean-100 | openslr.org/12 |
| VCTK 0.92 | the official Hugging Face Parquet conversion; `experiments/ct/vctk_convert.py` |
| VoxPopuli English | `facebook/voxpopuli` on Hugging Face; `experiments/ct/vox_convert.py` |
| WavLM Base+ (`wavlm-base-plus-sv`), wav2vec2-base-960h, SpeechBrain `spkrec-ecapa-voxceleb` | Hugging Face |
| kNN-VC v0.1 (`WavLM-Large.pt`, `prematch_g_02500000.pt`) | github.com/bshall/knn-vc releases |

**Report.** `python report/make_figures.py`, then `tectonic report/main.tex`.
