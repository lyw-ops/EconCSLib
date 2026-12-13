/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: EconCSLib contributors
-/
module

import EconCSLib
import EconCSLib.Examples
import EconCSLib.GameTheory.ExtensiveGame.Interface.Compilation.Discrete
import EconCSLib.GameTheory.ExtensiveGame.Interface.Preservation
import EconCSLib.GameTheory.ExtensiveGame.Interface.Restart
import EconCSLib.GameTheory.ExtensiveGame.Interface.Winning.Stochastic

/-!
# Witnesses for the narrow import tests

Each declaration excluded by a narrow import must be present with the
examples and opt-in facades available. The governance tests synchronize this list
with the import clients. Reserved names have separate checks in the clients.
-/

run_cmd do
  let env ← Lean.getEnv
  for name in [
      `Arena.HasLengthBoundFrom,
      `Arena.pathLaw,
      `Examples.HistoryDiamond.arena,
      `Examples.ImperfectInformation.tiny,
      `Examples.TerminalStoppedExecution.arena,
      `ExtensiveGame,
      `ExtensiveGame.payoff,
      `ExtensiveGame.BehaviorStrategy,
      `ExtensiveGame.ControlledObservedGame,
      `ExtensiveGame.ControlledObservedGame.FiniteEFGHypotheses,
      `ExtensiveGame.ControlledObservedGame.Iso.mapSubgameSystem,
      `ExtensiveGame.ControlledObservedGame.Iso.perfectRecall_iff,
      `ExtensiveGame.DiscreteControlledObservedChanceGame,
      `ExtensiveGame.ObservedChanceGame.withChanceKernel,
      `ExtensiveGame.ObservedGame,
      `ExtensiveGame.ObservedGame.Iso.isPureNashOnRootsAtFuel_iff,
      `ExtensiveGame.ObservedGame.MeasurableHistoryModel.PathUtility,
      `ExtensiveGame.ObservedGame.MeasurableKernelPresentation.KernelBehavioralProfile ++
        `IsFreshRestartStateCompatibleAt,
      `ExtensiveGame.Preservation.StrictIso,
      `GameTree.Kuhn_exists_occurrencePureSPE,
      `KernelArena,
      `MeasurableKernelArena,
      `ProbabilityTheory.Kernel] do
    unless env.contains name do
      throwError "Missing broad-import witness {name}"
