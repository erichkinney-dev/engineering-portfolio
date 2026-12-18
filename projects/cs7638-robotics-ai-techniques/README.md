# Classic Robotics Algorithms

> **Documentation only.** This public repository holds the write-up, results and
> figures for this project. The source code lives in a private repository, kept
> private to comply with Georgia Tech's academic honor policy —
> **source available on request.**

Kalman filtering, particle filtering, online GraphSLAM, PID control with automatic
tuning, and grid planning — each implemented from scratch, with no filtering,
control, or planning library anywhere in the dependency list.

**[Full report →](report/report.md)**

---

## Goal and outcome

Build the estimation, control, and planning algorithms a mobile robot needs, as a
reusable library rather than as five one-off solutions, and measure their
behaviour rather than restating what the textbook says about it.

The measuring is what made it worthwhile. **Four claims written down from the
standard understanding turned out to be wrong when tested:**

| Claim as first written | What measurement showed |
| --- | --- |
| A constant-acceleration model wins on curved paths | It loses below a crossover at `a* ≈ √q`, and the crossover is set by the *process* noise, not the sensor |
| More particles means a more accurate estimate | Accuracy is flat past 200 particles; what improves is the failure rate, 80% → 7% |
| A* with a good heuristic searches far less than Dijkstra | Not without tie-breaking — with ties broken by `f` alone it expanded all 100 cells of an open 10×10 grid, the same as uninformed search |
| A stochastic policy can be compared by tracing it | Tracing it assumes nothing slips, which is exactly what it was built for; and the collision model it relied on produced policies that cycled forever |

Each correction is reproduced by a test, so the corrected behaviour cannot
silently regress.

| | |
| --- | --- |
| **Tests** | 200, including failure-mode and static provenance guards |
| **Full pipeline** | ~40 s, `python -m robotics all` |
| **Runtime dependencies** | `numpy`, `matplotlib` — nothing else |
| **Exact-recovery check** | GraphSLAM reproduces a noiseless map to 9.8 × 10⁻¹² |

## Theory

- **Bayesian recursive estimation.** Both filters are the same predict/update
  idea under different representations: a Gaussian propagated in closed form, or
  a sample population propagated by simulation.
- **The information form of a Gaussian.** `Ω = Σ⁻¹`, `ξ = Σ⁻¹μ`. Constraints add
  rather than mix, which is what makes SLAM tractable as accumulated pairwise
  constraints.
- **Marginalization by Schur complement.** Removing a variable while keeping
  everything it implied about the ones that remain.
- **Bellman optimality and stochastic shortest paths.** Why value iteration
  converges, and what breaks when the update is not a genuine Bellman operator.
- **Admissible heuristics.** Why A* stays optimal, and why the tightest
  admissible heuristic searches least.
- **Bias/variance in model selection.** The constant-velocity/constant-
  acceleration choice is this trade in disguise, with a measurable crossover.

## Algorithms implemented

Everything below is written from scratch. `numpy` supplies array arithmetic and a
linear solve; it supplies no algorithm on this list.

| Module | Algorithm | Notable implementation choices |
| --- | --- | --- |
| `kalman/filter.py` | Linear Kalman filter | Joseph-form covariance update; solve rather than invert |
| `kalman/models.py` | Constant-velocity and constant-acceleration models | Correlated process noise from a white-noise-acceleration model, not a diagonal |
| `kalman/tracking.py` | Bank of filters, one per target | Seeds on first sighting; predicts through dropouts; drops stale tracks |
| `particle/filter.py` | Particle filter | Systematic resampling; effective-sample-size guard; roughening |
| `particle/localization.py` | Monte Carlo localization | Circular mean for heading; log-domain likelihood |
| `slam/graph_slam.py` | Online GraphSLAM | Information form; pose marginalized by Schur complement |
| `control/pid.py` | PID controller | Integral clamping for anti-windup; no derivative kick on the first step |
| `control/tuning.py` | Twiddle | Adaptive per-parameter steps; non-negativity; `inf`/`nan` handled |
| `search/astar.py` | A* and Dijkstra | One routine, two heuristics; ties broken on `h` |
| `search/value_iteration.py` | Value iteration, deterministic and stochastic | Collision self-loop solved in closed form; `rollout` for honest evaluation |

**Not implemented, and not claimed:** data association for either the tracker or
SLAM — targets and landmarks arrive already labelled, which is the easier half of
both problems. No EKF or UKF; every filter here is linear or sample-based.

## Skills demonstrated

Mapped to [`docs/SKILLS.md`](../../docs/SKILLS.md):

- **Numerical linear algebra** — Joseph form, Schur complement, conditioning.
  A concrete instance: passing the true noise as the filter's assumed noise in the
  noiseless case put weights of `1e6` into `Ω` and cost five orders of magnitude
  of accuracy for no benefit.
- **Probabilistic modelling** — Gaussian and sample-based beliefs, likelihoods,
  multi-modality, degeneracy.
- **Algorithm implementation from specification** — ten algorithms, no library.
- **Empirical rigour** — every claim regenerated by committed code; four
  corrected by measurement.
- **Testing for failure, not just success** — the suite pins the cases where a
  particle filter goes confidently wrong and where a policy silently never
  arrives. Both were defects the value-based assertions missed.
- **API design** — algorithms generic over their problem domain.

## How to run it

```bash
make install && make reproduce
```

Individual stages, if you only want one:

```bash
python -m robotics --list
```

## Key result

Tie-breaking in A* — three characters in a heap tuple — was worth more than the
choice of heuristic. All three searches return an identical path of cost 78; the
only difference is how much of the grid each had to look at.

![Search expansions](report/figures/planning_expansions.png)

| search | expansions | speedup vs Dijkstra |
| --- | --- | --- |
| Dijkstra (`h = 0`) | 1317 | 1.00× |
| A*, Euclidean | 1181 | 1.12× |
| A*, Manhattan | 164 | **8.03×** |

## Provenance

A from-scratch reimplementation of algorithms originally written for Georgia
Tech's CS 7638, *Artificial Intelligence for Robotics*.

The course deliverables were written into instructor-provided templates whose
header reads *"You may NOT publish this file or make it available to others not
in the course"* — a term with no exception for sharing with employers. None of
that code appears in this repository or its history. The algorithms are textbook
and belong to no one; these implementations were written fresh.

`tests/test_call_sites.py::TestProvenance` enforces this: no course copyright
headers, no autograder scaffolding, no imports of course-provided simulators.
