# Data

The raw dataset is **not committed** — it is ~79 MB, publicly available, and
regenerable. This directory is populated by the pipeline.

## Obtaining the data

The study uses the **Forest Cover Type (Covertype)** dataset from the UCI
Machine Learning Repository: 581,012 cartographic observations from the
Roosevelt National Forest in Colorado, with 54 features and 7 forest-cover
classes.

1. Download from https://archive.ics.uci.edu/dataset/31/covertype
2. Extract `covtype.data` to `data/raw/covtype.data`

```bash
mkdir -p data/raw
curl -L https://archive.ics.uci.edu/static/public/31/covertype.zip -o /tmp/covertype.zip
unzip -p /tmp/covertype.zip covtype.data.gz | gunzip > data/raw/covtype.data
```

Verify: `covtype.data` should be ~72 MB with 581,012 comma-separated rows.

## Directory layout after running the pipeline

```
data/
├── raw/
│   ├── covtype.data                # downloaded (above)
│   └── covertype_full.parquet      # written by `load` stage
├── processed/
│   └── covertype_sample.parquet    # 20,000-row stratified sample
└── splits/
    ├── sample_idx.npy
    ├── train_idx.npy               # 16,000 rows
    └── test_idx.npy                # 4,000 rows
```

Everything below `raw/covtype.data` is derived and reproducible: the sample is
drawn under `RANDOM_SEED = 42` and the split is stratified at
`TEST_SIZE = 0.20`, both fixed in `src/covertype_sl/config.py`.

## Licence

The Covertype dataset is provided by the UCI Machine Learning Repository under
a Creative Commons Attribution 4.0 International licence. Original source:
Jock A. Blackard and Colorado State University.
