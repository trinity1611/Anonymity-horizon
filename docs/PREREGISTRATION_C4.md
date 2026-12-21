# Preregistration C4: nonlinear content-preserving anonymisers at population level (2026-12-08)

Written **before** any C4 mechanism was trained or attacked. C4 reuses the C1 and C2 features (no new extraction).

## Question

C1–C3 tested only linear mechanisms (projection plus noise). The theory covers **every** smooth, non-amplifying,
content-preserving anonymiser. C4 asks:
- Can a nonlinear anonymiser in the class, **trained adversarially** to hide speakers, make identification collapse
  at smaller populations than the theory's floor allows?
- Does an out-of-class (amplifying) control beat that floor?

## Data (fixed)

- **C1 features:** dev-clean (development) → test-clean (evaluation).
- **C2 features:** dev-other (development) → test-other (evaluation).
- WavLM layer 6 is primary; log-mel is secondary.

Geometry is as in C1: whitening, content subspaces B_k, and y = B_kᵀz on development speakers.

## Grid (fixed)

- k ∈ {8, 16, 24}
- release-noise level c' ∈ {0, 1}, with τ² = c'·w̄_k as in C1
- δ ∈ {0.1, 0.2, 0.4}
- n ∈ {1, 2, 4, 8}

## Mechanisms (fixed)

**In-class (the theory's class), acting on the content coordinates y:**

  m(y) = (1 − δ/2) y + (δ/2) φ(y),   φ(y) = W₂ tanh(W₁ y + b),  hidden width 64,  ‖W₁‖₂ ≤ 1,  ‖W₂‖₂ ≤ 1

- Hence ‖Dm‖ ≤ 1 (never amplifies) and ‖Dm − I‖ ≤ δ (content kept within δ), everywhere.
- The spectral norms are enforced by rescaling after every step and verified after training.
- **NL-T (trained):**
  - φ is trained on development speakers only, with Adam, 1,500 steps, learning rate 0.01, seed 20261210.
  - The objective is to **minimise** the speaker Fisher ratio tr((Σ̂_W + τ²I + 10⁻⁶I)⁻¹ Σ̂_B) of m(y).
- **NL-R (random):** the same architecture, with random weights rescaled to spectral norm 1, untrained.
- Release noise N(0, τ²I_k) is added after m, fresh for every release.

**Out-of-class control O (decoder):**

  m(z) = B_kᵀz − R (z − B_k B_kᵀ z)

- R is a ridge regression on development speaker means that predicts the speaker-mean of y from the
  non-content part of z (ridge α = 0.1 · tr(X̄ᵀX̄)/d).
- It keeps content exactly (∂m/∂z_B = I) but amplifies: ‖Dm‖ > 1.
- Release noise is added as above. There is no δ, so O has 3 × 2 configurations per representation and dataset.

## Attack (fixed)

- **Per mechanism:** MANOVA on the development **outputs** m(Y_dev), shrinkage 0.1, giving the attacker's metric
  (Σ_W,out + τ²I)⁻¹ᐟ².
- Mahalanobis nearest centroid, enrolment from 20 releases, test from n releases, 200 random populations.
- N grid: {2, 3, 4, 6, 8, 12, 16, 24, 32, 40}, capped by the evaluation set size.
- The transition is defined exactly as in C1.

## Theory's floor (derived, zero constants)

- **In-class mechanism (δ, τ²):** λ_floor = generalised eigenvalues of (Σ_B, Σ_W(shrunk) + τ²/(1−δ)² I), computed
  on the development content coordinates y.
  - Reason: a map with Jacobian singular values in [1−δ, 1] is invertible, so it cannot destroy information. With
    noise, it can at most inflate the noise by 1/(1−δ)².
  - **Floor transition:** the C3 model transition (`ct/offset.py`) evaluated at λ_floor.
- **Control O:** compared with the δ = 0 projection floor (λ at the same τ²).

## Predictions and decision rules (fixed)

**C4-P1 (primary): nothing in the class beats the floor.**
- Set: bracketed in-class evaluation cells (NL-T and NL-R, WavLM, both datasets).
- **PASS** if there are at least 20 such cells **and** at most 5 % have observed log N_c < floor − 0.30.
- **FAIL** otherwise. Each violating cell is listed.

**C4-P2 (control: the test can detect a violation).**
- **PASS** if at least 50 % of the control O's bracketed evaluation cells (WavLM) have observed log N_c below the
  δ = 0 projection floor − 0.30.
- If P2 fails, the test could not have detected a violation; P1 is then reported as **UNINFORMATIVE**, whatever its
  value.

## Secondary (reported, never change the verdicts)

- **S1:** log-mel.
- **S2:** NL-T vs NL-R: how much adversarial training lowers the transition.
- **S3:** the mean margin observed − floor, per δ.
- **S4:** the verified spectral norms and the maximum ‖Dm − I‖ on development points.

## Honest limits

- The floor is information-theoretic. The attacker is Gaussian (Mahalanobis). A nonlinear warp could hurt this
  particular attacker more than it removes information. That would show up as an apparent violation even though
  the theory holds. The 0.30 tolerance (C3's accuracy on noisy speech) partly absorbs this, and violations are
  listed for inspection.
- Feature-level, as before. LibriSpeech only (the 3-corpus runs follow in a separate preregistration).
