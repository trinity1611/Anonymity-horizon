# Preregistration C3: the offset c derived from the Gaussian identification model (2026-12-08)

Written **before** any model-predicted transition or offset was computed.

**Data reuse.** C3 reuses the C1 and C2 features and observed transitions, which already exist. Their per-cell values
were never inspected; only the summary metrics in `docs/RESULTS_C1.md` and `docs/RESULTS_C2.md` were seen. The
derivation below has **no free parameter**, so it cannot be tuned to those data.

## The equation (fixed)

**Setting.** For a cell (representation, k, noise level c', n), the development speakers give the spectrum λ_1..λ_k:
the generalised eigenvalues of (Σ_B, Σ_W(shrunk) + τ²I), computed exactly as in C1/C2. In the attacker's whitened
eigenbasis:
- a candidate's true voice is μ ~ N(0, Λ), with Λ = diag(λ);
- every release adds noise N(0, I);
- enrolment centroid c_s = μ_s + ζ_s/√e, with e = 20;
- test vector t = μ_target + ξ/√n.

**Quantities.**
- **Target distance:** D = ‖ξ/√n − ζ/√e‖².
- **A wrong candidate's centroid:** c′ ~ N(0, Λ + I/e), independent of (t, D).
- **Chance it looks closer:** p(t, D) = P(‖t − c′‖² < D | t, D).

**Success with N candidates (exact under the model):**

  **V(N) = E[(1 − p(t, D))^{N−1}]**

**Results.**
- **Model transition:** log N_c^model solves V = 0.5. It is computed on the same N grid and with the same linear
  interpolation in log N as the observed transitions, with censoring defined identically.
- **Derived offset:** c^model = log N_c^model − I, with I = ½ Σ log(1 + n_eff λ_j) and n_eff = 20n/(n + 20).

**Numerical evaluation (fixed).**
- 6,000 draws of (μ_target, ξ, ζ).
- p estimated from 6,000 draws of c′, the same competitor draws for every outer draw.
- Seed 20261209.

## Cells and comparison

- **Cells:** all WavLM evaluation cells of C1 (test-clean) and C2 (test-other) that are bracketed in the
  observations **and** in the model.
- **Predictions compared on those cells:**
  - **M (derived):** log N_c^model, with zero fitted constants.
  - **K (calibrated, already confirmed in C2):** I + 0.8206.
  - **B0:** the constant baseline of each experiment, fitted on its development cells.

## Primary test and decision rule (fixed)

- **Metric:** MAE over the pooled cells (C1 + C2, WavLM).
- **PASS** requires all of:
  1. at least 20 pooled cells;
  2. MAE(M) ≤ 0.30;
  3. MAE(M) ≤ MAE(K) + 0.05, i.e. the derived rule does about as well as the calibrated one;
  4. MAE(M) < MAE(B0), with a 95 % bootstrap interval of the gap excluding 0 (2,000 resamples).
- **FAIL** otherwise.

## Secondary (reported, never change the verdict)

- **S1:** the mean derived offset c^model compared with 0.82 (C1) and 0.80 (C2 refit).
- **S2:** the same comparison for log-mel bracketed cells.
- **S3:** C1 and C2 separately.
- **S4:** a decomposition of c^model into log ln 2 + (−log p̃ − I) + remainder, where p̃ is the median of p.
  Descriptive.

## Honest limits

- The model is Gaussian and treats evaluation speakers as following the development spectrum.
- A PASS shows that the offset is explained by finite-population identification under the theory's own model. It
  says nothing new about audio-level anonymisers.
