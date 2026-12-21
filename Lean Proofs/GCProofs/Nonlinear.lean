/-
  A converse for STOCHASTIC, NONLINEAR anonymisers (machine-checked core; see CONVERSE.md for the full theorem).

  Setting. X = a S + b U (unit a, b; c = ⟪a, b⟫ > 0), S ~ N(0, σ²), attacker knows U. Mechanism: ANY Markov kernel
  Y ~ T(· | X). Constraints: (1) the conditional mean m(x) = E[Y | X = x] is C¹ with ‖Dm(x)‖ ≤ 1 (1-Lipschitz mean);
  (2) ‖Dm(x) b − b‖ ≤ δ for all x (content direction locally preserved); (3) E Var(⟪b, Y⟫ | X) ≤ τ² (noise budget).

  Converse:  I(S; Y | U) ≥ −½ log(1 − σ² (c − √(2δ))₊² / (σ² + τ²)).

  Proof chain (CONVERSE.md): data processing → max-entropy estimation bound I(S;Z) ≥ −½ log(1 − ρ²) (Gaussian S) →
  Stein's identity Cov(S, Z) = σ² E[⟪Dm a, b⟫] → Gaussian Poincaré Var Z ≤ σ² + τ² → the results below.
  The four probabilistic steps are ESTABLISHED results that Mathlib does not provide; they are cited, not formalised.

  Machine-checked here:
    `slope_floor`       a contraction D with ‖D b − b‖ ≤ δ has ⟪D a, b⟫ ≥ ⟪a, b⟫ − ‖a‖ √(2δ)  (signed, no cancellation)
    `mean_slope_floor`  hence the AVERAGE slope over any probability measure is ≥ ⟪a, b⟫ − ‖a‖ √(2δ)
    `info_from_corr`    the final inequality: Cov ≥ σ² L, Var ≤ σ² + τ²  ⇒  −½ log(1 − ρ²) ≥ nlLeak σ τ L
    `nlLeak_pos`        the floor is strictly positive when L > 0
    `chordal_floor`     deterministic finite-displacement companion: any 1-Lipschitz T (no linearity) with
                        ‖T(x + t b) − T x − t b‖ ≤ δ|t| has ‖T(x + t a) − T x‖ ≥ |t| (1 − δ − ‖a − b‖)
-/
import GCProofs.Noise

open scoped RealInnerProductSpace

namespace GC.Nonlinear

open GC.Bound

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]

/-- Signed pointwise slope floor for a local Jacobian D. -/
theorem slope_floor (D : E →L[ℝ] E) (hD : ‖D‖ ≤ 1) (a : E) {b : E} (hb : ‖b‖ = 1) {δ : ℝ}
    (hδ : ‖D b - b‖ ≤ δ) : ⟪a, b⟫ - ‖a‖ * Real.sqrt (2 * δ) ≤ ⟪D a, b⟫ := by
  set N := ContinuousLinearMap.adjoint D with hN
  have h : ‖N b - b‖ ≤ Real.sqrt (2 * δ) := adjoint_near_fixed D hD hb hδ
  have e : ⟪D a, b⟫ = ⟪a, b⟫ + ⟪a, N b - b⟫ := by
    rw [inner_sub_right, hN, ContinuousLinearMap.adjoint_inner_right]; ring
  have h1 : |⟪a, N b - b⟫| ≤ ‖a‖ * Real.sqrt (2 * δ) :=
    (abs_real_inner_le_norm _ _).trans (mul_le_mul_of_nonneg_left h (norm_nonneg a))
  linarith [neg_abs_le ⟪a, N b - b⟫]

/-- The average slope (over any probability law of the operating point) obeys the same floor. -/
theorem mean_slope_floor {Ω : Type*} [MeasurableSpace Ω] (μ : MeasureTheory.Measure Ω)
    [MeasureTheory.IsProbabilityMeasure μ] (D : Ω → E →L[ℝ] E) (hD : ∀ ω, ‖D ω‖ ≤ 1) (a : E) {b : E}
    (hb : ‖b‖ = 1) {δ : ℝ} (hδ : ∀ ω, ‖D ω b - b‖ ≤ δ)
    (hint : MeasureTheory.Integrable (fun ω => ⟪D ω a, b⟫) μ) :
    ⟪a, b⟫ - ‖a‖ * Real.sqrt (2 * δ) ≤ ∫ ω, ⟪D ω a, b⟫ ∂μ := by
  have h := MeasureTheory.integral_mono (MeasureTheory.integrable_const (⟪a, b⟫ - ‖a‖ * Real.sqrt (2 * δ)))
    hint (fun ω => slope_floor (D ω) (hD ω) a hb (hδ ω))
  simpa using h

/-- The information floor function −½ log(1 − σ² L² / (σ² + τ²)). -/
noncomputable def nlLeak (σ τ L : ℝ) : ℝ := -Real.log (1 - σ ^ 2 * L ^ 2 / (σ ^ 2 + τ ^ 2)) / 2

/-- The last step of the converse: with Cov(S, Z) ≥ σ² L (L ≥ 0) and 0 < Var Z ≤ σ² + τ², the estimation bound
    −½ log(1 − Cov²/(σ² Var Z)) is at least nlLeak σ τ L. -/
theorem info_from_corr {σ τ C V L : ℝ} (hσ : 0 < σ) (hV : 0 < V) (hVle : V ≤ σ ^ 2 + τ ^ 2)
    (hL : 0 ≤ L) (hC : σ ^ 2 * L ≤ C) (hρ : C ^ 2 < σ ^ 2 * V) :
    nlLeak σ τ L ≤ -Real.log (1 - C ^ 2 / (σ ^ 2 * V)) / 2 := by
  have hσV : 0 < σ ^ 2 * V := by positivity
  have hST : 0 < σ ^ 2 + τ ^ 2 := lt_of_lt_of_le hV hVle
  have hpos : 0 < 1 - C ^ 2 / (σ ^ 2 * V) := by
    rw [sub_pos, div_lt_one hσV]; exact hρ
  have hC2 : (σ ^ 2 * L) ^ 2 ≤ C ^ 2 := pow_le_pow_left₀ (by positivity) hC 2
  have hprod : (σ ^ 2 * L) ^ 2 * V ≤ C ^ 2 * (σ ^ 2 + τ ^ 2) :=
    mul_le_mul hC2 hVle hV.le (sq_nonneg C)
  have hfrac : σ ^ 2 * L ^ 2 / (σ ^ 2 + τ ^ 2) ≤ C ^ 2 / (σ ^ 2 * V) := by
    rw [div_le_div_iff₀ hST hσV]
    nlinarith [hprod]
  have hle : 1 - C ^ 2 / (σ ^ 2 * V) ≤ 1 - σ ^ 2 * L ^ 2 / (σ ^ 2 + τ ^ 2) := by linarith
  have := Real.log_le_log hpos hle
  unfold nlLeak
  linarith

/-- The floor is strictly positive whenever L > 0 (and the argument stays below 1). -/
theorem nlLeak_pos {σ τ L : ℝ} (hσ : σ ≠ 0) (hL : 0 < L) (hlt : σ ^ 2 * L ^ 2 < σ ^ 2 + τ ^ 2) :
    0 < nlLeak σ τ L := by
  have hST : 0 < σ ^ 2 + τ ^ 2 := by positivity
  have hx : 0 < σ ^ 2 * L ^ 2 / (σ ^ 2 + τ ^ 2) := by positivity
  have hx1 : σ ^ 2 * L ^ 2 / (σ ^ 2 + τ ^ 2) < 1 := by rw [div_lt_one hST]; exact hlt
  have := Real.log_neg (by linarith : (0 : ℝ) < 1 - σ ^ 2 * L ^ 2 / (σ ^ 2 + τ ^ 2)) (by linarith)
  unfold nlLeak
  linarith

/-- Deterministic nonlinear companion: a 1-Lipschitz map that moves content by ≈ t b must move the speaker
    displacement t a by at least |t| (1 − δ − ‖a − b‖). No linearity or differentiability is assumed. -/
theorem chordal_floor (T : E → E) (hT : LipschitzWith 1 T) (x a b : E) (t δ : ℝ) (hb : ‖b‖ = 1)
    (hδ : ‖T (x + t • b) - T x - t • b‖ ≤ δ * |t|) :
    |t| * (1 - δ - ‖a - b‖) ≤ ‖T (x + t • a) - T x‖ := by
  have h1 : ‖T (x + t • a) - T (x + t • b)‖ ≤ |t| * ‖a - b‖ := by
    have := hT.dist_le_mul (x + t • a) (x + t • b)
    simp only [NNReal.coe_one, one_mul, dist_eq_norm] at this
    rw [add_sub_add_left_eq_sub, ← smul_sub, norm_smul, Real.norm_eq_abs] at this
    exact this
  have h2 : |t| - δ * |t| ≤ ‖T (x + t • b) - T x‖ := by
    have := norm_sub_norm_le (t • b) (T (x + t • b) - T x)
    rw [norm_smul, hb, mul_one, Real.norm_eq_abs] at this
    have e : t • b - (T (x + t • b) - T x) = -(T (x + t • b) - T x - t • b) := by abel
    rw [e, norm_neg] at this
    linarith
  have h3 := norm_sub_norm_le (T (x + t • b) - T x) (T (x + t • b) - T (x + t • a))
  have e2 : T (x + t • b) - T x - (T (x + t • b) - T (x + t • a)) = T (x + t • a) - T x := by abel
  rw [e2, norm_sub_rev (T (x + t • b)) (T (x + t • a))] at h3
  nlinarith [h1, h2, h3, abs_nonneg t]

end GC.Nonlinear
