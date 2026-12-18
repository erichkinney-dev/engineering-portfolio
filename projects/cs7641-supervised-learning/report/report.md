# Evaluating Supervised Learning Models on Forest Cover Type

**Erich Kinney** · Georgia Institute of Technology

Four supervised learning families compared on multiclass classification of the
Forest Cover Type dataset, with the comparison designed so that the *reason* for
each performance difference is recoverable — not just the ranking.

The headline finding is a negative one, and it is the interesting part: **no
model dominates.** RBF SVM wins on accuracy, kNN wins on both imbalance-aware
metrics, and the neural networks — constrained to plain SGD — trail both. Which
model is "best" depends entirely on which metric you were going to trust, and
under severe class imbalance that choice is not a formality.

---

## Problem

Covertype is 581,012 cartographic observations from the Roosevelt National
Forest, each labelled with one of seven forest cover types. It is a useful
testbed precisely because it is awkward: large, multiclass, severely imbalanced,
and mixing ten continuous terrain measurements with 44 sparse binary indicators.
Model families behave differently on that mixture.

The imbalance is the crux. The majority class alone reaches **48.8% accuracy**
while scoring **0.094 Macro-F1** — a model can look respectable on accuracy while
being useless on the classes that are rare. Class 4 (Cottonwood/Willow) has just
19 instances in the test split.

The goal was to explain performance differences across model families, not
merely rank them.

## Approach

**Sampling and splitting.** A stratified 20,000-row sample of the full dataset,
split 80/20 into 16,000 training and 4,000 test rows. The sample was validated
against the full population: class proportions and per-feature mean/standard
deviation drift are reported in `results/class_dist_comparison.csv` and
`results/feature_validation.csv`.

**Leakage control.** Standardization lives *inside* the pipeline, so the scaler
is refit on each training fold and never sees validation or test rows. Binary
indicators pass through unscaled. The held-out test set is touched exactly once,
by a single module (`evaluation.py`), after every model is tuned.

**Tuning.** 5-fold stratified cross-validation on the training split only,
refit on Macro-F1, via exhaustive grid search.

**Metrics.** Accuracy, Macro-F1, and balanced accuracy, reported together
throughout — the disagreement between them is the finding, so collapsing to one
number would have hidden it.

**Determinism.** A single seed (42) threads through sampling, splitting, CV, and
model initialisation. PyTorch is CPU-only and single-threaded.

### Hypothesis, stated before tuning

EDA showed strong feature overlap, nonlinearity, high dimensionality with sparse
one-hot features, severe imbalance, and no serious multicollinearity. Those
conditions suggest nonlinear boundaries, favouring RBF SVM and neural networks;
kNN should suffer from the curse of dimensionality and sparsity; decision trees
handle sparsity but cannot model smooth boundaries; linear SVM should be weakest.

Predicted ordering under imbalance-aware metrics:

> **RBF SVM > NN > kNN > DT > Linear SVM**

Committing to this in advance is what makes the result informative — the
hypothesis turned out to be **partially wrong**, in a specific and diagnosable way.

## Implementation

Six models across four families: Decision Tree, k-Nearest Neighbours, SVM
(linear and RBF kernels), and MLPs implemented twice — once via scikit-learn,
once hand-written in PyTorch.

The PyTorch MLP is wrapped in a scikit-learn–compatible estimator
(`TorchMLPClassifier`) implementing `fit`/`predict`/`get_params`/`set_params`,
so it drops into the same harness as everything else: identical CV folds,
identical metrics, genuinely like-for-like. It uses plain SGD — momentum 0, no
Nesterov, no adaptive variant — with L2 supplied through `weight_decay`, mini-batch
training, an internal stratified validation split for early stopping, and
best-epoch weight restoration.

Hand-implemented: the PyTorch MLP and its estimator wrapper, the leakage-safe
preprocessing pipeline, the evaluation harness, and the sampling/validation
machinery. Library-provided: the DT, kNN, SVM, and scikit-learn MLP estimators,
grid search, and metrics.

## Results

### Final held-out test performance

| Model | Accuracy | Macro-F1 | Balanced Acc |
|---|---:|---:|---:|
| **RBF SVM** | **0.8217** | 0.7063 | 0.6738 |
| **kNN** | 0.8145 | **0.7136** | **0.6944** |
| sklearn MLP | 0.7893 | 0.6297 | 0.5916 |
| DT | 0.7640 | 0.6373 | 0.6243 |
| Linear SVM | 0.7292 | 0.5125 | 0.4827 |
| PyTorch MLP | 0.7280 | 0.3972 | 0.3991 |
| _Stratified random_ | _0.3772_ | _0.1407_ | _0.1402_ |
| _Majority class_ | _0.4878_ | _0.0937_ | _0.1429_ |

Observed ordering by Macro-F1:

> **kNN > RBF SVM > DT > sklearn MLP > Linear SVM > PyTorch MLP**

![Per-class F1 across models](figures/final_per_class_f1_heatmap.png)

### Cost

| Model | Fit time (s) | Predict time (s) |
|---|---:|---:|
| DT | 0.120 ± 0.001 | 0.002 ± 0.000 |
| kNN | 0.005 ± 0.000 | 1.160 ± 0.004 |
| RBF SVM | 7.379 ± 0.005 | 2.379 ± 0.003 |
| Linear SVM | 399.980 ± 0.809 | 1.127 ± 0.004 |
| sklearn MLP | 2.850 ± 0.011 | 0.005 ± 0.000 |
| PyTorch MLP | 0.907 ± 0.002 | 0.003 ± 0.000 |

Timings are wall-clock on the hardware noted above and vary with system load;
they differ from the originally submitted figures while every accuracy and
F1 metric reproduces exactly (see *Reproduction* below). The ordering that
the analysis rests on is unchanged.

### Learning and complexity behaviour

![Paired complexity and learning curves, RBF SVM](figures/paired_svm.png)

Validation curves for the top models are still rising, though decelerating —
remaining gains look like they would come from more data rather than more
capacity.

### Activation study

Fixed architecture (128, 64), η=0.1, L2=10⁻², batch size 128, plain SGD, varying
only the activation:

| Activation | CV Accuracy | CV Macro-F1 | Best epoch |
|---|---:|---:|---:|
| ReLU | 0.7284 | **0.3938** | **23** |
| SiLU | 0.7211 | 0.3908 | 58 |
| GELU | 0.7190 | 0.3877 | 58 |
| tanh | 0.7147 | 0.3724 | 23 |

All four fall in a narrow band (0.372–0.394). ReLU is best and converges
earliest; tanh underperforms through saturation.

## Analysis

**The metric determines the winner.** RBF SVM takes accuracy (0.8217); kNN takes
Macro-F1 (0.7136) and balanced accuracy (0.6944) while giving up only 0.7
accuracy points. These are not the same conclusion, and nothing about the data
forces a tiebreak — the choice of metric *is* the choice of model.

**Inductive bias explains the gap.** kNN preserves minority-class regions
because it reasons locally, which is exactly what severe imbalance rewards. RBF
SVM achieves the best accuracy through nonlinear global margins but still
struggles where classes overlap. The neural networks fail to realise their
capacity under SGD and imbalance, converging toward majority-class solutions.

**The hypothesis was partially wrong, informatively.** RBF SVM did rank first on
accuracy as predicted, but kNN was expected to trail and instead led the
imbalance-aware metrics. The predicted failure mode — curse of dimensionality —
was outweighed by an unpredicted one: neural network collapse under imbalance.
PyTorch MLP has **zero recall on minority classes 4–6**; scikit-learn MLP is
barely better (class 5: 0.25, class 4: 0.26). Both are textbook majority-class
bias. Linear SVM and DT ranked as expected.

**Accuracy inflation is measurable here.** Linear SVM reaches 0.7292 accuracy on
0.5125 Macro-F1; the majority baseline reaches 0.4878 accuracy on 0.0937
Macro-F1. Both are neglecting minority classes while looking passable on the
headline number.

**Cost separates models that performance does not.** DT is fastest and most
interpretable but structurally limited. kNN trains instantly and predicts
expensively — it computes distances against every stored example. Linear SVM is
strictly dominated: 400 seconds to fit, and the weakest Macro-F1 of the real
models. Both MLPs give fast inference that their Macro-F1 does not justify.
Since the leading models cluster near Macro-F1 ≈ 0.71, selection reasonably
shifts to cost and interpretability.

**Errors are ecologically coherent.** The dominant failures are rare classes
absorbed into similar majority classes — Aspen → Lodgepole Pine, Douglas-fir →
Ponderosa Pine, Cottonwood/Willow → classes 3 and 6. The confusion structure
tracks real forest similarity rather than being arbitrary.

## What I'd do differently

- **No class reweighting or resampling.** The single biggest omission. Class
  weights, SMOTE, or class-balanced mini-batching would target the exact failure
  that drove the result. Adding it would likely change the ranking.
- **The SGD-only constraint crippled the neural networks.** Momentum or a
  learning-rate schedule would give a fairer read on what the MLPs can do; the
  current numbers understate them.
- **The RBF grid was too small, and it shows.** The best hyperparameters sit on
  the grid boundary, meaning the true optimum is likely outside it — RBF SVM is
  probably underestimated. An expanded C/γ sweep would confirm the C-saturation.
- **Minority estimates rest on very small samples.** Class 4 has 19 test
  instances; per-class metrics there are high-variance and should be read
  cautiously. Repeated splits or a larger sample would tighten them.
- **One test evaluation is right but limits the error bars.** Confidence
  intervals via repeated stratified sampling would strengthen the comparison
  without compromising the held-out discipline.

## Reproduction

```bash
make install && make data && make reproduce
```

Every figure and table above is regenerated from `data/raw/covtype.data` by the
committed code, under seed 42. See [`../README.md`](../README.md) for stage-level
detail.

**Verified.** The full 12-stage pipeline was executed end to end after the code
was restructured for this repository. Every metric reproduced exactly — all
accuracies, Macro-F1 and balanced-accuracy scores, per-class F1 values,
complexity- and learning-curve points, support-vector counts, epoch counts, and
parameter counts are identical to the original run, to the last reported digit.

The only values that moved were wall-clock timings, which vary with machine
load, and some presentation labels. Both are visible in the repository's history
rather than quietly overwritten.

## References

Full citations are in the original submitted report
(`original/SL_Report_ekinney3.pdf` (not included here — see the private repository)); the
dataset is Blackard & Colorado State University's Covertype, via the UCI
Machine Learning Repository.

---

*Originally produced for CS 7641 (Machine Learning), Georgia Tech OMSCS,
Summer 2026. Restructured here for a general reader; analysis and conclusions
are unchanged from the submitted version. The as-submitted PDF and the
reproducibility sheet are preserved in `original/` (not included here — see the private repository).*
