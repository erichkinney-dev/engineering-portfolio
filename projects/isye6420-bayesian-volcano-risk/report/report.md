# Bayesian Eruption Risk for the Decade Volcanoes

Sixteen volcanoes were designated by the International Association of Volcanology
and Chemistry of the Earth's Interior as warranting particular study: each has a
history of destructive eruptions and each sits near a population centre. This
estimates the probability that each erupts within a given horizon, from the
Smithsonian Global Volcanism Program's Holocene eruption catalogue, treating the
problem as survival analysis with right-censored data.

The models are specified directly in PyMC rather than taken from a
survival-analysis package. The headline finding is not a probability but a
caution about one.

---

## Problem

For each volcano, given the years it has erupted, what is the probability it
erupts in the next 1, 5, 10, 25, 50, or 100 years?

The statistical structure is **time-to-event with right censoring**. The gaps
between consecutive eruptions are complete observations. The interval since the
most recent eruption is not: time has passed and the next eruption has not
happened, so all that is known is that the next gap is *at least* that long.

That final interval is the one that matters most, and it is the one easiest to
mishandle:

| Treatment | What it says | Consequence |
| --- | --- | --- |
| Discard it | nothing | Biases every estimate toward shorter gaps, because only intervals that *ended* get counted |
| Treat it as complete | "it erupted today" | Invents an event that did not happen |
| **Censor it** | "at least this long" | Correct — the likelihood contributes the survival function rather than the density |

The bias in the first row is largest exactly where it is most dangerous: for the
quiet volcanoes whose censored tail is their longest observation. Vesuvius has
not erupted since 1913. That 112-year silence is the single most informative
thing in its record, and dropping it would make Vesuvius look *more* dangerous
than it is, not less.

## Approach

Every number below is produced by `python -m volcano_risk all`, which writes the
figures in `report/figures/` and the tables in `results/` in about a minute.

Two models, differing in one assumption:

- **Exponential** — constant hazard. A volcano that last erupted yesterday and
  one that last erupted forty years ago face the same probability tomorrow. This
  is the memoryless assumption.
- **Weibull** — hazard varies with elapsed time, through a shape parameter.
  Above 1 the hazard rises as the quiet period lengthens, which is what a
  pressure-buildup account predicts. Below 1 it falls. At exactly 1 the Weibull
  *is* the exponential, which makes the shape directly interpretable as evidence
  about whether the memoryless assumption holds.

The original analysis split the sixteen into frequently and infrequently erupting
cohorts and gave each cohort a model. That split is preserved here, and then
questioned.

## Results

### The headline ranking

![Risk ranking](figures/risk_ranking.png)

| volcano | model | eruptions | last | P(10y) | median interval |
| --- | --- | --- | --- | --- | --- |
| Ulawun | exponential | 47 | 2025 | **0.755** | 5.0 |
| Nyiragongo | exponential | 19 | 2002 | **0.724** | 5.5 |
| Galeras | Weibull | 36 | 2012 | 0.399 | 23.2 |
| Vesuvius | Weibull | 54 | 1913 | 0.315 | 33.2 |
| Santorini | Weibull | 11 | 1950 | 0.286 | 49.6 |
| Etna | exponential | 147 | 2022 | 0.164 | 39.1 |
| Merapi | exponential | 106 | 2020 | 0.093 | 71.4 |
| Aira (Sakurajima) | exponential | 48 | 2017 | 0.047 | 148.3 |

All 32 fits converged (R-hat below 1.01, effective sample size above 400).

The top of that ranking is defensible. Ulawun erupted in 2025 and Nyiragongo's
1977 and 2002 eruptions both killed people. But look further down, and the
ranking is making a claim that is plainly false.

### Etna does not erupt every 39 years

**Etna has erupted 147 times, most recently in 2022, and its median gap since
1800 is two years.** The model above gives it a 16% chance of erupting in the
next decade and a fitted median interval of 39 years. Both are wrong by an order
of magnitude, and in the dangerous direction.

The cause is the record, not the model. The Holocene catalogue reaches back eight
millennia, but its early centuries are archaeology rather than observation —
roughly forty Etna eruptions are listed before 1800, spread across 8,000 years.
Those apparent centuries-long gaps are the absence of scribes, not the absence
of eruptions. The likelihood cannot tell the difference and averages them in.

![Record window](figures/record_window.png)

Refitting on 1800 onwards, where the record is closer to complete:

| volcano | observed median gap | P(10y) full record | P(10y) 1800+ |
| --- | --- | --- | --- |
| Etna | 2.0 | 0.523 | **0.953** |
| Merapi | 3.0 | 0.449 | **0.943** |
| Ulawun | 1.0 | 0.806 | 0.930 |
| Mauna Loa | 3.0 | 0.282 | 0.834 |
| Colima | 2.5 | 0.369 | 0.761 |
| Galeras | 3.5 | 0.399 | 0.634 |
| Taal | 1.0 | 0.528 | 0.643 |
| Aira | 2.5 | 0.366 | 0.550 |
| Avachinsky | 8.0 | 0.163 | 0.493 |
| Vesuvius | 7.5 | 0.315 | 0.400 |
| Santorini | 11.0 | 0.286 | 0.291 |
| Nyiragongo | 3.5 | 0.681 | 0.681 |

Every estimate rises, and the rise is largest for the most active volcanoes.
Nyiragongo does not move at all — its record *begins* in 1884, so it has no
ancient under-reported period to be dragged down by.

That last point recasts the original ranking. Ulawun and Nyiragongo came top
partly because their records start in 1700 and 1884. They were not measured to
be the most dangerous; they were measured on better data.

### The shape parameter is measuring record quality, not volcanology

The same artefact shows up in a place where it is unambiguous. On the full
record, every volcano fits a Weibull shape near 0.5 — hazard *falling* with time
since the last eruption, meaning a volcano grows safer the longer it stays
quiet. That inverts the physical story.

Restricted to 1800 onwards, every shape rises, and the two best-recorded
volcanoes cross above 1.0:

| volcano | eruptions since 1800 | shape, full record | shape, 1800+ |
| --- | --- | --- | --- |
| Merapi | 58 | 0.457 | **1.273** |
| Etna | 70 | 0.471 | **1.089** |
| Mauna Loa | 39 | 0.612 | 0.969 |
| Avachinsky | 16 | 0.728 | 0.973 |
| Ulawun | 46 | 0.646 | 0.931 |
| Galeras | 23 | 0.403 | 0.898 |
| Colima | 35 | 0.473 | 0.887 |
| Santorini | 5 | 0.496 | 0.840 |
| Vesuvius | 9 | 0.524 | 0.714 |
| Aira | 13 | 0.424 | 0.666 |

The ordering of that column tracks how many modern eruptions each volcano
contributes almost as well as it tracks anything physical. On the full record,
the shape parameter is a measurement of Holocene record-keeping.

A test guards the interpretation: given data simulated from a genuinely
memoryless process, the Weibull fit recovers shape 1.0 to within 0.25. Without
that, a fitted shape below 1 would be uninterpretable.

### The cohort assignment is not a presentational choice

Splitting the volcanoes into two cohorts and giving each a model looks like
organisation. It is a modelling decision worth as much as a factor of nineteen.

![Cohort sensitivity](figures/cohort_sensitivity.png)

Fitting *both* models to every volcano:

| volcano | assigned | P(10y) exponential | P(10y) Weibull | ratio |
| --- | --- | --- | --- | --- |
| Unzendake | exponential | 0.018 | 0.338 | **18.8×** |
| Galeras | Weibull | 0.039 | 0.399 | 10.3× |
| Santorini | Weibull | 0.030 | 0.286 | 9.7× |
| Aira | exponential | 0.047 | 0.366 | 7.9× |
| Taal | exponential | 0.067 | 0.528 | 7.8× |
| Vesuvius | Weibull | 0.058 | 0.315 | 5.4× |
| Etna | exponential | 0.164 | 0.523 | 3.2× |
| Ulawun | exponential | 0.755 | 0.806 | 1.1× |
| Tenerife | Weibull | 0.043 | 0.017 | 0.4× |

For most volcanoes the answer moves by a factor of five or more depending on
which cohort it was put in. And the boundary itself is not clean: **Galeras is
in the infrequent cohort while erupting every 3.5 years**, more often than
Unzendake, Santa María, or Avachinsky in the frequent one. A test asserts this
overlap, so it cannot be quietly tidied away.

## Analysis

**The dominant uncertainty is not in the posterior.** Every credible interval in
the first table is a statement about sampling variability given the model and
the data window. The gap between 0.16 and 0.95 for Etna is not in any of those
intervals, because it comes from a choice made before fitting. Reported
uncertainty that omits the choices which produced it is not calibrated, however
well the chains mixed.

**Under-reported history is not missing data, it is misleading data.** A gap
with no eruption recorded looks exactly like a gap with no eruption. Nothing in
the likelihood distinguishes them, so the model treats eight millennia of thin
records as evidence of long quiet periods. The correction is not statistical but
editorial: decide which part of the record is observation.

**Sensitivity analysis is usually reassurance. Here it overturned the result.**
Both checks were run expecting to confirm the ranking. Both showed the ranking
depends on choices that were not presented as choices.

## What I'd do differently

- **Fit a hierarchical model.** This is the real fix for the cohort problem: let
  each volcano have its own rate drawn from a shared distribution, and the model
  pools information across them instead of requiring a hand-drawn boundary.
  Volcanoes with three eruptions borrow strength from those with 147, and nobody
  has to decide which cohort Galeras is in. The original write-up names this as
  future work and it is the right next step.
- **Model the reporting process explicitly.** Rather than truncating at 1800,
  treat detection probability as a function of year and infer it. That uses the
  ancient record for what it can support instead of discarding it.
- **Use the Volcanic Explosivity Index.** The catalogue carries VEI for most
  eruptions and this analysis ignores it. A VEI 2 and a VEI 5 are not the same
  event, and risk to a population centre depends far more on the second.
- **Check the exponential assumption per volcano** rather than by cohort. The
  Weibull shape posterior already provides the test; it is simply not being used
  to make the decision it could make.
- **Validate against held-out time.** Fit on eruptions to 1975 and score the
  predictions against 1975–2025. None of the estimates here have been tested
  against an outcome the model did not see.

## Provenance

Adapted from a course project for Georgia Tech's ISYE 6420, *Bayesian
Statistics*. The research question, the dataset, the two model families, the
censored likelihood, and the cohort split are from the original submission,
which is preserved verbatim in `notebooks/` (not included here — see the private repository) and
`report/original/` (not included here — see the private repository).

What is new here: the restructuring into a tested package, the record-window and
cohort sensitivity analyses, the parameter-recovery and censoring-bias tests, and
the findings in the two sections above.

No instructor-provided code is involved — this was independent work rather than
a templated assignment, and the notebook contains no course scaffolding to
remove. The author's university email was removed from the header.

The eruption catalogue is not committed. `make data` derives a 7 KB per-volcano
extract from the full 1.1 MB export; [`data/README.md`](../data/README.md)
documents how to obtain it and how to cite it.

## References

1. Global Volcanism Program, Smithsonian Institution. *Volcanoes of the World*
   database, Holocene eruption records. The source of every eruption year used
   here.
2. IAVCEI. The Decade Volcano designation, under the International Decade for
   Natural Disaster Reduction.
3. Klein, J. P., and Moeschberger, M. L. *Survival Analysis: Techniques for
   Censored and Truncated Data*. Springer, 2003. The censored-likelihood
   treatment used throughout.
4. Salvatier, J., Wiecki, T. V., and Fonnesbeck, C. "Probabilistic programming
   in Python using PyMC3." *PeerJ Computer Science*, 2016.
5. Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., and Bürkner, P.-C.
   "Rank-normalization, folding, and localization: An improved R-hat for
   assessing convergence of MCMC." *Bayesian Analysis*, 2021. The convergence
   thresholds used to accept every fit above.
6. Gelman, A., et al. *Bayesian Data Analysis*, third edition. CRC Press, 2013.
   Chapter 6 on model checking, which is what the sensitivity analyses here are.
