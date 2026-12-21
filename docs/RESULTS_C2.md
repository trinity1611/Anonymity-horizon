# C2 results (cluster job 45503, n1 CPU, 8 cores, 2026-12-08)

**Preregistration.** `docs/PREREGISTRATION_C2.md`, with Amendment 1 (data source changed before any data was
touched: VCTK is not on the cluster). md5 with the amendment: `4f61882a000f87c46d5ed2dc52b86bba`.

**Runs.** Job 45500 was cancelled while still queued (never started) and resubmitted with 8 cores as 45503.

**Data.**
- Development: dev-other, 32 speakers, 1,832 utterances.
- Evaluation: test-other, 32 speakers, 1,856 utterances.
- One speaker per set was dropped by the preregistered rule; test-other dropped 6938 (27 utterances).
- No speaker overlaps with C1.

## Primary verdict: PASS (WavLM, c fixed at 0.8206 from C1)

| Rule | Required | Result |
|---|---|---|
| Bracketed evaluation cells | ≥ 6 | 51 (13 right-censored; side-correct 7/13) |
| MAE(I + c) | ≤ 0.30 | **0.242** |
| vs B0 constant (fitted on dev-other) | lower; CI excludes 0 | 0.558; CI of the gap [0.224, 0.411] |
| vs B1 rank law (fitted on dev-other) | lower; CI excludes 0 | 2.971; CI of the gap [1.973, 3.676] |

## Secondary analyses

| | WavLM | log-mel |
|---|---|---|
| S1 verdict (fixed c = 1.1175) | — | **FAIL** (6 bracketed cells; MAE 0.289; vs B0 0.405, CI of the gap [−0.18, 0.48] includes 0) |
| S2: c refitted on dev-other | **0.801** (fixed: 0.821) | **1.137** (fixed: 1.118) |
| S3: correlation of I with observed log N_c | 0.952 | 0.993 |
| S3: censored side-correct | 7/13 | 53/58 |
| S4: zero-constant rule (the failed C1 primary) | MAE 1.031 | MAE 1.406 |
| Mean error (observed − predicted) | +0.21 | +0.29 |

## Reading (post hoc, labelled)

- **The calibrated transition rule log N_c = I + c is confirmed.** With c fixed in advance, it holds on new speakers
  in harder recording conditions. Both preregistered baselines are beaten with intervals clear of zero.
- **The offset is stable.** Refitted on the new development speakers, c moves by only 0.02 (WavLM) and 0.02
  (log-mel). It behaves like a constant of the threshold convention, not a per-dataset fit.
- **The log-mel FAIL is a power problem.** Its information values are mostly larger than log 32, so 58 of 64 cells
  are censored. The 6 bracketed cells are too few to separate it from the constant baseline. It is reported as
  FAIL.
- **Limits:**
  - feature-level mechanisms, not audio;
  - LibriSpeech only (not cross-corpus);
  - populations up to 32–39;
  - the offset is empirical, not derived.
