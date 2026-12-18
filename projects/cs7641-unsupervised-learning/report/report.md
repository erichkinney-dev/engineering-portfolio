# Unsupervised Learning and Dimensionality Reduction on Forest Cover Type

**Erich Kinney** · Georgia Institute of Technology

Clustering, dimensionality reduction, clustering *after* reduction, a supervised
backbone retrained on reduced features, and a nonlinear manifold study — five
parts on the same 20,000-row Covertype sample used by the
[supervised learning](../../cs7641-supervised-learning) and
[optimization](../../cs7641-optimization) studies.

The result is one consistent, quantified negative:

> **Every dimensionality-reduction method improved geometric compactness.
> Not one improved label alignment.** UMAP produces by far the cleanest geometry
> — silhouette 0.449 against the original space's 0.136 — and still reaches only
> ARI 0.067. The feature space is organised by smooth environmental gradients,
> not by cover type, and no amount of reshaping changes that.

---

## Problem

Covertype's 54 features mix ten continuous terrain measurements with 44 sparse
binary indicators, across seven forest cover types. The supervised studies showed
it is learnable with labels. The question here is what structure exists
*without* them — and whether reshaping the feature space makes that structure
line up any better with the classes.

This matters practically. Improved internal metrics after DR are routinely read
as "better structure". This study tests whether that reading survives contact
with the labels.

## Approach

**Preprocessing for mixed types.** Continuous features standardized, binary
indicators passed through unscaled — the same leakage-safe treatment as the
supervised study, so results are comparable across all three projects.

**Label discipline.** Labels never influence how anything is *fit*. They are
used only afterward, to score partitions that already exist. Part 4 is the
exception by design: it is supervised, and there scaling and DR are fit on the
14,400-row training split only, then applied to validation and test.

**Two metric families, reported together.** Internal metrics (silhouette,
Davies–Bouldin, Calinski–Harabasz) measure geometry. External metrics (ARI, NMI,
homogeneity, completeness) measure label agreement. Keeping both visible is the
point of the study — they disagree, and the disagreement is the finding.

**Four hypotheses registered before results**, each tied to a measured property
of the feature space: only Elevation carries substantial class signal
(η² = 0.617 against a median of 0.031), mean absolute correlation is 0.193, and
five of ten continuous features have |skew| > 1.

## Implementation

- **Part 1** — K-Means (k-means++ with 10 restarts) and Gaussian mixtures by EM
  across four covariance types, swept over k ∈ {2…15}, selected by elbow,
  silhouette, and BIC.
- **Part 2** — PCA, FastICA, and sparse random projection, with rank guards,
  reconstruction error, kurtosis-based ICA component selection, and seed-stability
  measurement.
- **Part 3** — all six DR × algorithm combinations re-clustered and compared
  against the original-space baseline.
- **Part 4** — the fixed supervised backbone retrained on each representation.
- **Part 5** — UMAP, with a transform check on held-out rows.

Hand-written: the clustering and DR harnesses, the entropy-based effective-rank
measure, the distance-preservation diagnostics, ICA stability matching, and the
seed-variability machinery. Library-provided: scikit-learn's estimators and
metrics, `umap-learn`, and PyTorch for the backbone.

## Results

### Part 1 — clustering does not recover cover type

| Model | Silhouette | Davies–Bouldin | ARI | NMI |
|---|---:|---:|---:|---:|
| K-Means, k=2 (selected) | **0.186** | 2.004 | 0.004 | 0.002 |
| K-Means, k=7 (reference) | 0.136 | **1.787** | 0.022 | 0.065 |
| GMM, 15 comp. (lowest BIC) | −0.001 | 3.602 | 0.069 | 0.179 |
| GMM, 7 comp. (reference) | 0.025 | 4.065 | **0.092** | 0.148 |

The two metric families point in opposite directions. K-Means wins every internal
metric; GMM wins every external one. Best ARI across all reported models is
**0.092** — against 1.0 for perfect agreement and ~0 for chance.

Internal selection also chose **k = 2** while the data has seven classes: the
dominant geometric split is an environmental gradient, not a cover-type boundary.

### Part 2 — reduction diagnostics

| Method | Components | Main diagnostic | Reconstruction err. | Stability |
|---|---:|---|---:|---|
| PCA | 10 | 92.2% cumulative variance | 0.273 | deterministic |
| ICA | 10 | mean abs. excess kurtosis 2.32 | — | matched \|r\| 1.000 |
| RP | 10 | corr(d, d_proj) 0.812 | 0.887 | corr range 0.116 |

PCA needs 10 of 54 components for 92.2% of the variance. RP's reconstruction
error of 0.887 is near the 1.0 that "predict nothing" would score — it preserves
distances approximately, not content.

### Part 3 — geometry improves, labels do not

| Space | K-Means silhouette | K-Means ARI | GMM ARI |
|---|---:|---:|---:|
| Original (54-D) | 0.136 | 0.022 | 0.092 |
| PCA (10-D) | 0.157 | 0.022 | 0.006 |
| ICA (10-D) | 0.147 | 0.037 | 0.017 |
| RP (10-D) | **0.162** | 0.032 | 0.031 |

![Clustering diagnostics after reduction](figures/p2_dr_diagnostics.png)

Silhouette rises under every reduction. ARI does not move — and GMM's *falls*,
from 0.092 to 0.006 under PCA. Compactness improved; meaning did not.

### Part 4 — reduction costs supervised performance

| Representation | Dims | Params | Macro-F1 | Seed spread |
|---|---:|---:|---:|---:|
| Original | 54 | 15,751 | **0.703** | 0.130 |
| PCA | 10 | 10,119 | 0.644 | **0.030** |
| ICA | 10 | 10,119 | 0.628 | 0.063 |
| RP | 10 | 10,119 | 0.626 | 0.077 |

Every reduction loses accuracy. PCA is the least damaging and buys something
real in exchange: a **4× smaller seed spread** (0.130 → 0.030), so it trades
about 0.06 Macro-F1 for markedly more stable training.

### Part 5 — the cleanest geometry, still no labels

| Space | Dims | Silhouette | Davies–Bouldin | ARI | NMI |
|---|---:|---:|---:|---:|---:|
| Original | 54 | 0.136 | 1.787 | 0.022 | 0.065 |
| PCA | 2 | 0.350 | 0.890 | 0.027 | 0.065 |
| **UMAP** | 2 | **0.449** | **0.787** | 0.067 | **0.183** |

![UMAP against PCA in two dimensions](figures/p5_umap_scatter.png)

UMAP triples the silhouette of the original space and roughly halves
Davies–Bouldin. Its ARI reaches 0.067 — the best of any 2-D view, and still
close to nothing.

## Analysis

**The two metric families disagree, systematically and in one direction.** Across
all five parts, every intervention that improved geometry left label alignment
flat or worse. That is not noise; it is the same result five times, which is what
makes it a property of the data rather than of any algorithm.

**The structure that exists is real — it just isn't cover type.** Internal
selection picking k = 2 on seven-class data, and only Elevation carrying
substantial class signal (η² = 0.617 versus a 0.031 median), both point the same
way: the feature space is organised by smooth environmental gradients. Clusters
track elevation and wilderness area. Cover type is a label applied across those
gradients, not a partition of them.

**This is why "internal metrics improved" is a weak claim.** RP produced the best
K-Means silhouette of any space (0.162) while reconstructing the data at 0.887
relative error — close to discarding it entirely. A method can make points look
tidier by throwing information away. Without external metrics, that is
indistinguishable from finding structure.

**PCA's real value is stability, not accuracy.** It was the only reduction useful
on more than one axis, and its benefit was not the one usually advertised: it
cost 0.06 Macro-F1 and returned a 4× reduction in seed-to-seed variance. That is
a legitimate trade for a deployment that must behave predictably, and a bad one
if accuracy is the objective.

**UMAP is the honest test of the whole thesis.** If any method could find
label-aligned structure, a nonlinear manifold method producing the cleanest
geometry in the study would. It found the best geometry and still no labels —
which is the strongest available evidence that the limitation is intrinsic to
Covertype rather than a failure of linear methods.

## What I'd do differently

- **Only Elevation was examined as a candidate organising gradient.** The claim
  that clusters track environmental gradients would be far stronger with the
  partitions regressed against each continuous feature, rather than resting on
  one η² value and inspection.
- **GMM's Gaussian assumption was strained and I noted it without acting.** Five
  of ten continuous features have |skew| > 1. Fitting on transformed features, or
  using a mixture family that tolerates skew, would separate "EM is wrong for this
  data" from "there is nothing to find".
- **Internal selection chose k = 2, and the analysis mostly reports k = 7
  anyway.** Reporting a reference k the selection criterion rejected is defensible
  for comparison, but it deserves to be stated as a deliberate departure rather
  than presented alongside as an equal.
- **Density-based and spectral clustering were named as future work, not run.**
  They are exactly the methods suited to gradient-dominated data, so their absence
  is the largest gap between what the study concludes and what it demonstrates.
- **ARI and NMI carry no confidence intervals.** Differences like 0.022 versus
  0.037 are treated as ordered, and with three seeds that ordering is not
  established.

## Reproduction

```bash
make install && make reproduce
```

No dataset download is required — the sample and splits are committed under
`data/`. A full run takes roughly 16 minutes on a CPU; the Part 1 and Part 3
clustering sweeps dominate.

**Verified.** The full seven-stage pipeline was run end to end after the code was
restructured for this repository. Every metric reproduced exactly: ARI, NMI,
silhouette, and Davies–Bouldin are bit-identical across all 84 clustering runs,
as are the Part 2 diagnostics, the Part 4 supervised results, and the Part 5
comparison. Eight of nine figures are byte-identical.

The only numeric movement was in wall-clock timings and in eleven K-Means
`inertia` values, which differ by at most **3.4 × 10⁻¹⁶ relative** — about 1.5
times double-precision epsilon, i.e. floating-point summation order rather than
any change in the fit. Those inertia values agree to roughly fifteen significant
figures, and every metric derived from the same partitions is identical.

**On the UMAP cache.** Part 5 loads a committed embedding
(`results/p5_umap_embedding.npy`) rather than recomputing it. UMAP is stochastic
and its `numba` backend is not bit-reproducible across versions or hardware, so
the cache is what keeps the committed Part 5 figures checkable against the code
that produced them. `make refit` recomputes it, and the figures may shift
slightly — that is the documented behaviour, not a defect.

## References

Full citations are in the submitted report
(`original/UL_Report_ekinney3-1.pdf` (not included here — see the private repository)). The
dataset is Blackard & Colorado State University's Covertype via the UCI Machine
Learning Repository.

---

*Originally produced for CS 7641 (Machine Learning), Georgia Tech OMSCS, Summer
2026. Restructured here for a general reader; findings and conclusions are
unchanged from the submitted version.*
