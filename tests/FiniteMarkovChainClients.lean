/-
Copyright (c) 2026 EconCSLib contributors. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
-/

import EconCSLib
import Lean.Elab.Command

/-!
# Public finite-chain clients

Exercise the executable chain API using only the stable aggregate. Keep the
analytic leaf, optional measure bridge and worked examples out of this import.
-/

open FiniteMarkovChain

run_cmd do
  let env ← Lean.getEnv
  for entry in env.header.modules do
    if entry.module == `EconCSLib.Math.Probability.FiniteLaw.Measure ||
       entry.module == `EconCSLib.Math.Probability.FiniteMarkovChain.Semantics ||
       (`EconCSLib.Examples).isPrefixOf entry.module then
      throwError "Unexpected import: {entry.module}"

variable {n m : ℕ} (C : Chain n m)

-- A scheduler can resume twice with the accumulated elapsed time.
example (a b c : ℕ) (i : Fin n) :
    ((C.run a i).bind (C.resume a b)).bind (C.resume (a + b) c) =
      C.run (a + (b + c)) i := by
  rw [← C.run_add, ← C.run_add, Nat.add_assoc]

-- A payoff client need only observe the resulting finite law.
example (a b : ℕ) (i : Fin n)
    (f : Chain.Result n m → ℚ) :
    (C.run (a + b) i).expectRat f =
      (C.run a i).expectRat (fun s => (C.resume a b s).expectRat f) := by
  rw [C.run_add, FiniteLaw.expectRat_bind]
