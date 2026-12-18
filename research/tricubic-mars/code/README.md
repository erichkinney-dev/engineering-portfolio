# MATLAB source

The implementation behind [the paper](../tricubic-mars-interface-tracking.pdf).
Written for MATLAB R2026b. It is here to be read rather than run — see
[Running it](#running-it) below.

## Layout

`+trimars/` is a MATLAB package namespace, so every function is called as
`trimars.<package>.<function>`.

| Package | Functions | What it does |
| --- | --- | --- |
| `+spline` | `fit` `evaluate` `area` `xdy` | Cubic spline fitting and evaluation; `xdy` is the Green's-theorem integrand the volume-fraction algorithm is built on |
| `+track` | `trackInterface` `initCurves` `makeCurve` `velocity` `rk` `kinks` `includeKinks` `nearestMarkers` `splitLongEdges` `smallEdges` | The Lagrangian half: marker evolution and adjustment. Touches no mesh at all — that is the paper's central point |
| `+clip` | `cutMesh` `candidatePairs` `cubicRoots` | Per-triangle volume fractions. `cutMesh` is the new algorithm; `cubicRoots` does the bracketed root finding for spline–edge crossings |
| `+mesh` | `generate` `cartesian` `refine4` `info` | Delaunay and Cartesian mesh generation, refinement, quality statistics |
| `+ref` | `exactVofs` `diskPolygonArea` | Closed-form reference values — exact volume fractions for benchmark shapes, and exact disk-polygon intersection areas. Used to check the clipping kernels against analytic truth rather than against another implementation |
| `+io` | `useOriginal` | Puts the original cubic MARS package on the MATLAB path for the golden tests. Not included here; see below |

Alongside it:

- **`tests/`** — 38 test functions across 6 files, MATLAB's `functiontests` framework
- **`experiments/`** — the drivers that produce every table and figure in the paper, plus the benchmark shape data (`bird.mat`, `panda.mat`) and the job definitions in `jobs/*.tsv`
- **`bench/`** — timing benchmarks for the spline, clipping and tracking stages

## Entry points

| File | Produces |
| --- | --- |
| `experiments/runTest.m` | A single benchmark run |
| `experiments/testFactoryTriMARS.m` | The benchmark configurations used in the paper |
| `experiments/benchmarkFigures.m` | The vortex, deformation and marker figures |
| `experiments/e4Figures.m` | The complex-shape (bird and panda) figures |
| `experiments/meshFigure.m` | The mesh illustration |
| `experiments/runJobs.py` | Driver that runs a `jobs/*.tsv` sweep |

## Running it

This copy is reference source, not a configured environment. Two things would be
needed to reproduce the paper from it:

1. **MATLAB R2026b.** No attempt is made here to pin or vendor it.
2. **The original cubic MARS package**, for 16 of the 38 tests. `tests/testSplineGolden.m`
   and `tests/testTrackGolden.m` compare this implementation against the published
   one, loading it through `trimars.io.useOriginal`. That package is Qinghai Zhang's
   and is not redistributed here, so those two files will not run as they stand.
   They are kept because what they check, and to what tolerance, is the clearest
   statement of how the implementation was verified: splines to 1e-12 relative,
   tracking to 1e-15 absolute, several intermediate quantities exactly equal.

The other 22 tests depend on nothing external. They check the clipping kernels
against brute force, areas against the closed-form values in `+ref`, and mesh
invariants.
