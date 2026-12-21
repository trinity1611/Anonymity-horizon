import CTProofs
open Lean Meta Elab Command

partial def depClosure (env : Environment) (todo : List Name) (seen : Std.HashSet Name) : Std.HashSet Name :=
  match todo with
  | [] => seen
  | n :: rest =>
    if seen.contains n then depClosure env rest seen else
    let seen := seen.insert n
    match env.find? n with
    | none => depClosure env rest seen
    | some ci =>
      let refs := ci.type.getUsedConstants.toList ++ (match ci.value? (allowOpaque := true) with | some v => v.getUsedConstants.toList | none => [])
      depClosure env (refs ++ rest) seen

def roots : List Name := [`GC.Exact.slope_window, `GC.Exact.chord_window, `GC.Exact.mechanism_moments, `GC.Exact.lmmse_value, `GC.Exact.sandwich_lower, `GC.Exact.exact_delta_zero, `GC.Exact.exact_regime, `GC.AllNoise.exact_all_noise, `GC.Principal.sum_converse, `GC.Principal.projection_achiever, `CT.Releases.avg_noise, `CT.Releases.tau_n_sq, `CT.Releases.gaussLeak_releases,
  `CT.Releases.floor_n_releases, `CT.Releases.sandwich_n_releases, `CT.Releases.exact_regime_n, `CT.Releases.achiever_n,
  `CT.Unify.floor_is_law, `CT.Unify.combined_floor, `CT.Unify.lawInfo_mono_n, `CT.Unify.lawInfo_mono_lam,
  `CT.Unify.couplingSpectrum_mono, `CT.Unify.rank_law_bounds, `CT.Unify.transition, `CT.Unify.combined_transition,
  `CT.Unify.lawInfo_coupling_nonneg, `CT.Containment.containment_iff, `CT.Containment.regime_gap]

#eval show CommandElabM Unit from do
  let env ← getEnv
  let s := depClosure env roots (∅ : Std.HashSet Name)
  for n in (Std.HashSet.toArray s : Array Name) do
    match env.getModuleIdxFor? n with
    | some i =>
      let m := env.header.moduleNames[i.toNat]!
      if (`GCProofs).isPrefixOf m || (`CTProofs).isPrefixOf m then
        let k := match env.find? n with | some (.thmInfo _) => "THM" | some (.defnInfo _) => "DEF" | some (.axiomInfo _) => "AX" | _ => "OTHER"
        IO.println s!"{k} {m} {n}"
    | none => pure ()
