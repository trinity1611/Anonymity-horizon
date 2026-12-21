# Preregistration C2: confirmatory test of the calibrated transition rule on a new corpus (2026-12-08)

Written **before** any VCTK feature, curve or transition was computed. Frozen once uploaded; later changes are dated
amendments at the bottom.

## Why

In C1 (`docs/RESULTS_C1.md`) the preregistered zero-constant rule log N_c = I failed. The preregistered secondary
rule log N_c = I + c, with c calibrated on development speakers, predicted held-out transitions with MAE 0.13 nats
(WavLM) and 0.11 (log-mel).

That rule was found in a secondary analysis. C2 turns it into a **primary, confirmatory** test:
- c is **fixed** at the C1 values;
- the test uses **new speakers from a different corpus**.

## Fixed constants (from C1 development speakers, not refitted)

- WavLM: **c = 0.8206441390031702**
- log-mel: **c = 1.1175023961572133**

## Data (fixed)

- **VCTK 0.92, mic1**, as prepared for the Law project (`/data/mh/voice-anon/vctk-16k.tar`, LibriSpeech-style
  folders, 16 kHz). Read only; nothing in the Law project is changed.
- **Utterances:** the same rule as C1. Durations 3–20 s, at most 60 per speaker (seeded draw), and speakers with
  fewer than 28 eligible utterances excluded (reported).
- **Speaker split:**
  1. Sort the eligible speakers by ID.
  2. Permute them with seed 20261208.
  3. The first half (rounded down) is **development**; the rest is **evaluation**.
- No VCTK speaker was used in C1.

## Method (identical to C1 unless stated)

- **Representations:** WavLM Base+ layer 6 (primary) and 80-band log-mel (secondary). CTC labels from
  wav2vec2-base-960h.
- **Development half only:** frame whitening (shrinkage 0.1), content subspaces B_k (k ∈ {4, 8, 16, 24}), the
  MANOVA spectrum, and the attacker's metric.
- **Mechanisms:** M_{k,c'} = projection onto B_k plus fresh release noise τ² = c'·w̄_k, with c' ∈ {0, 0.25, 1, 4}.
  That gives 16 mechanisms per representation.
- **Prediction:** I = ½ Σ log(1 + n_eff λ_j), with n_eff = 20n/(n + 20).
  - **Predicted log N_c = I + c** (fixed c above).
- **Attack:** Mahalanobis nearest centroid, enrolment from 20 releases, test from n releases, 200 random populations
  per (N, n).
  - n ∈ {1, 2, 4, 8}.
  - N ∈ {2, 3, 4, 6, 8, 12, 16, 24, 32, 40, 48}, capped at the evaluation half's size.
- **Transition:** first crossing of V(N) below 0.5, linear in log N. Cells outside the grid are censored.

## Baselines (fitted on VCTK development cells only)

- **B0:** constant (the mean development log N_c).
- **B1:** rank law (k/2) log n_eff + c₁, with c₁ fitted on development cells (median residual).

## Primary test and decision rule (fixed)

- **Metric:** MAE of predicted log N_c over **bracketed evaluation cells**, WavLM.
- **PASS** requires all of:
  1. at least 6 bracketed evaluation cells;
  2. MAE(I + c) ≤ 0.30 nats;
  3. MAE(I + c) < MAE(B0) and MAE(I + c) < MAE(B1);
  4. both differences have 95 % bootstrap intervals that exclude 0 (2,000 resamples of cells).
- **UNINFORMATIVE** if fewer than 6 bracketed cells.
- **FAIL** otherwise.

## Secondary (reported, never change the primary verdict)

- **S1:** the same rule on log-mel, with its fixed c = 1.1175.
- **S2:** c refitted on VCTK development cells (descriptive: how far c moves across corpora).
- **S3:** the correlation of I with observed log N_c, and side-correctness of censored cells.
- **S4:** the zero-constant rule log N_c = I (the failed C1 primary), reported again for comparison.

## Honest limits stated in advance

- VCTK has about 109 speakers, so each half has about 54 and log N ≤ about 3.9.
- Mechanisms act on utterance-level features, not on audio.
- The constants were calibrated on LibriSpeech. A failure could reflect a corpus shift in the offset rather than in
  the information quantity. S2 reports how far c moves.

## Amendments

### Amendment 1 (2026-12-08): data source changed before any data was touched

- **Why:** VCTK is not on the cluster in any form. `/data/mh/voice-anon/vctk-16k.tar` was never built, and no VCTK
  zip exists. No VCTK feature, curve or result was ever computed.
- **New data:**
  - **Development speakers:** LibriSpeech **dev-other** (`/data/mh/voice-anon/dev-other.tar.gz`).
  - **Evaluation speakers:** LibriSpeech **test-other** (`/data/mh/voice-anon/test-other.tar.gz`).
  - Both are already on the cluster (no download) and read only. Their speakers are disjoint from dev-clean and
    test-clean (C1) and from each other.
  - This mirrors C1's dev/eval structure, so the seeded half split above is not used.
- **Unchanged:** the fixed constants, the utterance rules, the mechanisms, the attack, the transition definition,
  the baselines, the primary metric and the PASS/FAIL/UNINFORMATIVE rule. The N grid is capped by the size of each
  set, as before.
- **Limit added:** this is new speakers and harder recording conditions within LibriSpeech, **not** a different
  corpus. It therefore confirms transfer to new speakers and conditions, but not across corpora (H6).
