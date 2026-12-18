# Classic Robotics Algorithms, Implemented From Scratch

Five algorithms that a mobile robot needs to know where it is, what the world
looks like, how to hold a setpoint, and how to get somewhere: a Kalman filter, a
particle filter, online GraphSLAM, PID control with automatic tuning, and grid
planning by A* and value iteration.

Each is implemented directly. There is no filtering, control, or planning library
in the dependency list — only `numpy` for array arithmetic and `matplotlib` for
figures. The point of the exercise is that implementing these yourself is where
you find out what the textbook equation leaves out.

---

## Problem

The five algorithms are usually taught as five separate problems. They are better
understood as three recurring questions, which is how this project is organised:

| Question | Algorithms | The hard part |
| --- | --- | --- |
| Where am I, and where is everything else? | Kalman filter, particle filter, GraphSLAM | Sensors lie, and the lies compound |
| How do I hold a setpoint? | PID, twiddle tuning | Three terms, each fixing what the others cannot |
| How do I get there? | A*, value iteration | The cost of *finding* the plan, and whether a plan survives noise |

The work is deliberately structured as a **library** rather than as five solved
problems. Every algorithm is written against an interface that does not know what
it is being used for: `KalmanFilter` never learns that its state is an asteroid,
`ParticleFilter` never learns that its particles are poses. That constraint is
what forces the interesting design decisions into the open.

## Approach

The governing rule for this write-up is that **no claim appears here unless
committed code regenerates it**. Every number below is produced by
`python -m robotics all`, which writes the figures in `report/figures/` and the
tables in `results/`, and takes about 40 seconds.

That rule earned its place. Four claims in this project were written down from
the textbook understanding, measured, and found to be wrong or backwards. Each is
flagged below with **⚠ measured, not assumed**, because those four are the most
useful thing in the report — they are the places where implementing the algorithm
taught something that reading about it did not.

## Implementation

### Kalman filter

The standard predict/update pair, with two choices that matter more than they
look:

- **Joseph-form covariance update**, `(I-KH) P (I-KH)' + K R K'`, rather than the
  textbook `(I-KH) P`. The two are algebraically identical only when the gain is
  exactly optimal; in floating point the short form drifts asymmetric and can go
  indefinite after a few hundred updates. The Joseph form is a sum of two
  symmetric products, so it stays symmetric by construction. A test runs 500
  updates and asserts the covariance is still symmetric and positive-definite.
- **Solving rather than inverting** the innovation covariance, via
  `np.linalg.solve`. Same answer, better conditioning.

Two motion models are provided — constant velocity and constant acceleration —
along with a tracker that maintains one filter per target identifier.

The tracker is honestly *not* the hard version of multi-target tracking. Targets
arrive pre-labelled, so there is no data association: no gating, no
nearest-neighbour matching, no track birth and death heuristics. What it does
carry is the bookkeeping a bank of filters needs — seeding a track on first
sighting, predicting through short dropouts, and dropping a track that has been
missing too long.

### Particle filter

A generic sequential Monte Carlo estimator over an arbitrary state type, plus a
Monte Carlo localization application on a landmark map.

Two implementation choices, both of which are where particle filters go wrong:

- **Systematic resampling** rather than multinomial. One uniform draw plus evenly
  spaced offsets, which pins each particle's count to the floor or ceiling of its
  expectation. Multinomial resampling matches the weights only *in expectation*
  and can, on any given draw, delete a heavy particle entirely. A test asserts
  the bound holds over 200 draws.
- **Roughening**, because resampling only ever duplicates and deletes — it never
  invents a state that was not already present, so diversity decreases
  monotonically without something to restore it. Measured on the well-posed map,
  roughening keeps all 800 particles distinct where turning it off leaves 572.

### GraphSLAM

Online GraphSLAM in the information form, `(Ω, ξ)`, where recovering the answer
is one linear solve, `μ = Ω⁻¹ξ`.

The information form is the right representation because constraints **add**: a
measurement linking a pose to a landmark touches only those two blocks of `Ω`,
so incorporating it is a local addition. The same measurement in covariance form
would alter essentially every entry.

**Online** is what keeps the problem bounded. Full GraphSLAM keeps every pose ever
visited, so `Ω` grows forever. Here the previous pose is marginalized out after
each move by Schur complement, which folds everything it knew into the remaining
variables before discarding it. Marginalizing is not deleting — deleting would
throw away the constraints attached to that pose, whereas the Schur complement
transfers them, which is why landmarks stay correlated with each other after the
pose that linked them is gone.

### PID and twiddle

A discrete-time PID controller with optional integral clamping for anti-windup,
and twiddle — coordinate descent with adaptive per-parameter step sizes — to tune
the gains against a plant that is not differentiable.

The plant is a hovering body with gravity, drag, and a saturating thruster. It is
simple but not trivial: gravity is a constant disturbance that only the integral
term can cancel, and the actuator limit is what makes anti-windup matter.

### A* and value iteration

A* and Dijkstra share one implementation, differing only in the heuristic —
setting `h = 0` turns A* into Dijkstra, so exposing them as two functions over one
routine is more honest than writing them twice.

Value iteration is provided in deterministic and stochastic forms. The stochastic
form is where a policy stops resembling a path.

---

## Results

### The filter helps only if the model is right

The baseline: a body on a curved path, observed with noise of 2.0 per axis, with
the filter told to expect very little wander (`q = 0.001`). That setting is
truthful here — the target's acceleration really is constant.

![Kalman tracking](figures/kalman_tracking.png)

| series | mean error | vs raw measurements |
| --- | --- | --- |
| raw measurements | 2.55 | — |
| constant acceleration | 1.57 | **1.62× better** |
| constant velocity | 19.52 | **7.6× worse** |

The matched model improves on its own sensor by 1.62×. The mismatched model, given
the identical configuration, is nearly eight times *worse than not filtering at
all* — it has been told to trust a motion model that cannot represent what the
target is doing, so it confidently follows a straight line while the target curves
away.

This is the trade the whole next section is about, and it is worth being blunt
about the asymmetry: a well-matched filter bought 1.6×, while a mismatched one at
the same confidence cost 7.6×. Getting the model wrong is far more expensive than
getting it right is valuable.

### Choosing a motion model is not the choice it appears to be

**⚠ measured, not assumed.** The intuitive story is that a constant-acceleration
model tracks curved paths better, so use it when the target accelerates. The first
draft of the code said exactly that. Sweeping the two models against true
acceleration says something sharper:

![Kalman model crossover](figures/kalman_model_crossover.png)

The constant-acceleration model's error is **flat** in acceleration — it has no lag
bias, so curvature costs it nothing. The constant-velocity model's error grows
quadratically. They cross, and the crossover sits at

    a* ≈ √q

where `q` is the `process_variance` the filter is configured with. Measured across
two orders of magnitude:

| process variance `q` | crossover acceleration | ratio to √q |
| --- | --- | --- |
| 0.01 | 0.093 | 0.93 |
| 0.05 | 0.223 | 1.00 |
| 0.10 | 0.324 | 1.02 |
| 0.50 | 0.761 | 1.08 |
| 1.00 | 1.089 | 1.09 |

The part that is easy to get backwards: this does **not** depend on the
measurement noise. Sweeping sensor noise from 0.1 to 2.0 moved the crossover only
from 0.277 to 0.332. The competition is between the constant-velocity model's lag
bias and the process noise that is supposed to absorb it, and the sensor is a
bystander.

The practical reading is the opposite of the intuition. A constant-velocity filter
is not an approximation that degrades gracefully as the target manoeuvres. It is
the *better* choice outright — lower error, despite being wrong about the physics —
until the manoeuvre exceeds the process noise you already told the filter to
expect.

### Particles buy reliability, not accuracy

**⚠ measured, not assumed.** Localizing on four corner landmarks from a uniform
prior, 30 seeds per population size, 50 steps each. The population starts spread
uniformly over the whole 100×100 area — the "kidnapped robot" prior, with no
starting guess at all — and collapses onto the truth within a few updates:

![Localization convergence](figures/localization_convergence.png)

![Particle count](figures/localization_particle_count.png)

| particles | median error | median error when tracking | runs lost | loss rate |
| --- | --- | --- | --- | --- |
| 100 | 45.80 | 1.00 | 24 / 30 | 80% |
| 200 | 49.78 | 0.56 | 23 / 30 | 77% |
| 400 | 10.09 | 0.55 | 16 / 30 | 53% |
| 800 | 0.62 | 0.58 | 7 / 30 | 23% |
| 1600 | 0.54 | 0.53 | 3 / 30 | 10% |
| 3200 | 0.54 | 0.54 | 2 / 30 | 7% |

Among runs that kept the truth, accuracy is **flat from 200 particles onward** —
0.56 at 200, 0.54 at 3200. Sixteen times the compute buys nothing measurable in
precision. What it does buy is the failure rate, which falls from 80% to 7%.

This changes how the result should be reported. The `median error` column is a
useless summary: it mixes runs that tracked to half a unit with runs that were
110 units away, and its huge swing between 200 and 800 particles reflects nothing
but which side of 50% the failure rate crossed. Mean error would be worse still.
The honest summary is a median over the runs that worked, plus a separate loss
rate.

### A particle filter fails by becoming confident

The reason failure needs its own number is that a particle filter does not degrade
gracefully. On a map with two collinear landmarks, range readings cannot
distinguish a pose from its mirror image, and the filter correctly carries both
modes — 2439 particles on one solution and 561 on the other after two updates,
which is exactly the behaviour a Gaussian filter cannot reproduce.

But the proportions then random-walk under resampling until one mode dies, and
which one survives is decided by drift rather than by evidence. When the wrong one
survives, the filter reports a position 112 units from the truth with a spread of
0.3 — maximum confidence, maximum error. Nothing internal to the filter flags it.

Roughening does not fix this, and it is worth being precise about why: roughening
restores diversity *within* a mode, while what is being lost here is a whole mode.
A localization stack needs an independent consistency check; the filter's own
spread will not tell you.

Both behaviours are pinned by tests, so a future change that quietly makes the
filter lose the truth more often will fail the suite.

### Tie-breaking mattered more than the heuristic

**⚠ measured, not assumed.** All three searches return an identical path, so the
only thing to compare is how much of the grid each had to look at:

![Search expansions](figures/planning_expansions.png)

| search | expansions | path cost | speedup vs Dijkstra |
| --- | --- | --- | --- |
| Dijkstra (`h = 0`) | 1317 | 78 | 1.00× |
| A*, Euclidean | 1181 | 78 | 1.12× |
| A*, Manhattan | 164 | 78 | 8.03× |

The first version of this table had Manhattan at 1049 expansions — a 1.26× speedup,
disappointingly close to no heuristic at all. On an open 10×10 grid it was worse:
A* with a perfect heuristic expanded all 100 cells, exactly as many as uninformed
search.

The cause was tie-breaking. On a uniform grid every monotone route to the goal has
the same `f = g + h`, so the entire reachable area is one plateau of ties and
ordering by `f` alone floods it. Adding `h` as a secondary key — among equally
promising nodes, prefer the one nearer the goal — walks the plateau instead. That
one change took the open grid from 100 expansions to **19**, which is exactly the
path length and therefore optimal, and the random grid from 1.26× to 8.03×.
Optimality is untouched, since tie-breaking changes only the order in which equally
good nodes are visited.

Worth stating plainly: the heuristic gets the attention in every treatment of A*,
but on this problem the tie-breaking rule was worth **6×** and the choice between
two admissible heuristics was worth 1.12×.

### A stochastic policy must be judged stochastically

**⚠ measured, not assumed.** On a wall-with-a-gap map, executing both policies 300
times under the same 20%-slip dynamics:

![Risk aversion](figures/planning_risk.png)

| | deterministic-optimal | slip-aware |
| --- | --- | --- |
| planned cost-to-go | 14.0 | 46.2 |
| reached the goal | 100% | 100% |
| steps actually taken | 22.4 | 48.2 |
| collisions per run | 0.347 | **0.000** |
| collision-free runs | 75% | **100%** |

The slip-aware policy takes more than twice as many steps and never once hits a
wall. The deterministic policy is faster and crashes in a quarter of its runs.

Getting to this comparison required fixing two things that had produced a
plausible-looking but meaningless earlier result:

1. **The collision model was not a Bellman operator.** Charging `collision_cost`
   for a blocked move without accounting for the robot *staying where it was*
   treats a collision as a cheap way to end the episode. The values it converges
   to look reasonable and satisfy every inequality one would think to check — but
   their greedy policy contains cycles, and the robot circles forever instead of
   arriving. The fix is to solve the self-loop the collision creates.
2. **Tracing a stochastic policy deterministically is the wrong measurement.** It
   evaluates a policy in precisely the conditions it was not built for. A policy
   that commands a move failing nine times in ten can be correct when the two ways
   of failing beat the one way of succeeding.

Neither defect was caught by the value-function assertions in the test suite,
which is why there are now tests that execute the policy and require it to arrive.

### PID, and what tuning finds

![PID terms](figures/pid_terms.png)

| controller | steady-state error | overshoot | settled |
| --- | --- | --- | --- |
| P only | 1.335 | 14.486 | no |
| PD | 1.333 | 0.000 | no |
| PID | 0.000 | 1.826 | yes |

The classic progression, and the classic trade. Proportional alone overshoots by
145% of the setpoint, because it is still pushing hard at the moment it arrives.
Derivative removes the overshoot completely but leaves the steady-state error
untouched at 1.333 — gravity is a constant disturbance, and the body settles where
the proportional push balances it. Only the integral term closes that gap, and it
pays for it with a small overshoot of its own.

Twiddle, from a deliberately poor start, finds gains that do both:

![PID tuning](figures/pid_tuning.png)

| | kp | kd | ki | steady-state error | overshoot |
| --- | --- | --- | --- | --- | --- |
| start | 0.100 | 0.100 | 0.000 | 4.000 | 0.000 |
| tuned | 0.163 | 0.606 | 0.009 | 0.000 | 0.000 |

The tuned controller has *both* zero steady-state error and zero overshoot,
which none of the three hand-picked configurations managed. Twiddle needs no
gradient and no model of the plant — only a score — which is why it works on a
simulator that is not differentiable.

### GraphSLAM

![SLAM map](figures/slam_map.png)

With no noise, the constraint system has a unique consistent solution and solving
it reproduces the map to **9.8 × 10⁻¹²** over a 120-command run — machine precision,
which is the strongest available evidence that the constraints are being assembled
and marginalized correctly.

Under noise of 1.5 on every motion and measurement, mean landmark error falls from
1.35 to 0.50 as constraints accumulate. The state dimension stays **constant at 12**
across all 120 commands — two for the pose, two for each of five landmarks — which
is the property the marginalization step exists to provide.

One conditioning lesson worth recording: the first version passed the *actual*
noise as the filter's assumed noise, which for the noiseless run meant `1e-6` and
therefore weights of `1e6` in `Ω`. That degraded the recovered map from `1e-12` to
`1e-5`. Since the motion and measurement weights only matter relative to each
other, weight 1.0 gives the identical answer with five orders of magnitude better
conditioning.

---

## Analysis

Three themes run through the measurements.

**The default is often better than the sophisticated option.** The
constant-velocity model beats the constant-acceleration model over most of the
useful range, despite being wrong about the physics. The relevant comparison is
not "which model is more correct" but "is the modelling error larger than the noise
I have already budgeted for" — and below `√q` it is not.

**The cheap structural fix beat the expensive algorithmic one.** Tie-breaking in
A* is three characters in a tuple and was worth 6×; choosing between two admissible
heuristics was worth 1.12×. Similarly, the difference between a particle filter
that works and one that silently fails was resampling scheme and roughening, not
particle count.

**Failure modes need their own measurements.** Every one of the four corrected
claims came from measuring something the happy path does not exercise: the loss
rate rather than the mean error, the policy's arrival rather than its value
function, the covariance's symmetry after 500 updates rather than after one. A
test suite that only checks success would have passed against every one of the
defects found here.

## What I'd do differently

- **The tracker has no data association.** Targets arrive labelled, which is the
  easy half of multi-target tracking. Adding gating and nearest-neighbour
  assignment — and measuring how it degrades as targets cross — is the obvious
  next step and the one that would make it a real tracker.
- **The particle filter is O(N) in Python and it shows.** The particle-count sweep
  is 33 of the pipeline's 40 seconds. Vectorising the population as a single array
  instead of a list of `Pose` objects would make the interesting experiments —
  10⁴ particles, longer runs, more maps — cheap enough to run routinely.
- **GraphSLAM assumes known data association too.** Landmarks arrive with
  identifiers. Real SLAM has to decide whether the thing it is looking at is one
  it has seen before, and that decision is most of the difficulty.
- **No sensor model beyond range.** Bearing-only and range-bearing measurements
  are more common in practice and would exercise the nonlinearity that motivates
  an EKF or UKF — neither of which is implemented here.
- **The stochastic value iteration is a flat sweep over every cell.** Prioritised
  sweeping would converge in a fraction of the 130 sweeps by ordering updates by
  how much they change.

## Provenance

This is a from-scratch reimplementation of algorithms originally written for
Georgia Tech's CS 7638, *Artificial Intelligence for Robotics*.

The course deliverables were written into instructor-provided templates whose
header reads *"You may NOT publish this file or make it available to others not in
the course."* That term has no exception for sharing with employers, so none of
that code appears in this repository or its history. The algorithms themselves are
textbook and belong to no one; the implementations here were written fresh, with
their own structure, interfaces, and documentation.

`tests/test_call_sites.py::TestProvenance` asserts that the restricted material
cannot reappear — no course copyright headers, no autograder scaffolding, no
imports of course-provided simulators.

## References

1. Thrun, S., Burgard, W., and Fox, D. *Probabilistic Robotics*. MIT Press, 2005.
   The source for the information-form treatment of SLAM and the particle filter
   formulation used here.
2. Kalman, R. E. "A New Approach to Linear Filtering and Prediction Problems."
   *Journal of Basic Engineering*, 1960.
3. Bucy, R. S., and Joseph, P. D. *Filtering for Stochastic Processes with
   Applications to Guidance*. Interscience, 1968. The stabilised covariance update.
4. Hart, P. E., Nilsson, N. J., and Raphael, B. "A Formal Basis for the Heuristic
   Determination of Minimum Cost Paths." *IEEE Transactions on Systems Science and
   Cybernetics*, 1968.
5. Bertsekas, D. P., and Tsitsiklis, J. N. "An Analysis of Stochastic Shortest Path
   Problems." *Mathematics of Operations Research*, 1991. Why a proper policy must
   reach the goal, and what goes wrong when the Bellman operator is malformed.
6. Douc, R., and Cappé, O. "Comparison of Resampling Schemes for Particle
   Filtering." *ISPA*, 2005. The variance argument for systematic resampling.
