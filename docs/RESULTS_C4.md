# C4 results: nonlinear content-preserving anonymisers (job 45569, n1, 2026-12-08)

Preregistration: `docs/PREREGISTRATION_C4.md`, md5 `6e7b13f7c7d0df268894c084dd01f6d3`. Data: the C1 features
(dev-clean → test-clean) and the C2 features (dev-other → test-other).

## Constraint checks (S4)

- Largest ‖Dm‖ = 0.982: the mechanisms never amplify.
- Largest ‖Dm − I‖/δ = 0.99999: content is kept within δ.
- Largest weight spectral norm = 1.0000.

## Preregistered verdicts

| Test | Result | Verdict |
|---|---|---|
| C4-P1, WavLM: in-class cells below floor − 0.30 | 0 of 214 bracketed cells | raw PASS |
| C4-P2, control decoder below the δ = 0 floor − 0.30 | 1 of 37 cells (needs ≥ 50 %); mean margin +0.18 | **FAIL** |
| **C4-P1, as decided** | P2 failed, so the test's sensitivity is not shown | **UNINFORMATIVE** |
| S1, log-mel | 0 usable cells (all censored) | UNINFORMATIVE |

## Secondary analyses

**Mean margin (observed − floor):**

| Group | Mean margin |
|---|---|
| NL-T (trained) | +0.312 (n = 107) |
| NL-R (random) | +0.328 (n = 107) |
| δ = 0.1 | +0.263 |
| δ = 0.2 | +0.296 |
| δ = 0.4 | +0.398 |

## Reading (post hoc, labelled)

- **Every in-class nonlinear mechanism stayed above the floor,** including those trained adversarially. The
  prediction was not contradicted.
- **The control was too weak to break the floor,** so the preregistered verdict is UNINFORMATIVE. Likely cause: the
  ridge decoder is fitted on only 39 development speaker means in 744 non-content dimensions. It overfits and does
  not transfer to new speakers.
- **Adversarial training brought no gain** (NL-T ≈ NL-R). This is consistent with near-invertibility of
  δ-content-preserving, non-amplifying maps.
- **Next: C4b**, a new preregistration with a stronger control, decoder fitted on utterances and/or more speakers
  (train-clean-100).
