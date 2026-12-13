/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: EconCSLib contributors
-/
module

public import EconCSLib.GameTheory.ExtensiveGame.Simulation.Restart.Assembly

/-!
# Restart.Equilibrium — fresh-restart equilibrium transfer

Compatible state laws preserve bounded path utilities. Nash comparisons
use the law for the baseline and for every admitted unilateral deviation.
The same hypotheses transfer almost-sure terminal absorption, and hence
Nash comparisons for expected eventual terminal payoffs. Both comparisons
extend to root presentations, lawful subgame systems and standard SPE on
a complete system. Convert a local certificate with `.state` first.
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

namespace MeasurableKernelPresentation

variable {model : MeasurableHistoryModel G} {presentation : G.MeasurableKernelPresentation model}

namespace KernelBehavioralProfile

/-- Equal state laws give the same almost-sure absorption event. -/
theorem IsFreshRestartStateCompatibleAt.terminates_iff
    {profile : presentation.KernelBehavioralProfile} {root : CompleteHistory G}
    (h : profile.IsFreshRestartStateCompatibleAt root) :
    profile.TerminatesAlmostSurely root ↔ profile.TerminatesInContinuationAlmostSurely root := by
  unfold IsFreshRestartStateCompatibleAt freshRestartStatePathMeasure at h
  unfold TerminatesAlmostSurely TerminatesInContinuationAlmostSurely
  rw [h]

end KernelBehavioralProfile

namespace ProfileAssembly

variable {assembly : presentation.ProfileAssembly} {profile : assembly.PlayerKernelProfile}

/-- Transfer the termination certificates for the baseline and every admitted deviation. -/
theorem FreshRestartDeviationCompatibleAt.terminates_iff {root : CompleteHistory G}
    (h : assembly.FreshRestartDeviationCompatibleAt root profile) :
    assembly.EventuallyTerminatesUnderFreshRestartDeviationsAt profile root ↔
      assembly.EventuallyTerminatesUnderContinuationDeviationsAt profile root :=
  ⟨fun t => ⟨h.1.terminates_iff.mp t.profile_terminates,
    fun i s => (h.2 i s).terminates_iff.mp (t.deviation_terminates i s)⟩,
   fun t => ⟨h.1.terminates_iff.mpr t.profile_terminates,
    fun i s => (h.2 i s).terminates_iff.mpr (t.deviation_terminates i s)⟩⟩

/-- At the initial history both executors use the original law, even after a deviation. -/
theorem freshRestartDeviationCompatibleAt_init (a : presentation.ProfileAssembly)
    (p : a.PlayerKernelProfile) :
    a.FreshRestartDeviationCompatibleAt (Arena.HistoryFrom.nil G.base.toArena G.base.init) p :=
  ⟨(KernelBehavioralProfile.continuationStatePathMeasure_init _).symm,
    fun _ _ => (KernelBehavioralProfile.continuationStatePathMeasure_init _).symm⟩

end ProfileAssembly
end MeasurableKernelPresentation

namespace MeasurableHistoryModel.BoundedTerminalPayoffExtension

variable {model : MeasurableHistoryModel G} {presentation : G.MeasurableKernelPresentation model}
  (u : MeasurableHistoryModel.BoundedTerminalPayoffExtension G model)

/-- On compatible laws any two certificates give the same eventual expected payoff. -/
theorem expectedEventualUtility_eq_of_compatible
    {p : presentation.KernelBehavioralProfile} {r : CompleteHistory G}
    (h : p.IsFreshRestartStateCompatibleAt r)
    (tf : p.TerminatesAlmostSurely r) (tc : p.TerminatesInContinuationAlmostSurely r) (i : N) :
    u.expectedEventualUtility p r tf i = u.continuationExpectedEventualUtility p r tc i := by
  unfold MeasurableKernelPresentation.KernelBehavioralProfile.IsFreshRestartStateCompatibleAt
    MeasurableKernelPresentation.KernelBehavioralProfile.freshRestartStatePathMeasure at h
  unfold expectedEventualUtility continuationExpectedEventualUtility
  rw [h]

variable {a : presentation.ProfileAssembly} {p : a.PlayerKernelProfile}

/-- Nash equivalence for eventual terminal payoffs at a single history. The fresh
certificate suffices because compatible state laws transport almost-sure absorption. -/
theorem isNashAtFreshRestart_iff_of_compatible {r : CompleteHistory G}
    (h : a.FreshRestartDeviationCompatibleAt r p)
    (t : a.EventuallyTerminatesUnderFreshRestartDeviationsAt p r) :
    u.IsNashAtFreshRestart a r p t ↔ u.IsNashAtContinuation a r p (h.terminates_iff.mp t) := by
  apply forall_congr'
  intro who
  apply forall_congr'
  intro strategy
  exact iff_of_eq <| congrArg₂ (· ≤ ·)
    (u.expectedEventualUtility_eq_of_compatible (h.2 who strategy) _ _ who)
    (u.expectedEventualUtility_eq_of_compatible h.1 _ _ who)

section OnRoots

variable {roots : CompleteHistory G → Prop}
  (h : a.FreshRestartDeviationCompatibleOn roots p)
  (t : ∀ r, roots r → a.EventuallyTerminatesUnderFreshRestartDeviationsAt p r)

private theorem nash_on_iff :
    (∀ r, ∀ hr : roots r, u.IsNashAtFreshRestart a r p (t r hr)) ↔
      ∀ r, ∀ hr : roots r,
        u.IsNashAtContinuation a r p ((h r hr).terminates_iff.mp (t r hr)) :=
  forall_congr' fun r => forall_congr' fun hr =>
    u.isNashAtFreshRestart_iff_of_compatible (h r hr) (t r hr)

end OnRoots

/-- Compare eventual terminal payoffs at the roots of a specified presentation. -/
theorem isNashOnFreshRestartPresentation_iff_of_compatible (roots : G.RootPresentation)
    (h : a.FreshRestartDeviationCompatibleOn roots.IsRoot p)
    (t : ∀ r, roots.IsRoot r → a.EventuallyTerminatesUnderFreshRestartDeviationsAt p r) :
    u.IsNashOnFreshRestartPresentation a roots p t ↔
      u.IsNashOnPresentation a roots p (fun r hr => (h r hr).terminates_iff.mp (t r hr)) :=
  u.nash_on_iff h t

/-- Transfer eventual-payoff subgame perfection on a lawful, possibly restricted system. -/
theorem isFreshRestartSubgamePerfectOn_iff_of_compatible (s : G.SubgameSystem)
    (h : a.FreshRestartDeviationCompatibleOn s.IsRoot p)
    (t : ∀ r, s.IsRoot r → a.EventuallyTerminatesUnderFreshRestartDeviationsAt p r) :
    u.IsFreshRestartSubgamePerfectOn a s p t ↔
      u.IsSubgamePerfectOn a s p (fun r hr => (h r hr).terminates_iff.mp (t r hr)) :=
  u.nash_on_iff h t

/-- Standard SPE for eventual terminal payoffs requires a complete system of lawful roots. -/
theorem isFreshRestartStandardSubgamePerfect_iff_of_compatible (s : G.CompleteSubgameSystem)
    (h : a.FreshRestartDeviationCompatibleOn s.toSubgameSystem.IsRoot p)
    (t : ∀ r, s.toSubgameSystem.IsRoot r →
      a.EventuallyTerminatesUnderFreshRestartDeviationsAt p r) :
    u.IsFreshRestartStandardSubgamePerfect a s p t ↔
      u.IsStandardSubgamePerfect a s p (fun r hr => (h r hr).terminates_iff.mp (t r hr)) :=
  u.isFreshRestartSubgamePerfectOn_iff_of_compatible s.toSubgameSystem h t

end MeasurableHistoryModel.BoundedTerminalPayoffExtension

end ExtensiveGame.ObservedGame
