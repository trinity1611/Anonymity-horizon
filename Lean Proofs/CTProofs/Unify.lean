/-
  Combined theory, part 2: the coupling floor IS the Law's spectral information.

  The Law (finite-reference law) measures identifiability by the spectral information
      I_n = ½ Σ_j log(1 + n λ_j),
  where λ_j are signal-to-noise eigenvalues of the between-identity covariance against the within-identity
  covariance. The n-release coupling floor has exactly this form with λ_j = σ² cos²θ_j / τ²
  (`floor_is_law`, `combined_floor`). Consequences proved here: monotonicity, the rank-law asymptotics
  I_n = (r/2) log n + O(1), and a population transition from Fano's inequality (cited as a hypothesis).
-/
import CTProofs.Releases

namespace CT.Unify

open GC.Noise GC.Exact CT.Releases

/-- The Law's spectral information I_n = ½ Σ_j log(1 + n λ_j). -/
noncomputable def lawInfo {k : ℕ} (n : ℕ) (lam : Fin k → ℝ) : ℝ := ∑ j, Real.log (1 + n * lam j) / 2

/-- The coupling spectrum λ_j = σ² κ_j² / τ², with κ_j = cos θ_j the principal cosines. -/
noncomputable def couplingSpectrum {k : ℕ} (σ τ : ℝ) (κ : Fin k → ℝ) : Fin k → ℝ :=
  fun j => σ ^ 2 * κ j ^ 2 / τ ^ 2

/-- **Unification identity.** The n-release coupling floor summed over principal directions equals the Law's
    spectral information evaluated at the coupling spectrum. -/
theorem floor_is_law {k : ℕ} (σ τ : ℝ) (κ : Fin k → ℝ) {n : ℕ} (hn : 0 < n) :
    ∑ j, gaussLeak σ (τ / Real.sqrt n) (κ j) = lawInfo n (couplingSpectrum σ τ κ) := by
  unfold lawInfo couplingSpectrum
  exact Finset.sum_congr rfl (fun j _ => gaussLeak_releases σ τ (κ j) hn)

/-- **Combined converse.** Every content-preserving (δ = 0) anonymiser whose per-direction moments satisfy the
    single-release conditions with noise τ²/n leaks at least I_n evaluated at the coupling spectrum. -/
theorem combined_floor {k n : ℕ} {σ τ : ℝ} (hσ : 0 < σ) (hτ : 0 < τ) (hn : 0 < n) (κ C V I : Fin k → ℝ)
    (hκ : ∀ i, 0 ≤ κ i) (hC : ∀ i, κ i * σ ^ 2 ≤ C i) (hV : ∀ i, 0 < V i)
    (hVle : ∀ i, V i ≤ κ i ^ 2 * σ ^ 2 + τ ^ 2 / n) (hlt : ∀ i, C i ^ 2 / V i < σ ^ 2)
    (hI : ∀ i, estInfo (σ ^ 2) (C i) (V i) ≤ I i) :
    lawInfo n (couplingSpectrum σ τ κ) ≤ ∑ i, I i := by
  rw [← floor_is_law σ τ κ hn]
  exact GC.Principal.sum_converse hσ (tau_n_pos hτ hn) κ C V I hκ hC hV
    (fun i => by rw [tau_n_sq τ hn]; exact hVle i) hlt hI

/-! ### Properties of the spectral information -/

/-- More releases never reduce the information. -/
theorem lawInfo_mono_n {k : ℕ} {lam : Fin k → ℝ} (hlam : ∀ j, 0 ≤ lam j) {n m : ℕ} (h : n ≤ m) :
    lawInfo n lam ≤ lawInfo m lam := by
  unfold lawInfo
  apply Finset.sum_le_sum
  intro j _
  have hnm : (n : ℝ) ≤ m := by exact_mod_cast h
  have hn0 : (0 : ℝ) ≤ n := Nat.cast_nonneg n
  have hl := hlam j
  have h0 : 0 < 1 + n * lam j := by nlinarith
  have := Real.log_le_log h0 (by nlinarith : 1 + n * lam j ≤ 1 + m * lam j)
  linarith

/-- Larger signal-to-noise eigenvalues never reduce the information. -/
theorem lawInfo_mono_lam {k : ℕ} {lam mu : Fin k → ℝ} (hlam : ∀ j, 0 ≤ lam j) (h : ∀ j, lam j ≤ mu j) (n : ℕ) :
    lawInfo n lam ≤ lawInfo n mu := by
  unfold lawInfo
  apply Finset.sum_le_sum
  intro j _
  have hn0 : (0 : ℝ) ≤ n := Nat.cast_nonneg n
  have hl := hlam j
  have hj := h j
  have h0 : 0 < 1 + n * lam j := by nlinarith
  have := Real.log_le_log h0 (by nlinarith : 1 + n * lam j ≤ 1 + n * mu j)
  linarith

/-- Stronger coupling gives a larger spectrum: κ ≤ κ' (both ≥ 0) ⇒ λ(κ) ≤ λ(κ'). -/
theorem couplingSpectrum_mono {k : ℕ} (σ τ : ℝ) {κ κ' : Fin k → ℝ} (h0 : ∀ j, 0 ≤ κ j) (h : ∀ j, κ j ≤ κ' j) :
    ∀ j, couplingSpectrum σ τ κ j ≤ couplingSpectrum σ τ κ' j := by
  intro j
  unfold couplingSpectrum
  have hsq : κ j ^ 2 ≤ κ' j ^ 2 := pow_le_pow_left₀ (h0 j) (h j) 2
  have hτ : 0 ≤ τ ^ 2 := sq_nonneg τ
  gcongr

/-- **Rank law.** With r = k directions of non-zero coupling (all λ_j > 0) and n ≥ 1 releases,
      (r/2) log n + ½ Σ log λ_j ≤ I_n ≤ (r/2) log n + ½ Σ log(1 + λ_j),
    so I_n grows like (r/2) log n, with slope set by the number of coupled speaker directions. -/
theorem rank_law_bounds {k : ℕ} {lam : Fin k → ℝ} (hlam : ∀ j, 0 < lam j) {n : ℕ} (hn : 1 ≤ n) :
    (k : ℝ) / 2 * Real.log n + ∑ j, Real.log (lam j) / 2 ≤ lawInfo n lam ∧
      lawInfo n lam ≤ (k : ℝ) / 2 * Real.log n + ∑ j, Real.log (1 + lam j) / 2 := by
  have hn' : (1 : ℝ) ≤ n := by exact_mod_cast hn
  have hn0 : (0 : ℝ) < n := by linarith
  have key : ∀ j, Real.log n / 2 + Real.log (lam j) / 2 ≤ Real.log (1 + n * lam j) / 2 ∧
      Real.log (1 + n * lam j) / 2 ≤ Real.log n / 2 + Real.log (1 + lam j) / 2 := by
    intro j
    have hl := hlam j
    have hnl : 0 < n * lam j := mul_pos hn0 hl
    constructor
    · have e : Real.log n + Real.log (lam j) = Real.log (n * lam j) := (Real.log_mul hn0.ne' hl.ne').symm
      have := Real.log_le_log hnl (by linarith : n * lam j ≤ 1 + n * lam j)
      linarith
    · have e : Real.log n + Real.log (1 + lam j) = Real.log (n * (1 + lam j)) :=
        (Real.log_mul hn0.ne' (by linarith)).symm
      have := Real.log_le_log (by linarith) (by nlinarith : 1 + n * lam j ≤ n * (1 + lam j))
      linarith
  have hk : (k : ℝ) / 2 * Real.log n = ∑ _j : Fin k, Real.log n / 2 := by
    rw [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
    ring
  unfold lawInfo
  constructor
  · rw [hk, ← Finset.sum_add_distrib]
    exact Finset.sum_le_sum (fun j _ => (key j).1)
  · rw [hk, ← Finset.sum_add_distrib]
    exact Finset.sum_le_sum (fun j _ => (key j).2)

/-! ### Population transition (Fano's inequality is cited, as a hypothesis) -/

/-- **Transition bound.** If identification success p among N candidates obeys Fano's inequality
    p ≤ (I + log 2)/log N (cited), then any population N ≥ exp((I + log 2)/ε) keeps success at most ε. -/
theorem transition {p I N ε : ℝ} (hε : 0 < ε) (hI : 0 ≤ I) (hN : Real.exp ((I + Real.log 2) / ε) ≤ N)
    (hfano : p ≤ (I + Real.log 2) / Real.log N) : p ≤ ε := by
  have hl2 : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hpos : 0 < (I + Real.log 2) / ε := div_pos (by linarith) hε
  have hlog : (I + Real.log 2) / ε ≤ Real.log N := by
    have := Real.log_le_log (Real.exp_pos _) hN
    rwa [Real.log_exp] at this
  have hlogpos : 0 < Real.log N := lt_of_lt_of_le hpos hlog
  have hlog' : I + Real.log 2 ≤ ε * Real.log N := by
    rw [div_le_iff₀ hε] at hlog
    linarith [mul_comm (Real.log N) ε]
  calc p ≤ (I + Real.log 2) / Real.log N := hfano
    _ ≤ ε := by rw [div_le_iff₀ hlogpos]; exact hlog'

/-- **Combined transition for the optimal anonymiser.** The theory-optimal anonymiser leaks exactly the coupling
    floor I_n (achiever, Releases.achiever_n). With Fano's inequality (cited), a population of size
    N ≥ exp((I_n + log 2)/ε) keeps identification success at most ε. -/
theorem combined_transition {k n : ℕ} {σ τ p N ε : ℝ} (κ : Fin k → ℝ) (hε : 0 < ε)
    (hI : 0 ≤ lawInfo n (couplingSpectrum σ τ κ))
    (hN : Real.exp ((lawInfo n (couplingSpectrum σ τ κ) + Real.log 2) / ε) ≤ N)
    (hfano : p ≤ (lawInfo n (couplingSpectrum σ τ κ) + Real.log 2) / Real.log N) : p ≤ ε :=
  transition hε hI hN hfano

/-- The coupling spectrum is non-negative, hence so is I_n. -/
theorem lawInfo_coupling_nonneg {k : ℕ} (σ τ : ℝ) (κ : Fin k → ℝ) (n : ℕ) :
    0 ≤ lawInfo n (couplingSpectrum σ τ κ) := by
  unfold lawInfo couplingSpectrum
  apply Finset.sum_nonneg
  intro j _
  have hn0 : (0 : ℝ) ≤ n := Nat.cast_nonneg n
  have h1 : 0 ≤ σ ^ 2 * κ j ^ 2 / τ ^ 2 := by positivity
  have : 0 ≤ Real.log (1 + n * (σ ^ 2 * κ j ^ 2 / τ ^ 2)) := Real.log_nonneg (by nlinarith)
  linarith

end CT.Unify
