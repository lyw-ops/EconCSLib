/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/
module

import EconCSLib.GameTheory.GameForm.LimitSPE
import Mathlib.Analysis.SpecificLimits.Basic
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum

/-!
# Boundary regression for finite-to-infinite Nash on declared roots

A horizon-dependent, nonconstant finite payoff strictly selects one strategy
at every fuel, while an unrelated infinite payoff strictly selects the other.
This proves that convergence assumptions in finite-to-infinite transfer of
Nash optimality on declared roots cannot be omitted. The positive example
instead pays a vanishing bonus on the winning outcome and uses the limit theorem.
-/

namespace GameFormLimit

/-- One-player family used to expose the missing-convergence boundary. -/
def boundaryForm : IndexedContinuationGameForm (Fin 1) where
  Strategy := fun _ => Bool
  Horizon := ℕ
  Root := Unit
  IsDeclaredRoot := fun _ => True
  Outcome := Bool
  outcome := fun _ _ profile => profile 0

/-- Every finite evaluator strictly favors `false`, with a horizon-dependent
margin. -/
def finitePayoff
    (n : ℕ) (_ : Unit) (profile : (i : Fin 1) → Bool)
    (_ : Fin 1) : ℝ :=
  if profile 0 = true then -((n : ℝ) + 1) else (n : ℝ) + 1

/-- The infinite evaluator reverses the preference and strictly favors
`true`. -/
def infinitePayoff
    (_ : Unit) (profile : (i : Fin 1) → Bool)
    (_ : Fin 1) : ℝ :=
  if profile 0 = true then 1 else 0

/-- Candidate profile selected by every finite evaluator. -/
def finiteWinner : (i : Fin 1) → Bool :=
  fun _ => false

/-- The candidate is Nash on every declared root for every finite evaluator. -/
theorem finiteWinner_isNashOnRoots_at_every_fuel :
    ∀ n,
      boundaryForm.IsNashOnRootsForPayoff
        (finitePayoff n) finiteWinner := by
  intro n root hroot i deviation
  have hi : i = 0 := Fin.eq_zero i
  subst i
  cases deviation
  · simp [finitePayoff, finiteWinner, Function.update]
  · simp [finitePayoff, finiteWinner, Function.update]
    have hn : (0 : ℝ) ≤ n := Nat.cast_nonneg n
    linarith

/-- The same candidate is not Nash on the declared root for the unrelated
infinite evaluator. -/
theorem finiteWinner_not_infiniteNashOnRoots :
    ¬ boundaryForm.IsNashOnRootsForPayoff
        infinitePayoff finiteWinner := by
  intro h
  have hdeviation := h () trivial 0 true
  norm_num [infinitePayoff, finiteWinner, Function.update] at hdeviation

/-- Finite-index Nash on every declared root does not imply its infinite-payoff
counterpart without a convergence hypothesis relating the payoff families. -/
theorem finiteNashOnRoots_does_not_imply_infiniteNashOnRoots :
    ¬ ((∀ n,
          boundaryForm.IsNashOnRootsForPayoff
            (finitePayoff n) finiteWinner) →
        boundaryForm.IsNashOnRootsForPayoff
          infinitePayoff finiteWinner) := by
  intro himp
  exact
    finiteWinner_not_infiniteNashOnRoots
      (himp finiteWinner_isNashOnRoots_at_every_fuel)

/-- Give the winning outcome an extra reward which vanishes as the horizon grows. -/
private def outcomePayoff (bonus : ℕ → ℝ) (n : ℕ) (root : Unit)
    (profile : (i : Fin 1) → Bool) (_ : Fin 1) : ℝ :=
  let won : Bool := boundaryForm.outcome n root profile
  if won then 1 + bonus n else 0

private lemma payoff_error (bonus : ℕ → ℝ) (n : ℕ) (hn : 0 ≤ bonus n)
    (root : Unit) (profile : (i : Fin 1) → Bool) (i : Fin 1) :
    |outcomePayoff bonus n root profile i - infinitePayoff root profile i| ≤ bonus n := by
  cases h : profile 0 <;>
    simp [outcomePayoff, boundaryForm, infinitePayoff, h, abs_of_nonneg hn, hn]

-- The declared root is inhabited and switching to false forfeits the entire reward.
example : boundaryForm.IsNashOnRootsForPayoff infinitePayoff (fun _ => true) := by
  let bonus : ℕ → ℝ := fun n => 1 / ((n : ℝ) + 1)
  have hbonus (n : ℕ) : 0 ≤ bonus n := by unfold bonus; positivity
  apply boundaryForm.isNashOnRootsForInfinitePayoff_of_uniformDeviationConvergence
    (outcomePayoff bonus) infinitePayoff _ bonus
  · refine ⟨hbonus, tendsto_one_div_add_atTop_nhds_zero_nat, ?_⟩
    intro n root i deviation
    exact ⟨payoff_error bonus n (hbonus n) root _ i, payoff_error bonus n (hbonus n) root _ i⟩
  · intro n root _ i deviation
    obtain rfl := Fin.eq_zero i
    cases deviation <;> simp [outcomePayoff, boundaryForm, Function.update]
    exact add_nonneg zero_le_one (hbonus n)

/-- Only positive root indices are declared. The evaluator learns one more root per step. -/
private abbrev growingForm : IndexedContinuationGameForm (Fin 1) where
  Strategy := fun _ => Bool
  Horizon := ℕ
  Root := ℕ
  IsDeclaredRoot r := 0 < r
  Outcome := Bool
  outcome n r profile := decide (0 < r ∧ r ≤ n) && profile 0

private def truncated (n r : ℕ) (profile : growingForm.Profile) (_ : Fin 1) : ℝ :=
  if (growingForm.outcome n r profile : Bool) then 1 else 0

private def limit (_ : ℕ) (profile : growingForm.Profile) (_ : Fin 1) : ℝ :=
  if (profile 0 : Bool) then 1 else 0

private def winner : growingForm.Profile := fun _ => true

-- Each declared root eventually has its exact payoff. Root zero never does for the winner.
example : growingForm.IsNashOnRootsForPayoff limit winner := by
  apply growingForm.isNashOnRootsForInfinitePayoff_of_tendsto truncated
  · intro r hr i deviation
    apply tendsto_atTop_of_eventually_const (i₀ := (r : ℕ))
    intro n hn
    change 0 < r at hr
    simp [truncated, limit, growingForm, hr, hn]
  · intro n r _ i deviation
    obtain rfl := Fin.eq_zero i
    change Bool at deviation
    cases deviation <;> simp [truncated, winner, Function.update]
    split <;> norm_num

-- Even among declared roots, the payoff error at root n + 1 is always one.
example : ¬ ∃ error, growingForm.UniformDeviationConvergenceAt truncated limit winner error := by
  rintro ⟨error, _, hlim, hbound⟩
  have hlarge (n : ℕ) : 1 ≤ error n := by
    simpa [truncated, growingForm, winner, limit] using (hbound n (n + 1) 0 true).1
  exact one_pos.not_ge (le_of_tendsto_of_tendsto' tendsto_const_nhds hlim hlarge)

end GameFormLimit
