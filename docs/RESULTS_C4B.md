# C4b results: C4 with a stronger control (job 45611, n1, 2026-12-08)

Preregistration: `docs/PREREGISTRATION_C4B.md`, md5 `968c3df17bf4266c5b0f16e406f9bfc7`.
- Control O2: speaker-LDA decoder (q = 30) fitted on train-clean-100 (251 speakers, at most 15 utterances each).
- Everything else is identical to C4.

## Preregistered verdicts

| Test | C4 (control O) | C4b (control O2) |
|---|---|---|
| P1: in-class cells below floor − 0.30 | 0 of 214 | **0 of 214** (raw PASS) |
| P2: control cells below floor − 0.30 (need ≥ 50 %) | 0 of 37, mean margin +0.20 | **6 of 38 (16 %)**, mean margin **+0.04** |
| P1 as decided | UNINFORMATIVE | **UNINFORMATIVE** |
| log-mel (S1) | UNINFORMATIVE (0 usable cells) | UNINFORMATIVE |

**Secondary analyses (C4b):**

| Group | Mean margin |
|---|---|
| NL-T (trained) | +0.336 |
| NL-R (random) | +0.327 |
| δ = 0.1 | +0.270 |
| δ = 0.2 | +0.311 |
| δ = 0.4 | +0.407 |

S5, old control O: 0 of 37 cells below the floor, mean margin +0.198.

## Reading (post hoc, labelled)

- **In-class mechanisms stayed above the floor in both runs**: 428 cell-tests, no violation. Adversarial training
  gave no gain.
- **The stronger control moved much closer to the floor** (+0.04 vs +0.20) but broke it in only 16 % of cells.
  - On real WavLM features, the non-content directions carry little information that predicts a new speaker's
    content-subspace identity. Even out-of-class decoders can barely reach the floor.
  - Sensitivity of the floor to out-of-class mechanisms was shown in controlled geometry instead: in Exp 1 and Exp 2
    the decoder leaks ≈ 0.
- **The C4 line is closed** after C4b (no further control variants), to avoid searching for a passing control. It is
  reported as UNINFORMATIVE ×2, with the in-class result as descriptive support.
