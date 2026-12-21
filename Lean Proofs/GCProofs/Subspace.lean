/-
  Subspace frontier with κ_loc = ‖Π_U Π_S‖ (framework document eq. (24)), non-expansive linear mechanisms.

  Speaker subspace S, utility subspace U (with an orthogonal projection Π_U = `U.starProjection`).
  κ_loc(S, U) := ‖Π_U ∘ ι_S‖, the operator norm of the projection onto U restricted to S.
  Admissible M: ‖M‖ ≤ 1 and ‖M u − u‖ ≤ δ ‖u‖ for every u ∈ U.   Leakage: ‖M ∘ ι_S‖ (worst speaker direction).
  L*_sub(δ) := inf of the leakage over admissible M.

  `sub_floor`        every admissible M has leakage ≥ F(δ, κ_loc)              (F from `GCProofs/Frontier.lean`)
  `LsubStar_bounds`  F(δ, κ_loc) ≤ L*_sub(δ) ≤ (1 − δ) κ_loc                 (upper side: (1 − δ) Π_U)
  `LsubStar_zero`    L*_sub(0) = κ_loc exactly, attained by Π_U               (subspace sharpness at δ = 0)

  For δ > 0 the matching upper bound F(δ, κ_loc) follows on paper by applying the attaining map of
  `GC.Frontier.exact_attained` on each 2-plane of a principal-vector (CS) decomposition of (S, U) in finite
  dimensions; that decomposition is NOT formalised here, so for δ > 0 only the two-sided bound is machine-checked.
-/
import GCProofs.Frontier

open scoped RealInnerProductSpace
open Filter Topology

namespace GC.Subspace

open GC.Frontier

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]
variable (S U : Submodule ℝ E) [U.HasOrthogonalProjection]

/-- κ_loc for subspaces: ‖Π_U restricted to S‖. -/
noncomputable def kappaSub : ℝ := ‖U.starProjection.comp S.subtypeL‖

lemma kappaSub_nonneg : 0 ≤ kappaSub S U := by
  unfold kappaSub; exact norm_nonneg (U.starProjection.comp S.subtypeL)

lemma frontierF_at_zero {δ : ℝ} : frontierF δ 0 = 0 := by
  unfold frontierF
  apply max_eq_left
  simp only [mul_zero, zero_sub, ne_eq, OfNat.ofNat_ne_zero, not_false_eq_true, zero_pow, sub_zero,
    Real.sqrt_one, mul_one, neg_nonpos]
  exact Real.sqrt_nonneg _

lemma frontierF_continuous (δ : ℝ) : Continuous (frontierF δ) := by
  unfold frontierF
  fun_prop

/-- Per speaker direction: leakage ≥ F(δ, ‖Π_U v‖) for every unit v ∈ S. -/
lemma per_vector (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1)
    (hU : ∀ u ∈ U, ‖M u - u‖ ≤ δ * ‖u‖) {v : E} (hv : v ∈ S) (hv1 : ‖v‖ = 1) :
    frontierF δ ‖U.starProjection v‖ ≤ ‖M.comp S.subtypeL‖ := by
  set p := U.starProjection v with hpdef
  by_cases hp : p = 0
  · rw [hp, norm_zero, frontierF_at_zero]
    exact norm_nonneg (M.comp S.subtypeL)
  · have hpn : 0 < ‖p‖ := norm_pos_iff.2 hp
    have hpU : p ∈ U := Submodule.starProjection_apply_mem U v
    set u := ‖p‖⁻¹ • p with hudef
    have hu : u ∈ U := U.smul_mem _ hpU
    have hu1 : ‖u‖ = 1 := by
      rw [hudef, norm_smul, norm_inv, norm_norm, inv_mul_cancel₀ hpn.ne']
    have hvp : ⟪v, p⟫ = ‖p‖ ^ 2 := by
      have h := Submodule.starProjection_inner_eq_zero (K := U) v p hpU
      rw [inner_sub_left, real_inner_self_eq_norm_sq] at h
      linarith
    have hvu : |⟪v, u⟫| = ‖p‖ := by
      rw [hudef, real_inner_smul_right, hvp]
      have : ‖p‖⁻¹ * ‖p‖ ^ 2 = ‖p‖ := by field_simp
      rw [this, abs_of_nonneg (norm_nonneg _)]
    have := subspace_floor S U M hM h0 h1 hU hv hu hv1 hu1
    rwa [hvu] at this

/-- **Subspace floor:** leakage ≥ F(δ, κ_loc) with κ_loc = ‖Π_U Π_S‖. -/
theorem sub_floor (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1)
    (hU : ∀ u ∈ U, ‖M u - u‖ ≤ δ * ‖u‖) :
    frontierF δ (kappaSub S U) ≤ ‖M.comp S.subtypeL‖ := by
  set L := ‖M.comp S.subtypeL‖ with hLdef
  set κ := kappaSub S U with hκdef
  by_contra hcon
  push Not at hcon
  have hκ0 : 0 ≤ κ := kappaSub_nonneg S U
  rcases hκ0.lt_or_eq with hκ | hκ
  · have hev : ∀ᶠ x in 𝓝[<] κ, L < frontierF δ x :=
      ((frontierF_continuous δ).continuousAt.tendsto.mono_left nhdsWithin_le_nhds).eventually
        (lt_mem_nhds hcon)
    have hev2 : ∀ᶠ x in 𝓝[<] κ, x ∈ Set.Ioo 0 κ := Ioo_mem_nhdsLT hκ
    obtain ⟨x, hxL, hx0, hxκ⟩ := (hev.and hev2).exists
    obtain ⟨w, hw1, hw2⟩ := (U.starProjection.comp S.subtypeL).exists_lt_apply_of_lt_opNorm hxκ
    simp only [ContinuousLinearMap.comp_apply, Submodule.subtypeL_apply] at hw2
    have hwE : ‖(w : E)‖ < 1 := by simpa using hw1
    have hwpos : 0 < ‖(w : E)‖ := by
      by_contra hz
      push Not at hz
      have hw0 : (w : E) = 0 := norm_le_zero_iff.1 hz
      rw [hw0, map_zero, norm_zero] at hw2
      linarith
    set v := ‖(w : E)‖⁻¹ • (w : E) with hvdef
    have hv : v ∈ S := S.smul_mem _ w.2
    have hv1 : ‖v‖ = 1 := by
      rw [hvdef, norm_smul, norm_inv, norm_norm, inv_mul_cancel₀ hwpos.ne']
    have hpv : x < ‖U.starProjection v‖ := by
      rw [hvdef, map_smul, norm_smul, norm_inv, norm_norm]
      have : ‖U.starProjection (w : E)‖ ≤ ‖(w : E)‖⁻¹ * ‖U.starProjection (w : E)‖ := by
        have hinv : 1 ≤ ‖(w : E)‖⁻¹ := (one_le_inv₀ hwpos).2 hwE.le
        nlinarith [norm_nonneg (U.starProjection (w : E))]
      linarith
    have hmono := frontierF_mono (δ := δ) h1 hx0.le hpv.le
    have hfl := per_vector S U M hM h0 h1 hU hv hv1
    linarith
  · rw [← hκ, frontierF_at_zero] at hcon
    exact absurd hcon (not_lt.2 (norm_nonneg (M.comp S.subtypeL)))

/-- Admissible leakages for the subspace problem. -/
def subFeasible (δ : ℝ) : Set ℝ :=
  {ℓ | ∃ M : E →L[ℝ] E, ‖M‖ ≤ 1 ∧ (∀ u ∈ U, ‖M u - u‖ ≤ δ * ‖u‖) ∧ ℓ = ‖M.comp S.subtypeL‖}

/-- The subspace frontier L*_sub(δ). -/
noncomputable def LsubStar (δ : ℝ) : ℝ := sInf (subFeasible S U δ)

lemma scaledProj_mem {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) :
    ‖((1 - δ) • U.starProjection).comp S.subtypeL‖ ∈ subFeasible S U δ := by
  refine ⟨(1 - δ) • U.starProjection, ?_, ?_, rfl⟩
  · refine (ContinuousLinearMap.opNorm_smul_le _ _).trans ?_
    rw [Real.norm_eq_abs, abs_of_nonneg (by linarith)]
    calc (1 - δ) * ‖U.starProjection‖ ≤ (1 - δ) * 1 :=
          mul_le_mul_of_nonneg_left (Submodule.starProjection_norm_le U) (by linarith)
      _ ≤ 1 := by linarith
  · intro u hu
    rw [ContinuousLinearMap.smul_apply, Submodule.starProjection_eq_self_iff.mpr hu]
    have : (1 - δ) • u - u = (-δ) • u := by rw [sub_smul, one_smul]; abel_nf; simp [neg_smul]
    rw [this, norm_smul, Real.norm_eq_abs, abs_neg, abs_of_nonneg h0]

lemma scaledProj_le {δ : ℝ} (h1 : δ ≤ 1) :
    ‖((1 - δ) • U.starProjection).comp S.subtypeL‖ ≤ (1 - δ) * kappaSub S U := by
  rw [ContinuousLinearMap.smul_comp]
  refine (ContinuousLinearMap.opNorm_smul_le _ _).trans ?_
  rw [Real.norm_eq_abs, abs_of_nonneg (by linarith), kappaSub]

/-- **Subspace frontier bounds:** F(δ, κ_loc) ≤ L*_sub(δ) ≤ (1 − δ) κ_loc. -/
theorem LsubStar_bounds {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) :
    frontierF δ (kappaSub S U) ≤ LsubStar S U δ ∧ LsubStar S U δ ≤ (1 - δ) * kappaSub S U := by
  constructor
  · refine le_csInf ⟨_, scaledProj_mem S U h0 h1⟩ ?_
    rintro ℓ ⟨M, hM, hU, rfl⟩
    exact sub_floor S U M hM h0 h1 hU
  · refine (csInf_le ⟨0, ?_⟩ (scaledProj_mem S U h0 h1)).trans (scaledProj_le S U h1)
    rintro ℓ ⟨M, -, -, rfl⟩
    exact norm_nonneg (M.comp S.subtypeL)

/-- **Subspace sharpness at zero distortion:** L*_sub(0) = κ_loc = ‖Π_U Π_S‖, attained by Π_U. -/
theorem LsubStar_zero : LsubStar S U 0 = kappaSub S U := by
  obtain ⟨hlo, hhi⟩ := LsubStar_bounds S U le_rfl zero_le_one
  have hF : frontierF 0 (kappaSub S U) = kappaSub S U := by
    unfold frontierF
    simp only [sub_zero, one_mul, zero_mul, Real.sqrt_zero, zero_mul]
    exact max_eq_right (kappaSub_nonneg S U)
  rw [hF] at hlo
  rw [sub_zero, one_mul] at hhi
  exact le_antisymm hhi hlo

end GC.Subspace
