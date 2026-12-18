# ECG Abnormality Detection: Attention and Augmentation on MIT-BIH

> **Documentation only.** This public repository holds the write-up, results and
> figures for this project. The source code lives in a private repository, kept
> private to comply with Georgia Tech's academic honor policy —
> **source available on request.**

Can a waveform-only heartbeat classifier be made to generalize to patients it
has never seen? Two candidate answers — temporal attention over the CNN feature
maps, and signal-level augmentation — tested against the same inter-patient
split, with bootstrap confidence intervals over records rather than a single
accuracy number.

> **This is a four-person group project**, submitted for CS 7643 (Deep Learning)
> in Fall 2026. It is included here with my teammates' agreement and at the
> instructor's encouragement. The section below states exactly which parts are
> mine; the report's own Work Division section and contributions table name
> every member's. Every other project in this portfolio is solo work.

## My contribution

I built the **training harness**, the **attention CNN**, and the **attention map
figures**. Measured by surviving lines on the submitted commit:

| File | Mine | Total |
| --- | ---: | ---: |
| `src/ecg/train.py` — training and validation loop, shared by all three models | 424 | 426 |
| `tests/test_train.py` | 182 | 183 |
| `src/ecg/figures/attention_maps.py` | 86 | 86 |
| `src/ecg/models/attention_cnn.py` | 72 | 72 |
| `tests/test_attention_cnn.py` | 26 | 26 |
| `tests/test_utils.py` | 26 | 27 |
| `src/ecg/utils.py` | 17 | 37 |
| **Total** | **833** | **2,384** |

The rest is my teammates' work and is included because the project does not run
without it: Bin Zeng wrote the data pipeline and the baseline CNN, Adrien
Timbert the evaluation framework and the CNN-LSTM, Soksedtha Ly the augmentation
and its experiments. Attribution is recoverable from the group repository's
history, which is where the table above comes from.

## Goal and outcome

Heartbeat classifiers that report 99% accuracy are usually evaluated on an
*intra-patient* split, where beats from the same person appear in training and
test. On an inter-patient split — the one clinically meaningful setting — the
same architectures collapse. The project asks what recovers that loss.

The answer turned out to be less flattering than the premise. Attention does
help, significantly, but **not by detecting the rare classes better** — it helps
by labelling fewer beats as ventricular. Augmentation helps more, and helps the
plain CNN and the CNN-LSTM, but **does not help the attention model at all**. Two
of the four classes stay effectively unclassified no matter what, for reasons
that are properties of the data rather than the model.

## Theory

- **Why inter-patient is hard.** ECG morphology varies between people more than
  it varies between some pairs of beat classes. A single-beat window carries no
  information about rhythm context, which is what defines a supraventricular beat
  — it is premature *relative to the preceding beat*, a fact invisible to a model
  shown one beat at a time.
- **Attention as a pooling choice.** The attention layer learns a weighting over
  the CNN's temporal feature positions instead of global pooling, so the model
  can privilege the QRS complex or the segments either side of it. Whether it
  *does* is checkable, which is what the attention map figure is for.
- **Augmentation as an invariance claim.** Amplitude scaling, time shifts and
  Gaussian noise assert that class identity survives those transformations.
  Where that claim is true the model gains; where the class is defined by timing,
  shifting the beat is closer to destroying the label than preserving it.
- **Class imbalance.** Weighted cross-entropy, `len(dataset) / (4 × count)`,
  so the two rare classes are not simply ignored by a model optimising accuracy.

## Algorithms implemented

| | |
| --- | --- |
| 1D CNN | Three convolutional blocks over a 255-sample beat window, global pooling, four-way softmax |
| CNN with temporal attention | A learned attention distribution over feature positions, replacing global pooling. The weights are extractable, which is what makes the model inspectable |
| CNN-LSTM | A recurrent layer over the CNN feature sequence, as an alternative way to use temporal structure |
| Signal augmentation | Amplitude scale 0.90–1.10, time shift ±5 samples, Gaussian noise σ 0.01–0.05, applied on the fly to training beats only |
| Bootstrap confidence intervals | Resampled over DS2 *records*, not beats — the unit of independence is the patient |
| Robustness sweep | Test F1 of trained models on deliberately shifted and noise-corrupted DS2 beats |

## Key result

DS2 macro F1, mean over three seeds, with 95% bootstrap confidence intervals on
the difference from the unaugmented baseline:

| Model | No augmentation | All augmentations | Δ vs. baseline (95% CI) |
| --- | ---: | ---: | --- |
| 1D-CNN | 0.338 | **0.448** | +0.110 [0.065, 0.155] |
| CNN with attention | **0.392** | 0.391 | +0.054 [0.016, 0.100] |
| CNN-LSTM | 0.380 | **0.453** | — |

Three things worth reading off that table:

1. **Attention's gain is real but small**, and the confidence interval only just
   clears zero. Saying "attention improves generalization" without the interval
   would be overstating a 0.054 difference with a 0.022 standard deviation.
2. **Augmentation and attention do not compose.** Augmented attention (0.391) is
   indistinguishable from unaugmented attention (0.392), while augmentation moves
   the plain CNN by 0.110. The gains are not additive and one of them is
   apparently not a gain at all in combination.
3. **Per-class, the rare classes stay broken.** Attention's supraventricular F1
   is 0.062 and its fusion F1 is 0.011. The macro-F1 improvement comes from the
   ventricular class, where it goes from 0.506 to 0.657 — a real improvement, but
   not the one the premise was hoping for.

## Skills demonstrated

- **PyTorch model and training-loop implementation** from scratch — no
  pretrained weights, no external model code.
- **Reading an improvement rather than reporting it.** The per-class breakdown
  and the `without_232` / `without_213` columns exist because the headline
  number was not self-explanatory.
- **Uncertainty quantification.** Bootstrap over records, three seeds, standard
  deviations reported next to every mean.
- **Model interpretability.** Attention weights extracted from the trained model
  and plotted per class against the mean beat.
- **Honest negative results.** The augmentation-attention interaction and the two
  unclassifiable classes are reported as findings, not omitted.

## How to run it

```bash
make install     # pinned dependencies, then the package
make test        # 42 tests on synthetic data — no download needed
make reproduce   # rebuild the figures that committed results can rebuild
```

The experiments themselves need the data and a lot of time:

```bash
make data         # ~95 MB from PhysioNet into data/mitdb/
make experiments  # 18 trainings at 20 epochs — hours on CPU
```

`make reproduce` only redraws figures from the committed `results/*.csv`;
`make experiments` is what produced those CSVs. Two of the four report figures
cannot be rebuilt without the raw data and the trained checkpoints, and are
listed in the Makefile's `VERIFY_EXCLUDE` with that reason rather than being
quietly skipped.

## Provenance

Imported from the group's Georgia Tech Enterprise repository at the commit that
was submitted. Four changes were made for this copy:

- the course submission's repository link and video link were removed from the
  report;
- the `Team BASE -- CS 7643` subtitle was removed from the report's title;
- my co-authors' email addresses were removed from the byline, keeping their
  names and affiliation. Mine is kept. Publishing three other people's contact
  details is not mine to do, and the authorship the byline records is unchanged
  without them;
- the slide deck, its narration audio, and the three figure scripts that only
  fed the slides were left out.

One further change is structural rather than editorial: the LaTeX sources moved
into `report/latex/` while the figures stayed in `report/figures/`, which the
figures are regenerated into. A `\graphicspath{{../}}` line in the preamble
keeps `\includegraphics{figures/...}` resolving, so the report still builds with
a plain `latexmk report.tex`.

The report's text is otherwise as submitted, including its own statement that the
training and evaluation loops follow the structure of the CS 7643 assignment
code, and that preprocessing, the baseline architecture and the validation folds
are reimplemented from Alforja et al. The PDF here was rebuilt from the edited
LaTeX source in `report/latex/`; the as-submitted PDF was not kept by the team,
so no original is included.
