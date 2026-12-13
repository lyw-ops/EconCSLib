---
id: game_theory.extensive_game.theorems_catalog
title: Extensive-Game Theorems Catalog
kind: definition
status: staged
primary_topic: game_theory.extensive_game
topics:
  - game_theory.extensive_game
  - game_theory.extensive_game.perfect_information
uses:
  - game_theory.extensive_game.perfect_information.kuhn_spe_existence_no_chance
  - game_theory.extensive_game.perfect_information.zermelo_determinacy
  - game_theory.extensive_game.perfect_information.subgame_perfect_equilibrium
  - game_theory.extensive_game.perfect_information.spe_implies_nash
verification:
  definition: accepted
  proof: not_applicable
tags:
  - extensive-game
  - catalog
  - subgame-perfect-equilibrium
  - backward-induction
  - normal-form-reduction
---

# Extensive-Game Theorems Catalog

This catalog lists mathematical results for **extensive-form games**.
Each entry describes the scope of the corresponding Lean proofs or records
a remaining formalization target.

For the analogous strategic-game / zero-sum catalog see
[[game_theory.strategic_game.finite_game_catalog]].

---

## Catalog

### 1. Kuhn's SPE Existence (no chance)

**General statement.** Every finite perfect-information game without chance
moves has a pure subgame-perfect equilibrium.

**Proved for a fixed tree.** In the occurrence model of a finite `GameTree`,
backward induction gives one pure profile that is Nash at every legal
history. Unilateral deviations may choose differently at distinct histories
ending in equal subtrees. Existence assumes decidable player equality and a
total payoff preorder. The explicit construction also takes a decision
procedure for payoff comparison, which the existence proof supplies classically.

**Structural policies.** A global endpoint policy makes the same choice at
equal subtree values. The global theorem compares such policies at every
tree value, with deviations subject to the same restriction.

| Field | Value |
|-------|-------|
| Knowledge node | [[node:game_theory.extensive_game.perfect_information.kuhn_spe_existence_no_chance]] |
| Occurrence module | `EconCSLib.GameTheory.ExtensiveGame.Compiler.GameTreeOccurrenceObserved` |
| Occurrence results | `GameTree.occurrenceBackwardInductionProfile_isPureStandardSubgamePerfect`, `GameTree.Kuhn_exists_occurrencePureSPE` |
| Structural module | `EconCSLib.GameTheory.ExtensiveGame.GameTreeSPE` |
| Structural results | `GameTree.optStrategy_isGlobalEndpointSubgamePerfect`, `GameTree.Kuhn_exists_globalEndpointSPE` |
| Remaining gap | Actions are child values in both models. Equal siblings cannot represent distinct moves at the same node. A general translation preserving the positions and moves of arbitrary labeled games remains unproved. |

### 2. Kuhn's SPE Existence (with chance)

**Formalization target.** In a finite perfect-information game with fixed
chance probabilities, the players have a pure subgame-perfect equilibrium.
At a chance node, the continuation payoff is the expected payoff over the
successors. Real payoffs can be averaged directly. Preferences over
lotteries require an expected utility representation for this step.

| Field | Value |
|-------|-------|
| Knowledge node | [[node:game_theory.extensive_game.perfect_information.kuhn_spe_existence_with_chance]] |
| Status | The general existence proof with chance remains open in Lean. |

### 3. Zermelo's Determinacy

For a fixed two-player zero-sum `GameTree` with rational payoffs,
`GameTree.optStrategy` is a saddle point for structural policies.
Player 0 secures at least `GameTree.value₀ g` and player 1 holds player 0
to at most that value.
For any two-player tree with rational payoffs,
`GameTree.zermelo_exists_pure_globalEndpointSPE_on` and
`GameTree.zermelo_exists_pure_NE` give structural equilibrium existence.
Neither existence proof requires zero sum.

| Field | Value |
|-------|-------|
| Knowledge node | [[node:game_theory.extensive_game.perfect_information.zermelo_determinacy]] |
| Lean module | `EconCSLib.GameTheory.ExtensiveGame.Zermelo` |
| Lean declarations | `GameTree.zermelo_determinacy`, `GameTree.value₀_eq_outcome_and_zeroSum` |
| Status | formalized |

### 4. Backward-Induction Value Function

**Result:** The backward-induction recursion assigns a well-defined payoff
vector `value : GameTree N U → (N → U)` to every node of the game tree.

| Field | Value |
|-------|-------|
| Knowledge node | [[game_theory.extensive_game.perfect_information.zero_sum_perfect_information_value_no_chance]] |
| Lean module | `EconCSLib.GameTheory.ExtensiveGame.BackwardInduction` |
| Lean declarations | `value`, `valueList` |
| Status | formalized |

### 5. SPE Implies Nash

**General statement.** Every subgame-perfect equilibrium is a Nash
equilibrium of the whole game.

**Proved for pure profiles in observed games.** The standard SPE theorem
assumes no chance moves on histories, a complete system of lawful subgame
roots, a termination plan at each root and a preorder on utilities.
It also uses decidable player equality and terminal tests. The initial
history belongs to the system, so specializing the SPE condition there
gives Nash equilibrium of the initial game. In the occurrence model of
row 1, deviations can depend on the full history.

Completeness ensures that standard SPE tests every lawful root. The
initial-root argument alone also works for a selected system of lawful
roots containing the initial history. In that case the hypothesis is
subgame perfection relative to those roots.

**Structural policies.** Global endpoint optimality implies Nash equilibrium
at any chosen tree when both the profile and deviations use endpoint policies.

| Field | Value |
|-------|-------|
| Knowledge node | [[node:game_theory.extensive_game.perfect_information.spe_implies_nash]] |
| Observed-game module | `EconCSLib.GameTheory.ExtensiveGame.Observed.SPE` |
| Standard SPE | `ExtensiveGame.ObservedGame.IsPureStandardSubgamePerfect.isNashAtInit` |
| Relative SPE | `ExtensiveGame.ObservedGame.IsPureSubgamePerfectOn.isNashAtInit` |
| Structural module | `EconCSLib.GameTheory.ExtensiveGame.GameTreeNE` |
| Structural result | `GameTree.IsGlobalEndpointSubgamePerfect.toNE` |
| Remaining gap | The general implication beyond these strategy spaces and termination assumptions remains unverified in the knowledge node. |

### 6. Normal-Form Reduction

**Result:** The pure-strategy profiles of a game tree form a strategic game
(`toStrategicGame`); a profile is a Nash equilibrium of that strategic game
if and only if it is a Nash equilibrium at the root of the tree.

| Field | Value |
|-------|-------|
| Knowledge node | [[game_theory.extensive_game.normal_form.agent_normal_form]] |
| Lean module | `EconCSLib.GameTheory.ExtensiveGame.GameTreeStrategicForm` |
| Lean declarations | `GameTree.toStrategicGame`, `toStrategicGame_nash_iff_isNashAt` |
| Status | formalized |

### 7. Imperfect-Information Strategies

**Result:** Definition of information sets, pure strategies, and behavioral
strategies for games with imperfect information.

| Field | Value |
|-------|-------|
| Knowledge node | [[game_theory.extensive_game.imperfect_information.information_set]] |
| Lean module | `EconCSLib.GameTheory.ExtensiveGame.ImperfectInformation` |
| Lean declarations | see module |
| Status | staged (definitions in place; key theorems pending) |

### 8. Sequential Equilibrium

**Result:** Every finite extensive game with perfect recall has a sequential
equilibrium (Kreps–Wilson 1982).

| Field | Value |
|-------|-------|
| Knowledge node | [[game_theory.extensive_game.sequential_equilibrium]] |
| Lean module | pending — see EG-L4 [#182](https://github.com/gametheoryinlean/EconCSLib/issues/182) |
| Lean declarations | pending |
| Status | staged; pending EG-L4 #182 |

### 9. Behavioral ≡ Mixed Under Perfect Recall

**Result:** Under perfect recall every mixed strategy is outcome-equivalent to
a behavioral strategy (Kuhn 1953).

| Field | Value |
|-------|-------|
| Knowledge node | [[game_theory.extensive_game.isbell_behavioral_to_mixed]] |
| Lean module | pending — see EG-L2 [#180](https://github.com/gametheoryinlean/EconCSLib/issues/180) |
| Lean declarations | pending |
| Status | staged; pending EG-L2 #180 |

---

## Pending items

| Item | Remaining work |
|------|-----------|
| Kuhn without chance (row 1) | Preserve positions and distinct moves in a general encoding of labeled games. |
| Kuhn with chance (row 2) | Prove pure SPE existence with fixed chance probabilities. |
| SPE implies Nash (row 5) | Formalize the general implication beyond the models above. |
| Sequential equilibrium (row 8) | EG-L4 #182 |
| Behavioral ≡ mixed (row 9) | EG-L2 #180 |

## References

- Kuhn, H. W. (1953). "Extensive Games and the Problem of Information." In *Contributions to the Theory of Games, Vol. II*.
- [MFoGT, Ch. 6] Laraki, Renault, and Sorin, *Mathematical Foundations of Game Theory*.
- [MSZ, Ch. 3–4] Maschler, Solan, Zamir, *Game Theory*.
- Zermelo, E. (1913). "Über eine Anwendung der Mengenlehre auf die Theorie des Schachspiels."
