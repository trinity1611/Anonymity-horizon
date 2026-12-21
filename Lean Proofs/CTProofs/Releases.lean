/-
  Combined theory, part 1: the geometric-coupling floor with n releases.

  The attacker sees n releases Y_1, ..., Y_n of the same recording, each produced by the same anonymiser with
  fresh randomness. The content read-outs are Z_i = f_U(S) + W_i with E[W_i | X] = 0, E W_i² ≤ τ², and the
  noises uncorrelated across releases. The attacker averages them: Z̄ = f_U(S) + W̄, and E W̄² ≤ τ²/n
  (`avg_noise`). Every step of the single-release proof (GCProofs/Exact.lean) then goes through with τ replaced by
  τ/√n, which turns the floor ½ log(1 + σ²κ²/τ²) into ½ log(1 + n σ²κ²/τ²).
-/
import GCProofs.Principal

open MeasureTheory

namespace CT.Releases

open GC.Noise GC.Exact

/-! ### Averaging uncorrelated noises -/

/-- Averaging `n` pairwise uncorrelated noises, each with second moment at most τ², gives a second moment at
    most τ²/n. -/
theorem avg_noise {Ω : Type*} [MeasurableSpace Ω] (μ : Measure Ω) {n : ℕ} (hn : 0 < n)
    (W : Fin n → Ω → ℝ) {τ : ℝ}
    (hint : ∀ i j, Integrable (fun ω => W i ω * W j ω) μ)
    (hdiag : ∀ i, ∫ ω, W i ω * W i ω ∂μ ≤ τ ^ 2)
    (hoff : ∀ i j, i ≠ j → ∫ ω, W i ω * W j ω ∂μ = 0) :
    ∫ ω, ((∑ i, W i ω) / n) ^ 2 ∂μ ≤ τ ^ 2 / n := by
  have hsq : ∀ ω, ((∑ i, W i ω) / n) ^ 2 = (∑ i, ∑ j, W i ω * W j ω) / (n : ℝ) ^ 2 := by
    intro ω
    rw [div_pow, sq, Finset.sum_mul_sum]
  simp_rw [hsq]
  rw [integral_div]
  have hi : ∀ i, Integrable (fun ω => ∑ j, W i ω * W j ω) μ :=
    fun i => integrable_finsetSum _ (fun j _ => hint i j)
  rw [integral_finsetSum _ (fun i _ => hi i)]
  have e : ∀ i, ∫ ω, ∑ j, W i ω * W j ω ∂μ = ∫ ω, W i ω * W i ω ∂μ := by
    intro i
    rw [integral_finsetSum _ (fun j _ => hint i j)]
    rw [Finset.sum_eq_single i (fun j _ hj => hoff i j (Ne.symm hj)) (by simp)]
  simp_rw [e]
  have hsum : ∑ i, ∫ ω, W i ω * W i ω ∂μ ≤ n * τ ^ 2 := by
    calc ∑ i, ∫ ω, W i ω * W i ω ∂μ ≤ ∑ _i : Fin n, τ ^ 2 := Finset.sum_le_sum (fun i _ => hdiag i)
      _ = n * τ ^ 2 := by rw [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
  have hn' : (0 : ℝ) < n := by exact_mod_cast hn
  rw [div_le_div_iff₀ (by positivity) hn']
  nlinarith [hsum]

/-! ### Effective noise τ/√n -/

lemma sqrt_n_pos {n : ℕ} (hn : 0 < n) : 0 < Real.sqrt n := Real.sqrt_pos.mpr (by exact_mod_cast hn)

lemma tau_n_pos {τ : ℝ} (hτ : 0 < τ) {n : ℕ} (hn : 0 < n) : 0 < τ / Real.sqrt n := div_pos hτ (sqrt_n_pos hn)

/-- (τ/√n)² = τ²/n. -/
lemma tau_n_sq (τ : ℝ) {n : ℕ} (hn : 0 < n) : (τ / Real.sqrt n) ^ 2 = τ ^ 2 / n := by
  rw [div_pow, Real.sq_sqrt (by positivity)]

/-- With effective noise τ/√n the Gaussian-channel leakage is ½ log(1 + n · σ²c²/τ²). -/
lemma gaussLeak_releases (σ τ c : ℝ) {n : ℕ} (hn : 0 < n) :
    gaussLeak σ (τ / Real.sqrt n) c = Real.log (1 + n * (σ ^ 2 * c ^ 2 / τ ^ 2)) / 2 := by
  unfold gaussLeak
  rw [tau_n_sq τ hn, div_div_eq_mul_div]
  rw [show σ ^ 2 * c ^ 2 * (n : ℝ) / τ ^ 2 = n * (σ ^ 2 * c ^ 2 / τ ^ 2) by ring]

/-! ### The floor with n releases -/

/-- **n-release floor at δ = 0.** If the moments of the averaged read-out satisfy C ≥ κσ² and
    0 < V ≤ κ²σ² + τ²/n, then the information bound is at least ½ log(1 + n σ²κ²/τ²). -/
theorem floor_n_releases {σ τ κ C V : ℝ} {n : ℕ} (hσ : 0 < σ) (hτ : 0 < τ) (hn : 0 < n) (hκ : 0 ≤ κ)
    (hC : κ * σ ^ 2 ≤ C) (hV : 0 < V) (hVle : V ≤ κ ^ 2 * σ ^ 2 + τ ^ 2 / n)
    (hlt : C ^ 2 / V < σ ^ 2) :
    Real.log (1 + n * (σ ^ 2 * κ ^ 2 / τ ^ 2)) / 2 ≤ estInfo (σ ^ 2) C V := by
  have hτn := tau_n_pos hτ hn
  have h := sandwich_lower hσ hτn hκ le_rfl hC hV (by rw [tau_n_sq τ hn]; exact hVle) hlt
  rw [sandwich_collapse σ _ _ hτn, gaussLeak_releases σ τ κ hn] at h
  exact h

/-- **n-release sandwich bound, any δ.** -/
theorem sandwich_n_releases {σ τ ℓ h C V : ℝ} {n : ℕ} (hσ : 0 < σ) (hτ : 0 < τ) (hn : 0 < n) (hℓ : 0 ≤ ℓ)
    (hℓh : ℓ ≤ h) (hC : ℓ * σ ^ 2 ≤ C) (hV : 0 < V) (hVle : V ≤ h ^ 2 * σ ^ 2 + τ ^ 2 / n)
    (hlt : C ^ 2 / V < σ ^ 2) :
    sandwichLeak σ (τ / Real.sqrt n) ℓ h ≤ estInfo (σ ^ 2) C V :=
  sandwich_lower hσ (tau_n_pos hτ hn) hℓ hℓh hC hV (by rw [tau_n_sq τ hn]; exact hVle) hlt

/-- **n-release exact regime, δ > 0.** Under 2τ²/n ≥ σ²ℓ(h − ℓ) the bound is ½ log(1 + n σ²ℓ²/τ²). -/
theorem exact_regime_n {σ τ ℓ h m Q C V : ℝ} {n : ℕ} (hσ : 0 < σ) (hτ : 0 < τ) (hn : 0 < n) (hℓ : 0 ≤ ℓ)
    (hm1 : ℓ ≤ m) (hm2 : m ≤ h) (hQ : Q ≤ (ℓ + h) * m - ℓ * h) (hC : C = σ ^ 2 * m) (hV : 0 < V)
    (hVle : V ≤ σ ^ 2 * Q + τ ^ 2 / n) (hcond : σ ^ 2 * ℓ * (h - ℓ) ≤ 2 * (τ ^ 2 / n))
    (hlt : C ^ 2 / V < σ ^ 2) :
    Real.log (1 + n * (σ ^ 2 * ℓ ^ 2 / τ ^ 2)) / 2 ≤ estInfo (σ ^ 2) C V := by
  have h := exact_regime hσ (tau_n_pos hτ hn) hℓ hm1 hm2 hQ hC hV (by rw [tau_n_sq τ hn]; exact hVle)
    (by rw [tau_n_sq τ hn]; exact hcond) hlt
  rwa [gaussLeak_releases σ τ ℓ hn] at h

section Achiever

open scoped RealInnerProductSpace

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]

/-- **n-release achiever.** The projection onto the content direction keeps the content exactly, never amplifies,
    and passes the speaker with gain κ; with fresh noise τ² on each of n releases its leakage is the Gaussian
    n-look value ½ log(1 + n σ²κ²/τ²), which equals the floor. -/
theorem achiever_n (σ τ : ℝ) {a b : E} (ha : ‖a‖ = 1) (hb : ‖b‖ = 1) (hc : 0 ≤ ⟪a, b⟫) {n : ℕ}
    (hn : 0 < n) :
    ∃ M : E →L[ℝ] E, ‖M‖ ≤ 1 ∧ ‖M b - b‖ ≤ 0 ∧
      gaussLeak σ (τ / Real.sqrt n) ‖M a‖ = Real.log (1 + n * (σ ^ 2 * ⟪a, b⟫ ^ 2 / τ ^ 2)) / 2 := by
  obtain ⟨M, hM, hd, hl⟩ := mi_attained σ (τ / Real.sqrt n) ha hb le_rfl zero_le_one
  refine ⟨M, hM, hd, ?_⟩
  rw [hl, abs_of_nonneg hc, frontierF_zero hc, gaussLeak_releases σ τ _ hn]

end Achiever

end CT.Releases
