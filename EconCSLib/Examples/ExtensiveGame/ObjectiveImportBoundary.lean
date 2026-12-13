/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: EconCSLib contributors
-/
module

import EconCSLib.GameTheory.ExtensiveGame.Interface.Objective

/-!
# Objective import boundary

The objective facade exposes measure-free complete plays, structural
termination certificates, history-sensitive outcomes, and winning conditions
without importing chance execution, infinite probability laws, equilibrium,
or analytic kernels.
-/

example := @Arena.CompletePlayFromHistory
example := @ControlledGame
example := @ExtensiveGame.ControlledObservedGame
example := @Arena.HasLengthBoundAt
example := @Arena.IsWellFoundedAt
example := @Arena.TerminalHistoryFrom
example := @Arena.TerminalOutcome
example := @Arena.PathOutcome
example := @Arena.CompletePlayFromHistory.resume
example := @Arena.PathOutcome.afterHistory
example := @Arena.WinningCondition
example := @Arena.WinningCondition.afterHistory
example := @Arena.WinningConditionFrom.PrefixDecision
example := @Arena.CompletePlayAgreementCylinderFrom
example := @Arena.Set.IsPrefixOpenOn
example := @Arena.CompletePlayFromHistory.prefixMeasurableSpace
example := @ExtensiveGame.terminalPayoffOutcome
example := @ExtensiveGame.ObservedGame.HasEventClockSignalPerfectRecall
example := @ExtensiveGame.ObservedGame.HasEventClockPublicPerfectRecall
example := @ExtensiveGame.ObservedGame.HasPathwiseWinningStrategy
example := @ExtensiveGame.ObservedGame.HasStrategicWinningStrategy
example := @ExtensiveGame.ObservedGame.QuasiStrategy
example := @ExtensiveGame.ObservedGame.HasWinningQuasiStrategy

-- Test declaration visibility independently of diagnostic wording.
run_cmd do
  let env ← Lean.getEnv
  for name in [
      `Arena.PathOutcomeFromHistory.continueAt,
      `Arena.WinningConditionFrom.continueAt,
      `Arena.WinningConditionFrom.mem_continueAt_iff,
      `Arena.pathLaw,
      `ExtensiveGame.ObservedChanceGame.withChanceKernel,
      `MeasurableKernelArena] do
    if env.contains name then
      throwError "Unexpected import of {name}"
