/-
  Noise model: from the leakage GAIN ‖M a‖ to mutual information (bits/nats).

  Model (finite-dimensional, Gaussian):  Y = M (a S + b U) + N,  S ~ N(0, σ²),  U independent of S,
  N ~ N(0, τ² I) independent of (S, U).  Attacker side information R = U (the content is public, e.g. a transcript).

  ESTABLISHED (not formalised here; Gaussian channel capacity formula, Cover & Thomas, Elements of Information
  Theory, ch. 9): given U, Y = S·(M a) + known + N, and only the component of Y along M a carries S, so
      I(S; Y | U) = ½ log(1 + σ² ‖M a‖² / τ²)  =: gaussLeak σ τ ‖M a‖.
  Without side information, with U ~ N(0, σ_u²): I(S; Y) ≥ ½ log(1 + σ² ‖M a‖² / (τ² + σ_u² ‖M b‖²))
      ≥ gaussLeak σ (√(τ² + σ_u²)) ‖M a‖   (since ‖M b‖ ≤ 1), a lower bound of the same form.

  PROVED here (machine-checked, given that formula as the definition of the leakage):
    `gaussLeak_mono`      gaussLeak is increasing in the gain.
    `mi_floor`            every non-expansive M with ‖M b − b‖ ≤ δ has gaussLeak(‖M a‖) ≥ gaussLeak(F(δ, κ)).
    `mi_attained`         some such M has gaussLeak(‖M a‖) = gaussLeak(F(δ, κ))  → the MI frontier is EXACTLY
                          I*(δ) = ½ log(1 + σ² F(δ, κ)² / τ²).
    `mi_floor_pos`        I*(δ) > 0 whenever F(δ, κ) > 0 (σ, τ ≠ 0): a strictly positive information floor.
    `mi_sub_floor`        the subspace version: leakage information ≥ gaussLeak(F(δ, ‖Π_U Π_S‖)) along the worst
                          speaker direction.
-/
import GCProofs.Subspace

open scoped RealInnerProductSpace

namespace GC.Noise

open GC.Frontier GC.Bound

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]

/-- ½ log(1 + σ² ℓ² / τ²): Gaussian-channel information carried by a speaker gain ℓ. -/
noncomputable def gaussLeak (σ τ ℓ : ℝ) : ℝ := Real.log (1 + σ ^ 2 * ℓ ^ 2 / τ ^ 2) / 2

lemma gaussLeak_arg_pos (σ τ ℓ : ℝ) : 0 < 1 + σ ^ 2 * ℓ ^ 2 / τ ^ 2 := by positivity

theorem gaussLeak_mono (σ τ : ℝ) {ℓ₁ ℓ₂ : ℝ} (h0 : 0 ≤ ℓ₁) (h : ℓ₁ ≤ ℓ₂) :
    gaussLeak σ τ ℓ₁ ≤ gaussLeak σ τ ℓ₂ := by
  unfold gaussLeak
  apply div_le_div_of_nonneg_right _ (by norm_num)
  apply Real.log_le_log (gaussLeak_arg_pos σ τ ℓ₁)
  have : ℓ₁ ^ 2 ≤ ℓ₂ ^ 2 := pow_le_pow_left₀ h0 h 2
  have h2 : σ ^ 2 * ℓ₁ ^ 2 ≤ σ ^ 2 * ℓ₂ ^ 2 := mul_le_mul_of_nonneg_left this (sq_nonneg σ)
  have h3 := div_le_div_of_nonneg_right h2 (sq_nonneg τ)
  linarith

lemma frontierF_nonneg (δ κ : ℝ) : 0 ≤ frontierF δ κ := le_max_left _ _

/-- **Information floor.** -/
theorem mi_floor (σ τ : ℝ) (M : E →L[ℝ] E) (hM : ‖M‖ ≤ 1) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1)
    {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) (hδ : ‖M b - b‖ ≤ δ) :
    gaussLeak σ τ (frontierF δ |⟪a, b⟫|) ≤ gaussLeak σ τ ‖M a‖ :=
  gaussLeak_mono σ τ (frontierF_nonneg _ _) (exact_floor M hM ha hb h0 h1 hδ)

/-- **The information frontier is attained**, so I*(δ) = ½ log(1 + σ² F(δ, κ)² / τ²) exactly. -/
theorem mi_attained (σ τ : ℝ) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) :
    ∃ M : E →L[ℝ] E, ‖M‖ ≤ 1 ∧ ‖M b - b‖ ≤ δ ∧
      gaussLeak σ τ ‖M a‖ = gaussLeak σ τ (frontierF δ |⟪a, b⟫|) := by
  obtain ⟨M, hM, hd, hl⟩ := exact_attained ha hb h0 h1
  exact ⟨M, hM, hd, by rw [hl]⟩

/-- **Strictly positive information floor** whenever the gain frontier is positive. -/
theorem mi_floor_pos {σ τ : ℝ} (hσ : σ ≠ 0) (hτ : τ ≠ 0) {δ κ : ℝ} (hF : 0 < frontierF δ κ) :
    0 < gaussLeak σ τ (frontierF δ κ) := by
  unfold gaussLeak
  apply div_pos _ (by norm_num)
  apply Real.log_pos
  have : 0 < σ ^ 2 * (frontierF δ κ) ^ 2 / τ ^ 2 := by positivity
  linarith

/-- **Subspace information floor** (worst speaker direction), κ_loc = ‖Π_U Π_S‖. -/
theorem mi_sub_floor (σ τ : ℝ) (S U : Submodule ℝ E) [U.HasOrthogonalProjection] (M : E →L[ℝ] E)
    (hM : ‖M‖ ≤ 1) {δ : ℝ} (h0 : 0 ≤ δ) (h1 : δ ≤ 1) (hU : ∀ u ∈ U, ‖M u - u‖ ≤ δ * ‖u‖) :
    gaussLeak σ τ (frontierF δ (GC.Subspace.kappaSub S U)) ≤ gaussLeak σ τ ‖M.comp S.subtypeL‖ :=
  gaussLeak_mono σ τ (frontierF_nonneg _ _) (GC.Subspace.sub_floor S U M hM h0 h1 hU)

end GC.Noise
