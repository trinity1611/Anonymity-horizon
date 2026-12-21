# Preregistration V: the combined-theory predictions on a second corpus, VCTK (2026-12-08)

Written **before** any VCTK feature, curve or transition was computed. It is the first of the corpus replications
(LibriSpeech done; VCTK here; Common Voice to follow under its own preregistration).

## Data (fixed)

- **VCTK 0.92, microphone mic1:** Hugging Face's official Parquet conversion of `VCTK-Corpus-0.92.zip`
  (CSTR-Edinburgh/vctk, refs/convert/parquet; 27 files, sizes verified).
- **Conversion:** 48 → 16 kHz with `scipy.signal.resample_poly(x, 1, 3)` into a LibriSpeech-style layout
  (`ct/vctk_convert.py`).
- **On the cluster:** `/data/mh/voice-anon/vctk16k-ct.tar`, md5 `bae47bb6cc8cd15bcef2309e809f8061`, 44,283 clips,
  109 speakers.
- **Utterances:** as in C1. Durations 3–20 s, at most 60 per speaker (seeded draw, seed 20261205), and speakers with
  fewer than 28 eligible utterances excluded (all 109 have at least 52).
- **Speaker split:**
  1. Sort the eligible speakers by ID.
  2. Permute them with seed 20261208.
  3. The first half (54) is **development**; the rest (55) is **evaluation**.
- No VCTK speaker has been used before.

## Method (identical to C1/C2/C3)

- **Features:** WavLM layer 6 (primary) and log-mel (secondary). CTC labels from wav2vec2-base-960h.
- **Development half only:** whitening, B_k (k ∈ {4, 8, 16, 24}), MANOVA, mechanisms with c' ∈ {0, 0.25, 1, 4},
  e = 20, n ∈ {1, 2, 4, 8}.
- **Attack:** 200 populations.
- **N grid:** {2, 3, 4, 6, 8, 12, 16, 24, 32, 40, 48}.
- **Transition:** as before.
- **Baselines:** B0 (constant) and B1 (rank law), fitted on VCTK development cells.

## Primary tests (fixed; two, each with its own rule)

**V-P1, calibrated rule (C2 rule), c fixed from LibriSpeech C1:** log N_c = I + 0.8206441390031702 (WavLM).
- **PASS** requires all of:
  1. at least 6 bracketed evaluation cells;
  2. MAE ≤ 0.30;
  3. MAE < MAE(B0) and MAE < MAE(B1);
  4. both 95 % bootstrap intervals (2,000 resamples) exclude 0.
- **UNINFORMATIVE** if fewer than 6 cells; **FAIL** otherwise.

**V-P2, derived rule (C3 equation), zero constants:** log N_c = the model transition from
V(N) = E[(1 − p)^{N−1}] (`ct/offset.py`), WavLM.
- **PASS** requires all of:
  1. at least 20 cells bracketed in both observation and model;
  2. MAE(M) ≤ 0.30;
  3. MAE(M) ≤ MAE(I + 0.8206) + 0.05;
  4. MAE(M) < MAE(B0), with a 95 % bootstrap interval excluding 0.
- **UNINFORMATIVE** if fewer than 20 cells; **FAIL** otherwise.

## Secondary (reported, never change the verdicts)

- **S1:** both rules on log-mel (fixed c = 1.1175023961572133 for V-P1).
- **S2:** c refitted on VCTK development cells, compared with 0.82.
- **S3:** the correlation of I with observed log N_c; side-correctness of censored cells.
- **S4 (descriptive only; the C4 line is closed):** the C4 in-class nonlinear mechanisms (NL-T, NL-R) and the
  controls O and O2, run with VCTK development geometry. O2 uses the train-clean-100 decoder features already
  computed in C4b.
  - Report the share of in-class cells below the floor − 0.30, and the controls' margins.
  - **No verdict.**

## Honest limits

- The constants were calibrated on LibriSpeech. A shift could reflect the corpus (studio microphones, accents)
  rather than the information quantity; S2 reports how far c moves.
- About 55 evaluation speakers, so log N ≤ log 48 ≈ 3.9 on the grid.
- Feature-level mechanisms.
