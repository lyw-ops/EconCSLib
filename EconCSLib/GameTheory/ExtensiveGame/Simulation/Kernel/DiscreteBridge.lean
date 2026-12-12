/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: EconCSLib contributors
-/
module

public import EconCSLib.GameTheory.ExtensiveGame.Execution.InfiniteTrajectory
public import EconCSLib.GameTheory.ExtensiveGame.Simulation.Kernel.StatePath
public import EconCSLib.GameTheory.ExtensiveGame.Simulation.Presentation.Chance.KernelBridge

/-!
# Kernel.DiscreteBridge — supplied discrete-to-analytic path-law bridge

The finite discrete executor computes `FiniteLaw` prefixes. A complete path
measure is supplied separately. This module records equality with an analytic
kernel presentation only from an explicit realization certificate; it no
longer constructs a second Ionescu--Tulcea path measure on behalf of callers.
-/

@[expose] public section

open MeasureTheory ProbabilityTheory

namespace Arena

variable {A : Arena} {start : A.State}

/-- Use the discrete sigma algebra of the history-kernel lift. -/
local instance historyMeasurableSpace :
    MeasurableSpace (A.HistoryFrom start) :=
  ⊤

/-- This compatibility lemma takes full path equality as a premise.
`MeasurableKernelArena.probabilityMeasure_eq_iff_map_frestrictLe_eq` gives
that premise from agreement of all joint prefixes. Agreement of individual
time marginals alone would be insufficient. -/
theorem pathLaw_eq_historyKernelArena_toMeasurable_pathMeasure
    (policy : A.StochasticHistoryPolicy start)
    [MeasurableKernelArena.ActionPolicy.PathExecution
      policy.toKernelPolicy.toMeasurable
      (A.historyKernelArena start).toMeasurable_measurableSet_terminalSet]
    (current : A.HistoryFrom start)
    (supplied : ProbabilityMeasure (ℕ → A.HistoryFrom start))
    (realizes :
      (supplied : Measure (ℕ → A.HistoryFrom start)) =
        policy.toKernelPolicy.toMeasurable.pathMeasure
          (A.historyKernelArena start).toMeasurable_measurableSet_terminalSet
          current) :
    Arena.pathLaw policy current supplied =
      policy.toKernelPolicy.toMeasurable.pathMeasure
        (A.historyKernelArena start).toMeasurable_measurableSet_terminalSet
        current :=
  realizes

end Arena
