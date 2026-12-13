/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: EconCSLib contributors
-/
module

import EconCSLib.GameTheory.ExtensiveGame.Execution.Discrete.ObservedChance
import EconCSLib.GameTheory.ExtensiveGame.Observed.FiniteUnfolding
import EconCSLib.GameTheory.ExtensiveGame.Observed.Controlled.Law.Discrete

/-!
# Opt-in finite observed execution

The two adapters for chance and controlled histories support finite
execution without importing path measures or analytic kernels.
-/

example := @ExtensiveGame.ObservedChanceGame.withChanceKernel
example := @ExtensiveGame.ObservedChanceGame
example := @ExtensiveGame.ObservedChanceGame.completeInformation
example := @ExtensiveGame.ObservedChanceGame.BehavioralProfile.toHistoryPolicy
example := @ExtensiveGame.ObservedGame.FiniteEFGHypotheses.toFiniteHistoryGame
example := @ExtensiveGame.ObservedGame.FiniteEFGHypotheses.toFiniteObservedGame
example := @ExtensiveGame.ObservedGame.FiniteEFGHypotheses.toFiniteObservedChanceGame
example := @ExtensiveGame.DiscreteControlledObservedChanceGame.BoundedHistoryLawFamily
example := @ExtensiveGame.DiscreteControlledObservedChanceGame.BoundedHistoryLawFamily.CompleteHistoryLawRealization
example := @ExtensiveGame.DiscreteControlledObservedChanceGame.CertifiedBehavioralExecutionLaw
example := @ExtensiveGame.DiscreteControlledObservedChanceGame.behavioralCertifiedExecutionLaw

namespace CertifiedContinuationSupportBoundary

open ExtensiveGame

variable {N : Type*}
  {G : DiscreteControlledObservedChanceGame N}
  [terminalDecidable :
    (state : G.observed.base.State) →
      Decidable (G.observed.base.isTerminal state)]

/-- Downstream code obtains a legal continuation suffix from the certificate
without unfolding `behavioralHistoryLaw` or the stochastic executor. -/
example
    (S : G.CertifiedBehavioralExecutionLaw)
    (profile : G.BehavioralProfile)
    (current endpoint : G.observed.base.History)
    (fuel : ℕ)
    (hsupport :
      (S.historyLaw profile current fuel).HasPositiveAtom endpoint) :
    ∃ suffix :
        G.observed.base.toArena.History current.1 endpoint.1,
      endpoint.2 = current.2.append suffix :=
  S.exists_suffix_of_hasPositiveAtom profile current endpoint fuel hsupport

/-- Terminal absorption can likewise be consumed through the certificate:
every supported endpoint is the current history itself. -/
example
    (S : G.CertifiedBehavioralExecutionLaw)
    (profile : G.BehavioralProfile)
    (current endpoint : G.observed.base.History)
    (fuel : ℕ)
    (hterminal : G.observed.base.isTerminal current.1)
    (hsupport :
      (S.historyLaw profile current fuel).HasPositiveAtom endpoint) :
    endpoint = current :=
  S.eq_current_of_terminal_of_hasPositiveAtom
    profile current endpoint fuel hterminal hsupport

end CertifiedContinuationSupportBoundary

-- Test declaration visibility independently of diagnostic wording.
run_cmd do
  let env ← Lean.getEnv
  for name in [
      `Arena.pathLaw,
      `MeasurableKernelArena,
      `ProbabilityTheory.Kernel] do
    if env.contains name then
      throwError "Unexpected import of {name}"
