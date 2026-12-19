# Engineering Portfolio — Erich Kinney

Machine learning, scientific computing and software engineering work. Most of it
originates as graduate coursework from the OMSCS program at Georgia Tech, rebuilt
to production standards: packaged code, real tests, pinned dependencies, and
results that regenerate from source with a single command.

## About this repository

**This is the documentation layer.** It holds the write-ups, results, figures and
architecture notes for each project. For the coursework projects it does not hold
the source code.

That is deliberate. Publishing solutions to Georgia Tech coursework publicly would
breach the academic honor policy, so the code lives in a private repository.
Describing the work is not publishing a solution, which is what this repository is.

> ### Source available on request
>
> Happy to grant read access to the private repository, or to walk through any of
> it on a call. Open an issue here or get in touch and I will add you as a
> collaborator.

One project is an exception: the [TriCubic MARS](research/tricubic-mars) research
below is not Georgia Tech coursework, so **its full MATLAB source is included here**.

## Projects

| Project | What it asks | Headline result |
| --- | --- | --- |
| **[Supervised Learning on Forest Cover Type](projects/cs7641-supervised-learning)**<br>[report](projects/cs7641-supervised-learning/report/report.md) | Which of six models across four families wins on a severely imbalanced 7-class problem? | **No model dominates.** RBF SVM wins accuracy (0.822), kNN wins Macro-F1 (0.714) — the metric you trust picks the winner. |
| **[Optimization and Regularization on a Fixed Backbone](projects/cs7641-optimization)**<br>[report](projects/cs7641-optimization/report/report.md) | With the network frozen, which training lever is worth pulling first? | **The weight-decay coupling decision mattered ~10× more than optimizer choice** — worth +0.267 Macro-F1, while seven optimizers spanned 0.039. |
| **[Unsupervised Learning and Dimensionality Reduction](projects/cs7641-unsupervised-learning)**<br>[report](projects/cs7641-unsupervised-learning/report/report.md) | Does reshaping the feature space make its structure line up with the labels? | **Every reduction improved geometry; none improved label alignment.** UMAP triples silhouette (0.449 vs 0.136) and still reaches ARI 0.067. |
| **[Machine Learning for Trading](projects/cs7646-machine-learning-for-trading)**<br>[report](projects/cs7646-machine-learning-for-trading/report/report.md) | Can a learner discover trading rules a human would not write by hand? | **In-sample yes, out-of-sample no.** The learner beat hand-written rules on Sharpe 1.58 to 1.02, then inverted to 0.41 against 0.64. |
| **[Classic Robotics Algorithms](projects/cs7638-robotics-ai-techniques)**<br>[report](projects/cs7638-robotics-ai-techniques/report/report.md) | What do you learn implementing the standard robotics algorithms that reading about them does not teach? | **Four textbook claims failed measurement.** A* tie-breaking was worth 8.03x where the heuristic choice was worth 1.12x; particle count buys reliability (80% to 7% failures), not accuracy. |
| **[Classical AI: Search, Inference, and Sequence Models](projects/cs6601-classical-ai)**<br>[report](projects/cs6601-classical-ai/report/report.md) | When every algorithm returns the same answer, what actually separates them? | **Cost, and it is invisible unless measured.** Bidirectional search costs 9% *more* on a road map; the coursework's "upgraded" tridirectional search was byte-identical to the plain one across 1,140 goal triples. |
| **[Bayesian Eruption Risk](projects/isye6420-bayesian-volcano-risk)**<br>[report](projects/isye6420-bayesian-volcano-risk/report/report.md) | How likely is each of the 16 Decade Volcanoes to erupt in the next decade? | **The record matters more than the posterior.** Fitted to the full Holocene catalogue the model gives Etna 0.16; fitted to 1800 onwards, 0.95. Etna erupts every two years. |
| **[ECG Abnormality Detection](projects/cs7643-ecg-abnormality-detection)** *(group project)*<br>[report](projects/cs7643-ecg-abnormality-detection/report/report.md) | Can attention or augmentation make a heartbeat classifier generalize to patients it has never seen? | **Both help; neither for the reason claimed.** Attention lifts macro F1 from 0.338 to 0.392 by making fewer false ventricular calls, not by finding the rare classes — and augmentation, worth +0.110 to the plain CNN, is worth nothing to attention. |

| Project | Algorithms | Stack | Tests | Full run |
| --- | --- | --- | ---: | ---: |
| Supervised Learning | Decision Tree, kNN, SVM (linear/RBF), MLP — scikit-learn and hand-written PyTorch | Python, scikit-learn, PyTorch, pandas | 88 | hours |
| Optimization | SGD/momentum/Nesterov, Adam family incl. a hand-written no-bias-correction variant, AdamW, RHC/SA/GA | Python, PyTorch, pyperch | 103 | ~13 min |
| Unsupervised Learning | K-Means, Gaussian mixtures (EM), PCA, ICA, random projection, UMAP | Python, scikit-learn, UMAP, PyTorch | 92 | ~16 min |
| Machine Learning for Trading | Decision tree, random tree, bagging, tabular Q-learning with Dyna, five technical indicators — all hand-written | Python, NumPy, pandas, SciPy | 77 | ~20 sec |
| Classic Robotics Algorithms | Kalman filter, particle filter, online GraphSLAM, PID, twiddle, A*, Dijkstra, value iteration — all hand-written | Python, NumPy, matplotlib | 197 | ~40 sec |
| Classical AI | BFS, uniform-cost, A*, bidirectional and tridirectional search, Bayes nets, variable elimination, Gibbs, Metropolis-Hastings, Viterbi — all hand-written | Python, NumPy, matplotlib | 158 | ~10 sec |
| Bayesian Eruption Risk | Exponential and Weibull survival models with right-censored likelihoods, MCMC, posterior predictive probabilities | Python, PyMC, ArviZ, NumPy, pandas | 78 | ~60 sec |
| ECG Abnormality Detection | 1D-CNN, CNN with temporal attention, CNN-LSTM, on-the-fly signal augmentation, bootstrap confidence intervals over patients — all hand-written PyTorch | Python, PyTorch, wfdb, pandas, scikit-learn | 42 | hours |

Each project directory contains a `README.md` covering the goal and outcome, the
underlying theory, the algorithms implemented, and the skills demonstrated —
plus a single command to reproduce every result.

## Research

Graduate research in computational mathematics from Zhejiang University,
included with its paper and its complete source.

| Work | Contribution |
| --- | --- |
| **[Fourth- to eighth-order interface tracking on unstructured triangular meshes](research/tricubic-mars)**<br>[paper (PDF, 17pp)](research/tricubic-mars/tricubic-mars-interface-tracking.pdf) · [MATLAB source](research/tricubic-mars/code) | Extends the cubic MARS interface-tracking method from Cartesian grids to arbitrary triangular meshes, keeping fourth-, sixth- and eighth-order accuracy. Reproduces the published reference implementation to machine precision, and the accuracy is insensitive to mesh quality down to 1.2° minimum angles |

## Skills

[docs/SKILLS.md](docs/SKILLS.md) maps each capability to the specific project
evidence for it.

## Engineering standards

[docs/CONVENTIONS.md](docs/CONVENTIONS.md) documents the structure, testing and
documentation standards every project follows — the conventions the private
repository is built and continuously checked against.

## A note on academic coursework

Projects originating as Georgia Tech coursework contain **only my own work**,
unless the project is clearly marked as a group project — in which case its README
states which parts are mine, and the report names every contributor. Exactly one
project is in that category: the CS 7643 ECG study, included with my teammates'
agreement. Instructor-provided starter code, datasets, assignment specifications
and course materials are excluded entirely.
