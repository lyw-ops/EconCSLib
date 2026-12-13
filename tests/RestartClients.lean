/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

import EconCSLib.GameTheory.ExtensiveGame.Simulation.Continuation.ObservedConditioning
import EconCSLib.GameTheory.ExtensiveGame.Simulation.Restart.Equilibrium
import EconCSLib.Examples.ExtensiveGame.MeasurableKernelFreshRestartClockBoundary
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
  erw [initial_law policy terminalSet_measurable Node.root, dirac_eq_zero_iff_notMem (measurableSet_singleton _)]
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

end Deviations

end RestartClients
