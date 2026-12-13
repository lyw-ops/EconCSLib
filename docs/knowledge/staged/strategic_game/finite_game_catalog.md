---
id: game_theory.strategic_game.finite_game_catalog
primary_topic: game_theory.strategic_game
topics:
  - game_theory.strategic_game
  - game_theory.strategic_game.core
title: Finite Game Catalog
kind: definition
status: staged
uses:
  - game_theory.extensive_game.perfect_information.kuhn_spe_existence_no_chance
  - game_theory.extensive_game.perfect_information.zermelo_determinacy
  - math.minimax.loomis_theorem
  - game_theory.strategic_game.zero_sum.matrix_game_nash_equilibrium
  - game_theory.strategic_game.equilibrium.nash_existence_finite_games
verification:
  definition: accepted
tags:
  - finite-game
  - index
  - catalog
---

# Finite Game Catalog

This catalog pairs finite-game results with their Lean implementations and
identifies the parts of the mathematical statements that remain to be formalized.

## Catalog

- **Kuhn's SPE existence without chance.** For each fixed finite `GameTree`,
  `GameTree.Kuhn_exists_occurrencePureSPE` gives a pure subgame-perfect
  equilibrium by backward induction. A player can choose differently at
  distinct histories that reach the same subtree. The proof assumes decidable
  player equality and a total preorder on payoffs.
  `GameTree.Kuhn_exists_globalEndpointSPE` covers structural policies that
  make the same choice at equal subtree values. Both models identify equal
  children of one node as a single action. The general theorem for arbitrary
  labeled games still needs a translation that preserves distinct moves.
  See [[node:game_theory.extensive_game.perfect_information.kuhn_spe_existence_no_chance]].

- **Zermelo's determinacy.** For a fixed two-player zero-sum `GameTree`
  with rational payoffs, `GameTree.optStrategy` is a saddle point against
  unilateral deviations by structural policies. The value to player 0 is
  `GameTree.value₀ g`. See `GameTree.zermelo_determinacy` in
  `EconCSLib.GameTheory.ExtensiveGame.Zermelo` and
  [[node:game_theory.extensive_game.perfect_information.zermelo_determinacy]].

- **Backward-induction value** — the `value` function assigns a payoff vector
  to every node by backward induction; `valueList` is the mutually recursive
  helper over lists of subtrees.
  Lean: `EconCSLib.GameTheory.ExtensiveGame.BackwardInduction :: GameTree.value`,
  `GameTree.valueList`.

- **Loomis minimax** — every finite matrix game over `ℝ` satisfies
  `max_x min_y xᵀAy = min_y max_x xᵀAy`, proved by the simplified Loomis
  induction on `|I| + |J|`.
  Lean: `EconCSLib.Math.Minimax.LoomisGeneral :: LoomisGeneral.minmax_from_general`
  (the `B = 𝟙` corollary of the general Loomis theorem).
  Knowledge nodes: [[math.minimax.loomis_theorem]],
  [[math.minimax.minimax_from_loomis]].

- **Ordered-field minimax** — the von Neumann minimax theorem over any
  linearly ordered field, via symmetrisation (an independent route to the
  same equality).
  Lean: `EconCSLib.Math.Minimax.Minimax :: Minimax.minimax`.

- **Matrix-game mixed Nash (Loomis route)** — every finite 2-player zero-sum
  matrix game has a mixed Nash equilibrium, derived from the Loomis minimax
  saddle point.
  Lean: `EconCSLib.StrategicGame.MatrixGameNash ::
  MatrixGame.exists_mixed_nash_equilibrium`.
  Knowledge node: [[game_theory.strategic_game.zero_sum.matrix_game_nash_equilibrium]].

- **General n-player finite Nash (Brouwer route)** — every finite strategic
  game has a mixed Nash equilibrium (Nash 1951).
  Lean: planned — `EconCSLib.StrategicGame.Nash ::
  exists_mixed_nash_equilibrium_finite` (see SG-L2 #199).
  Knowledge node: [[game_theory.strategic_game.equilibrium.nash_existence_finite_games]].

## Scope

This catalog covers finite games. With chance moves, the target is a pure
SPE for the players, with Nature's probabilities fixed. The induction step
averages numerical utilities at chance nodes. For preferences over lotteries,
this requires an expected utility representation. The general target remains
a proof gap in
[[node:game_theory.extensive_game.perfect_information.kuhn_spe_existence_with_chance]].

## See also

- [[game_theory.extensive_game.theorems_catalog]] — comprehensive index of extensive-game theorems and their Lean locations.

## References

- [MSZ, Ch. 3, 4] Maschler, Solan, and Zamir, *Game Theory*.
- [MFoGT, §§2.3, 4.6, 6.2] Laraki, Renault, and Sorin,
  *Mathematical Foundations of Game Theory*.
