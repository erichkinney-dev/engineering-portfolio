# Data

This project **commits its data** — 655 KB of it, plus a 156 KB cached
embedding. Both are deliberate exceptions to the repository's usual rule, for
different reasons.

## The inherited sample and splits

Parts 1–3 cluster the same 20,000-row working sample the
[supervised learning project](../../cs7641-supervised-learning) drew from the
full 581,012-row Covertype dataset, and Part 4 retrains that project's backbone
on reduced features. Those comparisons are only meaningful against identical
rows.

The original code reached across directories for them with a relative path.
That path does not survive reorganisation into this repository, and it would
make running *this* project require downloading 79 MB and running *another*
project first. So the four derived files live here.

```
data/
├── processed/
│   └── covertype_sample.parquet   342 KB   20,000-row stratified sample
└── splits/
    ├── sample_idx.npy             156 KB   rows selected from the full dataset
    ├── train_idx.npy              125 KB   16,000 training rows
    └── test_idx.npy                31 KB   4,000 held-out test rows
```

`src/covertype_ul/data.py` runs as the first pipeline stage and asserts that the
sample, the split, and the preprocessing all match. If these files were ever
swapped or corrupted, that stage fails before any result is produced.

They are the deterministic output of the sibling project's sampling stage under
`RANDOM_SEED = 42`:

```bash
cd ../cs7641-supervised-learning
make data
python -m covertype_sl load
python -m covertype_sl sample
cp data/processed/covertype_sample.parquet ../cs7641-unsupervised-learning/data/processed/
cp data/splits/*.npy ../cs7641-unsupervised-learning/data/splits/
```

## The cached UMAP embedding

`results/p5_umap_embedding.npy` (156 KB) is committed for a different reason:
**UMAP is not bit-reproducible across environments.** It is stochastic, and its
`numba`-compiled backend can produce slightly different embeddings on different
versions or hardware even under a fixed seed.

Committing the embedding is what keeps the Part 5 figures checkable against the
code that produced them. Without it, a fresh clone would regenerate a
*similar-looking but numerically different* embedding, and any comparison
against the committed figures would be meaningless.

To recompute it from scratch:

```bash
make refit          # or: python -m covertype_ul manifold --refit
```

Expect the Part 5 figures to shift slightly if you do. That is the behaviour
being documented, not a defect.

## Licence

The Covertype dataset is provided by the UCI Machine Learning Repository under a
Creative Commons Attribution 4.0 International licence. Original source: Jock A.
Blackard and Colorado State University. These files are a derived subset of it.
