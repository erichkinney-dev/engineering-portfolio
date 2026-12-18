# Bayesian Eruption Risk for the Decade Volcanoes

> **Documentation only.** This public repository holds the write-up, results and
> figures for this project. The source code lives in a private repository, kept
> private to comply with Georgia Tech's academic honor policy —
> **source available on request.**

Survival analysis with right-censored data, in PyMC, estimating the probability
that each of the sixteen IAVCEI Decade Volcanoes erupts within a given horizon —
and finding that the answer depends more on which century of the record you
trust than on anything in the posterior.

**[Full report →](report/report.md)**

---

## Goal and outcome

The sixteen Decade Volcanoes were designated as warranting particular study:
each has a history of destructive eruptions and each sits near a population
centre. Given the years each has erupted, what is the chance it erupts in the
next decade?

The estimate is straightforward. What the study is actually about is how fragile
it is:

| Question asked | Answer |
| --- | --- |
| What is Etna's 10-year eruption probability? | **0.16** on the full Holocene record, **0.95** on the record since 1800. Etna's median gap since 1800 is two years |
| Does hazard rise as a volcano stays quiet? | Full record says no (Weibull shape ~0.5 for every volcano). Modern record says yes for the best-recorded ones (Etna 1.09, Merapi 1.27) |
| Does the cohort split matter? | Up to **18.8×** in 10-year probability, depending on which model a volcano is assigned |

The first two have the same cause. On the full record, the fitted parameters are
measuring the completeness of Holocene record-keeping, not the behaviour of
volcanoes — and the bias runs *downward* for the most active ones.

| | |
| --- | --- |
| **Tests** | 78, including parameter recovery and a reproduced censoring bias |
| **Full pipeline** | ~60 s, `python -m volcano_risk all` |
| **Convergence** | all 32 fits: R-hat < 1.01, ESS > 400 |
| **Committed data** | 7 KB derived extract; the 1.1 MB source is not committed |

## Theory

- **Time-to-event modelling with right censoring.** The interval since the last
  eruption is incomplete. Its likelihood contribution is the survival function,
  not the density — which says "at least this long" and nothing more.
- **Hazard functions.** The exponential's hazard is constant, so the process is
  memoryless. The Weibull's varies with elapsed time through a shape parameter,
  and at shape 1 it *is* the exponential, making the shape directly readable as
  evidence about the memoryless assumption.
- **MCMC and convergence diagnostics.** R-hat compares between- and within-chain
  variance, so it needs several chains to mean anything; effective sample size
  measures how much independent information the draws carry.
- **Posterior predictive quantities.** Eruption probability is computed per
  draw and then averaged, so the reported interval carries parameter uncertainty
  rather than a point estimate pushed through a formula.

## What was implemented

| Module | Contents |
| --- | --- |
| `data.py` | Eruption records as interval data with a censored tail; the modern-record window |
| `models.py` | Exponential and Weibull survival models with censored likelihoods, priors, and posterior probabilities |
| `analysis.py` | Cohort assignment, and the two sensitivity comparisons |
| `demos.py` | The figures and tables in the report |

PyMC provides the sampler and ArviZ the diagnostics. The models — likelihoods,
priors, censoring, posterior probability calculations — are specified here rather
than taken from a survival-analysis package.

## Skills demonstrated

Mapped to [`docs/SKILLS.md`](../../docs/SKILLS.md):

- **Bayesian modelling on real data** — priors, likelihood, censoring, and
  posterior predictive quantities on an observational record, not a toy network.
- **Survival analysis** — right-censored intervals handled correctly, with the
  bias from mishandling them reproduced and measured.
- **Testing statistical code** — simulate from known parameters, then assert the
  posterior recovers them. The Weibull is checked to find shape 1.0 on genuinely
  memoryless data, which is what makes a fitted shape below 1 mean anything.
- **Sensitivity analysis that changes conclusions** — two checks run expecting
  to confirm the result; both overturned it.
- **Data provenance judgement** — derived a 7 KB extract rather than committing
  a 1.1 MB export, documenting the source and its citation requirement.

## How to run it

```bash
make install && make reproduce
```

The derived data is committed, so no download is needed. Individual stages:

```bash
python -m volcano_risk --list
```

## Key result

Two sensitivity analyses, run to confirm the ranking, instead undermined it.

![Record window](report/figures/record_window.png)

| volcano | observed median gap | P(10y) full record | P(10y) 1800+ |
| --- | --- | --- | --- |
| Etna | 2.0 yr | 0.523 | **0.953** |
| Merapi | 3.0 | 0.449 | **0.943** |
| Mauna Loa | 3.0 | 0.282 | 0.834 |
| Nyiragongo | 3.5 | 0.681 | 0.681 |

Nyiragongo does not move because its record *starts* in 1884 — it has no ancient
under-reported period to be dragged down by. Which recasts the headline ranking:
Ulawun and Nyiragongo topped it partly because they were measured on better data,
not because they were measured to be more dangerous.

## Provenance

Adapted from a course project for Georgia Tech's ISYE 6420, *Bayesian
Statistics*. The research question, dataset, model families, censored likelihood,
and cohort split are from the original submission, preserved in
`notebooks/` (not included here — see the private repository) and `report/original/` (not included here — see the private repository).

New here: the tested package, both sensitivity analyses, the parameter-recovery
and censoring-bias tests, and the two findings above.

This was independent work rather than a templated assignment, so there is no
instructor-provided code and no course scaffolding to remove. The author's
university email was removed from the notebook header; everything else is as
submitted.
