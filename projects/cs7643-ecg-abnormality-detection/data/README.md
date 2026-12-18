# Data

**The dataset is not committed.** Fetch it with `make data`, which downloads the
MIT-BIH Arrhythmia Database into `data/mitdb/` and then verifies the record
counts.

| | |
| --- | --- |
| Source | [MIT-BIH Arrhythmia Database v1.0.0](https://physionet.org/content/mitdb/1.0.0/), PhysioNet |
| Licence | Open Data Commons Attribution License v1.0 (ODC-By 1.0) |
| Size | ~95 MB, 48 half-hour two-channel records |
| Fetched by | `wfdb.dl_database("mitdb", dl_dir="data/mitdb")` |

The licence permits redistribution, so this is a choice rather than a
restriction: 95 MB of waveform records would dominate a portfolio repository
that is otherwise a few megabytes, and PhysioNet is a more durable source for it
than a git history.

## What the code does with it

Records are read with `wfdb`, beats extracted in a 255-sample window centred on
each annotated R-peak, and labels collapsed to the four AAMI classes
`("N", "S", "V", "F")` — normal, supraventricular, ventricular, fusion.

The split is **inter-patient**: DS1 for training and validation, DS2 for test,
with no patient appearing in both. This matters more than it sounds. The
intra-patient split that much of the ECG literature reports trains and tests on
beats from the same person, which inflates accuracy well past what a model
achieves on a patient it has never seen. Every number in this project is on
unseen patients, which is why the macro F1 figures look low next to published
intra-patient results.

Two per-record quirks are load-bearing for how the results read, and both are
reported in the paper rather than smoothed over:

- DS1 contains only **414 fusion beats, about 90% of them from one patient**
  (record 208). A model therefore learns what one person's fusion beats look
  like, not what fusion beats look like.
- In DS2 the same concentration appears in different records: 213 holds most of
  the fusion beats and 232 most of the supraventricular ones. Per-class scores
  are therefore reported both with and without them (`f1_F_without_213` and
  `f1_S_without_232` in `results/summary.csv`).

## Tests need no download

The test suite builds small synthetic waveforms, so `make test` runs on a fresh
clone with no data present. Only `make data`, `make experiments`, and the two
figures listed in the Makefile's `VERIFY_EXCLUDE` need the real records.
