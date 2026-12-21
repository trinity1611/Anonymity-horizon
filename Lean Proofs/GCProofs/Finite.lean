/-
  Finite-alphabet feasibility of perfect anonymisation (framework document, Sections 2-4, Theorem 3.3).

  Setting. Finite alphabets for the speaker S, utility U, attacker side information R, observation X and
  output Y. A source is a joint probability mass function p(s,u,r,x). A mechanism is a Markov kernel
  k(y | x): it sees ONLY X (it cannot read S, U or R). The induced joint law is p(s,u,r,x) * k(x,y).

  Definitions (all on probabilities, so zero-probability strata need no special treatment):
    PerfectPrivacy      S ⊥ Y | R, written  P(s,r,y) P(r) = P(s,r) P(r,y)   (equivalent to I(S;Y|R) = 0)
    ExactUtility q      q(Y) = U almost surely
    UtilityDeterminedByX f   f(X) = U almost surely
    CondIndepSU_R       S ⊥ U | R,  P(s,u,r) P(r) = P(s,r) P(u,r)            (equivalent to I(S;U|R) = 0)

  Main result (`feasible_iff`): an unrestricted stochastic mechanism achieving perfect privacy AND exact utility
  exists  ⇔  U is a function of X almost surely  AND  S ⊥ U | R.
  The source's generative structure enters only through "is U recoverable from X". In particular
  generative coupling cannot create an obstruction for unrestricted mechanisms at zero utility distortion
  (see `GC.Counterexample` for an explicit coupled source where perfect anonymisation is feasible).
-/
import Mathlib

open Finset

namespace GC

/-- Joint law of (S, U, R, X) on finite alphabets. -/
structure Source (S U R X : Type*) [Fintype S] [Fintype U] [Fintype R] [Fintype X] where
  p : S → U → R → X → ℝ
  nonneg : ∀ s u r x, 0 ≤ p s u r x
  total : ∑ s, ∑ u, ∑ r, ∑ x, p s u r x = 1

/-- A mechanism: a Markov kernel k(y | x) from the observation X only. -/
structure Mechanism (X Y : Type*) [Fintype X] [Fintype Y] where
  k : X → Y → ℝ
  nonneg : ∀ x y, 0 ≤ k x y
  total : ∀ x, ∑ y, k x y = 1

variable {S U R X Y : Type*} [Fintype S] [Fintype U] [Fintype R] [Fintype X] [Fintype Y]
variable (P : Source S U R X) (T : Mechanism X Y)

/-- P(S = s, R = r). -/
def pSR (s : S) (r : R) : ℝ := ∑ u, ∑ x, P.p s u r x
/-- P(R = r). -/
def pR (r : R) : ℝ := ∑ s, pSR P s r
/-- P(S = s, U = u, R = r). -/
def pSUR (s : S) (u : U) (r : R) : ℝ := ∑ x, P.p s u r x
/-- P(U = u, R = r). -/
def pUR (u : U) (r : R) : ℝ := ∑ s, pSUR P s u r
/-- P(S = s, R = r, Y = y) under the mechanism. -/
def pSRY (s : S) (r : R) (y : Y) : ℝ := ∑ u, ∑ x, P.p s u r x * T.k x y
/-- P(R = r, Y = y) under the mechanism. -/
def pRY (r : R) (y : Y) : ℝ := ∑ s, pSRY P T s r y

/-- Perfect privacy relative to R:  S ⊥ Y | R. -/
def PerfectPrivacy : Prop := ∀ s r y, pSRY P T s r y * pR P r = pSR P s r * pRY P T r y

/-- Exact utility: a decoder q with q(Y) = U almost surely. -/
def ExactUtility (q : Y → U) : Prop := ∀ s u r x y, P.p s u r x * T.k x y ≠ 0 → q y = u

/-- U is (almost surely) a function f of the observation X. -/
def UtilityDeterminedByX (f : X → U) : Prop := ∀ s u r x, P.p s u r x ≠ 0 → f x = u

/-- Statistical independence of S and U given R (statistical coupling κ_stat = 0). -/
def CondIndepSU_R : Prop := ∀ s u r, pSUR P s u r * pR P r = pSR P s r * pUR P u r

/-- The deterministic mechanism Y = f(X). -/
def detMech [DecidableEq U] (f : X → U) : Mechanism X U where
  k x y := if f x = y then 1 else 0
  nonneg x y := by split_ifs <;> norm_num
  total x := by simp

section necessity

variable {P T}

/-- Every x carries some output of positive probability. -/
lemma exists_pos_output (x : X) : ∃ y, T.k x y ≠ 0 := by
  by_contra h
  simp only [not_exists, ne_eq, not_not] at h
  have h1 := T.total x
  simp [h] at h1

/-- Exact utility forces U to be a function of X (whatever the mechanism). -/
theorem utility_forces_function (q : Y → U) (hU : ExactUtility P T q) :
    ∃ f : X → U, UtilityDeterminedByX P f := by
  choose y hy using fun x => exists_pos_output (T := T) x
  exact ⟨fun x => q (y x), fun s u r x hp => hU s u r x (y x) (mul_ne_zero hp (hy x))⟩

/-- Under exact utility, P(S=s, U=u, R=r) is the Y-probability of the decoded event {q(Y) = u}. -/
lemma pSUR_eq_decoded [DecidableEq U] (q : Y → U) (hU : ExactUtility P T q) (s : S) (u : U) (r : R) :
    pSUR P s u r = ∑ y, (if q y = u then (1 : ℝ) else 0) * pSRY P T s r y := by
  have key : ∀ y u' x, (if q y = u then (1 : ℝ) else 0) * (P.p s u' r x * T.k x y)
      = (if u' = u then (1 : ℝ) else 0) * (P.p s u' r x * T.k x y) := by
    intro y u' x
    by_cases ha : P.p s u' r x * T.k x y = 0
    · simp [ha]
    · rw [hU s u' r x y ha]
  calc pSUR P s u r
      = ∑ u', ∑ x, ∑ y, (if u' = u then (1 : ℝ) else 0) * (P.p s u' r x * T.k x y) := by
        symm
        rw [Finset.sum_eq_single u]
        · simp only [pSUR]
          refine Finset.sum_congr rfl fun x _ => ?_
          rw [← Finset.mul_sum, ← Finset.mul_sum, T.total x]
          simp
        · intro b _ hb
          simp [hb]
        · intro h
          exact absurd (Finset.mem_univ u) h
    _ = ∑ u', ∑ y, ∑ x, (if u' = u then (1 : ℝ) else 0) * (P.p s u' r x * T.k x y) :=
        Finset.sum_congr rfl fun _ _ => Finset.sum_comm
    _ = ∑ y, ∑ u', ∑ x, (if u' = u then (1 : ℝ) else 0) * (P.p s u' r x * T.k x y) :=
        Finset.sum_comm
    _ = ∑ y, ∑ u', ∑ x, (if q y = u then (1 : ℝ) else 0) * (P.p s u' r x * T.k x y) :=
        Finset.sum_congr rfl fun y _ => Finset.sum_congr rfl fun u' _ =>
          Finset.sum_congr rfl fun x _ => (key y u' x).symm
    _ = ∑ y, (if q y = u then (1 : ℝ) else 0) * pSRY P T s r y := by
        simp only [pSRY, Finset.mul_sum]

lemma pUR_eq_decoded [DecidableEq U] (q : Y → U) (hU : ExactUtility P T q) (u : U) (r : R) :
    pUR P u r = ∑ y, (if q y = u then (1 : ℝ) else 0) * pRY P T r y := by
  simp only [pUR, pRY, Finset.mul_sum]
  rw [Finset.sum_comm]
  exact Finset.sum_congr rfl fun s _ => pSUR_eq_decoded q hU s u r

/-- Perfect privacy plus exact utility force S ⊥ U | R (a data-processing argument, done exactly). -/
theorem privacy_utility_force_condIndep [DecidableEq U] (q : Y → U)
    (hP : PerfectPrivacy P T) (hU : ExactUtility P T q) : CondIndepSU_R P := by
  intro s u r
  rw [pSUR_eq_decoded q hU s u r, pUR_eq_decoded q hU u r, Finset.sum_mul, Finset.mul_sum]
  refine Finset.sum_congr rfl fun y _ => ?_
  rw [mul_assoc, hP s r y]
  ring

end necessity

section sufficiency

variable {P}

lemma pSRY_det [DecidableEq U] (f : X → U) (hf : UtilityDeterminedByX P f) (s : S) (r : R) (y : U) :
    pSRY P (detMech f) s r y = pSUR P s y r := by
  have key : ∀ u x, P.p s u r x * (detMech f).k x y = (if u = y then (1 : ℝ) else 0) * P.p s u r x := by
    intro u x
    by_cases hp : P.p s u r x = 0
    · simp [hp]
    · simp [detMech, hf s u r x hp]
  simp only [pSRY, key, ← Finset.mul_sum]
  simp [pSUR]

lemma pRY_det [DecidableEq U] (f : X → U) (hf : UtilityDeterminedByX P f) (r : R) (y : U) :
    pRY P (detMech f) r y = pUR P y r := by
  simp only [pRY, pUR, pSRY_det f hf]

/-- If U = f(X) a.s. and S ⊥ U | R, the mechanism Y = f(X) is perfectly private and exactly useful. -/
theorem det_mechanism_works [DecidableEq U] (f : X → U) (hf : UtilityDeterminedByX P f)
    (hci : CondIndepSU_R P) : PerfectPrivacy P (detMech f) ∧ ExactUtility P (detMech f) id := by
  constructor
  · intro s r y
    rw [pSRY_det f hf, pRY_det f hf]
    exact hci s y r
  · intro s u r x y h
    have hp : P.p s u r x ≠ 0 := left_ne_zero_of_mul h
    have hk : (detMech f).k x y ≠ 0 := right_ne_zero_of_mul h
    have hxy : f x = y := by
      by_contra hne
      exact hk (by simp [detMech, hne])
    simpa [hxy] using hf s u r x hp

end sufficiency

/-- **Feasibility criterion (unrestricted mechanisms, finite alphabets).**
    A mechanism achieving perfect privacy and exact utility exists iff U is a function of X a.s. and S ⊥ U | R.
    (Necessity holds for an output alphabet of any size; sufficiency uses Y = U.) -/
theorem feasible_iff [DecidableEq U] :
    (∃ (T : Mechanism X U) (q : U → U), PerfectPrivacy P T ∧ ExactUtility P T q) ↔
      (∃ f : X → U, UtilityDeterminedByX P f) ∧ CondIndepSU_R P := by
  constructor
  · rintro ⟨T, q, hP, hU⟩
    exact ⟨utility_forces_function q hU, privacy_utility_force_condIndep q hP hU⟩
  · rintro ⟨⟨f, hf⟩, hci⟩
    exact ⟨detMech f, id, det_mechanism_works f hf hci⟩

/-- Necessity for an arbitrary finite output alphabet Y. -/
theorem feasible_necessary [DecidableEq U] (T : Mechanism X Y) (q : Y → U)
    (hP : PerfectPrivacy P T) (hU : ExactUtility P T q) :
    (∃ f : X → U, UtilityDeterminedByX P f) ∧ CondIndepSU_R P :=
  ⟨utility_forces_function q hU, privacy_utility_force_condIndep q hP hU⟩

end GC
