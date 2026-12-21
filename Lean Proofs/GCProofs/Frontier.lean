/-
  EXACT privacy-utility frontier of non-expansive linear mechanisms, and the subspace version.
  Continues `GCProofs/Bound.lean` (same class, same definitions of distortion, leakage and `Lstar`).

  Unit speaker direction a, unit utility direction b, coupling κ = |⟪a, b⟫| (= cos θ, θ the angle between the lines).
  Frontier function  F(δ, κ) = max(0, (1 − δ) κ − √(δ(2 − δ)) √(1 − κ²))   ( = cos(θ + arccos(1 − δ)), floored at 0 ).

  `exact_floor`      every non-expansive M with ‖M b − b‖ ≤ δ (0 ≤ δ ≤ 1) has ‖M a‖ ≥ F(δ, κ).
  `exact_attained`   some non-expansive M with ‖M b − b‖ ≤ δ has ‖M a‖ = F(δ, κ)  (a rank-one map x ↦ ⟪w, x⟫ b).
  `Lstar_exact`      L*(δ) = F(δ, κ): the frontier is known exactly (improves Bound.lean's two-sided bounds).
  `subspace_floor`   speaker subspace S, utility subspace U, M non-expansive with ‖M u − u‖ ≤ δ‖u‖ on U:
                     for all unit v ∈ S, u ∈ U, the leakage on S, ‖M|_S‖, is at least F(δ, |⟪v, u⟫|).
  `frontierF_mono`   F(δ, ·) is increasing on [0, 1], so the subspace floor is F(δ, κ_loc) at the most coupled
                     unit pair (κ_loc = ‖Π_U Π_S‖ is attained by a unit pair in finite dimensions).

  Proof of the floor: non-expansiveness on span{a, b} gives the Gram inequality
  (⟪a,b⟫ − ⟪Mb, Ma⟫)² ≤ (1 − ‖Mb‖²)(1 − ‖Ma‖²); with Cauchy–Schwarz this is cos θ ≤ cos(α − β) for
  ‖Mb‖ = cos α, ‖Ma‖ = cos β, hence ‖Ma‖ ≥ cos(α + θ); finally ‖Mb‖ ≥ 1 − δ and monotonicity.
  Not formalised: sharpness of the SUBSPACE floor (it needs the principal-vector / CS decomposition).
-/
import GCProofs.Bound

open scoped RealInnerProductSpace

namespace GC.Frontier

open GC.Bound

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]

/-- The exact frontier F(δ, κ). -/
noncomputable def frontierF (δ κ : ℝ) : ℝ := max 0 ((1 - δ) * κ - Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - κ ^ 2))

/-! ### Real-number lemmas -/

/-- A nonnegative quadratic form has nonpositive discriminant. -/
lemma disc {A B C : ℝ} (hA : 0 ≤ A) (Q : ∀ α β : ℝ, 0 ≤ A * α ^ 2 + 2 * B * α * β + C * β ^ 2) :
    B ^ 2 ≤ A * C := by
  rcases hA.lt_or_eq with hA' | hA'
  · have h := Q (-B) A
    have h2 : 0 ≤ A * (A * C - B ^ 2) := by nlinarith
    have := (mul_nonneg_iff_of_pos_left hA').1 h2
    linarith
  · subst hA'
    by_contra hne
    have hB : B ≠ 0 := by
      intro hB0; apply hne; rw [hB0]; simp
    have h := Q (-(C + 1) / (2 * B)) 1
    have : 2 * B * (-(C + 1) / (2 * B)) * 1 = -(C + 1) := by field_simp
    nlinarith

/-- The angle-addition step:  c ≤ cos(α − β)  ⇒  cos β ≥ cos(α + θ),  written with square roots. -/
lemma alg_key {r s c : ℝ} (hr0 : 0 ≤ r) (hr1 : r ≤ 1) (hs0 : 0 ≤ s) (hs1 : s ≤ 1) (hc0 : 0 ≤ c) (hc1 : c ≤ 1)
    (h : c ≤ r * s + Real.sqrt (1 - r ^ 2) * Real.sqrt (1 - s ^ 2)) :
    r * c - Real.sqrt (1 - r ^ 2) * Real.sqrt (1 - c ^ 2) ≤ s := by
  set p := Real.sqrt (1 - r ^ 2) with hpdef
  set q := Real.sqrt (1 - s ^ 2) with hqdef
  set w := Real.sqrt (1 - c ^ 2) with hwdef
  have hp0 : 0 ≤ p := Real.sqrt_nonneg _
  have hq0 : 0 ≤ q := Real.sqrt_nonneg _
  have hp2 : p ^ 2 = 1 - r ^ 2 := Real.sq_sqrt (by nlinarith)
  have hq2 : q ^ 2 = 1 - s ^ 2 := Real.sq_sqrt (by nlinarith)
  have hid : (r * s + p * q) ^ 2 + (r * q - p * s) ^ 2 = 1 := by
    have : (r * s + p * q) ^ 2 + (r * q - p * s) ^ 2 = (r ^ 2 + p ^ 2) * (s ^ 2 + q ^ 2) := by ring
    rw [this, hp2, hq2]; ring
  have hcc : c ^ 2 ≤ (r * s + p * q) ^ 2 := pow_le_pow_left₀ hc0 h 2
  have hw : r * q - p * s ≤ w := by
    have hsq : (r * q - p * s) ^ 2 ≤ 1 - c ^ 2 := by linarith
    exact (le_abs_self _).trans (Real.abs_le_sqrt hsq)
  have h3 : r * c ≤ r * (r * s + p * q) := mul_le_mul_of_nonneg_left h hr0
  have h4 : 0 ≤ p * (p * s + w - r * q) := mul_nonneg hp0 (by linarith)
  nlinarith [h3, h4, hp2]

/-- F(δ, ·) is increasing on [0, 1]. -/
theorem frontierF_mono {δ κ₁ κ₂ : ℝ} (h1 : δ ≤ 1) (hk1 : 0 ≤ κ₁) (hk : κ₁ ≤ κ₂) :
    frontierF δ κ₁ ≤ frontierF δ κ₂ := by
  unfold frontierF
  apply max_le_max le_rfl
  have hA : (1 - δ) * κ₁ ≤ (1 - δ) * κ₂ := mul_le_mul_of_nonneg_left hk (by linarith)
  have hB : Real.sqrt (1 - κ₂ ^ 2) ≤ Real.sqrt (1 - κ₁ ^ 2) :=
    Real.sqrt_le_sqrt (by nlinarith [pow_le_pow_left₀ hk1 hk 2])
  have hC := mul_le_mul_of_nonneg_left hB (Real.sqrt_nonneg (δ * (2 - δ)))
  linarith

/-! ### The floor -/

lemma norm_apply_le_one (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {x : E} (hx : ‖x‖ = 1) : ‖M x‖ ≤ 1 := by
  calc ‖M x‖ ≤ ‖M‖ * ‖x‖ := M.le_opNorm x
    _ ≤ 1 := by rw [hx, mul_one]; exact hM

/-- Gram inequality of a non-expansive map on two unit vectors. -/
lemma gram (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1) :
    (⟪a, b⟫ - ⟪M b, M a⟫) ^ 2 ≤ (1 - ‖M b‖ ^ 2) * (1 - ‖M a‖ ^ 2) := by
  have hA : 0 ≤ 1 - ‖M b‖ ^ 2 := by nlinarith [norm_apply_le_one M hM hb, norm_nonneg (M b)]
  refine disc hA fun α β => ?_
  have h' : ‖M (α • b + β • a)‖ ≤ ‖α • b + β • a‖ :=
    (M.le_opNorm _).trans (mul_le_of_le_one_left (norm_nonneg _) hM)
  have hsq := pow_le_pow_left₀ (norm_nonneg _) h' 2
  rw [map_add, map_smul, map_smul, norm_add_sq_real, norm_add_sq_real] at hsq
  simp only [norm_smul, real_inner_smul_left, real_inner_smul_right, mul_pow, Real.norm_eq_abs, sq_abs,
    ha, hb] at hsq
  rw [real_inner_comm a b] at hsq
  nlinarith [hsq]

/-- The floor when ⟪a, b⟫ ≥ 0. -/
lemma floor_aux (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1)
    (hc : 0 ≤ ⟪a, b⟫) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) (hδ : ‖M b - b‖ ≤ δ) :
    (1 - δ) * ⟪a, b⟫ - Real.sqrt (δ * (2 - δ)) * Real.sqrt (1 - ⟪a, b⟫ ^ 2) ≤ ‖M a‖ := by
  set c := ⟪a, b⟫ with hcdef
  have hr1 : ‖M b‖ ≤ 1 := norm_apply_le_one M hM hb
  have hs1 : ‖M a‖ ≤ 1 := norm_apply_le_one M hM ha
  have hrlo : 1 - δ ≤ ‖M b‖ := by
    have := norm_sub_norm_le b (M b)
    rw [norm_sub_rev, hb] at this
    linarith
  have hc1 : c ≤ 1 := by
    have := real_inner_le_norm a b
    rwa [ha, hb, one_mul] at this
  have hG := gram M hM ha hb
  have hB : c - ⟪M b, M a⟫ ≤ Real.sqrt (1 - ‖M b‖ ^ 2) * Real.sqrt (1 - ‖M a‖ ^ 2) := by
    rw [← Real.sqrt_mul (by nlinarith [norm_nonneg (M b)])]
    exact (le_abs_self _).trans (Real.abs_le_sqrt hG)
  have hCS : ⟪M b, M a⟫ ≤ ‖M b‖ * ‖M a‖ := real_inner_le_norm _ _
  have key := alg_key (norm_nonneg _) hr1 (norm_nonneg _) hs1 hc hc1 (by linarith)
  -- monotonicity in ‖M b‖ ≥ 1 − δ
  have hm1 : (1 - δ) * c ≤ ‖M b‖ * c := mul_le_mul_of_nonneg_right hrlo hc
  have hm2 : Real.sqrt (1 - ‖M b‖ ^ 2) ≤ Real.sqrt (δ * (2 - δ)) := by
    apply Real.sqrt_le_sqrt
    have : (1 - δ) ^ 2 ≤ ‖M b‖ ^ 2 := pow_le_pow_left₀ (by linarith) hrlo 2
    nlinarith
  have hm3 := mul_le_mul_of_nonneg_right hm2 (Real.sqrt_nonneg (1 - c ^ 2))
  linarith

/-- **Exact floor.** -/
theorem exact_floor (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1)
    {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) (hδ : ‖M b - b‖ ≤ δ) : frontierF δ |⟪a, b⟫| ≤ ‖M a‖ := by
  refine max_le (norm_nonneg _) ?_
  rcases le_or_gt 0 ⟪a, b⟫ with hc | hc
  · rw [abs_of_nonneg hc]
    exact floor_aux M hM ha hb hc h0 h1 hδ
  · have ha' : ‖-a‖ = 1 := by rw [norm_neg, ha]
    have hc' : 0 ≤ ⟪-a, b⟫ := by rw [inner_neg_left]; linarith
    have := floor_aux M hM ha' hb hc' h0 h1 hδ
    rw [inner_neg_left, map_neg, norm_neg, neg_sq] at this
    rw [abs_of_neg hc, neg_sq]
    exact this

/-! ### Attainment -/

/-- The rank-one mechanism x ↦ ⟪w, x⟫ b. -/
noncomputable def rankOne (w b : E) : E →L[ℝ] E := (innerSL ℝ w).smulRight b

lemma rankOne_apply (w b x : E) : rankOne w b x = ⟪w, x⟫ • b := by simp [rankOne]

lemma rankOne_norm_le {w b : E} (hw : ‖w‖ ≤ 1) (hb : ‖b‖ = 1) : ‖rankOne w b‖ ≤ 1 := by
  refine ContinuousLinearMap.opNorm_le_bound _ zero_le_one fun x => ?_
  rw [rankOne_apply, norm_smul, hb, mul_one, Real.norm_eq_abs, one_mul]
  exact (abs_real_inner_le_norm w x).trans (mul_le_of_le_one_left (norm_nonneg _) hw)

lemma rankOne_distortion (w : E) {b : E} (hb : ‖b‖ = 1) : ‖rankOne w b b - b‖ = |⟪w, b⟫ - 1| := by
  rw [rankOne_apply]
  have : ⟪w, b⟫ • b - b = (⟪w, b⟫ - 1) • b := by rw [sub_smul, one_smul]
  rw [this, norm_smul, hb, mul_one, Real.norm_eq_abs]

lemma rankOne_leakage (w : E) {b : E} (hb : ‖b‖ = 1) (a : E) : ‖rankOne w b a‖ = |⟪w, a⟫| := by
  rw [rankOne_apply, norm_smul, hb, mul_one, Real.norm_eq_abs]

lemma attained_aux {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1) (hc : 0 ≤ ⟪a, b⟫) {δ : ℝ} (h0 : 0 ≤ δ)
    (h1 : δ ≤ 1) :
    ∃ M : E →L[ℝ] E, ‖M‖ ≤ 1 ∧ ‖M b - b‖ ≤ δ ∧ ‖M a‖ = frontierF δ ⟪a, b⟫ := by
  set c := ⟪a, b⟫ with hcdef
  set r := 1 - δ with hrdef
  set p := Real.sqrt (δ * (2 - δ)) with hpdef
  have hp0 : 0 ≤ p := Real.sqrt_nonneg _
  have hp2 : p ^ 2 = δ * (2 - δ) := Real.sq_sqrt (by nlinarith)
  have hc1 : c ≤ 1 := by
    have := real_inner_le_norm a b
    rwa [ha, hb, one_mul] at this
  have hbb : ⟪b, b⟫ = 1 := by rw [real_inner_self_eq_norm_sq, hb]; norm_num
  have haa : ⟪a, a⟫ = 1 := by rw [real_inner_self_eq_norm_sq, ha]; norm_num
  have hba : ⟪b, a⟫ = c := real_inner_comm a b
  rcases hc1.lt_or_eq with hlt | heq
  · -- c < 1: build from the unit vector e ⟂ b in span{a, b}
    set w0 := Real.sqrt (1 - c ^ 2) with hw0def
    have hw0pos : 0 < w0 := Real.sqrt_pos.2 (by nlinarith)
    have hw02 : w0 ^ 2 = 1 - c ^ 2 := Real.sq_sqrt (by nlinarith)
    have hw0ne : w0 ≠ 0 := hw0pos.ne'
    by_cases hf : 0 ≤ r * c - p * w0
    · -- w = r b − p e, with e = w0⁻¹ (a − c b)
      set e := w0⁻¹ • (a - c • b) with hedef
      have heb : ⟪e, b⟫ = 0 := by
        simp only [hedef, real_inner_smul_left, inner_sub_left, real_inner_smul_left, hbb]; ring
      have hea : ⟪e, a⟫ = w0 := by
        simp only [hedef, real_inner_smul_left, inner_sub_left, real_inner_smul_left, haa, hba]
        field_simp; nlinarith [hw02]
      have hee : ⟪e, e⟫ = 1 := by
        simp only [hedef, real_inner_smul_left, real_inner_smul_right, inner_sub_left, inner_sub_right,
          haa, hbb, hba, hcdef.symm]
        field_simp; nlinarith [hw02]
      set w := r • b - p • e with hwdef
      have hwb : ⟪w, b⟫ = r := by
        simp only [hwdef, inner_sub_left, real_inner_smul_left, hbb, heb]; ring
      have hwa : ⟪w, a⟫ = r * c - p * w0 := by
        simp only [hwdef, inner_sub_left, real_inner_smul_left, hba, hea]
      have hww : ‖w‖ ^ 2 = 1 := by
        rw [← real_inner_self_eq_norm_sq]
        simp only [hwdef, inner_sub_left, inner_sub_right, real_inner_smul_left, real_inner_smul_right, hbb,
          heb, hee, real_inner_comm e b]
        nlinarith [hp2]
      refine ⟨rankOne w b, rankOne_norm_le (by nlinarith [norm_nonneg w]) hb, ?_, ?_⟩
      · rw [rankOne_distortion w hb, hwb, hrdef]
        rw [show 1 - δ - 1 = -δ by ring, abs_neg, abs_of_nonneg h0]
      · rw [rankOne_leakage w hb, hwa, abs_of_nonneg hf]
        unfold frontierF
        rw [max_eq_right (by rw [← hw0def]; exact hf), ← hw0def]
    · -- the frontier is 0: w = w0⁻¹ (b − c a) is orthogonal to a and keeps b within δ
      push Not at hf
      set w := w0⁻¹ • (b - c • a) with hwdef
      have hwa : ⟪w, a⟫ = 0 := by
        simp only [hwdef, real_inner_smul_left, inner_sub_left, real_inner_smul_left, haa, hba]; ring
      have hwb : ⟪w, b⟫ = w0 := by
        simp only [hwdef, real_inner_smul_left, inner_sub_left, real_inner_smul_left, hbb]
        rw [← hcdef]; field_simp; nlinarith [hw02]
      have hww : ‖w‖ ^ 2 = 1 := by
        rw [← real_inner_self_eq_norm_sq]
        simp only [hwdef, real_inner_smul_left, real_inner_smul_right, inner_sub_left, inner_sub_right,
          haa, hbb, hba, real_inner_comm a b, hcdef.symm]
        field_simp; nlinarith [hw02]
      have hw01 : w0 ≤ 1 := by nlinarith
      have hrw : r ≤ w0 := by
        by_contra hcon
        push Not at hcon
        -- w0 < r  ⇒  c > p  ⇒  r c ≥ p w0, contradicting hf
        have hcp : p ≤ c := by
          have hsq : p ^ 2 ≤ c ^ 2 := by
            nlinarith [hp2, hw02, mul_le_mul hcon.le hcon.le hw0pos.le (by linarith : (0:ℝ) ≤ r)]
          nlinarith [hsq]
        nlinarith [mul_le_mul_of_nonneg_left hcp hw0pos.le, mul_le_mul_of_nonneg_right hcon.le hc]
      refine ⟨rankOne w b, rankOne_norm_le (by nlinarith [norm_nonneg w]) hb, ?_, ?_⟩
      · rw [rankOne_distortion w hb, hwb, abs_of_nonpos (by linarith)]
        linarith
      · rw [rankOne_leakage w hb, hwa, abs_zero]
        unfold frontierF
        rw [max_eq_left (by rw [← hw0def]; linarith)]
  · -- c = 1: the scaled projection (1 − δ) ⟪b, ·⟫ b
    refine ⟨projMech r b, projMech_norm_le (by linarith) (by linarith) hb, ?_, ?_⟩
    · rw [projMech_distortion (by linarith) hb]; linarith
    · rw [projMech_leakage (by linarith) hb, ← hcdef, heq]
      unfold frontierF
      simp only [abs_one, mul_one, one_pow, sub_self, Real.sqrt_zero, mul_zero, sub_zero]
      rw [max_eq_right (by linarith)]

/-- **Attainment.** -/
theorem exact_attained {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) :
    ∃ M : E →L[ℝ] E, ‖M‖ ≤ 1 ∧ ‖M b - b‖ ≤ δ ∧ ‖M a‖ = frontierF δ |⟪a, b⟫| := by
  rcases le_or_gt 0 ⟪a, b⟫ with hc | hc
  · rw [abs_of_nonneg hc]; exact attained_aux ha hb hc h0 h1
  · have ha' : ‖-a‖ = 1 := by rw [norm_neg, ha]
    have hc' : 0 ≤ ⟪-a, b⟫ := by rw [inner_neg_left]; linarith
    obtain ⟨M, hM, hd, hl⟩ := attained_aux ha' hb hc' h0 h1
    refine ⟨M, hM, hd, ?_⟩
    rw [map_neg, norm_neg, inner_neg_left] at hl
    rw [abs_of_neg hc, hl]

/-- **The exact frontier:** L*(δ) = F(δ, |⟪a, b⟫|) for unit a, b and 0 ≤ δ ≤ 1. -/
theorem Lstar_exact {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) :
    Lstar a b δ = frontierF δ |⟪a, b⟫| := by
  obtain ⟨M, hM, hd, hl⟩ := exact_attained ha hb h0 h1
  apply le_antisymm
  · refine csInf_le ⟨0, ?_⟩ ⟨M, hM, hd, hl.symm⟩
    rintro ℓ ⟨M', -, -, rfl⟩
    exact norm_nonneg _
  · refine le_csInf ⟨_, ⟨M, hM, hd, hl.symm⟩⟩ ?_
    rintro ℓ ⟨M', hM', hd', rfl⟩
    exact exact_floor M' hM' ha hb h0 h1 hd'

/-! ### Subspace version -/

/-- **Subspace floor.** If M is non-expansive and moves every utility vector by at most δ times its length, then the
    leakage on the speaker subspace S (operator norm of M restricted to S) is at least F(δ, |⟪v, u⟫|) for every
    unit v ∈ S and unit u ∈ U. -/
theorem subspace_floor (S U : Submodule ℝ E) (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {δ : ℝ} (h0 : 0 ≤ δ)
    (h1 : δ ≤ 1) (hU : ∀ u ∈ U, ‖M u - u‖ ≤ δ * ‖u‖) {v u : E} (hv : v ∈ S) (hu : u ∈ U)
    (hv1 : ‖v‖ = 1) (hu1 : ‖u‖ = 1) :
    frontierF δ |⟪v, u⟫| ≤ ‖M.comp S.subtypeL‖ := by
  have hd : ‖M u - u‖ ≤ δ := by simpa [hu1] using hU u hu
  have h := exact_floor M hM hv1 hu1 h0 h1 hd
  have hle : ‖M v‖ ≤ ‖M.comp S.subtypeL‖ := by
    have := (M.comp S.subtypeL).le_opNorm ⟨v, hv⟩
    simpa [hv1] using this
  linarith

/-- With the most coupled unit pair (κ_loc = |⟪v, u⟫|), the subspace leakage is at least F(δ, κ_loc), and any
    less coupled pair gives a weaker floor (monotonicity). -/
theorem subspace_floor_at_max (S U : Submodule ℝ E) (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {δ : ℝ} (h0 : 0 ≤ δ)
    (h1 : δ ≤ 1) (hU : ∀ u ∈ U, ‖M u - u‖ ≤ δ * ‖u‖) {v u : E} (hv : v ∈ S) (hu : u ∈ U)
    (hv1 : ‖v‖ = 1) (hu1 : ‖u‖ = 1) {κ : ℝ} (hκ0 : 0 ≤ κ) (hκ : κ ≤ |⟪v, u⟫|) :
    frontierF δ κ ≤ ‖M.comp S.subtypeL‖ :=
  (frontierF_mono h1 hκ0 hκ).trans (subspace_floor S U M hM h0 h1 hU hv hu hv1 hu1)

end GC.Frontier
