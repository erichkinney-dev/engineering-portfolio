# Skills Matrix

Each skill links to the projects that demonstrate it. This document is
evidence-based: a skill appears only once a merged project actually shows it,
so nothing here is aspirational.

**Key:**
`SL` — [Supervised Learning on Forest Cover Type](../projects/cs7641-supervised-learning)
`OL` — [Optimization and Regularization on a Fixed Backbone](../projects/cs7641-optimization)
`UL` — [Unsupervised Learning and Dimensionality Reduction](../projects/cs7641-unsupervised-learning)
`T`  — [Machine Learning for Trading](../projects/cs7646-machine-learning-for-trading)
`R`  — [Classic Robotics Algorithms](../projects/cs7638-robotics-ai-techniques)
`AI` — [Classical AI: Search, Inference, and Sequence Models](../projects/cs6601-classical-ai)
`BV` — [Bayesian Eruption Risk](../projects/isye6420-bayesian-volcano-risk)
`DL` — [ECG Abnormality Detection](../projects/cs7643-ecg-abnormality-detection) *(group project — see its README for which parts are mine)*

## Machine learning

| Skill | Evidence |
| --- | --- |
| Supervised classification, multiclass | `SL` — six models across four families on a 7-class problem |
| Class imbalance handling and diagnosis | `SL` — 48.8% majority class; accuracy vs. Macro-F1 rank models differently, and the study is built around that disagreement |
| Cross-validation and hyperparameter search | `SL` — 5-fold stratified CV, exhaustive grid search refit on Macro-F1 |
| Data leakage control | `SL` — scaler fit inside the pipeline per fold; test set touched once, by one module; pinned by a test |
| Bias–variance analysis | `SL` — learning and complexity curves separating data-limited from capacity-limited behaviour |
| Neural network implementation and training | `SL` — PyTorch MLP with mini-batch SGD, early stopping, best-epoch restoration |
| Model evaluation and metric selection | `SL` — accuracy, Macro-F1, and balanced accuracy reported together with per-class breakdowns |
| Exploratory data analysis | `SL` — data dictionary, quality report, leakage scan, risk register |
| Controlled ablation | `OL` — architecture frozen so every difference is attributable to the training procedure, not capacity |
| Optimizer selection and tuning | `OL` — seven conditions isolating momentum, Nesterov, adaptive scaling, bias correction, decoupled decay |
| Regularization | `OL` — L2, dropout, label smoothing, and early stopping swept and judged on minority recall rather than accuracy |
| Multi-seed stability analysis | `OL` — median and IQR over three seeds, so differences are read against noise rather than asserted over it; `UL` — PCA's value shown to be a 4× smaller seed spread rather than accuracy |
| Clustering | `UL` — K-Means and Gaussian mixtures swept over k, selected by elbow, silhouette, and BIC without reference to labels |
| Cluster validity analysis | `UL` — internal and external metrics reported together, and shown to disagree systematically on this dataset |
| Dimensionality reduction | `UL` — PCA, ICA, and random projection compared on variance, non-Gaussianity, and distance preservation |
| Backtesting and held-out evaluation | `T` — in-sample and out-of-sample windows fixed in advance; the learner's advantage inverts across them |
| Reinforcement learning | `T` — tabular Q-learning with Dyna replay, converging in 8.6x fewer episodes than plain Q-learning |
| Manifold learning | `UL` — UMAP as the strongest test of whether weak results reflect linear methods or the data itself |
| Deep learning architecture implementation | `DL` — 1D CNN, temporal attention, and CNN-LSTM written from scratch in PyTorch, each sized to a comparable parameter count so the comparison isolates structure rather than capacity |
| Attention mechanisms | `DL` — multi-head temporal attention over CNN feature positions, replacing global pooling, with the learned weights extracted from the trained model |
| Model interpretability | `DL` — attention is *below* uniform at the R-peak (0.41–0.71) and peaks 25 ms before it, near-identically across all four classes — the evidence that the gain is a shifted decision boundary, not rare-class detection |
| Data augmentation | `DL` — amplitude, time-shift, and noise augmentation ablated individually and together; worth +0.110 Macro-F1 to the plain CNN and nothing at all to the attention model |
| Domain shift and generalization | `DL` — inter-patient split with no patient in both train and test, the setting where published 99%-accuracy heartbeat classifiers collapse to ~0.34 Macro-F1 |

## Algorithms and theory

| Skill | Evidence |
| --- | --- |
| Decision trees and pruning | `SL` — `ccp_alpha` cost-complexity pruning sweep |
| k-Nearest Neighbours | `SL` — k, weighting, and distance-metric sweep; curse-of-dimensionality analysis |
| Support vector machines and kernels | `SL` — linear vs. RBF as a test of boundary nonlinearity |
| Gradient descent and optimisation | `SL` — plain SGD under an explicit no-momentum constraint; learning-rate sensitivity study |
| Activation functions | `SL` — ReLU/GELU/SiLU/tanh compared at fixed architecture |
| Experimental design and hypothesis testing | `SL` — hypothesis registered before tuning, then evaluated and partially refuted; `OL` — three pre-registered hypotheses, each resolved against explicit acceptance criteria |
| Custom optimizer implementation | `OL` — Adam without bias correction, written as a `torch.optim.Optimizer` subclass |
| Coupled vs. decoupled weight decay | `OL` — the largest single effect measured: +0.267 Macro-F1 for decoupled weight decay over coupled L2 |
| Randomized optimization | `OL` — RHC, SA, and GA as gradient-free search, and why final-layer search cannot fix a frozen representation |
| Compute budgeting | `OL` — gradient and function evaluations counted separately so methods compete on equal cost |
| Model selection without labels | `UL` — elbow, silhouette, and BIC; and why BIC is required when log-likelihood always rises with capacity |
| Johnson–Lindenstrauss distance preservation | `UL` — random projection judged on distance distortion, with reconstruction error showing what it discards |
| Decision trees from primary sources | `T` — Quinlan-style recursive splitting and a random-split variant, both hand-written |
| Ensemble methods | `T` — bootstrap aggregation over arbitrary learner classes, with a variance-reduction test |
| Inductive bias | `T` — data constructed to defeat a chosen learner, demonstrating the no-free-lunch claim concretely |
| Effective rank | `UL` — entropy-based `exp(H(p))` measure of how many directions actually carry variance |
| Graph search, and the cost of it | `AI` — breadth-first, uniform-cost, A\*, bidirectional and tridirectional variants, all hand-written over one weighted graph that counts expansions, so seven searches are measured on identical terms. The null heuristic is kept deliberately, because it reduces A\* to uniform-cost search exactly and the tests use that as a check |
| Reading algorithm cost rather than restating it | `AI` — six searches return an identical path, so cost is the only thing separating them: bidirectional search measured **9% more expensive** on the Romania map, the coursework's "upgraded" tridirectional variant found to never reference its heuristic (identical 21,682 expansions across all 1,140 goal triples), and both tridirectional variants shown to be **non-optimal** on 13.2% of triples |
| Probabilistic graphical models | `AI` — Bayesian network as a product of conditionals, with variable elimination implemented directly: factors aligned by name, fewest-neighbours-first elimination order |
| Markov chain Monte Carlo, implemented | `AI` — Gibbs and Metropolis-Hastings written from the construction rather than called from a library, evidence held fixed, and both validated against exact inference; the expectation that Gibbs converges faster did not survive measurement — it won 4, 3 and 6 times out of 8 across three budgets |
| Dynamic programming over sequences | `AI` — Viterbi and a multidimensional variant over Gaussian emissions with a left-to-right topology, cross-checked against brute-force enumeration |
| Cross-validating implementations against each other | `AI` — five searches agreed on all 190 node pairs and three inference methods to four decimals before any result was reported, which is what made the tridirectional non-optimality visible |
| High-order numerical methods | [TriCubic MARS](../research/tricubic-mars) — fourth-, sixth- and eighth-order convergence demonstrated on three benchmarks, verified against a published reference implementation to machine precision |
| Computational geometry | [TriCubic MARS](../research/tricubic-mars) — per-triangle volume fractions by Green's theorem over spline fragments, avoiding assembly of clipped curvilinear polygons; linear in pieces and cells |
| Degenerate-case handling | [TriCubic MARS](../research/tricubic-mars) — curve-edge crossings by bracketed root finding, near-vertex crossings snapped within a user tolerance shown not to cost accuracy, inside/outside by connected components |
| Numerical verification against a reference | [TriCubic MARS](../research/tricubic-mars) — 16 golden tests against the original implementation: splines to 1e-12 relative, tracking to 1e-15 absolute, several quantities exactly equal |

## Software engineering

| Skill | Evidence |
| --- | --- |
| Python packaging | All seven — `src/` layout, installable via `pyproject.toml`, each exposing both a console entry point (`covertype-sl`, `classical-ai`, `volcano-risk`, …) and `python -m <package>`; the `src/` layout is what makes the editable install mandatory rather than optional |
| API design | `SL` — scikit-learn estimator contract implemented so a custom model runs in the standard harness; `R` — filters generic over their state type, so one implementation serves tracking, localization, and parameter estimation |
| Testing | `SL` — 88 tests, synthetic fixture removing the 79 MB dataset dependency; `OL` — 103 pinning the experimental controls; `UL` — 92 asserting closed-form mathematics; `T` — 77 covering hand-written algorithms; `R` — 197 including deliberate failure-mode tests; `AI` — 158 cross-validating six searches against each other on every node pair; `BV` — 78 recovering known parameters from simulated data; `DL` — 42 on synthetic waveforms, so the suite runs without the 95 MB download. 835 total, all but the MCMC suite under 5s |
| CLI design | All seven — every project runs end to end from one command, with per-stage invocation for development; `SL` is the most elaborate at 12 stages with dependency ordering and lazy imports, `AI` the leanest at `python -m classical_ai all` in ~10 s |
| Reproducibility engineering | `SL` — single seed threaded throughout; sorted split indices; pinned dependencies. Repository-wide — `SOURCE_DATE_EPOCH` fixed in both the Makefile and the package `__init__`, because setting it in one place covered `make reproduce` and silently lapsed for `python -m <package>`, and a guarantee that depends on which command you typed is not one |
| Code quality tooling | All seven — each carries its own `ruff` configuration and passes `ruff check`, enforced repository-wide in CI. Formatting is deliberately *not* auto-enforced: several projects use aligned-column assignments that `ruff format` would strip, so the lint rules carry the quality bar instead |
| Technical writing | All seven — a report per project, each restructured for a general reader rather than submitted as coursework; `SL` with explicit limitations ([report](../projects/cs7641-supervised-learning/report/report.md)), `OL` revised following peer review ([report](../projects/cs7641-optimization/report/report.md)), `AI` stating outright what it does *not* implement or claim — structure learning, Baum-Welch — so the scope cannot be read generously ([report](../projects/cs6601-classical-ai/report/report.md)) |
| Debugging version drift | `T` — three latent defects surfaced only by running the pipeline: an f-string producing invalid matplotlib mathtext, and two `scipy.stats.mode` indexing changes that silently collapsed a prediction vector to a scalar. Repository-wide — the interpreter each project is verified against is recorded and tested rather than inferred from its `requires-python` bound; see [CONVENTIONS](CONVENTIONS.md#python-versions) |
| Static analysis for defect classes | `OL`, `UL`, `T` — AST guards for unqualified imports at any nesting depth, call-site/signature drift, and artifacts silently excluded from version control; `R` — adds a licence-provenance guard and an import-side-effect check that caught `__main__.py` running the whole pipeline on import; `AI` — a Unicode-category guard against invisible tracking characters, written that way after a hand-listed one missed 153 of 164 |

## Tooling and infrastructure

| Skill | Evidence |
| --- | --- |
| CI/CD | Repository-wide — GitHub Actions with a dynamic per-project test matrix |
| Build automation | All seven — identical `make help / install / reproduce / test / lint / fix / clean / verify` surfaces, so a reader who learns one project can drive any of them; plus `make data` where a download is needed (`SL`, `BV`) and `make refit` where a cached artifact must be recomputed (`UL`) |
| Git workflow | Repository-wide — feature branches, scoped conventional commits, pull requests, pre-push guardrail |
| Dependency management | `SL` — pinned `requirements.txt` with the provenance gap documented rather than hidden; `OL` — pins a different torch major.minor, which is why requirements live per project rather than at the root; `SL`, `OL`, `UL` additionally cap `requires-python` at `<3.13`, because the torch versions they pin publish no wheels beyond 3.12 — a bound derived from the pin rather than copied between projects |
| Cross-project dependency management | `OL`, `UL` — both inherit `SL`'s data split and carry it locally rather than reaching across directories, so no project can break another |
| Reproducibility verification | All seven — `make verify` regenerates every figure and table and fails if a committed artifact changed; the sweep that introduced it found a non-deterministic search, a pipeline that could not run headless, and wall-clock timings in four result tables, none of which any test suite noticed. Two projects (`SL`, `OL`) declare `VERIFY_EXCLUDE` entries, each carrying a comment explaining why that artifact is machine-dependent, so the exceptions are reviewable rather than silently tolerated. CI gates on `AI`, the one project whose tables reproduce byte-for-byte across platforms — a narrower set than "fast enough to run", and the difference was measured rather than assumed |

## Robotics

| Skill | Evidence |
| --- | --- |
| Bayesian state estimation | `R` — Kalman filter and particle filter implemented from the recursive Bayes formulation, not from a library |
| Numerical stability in filters | `R` — Joseph-form covariance update, asserted symmetric and positive-definite after 500 updates; solve rather than invert throughout |
| Sequential Monte Carlo | `R` — systematic resampling with the count bound asserted over 200 draws; effective-sample-size degeneracy guard; roughening against particle depletion |
| SLAM | `R` — online GraphSLAM in the information form; previous pose marginalized by Schur complement, so state size is independent of run length |
| Matrix conditioning | `R` — diagnosed a five-order-of-magnitude accuracy loss caused by weights of 1e6 entering the information matrix, and fixed it by reweighting rather than by adding regularisation |
| Classical control | `R` — PID with anti-windup, each term tested by the failure only it can fix |
| Derivative-free optimization | `R` — twiddle coordinate descent tuning gains against a non-differentiable simulator |
| Heuristic search | `R` — A* and Dijkstra sharing one implementation; found tie-breaking worth 8.03x where the heuristic choice was worth 1.12x |
| Markov decision processes | `R` — stochastic value iteration; identified and fixed a malformed Bellman operator whose greedy policy cycled instead of reaching the goal |
| Evaluating stochastic policies | `R` — policies executed under the dynamics they were solved for, after establishing that tracing them deterministically measures the wrong thing |

## Statistical modelling

| Skill | Evidence |
| --- | --- |
| Bayesian inference on observational data | `BV` — priors, likelihood and posterior predictive quantities on a 10,000-record eruption catalogue, with PyMC providing only the sampler |
| Survival analysis with censoring | `BV` — right-censored intervals via a survival-function likelihood; the bias from mishandling them is reproduced on simulated data and asserted in both size and direction |
| Model comparison as a decision, not a formality | `BV` — fitting both candidate models to every subject showed the assignment worth up to 18.8x in the reported probability |
| MCMC convergence diagnostics | `BV` — R-hat and effective sample size checked on all 32 fits, with a `converged` property that refuses to treat an unconverged fit as a weaker answer |
| Validating statistical code by simulation | `BV` — models must recover known parameters from data generated with them, including recovering shape 1.0 from a genuinely memoryless process |
| Recognising data artefacts as data artefacts | `BV` — a Weibull shape near 0.5 across every volcano turned out to measure Holocene record-keeping rather than volcanic hazard, inverting the fitted physics |
