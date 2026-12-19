# Training Interventions on a Fixed PyTorch Backbone

**Erich Kinney** · Georgia Institute of Technology

The architecture is held constant and only the *training procedure* changes, so
every performance difference is attributable to the intervention rather than to
model capacity. Four interventions are compared against an SGD baseline under
matched compute budgets and three seeds: randomized optimization on the final
layer, optimizer ablations on the full network, regularization under standard
Adam, and an integrated recipe.

The headline result is a hierarchy that a lot of practitioners have backwards:

> **How weight decay is applied mattered roughly ten times more than which
> optimizer applied it.** Coupled L2 = 0.01 collapses test Macro-F1 to 0.4030.
> Remove or decouple it and every optimizer tested lands in [0.6641, 0.7035] —
> a spread narrower than seed noise. Decoupling is worth **+0.267 Macro-F1 at
> zero additional compute.**

---

## Problem

Given a fixed multilayer perceptron on Forest Cover Type — 54 features, 7 classes,
severe imbalance, 15,751 parameters in a (128, 64) hidden stack — which training
interventions actually move imbalance-aware performance, and what do they cost?

Three levers are compared on equal footing: the optimizer, the regularizer, and
randomized search. The question is not "which is best" but **which lever is worth
pulling first**, which is the decision a practitioner actually faces.

## Approach

**Everything except training is frozen.** Same 20,000-row stratified sample, same
16,000/4,000 split, same architecture, same initialization scheme. The first
pipeline stage asserts all of it before any experiment runs; if the inherited
sample or the backbone ever drifted, the run fails immediately rather than
producing quietly incomparable numbers.

**Budget-matched comparison.** Methods are judged on equal compute, not just
final loss. Three costs are logged per run:

- **gradient evaluations** — one minibatch backward pass
- **function evaluations** — one forward-only objective pass (the RO objective,
  and the per-epoch early-stopping check)
- **wall-clock seconds**, single-threaded CPU

Over-budget and divergent runs are recorded with a status flag and **never
silently dropped** — they are excluded from head-to-head tables but remain in the
compute log, visibly annotated.

**Three seeds (42/43/44)**, with headline comparisons reported as median and IQR
so that differences can be read against seed noise rather than asserted over it.

**Pre-registered hypotheses**, one per part, each with explicit acceptance
criteria stated before the experiments ran. All three came back *partially
supported* with a specific premise rejected — which is the useful outcome.

## Implementation

**Part 1 — randomized optimization.** RHC, SA, and GA applied to the final layer
only, with the upstream representation frozen, via `pyperch`. Compared against
gradient training on equal function-evaluation budget.

**Part 2 — optimizer ablations.** Seven conditions isolating individual
ingredients: momentum, Nesterov acceleration, adaptive scaling, bias correction,
and decoupled weight decay. To keep the ablation honest, **every non-AdamW
condition uses `weight_decay=0`** — AdamW is the only one carrying decay, because
decoupling is precisely the ingredient under test.

One optimizer is hand-written: `AdamNoBiasCorrection`, which is `torch.optim.Adam`
with the `1/(1-β^t)` correction terms removed.

**Part 3 — regularization.** L2, dropout, label smoothing, and early stopping
swept under standard Adam, selected on validation and reported on test.

**Part 4 — integration.** The best of each part composed into a single recipe.

Library-provided: PyTorch optimizers, `pyperch`'s RO algorithms, scikit-learn
metrics. Hand-written: the bias-correction ablation, the compute-accounting
harness, the budget-matching logic, and the seed-stability summaries.

## Results

### Final comparison

| Method | Val loss | Test Macro-F1 | Test bal acc | Grad evals | Fn evals |
|---|---:|---:|---:|---:|---:|
| SGD baseline (inherited) | 0.6851 | 0.3931 | 0.3951 | 4,407 | 39 |
| RHC (Part 1, RO) | 0.6593 | 0.4258 | 0.4346 | 0 | 3,000 |
| SGD (Part 2) | 0.4795 | **0.7011** | 0.6706 | 11,300 | 100 |
| AdamW (Part 2) | 0.5010 | 0.6740 | 0.6474 | 11,300 | 100 |
| Adam, wd 0 (Part 3 baseline) | 0.4998 | 0.6696 | 0.6511 | 11,300 | 100 |
| **Adam + coupled L2 = 0.01** | 0.6813 | **0.4030** | 0.4062 | 11,300 | 100 |
| Adam + label smoothing 0.1 | 0.5225 | **0.7006** | 0.6613 | 11,300 | 100 |
| Integrated (Part 4) | 0.4490 | 0.6719 | 0.6263 | 11,300 | 300 |

![Baseline versus best intervention](figures/baseline_vs_best.png)

### Optimizer ablations: all within noise

| Optimizer | Val loss (median [IQR]) | Test Macro-F1 | Gen gap |
|---|---|---:|---:|
| SGD | 0.4795 [0.4765, 0.4815] | 0.7011 | 0.1262 |
| SGD + momentum | 0.4833 [0.4804, 0.4843] | **0.7035** | 0.1201 |
| Nesterov | 0.4865 [0.4728, 0.4871] | 0.6641 | 0.1566 |
| Adam | 0.4998 [0.4982, 0.5021] | 0.6696 | 0.1325 |
| Adam, no bias correction | 0.4849 [0.4821, 0.4852] | 0.6953 | 0.1331 |
| Adam, β₁ = 0 | 0.4973 [0.4958, 0.5040] | 0.6962 | **0.0964** |
| AdamW | 0.5010 [0.4962, 0.5014] | 0.6740 | 0.1309 |

Seven optimizers, a Macro-F1 spread of 0.039 — smaller than the seed IQR on
several rows.

### Time to threshold: the rejected premise

| Optimizer | Reached ℓ | Grad evals to ℓ |
|---|---|---:|
| SGD | 3/3 | 5,424 |
| SGD + momentum | 3/3 | 3,164 |
| Nesterov | 2/3 | 6,780 |
| **Adam, no bias correction** | **3/3** | **2,260** |
| Adam | 0/3 | > budget |
| Adam, β₁ = 0 | 0/3 | > budget |
| AdamW | 0/3 | > budget |

The prediction was that Adam-family variants would reach the threshold *faster*
than SGD through adaptive scaling and bias correction. The opposite happened:
the three bias-corrected Adam variants never reached it, while the variant with
bias correction **removed** got there fastest of all.

### Regularization

| Configuration | Val loss | Gap | Test Macro-F1 | Class 4 recall | Class 5 recall |
|---|---:|---:|---|---:|---:|
| Adam baseline (wd 0) | 0.4998 | 0.165 | 0.6696 [0.6657, 0.6862] | 0.474 | 0.369 |
| Label smoothing 0.1 | 0.5225 | 0.216 | **0.7006** [0.6996, 0.7174] | **0.579** | 0.354 |
| L2 + label smoothing | 0.5002 | 0.180 | 0.6918 [0.6901, 0.7039] | 0.526 | 0.339 |

![Minority-class recovery across interventions](figures/class_recovery_heatmap.png)

## Analysis

**The lever hierarchy is the finding.** Removing the weight-decay coupling is
worth +0.267 Macro-F1 — coupled L2 at 0.01 is what costs it. Optimizer *choice*, across seven conditions, is worth 0.039 — inside
seed noise. Regularization is worth ~+0.031 and buys minority recall
specifically. These are not interchangeable knobs, and they are not the order
most tuning effort goes in.

**Why removing bias correction converged fastest.** The pre-registered reasoning
was that uncorrected moment estimates are biased toward zero, so training should
be *impaired*. The empirical result rejected that. The mechanism explains why the
prediction was wrong: both moments are shrunk at small *t*, but **v enters the
update under a square root**, so the ratio driving the step is

```
m₁ / √v₁ = (1 − β₁)·g / √((1 − β₂)·g²) = (1 − β₁) / √(1 − β₂) = 0.1 / 0.0316 ≈ 3.16
```

Removing bias correction therefore *amplifies* early updates by about 3.16×
rather than damping them — which is exactly why it reached the loss threshold in
2,260 gradient evaluations against SGD's 5,424. This is verified numerically in
`tests/test_optimizers.py::TestAdamNoBiasCorrection`.

**Randomized optimization is diagnostic, not competitive.** RHC lowers validation
loss (0.6851 → 0.6593) and lifts Macro-F1 (0.3931 → 0.4258) over the inherited
baseline at low compute — 3,000 function evaluations, 1.98s, zero gradients. But
classes 4 and 5 stay at **exactly zero recall**, because searching the final
layer cannot alter the frozen upstream representation that fails to separate them.
It is a useful probe of local search, not a training method.

**Minority recovery tracks weight-decay treatment, not optimizer.** Class-4 recall
moves 0.474 → 0.579 under label smoothing at a fixed optimizer. Class-5 recall
*regresses* (0.369 → 0.354) — which is why the Part 3 hypothesis is only partially
supported rather than confirmed, and why aggregate Macro-F1 alone would have
hidden the trade.

**Composition did not compose.** The integrated recipe achieved the best
validation loss of any configuration (0.4490) and still lost on test Macro-F1
(0.6719 vs 0.7006 for label smoothing alone). Lower validation loss bought no
generalization — a concrete instance of validation-selected configurations
failing to transfer.

## What I'd do differently

- **The RO comparison was structurally unfair, and that limits the claim.**
  Final-layer-only search against full-network gradient training cannot isolate
  whether RO is weak or whether the frozen representation is the binding
  constraint. Training the full network with RO, or unfreezing progressively,
  would separate those.
- **The threshold ℓ is a single fixed value.** "Reached in 0/3 seeds" is a harsh
  binary that hides how close a run got. A curve of budget-to-threshold across
  several ℓ values would be more informative than one cutoff.
- **Only three seeds.** Enough for median and IQR, not enough to distinguish
  differences of 0.03 Macro-F1 with confidence — which is precisely the size of
  the optimizer spread, so the "all within noise" conclusion is directional
  rather than statistically established.
- **Label smoothing was selected on validation loss but evaluated on test
  Macro-F1**, and those disagreed. A selection criterion matching the reporting
  metric would be more honest, or the mismatch should be treated as a finding in
  itself.
- **Dropout's sweep-best test Macro-F1 (0.7300) beat the validation-selected
  label smoothing (0.7006).** Reporting the validation-selected configuration is
  methodologically correct, but it is worth stating plainly that the selection
  rule cost real test performance here.

## Reproduction

```bash
make install && make reproduce
```

No dataset download is required — the 655 KB sample and splits this study
inherits are committed under `data/`, so the pipeline runs straight from a clone.
A full run takes about 12 minutes on a CPU. See [`../README.md`](../README.md)
for stage-level detail and [`../data/README.md`](../data/README.md) for the data
provenance.

**Verified, with one exception.** The full seven-stage pipeline was run end to
end after the code was restructured for this repository. Every reported metric
reproduced exactly — validation losses, Macro-F1 and balanced accuracy, per-class
recall, gradient-evaluation counts, and the time-to-threshold results (SGD 5,424;
SGD+momentum 3,164; Nesterov 6,780; Adam-no-bias 2,260) are identical to the
original run. Only wall-clock timings differ, as expected.

The exception is **simulated annealing in the Part 1 calibration sweep**
(`results/ro_pilot.csv`). Its acceptance counts changed (596 → 580, 564 → 491,
505 → 427) and at step size 0.1 its best validation loss improved from 0.6851 to
0.6790. RHC and GA reproduce exactly, and SA is deterministic *within* this
environment — two consecutive runs are byte-identical — so this is a
cross-environment difference rather than an unseeded generator. SA's acceptance
decisions compare an RNG draw against a temperature schedule, so a small
floating-point difference flips individual accept/reject outcomes.

This affects the calibration table only. SA's *reported* multi-seed result in
`results/ro_summary.csv` is unchanged (0.6785 [0.6779, 0.6802]), RHC was the
algorithm selected and carried forward, and no number in this report comes from
the affected table.

## References

Full citations are in the submitted report
(`original/OL_Report_Revised_ekinney3.pdf` (not included here — see the private repository)).
The dataset is Blackard & Colorado State University's Covertype via the UCI
Machine Learning Repository; the randomized-optimization implementations are from
`pyperch`.

---

*Originally produced for CS 7641 (Machine Learning), Georgia Tech OMSCS, Summer
2026, and revised following peer review. Restructured here for a general reader;
findings and conclusions are unchanged from the revised submission. The
bias-correction mechanism in the Analysis section was derived during this
rebuild — it explains an anomaly the original reported but did not account for,
and corrects a mechanism stated incorrectly in the original code comments.*
