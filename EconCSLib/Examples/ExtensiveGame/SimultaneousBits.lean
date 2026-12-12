/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

public import EconCSLib.GameTheory.ExtensiveGame.FOSG.Sequentialization.Core
import Mathlib.Tactic.FinCases
import Mathlib.Tactic.NormNum

/-!
# Repeated simultaneous bits with random stopping

Two players submit bits simultaneously. With probability one half they play
again. Otherwise the game stops and player zero wins on a match. While the
game runs, a player sees just the number of completed rounds. We exhibit a
serialized decision for each player at every round and invert behavioral
strategy restriction, even though player one moves after player zero.
Adding a redundant Boolean tag that is always false at decisions destroys
injectivity of restriction. We exhibit two distinct strategies with the same
compiled image.
-/

@[expose] public section

open ExtensiveGame ExtensiveGame.FOSG.Sequentialization

namespace Examples.SimultaneousBits

/-- The live world is `none`. A terminal world records the winner. -/
abbrev coins : FOSG (Fin 2) ℕ where
  WorldState := Option (Fin 2)
  PlayerAction _ world := match world with
    | none => Bool
    | some _ => Empty
  init := FiniteLaw.pure none
  transition
    | none, bits =>
      { atoms := [(none, 1 / 2), (some (if bits 0 = bits 1 then 0 else 1), 1 / 2)]
        normalized := by norm_num }
    | some _, bits => nomatch bits 0
  Observation := fun _ => Unit
  PublicObservation := Unit
  observe := fun _ _ _ _ => ()
  publicObserve := fun _ _ _ => ()
  publicOf := fun _ _ => ()
  observe_public := fun _ _ _ _ => rfl
  isTerminal world := world.isSome
  terminal_iff := by
    intro world
    cases world with
    | none => exact ⟨by simp, fun h => (h.false (fun _ => false)).elim⟩
    | some => exact ⟨fun _ => ⟨fun bits => nomatch bits 0⟩, fun _ => rfl⟩
  payoff world i := if world = some i then 1 else 0

/-- Decide whether the winner has been recorded. -/
instance (world : coins.WorldState) : Decidable (coins.isTerminal world) :=
  inferInstanceAs (Decidable (world.isSome = true))

/-- A player's information consists of one unit signal for each previous round. -/
abbrev model : coins.DecisionModel where
  InfoState := fun _ => List Unit
  infoAt h _ i := coins.privateObservations i h.2
  infoObserve _ := id
  infoAt_observe _ _ _ := rfl
  InfoAction _ _ := Bool
  actionEquiv := by
    rintro ⟨world, _⟩ h _
    cases world with
    | none => exact Equiv.refl _
    | some => exact (h rfl).elim

/-- The observed game after serializing the two hidden choices. -/
abbrev target := (observedChanceGameCore coins model (fun _ => 0)).observed

-- Following any number of restarts gives a genuine player-zero history.
private theorem reaches (i : Fin 2) (signals : List Unit) :
    ∃ path : coins.History none,
      coins.privateObservations i path = signals ∧
      Nonempty (target.base.toArena.History target.base.init
        (boundary coins ⟨none, path⟩)) := by
  induction signals using List.reverseRecOn with
  | nil =>
    refine ⟨FOSG.History.initial (G := coins) none, rfl, ⟨(Arena.History.nil :
      target.base.toArena.History target.base.init target.base.init).snoc none⟩⟩
  | append_singleton signals u ih =>
    obtain ⟨path, hs, ⟨serialized⟩⟩ := ih
    refine ⟨.snoc path _ none, ?_, ⟨((serialized.snoc false).snoc false).snoc none⟩⟩
    rw [FOSG.privateObservations, hs]

/-- Both players have a genuine serialized decision at every signal history. -/
theorem represented : target.AllDecisionInfoRepresented := by
  intro i signals
  obtain ⟨path, hs, ⟨serialized⟩⟩ := reaches i signals
  fin_cases i
  · exact ⟨⟨⟨_, serialized⟩, rfl, ⟨false⟩, hs⟩⟩
  · exact ⟨⟨⟨_, serialized.snoc true⟩, rfl, ⟨false⟩, hs⟩⟩

/-- Restriction to actual serialized decisions preserves all behavioral choices. -/
def strategyEquivalence :
    BehavioralStrategyEquivalence coins model (fun _ => 0) (fun _ => True) :=
  .ofAllDecisionInfoRepresented coins model _ _ represented

/-- An unused tag doubles the information space without changing legal moves. -/
abbrev padded : coins.DecisionModel where
  InfoState := fun _ => List Unit × Bool
  infoObserve _ x := x.1
  infoAt h ht i := (model.infoAt h ht i, false)
  infoAt_observe _ _ _ := rfl
  InfoAction _ _ := Bool
  actionEquiv := model.actionEquiv

private theorem tag_false (s : State coins) (i : Fin 2) (hm : mover coins s = some i) :
    (infoAt coins padded s i hm).2 = false := by
  cases s with
  | root | terminal | chance => simp [mover] at hm
  | player _ _ count hc _ =>
    have hi := Option.some.inj hm
    subst i
    rfl

/-- Two strategies differing only at the unused tag compile to the same strategy. -/
theorem padded_not_injective (i : Fin 2) :
    ¬ Function.Injective (serializedObservedBehavioralStrategy coins padded
      (fun _ => 0) (fun _ => True) i) := by
  intro hinj
  let constant : padded.BehavioralStrategy i := fun _ => FiniteLaw.pure false
  let tagged : padded.BehavioralStrategy i := fun info => FiniteLaw.pure info.2
  have heq : constant = tagged := by
    apply hinj
    funext information
    obtain ⟨info, ⟨w⟩⟩ := information
    change FiniteLaw.pure false = FiniteLaw.pure info.2
    exact congrArg FiniteLaw.pure
      ((congrArg Prod.snd w.infoAt_eq).symm.trans (tag_false w.history.1 i w.mover)).symm
  have := congrArg (fun strategy : padded.BehavioralStrategy i =>
    (strategy ([], true)).atoms) heq
  simp [constant, tagged, FiniteLaw.pure] at this

end Examples.SimultaneousBits
