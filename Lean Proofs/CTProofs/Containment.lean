/-
  Combined theory, part 3: the three regimes.

  (1) Unrestricted mechanisms (Containment): zero leakage with some content kept is possible exactly when the
      content directions are NOT contained in the identity directions (`containment_iff`). Partial overlap is
      irrelevant.
  (2) Non-amplifying mechanisms (Geometric coupling): partial overlap DOES matter. Any non-expansive map that keeps
      the content direction within δ leaks at least |κ| − √(2δ) of the speaker direction (`coupling_floor`), so
      at δ = 0 the leak is at least the coupling (`regime_gap`).
  (3) Attacker scale (Law): the leak becomes identifiability through I_n (CTProofs/Unify.lean).
-/
import CTProofs.Unify

open scoped RealInnerProductSpace

namespace CT.Containment

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E] [CompleteSpace E]

/-- **Containment theorem (unrestricted linear class).** For a closed identity subspace P and a content subspace
    U, some continuous linear map kills every identity direction yet keeps some content direction **iff** U is not
    contained in P. -/
theorem containment_iff (P U : Submodule ℝ E) [P.HasOrthogonalProjection] :
    (∃ M : E →L[ℝ] E, (∀ p ∈ P, M p = 0) ∧ ∃ u ∈ U, M u ≠ 0) ↔ ¬ U ≤ P := by
  constructor
  · rintro ⟨M, hP, u, hu, hMu⟩ hUP
    exact hMu (hP u (hUP hu))
  · intro hUP
    obtain ⟨u, hu, huP⟩ := Set.not_subset.mp hUP
    refine ⟨Pᗮ.starProjection, ?_, u, hu, ?_⟩
    · intro p hp
      rw [Submodule.starProjection_orthogonal_val, (Submodule.starProjection_eq_self_iff).mpr hp, sub_self]
    · intro h0
      rw [Submodule.starProjection_orthogonal_val, sub_eq_zero] at h0
      exact huP ((Submodule.starProjection_eq_self_iff).mp h0.symm)

/-- **Regime gap.** Two results side by side for the same geometry:
    (a) if the content direction b is not in the identity subspace P, an unrestricted linear map removes all of P
        and keeps b (Containment: zero leakage is possible);
    (b) yet every non-expansive map that keeps b exactly (δ = 0) still passes at least |⟨a, b⟫| of any speaker
        direction a (Geometric coupling: the floor is the coupling).
    So restricting the mechanism class turns "only containment matters" into "any overlap matters". -/
theorem regime_gap (P : Submodule ℝ E) [P.HasOrthogonalProjection] {a b : E} (hb : ‖b‖ = 1) (hbP : b ∉ P) :
    (∃ M : E →L[ℝ] E, (∀ p ∈ P, M p = 0) ∧ M b ≠ 0) ∧
      ∀ M : E →L[ℝ] E, ‖M‖ ≤ 1 → M b = b → |⟪a, b⟫| ≤ ‖M a‖ := by
  refine ⟨?_, ?_⟩
  · have hU : ¬ (Submodule.span ℝ {b}) ≤ P := by
      intro h
      exact hbP (h (Submodule.mem_span_singleton_self b))
    obtain ⟨M, hP, u, hu, hMu⟩ := (containment_iff P (Submodule.span ℝ {b})).mpr hU
    obtain ⟨c, rfl⟩ := Submodule.mem_span_singleton.mp hu
    refine ⟨M, hP, ?_⟩
    intro hb0
    apply hMu
    rw [map_smul, hb0, smul_zero]
  · intro M hM hMb
    have h := GC.Bound.coupling_floor M hM a hb (δ := 0) (by rw [hMb, sub_self, norm_zero])
    simpa using h

end CT.Containment
