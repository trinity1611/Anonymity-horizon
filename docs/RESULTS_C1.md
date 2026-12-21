# C1 results (cluster job 44894, n1 CPU, 52 min, 2026-12-05)

Preregistration: `docs/PREREGISTRATION_C1.md`, md5 `80bb0df45e9ce8a9ff7d668446417506` (verified in the job log).

**Runs.**
- The first submission (44886, GPU on n2) stalled with no CPU use for 30 minutes and was cancelled. It was rerun
  unchanged on n1 CPU as 44894.
- The only edit was unbuffered output (`python -u`), so that the log shows progress.

**Data.**
- dev-clean: 39 speakers, 2,093 utterances.
- test-clean: 39 speakers, 1,995 utterances.
- One speaker per set was dropped by the preregistered rule (fewer than 28 eligible utterances). test-clean
  dropped 8224 (22 utterances).

## Preregistered verdicts

| Test | Bracketed eval cells | MAE raw I | MAE B0 (constant) | MAE B1 (rank law) | 95 % CI, B0 − I | Verdict |
|---|---|---|---|---|---|---|
| **C1 primary (WavLM)** | 56 / 64 (8 right-censored) | 0.766 | 0.504 | 3.267 | [−0.36, −0.15] | **FAIL** |
| S1 (log-mel) | 8 / 64 (56 right-censored) | 1.065 | 0.479 | 0.988 | [−0.80, −0.37] | **FAIL** |

The primary test fails because the zero-constant prediction log N_c = I is beaten by the constant baseline.

## Preregistered secondary analyses

| | WavLM | log-mel |
|---|---|---|
| S3: I + c, with c fitted on development cells | **MAE 0.134** (c = +0.82) | **MAE 0.113** (c = +1.12) |
| S2: side-correctness of censored cells | 5 / 8 | 49 / 56 |
| Correlation of I with observed log N_c (descriptive) | 0.963 | 0.979 |
| Fitted on dev: B0 constant, B1 rank-law c | 1.548, −1.580 | 2.624, 2.146 |

## Reading (post hoc, labelled)

- **The shape is predicted almost exactly.** Development-speaker geometry, with no attack outcome, predicts where
  identification collapses for held-out speakers with r = 0.96. Identification collapses at log N_c ≈ I + 0.8
  rather than at I.
- **Calibration carries over.** One offset calibrated on development speakers gives a held-out error of 0.13 nats.
  That is 4× better than the constant baseline and 25× better than the rank law.
- **The offset is consistent with the proved bound.** Fano's inequality (the proved, one-sided part) bounds
  log N_c ≤ 2(I + log 2), and the observed I + 0.8 lies inside that bound.
- **The offset reflects the threshold convention.** The τ = 0.5 threshold is a convention (the Law's
  preregistration says the same). A positive offset is expected from it; it does not contradict the information
  quantity.
- **Next:** a confirmatory C2 that fixes c in advance and tests it on new speakers or mechanisms.
