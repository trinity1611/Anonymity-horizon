# VoxPopuli results: third-corpus replication (job 47792, n1, 60 min, 2026-12-13)

Preregistration: `docs/PREREGISTRATION_VOX.md`, md5 `1c4eaab51e3a3a1bbdc5f106da2068e5` (printed in the job log).

**Runs.**
- Job 47792 ran the whole preregistered pipeline (19:26 to 20:26) and ended with `done`.
- Job 52432 (2026-12-21) was a duplicate submission. It stopped after 50 s, because the analysis refuses to
  overwrite an existing `results.json`. It changed nothing.

**Data.** VoxPopuli English (European Parliament speech), 124 eligible speakers, split by the preregistered seed into
development and evaluation halves. No VoxPopuli speaker had been used before.

## X-P1: calibrated rule log N_c = I + c, c fixed from LibriSpeech C1: PASS

| | WavLM (primary) | log-mel (S1) |
|---|---|---|
| Bracketed eval cells | 56 (8 right-censored; side-correct 7/8) | 25 (39 right-censored; side-correct 34/39) |
| MAE(I + fixed c) | **0.147** | 0.228 |
| MAE B0 | 0.555 (CI of the gap [0.294, 0.527]) | 0.650 (CI [0.275, 0.569]) |
| MAE B1 | 3.235 (CI of the gap [2.336, 3.947]) | 1.563 (CI [0.933, 1.752]) |
| Zero-constant rule (S4) | 0.842 | 1.288 |
| c refitted on VoxPopuli dev (S2) | 0.784 (fixed: 0.821) | 0.952 (fixed: 1.118) |
| Correlation of I with observed (S3) | 0.961 | 0.954 |
| Mean error, observed − predicted | +0.021 | +0.171 |
| Verdict | **PASS** | **PASS** |

## X-P2: derived rule (C3 equation, zero constants): PASS

| Condition | WavLM | log-mel (S1) |
|---|---|---|
| Cells (≥ 20) | 56 ✓ | 25 ✓ |
| MAE(M) ≤ 0.30 | 0.139 ✓ | 0.404 ✗ |
| MAE(M) ≤ MAE(K) + 0.05 | 0.139 ≤ 0.147 + 0.05 ✓ | 0.404 ≤ 0.468 + 0.05 ✓ |
| MAE(M) < B0, CI excludes 0 | 0.555, CI [0.321, 0.521] ✓ | 0.650, CI [0.101, 0.405] ✓ |
| Mean c model / observed | 0.706 / 0.842 | 0.885 / 1.288 |
| Correlation | 0.993 | 0.981 |
| Verdict | **PASS** | **FAIL** (MAE above 0.30) |

**S4 decomposition (WavLM):** log ln 2 = −0.367; (−log p̃ − I) = +0.913; remainder = +0.160.

## S4: nonlinear mechanisms (descriptive, no verdict)

| WavLM, control | In-class cells below floor − 0.30 | Control cells below floor − 0.30 | Control mean margin |
|---|---|---|---|
| O | 0 / 114 | 5 / 20 | −0.180 |
| O2 | 0 / 114 | 0 / 20 | +0.019 |

In-class mean margins: NL-T +0.249, NL-R +0.262; by δ: 0.1 → +0.193, 0.2 → +0.230, 0.4 → +0.341.

## Reading (post hoc, labelled)

- **Both rules transfer to a third corpus.** The calibrated rule (c fixed on LibriSpeech) predicts VoxPopuli
  horizons with MAE 0.147 nats and almost no bias (+0.02).
- **The zero-constant derived rule passes, and beats the calibrated one** (0.139 vs 0.147, r = 0.993). Its record
  is now: C3 PASS, VCTK FAIL by 0.023, VoxPopuli PASS.
- **The derived rule still under-predicts**, by 0.14 nats on average (c 0.71 derived vs 0.84 observed), as on every
  corpus so far (C1 0.07, VCTK 0.15, C2 0.31).
- **The offset decomposition is stable across corpora**: the main term is +0.91 here, +0.90 on LibriSpeech and
  +0.81 on VCTK.
- **No in-class nonlinear mechanism went below the floor** (0 / 114). Here the old control O did break the floor
  in 5 of 20 cells: the first sign, in real features, that the test can detect an out-of-class violation. Still
  descriptive, since the C4 line is closed.
