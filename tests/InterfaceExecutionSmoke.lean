/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/

import EconCSLib.Examples.ExtensiveGame.WinningImportBoundary
import EconCSLib.Examples.ExtensiveGame.FiniteLawIntegral
import EconCSLib.Examples.ExtensiveGame.FiniteMarkovChain
import EconCSLib.Examples.ExtensiveGame.EventHistoryKernelBoundary
import EconCSLib.Examples.ExtensiveGame.FiniteCompletePath
import EconCSLib.Examples.ExtensiveGame.FiniteExecutionIntegral
import EconCSLib.Examples.ExtensiveGame.HistoryDependentKernelBoundary
import EconCSLib.Examples.ExtensiveGame.FiniteConditionalContinuation
import EconCSLib.Examples.ExtensiveGame.FiniteTruncation
import EconCSLib.Examples.ExtensiveGame.StochasticTreeCompilation

/-!
# Finite execution through the example interfaces

Compare exact outputs on paths, first-hit times, posterior rewards, horizon
searches and history-dependent policies. The corresponding propositions
are proved independently in the example modules.
-/

namespace Examples.ExtensiveGame.FiniteLawIntegral

#guard splitLaw.expectRat payoff == (-1 / 12 : ℚ) &&
  mergedLaw.expectRat payoff == (-1 / 12 : ℚ) &&
  splitLaw.eventMass (fun x => decide (x = 2)) == (1 / 2 : ℚ≥0) &&
  splitLaw.eventMass (fun x => decide (x = 99)) == 0

end Examples.ExtensiveGame.FiniteLawIntegral

namespace Examples.ExtensiveGame.FiniteMarkovChain.Regression

#guard ((geometric.solve 1 (1 / 2)).map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0))),
  (twoRewards.solve 1 (1 / 2)).map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0))),
  (delayed.solve 2 (1 / 2)).map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0)))) =
    (.ok (7, 2), .ok (1, 2), .ok (7, 3))

#guard [geometric.autoSolve.map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0))),
  twoRewards.autoSolve.map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0))),
  delayed.autoSolve.map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0))),
  twoRewards.autoSolve.map (fun vt => (vt.1 (.inr 1), vt.2 (.inr 1))),
  terminalOnly.autoSolve.map (fun vt => (vt.1 (.inr 0), vt.2 (.inr 0))),
  deterministic.autoSolve.map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0))),
  tinyExit.autoSolve.map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0))),
  closedClass.autoSolve.map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0))),
  noTerminals.autoSolve.map (fun vt => (vt.1 (.inl 0), vt.2 (.inl 0)))] =
    [.ok (7, 2), .ok (1, 2), .ok (7, 3), .ok (5, 0),
      .ok (7, 0), .ok (7, 3), .ok (7, 1000000),
      .error .absorptionBound, .error .absorptionBound]

#guard ((terminalOnly.autoBound : ℚ), (empty.autoBound : ℚ), empty.autoSolve.map (fun _ => ())) =
    (0, 0, .ok ())

end Examples.ExtensiveGame.FiniteMarkovChain.Regression

namespace EconCSLib.Examples.ExtensiveGame.EventHistoryKernelBoundary

#guard (stepLaw 1 falseActionPrefix).eventMass recordsTrue == 0 &&
      (stepLaw 1 trueActionPrefix).eventMass recordsTrue == 1

end EconCSLib.Examples.ExtensiveGame.EventHistoryKernelBoundary

namespace Examples.ExtensiveGame.FiniteCompletePath

attribute [local instance] terminalDecidable

-- Duplicate direct arrivals contribute together. The loop has zero mass.
#guard
  let paths := completePaths policy current 2
  (paths.eventMass (fun path => decide ((path 100).2.length = 2)),
    paths.eventMass (fun path => decide ((path 100).2.length = 3)),
    paths.eventMass (fun path => let state : Node := (path 100).1; decide (state = Node.loop)),
    paths.expectRat (fun path => (path 100).2.length)) =
    (2 / 3, 1 / 3, 0, 7 / 3)

end Examples.ExtensiveGame.FiniteCompletePath

namespace Examples.ExtensiveGame.FiniteExecutionIntegral

attribute [local instance] terminalDecidable

#guard stoppedExpectedPayoff policy rootHistory 0 payoff == 0 &&
  stoppedExpectedPayoff policy rootHistory 1 payoff == (3 / 4 : ℚ) &&
  stoppedExpectedPayoff policy rootHistory 2 payoff == (-3 / 4 : ℚ) &&
  stoppedExpectedPayoff policy directHistory 5 payoff == (3 / 2 : ℚ) &&
  payoff leftHistory == -3 && payoff rightHistory == (-3 : ℚ)

end Examples.ExtensiveGame.FiniteExecutionIntegral

namespace EconCSLib.Examples.ExtensiveGame.HistoryDependentKernelBoundary

local instance : BEq historyArena.State := inferInstanceAs (BEq Bool)

#guard (stepLaw 1 falseFalsePrefix).atoms == [(false, 1)] &&
      (stepLaw 1 trueFalsePrefix).atoms == [(true, 1)]

end EconCSLib.Examples.ExtensiveGame.HistoryDependentKernelBoundary

namespace Examples.ExtensiveGame.FiniteConditionalContinuation

attribute [local instance] terminalDecidable

#guard conditionalPayoff policy (arena.stochasticHistoryLawFrom policy current 1)
    observe 0 1 payoff == some 3 &&
  conditionalPayoff policy (arena.stochasticHistoryLawFrom policy current 1)
    observe 2 1 payoff == none &&
  conditionalPayoff policy (arena.stochasticHistoryLawFrom policy fresh 1)
    observe 0 1 payoff == some (-3)

end Examples.ExtensiveGame.FiniteConditionalContinuation

namespace Examples.ExtensiveGame.FiniteTruncation.RepeatOrStop

open Examples.ObservedMeasurableKernelAlmostSureOutcomeBoundary
attribute [local instance] terminalDecidable
local instance : Countable (base.toArena.HistoryFrom base.init) := historyCountable

#guard
  let render := fun result : Option (ℕ × ℚ × ℚ≥0) =>
    result.map fun (horizon, center, radius) => (horizon, center, (radius : ℚ))
  (render (search fairHistoryPolicy (activeHistory 0) payoff 1 (1 / 8) 3),
    render (search fairHistoryPolicy (activeHistory 5) payoff 1 (1 / 8) 4),
    render (search fairHistoryPolicy (terminalHistory 2) payoff 1 (1 / 8) 1)) =
    (none, some (3, 7 / 8, 1 / 8), some (0, 1, 0))

#guard
  let render := fun result : ℕ × ℚ × ℚ≥0 => (result.1, result.2.1, (result.2.2 : ℚ))
  [render (approximate fairHistoryPolicy (activeHistory 5) payoff 1 (1 / 8)
      (by norm_num) (ae_reaches 5)),
    render (approximate fairHistoryPolicy (terminalHistory 2) payoff 1 (1 / 8)
      (by norm_num) (terminal_reaches 2)),
    render (approximate fairHistoryPolicy (activeHistory 5) (fun _ => -1) 1 (1 / 8)
      (by norm_num) (ae_reaches 5)),
    render (approximate fairHistoryPolicy (activeHistory 5) (fun _ => 0) 0 (1 / 8)
      (by norm_num) (ae_reaches 5)),
    render (approximate clockPolicy (activeHistory 2) payoff 1 (1 / 8)
      (by norm_num) (clock_reaches 2)),
    render (approximate clockPolicy (activeHistory 0) payoff 1 (1 / 8)
      (by norm_num) (clock_reaches 0))] =
    [(3, 7 / 8, 1 / 8), (0, 1, 0), (3, -7 / 8, 1 / 8), (0, 0, 0), (2, 1, 0), (4, 1, 0)]

end Examples.ExtensiveGame.FiniteTruncation.RepeatOrStop

namespace Examples.ExtensiveGame.StochasticTreeCompilation

open StochasticGameTree

#guard (requiredFuel (.Leaf (fun _ : Unit => (7 : ℝ))), requiredFuel unevenGame,
  (occurrencePolicy [1] () 1 (fun _ => repeatedDecision)).1,
  (occurrencePolicy [2, 0] () 1 (fun _ => repeatedDecision)).1) =
    (1, 4, 0, 1)

end Examples.ExtensiveGame.StochasticTreeCompilation

open Examples.ExecutableBackwardInduction in
open ExtensiveGame.ControlledObservedGame in
#guard backwardWinner terminalHypotheses terminalData
  (Arena.HistoryFrom.nil terminalBase.toArena ()) = 0
