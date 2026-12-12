/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

import EconCSLib.GameTheory.ExtensiveGame.Simulation.Kernel.DiscreteBridge
import EconCSLib.Math.Probability.PMF.ToMeasure

/-!
# Joint prefixes, individual coordinates and the discrete bind bridge

A fair bit can be kept forever or flipped after the first instant. Each
coordinate is fair under either rule. Only the first law gives equal bits
at times zero and one. The complete history application therefore assumes
agreement on joint prefixes.
-/

open MeasureTheory
open scoped Arena.MarginalNotation

namespace SimulationClients

section JointLaw

private def kept : FiniteLaw (ℕ → Bool) where
  atoms := [(fun _ => false, 1 / 2), (fun _ => true, 1 / 2)]
  normalized := by decide +kernel

private def flipped : FiniteLaw (ℕ → Bool) where
  atoms := [(fun n => decide (n ≠ 0), 1 / 2), (fun n => decide (n = 0), 1 / 2)]
  normalized := by decide +kernel

private lemma same_marginal (n : ℕ) :
    (kept.map (· n)).Equivalent (flipped.map (· n)) := by
  intro value
  cases n with
  | zero => rfl
  | succ n =>
    change (1 / 2 : ℚ) * value false + (1 / 2 * value true + 0) =
      1 / 2 * value true + (1 / 2 * value false + 0)
    rw [add_zero, add_zero, add_comm]

example (n : ℕ) :
    finiteLawMeasure(kept).map (· n) = finiteLawMeasure(flipped).map (· n) := by
  rw [kept.measure_map _ (measurable_pi_apply n), flipped.measure_map _ (measurable_pi_apply n)]
  exact FiniteLaw.measure_eq_of_equivalent (same_marginal n)

private def agrees (path : ℕ → Bool) := decide (path 0 = path 1)

example : finiteLawMeasure(kept) ≠ finiteLawMeasure(flipped) := by
  have hm : MeasurableSet {path | agrees path} := by
    simp only [agrees, decide_eq_true_eq]
    exact measurableSet_eq_fun (measurable_pi_apply 0) (measurable_pi_apply 1)
  intro eq
  have h := kept.measure_eventMass agrees hm
  rw [eq, flipped.measure_eventMass agrees hm,
    show flipped.eventMass agrees = 0 by decide +kernel,
    show kept.eventMass agrees = 1 by decide +kernel] at h
  change (((0 : ℚ≥0) : NNReal) : ENNReal) = (((1 : ℚ≥0) : NNReal) : ENNReal) at h
  simp at h

end JointLaw

section History

variable {A : Arena} {start : A.State}

local instance : MeasurableSpace (A.HistoryFrom start) := ⊤

example (policy : A.StochasticHistoryPolicy start)
    [MeasurableKernelArena.ActionPolicy.PathExecution
      policy.toKernelPolicy.toMeasurable
      (A.historyKernelArena start).toMeasurable_measurableSet_terminalSet]
    (current : A.HistoryFrom start)
    (supplied : ProbabilityMeasure (ℕ → A.HistoryFrom start))
    (prefixes : ∀ n, (supplied : Measure (ℕ → A.HistoryFrom start)).map
          (Preorder.frestrictLe n) =
        (policy.toKernelPolicy.toMeasurable.pathMeasure
          (A.historyKernelArena start).toMeasurable_measurableSet_terminalSet
          current).map (Preorder.frestrictLe n)) :
    Arena.pathLaw policy current supplied =
      policy.toKernelPolicy.toMeasurable.pathMeasure
        (A.historyKernelArena start).toMeasurable_measurableSet_terminalSet current := by
  apply Arena.pathLaw_eq_historyKernelArena_toMeasurable_pathMeasure
  have : IsProbabilityMeasure (policy.toKernelPolicy.toMeasurable.pathMeasure
      (A.historyKernelArena start).toMeasurable_measurableSet_terminalSet current) :=
    MeasurableKernelArena.ActionPolicy.pathMeasure_isProbability _ _ _
  exact (@MeasurableKernelArena.probabilityMeasure_eq_iff_map_frestrictLe_eq
    (A.HistoryFrom start) _ _ _ supplied.property this).2 prefixes

end History

-- An event test after a PMF continuation agrees with the analytic bind.
example {α : Type*} [MeasurableSpace α] [MeasurableSingletonClass α]
    (p : PMF α) (f : α → PMF Bool)
    (hf : AEMeasurable (fun a => (f a).toMeasure) p.toMeasure) :
    (p.bind f).toMeasure {true} =
      ∫⁻ a, (f a).toMeasure {true} ∂p.toMeasure := by
  rw [PMF.toMeasure_bind_eq_bind_toMeasure p f hf, Measure.bind_apply (measurableSet_singleton _) hf]

end SimulationClients
