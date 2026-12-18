# Unsupervised Learning and Dimensionality Reduction

> **Documentation only.** This public repository holds the write-up, results and
> figures for this project. The source code lives in a private repository, kept
> private to comply with Georgia Tech's academic honor policy —
> **source available on request.**

Clustering, dimensionality reduction, clustering *after* reduction, a supervised
backbone retrained on reduced features, and a nonlinear manifold study — five
parts on the Forest Cover Type dataset.

**Full write-up:** [`report/report.md`](report/report.md)

---

## Goal and outcome

Determine what structure exists in Covertype's feature space without labels, and
whether reshaping that space makes the structure align any better with the seven
cover types.

**Outcome: every reduction improved geometry. None improved label alignment.**

| Space | Dims | Silhouette | ARI | NMI |
|---|---:|---:|---:|---:|
| Original | 54 | 0.136 | 0.022 | 0.065 |
| PCA | 2 | 0.350 | 0.027 | 0.065 |
| **UMAP** | 2 | **0.449** | 0.067 | **0.183** |

UMAP triples the silhouette of the original space and halves Davies–Bouldin, and
still reaches only ARI 0.067 — against 1.0 for perfect agreement and ~0 for
chance. The same pattern holds across all five parts: compactness improves,
meaning does not.

That is the practically useful finding. "Internal metrics improved after DR" is
routinely read as "better structure"; here it demonstrably is not. Random
projection produced the best K-Means silhouette of any space (0.162) while
reconstructing the data at 0.887 relative error — close to discarding it
entirely. **A method can make points look tidier by throwing information away.**

![UMAP against PCA in two dimensions](report/figures/p5_umap_scatter.png)

Dimensionality reduction also *costs* supervised performance — but PCA buys
something real in exchange:

| Representation | Dims | Params | Macro-F1 | Seed spread |
|---|---:|---:|---:|---:|
| Original | 54 | 15,751 | **0.703** | 0.130 |
| PCA | 10 | 10,119 | 0.644 | **0.030** |
| ICA | 10 | 10,119 | 0.628 | 0.063 |
| RP | 10 | 10,119 | 0.626 | 0.077 |

PCA trades ~0.06 Macro-F1 for a **4× smaller seed-to-seed spread** — a good deal
if predictable behaviour matters, a bad one if accuracy does.

## Theory

- **Internal vs. external cluster validity** — geometry and label agreement are
  different questions, and on this dataset they disagree systematically.
- **K-Means vs. Gaussian mixtures** — centroid partitioning against density
  modelling; K-Means wins every internal metric here, GMM every external one.
- **Model selection without labels** — elbow, silhouette, AIC/BIC, and why BIC
  is needed when log-likelihood always rises with capacity.
- **PCA, ICA, and random projection** — variance, non-Gaussianity, and the
  Johnson–Lindenstrauss distance-preservation guarantee as three different
  objectives.
- **Effective rank** — an entropy-based measure of how many directions actually
  carry variance.
- **Nonlinear manifold learning** — UMAP as the strongest available test of
  whether the limitation is linear methods or the data itself.
- **Leakage discipline in unsupervised work** — labels used only to score
  partitions after fitting, never to fit them.

## Algorithms

**Implemented by hand**
- Clustering harness: sweeps, restart handling, contingency tables, and paired
  internal/external metric reporting
- Entropy-based effective rank, `exp(H(p))` over normalized eigenvalues
- Distance-preservation diagnostics: correlation, distortion ratio distribution,
  and fraction of pairs preserved within ±10%
- ICA component matching for cross-seed stability, and RP seed-variability
  measurement
- Rank guards that refuse component counts exceeding the numerical rank, so
  whitening cannot divide by a zero singular value

**Library-provided** — scikit-learn's `KMeans`, `GaussianMixture`, `PCA`,
`FastICA`, `SparseRandomProjection` and cluster metrics; `umap-learn`; PyTorch
for the backbone.

## Skills demonstrated

`Python` · `scikit-learn` · `UMAP` · `PyTorch` · `NumPy` · `pandas` ·
`matplotlib` · `seaborn` · `pytest` · `make`

Unsupervised methodology · cluster validity analysis · dimensionality reduction ·
manifold learning · model selection without labels · leakage control ·
multi-seed stability analysis · reproducibility engineering · technical writing

## Running it

```bash
make install     # editable install with dev extras
make reproduce   # regenerate every figure and table
```

**No dataset download is required** — the sample and splits are committed under
`data/`. A full run takes roughly 20 minutes on a CPU; the Part 1 clustering
sweep dominates.

```bash
python -m covertype_ul --list    # 7 stages in dependency order
python -m covertype_ul dr        # just the reduction diagnostics
make refit                       # recompute the cached UMAP embedding
```

Tests run in ~4 seconds:

```bash
make test
```

## Layout

```
├── src/covertype_ul/     # 15 modules: clustering, DR, manifold, backbone, CLI
├── tests/                # 92 tests
├── report/
│   ├── report.md         # the write-up
│   ├── figures/          # 18 figures, all regenerated by the code
│   └── original/         # submitted PDF and LaTeX source
├── results/              # 41 result tables + LaTeX snippets
└── data/                 # inherited sample and splits (655 KB, committed)
```

## Relationship to the other projects

This study clusters the same 20,000-row sample as
[Supervised Learning on Forest Cover Type](../cs7641-supervised-learning), and
Part 4 retrains that project's backbone on reduced features — so the comparisons
only hold against identical rows. As with
[the optimization study](../cs7641-optimization), those derived artifacts are
committed here rather than reached for across projects. See
[`data/README.md`](data/README.md).

## Reproducibility

Seeds 42/43/44, single-threaded CPU PyTorch with deterministic algorithms.
`src/covertype_ul/data.py` runs first and asserts the sample, split, and
preprocessing all match the source study before any result is produced.

**Verified end to end.** The full pipeline was re-run after the restructure and
every metric reproduced exactly — ARI, NMI, silhouette, and Davies–Bouldin are
bit-identical across all 84 clustering runs, and eight of nine figures are
byte-identical. The only movement was wall-clock timing plus eleven K-Means
`inertia` values differing by at most 3.4 × 10⁻¹⁶ relative, which is
floating-point summation order rather than a change in the fit.

**One documented exception.** `results/p5_umap_embedding.npy` is committed
because UMAP is stochastic and its `numba` backend is not bit-reproducible across
versions or hardware. The cache is what keeps the Part 5 figures checkable
against the code; `make refit` recomputes it and the figures may shift slightly.
That is documented behaviour, not a defect — details in
[`data/README.md`](data/README.md).

As with the sibling projects, the original conda environment specified only lower
bounds, so `requirements.txt` pins the versions resolved from it.

---

*Coursework for CS 7641 (Machine Learning), Georgia Tech OMSCS, Summer 2026.
Rebuilt to the standards in [`docs/CONVENTIONS.md`](../../docs/CONVENTIONS.md).
Findings and conclusions are unchanged from the submitted version.*
