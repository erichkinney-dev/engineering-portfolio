# Fourth- to eighth-order interface tracking on unstructured triangular meshes

**[Read the paper (PDF, 17 pages)](tricubic-mars-interface-tracking.pdf)**

Graduate research in computational mathematics at Zhejiang University, School of
Mathematical Sciences, supervised by Professor Qinghai Zhang. I left the program
in 2021 with a certificate of completion rather than the degree; the thesis was
not finished there. This entry is the paper and a summary of
what it establishes; the MATLAB implementation lives in a separate private
repository, noted at the bottom.

## The problem

Interface tracking follows a moving boundary — the surface between two fluids,
say — through a velocity field. The cubic MARS method represents the interface
as cubic splines and adjusts the markers along it as they move, reaching
fourth-, sixth- and eighth-order accuracy. That accuracy is the method's reason
for existing: it buys several digits over the volume-of-fluid schemes in common
use.

It had only ever been formulated on Cartesian grids. Practical fluid solvers run
on unstructured meshes, so the method could not be used where it would help
most.

## The idea

The mesh enters the cubic MARS method in exactly one place: the *optional*
computation of volume fractions, the per-cell fraction of area lying inside the
tracked region. The Lagrangian part — moving and adjusting the markers — never
consults the mesh at all.

So the extension is not a generalisation of the method but a separation of it.
Evolve the interface with no mesh whatsoever, exactly as the definition
prescribes, and treat volume fractions as a separate question answered per
triangle afterwards.

![Triangular meshes used in the benchmarks](figures/meshes.png)

Answering it needed a new algorithm. Instead of clipping the region against each
triangle and assembling curvilinear polygons — fiddly and fragile — it applies
Green's theorem, integrating `x dy` over the spline fragments inside each
triangle and over the parts of the triangle's edges that lie inside the region.
No clipped polygon is ever built. Spline–edge crossings come from bracketed root
finding, crossings landing near a mesh vertex are snapped with a user tolerance
that costs no accuracy, and inside/outside information propagates by connected
components. Cost is linear in the number of spline pieces and cells.

## What was measured

**It reproduces the published method.** On Cartesian grids the mesh-free
implementation was run against the original implementation of the cubic MARS
paper, rerun on the same inputs. The errors agree:

| h_L | code | coarsest | rate | middle | rate | finest |
|---|---|---|---|---|---|---|
| 0.1h | reference | 3.53e-06 | 4.98 | 1.12e-07 | 4.99 | 3.52e-09 |
| 0.1h | this work | 3.53e-06 | 4.98 | 1.12e-07 | 4.99 | 3.52e-09 |
| h² | reference | 4.93e-11 | 7.87 | 2.10e-13 | 9.89 | 2.22e-16 |
| h² | this work | 3.70e-11 | 7.58 | 1.93e-13 | 9.76 | 2.22e-16 |

*Vortex shear, T=2. At h_L = h² both implementations reach 2.22e-16 — machine
epsilon, the floor of double precision.*

**The orders survive on triangles.** On Delaunay meshes the vortex-shear,
deformation and Zalesak benchmarks converge at rates 4, 6 and 8 — the same
orders the method achieves on Cartesian grids.

**Mesh quality barely matters.** This was the result worth having. Errors were
measured on meshes jittered by 0.25 and 0.5 of a cell, smoothed and raw, with
minimum angles as low as 1.2°. Across all four conditions the first-order error
norms are identical to three significant figures:

| test, h_L | jitter 0.25 smoothed | jitter 0.5 smoothed | jitter 0.25 raw | jitter 0.5 raw |
|---|---|---|---|---|
| vortex, h^{3/2} | 5.23e-12 | 5.19e-12 | 5.21e-12 | 5.17e-12 |
| deform., h^{3/2} | 1.24e-11 | 1.23e-11 | 1.23e-11 | 1.23e-11 |
| Zalesak, h² | 2.22e-16 | 2.22e-16 | 2.22e-16 | 2.22e-16 |

Badly shaped triangles degrade most mesh-based schemes. Because the evolution
here never touches the mesh, they cost essentially nothing.

**The mesh is nearly free.** Computing volume fractions takes under one percent
of a typical run, so the unstructured mesh is not what the time goes on.

**Hard shapes work.** Nested curves with kinks — the test shapes are a bird and a
panda — track at full order, and the consistency checks detect inputs that have
stopped being the boundary of a valid region.

## Verification

The implementation carries 38 MATLAB test functions. Sixteen of them are golden
tests that compare against the original cubic MARS implementation directly:
spline fits and evaluations agree to **1e-12 relative**, the tracking path to
**1e-15 absolute**, and several intermediate quantities to exact equality.

The remaining 22 stand on their own — clipping kernels checked against brute
force, areas against closed-form values for a disk, mesh generation invariants.

## What it does not do

Topological change is out of scope, as it was for the original method: the
tracked curves must stay simple and disjoint. When an under-resolved interface
violates that, the consistency checks report it but do not repair it. Coupling
to finite-volume solvers, curved domain boundaries, mesh adaptation and three
dimensions are all future work.

## Code

**[The MATLAB implementation is in `code/`](code)** — 3,970 lines across 50 files:
the `trimars` package, the 38-test suite, the experiment drivers that generate
every table and figure in the paper, and the timing benchmarks.
[code/README.md](code/README.md) walks through the layout.

It is there to be read rather than run. Reproducing the paper from it would need
MATLAB R2026b, and the 16 golden tests additionally need the original cubic MARS
package, which is Qinghai Zhang's and is not redistributed here.

The paper in this directory was recompiled from its LaTeX source. Its figures are
the committed outputs of the MATLAB experiments rather than regenerated here.
