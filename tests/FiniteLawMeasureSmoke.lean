/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/

import EconCSLib.Math.Probability.FiniteLaw.Measure

/-! Regression checks for the opt-in analytic bridge, independent of the
executable aggregate. Repeated occurrences must induce the same measure as a
point law; the integral must agree with exact rational expectation. -/

open MeasureTheory

namespace FiniteLawMeasureSmoke

variable {α : Type*}

local notation "μ[" atoms "]" =>
  List.foldr (fun (atom : _ × ℚ≥0) rest =>
    ((Prod.snd atom : ℚ≥0) : ENNReal) • Measure.dirac (Prod.fst atom) + rest) 0 atoms

private def repeated (x : α) : FiniteLaw α where
  atoms := [(x, 1 / 4), (x, 0), (x, 3 / 4)]
  normalized := by norm_num

private theorem repeated_equivalent (x : α) :
    (repeated x).Equivalent (FiniteLaw.pure x) := by
  intro value
  change (1 / 4 : ℚ) * value x + (0 * value x + ((3 / 4 : ℚ) * value x + 0)) =
    1 * value x + 0
  ring

variable [MeasurableSpace α]

example (x : α) : μ[(repeated x).atoms] = Measure.dirac x :=
  (FiniteLaw.measure_eq_of_equivalent (repeated_equivalent x)).trans
    (FiniteLaw.measure_pure x)

example (x : α) : IsProbabilityMeasure μ[(repeated x).atoms] :=
  (repeated x).measure_isProbability

example [MeasurableSingletonClass α] (x : α) (value : α → ℚ) :
    (∫ a, (value a : ℝ) ∂μ[(repeated x).atoms]) = (value x : ℝ) := by
  rw [FiniteLaw.integral_measure_eq_expectRat]
  have h : (repeated x).expectRat value = value x :=
    ((repeated_equivalent x) value).trans (FiniteLaw.expectRat_pure x value)
  exact congrArg (fun q : ℚ => (q : ℝ)) h

end FiniteLawMeasureSmoke
