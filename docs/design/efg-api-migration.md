# Migrating extensive-game clients

A decision leads to a terminal state with an empty action type. A total
chooser on all states would still have to supply an action there. The
[stopped-execution example](../../EconCSLib/Examples/ExtensiveGame/TerminalStoppedExecution.lean)
reaches this state in one step and proves that four extra steps leave the
entire history unchanged.

## Imports

All module suffixes in the table are relative to
`EconCSLib.GameTheory.ExtensiveGame`.

| Client | Import | Contract |
|---|---|---|
| Payoff-free histories | `Interface.StructuralCore` | Dependent legal actions, mover labels, typed histories and observations |
| Bounded execution | `Interface.Execution.Finite` or `EconCSLib` | Stopped deterministic execution, exact finite-law queries and a rational radius search |
| Finite marginals and path measures | `Execution.InfiniteTrajectory` | Clients supply a path law and the required marginal identities |
| Objectives | `Execution.Objective` | Evaluate complete plays separately from the arena |
| Structure-preserving maps | `Relations.Discrete.Morphism` | Step and history maps, isomorphisms and deterministic simulation |
| Stochastic transport | `Relations.Discrete.StochasticNaturality` | A history isomorphism and matching policies transport the bounded law |
| Weak simulation | `Relations.Discrete.KernelWeakSimulation` | Coupled positive-length target fragments |
| Real simplex profiles | `BehaviorStrategy` | Explicit import for the existing state-based behavioral results |

### Choosing a public facade

For example, a finite posterior query only needs `Interface.Execution.Finite`.
To prove that it agrees with a conditional path integral at a positive prefix,
add `Interface.Equilibrium.Analytic`. To compare that continuation with
time zero, add `Interface.Restart` and supply compatibility for the profile
and unilateral deviations at each relevant root.

All entries below are optional, import-only modules under `Interface`.
The middle column lists their direct **facade** imports. Each also publicly
imports the implementation modules for its stated purpose.

| Entry | Facade parents | Additional scope |
|---|---|---|
| `Core` | None | Bounded history execution and payoff-free controlled information, subgames, finiteness and recall |
| `Objective` | `Core` | History objectives, signal recall, prefix topology and winning predicates |
| `Winning` | `Objective` | Finite and well-founded two-player determinacy and backward induction under explicit hypotheses |
| `Winning.Stochastic` | `Winning`, `Execution.Infinite` | Almost-everywhere winning under a supplied law, with a probability certificate for almost-sure winning |
| `Execution.Infinite` | `Execution.Finite` | Supplied discrete path measures and marginal certificates |
| `Execution.Analytic` | `Execution.Infinite` | Measurable kernels and presentations, finite representations and `Observed.Controlled.Compat.AnalyticLaw` |
| `Relations.Discrete` | `Execution.Finite` | Morphisms, refinements, stochastic transport and weak simulations |
| `Preservation` | None | Contracts for isomorphisms, simulations, couplings and realizations, including measure-valued contracts |
| `Equilibrium.Discrete` | `Relations.Discrete` | Pure and finite-law strategies, recall-based realization, bounded equilibrium and transfer |
| `Equilibrium.Analytic` | `Equilibrium.Discrete`, `Execution.Analytic` | Path utility, conditioning and absolute-clock continuation |
| `Compilation.Discrete` | `Equilibrium.Discrete` | Tree compilers and simultaneous-move serialization |
| `Restart` | `Equilibrium.Analytic` | Fresh-clock execution, factorization and equilibrium transfer |

The root still exports `GameTree.Kuhn_exists_globalEndpointSPE`,
`GameTree.Kuhn_exists_NE`, `ExtensiveGame.FiniteExtractable`,
`GameTree.zermelo_determinacy`, `FiniteImperfectGame` and `StochasticGameTree`.
Occurrence compilers, path laws, examples and open problems stay outside it.
The finite facade omits observed games and controlled infrastructure.
For the former finite observed clients, import `Execution.Discrete.ObservedChance`,
`Observed.FiniteUnfolding` and `Observed.Controlled.Law.Discrete` as needed.
[ObservedFiniteClients](../../tests/ObservedFiniteClients.lean) exercises
the chance and control operations while checking the analytic exclusions.
Use `ObservedChanceGame` in place of the old `DiscreteObservedChanceGame`.

The import clients separate declarations available through wider imports
from retired spellings, private helpers and deferred interfaces.
[InterfaceImportWitnesses](../../tests/InterfaceImportWitnesses.lean)
checks the former in a broad environment. The governance tests compare
its names against the narrow clients. For example, `Arena.pathLaw` needs
a path-law import, while the obsolete spelling `Arena.play` stays reserved.

### Porting worked examples

Import `EconCSLib.Examples` or an individual example. The complete-path and
conditional examples retain full histories when endpoints coincide.
`FiniteTruncation` tests a retained clock, earlier terminal hits and budget
exhaustion. [InterfaceExecutionSmoke](../../tests/InterfaceExecutionSmoke.lean)
evaluates concrete queries with exact comparisons. These execution tests
complement the kernel-checked statements in the examples.

For the general Markov solver, replace the old example namespace
`Examples.ExtensiveGame.FiniteMarkovChain.Chain` with `FiniteMarkovChain.Chain`
from `EconCSLib.Math.Probability.FiniteMarkovChain`. Import its `Semantics`
submodule for integrals. In particular, `survival`, `autoBound`,
`autoCheck` and `autoSolve` now have one library implementation. Concrete
regressions keep the example namespace, including `Chain.terminal_semantics`
and the solver comparison `Chain.autoSolve_terminal_integrals`. For finite
Dirac measures use
`open scoped FiniteLaw.MeasureNotation`.

The following names belong to example modules. Explicit references to the
old instance names and data definitions should use the new spellings.

| Earlier spelling | Current spelling |
|---|---|
| `coupling_exists` | `couplingWitness` |
| `eventArena_actionBundleFintype` | `eventArenaActionBundleFintype` |
| `eventArena_pathEventFintype` | `eventArenaPathEventFintype` |
| `ghostGame_finiteEFG` | `ghostGameFiniteEFG` |
| `cleanGame_finiteEFG` | `cleanGameFiniteEFG` |
| `historyArena_stateFintype` | `historyArenaStateFintype` |
| `pureTerminationPlanAt_left` | `pureTerminationPlanAtLeft` |
| `pureTerminationPlanAt_right` | `pureTerminationPlanAtRight` |
| `endpointPureTerminationPlanAt_left` | `endpointPureTerminationPlanAtLeft` |
| `terminalFOSG_terminalDecidable` | `terminalFOSGTerminalDecidable` |

`terminalHypotheses` and `noChanceOnHistories` are proof declarations.
The terminal winner follows from `backwardWinner_eq_of_terminal`.
The finite-to-infinite boundary now also rules out uniform deviation
convergence directly. A payoff error of at least one already occurs on
the unchanged profile.

## Execution

- Replace the retired `Play` module and `Arena.finalState` with
  `Arena.stoppedHistory`. A policy receives the accumulated history and
  evidence that its endpoint is nonterminal. Project the first component for
  the state. `ExtensiveGame.stoppedPayoff` returns `none` if fuel runs out
  before termination. The old `finalPayoff` evaluated the current state
  even at a nonterminal cutoff.
- `searchTruncation_sound` proves that the selected horizon is within budget,
  the returned pair is the computed estimate, and its radius is within
  tolerance. The radius is the supplied bound times the unfinished mass.
  To use it as an error bound on a limiting expectation, separately justify
  the bound on remaining payoffs and relate that expectation to execution.
- The state-based `Strategy` and `StrategyProfile.actionAt` retain the
  nonterminal premise. A mover label at a terminal state creates no
  additional obligation. The historical `BehaviorStrategy` module remains
  available for the positive-reach and payoff-transfer theorems.
- `FiniteConditionalContinuation.expectRat` returns `none` at a zero-mass
  observation. A possible observation with zero continuation reward yields
  `some 0`. See [the checked clients](../../tests/ExtensiveGameClients.lean).
- In [RandomTermination](../../EconCSLib/Examples/ExtensiveGame/RandomTermination.lean),
  the unfinished mass of the fair policy is 1, 1/2 and 0 at horizons 0, 1
  and 2. Almost-sure termination in a general arena requires extra evidence.

## Tree and information interfaces

A structural policy sees a mover and the list of children. Equal subtrees
at distinct positions therefore receive the same choice. The following
names state exactly which policy space the result quantifies over.

| Previous name | Current name in `GameTree` |
|---|---|
| `IsSubgamePerfect` | `IsGlobalEndpointSubgamePerfect` |
| `IsSubgamePerfectOn` | `IsGlobalEndpointSubgamePerfectOn` |
| `optStrategy_isSubgamePerfect` | `optStrategy_isGlobalEndpointSubgamePerfect` |
| `Kuhn_exists_SPE` | `Kuhn_exists_globalEndpointSPE` |
| `Kuhn_exists_SPE_on` | `Kuhn_exists_globalEndpointSPE_on` |
| `zermelo_exists_pure_SPE` | `zermelo_exists_pure_globalEndpointSPE_on` |

For a fixed tree, import
`EconCSLib.GameTheory.ExtensiveGame.Compiler.GameTreeOccurrenceObserved`.
In [OccurrenceNonIso](../../EconCSLib/Examples/ExtensiveGame/OccurrenceNonIso.lean),
one player can choose differently at the same subtree reached after one or
two moves. Every lifted endpoint plan chooses the same child at both.
`GameTree.OccurrenceInfo` stores the full legal history. Actions are child
values, so two equal entries in a single list of children still describe
one action. Use an indexed action carrier to retain duplicate edge labels.

`GameTree.occurrenceBackwardInductionProfile_isPureStandardSubgamePerfect`
compares the backward profile with **every** unilateral occurrence plan
at **every** history of the chosen tree. The compiler proves all histories
lawful and supplies a termination plan. Construction uses decidable player
equality, a total payoff preorder and decidable comparison.
`GameTree.Kuhn_exists_occurrencePureSPE` can choose comparison classically.
`ObservedGame.IsPureStandardSubgamePerfect.isNashAtInit` then specializes
the complete-system predicate to the initial game. The
[threat example](../../EconCSLib/Examples/ExtensiveGame/DesignatedContinuationSPEBoundary.lean)
exhibits failure of the converse even when the initial-only system is lawful.

For `StochasticGameTree`, index children by `Fin (arity + 1)`, give each
chance node a normalized `FiniteLaw` on these indices, and use a path-aware
`Policy`. Payoffs are real. `expectedPayoffAtFuel` requires an explicit
horizon and returns zero if fuel is exhausted, even at a leaf. Count one
unit per edge and one for the leaf. [The stochastic clients](../../tests/ExtensiveGameClients.lean)
prove stability for every policy once fuel covers the longest such branch.
A lottery paying 2 or 6 with probabilities 1/4 and 3/4 returns zero at fuel
one and its expectation 5 at fuel two.

For `FiniteImperfectGame`, supply `InfoAction` and an `actionEquiv` at
each labeled state. A strategy chooses a single abstract action per
witnessed information set. `actionAt_same_info` compares actions after
inverse transport through the two state-specific equivalences.

## Controlled decision information

Consider a game in which every actual decision has information value
`false`. The developer also declares a value `true` with no legal actions.
A plan on every declared value would have to choose an impossible action.
[The regression example](../../EconCSLib/Examples/ExtensiveGame/ObservedInfoRealization.lean)
proves that there is no such plan and that a represented profile still exists.

- Use `ControlledDecisionGame` for decision information alone. The observed
  version extends it with signals. A record literal can still supply the
  inherited fields directly. A positional constructor must supply the parent.
- Pass `Arena.IsDecision` to `infoAt` and `actionEquiv`. Use
  `Arena.isDecision_of_not_isTerminal` at a boundary with a nonterminal proof.
  A witness now stores `decision` in place of `nonterminal`.
- Apply a `PureStrategy` to a represented value from `representedInfoAt`.
  Use `RawPureStrategy` and `RawPureProfile` for the previous domain.
  `AllDecisionInfoRepresented` gives a reversible restriction via
  `rawPureStrategyEquiv`. A terminal state labelled with a mover still
  contributes no decision. The witness-based `nonempty_pureProfile` on
  `AllDecisionInfoRepresented` gives a raw profile.
- A strict `ControlledObservedGame.Iso` preserves mover labels on **all**
  histories, including terminal ones. It matches the entire declared
  information domain and its action fibers, including unwitnessed values.
  Equality of represented choices alone cannot supply this structure.
  The [label swap](../../tests/ControlledGameClients.lean) reverses abstract
  actions while preserving concrete moves. Payoff transport additionally
  requires compatible objectives and termination evidence.
- `ControlledGame.unfold` is a transparent abbreviation. The historical
  `ExtensiveGame.unfold_toArena` projection simplifies before its argument
  so that the result is the canonical arena unfolding.

### Optional controlled modules

The following suffixes are relative to
`EconCSLib.GameTheory.ExtensiveGame.Observed.Controlled`.

| Module | Contract |
|---|---|
| `Infrastructure.Recall` | Separate own-decision recall and event-clock signals. A silent signal builder may hide the event count. |
| `Infrastructure.Finite`, `Infrastructure.Quasi` | Finite presentations and sets of permitted actions are independent assumptions. |
| `Infrastructure.Core`, `Infrastructure.Subgame` | Pure execution and lawful roots use complete history occurrences. |
| `Semantics` | Terminal objectives need a termination certificate. Standard pure SPE quantifies over all lawful roots. |
| `Morphism.Core`, `Morphism` | The core defines maps, refinements and isomorphisms. The aggregate adds subgame, recall and objective transport. |
| `Law.Discrete` | A behavioral profile plus the chance kernel determines exact finite-horizon history laws. |
| `Law`, `Law.DiscretePath` | The caller supplies a probability law with legal paths and correct marginals at each starting history. Coherence across roots requires separate evidence. |

The [executable clients](../../tests/ControlledGameClients.lean) check strategy
restriction, isomorphism and alternating player/chance execution. The
controlled subgame-perfect predicates quantify over a specified strategy
space. They do not establish a general existence theorem for all trees.

## Observed games with state payoffs

The following modules require explicit imports under
`EconCSLib.GameTheory.ExtensiveGame`. The stable import and the finite execution
facade retain their previous scope. The payoff-free core is independent of the
state-payoff adapters, including `Observed.Controlled.Compat`.

| Module | Contract |
|---|---|
| `Observed.Game`, `Observed.Chance` | Attach state payoffs and a finite rational law at each chance history. |
| `Observed.Morphism.Continuation`, `Observed.BehaviorMorphism` | Strict transport requires the corresponding structural and chance data. Check root correspondence separately. |
| `Observed.Refinement.Core`, `Observed.BehaviorRefinement.Execution` | Coarse strategies lift to fine ones. Nash of the lifted profile implies Nash of the original. The converse needs coverage of deviations, for example strategy surjectivity. |
| `Observed.LawEquivalence` | Complete-history law equivalence at a selected root and horizon implies equivalence after applying an observer. |
| `Observed.StrategyBridge` | Pure, behavioral and mixed designated-root Nash predicates with explicit hypotheses on the profile map. |
| `Observed.InfiniteExecution` | A behavioral profile indexes a supplied path law. Marginal consistency remains an explicit premise. |

### Which way does the Kuhn construction go?

Consider a single player who remembers the first of two Boolean decisions.
Choose one of the two constant plans by a fair coin. The initial payoff law
records only matching pairs. Starting with the **original** mixed law
at the history after `false` gives a fair second action. Conditioning on
reaching that history would instead leave only the always-false plan.
No one behavioral profile realizes both fresh-start laws. [RootScopedKuhn](../../EconCSLib/Examples/ExtensiveGame/RootScopedKuhn.lean)
proves this separation and gives realization and deviation coverage for
each separately selected root.

- `Observed.KuhnConditioning.Execution` conditions the mixed plan at a
  selected root. With a recall certificate, finite ordered players, decidable
  terminal tests and decidable equality of represented actions,
  `finiteLawMixedToBehavioral_boundedHistoryLaw` proves equality against
  every rational observable at each finite horizon. It permits infinitely
  many information states. This gives no equality of infinite path measures.
- `Observed.DeferredSampling.Realization` samples independent action tables
  for a finite presentation without absent-mindedness. The
  [repeated-key game](../../EconCSLib/Examples/ExtensiveGame/AbsentMinded.lean)
  demonstrates why erasing the current key requires freshness. In
  `RootScopedKuhn.Forgetful.fresh_not_mixed`, two decisions share a Boolean
  action key. Independent tosses disagree with probability one half.
  Every mixed plan assigns probability zero to that event.
- `Observed.KuhnConditioning.Realization` proves the designated-root Nash
  equivalence for a behavioral profile and **its** sampled mixed profile.
  Utilities must respect finite-law equivalence. Deviation witnesses may
  depend on the root.

### Updating clients of the earlier observed sources

Use `ObservedChanceGame` for the old `DiscreteObservedChanceGame` spelling.
For an observed game `G`, replace `G.ContinuationSemantics` by
`G.toControlledObservedGame.ContinuationSemantics`. This keeps the independent
universe levels of the controlled evaluator. Apply
`ObservedGame.ContinuationSemantics.toIndexedGameFormOnPresentation S roots`
for a state-payoff root presentation.

The proof-valued `isLawful`, `mapLawfulSubgameRoot`, `mapChanceState`,
`mapChanceStateRefinement` and both `transInfoAt` helpers are theorems.
`FinitePureNash.strategicForm` is a transparent abbreviation. Simplification
of membership in `FinitePureNash.all` goes to the Boolean checker. Apply
`mem_all_iff_isNashEquilibrium` explicitly for the strategic predicate.
For the complete-history result use
`finiteLawMixedToBehavioral_boundedHistoryLaw` in place of
`mixedToBehavioral_stoppedHistoryLawFrom`. The corresponding payoff theorem
is `mixedToBehavioral_stoppedPayoffLawFrom`. The deviation witness in
`behavioralToMixedContinuationHom_outcomeDeviationCompleteAt` now applies at
any history, before choosing designated roots. State and action universes
can differ in the deferred sampling and conditioning theorems.

The internal `Observed.InfiniteExecution` adapter specializes the initial
marginal. Use the supplied marginal certificate directly at other times.
The strategy and chance tags describe discrete data. The unused analytic
tags are omitted. `Relations.Preservation` remains experimental until
clients exercise its coupling and compiler certificates.
The new inventory covers 24 additional canonical modules and 474 explicit
declarations. It preserves every previously registered entry.

## Additional opt-in modules

All paths in this section use the prefix `EconCSLib.GameTheory.ExtensiveGame`.
The stable finite-execution import is unchanged.

- `Compiler.FiniteImperfectObserved` shares each represented label and gives
  an unlabeled player state its own decision coordinate.
  `Compiler.StochasticGameTreeObserved` preserves the bounded endpoint law
  of a path-aware pure policy. Its endpoint payoff map uses zero for
  nonterminal states. Tree SPE above concerns games without chance.
- `Observed.FiniteUnfolding` enumerates histories using a uniform length
  bound and local action enumerations. The [two-action example](../../EconCSLib/Examples/ExtensiveGame/FiniteReachableUnfolding.lean)
  keeps the routes to one terminal state distinct. Its self-loop example
  shows why finite state space alone is insufficient.
  `Observed.Controlled.Infrastructure` aggregates the payoff-free leaves
  and `Winning.Basic`. Payoff-aware adapters live downstream.
- `Winning.Determinacy` proves the two-player result for perfect information,
  no chance and total, exclusive objectives. Well-founded recursion uses
  explicit finite action lists, terminal tests and winners, and decision
  representatives. The finite theorem obtains these data classically.
  `Winning.Topology` identifies prefix and Borel measurable spaces under
  second countability. `Winning.Chance` evaluates a supplied probability
  measure. The policy theorem requires correct marginals and legal steps.
  [WinningChoice](../../EconCSLib/Examples/ExtensiveGame/WinningChoice.lean)
  computes the backward winner and gives the other player probability one
  of winning under a law concentrated on the losing move.
- `FOSG.FOSGContinuation` serializes a joint move of `Fin (n + 1)` players
  into `n + 2` micro steps including the chance transition. Random
  initialization costs one extra step. A finite horizon can leave the
  payoff absent. Utilities act on expectations against rational test
  functions, so equivalent finite laws yield identical utility inputs.
  The concrete two-way Nash theorem requires a terminal decision, policy
  fallbacks and a playerwise behavioral strategy equivalence compatible
  with compilation. `boundarySource` computes the macro resolver from the
  hidden state. `BehavioralStrategyEquivalence.ofAllDecisionInfoRepresented`
  constructs the equivalence when every raw coordinate is represented.
  [SimultaneousBits](../../EconCSLib/Examples/ExtensiveGame/SimultaneousBits.lean)
  proves coverage at every round of a two-player game and transfers Nash
  for expected reward using classical choice for auxiliary fallbacks.
  Adding an unused tag rules out a compatible strategy equivalence.
  Actions and worlds share a universe. Transfer covers initialization
  and caller-declared macro roots. It gives no SPE guarantee at intermediate
  micro steps. The abstract `WeakSerialization.BehavioralBridge` takes
  payoff-law compatibility and source-root coverage as hypotheses.

### Updating earlier compiler, winning and serialization clients

Use `toExtensiveGameTerminalDecidable` in both tree namespaces.
The root-bound plans are `endpointTerminationPlanOnAllContinuations`,
`occurrenceTerminationPlanOnAllContinuations` and `occurrenceTerminationPlanOn`.
`ObservedCompiler.ofInfoWellFormed`, the finite `toWellFounded` projection and
`macroTargetNonterminal` are theorems. `WellFoundedTwoPlayerHypotheses`
is a proposition. Use it on the controlled game with `BackwardInductionData`
in place of `WellFoundedPrefixHypotheses`. The separate `PrefixDecision`
certificate yields prefix openness and closedness for exclusive objectives.
The exclusivity lemma no longer requires a terminal
decision. Pass a bundled `ProbabilityMeasure` to
`WinningConditionFrom.IsAlmostSurelyWinningUnder` and its measurable
certificate. Use that predicate directly in place of the policy-indexed
alias. Use `AEWinningUnder` for an arbitrary measure.

Use `serializedMacroPolicyMatch` for the internal policy simulation.
`FOSG.historyActionEmptinessDecidable` supplies the local history test.
The micro-payoff and equilibrium results can discharge the auxiliary
macro-action emptiness test inside proofs. The two kernel normalization
lemmas are subsumed by `FiniteLaw.normalized`.

## Review

The controlled-game migration brings fourteen additional canonical modules
under the API freeze. Its inventory includes the represented strategy carrier,
raw strategy comparison and complete-information certificate. The former
witness structure moves to `ControlledDecisionGame`. The observed namespace
retains an abbreviation for clients. In addition to the strategy changes,
four proof-valued helpers are now theorems and the history unfolding is an
abbreviation. Subsequent additions remain subject to the API-growth check.

The [module register](efg-module-status.md) defines which modules are built
and audited. The declaration inventory records explicit public names in
Canonical and Frontend modules. Changes to types and theorem hypotheses
require separate review. Analytic path semantics, objectives, representation
relations and historical real simplex profiles stay outside the root import.

The inventory now also covers twelve compiler, serialization, winning and
unfolding modules. Re-scanning the unchanged previous sources with the shared
Lean lexer recovers 32 missed declarations and corrects `Reachable.step'`.
The previous 1,328 records become 1,360. The twelve modules add 380.

## Measurable execution

For a fair initial bit, compare keeping its value forever with flipping it
once after time zero. Every time coordinate has the same law in both
processes. The event that the first two values agree has probability one
in the first process and zero in the second. The
[client](../../tests/SimulationClients.lean) checks both claims.

Use explicit imports for these interfaces. The aggregate import stays unchanged.

| Module suffix | What the caller supplies or obtains |
|---|---|
| `Simulation.Kernel.Arena` and `Execution` | A measurable state projection, a Markov transition on legal bundles and an action kernel with almost-sure legality. The stopped step needs a measurable terminal set. |
| `Simulation.Kernel.Endpoint` and `StatePath` | `ActionPolicy.EndpointExecution` and `PathExecution` package laws with their defining equations. Their `nonempty` theorems prove existence and their `Subsingleton` instances prove uniqueness. |
| `Simulation.Kernel.EventPath` | Event histories retain selected actions. Projection to states forgets them. |
| `Simulation.Presentation.Chance.Countable` | Supply a terminal decision and, for action decoding, decidable tag equality. Wrong tags return `none`. Enumeration requires an encoding. |
| `Simulation.Presentation.Kernel.ProfileAssembly` | Supply the measurable realization and player kernels for an assembled profile. |
| `Observed.Controlled.Compat.AnalyticLaw` | Import the downstream adapter for observed games with payoffs. The resulting controlled law forgets payoffs. The caller proves almost-sure legal play, while the execution supplies normalization. |

`Arena.pathLaw_eq_historyKernelArena_toMeasurable_pathMeasure_iff` reduces
equality of the supplied and analytic history laws to agreement on **joint**
initial prefixes. Use its forward direction to recover any prefix or its
reverse direction to identify a law. The older lemma without `_iff` still
accepts a full path-law certificate. Neither requires a countable state
space or a terminal decision.

The general result `MeasureTheory.ProbabilityMeasure.ext_iff_map_frestrictLe`
in `EconCSLib.Math.Probability.JointPrefixes` applies to arbitrary sequences.
Every finite set of times lies in some prefix. Mathlib's
`IsProjectiveLimit.unique` then gives equality of measures.
`MeasurableKernelArena.probabilityMeasure_eq_iff_map_frestrictLe_eq`
retains the unbundled interface. The supplied execution classes keep
projections separate from measure construction. The classes have no
global choice of execution and their equations fix all the data.

Finite transitions use the existing weighted Dirac interpretation of
`FiniteLaw`. Import `EconCSLib.Math.Probability.PMF.ToMeasure` separately
for `PMF.toMeasure_bind_eq_bind_toMeasure` on a source with measurable
singletons and an almost-everywhere measurable continuation. The analytic
layer also admits atomless laws. No sampler follows from a measure.

### Porting older simulation clients

- Replace the old `Observed.Controlled.Law.Analytic` import with
  `Observed.Controlled.Compat.AnalyticLaw`. The adapter keeps its namespace.
- Drop the two unused instance arguments preceding the policy in explicit
  `@` applications of the discrete path-law compatibility lemma.
- The continuous, terminal and observed bridge examples now pass concrete
  inputs explicitly. Use the named terminal and realization lemmas
  `informationAtHistory_of_terminal_of_no_mover`,
  `realizationKernel_apply_first` and `realizationKernel_apply_second`
  directly when rewriting.

## Continuations, restarts and equilibrium

At a second decision a policy may play `false` at time zero and `true` at
time one. Both executions start from the same state. Replacing only the
incoming action at the first coordinate leaves the next choice different.
[MeasurableKernelFreshRestartClockBoundary](../../EconCSLib/Examples/ExtensiveGame/MeasurableKernelFreshRestartClockBoundary.lean)
checks this distinction against the two event laws.

The following imports are relative to
`EconCSLib.GameTheory.ExtensiveGame.Simulation`. They are opt-in.

- `Continuation.Path` keeps the absolute time and the joint state/action
  prefix. Shifting the resulting trajectory puts the latest retained
  event at tail index zero. This construction accepts any supplied prefix.
- `Continuation.Conditioning` compares that law with a regular conditional
  distribution for a nonempty standard Borel future path space. Agreement
  holds almost everywhere under the prefix marginal, hence at every
  positive singleton. The normalized joint formula requires measurable
  singletons. At a null prefix its right side is zero even on the whole
  space. The constructed continuation has mass one there.
- `Continuation.ObservedConditioning` projects supplied conditional laws
  and expectations only with a nonzero prefix mass witness. The two
  existence proofs choose no global instances. The guards on these projections
  check that they only read caller-supplied data. They give no numerical
  conditioning or integration algorithm. `Continuation.FiniteConditioning`
  interprets a finite posterior by integrating over all retained prefixes.
- `Restart.Certificates` characterizes spliced trajectory equality by
  equality of all **joint** prefix laws. Checking individual coordinates
  loses dependence. `Restart.Factorization` gives sufficient tests using
  a statistic or a measurable map between information types at two times.
- `Restart.Equilibrium` transfers bounded expected utility at one root
  under state-law equality. Nash transfer also requires compatibility for
  every admitted unilateral deviation. A selected family of roots gives
  the corresponding restricted comparison. Standard SPE uses a complete
  system of lawful roots. With the same compatibility hypotheses,
  `FreshRestartDeviationCompatibleAt.terminates_iff` transports almost-sure
  absorption for the entire deviation family. The eventual-payoff theorems
  take one fresh termination certificate and construct the continuation
  certificate. With a continuation certificate, first apply the reverse
  implication of `terminates_iff`. Proof irrelevance identifies the results.
  In [the one-step client](../../tests/RestartClients.lean) every admitted
  replacement is compatible at all histories. At the initial decision both
  clocks start at zero. At either terminal successor both state laws are
  concentrated on the same constant path. At a later active decision, test
  compatibility again. A clock-sensitive deviation can break it even when
  the baseline is stationary.
- `Equilibrium.Outcome` distinguishes a finite stopping bound from almost-sure
  terminal absorption. A bounded payoff converges along absorbing paths.
  Dominated convergence yields convergence of expectations under the
  almost-sure hypothesis. In the fair stopping example the survival mass
  is positive at every finite horizon under the supplied marginal equations.
- `Kernel.CertifiedPathApproximation` turns a uniform pointwise error bound
  into a certified interval for the integral. Realization, measurability
  and integrability remain explicit. The executable part computes finite
  rational quantities. It does not construct the full path measure.

`ProfileAssembly.ForProfileAndDeviations` lifts each certificate to the
baseline and all admitted unilateral changes. Its monotonicity lemma
transports the whole family along a pointwise implication. For an unbounded
payoff `IsNashAmongIntegrableDeviations` omits nonintegrable deviations,
including those with infinite positive expectation.

### Updating earlier restart clients

Use `open scoped FiniteLaw.MeasureNotation` for weighted sums of Dirac
measures. The general kernel lemma `Measure.comp_eq_of_map_eq_self_of_forall`
is available from `EconCSLib.Math.Probability.KernelInvariant`. The original
policy-level theorem delegates to it and keeps its parameter order.

The joint-prefix uniqueness theorem keeps its name in `Kernel.StatePath`.
The effective normalized-tail theorem in `Restart.Observed` is now
`effective_measure_normalizedTailPrefixLawFrom_eq_map_frestrictLe`.
Its result still uses `normalizedContinuationEventPathMeasure` and the
original binder order. The old identifier included
`normalizedContinuationEventPathMeasure_` immediately after `eq_`.

Explicit applications of the two raw positive-prefix kernel equalities,
their effective finite-tail specialization and the three observed
conditional equalities omit the prefix `MeasurableSingletonClass` argument.
The nonzero-mass proof remains required. Use
`latestEvent_canonicalEventPrefixOfHistory_snoc`, `spliceContinuationPath_add_zero`,
`activeHistory_next_repeat` and `activeHistory_next_stop` explicitly when
rewriting those expressions. The two-decision example exposes
`terminalDecision` for unfolding its role classifier.

The non-atomic example reuses `RationalIntervalUnion.Volume` for interval
queries. Use `RationalIntervalUnion.probability.induct` and the equations
of the shared definitions for recursion. The example retains its named
queries and theorems. Its concrete law has both null singletons and the
stronger splitting property `NoAtoms`, transported along the measurable
embedding of legal actions.
