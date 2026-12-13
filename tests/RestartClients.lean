/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

import EconCSLib.GameTheory.ExtensiveGame.Simulation.Continuation.ObservedConditioning
import EconCSLib.GameTheory.ExtensiveGame.Simulation.Restart.Equilibrium
import EconCSLib.Examples.ExtensiveGame.MeasurableKernelFreshRestartClockBoundary
import EconCSLib.Examples.ExtensiveGame.ObservedMeasurableKernelOutcomeBoundary
import EconCSLib.Examples.ExtensiveGame.ObservedNonAtomicKernelBoundary

/-!
# Continuing from an impossible initial event

A policy starts at the root. A supplied time-zero prefix starting at the
second decision has mass zero under that law. The executor can still use it
as input. Its continuation has total mass one, while normalization by the
original prefix mass fails. At time one the clock-sensitive policy shows
why the splice test must compare full prefix laws.
-/

open MeasureTheory MeasurableKernelArena
open Examples.MeasurableKernelFreshRestartClockBoundary

namespace RestartClients

section InitialEvent

variable {A : MeasurableKernelArena} (p : A.EventHistoryActionPolicy)
  (ht : MeasurableSet A.terminalSet) (s : A.State)

/-- At time zero the entire prefix is deterministic. -/
private lemma initial_law :
    p.prefixMeasure ht s 0 = Measure.dirac (fun _ => A.initialEvent s) :=
  p.absolutePathMeasureFromPrefix_map_frestrictLe ht 0 (fun _ => A.initialEvent s)

end InitialEvent

section OffPath

attribute [local instance] stateMeasurableSingletonClass actionBundleMeasurableSingletonClass
  incomingMeasurableSingletonClass pathEventMeasurableSingletonClass

private lemma off_path :
    policy.prefixMeasure terminalSet_measurable .root 0 {freshSecondPrefix} = 0 := by
  erw [initial_law policy terminalSet_measurable Node.root,
    dirac_eq_zero_iff_notMem (measurableSet_singleton _)]
  intro h
  have heq := congrFun (Set.mem_singleton_iff.mp h) ⟨0, by simp⟩
  cases heq

example :
    policy.tailEventPathMeasureFromPrefix terminalSet_measurable 0 freshSecondPrefix
      Set.univ = 1 ∧
    ¬ ∀ future : Set (ℕ → arena.PathEvent),
      policy.tailEventPathMeasureFromPrefix terminalSet_measurable 0 freshSecondPrefix future =
        (policy.prefixMeasure terminalSet_measurable .root 0 {freshSecondPrefix})⁻¹ *
          (policy.pathMeasure terminalSet_measurable .root).map
            (fun path => (Preorder.frestrictLe 0 path,
              EventHistoryActionPolicy.tailEventPath 0 path)) ({freshSecondPrefix} ×ˢ future) :=
  ⟨by simp, policy.not_normalized_joint_formula_of_prefix_eq_zero
    terminalSet_measurable .root 0 freshSecondPrefix off_path⟩

end OffPath

/-- A failure of the distributional restart test has a finite joint witness. -/
example : ∃ n : ℕ,
    (policy.absolutePathMeasureFromPrefix terminalSet_measurable 1 absoluteSecondPrefix).map
      (Preorder.frestrictLe n) ≠
    (policy.splicedFreshAbsolutePathMeasure terminalSet_measurable 1 absoluteSecondPrefix).map
      (Preorder.frestrictLe n) := by
  apply not_forall.mp
  rw [← policy.absolutePathMeasureFromPrefix_eq_spliced_iff_finitePrefix,
    ← policy.isFreshRestartPartialStepCompatibleAt_iff_eq_spliced]
  exact not_freshRestartPartialStepCompatibleAt_absoluteSecondPrefix

open Examples.ObservedNonAtomicKernelBoundary in
example : RationalIntervals.probability [(0, 1/2), (1/4, 3/4)] = 3/4 :=
  RationalIntervals.probability_regression.2.1

section Deviations

open ExtensiveGame ObservedGame

variable {N : Type*} {G : ObservedGame N ℝ} {model : G.MeasurableHistoryModel}
  (u : MeasurableHistoryModel.BoundedPathUtility model)
  {presentation : G.MeasurableKernelPresentation model}
  (a : presentation.ProfileAssembly) (p : a.PlayerKernelProfile)
  (r : CompleteHistory G) (roots : CompleteHistory G → Prop)

-- The certificate covers the current profile and every admitted replacement.
local notation "AtRoot" => u.IsNashAt a r p ↔ u.IsNashAtContinuation a r p

example (h : a.FreshRestartDeviationPartialStepCompatibleAt r p) : AtRoot :=
  u.isNashAt_iff_isNashAtContinuation_of_compatible a r p h.state

example (h : a.FreshRestartDeviationStepKernelCompatibleAt r p) : AtRoot :=
  u.isNashAt_iff_isNashAtContinuation_of_compatible a r p h.state

example (h : a.FreshRestartDeviationPointwiseStepKernelCompatibleAt r p) : AtRoot :=
  u.isNashAt_iff_isNashAtContinuation_of_compatible a r p h.state

example (h : a.FreshRestartDeviationRootedStepKernelCompatibleAt r p) : AtRoot :=
  u.isNashAt_iff_isNashAtContinuation_of_compatible a r p h.state

example (h : a.FreshRestartDeviationRootedPathStepKernelCompatibleAt r p) : AtRoot :=
  u.isNashAt_iff_isNashAtContinuation_of_compatible a r p h.state

example (h : a.FreshRestartDeviationRootedActionKernelCompatibleAt r p) : AtRoot :=
  u.isNashAt_iff_isNashAtContinuation_of_compatible a r p h.state

example (h : a.FreshRestartDeviationRootedActionKernelCompatible p) : AtRoot :=
  u.isNashAt_iff_isNashAtContinuation_of_compatible a r p (h.at r).state

-- The quantified version uses the same root predicate on both sides.
local notation "OnRoots" =>
  u.IsNashOnFreshRestarts a roots p ↔ u.IsNashOnContinuations a roots p

example (h : a.FreshRestartDeviationPartialStepCompatibleOn roots p) : OnRoots :=
  u.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible a roots p h.state

example (h : a.FreshRestartDeviationStepKernelCompatibleOn roots p) : OnRoots :=
  u.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible a roots p h.state

example (h : a.FreshRestartDeviationPointwiseStepKernelCompatibleOn roots p) : OnRoots :=
  u.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible a roots p h.state

example (h : a.FreshRestartDeviationRootedStepKernelCompatibleOn roots p) : OnRoots :=
  u.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible a roots p h.state

example (h : a.FreshRestartDeviationRootedPathStepKernelCompatibleOn roots p) : OnRoots :=
  u.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible a roots p h.state

example (h : a.FreshRestartDeviationRootedActionKernelCompatibleOn roots p) : OnRoots :=
  u.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible a roots p h.state

example (h : a.FreshRestartDeviationRootedActionKernelCompatible p) : OnRoots :=
  u.isNashOnFreshRestarts_iff_isNashOnContinuations_of_compatible a roots p (h.on roots).state

variable (v : MeasurableHistoryModel.BoundedTerminalPayoffExtension G model)

example (h : a.FreshRestartDeviationCompatibleAt r p)
    (t : a.EventuallyTerminatesUnderFreshRestartDeviationsAt p r) :
    v.IsNashAtFreshRestart a r p t ↔ v.IsNashAtContinuation a r p (h.terminates_iff.mp t) :=
  v.isNashAtFreshRestart_iff_of_compatible h t

example (s : G.RootPresentation) (h : a.FreshRestartDeviationCompatibleOn s.IsRoot p)
    (t : ∀ x, s.IsRoot x → a.EventuallyTerminatesUnderFreshRestartDeviationsAt p x) :
    (u.IsNashOnFreshRestartPresentation a s p ↔ u.IsNashOnPresentation a s p) ∧
    (v.IsNashOnFreshRestartPresentation a s p t ↔
      v.IsNashOnPresentation a s p (fun x hx => (h x hx).terminates_iff.mp (t x hx))) :=
  ⟨u.isNashOnFreshRestartPresentation_iff_isNashOnPresentation_of_compatible a s p h,
    v.isNashOnFreshRestartPresentation_iff_of_compatible s h t⟩

example (s : G.SubgameSystem) (h : a.FreshRestartDeviationCompatibleOn s.IsRoot p)
    (t : ∀ x, s.IsRoot x → a.EventuallyTerminatesUnderFreshRestartDeviationsAt p x) :
    (u.IsFreshRestartSubgamePerfectOn a s p ↔ u.IsSubgamePerfectOn a s p) ∧
    (v.IsFreshRestartSubgamePerfectOn a s p t ↔
      v.IsSubgamePerfectOn a s p (fun x hx => (h x hx).terminates_iff.mp (t x hx))) :=
  ⟨u.isFreshRestartSubgamePerfectOn_iff_isSubgamePerfectOn_of_compatible a s p h,
    v.isFreshRestartSubgamePerfectOn_iff_of_compatible s h t⟩

example (s : G.CompleteSubgameSystem)
    (h : a.FreshRestartDeviationCompatibleOn s.toSubgameSystem.IsRoot p)
    (t : ∀ x, s.toSubgameSystem.IsRoot x →
      a.EventuallyTerminatesUnderFreshRestartDeviationsAt p x) :
    (u.IsFreshRestartStandardSubgamePerfect a s p ↔ u.IsStandardSubgamePerfect a s p) ∧
    (v.IsFreshRestartStandardSubgamePerfect a s p t ↔
      v.IsStandardSubgamePerfect a s p (fun x hx => (h x hx).terminates_iff.mp (t x hx))) :=
  ⟨u.isFreshRestartStandardSubgamePerfect_iff_isStandardSubgamePerfect_of_compatible a s p h,
    v.isFreshRestartStandardSubgamePerfect_iff_of_compatible s h t⟩

end Deviations

-- Both clocks admit the same profitable replacement in the one-step Boolean game.
section Concrete

open Examples.ObservedMeasurableKernelOutcomeBoundary

-- The only histories are the initial decision and its two terminal successors.
-- The replacement can inspect the clock, but cannot move after either successor.
private lemma all_roots :
    assembly.FreshRestartDeviationCompatibleOn (fun _ => True) baselineProfile := by
  intro root _
  cases h : root.1 with
  | root =>
    rw [eq_rootHistory_of_endpoint_root root h]
    exact assembly.freshRestartDeviationCompatibleAt_init baselineProfile
  | terminal action =>
    apply assembly.freshRestartDeviationCompatibleAt_of_terminal
    rw [h]
    exact ⟨fun a => nomatch a⟩

example : ¬ evaluation.IsNashAtContinuation assembly rootHistory baselineProfile := by
  apply mt (evaluation.isNashAt_iff_isNashAtContinuation_of_compatible
    assembly rootHistory baselineProfile (all_roots rootHistory trivial)).mpr
  exact baseline_not_nash

example (action : Bool) :
    assembly.FreshRestartDeviationCompatibleAt (terminalHistory action) baselineProfile :=
  all_roots _ trivial

end Concrete

section SuppliedData

open ExtensiveGame ObservedGame MeasurableKernelPresentation.KernelBehavioralProfile
  MeasurableHistoryModel.BoundedPathUtility

variable {N : Type*} {G : ObservedGame N ℝ} {model : G.MeasurableHistoryModel}
  {presentation : G.MeasurableKernelPresentation model}
  (profile : presentation.KernelBehavioralProfile) [laws : ConditionalContinuation profile]
  (i r : CompleteHistory G)

-- Each projection reduces to the caller's data, even when no integral can be computed.
example : profile.canonicalContinuationPrefixMass i r = laws.prefixMass i r := rfl

variable [StandardBorelSpace (ℕ → model.toArena.PathEvent)]
  [Nonempty (ℕ → model.toArena.PathEvent)] (h : laws.prefixMass i r ≠ 0)

example : profile.conditionalContinuationEventPathMeasure i r h = laws.eventLaw i r h := rfl

example : profile.conditionalContinuationStatePathMeasure i r h = laws.stateLaw i r h := rfl

example (u : MeasurableHistoryModel.BoundedPathUtility model)
    [values : ConditionalEvaluation u profile] (player : N) :
    u.conditionalContinuationExpectedUtility profile i r h player = values.value i r h player :=
  rfl

end SuppliedData

end RestartClients
