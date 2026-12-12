/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/

import EconCSLib.GameTheory.ExtensiveGame.Interface.Execution.Finite
import EconCSLib.GameTheory.ExtensiveGame.StochasticGameTree
import Mathlib.Data.Finset.Lattice.Fold
import Mathlib.Tactic.NormNum
import Mathlib.Logic.Equiv.Bool
import EconCSLib.GameTheory.ExtensiveGame.ImperfectInformation
import EconCSLib.GameTheory.ExtensiveGame.Relations.Discrete.KernelWeakSimulation
import EconCSLib.GameTheory.ExtensiveGame.Relations.Discrete.StochasticNaturality

/-!
# Clients of the structural, execution and relation layers

Two states encode the same information-set choice with opposite bits.
The next examples distinguish impossible observations from zero reward
and exercise history transport and stochastic action matching. The stochastic
tree tests compute sufficient fuel and prove stability beyond that bound.
-/

namespace ExtensiveGameClients

/-- One player sees one information set. The state determines the encoding
of the action, which the player cannot observe. -/
private abbrev game : FiniteImperfectGame Unit Unit where
  State := Bool
  InfoSet := Unit
  InfoAction := fun _ => Bool
  Action := fun _ => Bool
  next := fun state _ => !state
  init := false
  mover := fun _ => some ()
  info := fun _ => some ()
  actionEquiv := fun state _ _ => if state then Equiv.boolNot else Equiv.refl _
  payoff := fun _ _ => ()

private def choose : game.PureStrategy () := fun _ => true

example : FiniteImperfectGame.PureStrategy.actionAt game choose
    (s := false) (k := ()) rfl rfl = true := rfl

example : FiniteImperfectGame.PureStrategy.actionAt game choose
    (s := true) (k := ()) rfl rfl = false := rfl

example (σ : game.PureStrategy ()) :
    FiniteImperfectGame.PureStrategy.actionAt game σ (s := false) (k := ()) rfl rfl =
      !(FiniteImperfectGame.PureStrategy.actionAt game σ (s := true) (k := ()) rfl rfl) :=
  game.actionAt_same_info σ (s := false) (t := true) (k := ()) rfl rfl rfl rfl

open FiniteConditionalContinuation

example : expectRat (FiniteLaw.pure true) id false FiniteLaw.pure (fun _ => 0) = none := by
  rw [expectRat_eq_none_iff]
  simp [FiniteLaw.eventMass, FiniteLaw.pure]

example : expectRat (FiniteLaw.pure true) id true FiniteLaw.pure (fun _ => 0) = some 0 := by
  rw [expectRat_bayes]
  · simp [FiniteLaw.expectRat, FiniteLaw.pure]
  · simp [FiniteLaw.FiberPossible, FiniteLaw.eventMass, FiniteLaw.pure]

example {A B C : Arena} (f : A.Hom B) (g : B.Hom C) {s t : A.State}
    (h : A.History s t) :
    (g.comp f).mapHistory h = g.mapHistory (f.mapHistory h) :=
  Arena.Hom.comp_mapHistory g f h

example {A : KernelArena} (s : A.State) (a : A.Action s) :
    ((KernelArena.Hom.id A).toSimulation.match_action
      (s := s) (t := s) rfl a).1 = a := rfl

section StochasticFuel

open StochasticGameTree

variable {N : Type*}

-- Every branch pays one unit of fuel for the leaf as well as one per edge.
private def sufficientFuel : StochasticGameTree N → ℕ
  | .Leaf _ => 1
  | .Player _ _ child | .Chance _ child _ =>
      (Finset.univ.sup fun a => sufficientFuel (child a)) + 1

private theorem stable (tree : StochasticGameTree N) (policy : Policy N)
    (path : List ℕ) (i : N) (m n : ℕ) (hm : sufficientFuel tree ≤ m)
    (hn : sufficientFuel tree ≤ n) :
    expectedPayoffWithFuel m policy path tree i =
      expectedPayoffWithFuel n policy path tree i := by
  induction tree generalizing m n path with
  | Leaf payoff =>
    cases m <;> cases n <;> simp_all [sufficientFuel, expectedPayoffWithFuel]
  | Player mover arity child ih =>
    cases m <;> cases n <;> simp [sufficientFuel] at hm hn
    exact ih _ _ _ _ (hm _) (hn _)
  | Chance arity child law ih =>
    cases m <;> cases n <;> simp [sufficientFuel] at hm hn
    rw [expectedPayoffWithFuel, expectedPayoffWithFuel]
    apply congrArg List.sum
    apply List.map_congr_left
    intro atom _
    exact congrArg ((atom.2 : ℝ) * ·) (ih atom.1 _ _ _ (hm _) (hn _))

example (tree : StochasticGameTree N) (policy : Policy N) (i : N)
    (n : ℕ) (hn : sufficientFuel tree ≤ n) :
    expectedPayoffAtFuel n policy tree i =
      expectedPayoffAtFuel (sufficientFuel tree) policy tree i :=
  stable tree policy [] i n _ hn le_rfl

example (payoff : N → ℝ) (i : N) :
    expectedPayoffAtFuel 0 headPolicy (.Leaf payoff) i = 0 := rfl

example (payoff : N → ℝ) (i : N) :
    expectedPayoffAtFuel 1 headPolicy (.Leaf payoff) i = payoff i := rfl

private def lottery : StochasticGameTree Unit :=
  .Chance 1 (fun a => .Leaf fun _ => if a = 0 then 2 else 6)
    ⟨[(0, 1/4), (1, 3/4)], by norm_num⟩

example : expectedPayoffAtFuel 1 headPolicy lottery () = 0 := by
  norm_num [expectedPayoffAtFuel, expectedPayoffWithFuel, lottery]

example : expectedPayoffAtFuel 2 headPolicy lottery () = 5 := by
  norm_num [expectedPayoffAtFuel, expectedPayoffWithFuel, lottery]

end StochasticFuel

end ExtensiveGameClients
