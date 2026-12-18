# Machine Learning for Trading

**Erich Kinney** · Georgia Institute of Technology

Eight parts of a single arc: from a gambling simulator that motivates why
position sizing matters, through supervised learners built from scratch, to a
random-forest trading strategy evaluated against a hand-written rule-based one
on real equity data.

The result worth leading with is a caution rather than a headline number:

> **The strategy learner beat the manual strategy in-sample by a wide margin —
> Sharpe 1.58 against 1.02 — and gave most of it back out-of-sample, falling to
> 0.41 against the manual strategy's 0.64.** The learner found structure in
> 2008–09 that did not survive into 2010–11. That gap, not the in-sample
> number, is the finding.

---

## Problem

Can a supervised learner discover profitable trading rules that a human, given
the same technical indicators, would not write by hand?

The comparison is deliberately structured to make the answer falsifiable: both
strategies trade the same stock (JPM) over the same windows, from the same
indicator set, under the same commission and market-impact assumptions, with the
same position limits. The only difference is whether the rules are authored or
learned.

## Approach

**Fixed trading rules.** Positions are limited to +1000, 0, or −1000 shares
starting from $100,000. In-sample is 2008-01-01 to 2009-12-31; out-of-sample is
2010-01-01 to 2011-12-31. Commission is $9.95 and market impact 0.5% per trade,
so a strategy that churns is penalised for it.

**A benchmark that is hard to flatter.** Buy-and-hold 1000 shares of JPM over the
same window, with the same costs. Any strategy has to beat simply owning the
stock.

**Held-out evaluation.** The out-of-sample window is never consulted during rule
design or learner training. This matters more than usual here: financial data
offers unlimited opportunity to tune until the backtest looks good, and the
2008–09 window contains a crash that 2010–11 does not.

## Implementation

The parts build on each other, which is why they are one project rather than
eight:

| Part | What it establishes |
|---|---|
| **p1** martingale | Why unbounded position sizing ruins a positive-expectation bet |
| **p2** optimization | Sharpe-maximising portfolio allocation via constrained optimisation |
| **p3** assess learners | Decision tree, random tree, and bagging, written from scratch |
| **p4** adversarial | Data constructed to defeat a chosen learner — inductive bias made concrete |
| **p7** Q-learning | Tabular Q-learning with Dyna, the reinforcement alternative |
| **p6** indicators | Five technical indicators, and the best achievable strategy with hindsight |
| **p8** strategy | The manual and learned strategies, compared |

**Written by hand:** the decision tree and random tree learners (Quinlan-style
recursive splitting, with correlation-based feature choice in the deterministic
variant), bootstrap aggregation over arbitrary learner classes, the tabular
Q-learner with Dyna replay, five technical indicators (%B, MACD, Stochastic,
CCI, SMA crossover), a market simulator honouring commission and impact, the
manual trading rules, and the random-forest strategy learner.

**Library-provided:** NumPy, pandas, SciPy's `minimize` for the portfolio
optimisation, and matplotlib.

Two modules here replace course-provided code that is not redistributable —
a price loader and a least-squares learner — both written from scratch against
the same interfaces.

## Results

### p8 — the central comparison

**In-sample (2008–09):**

| Strategy | Sharpe | Cumulative return | Daily σ |
|---|---:|---:|---:|
| **Strategy learner** | **1.575** | **0.781** | 0.0123 |
| Manual strategy | 1.016 | 0.436 | 0.0124 |
| Benchmark (buy and hold) | 0.157 | 0.012 | 0.0170 |

**Out-of-sample (2010–11):**

| Strategy | Sharpe | Cumulative return | Daily σ |
|---|---:|---:|---:|
| Manual strategy | **0.644** | **0.149** | 0.0075 |
| Strategy learner | 0.409 | — | — |
| Benchmark | −0.257 | −0.084 | 0.0085 |

The ordering inverts. In-sample the learner is 55% better on Sharpe; out-of-sample
the hand-written rules win. Both still beat the benchmark, which was negative
over 2010–11 — so both strategies added value, and the learner simply added less
of it than its backtest promised.

![Manual strategy against the benchmark, in-sample](figures/p8/MStrat_Train.png)

### p6 — the ceiling

The theoretically optimal strategy, which trades with perfect hindsight,
achieves a Sharpe of **13.32** and a cumulative return of **5.79** — turning
$100,000 into $678,610 against the benchmark's $101,230.

That number is not an achievement; it is a yardstick. It says the JPM window
contains enough movement for a perfect forecaster to make 68× the benchmark's
profit, which puts the manual strategy's 0.436 in-sample return in proportion:
real strategies capture a small fraction of the available movement.

### p3 — where overfitting begins

Sweeping leaf size on a decision tree over the Istanbul dataset:

| Leaf size | In-sample RMSE | Out-of-sample RMSE |
|---:|---:|---:|
| 1 | **0.000000** | 0.007354 |
| 2 | 0.003051 | 0.006629 |
| 5 | 0.005087 | 0.005735 |
| **10** | 0.005795 | **0.005646** |
| 20 | 0.006556 | 0.006168 |
| 50 | 0.007942 | 0.006453 |

At leaf size 1 the tree memorises its training data **exactly** — in-sample error
is identically zero — and generalises worst of any setting tested. The
out-of-sample curve is U-shaped with a minimum around leaf size 10. That is the
textbook overfitting picture, produced from an implementation written from
scratch rather than asserted.

![Overfitting against leaf size](figures/p3/p3_exp1_overfitting.png)

### p7 — what Dyna buys

| Agent | Final mean reward | Episodes to converge |
|---|---:|---:|
| Plain Q-learning | +0.829 | 146 |
| **Dyna-Q (50 replays)** | +0.830 | **17** |

Identical final policies, reached in **8.6× fewer real episodes**. Dyna's entire
claim is that replaying remembered transitions substitutes computation for
experience, and on this maze it does exactly that.

### p4 — no learner is universally better

| Dataset | Linear regression RMSE | Decision tree RMSE | Winner |
|---|---:|---:|---|
| Built for linear regression | ~0 | 0.326 | Linear regression, exactly |
| Built for a decision tree | 0.069 | 0.032 | Decision tree, 2.1× |

Given the inductive bias, data can be constructed that defeats either learner.
This is the concrete version of the claim that model selection is about matching
bias to structure.

## Analysis

**The in-sample/out-of-sample gap is the whole lesson.** A learner with enough
capacity will always find structure in a backtest. The strategy learner's
in-sample Sharpe of 1.58 is not evidence it works; the out-of-sample 0.41 is the
evidence, and it says the manual rules generalise better. Financial data is
especially unforgiving here because the regime changes — 2008–09 contains a
crash, 2010–11 does not — so patterns fitted to one window have no obligation to
hold in the next.

**The manual strategy's advantage is that it cannot overfit much.** It encodes a
handful of human-chosen thresholds on indicators. That limited capacity costs it
in-sample performance and earns it out-of-sample robustness — the bias-variance
trade-off, showing up in a trading context rather than an RMSE curve.

**p3 explains why the learner was vulnerable.** A decision tree at leaf size 1
achieves exactly zero training error and the worst generalisation measured. The
strategy learner is a bagged forest of random trees; bagging reduces variance but
does not eliminate the tendency, and the trading result is the same phenomenon at
a higher level.

**Costs discipline the comparison.** With $9.95 commission and 0.5% impact, a
strategy that trades constantly loses to its own transaction costs. Both
strategies are evaluated under those costs, which is what makes the benchmark
comparison meaningful rather than a paper exercise.

## What I'd do differently

- **One stock, one asset class, two windows.** Every conclusion here rests on
  JPM over four years. Whether the manual strategy's out-of-sample advantage is
  a real property or a single favourable draw cannot be determined from one
  security — the obvious extension is a basket, and reporting the distribution
  of outcomes rather than one path.
- **The out-of-sample window was used to compare strategies, which erodes it.**
  Having seen 2010–11 results, any further tuning would be contaminated. A third
  untouched window would be needed to make a genuinely clean claim.
- **The strategy learner's hyperparameters got less attention than p3's.** Leaf
  size and bag count were swept carefully for the Istanbul regression, but the
  trading learner's discretisation thresholds and lookback windows were set by
  hand. The learner may be underperforming its potential for tuning reasons
  rather than fundamental ones.
- **No statistical test accompanies the Sharpe comparison.** A difference of
  0.64 against 0.41 over one window is suggestive, not established; Sharpe
  ratios have wide confidence intervals over two-year samples.
- **The Q-learner is never applied to trading.** It is demonstrated on a maze,
  where its behaviour is legible, but the natural next step — using it as the
  strategy learner and comparing against the random forest — is not taken.

## Reproduction

```bash
make install && make reproduce
```

No dataset download is required — the price and learner data are committed under
`data/`. A full run takes about 20 seconds.

**On differences from the submitted reports.** Three things changed in the
rebuild, and the numbers moved accordingly:

1. **The random seed.** The original code seeded its generators from the author's
   student ID number, which is personal data and was removed. The seed is now 42.
   Everything stochastic therefore differs: p1's win probability moves from 0.647
   to 0.635, and the strategy learner's returns shift by up to 79% relative. The
   deterministic parts are unaffected — p6 and the manual strategy reproduce to
   within 1.3 × 10⁻¹⁵ relative, which is floating-point noise.
2. **p3's harness was rewritten.** The course-provided `testlearner.py` is not
   redistributable, so the runner here is written from scratch. Its split and
   preprocessing are not identical to the original, so absolute RMSE values
   differ. The qualitative result is unchanged and reproduces exactly: in-sample
   RMSE of 0.000000 at leaf size 1, with the out-of-sample minimum in the same
   region.
3. **Three latent bugs were fixed** that current library versions expose: an
   f-string that produced invalid matplotlib mathtext, and two `scipy.stats.mode`
   call sites whose indexing changed meaning in SciPy 1.11 — one of which had
   been silently collapsing a whole vector of predictions into a single value.

## References

Full citations are in the submitted reports under
`original/` (not included here — see the private repository). Quinlan's decision tree algorithm underpins p3;
indicator definitions follow StockCharts' ChartSchool. Price data originates
from the course's distribution of historical equity prices.

---

*Coursework for CS 7646 (Machine Learning for Trading), Georgia Tech OMSCS,
Spring 2025. Restructured here for a general reader; findings and conclusions
are unchanged from the submitted versions except where the reproduction notes
above state otherwise.*
