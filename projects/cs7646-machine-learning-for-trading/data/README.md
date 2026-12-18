# Data

This project **commits the data it needs** — 1.2 MB of it. That is a deliberate
exception to the repository's usual rule, for a specific reason.

## Why it is committed

The reported results are backtests over fixed historical windows. Re-fetching
prices today would not reproduce them: **adjusted close changes retroactively**
with every later split and dividend, so the same ticker and date range returns
different numbers than it did in 2025. Committing the exact files is the only
way the reported Sharpe ratios and returns can be checked against the code.

Prices are public market facts. What is committed is the subset the pipeline
actually reads — 8 symbols of the course distribution's 1,006, plus the one
learner dataset the assess-learners experiments use.

That set was **measured, not guessed**. An initial pass selected files by
grepping the source for ticker-like strings and over-collected by more than
half: instrumenting a full run showed ten of nineteen files were never opened,
including a zero-byte one. `tests/test_data_footprint.py` now enforces both
directions — nothing committed that is unreferenced, nothing referenced that is
missing — so the exception cannot quietly grow back.

## What is here

```
data/
├── <SYMBOL>.csv        8 files: JPM, SPY, AAPL, GLD, XOM, IBM, GOOG, X
└── learners/
    └── Istanbul.csv    the regression dataset for the p3 experiments
```

`SPY` is load-bearing beyond being a benchmark: it trades every US market day,
so joining against it is what establishes the trading calendar and drops
weekends and holidays.

Format is one row per day with `Date,Open,High,Low,Close,Volume,Adj Close`,
stored newest-first — `ml4t/data.py` sorts ascending on load, because the
indicator maths assumes it.

## Line endings

`.gitattributes` marks these files `-text` so git will not normalise their line
endings. They are inputs to reported results; rewriting their bytes is not a
cosmetic change.

## What is *not* here

The course distributes roughly 1,006 symbols totalling 164 MB, along with test
fixtures of a similar size. Neither is redistributed.

Also excluded are symbols the code mentions only in commented-out alternatives.
Keeping data alive for a commented line would defeat the purpose, so the
footprint test strips comments before deciding what counts as a reference.

## Licence and provenance

Historical price data originates from public market sources and was obtained
through the CS 7646 course distribution. The Istanbul stock exchange dataset
originates from the UCI Machine Learning Repository.
