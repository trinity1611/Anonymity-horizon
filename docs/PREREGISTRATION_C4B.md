# Preregistration C4b: C4 with a control that can break the floor (2026-12-08)

Written **before** any C4b feature was extracted or any C4b mechanism was attacked.

**Why C4b.** C4 (`docs/RESULTS_C4.md`) was UNINFORMATIVE. All 214 in-class cells stayed above the floor, but the
amplifying control broke the floor in only 1 of 37 cells, so the test's sensitivity was not shown. The control's
decoder was fitted on 39 development speaker means in about 744 non-content dimensions and did not transfer.

C4b changes **only the control**. Everything else is identical to `docs/PREREGISTRATION_C4.md`: data, geometry,
grid, in-class mechanisms, seeds, attack, floor, tolerances, P1 and P2 rules, and secondaries.

## The new control O2 (fixed)

**Decoder training speakers.** LibriSpeech **train-clean-100**:
- archive `/data/mh/voice-anon/train-clean-100.tar.gz`, already on the cluster, read only;
- all 251 speakers;
- at most 15 utterances per speaker (durations 3–20 s, seeded draw with seed 20261205), and speakers with fewer
  than 10 excluded;
- disjoint from every development and evaluation speaker of C1 and C2.

Features: WavLM layer 6 and log-mel utterance means, the same extractor as C1.

**Per dataset and representation:**
- Use that dataset's development geometry (whitening and B_k) to map the training utterances to z.
- The non-content part is p = z − B_k B_kᵀ z.
- A_q = the top q = 30 speaker-LDA directions of p (between-speaker scatter of the training speakers).
- s = A_qᵀ p.
- R (k × q) is a ridge regression of the training speakers' mean y = B_kᵀ z on their mean s, with ridge
  α = 0.1 · tr(S̄ᵀS̄)/q on centred means.
- **The mechanism:** O2(z) = B_kᵀ z − R (A_qᵀ p(z) − s̄), with s̄ the mean of s over training speakers.
- It keeps content exactly (∂O2/∂z_B = I), but ‖DO2‖ > 1: out of class.
- Release noise and attack are as for the other mechanisms.

## Decision rules (unchanged from C4)

- **P1:** PASS if there are at least 20 in-class bracketed cells (WavLM, both datasets) and at most 5 % have
  observed log N_c < floor − 0.30.
- **P2:** PASS if at least 50 % of O2's bracketed cells (WavLM) have observed log N_c < the δ = 0 projection
  floor − 0.30.
- **P1 is reported as UNINFORMATIVE if P2 fails.**

Secondaries S1–S4 as in C4. In addition, **S5** reports the old control O (the C4 decoder) side by side with O2.

## Honest limits added

- wav2vec2-base-960h and WavLM have seen train-clean-100 in training. The training speakers are used **only** to fit
  the control's decoder, never for evaluation.
- If O2 still cannot break the floor, the likely reading is that the non-content directions carry too little
  cross-speaker information to cancel the content-subspace speaker part. That would itself be informative, and it
  is reported, but P1 stays UNINFORMATIVE.
