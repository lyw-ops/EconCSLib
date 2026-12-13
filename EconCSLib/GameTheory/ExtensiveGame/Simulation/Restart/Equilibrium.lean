/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: EconCSLib contributors
-/
module

public import EconCSLib.GameTheory.ExtensiveGame.Simulation.Restart.Assembly

/-!
# Restart.Equilibrium — fresh-restart equilibrium transfer

This implementation module contains the single maintained semantic proof
route from state-law compatibility to expected-utility equality and
deviation-complete designated-continuation Nash equivalence, with explicit
subgame-perfection-on and complete standard-SPE specializations.
Convert the local certificate to state-law compatibility with
`.state` before applying the transfer. The client tests exercise each
certificate at both a single root and a selected family of roots.
-/

@[expose] public section

open MeasureTheory ProbabilityTheory Preorder

namespace ExtensiveGame.ObservedGame

universe uN

variable {N : Type uN}
variable {G : ObservedGame N ℝ}

namespace MeasurableHistoryModel.BoundedPathUtility

variable
  {model : MeasurableHistoryModel G}
  (evaluation : MeasurableHistoryModel.BoundedPathUtility model)

/-- Under state-law compatibility, fresh-restart and absolute-continuation
bounded expected utilities are identical. -/
theorem expectedUtility_eq_continuationExpectedUtility_of_compatible
    {presentation : G.MeasurableKernelPresentation model}
    (profile : presentation.KernelBehavioralProfile)
    (root : CompleteHistory G)
    (hcompatible :
      profile.IsFreshRestartStateCompatibleAt root)
    (i : N) :
    evaluation.expectedUtility profile root i =
      evaluation.continuationExpectedUtility
        profile root i := by
  unfold
    MeasurableKernelPresentation.KernelBehavioralProfile.IsFreshRestartStateCompatibleAt
    MeasurableKernelPresentation.KernelBehavioralProfile.freshRestartStatePathMeasure
      at hcompatible
  unfold
    expectedUtility
    PathUtility.expectedUtility
    continuationExpectedUtility
  rw [hcompatible]

section AtRoot

variable {presentation : G.MeasurableKernelPresentation model}
  (assembly : presentation.ProfileAssembly) (root : CompleteHistory G)
  (profile : assembly.PlayerKernelProfile)
  (hcompatible : assembly.FreshRestartDeviationCompatibleAt root profile)

include hcompatible

private lemma deviation_le_iff (who : N) (strategy : assembly.PlayerStrategy who) :
    evaluation.expectedUtility
        (assembly.toKernelBehavioralProfile (profile.deviate (assembly := assembly) who strategy))
        root who ≤
      evaluation.expectedUtility (assembly.toKernelBehavioralProfile profile) root who ↔
    evaluation.continuationExpectedUtility
        (assembly.toKernelBehavioralProfile (profile.deviate (assembly := assembly) who strategy))
        root who ≤
      evaluation.continuationExpectedUtility
        (assembly.toKernelBehavioralProfile profile) root who := by
  rw [evaluation.expectedUtility_eq_continuationExpectedUtility_of_compatible
        _ root (hcompatible.2 who strategy),
      evaluation.expectedUtility_eq_continuationExpectedUtility_of_compatible
        _ root hcompatible.1]

end AtRoot

/-- If the baseline and every admitted deviation have compatible state laws,
fresh-restart Nash and absolute-prefix continuation Nash are equivalent. -/
theorem isNashAt_iff_isNashAtContinuation_of_compatible
    {presentation : G.MeasurableKernelPresentation model}
    (assembly : presentation.ProfileAssembly)
    (root : CompleteHistory G)
    (profile : assembly.PlayerKernelProfile)
    (hcompatible :
      assembly.FreshRestartDeviationCompatibleAt
        root profile) :
    evaluation.IsNashAt assembly root profile ↔
      evaluation.IsNashAtContinuation
        assembly root profile :=
  forall_congr' fun who => forall_congr' fun strategy =>
    evaluation.deviation_le_iff assembly root profile hcompatible who strategy

/-- Rootwise deviation compatibility transfers all selected-root Nash tests
between fresh and absolute continuation semantics. -/
theorem isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible
    {presentation : G.MeasurableKernelPresentation model}
    (assembly : presentation.ProfileAssembly)
    (roots : CompleteHistory G → Prop)
    (profile : assembly.PlayerKernelProfile)
    (hcompatible :
      assembly.FreshRestartDeviationCompatibleOn
        roots profile) :
    evaluation.IsNashOnFreshRestarts
        assembly roots profile ↔
      evaluation.IsNashOnContinuations
        assembly roots profile := by
  constructor <;>
    intro hnash root hroot
  · exact
      (evaluation.isNashAt_iff_isNashAtContinuation_of_compatible
        assembly root profile
        (hcompatible root hroot)).mp
          (hnash root hroot)
  · exact
      (evaluation.isNashAt_iff_isNashAtContinuation_of_compatible
        assembly root profile
        (hcompatible root hroot)).mpr
          (hnash root hroot)

/-- Under compatibility at every root of an explicit presentation and for
every unilateral deviation, fresh-restart Nash is exactly absolute-prefix
continuation Nash on that presentation. -/
theorem isNashOnFreshRestartPresentation_iff_isNashOnPresentation_of_compatible
    {presentation : G.MeasurableKernelPresentation model}
    (assembly : presentation.ProfileAssembly)
    (roots : G.RootPresentation)
    (profile : assembly.PlayerKernelProfile)
    (hcompatible :
      assembly.FreshRestartDeviationCompatibleOn
        roots.IsRoot profile) :
    evaluation.IsNashOnFreshRestartPresentation
        assembly roots profile ↔
      evaluation.IsNashOnPresentation assembly roots profile :=
  evaluation.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible
    assembly roots.IsRoot profile hcompatible

/-- Under compatibility on an explicit lawful subgame system, fresh-restart
subgame perfection on that system is exactly absolute-prefix subgame
perfection on the same system. -/
theorem isFreshRestartSubgamePerfectOn_iff_isSubgamePerfectOn_of_compatible
    {presentation : G.MeasurableKernelPresentation model}
    (assembly : presentation.ProfileAssembly)
    (system : G.SubgameSystem)
    (profile : assembly.PlayerKernelProfile)
    (hcompatible :
      assembly.FreshRestartDeviationCompatibleOn
        system.IsRoot profile) :
    evaluation.IsFreshRestartSubgamePerfectOn
        assembly system profile ↔
      evaluation.IsSubgamePerfectOn
        assembly system profile :=
  evaluation.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible
    assembly system.IsRoot profile hcompatible

/-- Under deviation-complete compatibility on every structurally lawful root,
fresh-restart standard SPE is exactly absolute-prefix standard SPE. -/
theorem isFreshRestartStandardSubgamePerfect_iff_isStandardSubgamePerfect_of_compatible
    {presentation : G.MeasurableKernelPresentation model}
    (assembly : presentation.ProfileAssembly)
    (system : G.CompleteSubgameSystem)
    (profile : assembly.PlayerKernelProfile)
    (hcompatible :
      assembly.FreshRestartDeviationCompatibleOn
        system.toSubgameSystem.IsRoot profile) :
    evaluation.IsFreshRestartStandardSubgamePerfect
        assembly system profile ↔
      evaluation.IsStandardSubgamePerfect
        assembly system profile :=
  evaluation.isFreshRestartSubgamePerfectOn_iff_isSubgamePerfectOn_of_compatible
    assembly system.toSubgameSystem profile hcompatible

end MeasurableHistoryModel.BoundedPathUtility

end ExtensiveGame.ObservedGame
