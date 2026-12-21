/-
  Explicit counterexamples (framework document Section 5, H1, and Section 6.2 "falsification priority").

  1. `overlap_but_feasible` (linear class): in ℝ², A_S spans e₁ = (1,0) and A_U spans (1,1). The influence
     directions are NOT orthogonal (inner product 1, κ_loc = cos 45° > 0), yet a linear mechanism with perfect
     privacy and exact utility exists. So "κ_loc > 0 ⇒ privacy-utility floor" is false for this class.

  2. `coupled_source_feasible` (unrestricted finite mechanisms): S, U independent fair bits, R trivial,
     X = (U, S xor U). Both S and U act on the second coordinate (generative overlap), and S ⊥ U.
     Perfect privacy and exact utility are achievable (Y = first coordinate of X). So generative coupling
     with S ⊥ U does NOT force a positive floor for unrestricted mechanisms (H1 fails in that class).
-/
import GCProofs.Finite
import GCProofs.Linear

namespace GC.Counterexample

open Finset

/-! ### 1. Linear: non-orthogonal yet feasible -/

/-- e₁ = (1, 0). -/
def eS : Fin 2 → ℝ := ![1, 0]
/-- (1, 1). -/
def eU : Fin 2 → ℝ := ![1, 1]

def AS : ℝ →ₗ[ℝ] (Fin 2 → ℝ) := LinearMap.toSpanSingleton ℝ (Fin 2 → ℝ) eS
def AU : ℝ →ₗ[ℝ] (Fin 2 → ℝ) := LinearMap.toSpanSingleton ℝ (Fin 2 → ℝ) eU

/-- The two influence directions are not orthogonal (generative overlap κ_loc > 0). -/
theorem not_orthogonal : eS ⬝ᵥ eU = 1 := by
  simp [eS, eU, dotProduct, Fin.sum_univ_two]

theorem AU_injective : Function.Injective AU := by
  intro a b h
  have := congrFun h 1
  simpa [AU, eU, LinearMap.toSpanSingleton_apply] using this

theorem ranges_disjoint : Disjoint (LinearMap.range AS) (LinearMap.range AU) := by
  rw [Submodule.disjoint_def]
  rintro w ⟨a, rfl⟩ ⟨b, hb⟩
  have h1 := congrFun hb 1
  have h0 := congrFun hb 0
  simp [AS, AU, eS, eU, LinearMap.toSpanSingleton_apply] at h1 h0
  funext i
  fin_cases i <;> simp [AS, eS, LinearMap.toSpanSingleton_apply] <;> linarith

/-- **Counterexample 1.** Non-orthogonal influence spaces, but a perfectly private, exactly useful linear
    mechanism exists. -/
theorem overlap_but_feasible :
    eS ⬝ᵥ eU ≠ 0 ∧
      ∃ M : (Fin 2 → ℝ) →ₗ[ℝ] ((Fin 2 → ℝ) ⧸ LinearMap.range AS),
        M ∘ₗ AS = 0 ∧ Function.Injective (M ∘ₗ AU) := by
  refine ⟨by rw [not_orthogonal]; norm_num, ?_⟩
  exact (GC.Linear.linear_feasible_iff AS AU).2 ⟨AU_injective, ranges_disjoint⟩

/-! ### 2. Finite: generatively coupled, statistically independent, perfectly anonymisable -/

/-- p(s, u, r, x) = 1/4 if x = (u, s xor u), else 0. S, U fair independent bits; R trivial. -/
noncomputable def coupledSource : Source Bool Bool Unit (Bool × Bool) where
  p s u _ x := if x = (u, xor s u) then 1 / 4 else 0
  nonneg s u r x := by split_ifs <;> norm_num
  total := by
    simp [Fintype.sum_bool, Fintype.sum_prod_type]
    norm_num

/-- Generative overlap: the second coordinate of X depends on S (for fixed U) and on U (for fixed S). -/
theorem second_coordinate_depends_on_both :
    (∀ u, xor true u ≠ xor false u) ∧ (∀ s, xor s true ≠ xor s false) := by
  constructor <;> intro b <;> cases b <;> decide

theorem coupled_utility_from_X : UtilityDeterminedByX coupledSource Prod.fst := by
  intro s u r x hp
  by_contra h
  apply hp
  simp only [coupledSource]
  rw [if_neg]
  rintro rfl
  exact h rfl

theorem coupled_condIndep : CondIndepSU_R coupledSource := by
  intro s u r
  simp [pSUR, pR, pSR, pUR, coupledSource, Fintype.sum_bool, Fintype.sum_prod_type]
  cases s <;> cases u <;> norm_num

/-- **Counterexample 2.** For this generatively coupled source with S ⊥ U, the mechanism Y = X.1 is perfectly
    private and exactly useful. -/
theorem coupled_source_feasible :
    PerfectPrivacy coupledSource (detMech Prod.fst) ∧ ExactUtility coupledSource (detMech Prod.fst) id :=
  det_mechanism_works Prod.fst coupled_utility_from_X coupled_condIndep

end GC.Counterexample
