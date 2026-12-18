# Data

**There is no dataset to download.** Every problem instance is defined in code,
and `make reproduce` runs from a fresh clone with no external input.

| Instance | Where | Why it is defined in code |
| --- | --- | --- |
| The Romania road map | `demos/search.py`, `tests/conftest.py` | Twenty cities and twenty-three roads from Russell and Norvig, whose optimal routes are *published* — Arad to Bucharest is 418. That makes it an independent oracle rather than a fixture |
| Random geometric graphs | `demos/search.py` | Generated at a chosen average degree, so branching factor is a dial rather than an accident. The connection radius follows from the degree wanted |
| Bayesian networks | `inference/models.py` | Seven and six variables. Small enough that exact inference is cheap, which is the point: the samplers need a known right answer to be checked against |
| HMM parameters | `sequence/hmm.py` | Prior, transition, and Gaussian emission parameters for three signs, estimated during the original coursework from motion-capture frames |
| Sign observation sequences | `demos/sequence.py`, `tests/test_sequence.py` | Seventeen and fifteen frames per sign, short enough to list inline |

The instructor-provided Atlanta OpenStreetMap graph is **excluded** as course
material, along with the `osm2networkx` helper that loaded it — third-party BSD
code by Brandon Martin-Anderson rather than anyone's coursework.

Randomness is seeded throughout. Every figure, table, and test result is
reproducible across runs and machines.

## Fixtures

`tests/conftest.py` builds three instances, each isolating one property:

- `romania` — the published map, for checking absolute answers.
- `line_graph` — five nodes in a line with unit edges, where every path length
  is countable by hand.
- `detour_graph` — a cheap two-edge route against an expensive one-edge route,
  which forces breadth-first and uniform-cost search to disagree.
