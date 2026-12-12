# Lean style and API migration for v4.36

EconCSLib uses the compiler settings in [Lean Pool's Lake file](https://github.com/LeanPool/lean-pool/blob/main/lakefile.toml)
and follows its [code quality guidance](https://github.com/LeanPool/lean-pool/blob/main/.github/CODE_QUALITY.md)
for compiler warnings, source options, and the Mathlib and Batteries style checks.
The package keeps its own public imports, open-problem policy, and governance audits.

## Local checks

Run `python3 scripts/check_mathlib_warnings.py` from the repository root with
Python 3.11 or later. This is the same check used by CI.

- All modules use the Lean module system, strict auto-implicit handling, the
  Mathlib standard linter set, and a pending synthesis depth of three.
- The stable library and examples treat Lean warnings as errors. All modules,
  including every opt-in file, are checked for unexpected diagnostics on
  fresh and cached builds. Only the exact open-problem warning about a
  declaration using `sorry` is permitted. The placeholder audit checks
  [the allowed source form](open-problem-verification.md) separately.
- Keep options in [lakefile.toml](../../lakefile.toml). The source check
  rejects `set_option`, including local uses, `nolint`, option overrides,
  broad `import Mathlib`, diagnostic commands, and `native_decide`. Use
  targeted imports and kernel-checked proofs such as `decide +kernel`.
- Mathlib's `lint-style` checks text and module names. Batteries' `runLinter`
  checks declarations in a temporary module importing the entire tree.
  Neither check uses any linter exceptions. The temporary module is removed
  after the check and never enters the stable import surface.

## Updating downstream code

Change `import EconCSLib.Math.FixedPoint.Brouwer_product` to
`import EconCSLib.Math.FixedPoint.BrouwerProduct`. The root import is unchanged.

Some declarations now take fewer typeclass arguments or accept `Finite`
instead of `Fintype`. Calls using explicit `@` arguments may need adjustment.
Prefer ordinary applications so Lean can infer the arguments. The predicates
and conclusions retain their mathematical meaning. Some redundant or
inapplicable `@[simp]` rules were removed. Their lemmas remain available for
explicit rewrites.

`BehaviorStrategy`, `BehaviorProfile`, `PlayerStrategy`, `subgameAt`,
`MixedProfile` and the indivisible `Allocation` are reducible abbreviations.
`History.toReachable` and `hpkg_aux` are now theorems. The EFG inventory
records the new kind of `toReachable` under its existing name and type.

## Declaration names

These tables cover the 41 renamed definitions, fields and instances and the
seven shortened public auction theorem names. In the auction names, IC means
incentive compatibility and IR means individual rationality. The shorter
names keep the same auction environment and support conditions.

### [SingleItemAuction](../../EconCSLib/Examples/Online/SingleItemAuction.lean)

| Previous name | Current name |
| --- | --- |
| `Online.Auction.SampleThenThreshold.Favorable.max_pos` | `Online.Auction.SampleThenThreshold.Favorable.maxPosition` |
| `Online.Auction.SampleThenThreshold.Favorable.second_pos` | `Online.Auction.SampleThenThreshold.Favorable.secondPosition` |

### [BehaviorStrategy](../../EconCSLib/GameTheory/ExtensiveGame/BehaviorStrategy.lean)

| Previous name | Current name |
| --- | --- |
| `ExtensiveGame.subgameAt_action_fintype` | `ExtensiveGame.subgameAtActionFintype` |
| `ExtensiveGame.subgameAt_isEmpty_decidable` | `ExtensiveGame.subgameAtIsEmptyDecidable` |
| `ExtensiveGame.reachableSubgameAt_action_fintype` | `ExtensiveGame.reachableSubgameAtActionFintype` |
| `ExtensiveGame.reachableSubgameAt_isEmpty_decidable` | `ExtensiveGame.reachableSubgameAtIsEmptyDecidable` |

### [Nash](../../EconCSLib/GameTheory/StrategicGame/Nash.lean)

| Previous name | Current name |
| --- | --- |
| `StrategicGame.evaluate_at_mixed` | `StrategicGame.evaluateAtMixed` |
| `StrategicGame.mixed_g` | `StrategicGame.mixedG` |
| `StrategicGame.g_function` | `StrategicGame.gFunction` |
| `StrategicGame.nash_map_aux` | `StrategicGame.nashMapAux` |
| `StrategicGame.nash_map` | `StrategicGame.nashMap` |

### [MatrixGame](../../EconCSLib/GameTheory/StrategicGame/ZeroSum/MatrixGame.lean)

| Previous name | Current name |
| --- | --- |
| `MatrixGame.guarantee_I` | `MatrixGame.guaranteeI` |
| `MatrixGame.guarantee_II` | `MatrixGame.guaranteeII` |

### [Brouwer](../../EconCSLib/Math/FixedPoint/Brouwer.lean)

| Previous name | Current name |
| --- | --- |
| `room_seq` | `roomSeq` |
| `room_point_seq` | `roomPointSeq` |
| `mk_subseq` | `mkSubseq` |

### [BrouwerProduct](../../EconCSLib/Math/FixedPoint/BrouwerProduct.lean)

| Previous name | Current name |
| --- | --- |
| `total_card` | `totalCard` |
| `prefix_sum` | `prefixSum` |
| `index_split` | `indexSplit` |
| `index_combine` | `indexCombine` |
| `z_uniform` | `zUniform` |
| `project_to_product` | `projectToProduct` |
| `embed_from_product` | `embedFromProduct` |

### [Scarf](../../EconCSLib/Math/FixedPoint/Scarf.lean)

| Previous name | Current name |
| --- | --- |
| `IndexedLOrder.M_set` | `IndexedLOrder.candidateSet` |
| `IndexedLOrder.is_maximal_in_M_set` | `IndexedLOrder.IsMaximalCandidate` |
| `IndexedLOrder.m_element` | `IndexedLOrder.mElement` |
| `IndexedLOrder.pick_colorful_point` | `IndexedLOrder.pickColorfulPoint` |

### [Coupling](../../EconCSLib/Math/Probability/FiniteLaw/Coupling.lean)

| Previous name | Current name |
| --- | --- |
| `FiniteLaw.relCoupling_refl` | `FiniteLaw.relCouplingRefl` |
| `FiniteLaw.relCoupling_pure` | `FiniteLaw.relCouplingPure` |

### [BayesianSingleItem](../../EconCSLib/MechanismDesign/Auction/BayesianSingleItem.lean)

| Previous name | Current name |
| --- | --- |
| `BayesianSingleItemAuction.interimEnvelopeFormula_and_paymentFormula_of_isIncentiveCompatible_of_hasInterimEnvelopeDerivative` | `BayesianSingleItemAuction.interimEnvelopeFormula_and_paymentFormula_of_IC_of_hasInterimEnvelopeDerivative` |
| `BayesianSingleItemAuction.interimExpectedPayment_le_alloc_mul_sub_integral_of_isIncentiveCompatible_of_isIndividuallyRationalOnSupport` | `BayesianSingleItemAuction.interimExpectedPayment_le_alloc_mul_sub_integral_of_IC_of_IR_onSupport` |

### [OptimalSingleItem](../../EconCSLib/MechanismDesign/Auction/OptimalSingleItem.lean)

| Previous name | Current name |
| --- | --- |
| `BayesianSingleItemAuction.expectedSellerRevenueInEnvironment_eq_myersonPaymentRevenueInEnvironment_of_isDSIC_of_isZeroNormalized` | `BayesianSingleItemAuction.expectedSellerRevenue_eq_myersonPaymentRevenue_of_isDSIC_of_isZeroNormalized` |
| `BayesianSingleItemAuction.virtualSurplusMaximizingAuction_isExpectedSellerRevenueOptimalInEnvironmentAmongFeasibleICIRIntegrable_of_isRegular` | `BayesianSingleItemAuction.virtualSurplusMaximizingAuction_optimalAmongFeasibleICIRIntegrable_of_isRegular` |
| `BayesianSingleItemAuction.virtualSurplusMaximizingAuction_isExpectedSellerRevenueOptimalInEnvironmentAmongRevenueComparable` | `BayesianSingleItemAuction.virtualSurplusMaximizingAuction_optimalAmongRevenueComparable` |
| `BayesianSingleItemAuction.virtualSurplusMaximizingAuction_isExpectedSellerRevenueOptimalInEnvironmentAmongRevenueUpperBounded` | `BayesianSingleItemAuction.virtualSurplusMaximizingAuction_optimalAmongRevenueUpperBounded` |
| `BayesianSingleItemAuction.virtualSurplusMaximizingAuction_isIncentiveCompatible_and_individuallyRationalOnSupport_of_isRegular` | `BayesianSingleItemAuction.virtualSurplusMaximizingAuction_isIC_and_IR_onSupport_of_isRegular` |

### [Search](../../EconCSLib/OpenProblem/New/Complexity/WordRAM/Search.lean)

| Previous name | Current name |
| --- | --- |
| `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.input_model` | `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.inputModel` |
| `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.input_program` | `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.inputProgram` |
| `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.input_coefficient` | `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.inputCoefficient` |
| `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.input_exponent` | `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.inputExponent` |
| `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.output_model` | `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.outputModel` |
| `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.output_program` | `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.outputProgram` |
| `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.output_coefficient` | `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.outputCoefficient` |
| `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.output_exponent` | `EconCSLib.OpenProblem.New.WordRAM.Search.Reduction.outputExponent` |

### [Existence](../../EconCSLib/SocialChoice/FairDivision/Divisible/Existence.lean)

| Previous name | Current name |
| --- | --- |
| `SocialChoice.FairDivision.Divisible.strom_piece` | `SocialChoice.FairDivision.Divisible.stromPiece` |
| `SocialChoice.FairDivision.Divisible.strom_value` | `SocialChoice.FairDivision.Divisible.stromValue` |

### [Decisive](../../EconCSLib/SocialChoice/Voting/Decisive.lean)

| Previous name | Current name |
| --- | --- |
| `SocialChoice.Voting.exists_nonempty_decisive_of_size` | `SocialChoice.Voting.HasNonemptyDecisiveSetOfSize` |

### [VotingRules](../../EconCSLib/SocialChoice/Voting/VotingRules.lean)

| Previous name | Current name |
| --- | --- |
| `SocialChoice.Voting.margin_pos` | `SocialChoice.Voting.MarginPos` |
