/-
  Linear generative model and linear mechanisms (framework document, Sections 3.5, 6.2, 12).

  Model (noiseless):  X = A_S S + A_U U,  A_S : V_S → W,  A_U : V_U → W  linear (any field K).
  Mechanism class:    deterministic linear maps M : W → Z,  Y = M X = (M A_S) S + (M A_U) U.
  Perfect privacy  is modelled as  M ∘ A_S = 0  (Y carries no S-component). For a deterministic linear
                   mechanism and S, U independent with S spanning V_S, this is equivalent to Y ⊥ S (a nonzero
                   shift M A_S s changes the law of Y); that equivalence is NOT formalised here (stated assumption).
  Exact utility    is modelled as  M ∘ A_U injective  (U is recoverable from Y).

  Main result (`linear_feasible_iff`): such an M exists  ⇔  A_U is injective  AND  range A_S ∩ range A_U = {0}.

  Consequence for the coupling measure κ_loc = ‖Π_S Π_U‖ (cosine of the smallest principal angle): for this
  class the obstruction is κ_loc = 1 (the influence subspaces INTERSECT), not κ_loc > 0. Non-orthogonal but
  transversal subspaces are no obstruction; `GC.Counterexample.overlap_but_feasible` gives an explicit case.
-/
import Mathlib

namespace GC.Linear

variable {K VS VU W : Type*} [Field K] [AddCommGroup VS] [Module K VS] [AddCommGroup VU] [Module K VU]
  [AddCommGroup W] [Module K W]

/-- Necessity: a private and exactly useful linear mechanism forces A_U injective and transversal influence spaces. -/
theorem necessary {Z : Type*} [AddCommGroup Z] [Module K Z] (AS : VS →ₗ[K] W) (AU : VU →ₗ[K] W)
    (M : W →ₗ[K] Z) (hpriv : M ∘ₗ AS = 0) (hutil : Function.Injective (M ∘ₗ AU)) :
    Function.Injective AU ∧ Disjoint (LinearMap.range AS) (LinearMap.range AU) := by
  refine ⟨fun a b h => hutil (by simp [h]), ?_⟩
  rw [Submodule.disjoint_def]
  rintro w ⟨a, rfl⟩ ⟨b, hb⟩
  have hMa : M (AS a) = 0 := by
    simpa using LinearMap.congr_fun hpriv a
  have h1 : (M ∘ₗ AU) b = (M ∘ₗ AU) 0 := by
    simp [hb, hMa]
  have hb0 : b = 0 := hutil h1
  rw [← hb, hb0, map_zero]

/-- Sufficiency: the quotient map W → W ⧸ range A_S is a private and exactly useful mechanism. -/
theorem sufficient (AS : VS →ₗ[K] W) (AU : VU →ₗ[K] W) (hinj : Function.Injective AU)
    (hdis : Disjoint (LinearMap.range AS) (LinearMap.range AU)) :
    (LinearMap.range AS).mkQ ∘ₗ AS = 0 ∧ Function.Injective ((LinearMap.range AS).mkQ ∘ₗ AU) := by
  constructor
  · ext v
    simp
  · rw [← LinearMap.ker_eq_bot, LinearMap.ker_eq_bot']
    intro v hv
    have hmem : AU v ∈ LinearMap.range AS := by
      simpa [Submodule.Quotient.mk_eq_zero] using hv
    have h0 : AU v = 0 := Submodule.disjoint_def.mp hdis _ hmem ⟨v, rfl⟩
    exact hinj (by simpa using h0)

/-- **Linear feasibility criterion.** -/
theorem linear_feasible_iff (AS : VS →ₗ[K] W) (AU : VU →ₗ[K] W) :
    (∃ M : W →ₗ[K] (W ⧸ LinearMap.range AS), M ∘ₗ AS = 0 ∧ Function.Injective (M ∘ₗ AU)) ↔
      Function.Injective AU ∧ Disjoint (LinearMap.range AS) (LinearMap.range AU) := by
  constructor
  · rintro ⟨M, h1, h2⟩
    exact necessary AS AU M h1 h2
  · rintro ⟨h1, h2⟩
    exact ⟨_, sufficient AS AU h1 h2⟩

/-- Impossibility: if the influence spaces share a nonzero vector, NO linear mechanism (into any target)
    is both private and exactly useful. -/
theorem impossible_of_shared_direction {Z : Type*} [AddCommGroup Z] [Module K Z]
    (AS : VS →ₗ[K] W) (AU : VU →ₗ[K] W) (w : W) (hw : w ≠ 0)
    (hS : w ∈ LinearMap.range AS) (hU : w ∈ LinearMap.range AU) (M : W →ₗ[K] Z)
    (hpriv : M ∘ₗ AS = 0) : ¬ Function.Injective (M ∘ₗ AU) := by
  intro hutil
  exact hw (Submodule.disjoint_def.mp (necessary AS AU M hpriv hutil).2 w hS hU)

end GC.Linear
