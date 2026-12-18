# Data

**There is no dataset to download.** Every problem instance in this project is
synthesized in code, and `make reproduce` runs from a fresh clone with no
external input.

That is a property of the subject rather than a convenience. These are
algorithms, not models fitted to observations, and the right way to test an
algorithm is against a problem whose answer you already know:

| Generated | Where | Why synthetic is the correct choice |
| --- | --- | --- |
| Trajectories under constant velocity or acceleration | `demos/tracking.py`, `tests/test_kalman.py` | The truth is a closed form, so filter error can be measured exactly rather than estimated |
| Landmark maps and robot paths | `demos/localization.py`, `demos/mapping.py` | Landmarks are placed by hand, so a recovered map can be compared against the real one to machine precision |
| Occupancy grids | `demos/planning.py`, `tests/conftest.py` | Shortest paths on a small grid are countable by hand; the wall-with-one-gap fixture has a path length of exactly 18 |
| Hover plant dynamics | `control/tuning.py` | Gravity and the actuator limit are the two properties that make the control problem non-trivial, and both are specified rather than inferred |

Randomness is seeded throughout. Every figure, table, and test result is
reproducible across runs and machines.

## Fixtures

`tests/conftest.py` builds four problem instances used across the suite, chosen
so that each isolates a specific property:

- `open_grid` — 10×10, no obstacles. The case where A* tie-breaking is decisive.
- `wall_grid` — 7×7 split by a wall with one gap, forcing a detour of known length.
- `corner_landmarks` — four landmarks, which determine position uniquely.
- `collinear_landmarks` — two landmarks, which deliberately do **not**: range
  readings cannot distinguish a pose from its mirror image, and this is the
  fixture the failure-mode tests use.
