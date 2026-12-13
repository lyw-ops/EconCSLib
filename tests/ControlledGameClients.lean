/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

import EconCSLib.GameTheory.ExtensiveGame.Observed.Controlled.Morphism
import EconCSLib.GameTheory.ExtensiveGame.Observed.Controlled.Law.DiscretePath
import EconCSLib.GameTheory.ExtensiveGame.Execution.History
import Mathlib.Logic.Equiv.Bool

/-!
# Controlled-game clients

Restriction is reversible when each declared information state occurs. A two-state
game checks that a behavioral choice and a chance kernel act on successive histories.
A one-step game reverses abstract action labels and transports both terminal rewards.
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

namespace LabelSwap

open ExtensiveGame.ControlledObservedGame

-- One actual decision, followed by the terminal state recording its concrete bit.
private abbrev board : ControlledGame Unit where
  State := Option Bool
  Action
    | none => Bool
    | some _ => Empty
  next
    | none, b => some b
  init := none
  mover := fun _ => some ()

private instance (s : board.State) : Decidable (board.isTerminal s) := by
  cases s
  · exact isFalse fun h => h.false false
  · exact isTrue ⟨Empty.elim⟩

private def realize (code : Bool ≃ Bool) :
    (s : board.State) → board.toArena.IsDecision s → (Bool ≃ board.Action s)
  | none, _ => code
  | some _, h => (not_nonempty_iff.mpr (inferInstance : IsEmpty Empty) h).elim

private abbrev presentation (code : Bool ≃ Bool) : ControlledObservedGame Unit where
  base := board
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
  actionEquiv := fun h _ _ => realize code h.1

private abbrev source := presentation (Equiv.refl _)
private abbrev target := presentation Equiv.boolNot

-- Swapping the abstract labels cancels the target's reversed concrete encoding.
private def swap : source.Iso target where
  historyIso := Arena.Iso.refl _
  map_init := rfl
  map_mover := fun _ => rfl
  observationEquiv := fun _ => Equiv.refl _
  map_observe := fun _ _ => rfl
  publicEquiv := Equiv.refl _
  map_publicObserve := fun _ => rfl
  map_publicOf := fun _ _ => rfl
  infoStateEquiv := fun _ => Equiv.refl _
  map_infoObserve := fun _ _ => rfl
  infoActionEquiv := fun _ _ => Equiv.boolNot
  map_infoAt := fun _ _ _ _ _ _ => rfl
  map_infoActionAt := by
    rintro ⟨s, h⟩ i _ hs _ _ b
    cases s with
    | none => exact Bool.not_not b
    | some _ => exact (not_nonempty_iff.mpr (inferInstance : IsEmpty Empty) hs).elim

private def root : board.History := Arena.HistoryFrom.nil _ _
private theorem decision : board.toArena.IsDecision root.1 := ⟨false⟩
private theorem deterministic : board.NoChanceOnHistories := fun _ _ => ⟨(), rfl⟩
private def choose (b : Bool) : source.PureProfile := fun _ _ => b

example (b : Bool) :
    swap.mapProfile (choose b) () (target.representedInfoAt root () rfl decision) = !b := rfl

example (b : Bool) :
    PureProfile.actionAt target (swap.mapProfile (choose b)) root () rfl decision = b :=
  swap.map_actionAt (choose b) root () rfl decision rfl decision

private def reward : board.toArena.TerminalOutcome board.init ℕ :=
  fun h => if h.1.1 = some true then 7 else 2

private theorem ends (code : Bool ≃ Bool) (p : (presentation code).PureProfile) :
    (presentation code).PureTerminatesAtFuel p deterministic root 1 :=
  ⟨Empty.elim⟩

-- Both rewards are reachable. Carry the payoff through the compatibility theorem.
example (b : Bool) :
    target.terminalOutcomeFrom reward (swap.mapProfile (choose b)) deterministic root 1
        (ends _ _) = if b then 7 else 2 := by
  refine (swap.map_terminalOutcomeFrom reward reward (fun _ => rfl) (choose b)
    deterministic deterministic root 1 1 (ends _ _) (ends _ _)).trans ?_
  cases b <;> rfl

end LabelSwap
