/-
  Audit: prints the axioms each main theorem depends on. A proof containing `sorry` would list `sorryAx`.
  Expected for every theorem: only [propext, Classical.choice, Quot.sound] (Lean/Mathlib's standard axioms).
-/
import GCProofs.Finite
import GCProofs.Linear
import GCProofs.Counterexample
import GCProofs.Bound
import GCProofs.Frontier
import GCProofs.Subspace
import GCProofs.Noise
import GCProofs.Nonlinear
import GCProofs.Exact
import GCProofs.AllNoise
import GCProofs.Principal

#print axioms GC.feasible_iff
#print axioms GC.feasible_necessary
#print axioms GC.Linear.linear_feasible_iff
#print axioms GC.Linear.impossible_of_shared_direction
#print axioms GC.Counterexample.overlap_but_feasible
#print axioms GC.Counterexample.coupled_source_feasible
#print axioms GC.Bound.coupling_floor
#print axioms GC.Bound.Lstar_bounds
#print axioms GC.Bound.Lstar_zero
#print axioms GC.Bound.Lstar_bounds_unit
#print axioms GC.Frontier.exact_floor
#print axioms GC.Frontier.exact_attained
#print axioms GC.Frontier.Lstar_exact
#print axioms GC.Frontier.frontierF_mono
#print axioms GC.Frontier.subspace_floor
#print axioms GC.Frontier.subspace_floor_at_max
#print axioms GC.Subspace.sub_floor
#print axioms GC.Subspace.LsubStar_bounds
#print axioms GC.Subspace.LsubStar_zero
#print axioms GC.Noise.gaussLeak_mono
#print axioms GC.Noise.mi_floor
#print axioms GC.Noise.mi_attained
#print axioms GC.Noise.mi_floor_pos
#print axioms GC.Noise.mi_sub_floor
#print axioms GC.Nonlinear.slope_floor
#print axioms GC.Nonlinear.mean_slope_floor
#print axioms GC.Nonlinear.info_from_corr
#print axioms GC.Nonlinear.nlLeak_pos
#print axioms GC.Nonlinear.chordal_floor
#print axioms GC.Exact.slope_window
#print axioms GC.Exact.hasDerivAt_scalar
#print axioms GC.Exact.chord_window
#print axioms GC.Exact.cov_floor
#print axioms GC.Exact.moment_ceiling
#print axioms GC.Exact.mechanism_moments
#print axioms GC.Exact.lmmse_value
#print axioms GC.Exact.sandwich_lower
#print axioms GC.Exact.exact_delta_zero
#print axioms GC.Exact.second_moment_window
#print axioms GC.Exact.exact_regime
#print axioms GC.Exact.frontier_matches
#print axioms GC.AllNoise.log_chord
#print axioms GC.AllNoise.geo_floor
#print axioms GC.AllNoise.high_snr
#print axioms GC.AllNoise.coverage
#print axioms GC.AllNoise.exact_all_noise
#print axioms GC.Principal.content_affine
#print axioms GC.Principal.principal_mean
#print axioms GC.Principal.sum_converse
#print axioms GC.Principal.projection_achiever
