/-
  Multi-dimensional speaker and content subspaces at zero content distortion: the exact frontier is a SUM over
  principal angles (see ALL_NOISE.md, section 2).

  Setting.
  - Speaker S = (S_1, ..., S_k) i.i.d. N(0, σ²), along orthonormal a_1, ..., a_k.
  - Content U is any vector in a closed subspace B.
  - X = Σ_j S_j a_j + U. Principal vectors: orthonormal b_1, ..., b_k ∈ B with ⟪b_i, a_j⟫ = κ_i [i = j] and
    a_i − κ_i b_i ⟂ B, where κ_i = cos θ_i ≥ 0 are the cosines of the principal angles (CS decomposition,
    standard linear algebra, assumed as hypotheses here).
  - Mechanism: any Markov kernel whose mean m is differentiable with ‖Dm(x)‖ ≤ 1 and Dm(x) v = v for v ∈ B (δ = 0),
    with noise E Var(⟪b_i, Y⟫ | X) ≤ τ² along each b_i.

  Claim. I\* = Σ_i ½ log(1 + σ² κ_i² / τ²).

  Machine-checked here:
    `content_affine`    a non-expansive differentiable mean that fixes b has ⟪b, m x⟫ = ⟪b, x⟫ + ⟪b, m 0⟫ for ALL x
                        (globally affine along b, no matter how nonlinear m is elsewhere)
    `principal_mean`    hence ⟪b_i, m(Σ s_j a_j + u)⟫ = κ_i s_i + ⟪b_i, u⟫ + ⟪b_i, m 0⟫: the i-th read-out sees only
                        S_i (no cross-talk from the other speaker coordinates)
    `sum_converse`      per-coordinate bounds (from the cited estimation bound, numbers as in `exact_delta_zero`)
                        add up to Σ_i ½ log(1 + σ² κ_i² / τ²)
    `projection_achiever`
                        the orthogonal projection onto B is admissible (‖P‖ ≤ 1, fixes B) and maps a_i to κ_i b_i,
                        with orthogonal images; with isotropic noise its information is Σ_i ½ log(1 + σ² κ_i² / τ²)
                        (Gaussian vector channel with orthogonal gains, cited as in `GCProofs/Noise.lean`)
  CITED: chain rule I(S; Y | U) = Σ_i I(S_i; Y | U, S_<i), the Gaussian estimation bound per coordinate, the
  Gaussian channel formula for the achiever, and existence of principal vectors (finite dimensions).
-/
import GCProofs.AllNoise

open scoped RealInnerProductSpace

namespace GC.Principal

open GC.Bound GC.Noise GC.Exact

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]

/-- **Content read-out is globally affine.** -/
theorem content_affine (m : E → E) (Dm : E → E →L[ℝ] E) (hm : ∀ x, HasFDerivAt m (Dm x) x)
    (hD : ∀ x, ‖Dm x‖ ≤ 1) {b : E} (hb : ‖b‖ = 1) (hfix : ∀ x, Dm x b = b) (x : E) :
    ⟪b, m x⟫ = ⟪b, x⟫ + ⟪b, m 0⟫ := by
  set g : E → ℝ := fun y => ⟪b, m y⟫ - ⟪b, y⟫ with hgdef
  have hder : ∀ y, HasFDerivAt g (0 : E →L[ℝ] ℝ) y := by
    intro y
    have h1 := (innerSL ℝ b).hasFDerivAt.comp y (hm y)
    have h3 := h1.sub (innerSL ℝ b).hasFDerivAt
    have hadj : ContinuousLinearMap.adjoint (Dm y) b = b := by
      have := adjoint_near_fixed (Dm y) (hD y) hb (δ := 0) (by rw [hfix y, sub_self, norm_zero])
      rw [mul_zero, Real.sqrt_zero] at this
      exact sub_eq_zero.1 (norm_le_zero_iff.1 this)
    have hzero : (innerSL ℝ b).comp (Dm y) - innerSL ℝ b = 0 := by
      ext v
      simp only [ContinuousLinearMap.sub_apply, ContinuousLinearMap.comp_apply, innerSL_apply_apply,
        ContinuousLinearMap.zero_apply]
      rw [← ContinuousLinearMap.adjoint_inner_left, hadj, sub_self]
    rw [hzero] at h3
    exact h3
  have hconst := is_const_of_fderiv_eq_zero (𝕜 := ℝ) (fun y => (hder y).differentiableAt)
    (fun y => (hder y).fderiv) x 0
  simp only [hgdef, inner_zero_right, sub_zero] at hconst
  linarith

/-- **No cross-talk.** With principal vectors, the i-th content read-out of the mean sees only S_i. -/
theorem principal_mean (m : E → E) (Dm : E → E →L[ℝ] E) (hm : ∀ x, HasFDerivAt m (Dm x) x)
    (hD : ∀ x, ‖Dm x‖ ≤ 1) {k : ℕ} (a : Fin k → E) {bi : E} (hb : ‖bi‖ = 1) (hfix : ∀ x, Dm x bi = bi)
    (κ : ℝ) (i : Fin k) (hab : ∀ j, ⟪bi, a j⟫ = if j = i then κ else 0) (s : Fin k → ℝ) (u : E) :
    ⟪bi, m (∑ j, s j • a j + u)⟫ = κ * s i + ⟪bi, u⟫ + ⟪bi, m 0⟫ := by
  rw [content_affine m Dm hm hD hb hfix, inner_add_right, inner_sum]
  simp only [real_inner_smul_right, hab, mul_ite, mul_zero, Finset.sum_ite_eq', Finset.mem_univ, if_true]
  ring

/-- **Sum converse.** Per-coordinate numbers C_i ≥ κ_i σ², 0 < V_i ≤ κ_i² σ² + τ² (what the affine read-out of
    `principal_mean` gives) and the cited per-coordinate estimation bounds I_i ≥ estInfo add up. -/
theorem sum_converse {k : ℕ} {σ τ : ℝ} (hσ : 0 < σ) (hτ : 0 < τ) (κ C V I : Fin k → ℝ)
    (hκ : ∀ i, 0 ≤ κ i) (hC : ∀ i, κ i * σ ^ 2 ≤ C i) (hV : ∀ i, 0 < V i)
    (hVle : ∀ i, V i ≤ κ i ^ 2 * σ ^ 2 + τ ^ 2) (hlt : ∀ i, C i ^ 2 / V i < σ ^ 2)
    (hI : ∀ i, estInfo (σ ^ 2) (C i) (V i) ≤ I i) :
    ∑ i, gaussLeak σ τ (κ i) ≤ ∑ i, I i := by
  apply Finset.sum_le_sum
  intro i _
  have := sandwich_lower hσ hτ (hκ i) le_rfl (hC i) (hV i) (hVle i) (hlt i)
  rw [sandwich_collapse σ τ _ hτ] at this
  exact this.trans (hI i)

/-- **Achiever.** The orthogonal projection onto B is admissible and acts on the speaker basis by principal
    cosines, with mutually orthogonal images. -/
theorem projection_achiever (B : Submodule ℝ E) [B.HasOrthogonalProjection] {k : ℕ} (a b : Fin k → E)
    (κ : Fin k → ℝ) (hbB : ∀ i, b i ∈ B) (hperp : ∀ i, ∀ v ∈ B, ⟪a i - κ i • b i, v⟫ = 0)
    (horth : ∀ i j, i ≠ j → ⟪b i, b j⟫ = 0) :
    ‖B.starProjection‖ ≤ 1 ∧ (∀ v ∈ B, B.starProjection v = v) ∧
      (∀ i, B.starProjection (a i) = κ i • b i) ∧
      (∀ i j, i ≠ j → ⟪B.starProjection (a i), B.starProjection (a j)⟫ = 0) := by
  have hP : ∀ i, B.starProjection (a i) = κ i • b i := fun i =>
    Submodule.eq_starProjection_of_mem_of_inner_eq_zero (B.smul_mem _ (hbB i)) (hperp i)
  refine ⟨Submodule.starProjection_norm_le B, fun v hv => Submodule.starProjection_eq_self_iff.2 hv, hP, ?_⟩
  intro i j hij
  rw [hP i, hP j, real_inner_smul_left, real_inner_smul_right, horth i j hij]
  ring

end GC.Principal
