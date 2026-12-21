# VCTK results: second-corpus replication (job 45624, n1, 61 min, 2026-12-08)

Preregistration: `docs/PREREGISTRATION_VCTK.md`, md5 `e48f941f6bf90e9a9932e91ab652c462`.

**Data.**
- VCTK 0.92, mic1, from Hugging Face's official Parquet conversion, converted to 16 kHz.
- Development: 54 speakers, 3,226 utterances. Evaluation: 55 speakers, 3,300 utterances.

## V-P1: calibrated rule log N_c = I + c, c fixed from LibriSpeech C1: PASS

| | WavLM (primary) | log-mel (S1) |
|---|---|---|
| Bracketed eval cells | 62 (censored: 1 left, 1 right) | 21 (43 right) |
| MAE(I + fixed c) | **0.089** | 0.211 |
| MAE B0 | 0.482 (CI of gap [0.276, 0.531]) | 0.671 (CI [0.274, 0.660]) |
| MAE B1 | 4.101 (CI of gap [3.120, 4.975]) | 1.172 (CI [0.571, 1.397]) |
| Zero-constant rule (S4) | 0.795 | 0.906 |
| c refitted on VCTK dev (S2) | 0.715 (fixed: 0.821) | 0.993 (fixed: 1.118) |
| Correlation of I with observed (S3) | 0.985 | 0.994 |
| Verdict | **PASS** | **PASS** |

## V-P2: derived rule (C3 equation, zero constants)

| Condition | WavLM | log-mel |
|---|---|---|
| Cells | 62 | 20 |
| MAE(M) ≤ 0.30 | 0.162 ✓ | 0.076 ✓ |
| MAE(M) ≤ MAE(K) + 0.05 | 0.162 > 0.089 + 0.05 = 0.139 **✗** | 0.076 ≤ 0.099 + 0.05 ✓ |
| MAE(M) < B0, CI excludes 0 | 0.482, CI [0.230, 0.421] ✓ | 0.635, CI [0.388, 0.733] ✓ |
| Mean c model / observed | 0.644 / 0.795 | 0.958 / 0.908 |
| Correlation | 0.995 | 0.995 |
| Verdict | **FAIL** (by 0.023 nats on condition 3) | **PASS** |

**S4 decomposition (WavLM):** log ln 2 = −0.367; (−log p̃ − I) = +0.806; remainder = +0.204.

## S4: nonlinear mechanisms (descriptive, no verdict)

- Constraint checks: ‖Dm‖ ≤ 0.978; ‖Dm − I‖/δ ≤ 0.99999.

| Representation, control | In-class cells below floor − 0.30 | Control cells below floor − 0.30 | Control mean margin |
|---|---|---|---|
| WavLM, O | 0 / 138 | 0 / 23 | −0.088 |
| WavLM, O2 | 0 / 138 | 0 / 23 | +0.034 |
| log-mel, O | 0 / 10 | 0 / 1 | +0.033 |

## Reading (post hoc, labelled)

- **The calibrated rule transfers across corpora.** c fixed on LibriSpeech predicts VCTK transitions with MAE
  0.089 nats (r = 0.985), better than on LibriSpeech itself.
- **The derived equation captures the pattern almost perfectly (r = 0.995) but under-predicts by a fixed amount.**
  The gap is 0.15 nats on VCTK WavLM, against 0.07 on test-clean (C1) and 0.31 on test-other (C2).
  - The under-prediction is systematic and depends on the corpus. The Gaussian identification model misses part of
    what real attackers exploit, likely non-Gaussian speaker distributions.
  - It failed the preregistered "within 0.05 of the calibrated rule" condition by 0.023 nats. On log-mel it passed,
    and beat the calibrated rule.
- **No in-class nonlinear mechanism went below the floor** (0 / 138).
