/-
  A quantitative generative-coupling lower bound (framework document, Research hypotheses 4.2 / 4.3, H1, H5).

  Why a restricted class. `GC.feasible_iff`, `GC.Linear.linear_feasible_iff` and the counterexamples show that
  with unrestricted mechanisms, or with arbitrary linear maps, generative coupling imposes NO floor when the
  influence directions are not identical. A floor can therefore only hold for a restricted mechanism class.

  Class studied here: NON-EXPANSIVE linear mechanisms on a real Hilbert space E, i.e. continuous linear
  M : E → E with operator norm ‖M‖ ≤ 1 (attenuate, filter, project; never amplify any direction).

  Model. Speaker influence direction a ∈ E, utility direction b ∈ E with ‖b‖ = 1. Generative coupling of the
  two directions: κ = |⟪a, b⟫| (= κ_loc, the cosine of the angle between the lines, when ‖a‖ = 1).
  Utility distortion of M:  ‖M b − b‖  (how far the utility component is moved).   Tolerance δ.
  Leakage of M:             ‖M a‖      (gain of the speaker component in the output).

  Results.
    `coupling_floor`  every non-expansive M with ‖M b − b‖ ≤ δ has  ‖M a‖ ≥ κ − ‖a‖ √(2δ).
    `Lstar_bounds`    for 0 ≤ δ ≤ 1:   κ − ‖a‖ √(2δ)  ≤  L*(δ)  ≤  (1 − δ) κ,
                      where L*(δ) = inf { ‖M a‖ : ‖M‖ ≤ 1, ‖M b − b‖ ≤ δ }  (the privacy-utility frontier).
    `Lstar_zero`      L*(0) = κ exactly, attained by the orthogonal projection onto the utility line (sharp).
  So in this class the zero-distortion leakage floor EQUALS the generative coupling, and it is positive whenever
  the directions are not orthogonal. Contrast: for arbitrary linear maps L*(0) = 0 whenever a, b are not parallel.

  Scope (not formalised): turning ‖M a‖ into mutual information needs a noise model; e.g. for Gaussian S of
  variance σ² and independent output noise of variance τ² along the leakage direction, I(S;Y) ≥ ½ log(1 + σ²‖Ma‖²/τ²),
  which is increasing in ‖M a‖. That step is a stated remark, not a Lean theorem.
-/
import Mathlib

open scoped RealInnerProductSpace

namespace GC.Bound

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]

/-- A non-expansive map that nearly fixes the unit vector b has an adjoint that nearly fixes b too. -/
theorem adjoint_near_fixed (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {b : E} (hb : ‖b‖ = 1) {δ : ℝ}
    (hδ : ‖M b - b‖ ≤ δ) : ‖ContinuousLinearMap.adjoint M b - b‖ ≤ Real.sqrt (2 * δ) := by
  set N := ContinuousLinearMap.adjoint M with hNdef
  have hN : ‖N‖ ≤ 1 := by
    rw [hNdef, LinearIsometryEquiv.norm_map]
    exact hM
  -- ⟪M b, b⟫ ≥ 1 − δ
  have h1 : 1 - δ ≤ ⟪M b, b⟫ := by
    have e : ⟪M b, b⟫ = ⟪M b - b, b⟫ + ⟪b, b⟫ := by
      rw [inner_sub_left]; ring
    have h2 : -(‖M b - b‖ * ‖b‖) ≤ ⟪M b - b, b⟫ := by
      have := abs_real_inner_le_norm (M b - b) b
      linarith [neg_abs_le ⟪M b - b, b⟫]
    rw [real_inner_self_eq_norm_sq, hb] at e
    rw [hb, mul_one] at h2
    linarith
  have hNb : ‖N b‖ ≤ 1 := by
    calc ‖N b‖ ≤ ‖N‖ * ‖b‖ := N.le_opNorm b
      _ ≤ 1 := by rw [hb, mul_one]; exact hN
  have hinner : ⟪N b, b⟫ = ⟪b, M b⟫ := ContinuousLinearMap.adjoint_inner_left M b b
  have hsq : ‖N b - b‖ ^ 2 ≤ 2 * δ := by
    rw [norm_sub_sq_real, hinner, real_inner_comm, hb]
    nlinarith [norm_nonneg (N b)]
  have := Real.abs_le_sqrt hsq
  rwa [abs_of_nonneg (norm_nonneg _)] at this

/-- **Coupling floor.** Every non-expansive linear mechanism keeping the utility direction within δ leaks at least
    |⟪a, b⟫| − ‖a‖ √(2δ) of the speaker direction. -/
theorem coupling_floor (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) (a : E) {b : E} (hb : ‖b‖ = 1) {δ : ℝ}
    (hδ : ‖M b - b‖ ≤ δ) : |⟪a, b⟫| - ‖a‖ * Real.sqrt (2 * δ) ≤ ‖M a‖ := by
  set N := ContinuousLinearMap.adjoint M with hNdef
  have hN : ‖N b - b‖ ≤ Real.sqrt (2 * δ) := adjoint_near_fixed M hM hb hδ
  have e : ⟪M a, b⟫ = ⟪a, b⟫ + ⟪a, N b - b⟫ := by
    rw [inner_sub_right, hNdef, ContinuousLinearMap.adjoint_inner_right]; ring
  have h1 : |⟪a, N b - b⟫| ≤ ‖a‖ * Real.sqrt (2 * δ) :=
    (abs_real_inner_le_norm _ _).trans (mul_le_mul_of_nonneg_left hN (norm_nonneg a))
  have h2 : |⟪M a, b⟫| ≤ ‖M a‖ := by
    have := abs_real_inner_le_norm (M a) b
    rwa [hb, mul_one] at this
  have h3 : |⟪a, b⟫| ≤ |⟪M a, b⟫| + |⟪a, N b - b⟫| := by
    have := abs_add_le (⟪a, b⟫ + ⟪a, N b - b⟫) (-⟪a, N b - b⟫)
    rw [abs_neg, add_neg_cancel_right, ← e] at this
    exact this
  linarith

/-- The mechanism x ↦ c ⟪b, x⟫ b (scaled orthogonal projection onto the utility line). -/
noncomputable def projMech (c : ℝ) (b : E) : E →L[ℝ] E := c • (innerSL ℝ b).smulRight b

lemma projMech_apply (c : ℝ) (b x : E) : projMech c b x = (c * ⟪b, x⟫) • b := by
  simp [projMech, mul_smul]

lemma projMech_norm_le {c : ℝ} (hc0 : 0 ≤ c) (hc1 : c ≤ 1) {b : E} (hb : ‖b‖ = 1) :
    ‖projMech c b‖ ≤ 1 := by
  refine ContinuousLinearMap.opNorm_le_bound _ zero_le_one fun x => ?_
  rw [projMech_apply, norm_smul, hb, mul_one, Real.norm_eq_abs, abs_mul, abs_of_nonneg hc0, one_mul]
  calc c * |⟪b, x⟫| ≤ 1 * |⟪b, x⟫| := mul_le_mul_of_nonneg_right hc1 (abs_nonneg _)
    _ ≤ ‖x‖ := by
      rw [one_mul]
      have := abs_real_inner_le_norm b x
      rwa [hb, one_mul] at this

lemma projMech_distortion {c : ℝ} (hc1 : c ≤ 1) {b : E} (hb : ‖b‖ = 1) :
    ‖projMech c b b - b‖ = 1 - c := by
  rw [projMech_apply, real_inner_self_eq_norm_sq, hb]
  have : (c * 1 ^ 2) • b - b = (c - 1) • b := by rw [sub_smul, one_smul]; ring_nf
  rw [this, norm_smul, hb, mul_one, Real.norm_eq_abs, abs_of_nonpos (by linarith)]
  ring

lemma projMech_leakage {c : ℝ} (hc0 : 0 ≤ c) {b : E} (hb : ‖b‖ = 1) (a : E) :
    ‖projMech c b a‖ = c * |⟪a, b⟫| := by
  rw [projMech_apply, norm_smul, hb, mul_one, Real.norm_eq_abs, abs_mul, abs_of_nonneg hc0, real_inner_comm]

/-- Leakages achievable within utility tolerance δ by non-expansive linear mechanisms. -/
def feasibleLeakages (a b : E) (δ : ℝ) : Set ℝ :=
  {ℓ | ∃ M : E →L[ℝ] E, ‖M‖ ≤ 1 ∧ ‖M b - b‖ ≤ δ ∧ ℓ = ‖M a‖}

/-- The privacy-utility frontier L*(δ) of the non-expansive linear class. -/
noncomputable def Lstar (a b : E) (δ : ℝ) : ℝ := sInf (feasibleLeakages a b δ)

lemma proj_mem (a : E) {b : E} (hb : ‖b‖ = 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) :
    (1 - δ) * |⟪a, b⟫| ∈ feasibleLeakages a b δ :=
  ⟨projMech (1 - δ) b, projMech_norm_le (by linarith) (by linarith) hb,
    by rw [projMech_distortion (by linarith) hb]; linarith,
    (projMech_leakage (by linarith) hb a).symm⟩

/-- **Frontier bounds.** For 0 ≤ δ ≤ 1:  |⟪a,b⟫| − ‖a‖√(2δ) ≤ L*(δ) ≤ (1 − δ)|⟪a,b⟫|. -/
theorem Lstar_bounds (a : E) {b : E} (hb : ‖b‖ = 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) :
    |⟪a, b⟫| - ‖a‖ * Real.sqrt (2 * δ) ≤ Lstar a b δ ∧ Lstar a b δ ≤ (1 - δ) * |⟪a, b⟫| := by
  constructor
  · refine le_csInf ⟨_, proj_mem a hb h0 h1⟩ ?_
    rintro ℓ ⟨M, hM, hδ, rfl⟩
    exact coupling_floor M hM a hb hδ
  · refine csInf_le ⟨0, ?_⟩ (proj_mem a hb h0 h1)
    rintro ℓ ⟨M, -, -, rfl⟩
    exact norm_nonneg _

/-- **Sharpness at zero distortion.** L*(0) equals the generative coupling |⟪a, b⟫|, attained by the orthogonal
    projection onto the utility line. -/
theorem Lstar_zero (a : E) {b : E} (hb : ‖b‖ = 1) : Lstar a b 0 = |⟪a, b⟫| := by
  obtain ⟨hlo, hhi⟩ := Lstar_bounds a hb le_rfl zero_le_one
  simp only [mul_zero, Real.sqrt_zero, sub_zero, sub_zero, one_mul] at hlo hhi
  linarith

/-- For unit directions the floor is stated with κ_loc = |⟪a, b⟫| directly. -/
theorem Lstar_bounds_unit {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) :
    |⟪a, b⟫| - Real.sqrt (2 * δ) ≤ Lstar a b δ ∧ Lstar a b δ ≤ (1 - δ) * |⟪a, b⟫| := by
  have := Lstar_bounds a hb h0 h1
  rwa [ha, one_mul] at this

end GC.Bound
