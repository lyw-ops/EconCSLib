---
id: game_theory.extensive_game.perfect_information.spe_implies_nash
title: Subgame-Perfect Equilibrium Implies Nash Equilibrium
kind: proposition
status: admitted
primary_topic: game_theory.extensive_game
topics:
  - game_theory.extensive_game
  - game_theory.extensive_game.perfect_information
uses:
  - game_theory.extensive_game.perfect_information.subgame_perfect_equilibrium
lean:
  modules:
    - EconCSLib.GameTheory.ExtensiveGame.GameTreeNE
    - EconCSLib.GameTheory.ExtensiveGame.Observed.SPE
  declarations:
    - GameTree.IsGlobalEndpointSubgamePerfect.toNE
    - ExtensiveGame.ObservedGame.IsPureStandardSubgamePerfect.isNashAtInit
verification:
  statement: accepted
  proof: gap
  alignment: pending
tags:
  - extensive-game
  - subgame-perfect-equilibrium
  - nash-equilibrium
---

# Subgame-Perfect Equilibrium Implies Nash Equilibrium

In a perfect-information game, every subgame-perfect equilibrium is a Nash
equilibrium of the whole game.

## Proof Sketch

The whole game is the subgame rooted at the origin. Since subgame perfection
requires the continuation profile to be Nash in every subgame, applying the
definition at the origin gives the Nash condition for the original game.

## Formalization scope

The observed-game theorem applies to any pure profile on a complete system
of lawful roots with no chance, a termination plan and a utility preorder.
It uses the initial-root witness in the system. In the occurrence compiler,
the deviation quantifier includes strategies that distinguish histories
with the same endpoint. The earlier structural implication uses endpoint
policies on both sides. The statement above also allows settings outside
this termination-certified pure model.

## References

- [MFoGT, Def. 6.2.6] Laraki, Renault, and Sorin, *Mathematical Foundations of Game Theory*. SPE requires Nash equilibrium in every subgame, including the whole game at the origin.
