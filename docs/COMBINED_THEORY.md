# The combined theory: containment, coupling and the finite-reference law (2026-12-05)

One level above the geometric-coupling theory. It joins three results that were developed separately:

| Layer | Source | What it decides |
|---|---|---|
| 1. Mechanism class, unrestricted | Containment (`Physics-based approach/Containment`) | whether zero leakage with useful content is possible at all |
| 2. Mechanism class, non-amplifying | Geometric coupling (`Geometric coupling/`) | the smallest leakage any content-preserving anonymiser must leave |
| 3. Attacker scale | Law (finite-reference law, Interspeech 2027 paper) | how that leakage turns into identifiability for N candidates and n releases |

**Separation.**
- The Law and Containment projects are **not modified**. Their code, results and preregistrations stay where they
  are.
- This folder only re-states their key formulas, re-proves what can be proved, and re-implements the estimators it
  needs.
- The Law paper must be submitted first, or dual-submission rules checked, before anything from here is
  published. That decision belongs to the project owner.

## 1. Setting

- Representation X = a S + b U, with unit directions a (speaker) and b (content), and coupling κ = ⟨a, b⟩ = cos θ.
  Subspace version: principal cosines κ_j = cos θ_j.
- Speaker S ~ N(0, σ²), independent of the content U.
- Anonymiser: any Markov kernel whose mean map m satisfies ‖Dm‖ ≤ 1 (never amplifies) and ‖Dm b − b‖ ≤ δ (keeps
  content). It injects at most τ² of noise on the content read-out.
- **n releases:** the attacker sees n outputs of the same recording, produced with fresh randomness. Their content
  noises W_i are uncorrelated.

## 2. Results (machine-checked in `Lean Proofs/CTProofs`; standard axioms only)

### 2.1 The n-release floor (`Releases.lean`)

| Lean name | Statement |
|---|---|
| `avg_noise` | Averaging n uncorrelated noises with E W_i² ≤ τ² gives E W̄² ≤ τ²/n. |
| `gaussLeak_releases` | With effective noise τ/√n the Gaussian leak is ½ log(1 + n σ²κ²/τ²). |
| `floor_n_releases` | **δ = 0:** I(S; Y_1..n \| U) ≥ ½ log(1 + n σ²κ²/τ²). |
| `sandwich_n_releases` | **Any δ:** the sandwich bound holds with τ²/n. |
| `exact_regime_n` | **δ > 0:** the exact value ½ log(1 + n σ²ℓ²/τ²) holds when 2τ²/n ≥ σ²ℓ(h − ℓ). |
| `achiever_n` | The projection onto the content direction (fresh noise on each release) attains the floor. |

Note on `exact_regime_n`: the noise condition becomes stricter as n grows, so for many releases the exact value at
δ > 0 needs either more noise or smaller δ.

### 2.2 Unification with the Law (`Unify.lean`)

With the Law's spectral information I_n(λ) = ½ Σ_j log(1 + n λ_j):

| Lean name | Statement |
|---|---|
| `floor_is_law` | Σ_j ½ log(1 + n σ²κ_j²/τ²) = I_n(λ) with **λ_j = σ² cos²θ_j / τ²** (the coupling spectrum). |
| `combined_floor` | Every content-preserving anonymiser leaks at least I_n(coupling spectrum). |
| `lawInfo_mono_n`, `lawInfo_mono_lam`, `couplingSpectrum_mono` | I_n grows with n, with λ, and with the coupling. |
| `rank_law_bounds` | (r/2) log n + ½ Σ log λ_j ≤ I_n ≤ (r/2) log n + ½ Σ log(1 + λ_j): the **rank law**, with r = number of coupled speaker directions. |
| `transition`, `combined_transition` | With Fano's inequality (cited as a hypothesis): N ≥ exp((I_n + log 2)/ε) ⇒ identification success ≤ ε. |

**Meaning.**
- The coupling angles fix the smallest spectrum of speaker information that any content-preserving anonymiser must
  leave behind.
- The Law turns a spectrum into identifiability across population sizes and numbers of releases.
- The Law's empirical "rank law" predictor, (r/2) log n + c, becomes a theorem here, with r the number of speaker
  directions that are coupled to content.

### 2.3 The three regimes (`Containment.lean`)

| Lean name | Statement |
|---|---|
| `containment_iff` | **Unrestricted linear class:** some map kills every identity direction yet keeps some content ⟺ the content subspace is not contained in the identity subspace. |
| `regime_gap` | For the same geometry (b ∉ P): an unrestricted map achieves zero leakage, yet every non-expansive map that keeps b exactly leaks at least \|⟨a, b⟩\|. |

## 3. What is proved and what is not

- **Proved:**
  - the information floor for n releases and its identity with the Law's I_n;
  - the rank-law bounds;
  - the containment criterion;
  - the regime gap;
  - the algebra of the Fano transition.
- **Cited, appearing as explicit hypotheses:**
  - the textbook facts the geometric-coupling proofs already cite (estimation bound, Stein, Poincaré, Gaussian
    channel);
  - Fano's inequality.
- **Not proved: the Law's transition rule N_c ≈ e^{I_n}.** It is the Law's empirical claim. The proved statement is
  one-sided: for the optimal anonymiser, success ≤ (I_n + log 2)/log N. Where the transition sits for in-class
  mechanisms is an **empirical** question, for experiment C1.

## 4. Empirical programme (to be preregistered before any data is touched)

- **C1, population transition on LibriSpeech (cluster).**
  1. Apply the theory's optimal map and other in-class mechanisms (projections onto content subspaces of several
     sizes, with added noise) to real WavLM and log-mel features of all utterances of dev-clean and test-clean.
  2. Predict the identification transition N_c(n) from geometry alone (principal angles and noise, without any
     attack outcome), and also from the spectrum estimated on development speakers.
  3. Compare the predictions with observed closed-set identification curves over N and n on held-out speakers.
- **C2, rank-law slope.** Test the slope of I_n against log n: the theory says r/2, with r the number of coupled
  directions.
- The old per-speaker results of the geometric-coupling project are not revisited. This is a population-level
  question.
