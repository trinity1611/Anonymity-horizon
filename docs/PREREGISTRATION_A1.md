# Preregistration A1: does the theory predict identifiability of anonymised AUDIO? (2026-12-13)

Written **before** any A1 audio was generated or attacked. The only audio processed so far was one
dev-clean clip passed through the vocoder unchanged, a pipeline smoke test (wav2vec2 transcript identical to
the original). Frozen once uploaded; later changes are dated amendments below.

## Question

All earlier experiments applied mechanisms to feature vectors. A1 builds **real anonymised speech**:
1. Apply a linear content-preserving mechanism to WavLM-Large layer-6 frames.
2. Turn the frames back into audio with the kNN-VC prematched HiFi-GAN vocoder.
3. Attack the audio with a pretrained ECAPA speaker-verification network.

A1 asks: does the theory's prediction of where identification collapses, computed from development-speaker geometry
alone, hold on the anonymised audio of held-out speakers?

## Models (official kNN-VC v0.1 release, local copies)

| Role | File | md5 |
|---|---|---|
| Encoder | `WavLM-Large.pt` | `c3813bfe66fa1624e66b589ffd1e3429` |
| Vocoder | `prematch_g_02500000.pt` | `2cd6fa81daba8bd065f5de5f846594d2` |
| Model code | knn-vc v0.1 source | — |

- Features: layer 6 of WavLM-Large (the layer the vocoder was trained on), 20 ms frames, 1,024 dimensions.
- Attacker: SpeechBrain `spkrec-ecapa-voxceleb`.
- Content labels and intelligibility: `wav2vec2-base-960h`.

## Data (fixed)

- **Development:** LibriSpeech dev-clean. **Evaluation:** test-clean.
- Eligibility as in C1: durations 3–20 s, speakers with at least 28 eligible utterances.
- Exactly **28 utterances per speaker** (seeded draw, seed 20261213), so that enrolment 20 + test 8 is possible.

## Geometry (development speakers only; fixed)

1. **Whitening** z = (x − μ) C^{−1/2}, from the total covariance of development frames, shrinkage 0.1.
2. **Content subspace B_k:** the top-k character-LDA directions of non-blank development frames.
3. **Speaker subspace A_q:** the top-q eigenvectors of the between-speaker scatter of development utterance means
   (whitened).

## Mechanisms (fixed)

Each acts on every frame of an utterance. The release noise ε is drawn **once per utterance** (constant over its
frames; seeded per utterance and mechanism) and lies in the kept subspace. Its variance is τ² = c′·w̄, where w̄ is
the mean within-speaker variance per kept dimension of development utterance means.

| Family | Mechanism | Grid |
|---|---|---|
| F1 · content projection (the theory's optimal map) | z′ = (z B_k + ε) B_kᵀ | k ∈ {16, 24}, c′ ∈ {0, 1} |
| F2 · speaker-direction removal | z′ = z (I − A_q A_qᵀ) + ε (I − A_q A_qᵀ) | q ∈ {4, 12, 38}, c′ ∈ {0, 1} |
| Control · vocoder only | z′ = z (not scored) | — |

That is 10 scored mechanisms. Frames are mapped back with x′ = μ + z′ C^{1/2} and vocoded to 16 kHz audio.

## Prediction (theory; development speakers only; zero fitted constants)

- **Spectrum:** for each mechanism, MANOVA (shrinkage 0.1) on the development **utterance means of the mechanism
  output**, expressed in an orthonormal basis of the kept subspace. The per-utterance noise enters through Σ_W.
  λ = the generalised eigenvalues of (Σ_B, Σ_W).
- **Derived transition (primary):** the C3 equation V(N) = E[(1 − p)^(N−1)] at λ, with n_eff = 20n/(n + 20).
  log N_c^pred solves V = ½ (`ct/offset.py`).
- **Calibrated transition (secondary):** I + 0.8206441390031702.

## Attack on the audio (fixed)

- ECAPA embeddings of every anonymised utterance.
- Per mechanism, the attacker's metric is the Mahalanobis metric from MANOVA (shrinkage 0.1) on the **development**
  speakers' anonymised embeddings.
- Closed-set nearest centroid: enrolment = mean of 20 anonymised utterances, test = mean of n others.
  - n ∈ {1, 2, 4, 8};
  - N ∈ {2, 3, 4, 6, 8, 12, 16, 24, 32, 39} (capped by the number of evaluation speakers);
  - 200 random populations.
- The transition is defined as in C1.

## Decision rules (fixed)

**A1-P1, primary (derived rule on audio, zero constants).**
- Cells: evaluation cells bracketed in both the observation and the prediction.
- **PASS** if there are at least 12 cells, MAE ≤ 0.50 nats and Pearson r ≥ 0.70 between predicted and observed
  log N_c.
- **UNINFORMATIVE** if fewer than 12 cells. **FAIL** otherwise.

**A1-P2, secondary (calibrated rule).** The same thresholds, applied to I + 0.8206.

## Descriptive (no verdict)

- **Intelligibility:** wav2vec2 WER of each mechanism's evaluation audio, against LibriSpeech transcripts, and of the
  vocoder-only control.
- **Vocoder-only control:** its observed transitions.
- **Sign check:** the share of cells where observed exceeds predicted. Vocoding and a different attacker can only
  lose information relative to the features, but realised identification can exceed the Gaussian prediction, as
  C2 and VCTK showed.

## Honest limits stated in advance

- **The attacker (ECAPA on audio) is not the Gaussian attacker of the theory.** The vocoder may remove or add
  speaker cues. A FAIL can therefore reflect the audio pipeline rather than the information quantity.
- **The constant 0.8206 was calibrated on WavLM Base+ features, not on WavLM-Large or audio.**
- **The F1 maps keep only 16–24 of 1,024 dimensions,** so their audio may be barely intelligible. That is reported,
  not hidden.
- One corpus (LibriSpeech) for A1.
