# Game forms and effective probability

A player chooses a Boolean. One implementation returns a single atom of
weight one at the chosen outcome. For a winning choice, a second implementation
returns two winning atoms of weight one half and a losing atom of weight zero.
The two lists have different lengths. Both give the same expected payoff
for every rational reward on outcomes. This example is checked in
[`GameFormClients.lean`](../../tests/GameFormClients.lean).

## Choosing a realization relation

| API | What must agree | When to use it |
|---|---|---|
| `GameForm` | Deterministic outcomes after applying the outcome map | Pure evaluation and strategy changes |
| `LawGameForm.RealizesVia` | The entire pushed-forward finite law, including its atom list | Exact execution and clients inspecting the representation |
| `LawGameForm.RealizesInDistribution` | All rational expectations after pushforward | Reordered atoms, repeated outcomes and insertions of zero mass |

Exact realization implies realization in distribution. Both relations compose.
The distributional comparison uses `FiniteLaw.Equivalent` and needs neither an
enumeration of outcomes nor a decision procedure for equality on outcomes.

For expected rational payoffs, `LawGameForm.IsNash.map_of_realizesInDistribution`
transfers a source equilibrium to a target profile. The hypotheses compare
the two profile laws and require every unilateral target deviation to have
a matching source deviation for that player. The proof compares the payoff of
each such pair. The source payoff uses the target reward after the outcome map.

The test also exhibits a source that always returns false. At the profile
choosing false, its law agrees with that of a player who can change the result
to true. If true pays one and false pays zero, only the first profile is an
equilibrium. This is why comparing the original profiles alone is insufficient.

## Continuations

`ContinuationGameForm` uses one complete strategy profile across all roots.
`IsNashOnRoots` checks the caller's declared set. Identifying this set with
all proper subgames needs a separate argument about the game representation.
`IndexedContinuationGameForm` adds a semantic index, for example a horizon.
The opt-in `EconCSLib.GameTheory.GameForm.LimitSPE` module gives a limit result
under pointwise convergence of each unilateral deviation at each declared
root. Choosing the current strategy as the deviation covers the original
payoff. The older uniform error certificate is sufficient and covers even
undeclared roots. In the growing family in the tests, root `r > 0` has its
exact payoff once `n ≥ r`. At every horizon the winner still loses one unit
at root `n + 1`, which precludes uniform convergence.
The caller supplies the finite payoffs. In the positive example, the actual
Boolean outcome earns zero for false and `1 + 1/(n+1)` for true. The error
bound `1/(n+1)` works for both choices and tends to zero.
[`GameFormLimit.lean`](../../tests/GameFormLimit.lean) gives a counterexample
with a different, unrelated infinite payoff. Every finite horizon favors
false, while the infinite payoff favors true.

## Effective queries

The stable import includes `EconCSLib.Math.Probability.Effective`. A
`RatOracle` answers precision requests with rational enclosures. A concrete
backend computes the exact uniform probability of a finite union of closed
rational intervals in the unit interval. It clips bounds and uses
inclusion-exclusion. Repeated and overlapping intervals do not double-count
mass. The reference algorithm can take exponential time in the number of
intervals.

An `EffectiveKernel` must express each pulled-back indicator as a finite
rational combination of constants and coded source indicators. The uniform
kernel returns a constant for each event. A general measurable transition
probability need not have such a representation.

Use `EconCSLib.Math.Probability.Effective.Analytic` to connect these queries
to measures, kernels and integrals. In particular,
`EffectiveProbability.UniformUnitInterval.expectRat_eq_integral` proves the
rational result for a certified simple observable agrees with its volume
integral. A finite list of intervals describes an event of a continuous law.
It does not turn the uniform distribution into a finitely supported law.

`EconCSLib.Math.DependentFiber` supplies the independent equivalences needed
when the types of available actions vary with their indices. These helpers
import only Mathlib.
