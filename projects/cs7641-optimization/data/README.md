# Data

Unlike most projects here, this one **commits its data** — 655 KB of it. That is
a deliberate exception, and worth explaining.

## Why it is committed

This study holds the network architecture fixed and varies only the *training
procedure*. That design is only valid if every configuration sees exactly the
same rows: the same 20,000-row stratified sample, the same 16,000/4,000 split,
the same validation slice. A sample that differed by even one row would make the
optimizer comparisons incomparable.

Those artifacts originate in the sibling
[supervised learning project](../../cs7641-supervised-learning), which draws the
sample from the full 581,012-row Covertype dataset. The original code reached
across directories for them with a relative path. Two problems with carrying that
forward: the path does not survive being reorganised into this repository, and it
makes running *this* project require downloading 79 MB and running *another*
project first.

So the four derived files live here instead. They are small, text-free but
license-clean, and deterministically regenerable.

## What is here

```
data/
├── processed/
│   └── covertype_sample.parquet   342 KB   20,000-row stratified sample
└── splits/
    ├── sample_idx.npy             156 KB   rows selected from the full dataset
    ├── train_idx.npy              125 KB   16,000 training rows
    └── test_idx.npy                31 KB   4,000 held-out test rows
```

## How they are verified

`src/covertype_ol/baseline_repro.py` runs as the first pipeline stage and
asserts that the sample, the split, the preprocessing, and the backbone all
match the supervised-learning study. If these files were ever swapped or
corrupted, that stage fails before any result is produced.

## Regenerating them

They are not magic — they are the deterministic output of the sibling project's
sampling stage under `RANDOM_SEED = 42`:

```bash
cd ../cs7641-supervised-learning
make data                          # downloads Covertype from UCI (~72 MB)
python -m covertype_sl load
python -m covertype_sl sample
cp data/processed/covertype_sample.parquet ../cs7641-optimization/data/processed/
cp data/splits/*.npy ../cs7641-optimization/data/splits/
```

The result is byte-identical to what is committed here.

## Licence

The Covertype dataset is provided by the UCI Machine Learning Repository under a
Creative Commons Attribution 4.0 International licence. Original source: Jock A.
Blackard and Colorado State University. These files are a derived subset of it.
