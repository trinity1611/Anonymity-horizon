# Preregistration C1: does geometry predict the population transition after content-preserving anonymisation? (2026-12-05)

Written **before** any feature, identification curve or transition was computed for this experiment.
- Frozen once uploaded to the cluster; later changes are dated amendments at the bottom.
- Theory: `docs/COMBINED_THEORY.md`; proofs: `Lean Proofs/CTProofs` (18 theorems, standard axioms only).

## Question

The combined theory says that for a content-preserving linear anonymiser (projection onto content directions plus
fresh noise), the speaker information left after n releases is the spectral information
I_n = ½ Σ_j log(1 + n λ_j), where λ is the speaker-to-noise spectrum inside the kept content subspace (the coupling
spectrum). The finite-reference law states, empirically, that identification among N candidates collapses near
log N ≈ I_n.

**C1 asks:** computed from development speakers' geometry alone (original features, with no attack outcome), does
I_n predict where identification collapses for **held-out** speakers, better than simple baselines?

## Data (fixed)

- **Development speakers:** LibriSpeech dev-clean, all 40 speakers.
- **Evaluation speakers:** LibriSpeech test-clean, all 40 speakers. Disjoint from development.
- **Utterances:** durations 3–20 s, at most 60 per speaker (seeded draw, seed 20261205). A speaker with fewer than
  28 eligible utterances is excluded, and the count is reported.

## Representations (fixed)

- **Primary:** WavLM Base+ layer 6 (the backbone in `wavlm-base-plus-sv`), 20 ms frames.
- **Secondary:** 80-band log-mel on the same 20 ms grid (unit-RMS input), the representation of Geometric-coupling
  Exp 3.
- **Content labels:** greedy CTC characters from `wav2vec2-base-960h` (original audio).

## Geometry, fitted on development speakers only (fixed)

1. **Frame whitening.** Total covariance of development frames, shrinkage 0.1 toward its scaled identity.
2. **Content subspaces B_k.** The top-k character-LDA directions of non-blank development frames, for k ∈ {4, 8, 16, 24}.
3. **Utterance vector.** z = mean over the utterance's frames of the whitened frames. A mechanism acts on z.
4. **Mechanisms.**
   - The **content-preserving family**: M_{k,c}(z) = B_kᵀ z + ε, with ε ~ N(0, τ² I_k) drawn fresh for every
     release, and τ² = c · w̄_k.
     - w̄_k is the mean within-speaker variance of B_kᵀz on development speakers.
     - c ∈ {0, 0.25, 1, 4}.
     - That gives 16 mechanisms per representation.
   - **Identity** (no anonymisation) is reported as a reference, not scored.
5. **Spectrum.**
   - One-way MANOVA on development utterance vectors y = B_kᵀz (method of moments): Σ_B and Σ_W.
   - Σ_W gets shrinkage 0.1 toward its scaled identity.
   - λ = generalised eigenvalues of (Σ_B, Σ_W + τ² I), with negative values set to 0.
6. **Prediction.**
   - Enrolment uses e = 20 releases per candidate and the test uses n releases. The difference of two means
     carries noise Σ_W (1/n + 1/e), so the effective number of releases is n_eff = n e / (n + e).
   - **Predicted log N_c = I = ½ Σ_j log(1 + n_eff λ_j)**, with no fitted constant.

## Attack and transition, run on both speaker sets (fixed)

- **Attacker:** a Mahalanobis nearest-centroid classifier with metric (Σ_W + τ²I)⁻¹ from development speakers. This
  is Bayes-optimal under the equal-covariance Gaussian model. Enrolment centroid = mean of 20 anonymised utterances
  per candidate; test = mean of n other anonymised utterances, with fresh noise on every release.
- **Grid:**
  - n ∈ {1, 2, 4, 8};
  - N ∈ {2, 3, 4, 6, 8, 12, 16, 24, 32, 40} (capped at the number of available speakers);
  - 200 random populations per (N, n). Each population scores every member once as the target.
- **Success V(N):** mean top-1 accuracy.
- **Transition log N_c:** linear interpolation in log N where V first falls below 0.5.
  - **Left-censored** if V(2) < 0.5; **right-censored** if V never falls below 0.5.
  - A censored cell has no point estimate. It is scored only by whether the prediction lies on the correct side
    (below log 2 or above log N_max).
- **A cell** is (representation, mechanism, n): 2 × 16 × 4 = 128 cells per speaker set.

## Baselines (fitted on the development speakers' cells only)

- **B0, constant:** the mean of the development speakers' bracketed log N_c.
- **B1, rank law:** log N_c = (k/2) log n_eff + c, with c fitted on development cells (median residual).

## Primary test and decision rule (fixed)

- **Metric:** MAE of predicted log N_c over **bracketed evaluation cells**, primary representation (WavLM).
- **PASS** requires all of:
  1. at least 6 bracketed cells;
  2. MAE(I) < MAE(B0) and MAE(I) < MAE(B1);
  3. both differences have 95 % bootstrap intervals that exclude 0 (2,000 resamples of cells);
  4. MAE(I) ≤ 0.5 nats.
- **UNINFORMATIVE** if fewer than 6 cells are bracketed.
- **FAIL** otherwise.

## Secondary (reported, never change the primary verdict)

- **S1:** the same test on log-mel.
- **S2:** side-correctness of censored cells.
- **S3:** I + c, with one constant fitted on development cells.
- **S4 (descriptive, rank law):** slope of observed log N_c against log n_eff per mechanism, compared with the
  slope of I.
- **S5:** the identity mechanism's curves, as a reference.

## Honest limits stated in advance

- At most 40 candidates, so log N ≤ 3.7. The noise grid (c) is there to place transitions inside that range; cells
  outside it are censored.
- The transition rule log N_c ≈ I is the Law's empirical claim, tested here on new mechanisms. It is not a theorem.
  What is proved (Fano) is only one-sided.
- The mechanisms act on utterance-level feature vectors, not on audio.
- Both speaker sets are read English (LibriSpeech).

## Amendments

(none)
