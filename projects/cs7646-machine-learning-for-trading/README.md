# Machine Learning for Trading

> **Documentation only.** This public repository holds the write-up, results and
> figures for this project. The source code lives in a private repository, kept
> private to comply with Georgia Tech's academic honor policy —
> **source available on request.**

Eight parts of one arc: supervised learners built from scratch, technical
indicators, market simulation, and a random-forest trading strategy evaluated
against hand-written rules on real equity data.

**Full write-up:** [`report/report.md`](report/report.md)

---

## Goal and outcome

Can a supervised learner discover profitable trading rules that a human, given
the same indicators, would not write by hand?

**Outcome: in-sample, comfortably. Out-of-sample, no.**

| Strategy | In-sample Sharpe | Out-of-sample Sharpe |
|---|---:|---:|
| Strategy learner (random forest) | **1.575** | 0.409 |
| Manual strategy (hand-written rules) | 1.016 | **0.644** |
| Benchmark (buy and hold) | 0.157 | −0.257 |

The ordering **inverts**. The learner beat the manual rules by 55% on in-sample
Sharpe and then gave it back, ending below them out-of-sample. Both still beat
the benchmark — which was negative over 2010–11 — so both added value; the
learner simply added less than its backtest promised.

That gap is the point. A model with enough capacity always finds structure in a
backtest, and 2008–09 contains a crash that 2010–11 does not. The manual
strategy's advantage is precisely that it *cannot* overfit much.

![Manual strategy against the benchmark](report/figures/p8/MStrat_Train.png)

The same phenomenon is visible directly in p3, where a decision tree at leaf
size 1 achieves **exactly zero** in-sample error and the worst generalisation of
any setting tested:

| Leaf size | In-sample RMSE | Out-of-sample RMSE |
|---:|---:|---:|
| 1 | **0.000000** | 0.007354 |
| **10** | 0.005795 | **0.005646** |
| 50 | 0.007942 | 0.006453 |

## Theory

- **Bias–variance, twice** — as an RMSE curve in p3, and as an
  in-sample/out-of-sample inversion in p8.
- **Decision trees** — recursive splitting on a correlation criterion, and the
  random-split variant that trades accuracy for speed.
- **Bootstrap aggregation** — variance reduction by averaging unstable learners.
- **Inductive bias** — p4 constructs data that defeats a chosen learner, making
  the abstract claim concrete.
- **Reinforcement learning** — tabular Q-learning, and Dyna's substitution of
  replayed experience for real episodes.
- **Portfolio optimisation** — Sharpe maximisation under allocation constraints.
- **Technical indicators and market microstructure** — five indicators, plus
  commission and market impact, so a strategy is charged for trading.

## Algorithms

**Implemented by hand**
- `DTLearner` — decision tree using correlation-based feature selection
- `RTLearner` — random-split tree, the cheaper high-variance counterpart
- `BagLearner` — bootstrap aggregation over any learner class
- `InsaneLearner` — bagged ensemble of bagged linear learners
- `QLearner` — tabular Q-learning with Dyna replay
- Five indicators: %B, MACD, Stochastic oscillator, CCI, SMA crossover
- A market simulator honouring commission and market impact
- `ManualStrategy` and `StrategyLearner` — the two trading policies compared

**Library-provided** — NumPy, pandas, SciPy (`minimize` for p2's allocation,
`stats.mode` for ensemble voting), and matplotlib.

**Written for this repository** — `ml4t/data.py` and `ml4t/learners/linreg.py`
replace course-provided modules that are not redistributable, plus the runners
for p3, p4, and p7 whose course harnesses are likewise excluded.

## Skills demonstrated

`Python` · `NumPy` · `pandas` · `SciPy` · `matplotlib` · `pytest` · `make`

Algorithm implementation from primary sources · ensemble methods ·
reinforcement learning · overfitting diagnosis · backtesting discipline ·
held-out evaluation · time-series data handling · reproducibility engineering

## Running it

```bash
make install     # editable install with dev extras
make reproduce   # regenerate every figure and table
```

**No dataset download is required** — the price and learner data are committed
under `data/`. A full run takes about 20 seconds.

```bash
python -m ml4t --list        # 8 stages
python -m ml4t learners      # just the overfitting experiments
```

Tests run in ~2 seconds:

```bash
make test
```

## Layout

```
├── src/ml4t/             # 38 modules across eight parts
│   ├── data.py           #   clean-room price loader
│   ├── learners/         #   p3: DT, RT, Bag, Insane, linreg
│   ├── strategy/         #   p8: manual and learned strategies
│   ├── indicators_tos/   #   p6: indicators and the hindsight ceiling
│   ├── qlearning/        #   p7: Q-learning with Dyna
│   └── ...               #   p1 martingale, p2 optimisation, p4 adversarial
├── tests/                # 70 tests
├── report/
│   ├── report.md         # the write-up
│   ├── figures/          # 29 figures across seven parts
│   └── original/         # the five submitted Word reports
├── results/              # 9 result tables
└── data/                 # price and learner data (1.2 MB, committed)
```

## Reproducibility

Seed 42 throughout. The pipeline runs from a clone with no download.

**Three documented differences from the submitted reports**, all explained in
[`report/report.md`](report/report.md#reproduction):

1. **The seed changed.** The original code seeded from the author's student ID
   number — personal data, removed. Stochastic results therefore differ; the
   deterministic ones reproduce to within 1.3 × 10⁻¹⁵.
2. **p3's harness was rewritten**, because the course-provided one is not
   redistributable. Absolute RMSE values differ; the qualitative result
   reproduces exactly.
3. **Three latent bugs were fixed** that only current library versions expose,
   including a `scipy.stats.mode` indexing change that had been silently
   collapsing a vector of predictions into a single value.

## A note on course material

This project contains only my own work. Georgia Tech's template header is
preserved verbatim in the files that carry it, as that notice requires — it is
also the notice that expressly permits sharing solutions privately with
potential employers, which is why this project can be here at all. Course-provided
graders, harnesses, templates, and the bulk data distribution are excluded.

---

*Coursework for CS 7646 (Machine Learning for Trading), Georgia Tech OMSCS,
Spring 2025. Rebuilt to the standards in
[`docs/CONVENTIONS.md`](../../docs/CONVENTIONS.md).*
