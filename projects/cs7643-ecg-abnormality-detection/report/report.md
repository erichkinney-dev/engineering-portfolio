# ECG Abnormality Detection and Generalization with Deep Learning Models

The full paper, as submitted (minus the course links and subtitle), is
`ecg-abnormality-detection.pdf` (not included here — see the private repository); its LaTeX
source is in `latex/` (not included here — see the private repository). This page is the same analysis restructured for
someone who has not read a CVPR-format paper and wants the argument rather than
the formatting.

**A group project.** Four authors, CS 7643, Fall 2026. I wrote the training
harness, the attention CNN and the attention-map analysis; the paper's own Work
Division section and contributions table set out everyone's. See the project
[README](../README.md#my-contribution) for the line-level split.

---

## The question

Published heartbeat classifiers routinely report accuracy above 99%. Almost all
of them are evaluated on an **intra-patient** split: beats from one person appear
in both training and test. Deployed on a patient the model has never seen, the
same architectures fall apart, because ECG morphology differs more between people
than it does between some pairs of beat classes.

This project uses the **inter-patient** split — DS1 to train, DS2 to test, no
patient in both — where the published waveform-only baseline scores a macro F1 of
roughly 0.34 across four classes. Two interventions were tested against it:

1. **Architecture.** Give the model a way to use temporal structure within a
   beat: temporal attention over the CNN's feature positions, or an LSTM over
   the same sequence.
2. **Augmentation.** Train on amplitude-scaled, time-shifted and noise-corrupted
   copies of each beat, asserting that class identity survives those changes.

The hypothesis in both cases was that the two chronically failing classes —
supraventricular (S) and fusion (F) — would improve.

## What happened

| Model | No augmentation | All augmentations |
| --- | ---: | ---: |
| 1D-CNN (baseline) | 0.338 | **0.448** |
| CNN + temporal attention | **0.392** | 0.391 |
| CNN-LSTM | 0.380 | **0.453** |

Macro F1 on DS2, mean over three seeds. Bootstrap 95% confidence intervals,
resampled over *records* rather than beats, put attention's gain over the
baseline at +0.054 [0.016, 0.100] and augmentation's at +0.110 [0.065, 0.155].

Both interventions "work" in the sense that the interval clears zero. Neither
works for the reason proposed, and the hypothesis — that S and F would improve —
is not supported in either case.

### Attention helps by making a different mistake

Attention raises macro F1 from 0.338 to 0.392. Broken out per class, the gain is
almost entirely in the **ventricular** class, which goes from 0.506 to 0.657. The
two classes the intervention was aimed at barely move: supraventricular F1 goes
from 0.042 to 0.062, fusion from 0.004 to 0.011.

What actually changed is the confusion structure. The baseline over-predicts the
ventricular class, sweeping in normal and supraventricular beats; attention
over-predicts it less. A smaller false-positive rate on one class raises the
macro average without any class being detected better. That is a real
improvement — a clinician would rather have fewer false ventricular alarms — but
it is not the improvement the premise claimed.

### Augmentation and attention do not compose

Augmentation moves the baseline by 0.110 and the CNN-LSTM by 0.073. It moves the
attention model by **-0.001**. Whatever augmentation supplies, the attention
model has already extracted, or the two interfere; three seeds cannot separate
those explanations.

The ablation also shows that augmentation's gain comes from *fewer normal beats
being labelled abnormal*, not from better rare-class detection — and that
amplitude scaling alone does not help at all (0.336 against the baseline's
0.338). The methods are not interchangeable even though they are applied the
same way.

### What the attention maps show

This is the part of the analysis I ran, and it is the reason the previous two
findings can be stated as mechanism rather than speculation.

Summing the attention weights across the 63 query positions and averaging over
the four heads gives the attention each time step *receives*, where 1.0 would be
uniform. Averaged over DS2 beats and three seeds:

- Attention at the R-peak — the tall spike that defines a heartbeat — is
  consistently **below uniform**, 0.41 to 0.71.
- The peak sits **before** the R-peak: 25 ms earlier for normal and
  supraventricular beats, 58 ms earlier for the wider ventricular ones.
- The pattern is **similar across all four classes**.

The first two say the attention branch is not duplicating the convolution branch;
it attends to the QRS onset, which the convolutions already summarise less
directly. The third is the important one: if attention looked materially
different for supraventricular beats than for normal ones, there would be a case
that it had learned something class-specific. It does not. That corroborates the
confusion-matrix reading — attention adjusts a decision boundary, it does not
discover the rare classes.

## Why the rare classes cannot be fixed this way

The paper's most useful conclusion is a negative one, and it is structural rather
than architectural.

**Supraventricular beats are defined by timing, and the models never see
timing.** Every supraventricular beat type is a *premature* beat — it arrives
early relative to the preceding beat. The models are shown one 255-sample window
centred on an R-peak. Prematurity is not a property of that window; it is a
property of the gap before it. Most supraventricular beats are predicted as
normal, which is consistent with their shape genuinely looking normal.

This is checkable against the literature rather than merely plausible: the
reference waveform-only CNN scores 0.048 on supraventricular beats, and its score
rises to 0.23 **only when RR-interval features are added**. No rearrangement of
layers inside a single beat substitutes for an input the model does not have.

**Fusion beats have a different problem: there is essentially one patient.** DS1
contains 414 fusion beats, about 90% of them from record 208. A fusion beat is
the superposition of a normal and a ventricular beat, and the predictions spread
across all four classes accordingly. Whether the failure is the missing timing or
the single-patient training set is not separable from these runs.

## Methodological notes worth keeping

- **Validation F1 is a poor guide to test F1 here.** It varies little across
  models, ranks them differently from DS2 in the unaugmented setting, and prefers
  *noise* to *all* in the ablation. The validation folds are small groups of DS1
  records in which single patients dominate the rare classes. Settings were
  therefore fixed in advance rather than selected on validation.
- **Epoch selection is unstable.** Validation loss bottoms out within four
  epochs; validation macro F1 selects anywhere from epoch 3 to 19 for the same
  configuration. The two criteria disagree, which is itself a finding about the
  protocol.
- **One patient leaks across the split.** Records 201 (DS1) and 202 (DS2) come
  from the same person. Removing 202 changes DS2 macro F1 by at most 0.003 — so
  it was reported and quantified rather than quietly left in.
- **Confidence intervals are over patients, not seeds.** With three seeds the
  seed variation is only roughly characterised, and some settings vary widely
  across seeds. The intervals should not be read as covering both sources.

## Limitations the paper states

The data are small, old, and from one hospital. Every model uses the 1D-CNN's
training recipe without per-model tuning, which may favour the 1D-CNN. Learning
rate and batch size were never varied. The models are research artifacts and
explicitly not for clinical use.

## Where it would go next

Feeding **sequences of consecutive beats** would give a model the rhythm context
that the single-beat window structurally denies it — the one change the evidence
here most directly argues for. Adding explicit RR-interval features would test
whether architecture and timing are complementary rather than substitutes. And
augmentation should cover all classes: augmenting only the rare ones makes the
augmentation itself a cue for those classes.
