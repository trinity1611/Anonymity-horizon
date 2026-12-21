/-
  Closing the low-noise gap: the nonlinear stochastic frontier is EXACT at EVERY noise level when δ is small
  (see ALL_NOISE.md).

  Second estimator (high signal-to-noise). Write T = f_U(S), which is strictly increasing in S because f′ ≥ ℓ > 0,
  so I(S; Z | U) = I(T; Z | U). Change of variables gives h(T | U) = h(S) + E log f′.
  The best linear estimate of T − E[T | U] from Z − E[Z | U] gives
      I(S; Y | U) ≥ ½ log(σ² G² (1/N + 1/V)) =: entInfo,
  where G² = exp(2 E log f′), N = E W² ≤ τ², and V = E Var(f_U(S) | U) ≤ σ² E f′² (Gaussian Poincaré).
  CITED: change of variables for differential entropy, the max-entropy bound, and Gaussian Poincaré.

  Machine-checked here:
    `log_chord`      log x ≥ log ℓ + (x − ℓ)/h on [ℓ, h]
    `geo_floor`      for any law of f′ ∈ [ℓ, h]: exp(2 E log f′) ≥ ℓ² (1 + 2 (E f′ − ℓ)/h)
    `high_snr_alg`, `high_snr`
                     if h (h + ℓ) τ² ≤ 2 ℓ⁴ σ² then entInfo ≥ ½ log(1 + σ² ℓ²/τ²)
    `coverage`       if h (h² − ℓ²) ≤ 4 ℓ³ (small δ), EVERY noise level is in the moderate regime of
                     `GC.Exact.exact_regime` or in the high-SNR regime above
    `exact_all_noise`
                     hence, for small δ, every mechanism of the class has I(S; Y | U) ≥ ½ log(1 + σ² ℓ²/τ²),
                     the linear frontier, at all noise levels
-/
import GCProofs.Exact

open scoped RealInnerProductSpace
open MeasureTheory

namespace GC.AllNoise

open GC.Noise GC.Exact

lemma log_chord {ℓ h x : ℝ} (hℓ : 0 < ℓ) (hx1 : ℓ ≤ x) (hx2 : x ≤ h) :
    Real.log ℓ + (x - ℓ) / h ≤ Real.log x := by
  have hx : 0 < x := lt_of_lt_of_le hℓ hx1
  have hh : 0 < h := lt_of_lt_of_le hx hx2
  have h1 := Real.one_sub_inv_le_log_of_pos (div_pos hx hℓ)
  rw [Real.log_div hx.ne' hℓ.ne', inv_div] at h1
  have h2 : (x - ℓ) / h ≤ 1 - ℓ / x := by
    have e : 1 - ℓ / x = (x - ℓ) / x := by field_simp
    rw [e]
    exact div_le_div_of_nonneg_left (by linarith) hx hx2
  linarith

/-- **Geometric-mean floor.** -/
theorem geo_floor {Ω : Type*} [MeasurableSpace Ω] (ν : Measure Ω) [IsProbabilityMeasure ν] {g : Ω → ℝ}
    {ℓ h : ℝ} (hℓ : 0 < ℓ) (hh : 0 < h) (hlo : ∀ ω, ℓ ≤ g ω) (hhi : ∀ ω, g ω ≤ h) (hg : Integrable g ν)
    (hlg : Integrable (fun ω => Real.log (g ω)) ν) :
    ℓ ^ 2 * (1 + 2 * ((∫ ω, g ω ∂ν) - ℓ) / h) ≤ Real.exp (2 * ∫ ω, Real.log (g ω) ∂ν) := by
  have hint : Integrable (fun ω => Real.log ℓ + (g ω - ℓ) / h) ν :=
    (integrable_const _).add ((hg.sub (integrable_const _)).div_const _)
  have hmono := integral_mono hint hlg (fun ω => log_chord hℓ (hlo ω) (hhi ω))
  have e : ∫ ω, (Real.log ℓ + (g ω - ℓ) / h) ∂ν = Real.log ℓ + ((∫ ω, g ω ∂ν) - ℓ) / h := by
    have i1 : Integrable (fun ω => g ω - ℓ) ν := hg.sub (integrable_const _)
    have i2 : Integrable (fun ω => (g ω - ℓ) / h) ν := i1.div_const _
    rw [integral_add (integrable_const _) i2, integral_const, integral_div, integral_sub hg (integrable_const _),
      integral_const]
    simp
  rw [e] at hmono
  set d := (∫ ω, g ω ∂ν) - ℓ
  have h1 : Real.exp (2 * Real.log ℓ + 2 * d / h) ≤ Real.exp (2 * ∫ ω, Real.log (g ω) ∂ν) := by
    apply Real.exp_le_exp.2
    have : 2 * d / h = 2 * (d / h) := by ring
    rw [this]; linarith
  have h2 : Real.exp (2 * Real.log ℓ + 2 * d / h) = ℓ ^ 2 * Real.exp (2 * d / h) := by
    rw [Real.exp_add, two_mul, Real.exp_add, Real.exp_log hℓ]; ring
  have h3 : 1 + 2 * d / h ≤ Real.exp (2 * d / h) := by
    have := Real.add_one_le_exp (2 * d / h); linarith
  rw [h2] at h1
  calc ℓ ^ 2 * (1 + 2 * d / h) ≤ ℓ ^ 2 * Real.exp (2 * d / h) :=
        mul_le_mul_of_nonneg_left h3 (sq_nonneg ℓ)
    _ ≤ _ := h1

/-- Algebraic core of the high-SNR regime (K = σ²/τ²). -/
lemma high_snr_alg {ℓ h d K Q G2 : ℝ} (hℓ : 0 < ℓ) (hℓh : ℓ ≤ h) (hd : 0 ≤ d) (hK0 : 0 ≤ K)
    (hG : ℓ ^ 2 * (1 + 2 * d / h) ≤ G2) (hQ0 : 0 < Q) (hQ : Q ≤ ℓ ^ 2 + (h + ℓ) * d)
    (hK : h * (h + ℓ) ≤ 2 * ℓ ^ 4 * K) :
    ℓ ^ 2 * K + 1 ≤ G2 * (K + 1 / Q) := by
  have hh : 0 < h := lt_of_lt_of_le hℓ hℓh
  set P := ℓ ^ 2 + (h + ℓ) * d with hP
  have hP0 : 0 < P := lt_of_lt_of_le hQ0 hQ
  have hPl : ℓ ^ 2 ≤ P := by rw [hP]; nlinarith
  have hinv : 1 / P ≤ 1 / Q := one_div_le_one_div_of_le hQ0 hQ
  -- key: ℓ²(1 + 2d/h)(K + 1/P) ≥ ℓ²K + 1
  have key : ℓ ^ 2 * K + 1 ≤ ℓ ^ 2 * (1 + 2 * d / h) * (K + 1 / P) := by
    have e : ℓ ^ 2 * (1 + 2 * d / h) * (K + 1 / P) - (ℓ ^ 2 * K + 1) =
        d * (2 * ℓ ^ 2 * K * P + 2 * ℓ ^ 2 - h * (h + ℓ)) / (h * P) := by
      rw [hP]; field_simp; ring
    have hnum : 0 ≤ 2 * ℓ ^ 2 * K * P + 2 * ℓ ^ 2 - h * (h + ℓ) := by
      have : 2 * ℓ ^ 4 * K ≤ 2 * ℓ ^ 2 * K * P := by
        have := mul_le_mul_of_nonneg_left hPl (by positivity : 0 ≤ 2 * ℓ ^ 2 * K)
        nlinarith
      nlinarith [sq_nonneg ℓ]
    have : 0 ≤ d * (2 * ℓ ^ 2 * K * P + 2 * ℓ ^ 2 - h * (h + ℓ)) / (h * P) :=
      div_nonneg (mul_nonneg hd hnum) (by positivity)
    linarith
  have hG0 : 0 ≤ ℓ ^ 2 * (1 + 2 * d / h) := by positivity
  calc ℓ ^ 2 * K + 1 ≤ ℓ ^ 2 * (1 + 2 * d / h) * (K + 1 / P) := key
    _ ≤ ℓ ^ 2 * (1 + 2 * d / h) * (K + 1 / Q) := mul_le_mul_of_nonneg_left (by linarith) hG0
    _ ≤ G2 * (K + 1 / Q) := mul_le_mul_of_nonneg_right hG (by positivity)

/-- Information bound produced by the (cited) entropy route. -/
noncomputable def entInfo (σ G2 N V : ℝ) : ℝ := Real.log (σ ^ 2 * G2 * (1 / N + 1 / V)) / 2

/-- **High-SNR regime.** -/
theorem high_snr {σ τ ℓ h d G2 Q N V : ℝ} (hσ : 0 < σ) (hτ : 0 < τ) (hℓ : 0 < ℓ) (hℓh : ℓ ≤ h)
    (hd : 0 ≤ d) (hG : ℓ ^ 2 * (1 + 2 * d / h) ≤ G2) (hQ0 : 0 < Q) (hQ : Q ≤ ℓ ^ 2 + (h + ℓ) * d)
    (hN0 : 0 < N) (hN : N ≤ τ ^ 2) (hV0 : 0 < V) (hV : V ≤ σ ^ 2 * Q)
    (hK : h * (h + ℓ) * τ ^ 2 ≤ 2 * ℓ ^ 4 * σ ^ 2) :
    gaussLeak σ τ ℓ ≤ entInfo σ G2 N V := by
  have hh : 0 < h := lt_of_lt_of_le hℓ hℓh
  have hτ2 : 0 < τ ^ 2 := by positivity
  set K := σ ^ 2 / τ ^ 2 with hKdef
  have hK0 : 0 ≤ K := by positivity
  have hK' : h * (h + ℓ) ≤ 2 * ℓ ^ 4 * K := by
    rw [hKdef, ← mul_div_assoc, le_div_iff₀ hτ2]; linarith
  have halg := high_snr_alg hℓ hℓh hd hK0 hG hQ0 hQ hK'
  have hG0 : 0 < G2 := lt_of_lt_of_le (by positivity) hG
  have h1 : K ≤ σ ^ 2 * (1 / N) := by
    rw [hKdef, mul_one_div]; exact div_le_div_of_nonneg_left (by positivity) hN0 hN
  have h2 : 1 / Q ≤ σ ^ 2 * (1 / V) := by
    rw [mul_one_div, one_div_le (by positivity) (by positivity)]
    rw [div_div_eq_mul_div, one_mul]
    rw [div_le_iff₀ (by positivity)]
    nlinarith
  have hrhs : G2 * (K + 1 / Q) ≤ σ ^ 2 * G2 * (1 / N + 1 / V) := by
    have := mul_le_mul_of_nonneg_left (add_le_add h1 h2) hG0.le
    nlinarith
  unfold gaussLeak entInfo
  apply div_le_div_of_nonneg_right _ (by norm_num)
  apply Real.log_le_log (by positivity)
  have e : 1 + σ ^ 2 * ℓ ^ 2 / τ ^ 2 = ℓ ^ 2 * K + 1 := by rw [hKdef]; ring
  rw [e]
  linarith

/-- **Coverage.** For small δ (h (h² − ℓ²) ≤ 4 ℓ³) every noise level is in one of the two exact regimes. -/
theorem coverage {σ τ ℓ h : ℝ} (hσ : 0 < σ) (hℓ : 0 < ℓ) (hℓh : ℓ ≤ h)
    (hsmall : h * (h ^ 2 - ℓ ^ 2) ≤ 4 * ℓ ^ 3) :
    σ ^ 2 * ℓ * (h - ℓ) ≤ 2 * τ ^ 2 ∨ h * (h + ℓ) * τ ^ 2 ≤ 2 * ℓ ^ 4 * σ ^ 2 := by
  by_cases hA : σ ^ 2 * ℓ * (h - ℓ) ≤ 2 * τ ^ 2
  · exact Or.inl hA
  · right
    push Not at hA
    have hh : 0 < h := lt_of_lt_of_le hℓ hℓh
    have hhh : 0 ≤ h * (h + ℓ) := by positivity
    have h1 := mul_le_mul_of_nonneg_left hA.le hhh
    have h2 := mul_le_mul_of_nonneg_left hsmall (by positivity : 0 ≤ σ ^ 2 * ℓ)
    nlinarith

/-- **Exact frontier at every noise level for small δ.** Two cited estimation routes, each giving a lower bound on
    the information I of an arbitrary mechanism of the class; together they give I ≥ ½ log(1 + σ² ℓ²/τ²). -/
theorem exact_all_noise {σ τ ℓ h m Q C V1 G2 N V2 I : ℝ} (hσ : 0 < σ) (hτ : 0 < τ) (hℓ : 0 < ℓ)
    (hm1 : ℓ ≤ m) (hm2 : m ≤ h) (hQ : Q ≤ (ℓ + h) * m - ℓ * h) (hQ0 : 0 < Q)
    (hsmall : h * (h ^ 2 - ℓ ^ 2) ≤ 4 * ℓ ^ 3)
    -- route 1: estimator (Stein + Poincaré + estimation bound, cited)
    (hC : C = σ ^ 2 * m) (hV1 : 0 < V1) (hV1le : V1 ≤ σ ^ 2 * Q + τ ^ 2) (hlt : C ^ 2 / V1 < σ ^ 2)
    (hI1 : estInfo (σ ^ 2) C V1 ≤ I)
    -- route 2: entropy (change of variables + Poincaré + estimation bound, cited)
    (hG : ℓ ^ 2 * (1 + 2 * (m - ℓ) / h) ≤ G2) (hN0 : 0 < N) (hN : N ≤ τ ^ 2) (hV2 : 0 < V2)
    (hV2le : V2 ≤ σ ^ 2 * Q) (hI2 : entInfo σ G2 N V2 ≤ I) :
    gaussLeak σ τ ℓ ≤ I := by
  have hℓh : ℓ ≤ h := hm1.trans hm2
  rcases coverage (τ := τ) hσ hℓ hℓh hsmall with hc | hc
  · exact (exact_regime hσ hτ hℓ.le hm1 hm2 hQ hC hV1 hV1le hc hlt).trans hI1
  · have hQ' : Q ≤ ℓ ^ 2 + (h + ℓ) * (m - ℓ) := by nlinarith
    exact (high_snr hσ hτ hℓ hℓh (by linarith) hG hQ0 hQ' hN0 hN hV2 hV2le hc).trans hI2

end GC.AllNoise
