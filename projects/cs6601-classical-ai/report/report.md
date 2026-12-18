# Classical AI: Search, Inference, and Sequence Models

Three problems a reasoning system has to solve — how do I get there, what do I
believe, and what happened — and the classical algorithms that solve each. Graph
search from breadth-first through tridirectional A\*, Bayesian networks with
exact and approximate inference, and hidden Markov models decoded by Viterbi.

Everything here is implemented directly. The search package needs nothing but
the standard library; `numpy` carries array arithmetic and `matplotlib` draws
the figures. No library in the dependency list performs a search, an inference,
or a decoding.

---

## Problem

| Question | Algorithms | The hard part |
| --- | --- | --- |
| How do I get there? | BFS, uniform-cost, A\*, bidirectional, tridirectional | Not finding *a* path — finding one cheaply, and knowing when to stop |
| What should I believe? | Bayesian networks, variable elimination, Gibbs, Metropolis-Hastings | Exact inference is exponential in general; approximations need a way to be trusted |
| What happened? | Hidden Markov models, Viterbi | The obvious algorithm is exponential and the right one is linear |

A theme runs through all three: **the answer is rarely what distinguishes these
algorithms.** Six of the search algorithms return an identical path. Both
samplers converge to the same posterior. Viterbi and brute-force enumeration
give the same state sequence. What separates them is cost, and cost is invisible
unless you measure it deliberately.

That is why `SearchGraph` counts node expansions, why the sampler demos plot
error against sample count, and why the Viterbi demo counts paths rather than
checking accuracy.

## Approach

The governing rule is that **no claim appears here unless committed code
regenerates it**. Every number below comes from `python -m classical_ai all`,
which writes the figures in `report/figures/` and the tables in `results/` in
about ten seconds.

Three claims were written down from the textbook understanding, measured, and
found wrong. Each is flagged **⚠ measured, not assumed**. A fourth was found in
the coursework itself.

## Implementation

### Search

Seven algorithms over a shared priority queue and graph. `SearchGraph` replaces
the instructor's graph wrapper, which the algorithms used for only three things
— neighbours, edge weight, and node position — and adds expansion counting.

Counting lives in the graph rather than in each algorithm on purpose. An
algorithm that reports its own expansion count can define it differently from
its neighbour, and the comparison silently stops being like-for-like. One
expansion is one call asking the graph who a node's neighbours are, for all
seven.

### Inference

A discrete Bayesian network with exact inference by variable elimination, plus
two MCMC samplers.

The original coursework used `pgmpy`. It had to go: pgmpy 1.x removed the
`BayesianNetwork` class the code was written against, so nothing ran against a
current version. Rather than pin a stale release, the network representation and
variable elimination are implemented here — dropping twenty-six packages
(scikit-learn, pandas, statsmodels, huggingface-hub) that existed to model seven
binary variables, and making the exact baseline that validates the samplers
something you can read rather than import.

Two details in variable elimination are worth naming. Factor multiplication
aligns variables **by name**, not position — aligning by position yields a
factor of the right shape and the wrong distribution. And elimination order is
chosen fewest-neighbours-first, which keeps intermediate factors small; the
order changes the speed and never the answer, which a test asserts by trying
every permutation.

### Sequence models

Hidden Markov models for three American Sign Language signs, decoded by Viterbi,
plus a multidimensional variant for two simultaneous measurement streams.

---

## Results

### A heuristic pays; a second frontier often does not

All six cost-optimal searches return identical paths, so the only comparison is
how much of the graph each looked at. Over all 190 node pairs in the Romania map:

![Search expansions](figures/search_expansions.png)

| search | total expansions | mean path cost |
| --- | --- | --- |
| breadth-first | 1467 | 427.19 |
| uniform cost | 1928 | 409.55 |
| A\* (null heuristic) | 1928 | 409.55 |
| **A\* (euclidean)** | **1110** | 409.55 |
| bidirectional UCS | 2093 | 409.55 |
| bidirectional A\* | 1463 | 409.55 |

Three things to read here.

A\* with a real heuristic is the clear winner, at **1.74× fewer expansions** than
uniform-cost for an identical path. A\* with a null heuristic expands *exactly*
1928 — the same number as uniform-cost, because with `h = 0` it **is**
uniform-cost search. That identity is a useful check that the heuristic is the
only thing separating them.

Breadth-first expands fewest of all, and that is not a virtue: it stops as soon
as it finds any path, and the path it finds costs 4% more. It is minimising the
wrong quantity.

And bidirectional UCS is the **worst** of the six.

### Bidirectional search needs branching to pay for itself

**⚠ measured, not assumed.** The standard argument is that two frontiers each
reaching depth `d/2` beat one reaching depth `d`, since `2·b^(d/2)` is far below
`b^d`. That argument needs a branching factor to work against.

![Bidirectional crossover](figures/search_bidirectional.png)

| graph | avg degree | unidirectional | bidirectional | ratio |
| --- | --- | --- | --- | --- |
| Romania (n=20) | 2.30 | 1928 | 2093 | **1.09** |
| random geometric (n=60) | 2.27 | 1474 | 2003 | 1.36 |
| random geometric | 3.27 | 6811 | 8495 | 1.25 |
| random geometric | 4.07 | 24950 | 28694 | 1.15 |
| random geometric | 4.97 | 39943 | 35620 | **0.89** |
| random geometric | 6.77 | 51156 | 42896 | 0.84 |
| random geometric | 8.63 | 51372 | 43794 | 0.85 |

The crossover sits between average degree **4.07 and 4.97**. Below it, the
overhead dominates: two frontiers to maintain, and the requirement to keep
searching past first contact to be sure the meeting point is the cheapest one.
Above it, bidirectional search saves 15%.

Romania averages 2.3 neighbours per node — a road map, not a puzzle state space
— so on the graph the coursework used, bidirectional search costs 9% more than
not bothering. The textbook analysis is asymptotically right and practically
misleading at the scale it is usually demonstrated on.

### The "upgraded" tridirectional search is not upgraded

**⚠ found in the coursework.** `tridirectional_upgraded` accepts a heuristic
parameter and documents one. It never references it.

| variant | total expansions | total path cost | goal triples |
| --- | --- | --- | --- |
| `tridirectional_search` | 21682 | 765059.0 | 1140 |
| `tridirectional_upgraded` | 21682 | 765059.0 | 1140 |

Across every one of the 1,140 goal triples on Romania, the two return the same
paths at the same cost and expand exactly the same nodes. They are the same
algorithm under a name that promises otherwise.

The parameter is now named `_heuristic` so its disuse shows in the signature,
and tests pin the equivalence so that wiring a heuristic in for real would fail
loudly rather than leave the code and its documentation disagreeing again.

### Neither tridirectional variant is optimal, and both were non-deterministic

**⚠ measured, not assumed — and found after this project first shipped.** The
statement above, that both variants are optimal, was wrong. It was written on
the strength of a test covering three hand-picked goal triples, and the module
docstring claimed the tests cross-checked *every* result. Three is not every,
and all three fall in the majority of cases that happen to work.

Checked against the optimum on all 1,140 triples:

| | |
| --- | --- |
| Suboptimal triples | **150 of 1,140 (13.2%)** |
| Overall excess cost | 1.64% |
| Excess when suboptimal | median 7.8%, worst **78%** |

The optimum is computable independently: a walk visiting three nodes uses two of
the three pairwise shortest routes and omits one, so the best it can do is omit
the most expensive. Uniform-cost search supplies those three distances.

The searches were also **non-deterministic**. Ties between equally good meeting
nodes were resolved by whichever the loop reached first, and the candidates were
held in a `set` of node names — whose iteration order varies with Python's hash
randomisation between processes. The same query on the same graph returned
different paths in different runs; total cost over the 1,140 triples ranged from
758,021 to 762,872 across seeds. The sets are sorted now, which makes results
reproducible without touching the suboptimality.

Two things are worth drawing out. The first is how the defect hid: every
returned path is valid, connected, and visits all three goals. Nothing about it
looks wrong from the outside, and no test that checks validity rather than
optimality can find it.

The second is what found it. Not a test — the **fresh-clone check**: cloning the
repository, running `make reproduce`, and diffing the regenerated results
against the committed ones. Two files differed, and one of them was a pure
computation that had no business differing. Reproducibility checking is usually
framed as protecting against environment drift. Here it caught a correctness bug
that had been merged and reported on.

### Exact inference, and two ways to approximate it

The match network asks for the posterior over a game that was never played,
inferred entirely from two that were.

| outcome | probability |
| --- | --- |
| B wins | 0.258901 |
| C wins | 0.427968 |
| tie | 0.313132 |
| **sum** | **1.0** |

Both samplers converge to it:

![Inference convergence](figures/inference_convergence.png)

| draws | Gibbs | Metropolis-Hastings |
| --- | --- | --- |
| 1,000 | 0.06808 | 0.06821 |
| 5,000 | 0.02281 | 0.03622 |
| 10,000 | 0.02198 | 0.02526 |
| 20,000 | 0.01774 | 0.01428 |
| 40,000 | 0.01204 | **0.00898** |

Mean maximum absolute error against exact, averaged over 20 seeds.

**⚠ measured, not assumed.** A test asserting that Gibbs converges faster than
Metropolis-Hastings was written first, on the standard reasoning: Gibbs draws
from the exact conditional and accepts every move, while Metropolis-Hastings
throws away its rejections. Across eight seeds at three budgets, Gibbs had the
lower error 4, 3, and 6 times out of 8 — a coin flip. At the largest budget here
Metropolis-Hastings is in fact slightly ahead.

Rejection is only a bottleneck when proposals are poorly matched to the target,
and on a network with six variables they are not. Neither sampler is simply
faster. What is reliably true — and what the test now asserts — is that both
track the `1/√n` line the figure draws, which is the Monte Carlo rate and the
most that can be asked of either.

The practical distinction is not speed but applicability: Gibbs needs the
conditional distribution of each variable given its neighbours, and
Metropolis-Hastings is what remains available when you cannot compute that.

### Viterbi against the algorithm nobody should use

Both find the same state sequence. The difference is what it costs:

![Viterbi complexity](figures/sequence_complexity.png)

| sequence length | brute-force paths | Viterbi cells | ratio |
| --- | --- | --- | --- |
| 6 | 64 | 12 | 5.3× |
| 9 | 512 | 18 | 28.4× |
| 12 | 4096 | 24 | **170.7×** |

`|S|^T` against `|S|·T`. At twelve observations that is already 171× the work,
on a two-state model. Counts rather than seconds: wall-clock timings were
reported here first, and they made every `make reproduce` dirty the working tree
on every machine, which destroys the check that regenerating changes nothing.

The real recognizer is where the gap stops being a curiosity. It carries twelve
states, and the ALLIGATOR sequence runs seventeen frames, so enumeration would
consider `12¹⁷ ≈ 2.2 × 10¹⁸` paths against Viterbi's `12 × 17 = 204` cells. The
dynamic program is not an optimisation of the obvious algorithm; it is the
difference between a decoder that returns and one that does not.

Every row of the table confirms the two agree on the answer, which is what makes
the comparison about cost rather than about correctness.

### Decoding the signs

![Sign decoding](figures/sequence_decoding.png)

| sign | frames | decoded | correct | distinct states |
| --- | --- | --- | --- | --- |
| ALLIGATOR | 17 | A | yes | 1 |
| NUTS | 15 | N | yes | 3 |
| SLEEP | 15 | S | yes | 2 |

All three sequences decode to the correct word. ALLIGATOR staying in a single
state is not an error — its self-transition probability is 0.833 and its
emission distribution is wide enough to cover the whole observed range, so
remaining in the first state genuinely is the most likely path.

---

## Analysis

**Measuring cost is a separate act from checking correctness, and the harder
one.** Every finding above came from counting something the answer does not
reveal. The bidirectional result, the tridirectional equivalence, and the
Viterbi comparison are all invisible to a test suite that only checks whether
the output is right — and all three of those algorithms produce right output.

**Asymptotic arguments describe the limit, not the instance.** Bidirectional
search really is `2·b^(d/2)`, and on a road map that is worse than `b^d` because
`b` is 2.3. The analysis was never wrong; it was answering a question about
scaling while the practical question was about a specific graph.

**A default that is wrong about the world can still win.** Breadth-first expands
fewest nodes of all six searches while returning a worse path, and reporting
only expansions would make it look best. Any single metric can be gamed by an
algorithm optimising something else, which is why the results table above always
carries path cost alongside the expansion count.

## What I'd do differently

- **Data association is assumed away.** The Bayesian networks are hand-built,
  with structure and conditional probabilities given. Learning structure from
  data is the harder and more interesting half, and none of it is here.
- **The samplers are untuned.** Metropolis-Hastings uses a fixed proposal;
  adapting it to the target's scale is standard practice and would change the
  comparison above. That the two samplers tie may say more about the proposal
  than about either algorithm.
- **The HMM parameters are given, not learned.** Baum-Welch would estimate them
  from the observation sequences instead, which is what makes HMMs useful when
  you do not already have a labelled model.
- **Search is tested on small graphs.** Romania has 20 nodes and the random
  geometric graphs 60. The bidirectional crossover would be worth confirming at
  10⁴ nodes, where the asymptotics start to bite and the constant factors stop
  dominating.
- **`tridirectional_upgraded` should actually use its heuristic.** It is
  documented and tested as equivalent, which is honest, but the interesting
  version of that function has not been written.

## Provenance

Adapted from work for Georgia Tech's CS 6601, *Artificial Intelligence*
(assignments 1, 3, and 6). Three further assignments were deliberately excluded:
decision trees and k-means/EM duplicate algorithms this portfolio already shows
hand-written elsewhere, and adversarial search depends on a 734-line
instructor-provided game engine.

No submission file carried a licence forbidding publication, so this is a polish
rather than a rewrite — unlike the robotics project in this repository. All
instructor material is excluded: test suites, notebooks, READMEs, helper
modules, and graph data.

The templates did carry tracking. **305 invisible Unicode characters** — runs of
U+034F and U+FE0F — were embedded in instructor comments like `TODO: complete
this function`. They are invisible in an editor and survive copy-paste. None
appear in code written by the author; they mark the course's own template text.
All are removed, and `tests/test_call_sites.py` enforces by Unicode category
that no format, control, or nonspacing-mark character can return.

## References

1. Russell, S., and Norvig, P. *Artificial Intelligence: A Modern Approach*.
   The Romania map and its published optimal routes; the search and Bayesian
   network formulations used here.
2. Hart, P. E., Nilsson, N. J., and Raphael, B. "A Formal Basis for the
   Heuristic Determination of Minimum Cost Paths." *IEEE Transactions on Systems
   Science and Cybernetics*, 1968.
3. Pohl, I. "Bi-directional Search." *Machine Intelligence*, 1971. The original
   analysis, including the caveat about when the two frontiers are worth having.
4. Zhang, N. L., and Poole, D. "A Simple Approach to Bayesian Network
   Computations." *Canadian AI*, 1994. Variable elimination.
5. Geman, S., and Geman, D. "Stochastic Relaxation, Gibbs Distributions, and the
   Bayesian Restoration of Images." *IEEE PAMI*, 1984.
6. Hastings, W. K. "Monte Carlo Sampling Methods Using Markov Chains and Their
   Applications." *Biometrika*, 1970.
7. Viterbi, A. J. "Error Bounds for Convolutional Codes and an Asymptotically
   Optimum Decoding Algorithm." *IEEE Transactions on Information Theory*, 1967.
8. Rabiner, L. R. "A Tutorial on Hidden Markov Models and Selected Applications
   in Speech Recognition." *Proceedings of the IEEE*, 1989.
