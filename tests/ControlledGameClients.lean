/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

import EconCSLib.GameTheory.ExtensiveGame.Observed.Controlled.Morphism
import EconCSLib.GameTheory.ExtensiveGame.Observed.Controlled.Law.DiscretePath
import EconCSLib.GameTheory.ExtensiveGame.Execution.History

/-!
# Controlled-game clients

Restriction is reversible when each declared information state occurs. A two-state
game checks that a behavioral choice and a chance kernel act on successive histories.
-/

open ExtensiveGame

section Restriction

variable {N : Type*} {G : ControlledObservedGame N}

example (i : N) : Nonempty (G.PureStrategy i) :=
  ControlledObservedGame.nonempty_pureStrategy i

example (h : G.AllDecisionInfoRepresented) (i : N) (s : G.RawPureStrategy i) :
    (ControlledObservedGame.rawPureStrategyEquiv h i).symm
      (ControlledObservedGame.rawPureStrategyEquiv h i s) = s := rfl

example (e : G.Iso G) (i : N) (s : G.PureStrategy i) :
    (e.strategyEquiv i).symm (e.strategyEquiv i s) = s :=
  (e.strategyEquiv i).symm_apply_apply s

example {U : Type*} (game : ExtensiveGame N U) :
    game.unfold.toArena = game.toArena.unfoldFrom game.init := by simp

end Restriction

namespace ControlledClients

-- At false, the player selects the next state. At true, chance always returns to false.
private def observed : ControlledObservedGame Unit where
  base := {
    State := Bool
    Action := fun _ => Bool
    init := false
    mover := fun s => if s then none else some ()
    next := fun _ a => a }
  Observation := fun _ => Unit
  PublicObservation := Unit
  observe := fun _ _ => ()
  publicObserve := fun _ => ()
  publicOf := fun _ _ => ()
  observe_public := fun _ _ => rfl
  InfoState := fun _ => Unit
  infoObserve := fun _ _ => ()
  infoAt := fun _ _ _ _ => ()
  infoAt_observe := fun _ _ _ _ => rfl
  InfoAction := fun _ _ => Bool
  actionEquiv := fun _ _ _ _ => Equiv.refl _

private def game : DiscreteControlledObservedChanceGame Unit :=
  .withChanceKernel observed (fun _ _ => FiniteLaw.pure false)

private instance (s : game.observed.base.State) : Decidable (game.observed.base.isTerminal s) :=
  isFalse fun h => h.false false

private def start : game.observed.base.History :=
  Arena.HistoryFrom.nil _ _

private def endpoints (choice : Bool) (fuel : ℕ) : List Bool :=
  let profile : game.BehavioralProfile := fun _ _ => FiniteLaw.pure choice
  let law := game.behavioralCertifiedExecutionLaw.historyLaw profile start fuel
  law.atoms.map fun atom => atom.1.1

example : endpoints false 1 = [false] := by decide +kernel
example : endpoints true 1 = [true] := by decide +kernel
example : endpoints true 2 = [false] := by decide +kernel

end ControlledClients
