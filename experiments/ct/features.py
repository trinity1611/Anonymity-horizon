"""C1 feature extraction (docs/PREREGISTRATION_C1.md): WavLM Base+ layer 6, 80-band log-mel, CTC character labels.

For every eligible utterance it stores the MEAN raw frame of each representation. For the development set it also
stores sufficient statistics for whitening and character LDA (sum, outer-product sum and count of all frames;
per-character sums and counts of non-blank frames), so no frame matrix has to be kept.
Models are read from $GC_ASSETS only (offline).
"""
from __future__ import annotations

import os
import time
from pathlib import Path

import numpy as np

SR, N_FFT, HOP, N_MELS = 16000, 400, 320, 80
LAYER = 6
MIN_DUR, MAX_DUR, MAX_UTT, MIN_UTT = 3.0, 20.0, 60, 28
SEED = 20261205
REPS = ("wavlm", "logmel")


def speaker_key(s: str):
    """Numeric IDs (LibriSpeech '1272') sort as numbers, others (VCTK 'p225') as text, numbers first."""
    return (0, int(s), "") if s.isdigit() else (1, 0, s)


HALF_SEED = 20261208


def half_split(spks: list[str], half: str) -> list[str]:
    """C2 split: sort eligible speakers by ID, permute with seed 20261208, first half (rounded down) = development."""
    order = sorted(spks, key=speaker_key)
    perm = [order[i] for i in np.random.default_rng(HALF_SEED).permutation(len(order))]
    m = len(perm) // 2
    return perm[:m] if half == "dev" else perm[m:]


def list_utterances(root: Path, subset: str, max_utt: int = MAX_UTT, min_utt: int = MIN_UTT,
                    speakers: slice | None = None, log=print, seed: int = SEED) -> dict[str, list[Path]]:
    import soundfile as sf
    base = Path(root) / "LibriSpeech" / subset
    if not base.is_dir():
        raise FileNotFoundError(f"{base} not found")
    rng = np.random.default_rng(seed)
    spks = sorted((p.name for p in base.iterdir() if p.is_dir()), key=speaker_key)
    if speakers is not None:
        spks = spks[speakers]
    out, dropped = {}, []
    for spk in spks:
        ok = []
        for f in sorted(base.glob(f"{spk}/*/*.flac")):
            info = sf.info(str(f))
            if MIN_DUR <= info.frames / info.samplerate <= MAX_DUR:
                ok.append(f)
        if len(ok) > max_utt:
            ok = [ok[i] for i in sorted(rng.choice(len(ok), max_utt, replace=False))]
        if len(ok) < min_utt:
            dropped.append((spk, len(ok)))
            continue
        out[spk] = ok
    log(f"ct: {subset}: {len(out)} speakers kept, dropped (too few utterances): {dropped}")
    return out


# ---------------------------------------------------------------------------------------------------- log-mel
def _mel_fb() -> np.ndarray:
    mel = lambda f: 2595.0 * np.log10(1.0 + f / 700.0)  # noqa: E731
    inv = lambda m: 700.0 * (10 ** (m / 2595.0) - 1.0)  # noqa: E731
    pts = inv(np.linspace(mel(20.0), mel(SR / 2), N_MELS + 2))
    freqs = np.linspace(0, SR / 2, N_FFT // 2 + 1)
    fb = np.zeros((N_MELS, len(freqs)))
    for i in range(N_MELS):
        lo, c, hi = pts[i], pts[i + 1], pts[i + 2]
        fb[i] = np.clip(np.minimum((freqs - lo) / (c - lo), (hi - freqs) / (hi - c)), 0, None)
    return fb


_FB = _mel_fb()


def logmel(w: np.ndarray) -> np.ndarray:
    """(T, 80) log-mel; frame t covers samples [320t, 320t + 400); unit-RMS input."""
    w = w / max(float(np.sqrt(np.mean(w ** 2))), 1e-8)
    if len(w) < N_FFT:
        return np.zeros((0, N_MELS))
    T = 1 + (len(w) - N_FFT) // HOP
    idx = np.arange(N_FFT)[None, :] + HOP * np.arange(T)[:, None]
    spec = np.abs(np.fft.rfft(w[idx] * np.hanning(N_FFT + 1)[:-1], axis=1)) ** 2
    return np.log(spec @ _FB.T + 1e-6)


# --------------------------------------------------------------------------------------------------- networks
class Extractor:
    def __init__(self, assets: Path, device: str = "cpu"):
        import torch
        from transformers import AutoFeatureExtractor, Wav2Vec2ForCTC, Wav2Vec2Processor, WavLMForXVector
        wl, w2 = assets / "wavlm-base-plus-sv", assets / "wav2vec2-base-960h"
        for p in (wl, w2):
            if not p.is_dir():
                raise FileNotFoundError(f"model folder not found: {p}")
        self.torch, self.device = torch, device
        self.fe = AutoFeatureExtractor.from_pretrained(str(wl), local_files_only=True)
        self.wavlm = WavLMForXVector.from_pretrained(str(wl), local_files_only=True).wavlm.to(device).eval()
        self.proc = Wav2Vec2Processor.from_pretrained(str(w2), local_files_only=True)
        self.ctc = Wav2Vec2ForCTC.from_pretrained(str(w2), local_files_only=True).to(device).eval()
        self.blank = int(self.proc.tokenizer.pad_token_id)
        self.n_labels = int(self.ctc.config.vocab_size)

    def __call__(self, wave: np.ndarray):
        torch = self.torch
        with torch.no_grad():
            x = self.fe(wave, sampling_rate=SR, return_tensors="pt").input_values.to(self.device)
            h = self.wavlm(x, output_hidden_states=True).hidden_states[LAYER][0].float().cpu().numpy()
            y = self.proc(wave, sampling_rate=SR, return_tensors="pt").input_values.to(self.device)
            lab = self.ctc(y).logits.argmax(-1)[0].cpu().numpy()
        lm = logmel(wave)
        T = min(len(h), len(lab), len(lm))
        return {"wavlm": h[:T].astype(np.float64), "logmel": lm[:T]}, lab[:T].astype(np.int64)


def extract(root: Path, subset: str, out: Path, assets: Path, device: str, with_stats: bool,
            max_utt: int = MAX_UTT, min_utt: int = MIN_UTT, speakers: slice | None = None, half: str | None = None,
            log=print) -> dict:
    import soundfile as sf
    utts = list_utterances(root, subset, max_utt, min_utt, speakers, log)
    if half is not None:
        keep = set(half_split(list(utts), half))
        utts = {s: v for s, v in utts.items() if s in keep}
        log(f"ct: {subset}: half '{half}': {len(utts)} speakers: {sorted(utts, key=speaker_key)}")
    ex = Extractor(assets, device)
    dims = {"wavlm": 768, "logmel": N_MELS}
    means = {r: [] for r in REPS}
    spk_of, ids = [], []
    st = {r: {"s1": np.zeros(d), "s2": np.zeros((d, d)), "n": 0, "cs": np.zeros((ex.n_labels, d)),
              "cn": np.zeros(ex.n_labels)} for r, d in dims.items()}
    total, t0, done = sum(len(v) for v in utts.values()), time.time(), 0
    for spk, files in utts.items():
        for f in files:
            w, sr = sf.read(str(f), dtype="float32")
            if sr != SR:
                raise ValueError(f"{f}: sample rate {sr}")
            feats, lab = ex(w)
            if len(lab) == 0:
                continue
            for r in REPS:
                X = feats[r]
                means[r].append(X.mean(0))
                if with_stats:
                    s = st[r]
                    s["s1"] += X.sum(0); s["s2"] += X.T @ X; s["n"] += len(X)
                    nb = lab != ex.blank
                    np.add.at(s["cs"], lab[nb], X[nb])
                    s["cn"] += np.bincount(lab[nb], minlength=ex.n_labels)
            spk_of.append(spk)
            ids.append(f.stem)
            done += 1
            if done % 200 == 0:
                log(f"ct: {subset}: {done}/{total} utterances ({time.time() - t0:.0f} s)")
    arrays = {"speaker": np.array(spk_of), "utt": np.array(ids), "blank": np.array(ex.blank)}
    for r in REPS:
        arrays[f"{r}_mean"] = np.vstack(means[r])
        if with_stats:
            for k, v in st[r].items():
                arrays[f"{r}_{k}"] = np.asarray(v)
    out.parent.mkdir(parents=True, exist_ok=True)
    np.savez_compressed(out, **arrays)
    log(f"ct: {subset}: wrote {out} ({done} utterances, {len(utts)} speakers, {time.time() - t0:.0f} s)")
    return {"subset": subset, "utterances": done, "speakers": len(utts)}
