# C3 results: the offset c derived from the Gaussian identification model (job 45549, n1, 37 s, 2026-12-08)

Preregistration: `docs/PREREGISTRATION_C3.md`, md5 `5ed6eee1c793a8caecc3fc3230b8c0d3`, frozen before any model
prediction was computed.

**Equation.**
- V(N) = E[(1 − p(t, D))^(N−1)].
- log N_c^model solves V = 0.5.
- c^model = log N_c^model − I.
- The spectrum comes from development speakers. There is no free parameter.

**Validation before the run.** On model-generated speakers, the equation matched the real attack code to within
about 0.03 in success rate.

## Primary verdict: PASS (WavLM, C1 + C2 pooled, 107 cells)

| Rule | Required | Result |
|---|---|---|
| Cells | ≥ 20 | 107 |
| MAE(M, derived) | ≤ 0.30 | **0.196** |
| vs K (I + 0.8206) | MAE(M) ≤ MAE(K) + 0.05 | 0.196 ≤ 0.186 + 0.05 |
| vs B0 | lower; CI excludes 0 | 0.530; CI of the gap [0.269, 0.398] |
| Correlation, model vs observed | (descriptive) | 0.936 |

## Secondary analyses

| Set | n | MAE derived | MAE I + 0.82 | MAE B0 | Mean c model | Mean c observed | r |
|---|---|---|---|---|---|---|---|
| C1 (test-clean), WavLM | 56 | **0.088** | 0.134 | 0.504 | 0.701 | 0.766 | 0.991 |
| C2 (test-other), WavLM | 51 | 0.315 | 0.242 | 0.558 | 0.719 | 1.031 | 0.955 |
| C1 + C2, log-mel | 14 | **0.222** | 0.391 | 0.447 | 0.996 | 1.211 | 0.923 |

**S4 decomposition** of c^model (WavLM, mean): log ln 2 = **−0.367**, (−log p̃ − I) = **+0.904**, remainder
= **+0.172**.

## Reading (post hoc, labelled)

- **The offset is explained.** It is not a free constant: it follows from finite-population identification under
  the theory's own Gaussian model.
- **The main term:** a single impostor beats the true speaker with typical probability about e^{−(I+0.9)}, smaller
  than e^{−I}.
- **The threshold term:** the 50 % threshold contributes log ln 2.
- **Clean speech:** the derived rule is nearly exact (MAE 0.09, r = 0.99), better than the calibrated constant.
- **Harder speech (test-other):** the model under-predicts identifiability by about 0.3 nats. On C2 alone the derived
  MAE (0.315) is just above 0.30 (secondary; the verdict is unchanged). Likely causes: non-Gaussian or mismatched
  speaker spectra in noisier speech.
