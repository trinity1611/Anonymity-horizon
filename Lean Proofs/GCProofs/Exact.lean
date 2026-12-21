/-
  EXACT information frontier for STOCHASTIC, NONLINEAR anonymisers (see EXACT_FRONTIER.md).

  Setting. X = a S + b U (unit a, b; c = ⟪a, b⟫ = cos θ ≥ 0), S ~ N(0, σ²) independent of U, attacker knows U.
  Mechanism: ANY Markov kernel Y ~ T(· | X) whose mean m(x) = E[Y | X = x] is differentiable with
  ‖Dm(x)‖ ≤ 1 and ‖Dm(x) b − b‖ ≤ δ for all x, and whose content-direction noise has E Var(⟪b, Y⟫ | X) ≤ τ².

  Window constants (φ = arccos(1 − δ)):  ℓ = (1 − δ) c − √(δ(2 − δ)) √(1 − c²) = cos(θ + φ),
                                          h = c + √(δ(2 − δ)) √(1 − c²).

  Machine-checked here:
    `slope_window`        every such Jacobian satisfies ℓ ≤ ⟪D a, b⟫ ≤ h (pointwise, signed)
    `hasDerivAt_scalar`   the scalar mean f_u(s) = ⟪b, m(a s + b u)⟫ has derivative ⟪Dm(a s + b u) a, b⟫
    `chord_window`        a derivative in [ℓ, h] (0 ≤ ℓ) gives ℓ x² ≤ x (f x − f 0) and |f x − f 0| ≤ h |x|
    `cov_floor`           for ANY centred law of S:  ℓ E[S²] ≤ E[S (f S − f 0)]           (no Stein needed)
    `moment_ceiling`      for ANY law of S:          E[(f S − f 0)²] ≤ h² E[S²]           (no Poincaré needed)
    `lmmse_value`         the estimator α (Z − f_U(0)) with α = C / V has error σ² − C² / V
    `sandwich_lower`      C ≥ ℓ σ², 0 < V ≤ h² σ² + τ²  ⇒  ½ log(σ² / (σ² − C²/V)) ≥ ½ log((σ²h²+τ²)/(σ²(h²−ℓ²)+τ²))
    `exact_delta_zero`    at δ = 0 (h = ℓ = c) that lower bound equals ½ log(1 + σ² c² / τ²), which the linear
                          mechanism of `GC.Noise.mi_attained` attains: the frontier is EXACT for the whole class
    `second_moment_window` E f'² ≤ (ℓ + h) E f' − ℓ h (from the pointwise window)
    `exact_regime`        with Stein (C = σ² E f') and Poincaré (V ≤ σ² E f'² + τ²) and 2τ² ≥ σ² ℓ (h − ℓ):
                          the bound is ≥ ½ log(1 + σ² ℓ² / τ²) = gaussLeak σ τ (frontierF δ c): EXACT for δ > 0
    `frontier_matches`    gaussLeak σ τ ℓ = gaussLeak σ τ (frontierF δ c) whenever ℓ ≥ 0

  CITED, not formalised (Mathlib has no differential entropy): the Gaussian max-entropy estimation bound
  I(S; Y | U) ≥ ½ log(σ² / E(S − g(Y, U))²) for any estimator g (Cover & Thomas, Thm 8.6.6), and the tower property
  E[S W] = E[(f(S) − k) W] = 0 for the zero-mean mechanism noise W = Z − f_U(S). `exact_regime` additionally cites
  Stein's identity and the Gaussian Poincaré inequality; `exact_delta_zero` and `sandwich_lower` do not need them.
-/
import GCProofs.Nonlinear

open scoped RealInnerProductSpace
open MeasureTheory

namespace GC.Exact

open GC.Frontier GC.Noise

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]

/-! ### 1. Pointwise slope window for a local Jacobian -/

/-- **Slope window.** A contraction D with ‖D b − b‖ ≤ δ satisfies
    (1 − δ) c − √(δ(2−δ)) √(1 − c²) ≤ ⟪D a, b⟫ ≤ c + √(δ(2−δ)) √(1 − c²),  c = ⟪a, b⟫ ≥ 0. -/
theorem slope_window (D : E →L[ℝ] E) (hD : ‖D‖ ≤ 1) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1)
    (hc : 0 ≤ ⟪a, b⟫) {δ : ℝ} (_h0 : 0 ≤ δ) (h1 : δ ≤ 1) (hδ : ‖D b - b‖ ≤ δ) :
    (1 - δ) * ⟪a, b⟫ - Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - ⟪a, b⟫ ^ 2) ≤ ⟪D a, b⟫ ∧
      ⟪D a, b⟫ ≤ ⟪a, b⟫ + Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - ⟪a, b⟫ ^ 2) := by
  set c := ⟪a, b⟫ with hcdef
  set w := ContinuousLinearMap.adjoint D b with hwdef
  -- basic facts about w = D* b
  have hw : ‖w‖ ≤ 1 := by
    calc ‖w‖ ≤ ‖ContinuousLinearMap.adjoint D‖ * ‖b‖ := (ContinuousLinearMap.adjoint D).le_opNorm b
      _ ≤ 1 := by rw [LinearIsometryEquiv.norm_map, hb, mul_one]; exact hD
  set α := ⟪w, b⟫ with hαdef
  have hαD : α = ⟪b, D b⟫ := ContinuousLinearMap.adjoint_inner_left D b b
  have hαlo : 1 - δ ≤ α := by
    have e : ⟪b, D b⟫ = ⟪b, D b - b⟫ + ⟪b, b⟫ := by rw [inner_sub_right]; ring
    have h2 := abs_real_inner_le_norm b (D b - b)
    rw [real_inner_self_eq_norm_sq, hb] at e
    rw [hb, one_mul] at h2
    rw [hαD, e]
    nlinarith [neg_abs_le ⟪b, D b - b⟫]
  have hαhi : α ≤ 1 := by
    have := real_inner_le_norm w b
    rw [hb, mul_one] at this
    linarith
  have hDa : ⟪D a, b⟫ = ⟪a, w⟫ := by
    rw [hwdef, ContinuousLinearMap.adjoint_inner_right]
  -- decompose a = c b + v with v ⟂ b
  set v := a - c • b with hvdef
  have hvb : ⟪v, b⟫ = 0 := by
    rw [hvdef, inner_sub_left, real_inner_smul_left, real_inner_self_eq_norm_sq, hb]; ring
  have hv2 : ‖v‖ ^ 2 = 1 - c ^ 2 := by
    rw [hvdef, norm_sub_sq_real, norm_smul, real_inner_smul_right, ha, hb, Real.norm_eq_abs]
    rw [← hcdef]
    nlinarith [sq_abs c]
  -- w − α b and its norm
  have hr2 : ‖w - α • b‖ ^ 2 = ‖w‖ ^ 2 - α ^ 2 := by
    rw [norm_sub_sq_real, norm_smul, real_inner_smul_right, hb, Real.norm_eq_abs, ← hαdef]
    nlinarith [sq_abs α]
  have hr : ‖w - α • b‖ ≤ Real.sqrt (δ * (2 - δ)) := by
    apply Real.le_sqrt_of_sq_le
    rw [hr2]
    have : (1 - δ) ^ 2 ≤ α ^ 2 := pow_le_pow_left₀ (by linarith) hαlo 2
    nlinarith [norm_nonneg w, pow_le_one₀ (norm_nonneg w) hw (n := 2)]
  have hvn : ‖v‖ = Real.sqrt (1 - c ^ 2) := by
    rw [← hv2, Real.sqrt_sq (norm_nonneg v)]
  -- ⟪a, w⟫ = c α + ⟪v, w − α b⟫
  have hsplit : ⟪a, w⟫ = c * α + ⟪v, w - α • b⟫ := by
    have ha' : a = c • b + v := by rw [hvdef]; abel
    rw [inner_sub_right, real_inner_smul_right, hvb, mul_zero, sub_zero]
    conv_lhs => rw [ha']
    rw [inner_add_left, real_inner_smul_left, real_inner_comm w b, ← hαdef]
  have hcs : |⟪v, w - α • b⟫| ≤ Real.sqrt (1 - c ^ 2) * Real.sqrt (δ * (2 - δ)) := by
    refine (abs_real_inner_le_norm _ _).trans ?_
    rw [hvn]
    exact mul_le_mul_of_nonneg_left hr (Real.sqrt_nonneg _)
  have hlo1 : (1 - δ) * c ≤ c * α := by nlinarith
  have hhi1 : c * α ≤ c := by nlinarith
  rw [hDa, hsplit]
  constructor
  · nlinarith [neg_abs_le ⟪v, w - α • b⟫]
  · nlinarith [le_abs_self ⟪v, w - α • b⟫]

/-! ### 2. From the mechanism to the scalar mean f_u -/

/-- The scalar mean f(s) = ⟪b, m(a s + b u)⟫ has derivative ⟪Dm(a s + b u) a, b⟫. -/
theorem hasDerivAt_scalar (m : E → E) (Dm : E → E →L[ℝ] E) (hm : ∀ x, HasFDerivAt m (Dm x) x)
    (a b : E) (u s : ℝ) :
    HasDerivAt (fun t : ℝ => ⟪b, m (t • a + u • b)⟫) ⟪Dm (s • a + u • b) a, b⟫ s := by
  have hline : HasDerivAt (fun t : ℝ => t • a + u • b) a s := by
    simpa using ((hasDerivAt_id s).smul_const a).add_const (u • b)
  have hcomp := (hm (s • a + u • b)).comp_hasDerivAt s hline
  have hin := ((innerSL ℝ b).hasFDerivAt).comp_hasDerivAt s hcomp
  rw [real_inner_comm]
  convert hin using 1
  · funext t; simp [Function.comp_def]
  · simp

/-! ### 3. Chord window from the derivative window (mean value theorem) -/

lemma mvt_at_zero {f f' : ℝ → ℝ} (hf : ∀ x, HasDerivAt f (f' x) x) (x : ℝ) :
    ∃ ξ, f x - f 0 = f' ξ * x := by
  rcases lt_trichotomy x 0 with hx | hx | hx
  · obtain ⟨ξ, -, hξ⟩ := exists_hasDerivAt_eq_slope f f' hx
      (fun y _ => (hf y).continuousAt.continuousWithinAt) (fun y _ => hf y)
    refine ⟨ξ, ?_⟩
    rw [hξ]; field_simp; ring
  · exact ⟨0, by rw [hx]; ring⟩
  · obtain ⟨ξ, -, hξ⟩ := exists_hasDerivAt_eq_slope f f' hx
      (fun y _ => (hf y).continuousAt.continuousWithinAt) (fun y _ => hf y)
    refine ⟨ξ, ?_⟩
    rw [hξ]; field_simp; ring

/-- **Chord window.** -/
theorem chord_window {f f' : ℝ → ℝ} {ℓ h : ℝ} (hf : ∀ x, HasDerivAt f (f' x) x) (hℓ0 : 0 ≤ ℓ)
    (hlo : ∀ x, ℓ ≤ f' x) (hhi : ∀ x, f' x ≤ h) (x : ℝ) :
    ℓ * x ^ 2 ≤ x * (f x - f 0) ∧ |f x - f 0| ≤ h * |x| := by
  obtain ⟨ξ, hξ⟩ := mvt_at_zero hf x
  rw [hξ]
  have h1 := hlo ξ
  have h2 := hhi ξ
  constructor
  · nlinarith [sq_nonneg x]
  · rw [abs_mul, abs_of_nonneg (by linarith : 0 ≤ f' ξ)]
    exact mul_le_mul_of_nonneg_right h2 (abs_nonneg x)

/-! ### 4. Moment bounds for ANY law of S (no Stein, no Poincaré) -/

variable (μ : Measure ℝ)

/-- **Covariance floor.** For a centred law of S and a chord window, ℓ E[S²] ≤ E[S (f S − f 0)]. -/
theorem cov_floor {f : ℝ → ℝ} {ℓ h : ℝ} (hwin : ∀ x, ℓ * x ^ 2 ≤ x * (f x - f 0) ∧ |f x - f 0| ≤ h * |x|)
    (hfm : Measurable f) (hx2 : Integrable (fun x => x ^ 2) μ) :
    ℓ * ∫ x, x ^ 2 ∂μ ≤ ∫ x, x * (f x - f 0) ∂μ := by
  have hint : Integrable (fun x => x * (f x - f 0)) μ := by
    refine Integrable.mono' (hx2.const_mul |h|) ?_ (Filter.Eventually.of_forall fun x => ?_)
    · exact (measurable_id.mul (hfm.sub measurable_const)).aestronglyMeasurable
    · rw [Real.norm_eq_abs, abs_mul]
      have := (hwin x).2
      have hh : h * |x| ≤ |h| * |x| := mul_le_mul_of_nonneg_right (le_abs_self h) (abs_nonneg x)
      calc |x| * |f x - f 0| ≤ |x| * (|h| * |x|) :=
            mul_le_mul_of_nonneg_left (this.trans hh) (abs_nonneg x)
        _ = |h| * x ^ 2 := by rw [← sq_abs x]; ring
  rw [← integral_const_mul]
  exact integral_mono (hx2.const_mul ℓ) hint (fun x => (hwin x).1)

/-- **Second-moment ceiling.** E[(f S − f 0)²] ≤ h² E[S²]. -/
theorem moment_ceiling {f : ℝ → ℝ} {ℓ h : ℝ} (hwin : ∀ x, ℓ * x ^ 2 ≤ x * (f x - f 0) ∧ |f x - f 0| ≤ h * |x|)
    (hfm : Measurable f) (hx2 : Integrable (fun x => x ^ 2) μ) :
    ∫ x, (f x - f 0) ^ 2 ∂μ ≤ h ^ 2 * ∫ x, x ^ 2 ∂μ := by
  have hpt : ∀ x, (f x - f 0) ^ 2 ≤ h ^ 2 * x ^ 2 := by
    intro x
    have h2 := (hwin x).2
    have h0 : 0 ≤ |f x - f 0| := abs_nonneg _
    have : |f x - f 0| ^ 2 ≤ (h * |x|) ^ 2 := pow_le_pow_left₀ h0 h2 2
    rw [sq_abs, mul_pow, sq_abs] at this
    exact this
  have hint : Integrable (fun x => (f x - f 0) ^ 2) μ := by
    refine Integrable.mono' (hx2.const_mul (h ^ 2)) ?_ (Filter.Eventually.of_forall fun x => ?_)
    · exact ((hfm.sub measurable_const).pow_const 2).aestronglyMeasurable
    · rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]; exact hpt x
  rw [← integral_const_mul]
  exact integral_mono hint (hx2.const_mul _) hpt

/-- **End-to-end moments from the mechanism.** For ANY differentiable mean map m with ‖Dm x‖ ≤ 1 and
    ‖Dm x b − b‖ ≤ δ, any content value u and ANY law μ of S with finite second moment, the scalar mean
    f(s) = ⟪b, m(s a + u b)⟫ satisfies  ℓ E[S²] ≤ E[S (f S − f 0)]  and  E[(f S − f 0)²] ≤ h² E[S²]
    (ℓ, h the window constants, assumed ℓ ≥ 0). These are the numbers C and V − noise used below. -/
theorem mechanism_moments (m : E → E) (Dm : E → E →L[ℝ] E) (hm : ∀ x, HasFDerivAt m (Dm x) x)
    (hD : ∀ x, ‖Dm x‖ ≤ 1) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1) (hc : 0 ≤ ⟪a, b⟫) {δ : ℝ}
    (h0 : 0 ≤ δ) (h1 : δ ≤ 1) (hδ : ∀ x, ‖Dm x b - b‖ ≤ δ)
    (hℓ : 0 ≤ (1 - δ) * ⟪a, b⟫ - Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - ⟪a, b⟫ ^ 2))
    (u : ℝ) (hx2 : Integrable (fun x => x ^ 2) μ) :
    ((1 - δ) * ⟪a, b⟫ - Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - ⟪a, b⟫ ^ 2)) * ∫ x, x ^ 2 ∂μ ≤
        ∫ x : ℝ, x * (⟪b, m (x • a + u • b)⟫ - ⟪b, m ((0 : ℝ) • a + u • b)⟫) ∂μ ∧
      ∫ x : ℝ, (⟪b, m (x • a + u • b)⟫ - ⟪b, m ((0 : ℝ) • a + u • b)⟫) ^ 2 ∂μ ≤
        (⟪a, b⟫ + Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - ⟪a, b⟫ ^ 2)) ^ 2 * ∫ x, x ^ 2 ∂μ := by
  set f : ℝ → ℝ := fun t => ⟪b, m (t • a + u • b)⟫ with hfdef
  set f' : ℝ → ℝ := fun t => ⟪Dm (t • a + u • b) a, b⟫ with hf'def
  have hf : ∀ s, HasDerivAt f (f' s) s := fun s => hasDerivAt_scalar m Dm hm a b u s
  have hwin := fun (s : ℝ) => slope_window (Dm (s • a + u • b)) (hD _) ha hb hc h0 h1 (hδ _)
  have hcw := chord_window hf hℓ (fun s => (hwin s).1) (fun s => (hwin s).2)
  have hfm : Measurable f := (continuous_iff_continuousAt.2 fun s => (hf s).continuousAt).measurable
  exact ⟨cov_floor μ hcw hfm hx2, moment_ceiling μ hcw hfm hx2⟩

/-! ### 5. The estimator and the information bounds -/

/-- The estimator α Z' with α = C / V has mean-square error σ² − C² / V  (E S² = σ², E S Z' = C, E Z'² = V). -/
theorem lmmse_value {σ2 C V : ℝ} (hV : 0 < V) :
    σ2 - 2 * (C / V) * C + (C / V) ^ 2 * V = σ2 - C ^ 2 / V := by
  field_simp; ring

/-- Information lower bound produced by the (cited) estimation bound with the estimator of `lmmse_value`. -/
noncomputable def estInfo (σ2 C V : ℝ) : ℝ := Real.log (σ2 / (σ2 - C ^ 2 / V)) / 2

/-- The sandwich lower bound ½ log((σ²h² + τ²)/(σ²(h² − ℓ²) + τ²)). -/
noncomputable def sandwichLeak (σ τ ℓ h : ℝ) : ℝ :=
  Real.log ((σ ^ 2 * h ^ 2 + τ ^ 2) / (σ ^ 2 * (h ^ 2 - ℓ ^ 2) + τ ^ 2)) / 2

/-- Monotonicity core: if C² / V ≥ σ² ρ and 0 ≤ ρ < 1, then estInfo ≥ −½ log(1 − ρ). -/
lemma estInfo_ge {σ C V ρ : ℝ} (hσ : 0 < σ) (hV : 0 < V) (_hρ1 : ρ < 1)
    (hCV : σ ^ 2 * ρ ≤ C ^ 2 / V) (hlt : C ^ 2 / V < σ ^ 2) :
    -Real.log (1 - ρ) / 2 ≤ estInfo (σ ^ 2) C V := by
  have hσ2 : 0 < σ ^ 2 := by positivity
  have hd : 0 < σ ^ 2 - C ^ 2 / V := by linarith
  have e : σ ^ 2 / (σ ^ 2 - C ^ 2 / V) = (1 - (C ^ 2 / V) / σ ^ 2)⁻¹ := by
    field_simp
  unfold estInfo
  rw [e, Real.log_inv]
  have hq : ρ ≤ (C ^ 2 / V) / σ ^ 2 := by rw [le_div_iff₀ hσ2]; linarith
  have hpos : 0 < 1 - (C ^ 2 / V) / σ ^ 2 := by
    rw [sub_pos, div_lt_one hσ2]; exact hlt
  have := Real.log_le_log hpos (by linarith : 1 - (C ^ 2 / V) / σ ^ 2 ≤ 1 - ρ)
  linarith

/-- **Sandwich lower bound** (no Stein, no Poincaré): C ≥ ℓ σ² with ℓ ≥ 0 and 0 < V ≤ h² σ² + τ². -/
theorem sandwich_lower {σ τ ℓ h C V : ℝ} (hσ : 0 < σ) (hτ : 0 < τ) (hℓ : 0 ≤ ℓ) (hℓh : ℓ ≤ h)
    (hC : ℓ * σ ^ 2 ≤ C) (hV : 0 < V) (hVle : V ≤ h ^ 2 * σ ^ 2 + τ ^ 2) (hlt : C ^ 2 / V < σ ^ 2) :
    sandwichLeak σ τ ℓ h ≤ estInfo (σ ^ 2) C V := by
  set ρ := σ ^ 2 * ℓ ^ 2 / (σ ^ 2 * h ^ 2 + τ ^ 2) with hρdef
  have hD : 0 < σ ^ 2 * h ^ 2 + τ ^ 2 := by positivity
  have hD2 : 0 < σ ^ 2 * (h ^ 2 - ℓ ^ 2) + τ ^ 2 := by
    have : ℓ ^ 2 ≤ h ^ 2 := pow_le_pow_left₀ hℓ hℓh 2
    nlinarith [sq_nonneg σ]
  have hρ1 : ρ < 1 := by
    rw [hρdef, div_lt_one hD]; nlinarith
  have hC2 : (ℓ * σ ^ 2) ^ 2 ≤ C ^ 2 := pow_le_pow_left₀ (by positivity) hC 2
  have hCV : σ ^ 2 * ρ ≤ C ^ 2 / V := by
    rw [hρdef, le_div_iff₀ hV]
    calc σ ^ 2 * (σ ^ 2 * ℓ ^ 2 / (σ ^ 2 * h ^ 2 + τ ^ 2)) * V
        ≤ σ ^ 2 * (σ ^ 2 * ℓ ^ 2 / (σ ^ 2 * h ^ 2 + τ ^ 2)) * (h ^ 2 * σ ^ 2 + τ ^ 2) :=
          mul_le_mul_of_nonneg_left hVle (by positivity)
      _ = (ℓ * σ ^ 2) ^ 2 := by field_simp
      _ ≤ C ^ 2 := hC2
  have key := estInfo_ge hσ hV hρ1 hCV hlt
  have e : 1 - ρ = ((σ ^ 2 * h ^ 2 + τ ^ 2) / (σ ^ 2 * (h ^ 2 - ℓ ^ 2) + τ ^ 2))⁻¹ := by
    rw [hρdef]; field_simp; ring
  rw [e, Real.log_inv, neg_neg] at key
  exact key

/-- At δ = 0 the window collapses (h = ℓ = c) and the sandwich value is the Gaussian-channel value. -/
lemma sandwich_collapse (σ τ c : ℝ) (hτ : 0 < τ) : sandwichLeak σ τ c c = gaussLeak σ τ c := by
  unfold sandwichLeak gaussLeak
  congr 1
  have : τ ^ 2 ≠ 0 := by positivity
  rw [sub_self, mul_zero, zero_add]
  field_simp
  ring_nf

/-- `frontierF` at δ = 0 for c ∈ [0, 1] is c. -/
lemma frontierF_zero {c : ℝ} (hc : 0 ≤ c) : frontierF 0 c = c := by
  unfold frontierF
  simp only [sub_zero, one_mul, zero_mul, Real.sqrt_zero, zero_mul]
  exact max_eq_right hc

/-- **Exact frontier at zero content distortion, nonlinear stochastic class.**
    (i) converse: every mechanism of the class (via its numbers C ≥ c σ², 0 < V ≤ c² σ² + τ²) has information
        ≥ ½ log(1 + σ² c² / τ²);
    (ii) achievability: a linear mechanism with exactly this information exists (`GC.Noise.mi_attained`, it is
        in the class: linear mean, ‖M‖ ≤ 1, M b = b, isotropic noise of variance τ²). -/
theorem exact_delta_zero {σ τ C V : ℝ} (hσ : 0 < σ) (hτ : 0 < τ) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1)
    (hc : 0 ≤ ⟪a, b⟫) (hC : ⟪a, b⟫ * σ ^ 2 ≤ C) (hV : 0 < V) (hVle : V ≤ ⟪a, b⟫ ^ 2 * σ ^ 2 + τ ^ 2)
    (hlt : C ^ 2 / V < σ ^ 2) :
    gaussLeak σ τ ⟪a, b⟫ ≤ estInfo (σ ^ 2) C V ∧
      ∃ M : E →L[ℝ] E, ‖M‖ ≤ 1 ∧ ‖M b - b‖ ≤ 0 ∧ gaussLeak σ τ ‖M a‖ = gaussLeak σ τ ⟪a, b⟫ := by
  refine ⟨?_, ?_⟩
  · rw [← sandwich_collapse σ τ _ hτ]
    exact sandwich_lower hσ hτ hc le_rfl hC hV hVle hlt
  · obtain ⟨M, hM, hd, hl⟩ := mi_attained σ τ ha hb le_rfl zero_le_one
    refine ⟨M, hM, hd, ?_⟩
    rw [hl, abs_of_nonneg hc, frontierF_zero hc]

/-! ### 6. Exact frontier for δ > 0 in the noise regime 2τ² ≥ σ² ℓ (h − ℓ) -/

/-- Pointwise window ⇒ E f'² ≤ (ℓ + h) E f' − ℓ h (any probability law). -/
theorem second_moment_window {Ω : Type*} [MeasurableSpace Ω] (ν : Measure Ω) [IsProbabilityMeasure ν]
    {g : Ω → ℝ} {ℓ h : ℝ} (hlo : ∀ ω, ℓ ≤ g ω) (hhi : ∀ ω, g ω ≤ h) (hg : Integrable g ν)
    (hg2 : Integrable (fun ω => g ω ^ 2) ν) :
    ∫ ω, g ω ^ 2 ∂ν ≤ (ℓ + h) * ∫ ω, g ω ∂ν - ℓ * h := by
  have hpt : ∀ ω, g ω ^ 2 ≤ (ℓ + h) * g ω - ℓ * h := fun ω => by nlinarith [hlo ω, hhi ω]
  have hrhs : Integrable (fun ω => (ℓ + h) * g ω - ℓ * h) ν := (hg.const_mul _).sub (integrable_const _)
  have := integral_mono hg2 hrhs hpt
  rw [integral_sub (hg.const_mul _) (integrable_const _), integral_const_mul, integral_const] at this
  simpa using this

/-- Algebraic core of the exact regime. -/
lemma regime_alg {σ τ ℓ h m : ℝ} (hσ : 0 < σ) (hτ : 0 < τ) (hℓ : 0 ≤ ℓ) (hm1 : ℓ ≤ m) (hm2 : m ≤ h)
    (hcond : σ ^ 2 * ℓ * (h - ℓ) ≤ 2 * τ ^ 2) :
    σ ^ 2 * ℓ ^ 2 / (σ ^ 2 * ℓ ^ 2 + τ ^ 2) ≤ σ ^ 2 * m ^ 2 / (σ ^ 2 * ((ℓ + h) * m - ℓ * h) + τ ^ 2) := by
  have hA : 0 < σ ^ 2 * ℓ ^ 2 + τ ^ 2 := by positivity
  have hX : 0 ≤ (ℓ + h) * m - ℓ * h := by
    nlinarith [mul_nonneg (by linarith : 0 ≤ ℓ + h) (sub_nonneg.2 hm1), sq_nonneg ℓ]
  have hB : 0 < σ ^ 2 * ((ℓ + h) * m - ℓ * h) + τ ^ 2 := by
    nlinarith [mul_nonneg (sq_nonneg σ) hX, sq_pos_of_pos hτ]
  rw [div_le_div_iff₀ hA hB]
  -- (m − ℓ) [τ² (m + ℓ) − σ² ℓ² (h − m)] ≥ 0
  have hσ2 : 0 < σ ^ 2 := by positivity
  have key : 0 ≤ τ ^ 2 * (m + ℓ) - σ ^ 2 * ℓ ^ 2 * (h - m) := by
    nlinarith [mul_nonneg hσ2.le (mul_nonneg hℓ (sub_nonneg.2 hm1)), mul_nonneg hτ.le hτ.le,
      mul_nonneg (mul_nonneg hσ2.le hℓ) (sub_nonneg.2 hm1)]
  nlinarith [mul_nonneg (sub_nonneg.2 hm1) key, sq_nonneg σ]

/-- **Exact regime (δ > 0).** With Stein (C = σ² m), Poincaré + noise budget (V ≤ σ² Q + τ²), the window
    (ℓ ≤ m ≤ h, Q ≤ (ℓ + h) m − ℓ h) and 2τ² ≥ σ² ℓ (h − ℓ): information ≥ ½ log(1 + σ² ℓ² / τ²). -/
theorem exact_regime {σ τ ℓ h m Q C V : ℝ} (hσ : 0 < σ) (hτ : 0 < τ) (hℓ : 0 ≤ ℓ) (hm1 : ℓ ≤ m) (hm2 : m ≤ h)
    (hQ : Q ≤ (ℓ + h) * m - ℓ * h) (hC : C = σ ^ 2 * m) (hV : 0 < V) (hVle : V ≤ σ ^ 2 * Q + τ ^ 2)
    (hcond : σ ^ 2 * ℓ * (h - ℓ) ≤ 2 * τ ^ 2) (hlt : C ^ 2 / V < σ ^ 2) :
    gaussLeak σ τ ℓ ≤ estInfo (σ ^ 2) C V := by
  set ρ := σ ^ 2 * ℓ ^ 2 / (σ ^ 2 * ℓ ^ 2 + τ ^ 2) with hρdef
  have hA : 0 < σ ^ 2 * ℓ ^ 2 + τ ^ 2 := by positivity
  have hρ1 : ρ < 1 := by rw [hρdef, div_lt_one hA]; linarith [sq_pos_of_pos hτ]
  have hX : 0 ≤ (ℓ + h) * m - ℓ * h := by
    nlinarith [mul_nonneg (by linarith : 0 ≤ ℓ + h) (sub_nonneg.2 hm1), sq_nonneg ℓ]
  have hB : 0 < σ ^ 2 * ((ℓ + h) * m - ℓ * h) + τ ^ 2 := by
    nlinarith [mul_nonneg (sq_nonneg σ) hX, sq_pos_of_pos hτ]
  have hVB : V ≤ σ ^ 2 * ((ℓ + h) * m - ℓ * h) + τ ^ 2 := by
    nlinarith [mul_le_mul_of_nonneg_left hQ (sq_nonneg σ)]
  have halg := regime_alg hσ hτ hℓ hm1 hm2 hcond
  have hCV : σ ^ 2 * ρ ≤ C ^ 2 / V := by
    have h1 : σ ^ 2 * m ^ 2 / (σ ^ 2 * ((ℓ + h) * m - ℓ * h) + τ ^ 2) ≤ σ ^ 2 * m ^ 2 / V :=
      div_le_div_of_nonneg_left (by positivity) hV hVB
    have h2 : C ^ 2 / V = σ ^ 2 * (σ ^ 2 * m ^ 2 / V) := by rw [hC]; field_simp
    rw [h2]
    exact mul_le_mul_of_nonneg_left (halg.trans h1) (sq_nonneg σ)
  have key := estInfo_ge hσ hV hρ1 hCV hlt
  have e : 1 - ρ = (1 + σ ^ 2 * ℓ ^ 2 / τ ^ 2)⁻¹ := by
    rw [hρdef]; field_simp; ring
  rw [e, Real.log_inv, neg_neg] at key
  unfold gaussLeak
  exact key

/-- The exact-regime value is the linear frontier value: gaussLeak σ τ ℓ = gaussLeak σ τ (frontierF δ c) for ℓ ≥ 0. -/
theorem frontier_matches (σ τ δ c : ℝ)
    (hℓ : 0 ≤ (1 - δ) * c - Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - c ^ 2)) :
    gaussLeak σ τ ((1 - δ) * c - Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - c ^ 2)) =
      gaussLeak σ τ (frontierF δ c) := by
  unfold frontierF
  rw [max_eq_right hℓ]

end GC.Exact
