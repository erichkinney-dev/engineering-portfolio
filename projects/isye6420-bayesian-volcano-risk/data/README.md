# Data

## What is committed

`decade_volcano_eruptions.json` — 7 KB, the eruption years of the sixteen Decade
Volcanoes. The analysis runs from a clone with no download.

## What is not

The full Global Volcanism Program export is **1.1 MB and is not committed**, for
two reasons. Repository policy is that raw datasets are never committed, and the
analysis uses two of its twenty-odd columns for sixteen of its 1,300 volcanoes —
carrying the whole file to use 0.6% of it would be waste. Deriving an extract
also avoids a redistribution question that the derived file does not raise.

## Obtaining the source

The Smithsonian Institution's **Global Volcanism Program, Volcanoes of the World**
database is available at [volcano.si.edu](https://volcano.si.edu). Its eruption
search exports a CSV of Holocene eruption records with volcano name and number,
eruption number and category, VEI, start and end dates, and coordinates.

The GVP requires citation of the database, including its version, in any work
derived from it. Cite it as the database itself directs; do not treat this file
as the citation.

Then regenerate the extract:

```bash
make data CATALOGUE=/path/to/GVP_Eruption_Search_Result.csv
```

The export used for the committed results contained **9,902 eruption records**,
and all sixteen Decade Volcanoes were matched. A test asserts the extract still
covers all sixteen, so a newer export that renamed a volcano would fail rather
than silently shrink the study.

## Fields used

Two, from the whole catalogue:

| Column | Use |
| --- | --- |
| `Volcano Name` | Selecting the sixteen Decade Volcanoes |
| `Start Year` | Every interval in the analysis |

Everything else — VEI, coordinates, eruption category, end dates — is ignored.
Using VEI is the most obvious extension, and is named in the report's limitations:
a VEI 2 and a VEI 5 are not the same event, and risk to a population centre
depends far more on the second.

## Naming

Three Decade Volcanoes are catalogued under a different name than the IAVCEI list
uses. The mapping is in `volcano_risk.data.IAVCEI_ALIASES` and reported in
`results/eruption_records.csv`:

| IAVCEI | Catalogue |
| --- | --- |
| Sakurajima | Aira (the caldera containing it) |
| Teide | Tenerife (the island) |
| Unzen | Unzendake |

## A caution about the record

The catalogue spans the Holocene, roughly 12,000 years, but its early record is
archaeology rather than observation. Etna has about forty eruptions listed before
1800 across eight millennia and seventy since — the apparent ancient quiet is
absence of scribes, not absence of eruptions.

This is not a detail. Fitting the full record gives Etna a 16% chance of erupting
within ten years; fitting 1800 onwards gives 95%, and Etna's median gap since
1800 is two years. The report treats the choice of record window as the study's
dominant source of uncertainty, ahead of anything in the posterior.
