"""A1: does the theory predict identifiability of anonymised AUDIO? (docs/PREREGISTRATION_A1.md)

Pipeline: WavLM-Large layer 6 (kNN-VC) -> linear mechanism in whitened space -> prematched HiFi-GAN -> 16 kHz audio
-> ECAPA embeddings (attack) and wav2vec2 transcripts (WER). The prediction uses development geometry only.
Models are read from local folders: $CT_KNNVC (knn-vc source + WavLM-Large.pt + prematch_g_02500000.pt) and
$GC_ASSETS (spkrec-ecapa-voxceleb, wav2vec2-base-960h). Nothing is downloaded.
"""
from __future__ import annotations

import csv
import json
import math
import re
import sys
import tempfile
import time
from pathlib import Path

import numpy as np

from . import analysis as A
from . import offset as O
from .features import SR, list_utterances, speaker_key

N_UTT, SEED = 28, 20261213
KS, QS, CS = [16, 24], [4, 12, 38], [0.0, 1.0]
NPOP = [2, 3, 4, 6, 8, 12, 16, 24, 32, 39]
FIXED_C = 0.8206441390031702
MAE_MAX, R_MIN, MIN_CELLS = 0.50, 0.70, 12
LAYER = 6


# ------------------------------------------------------------------------------------------------------ models
class KnnVC:
    def __init__(self, knnvc_dir: Path, device: str):
        import torch
        src = next(knnvc_dir.glob("src/knn-vc-*"))
        sys.path.insert(0, str(src))
        from hifigan.models import Generator
        from hifigan.utils import AttrDict
        from wavlm.WavLM import WavLM, WavLMConfig
        ck = torch.load(knnvc_dir / "WavLM-Large.pt", map_location="cpu")
        self.wavlm = WavLM(WavLMConfig(ck["cfg"]))
        self.wavlm.load_state_dict(ck["model"])
        self.wavlm.to(device).eval()
        h = AttrDict(json.loads((src / "hifigan" / "config_v1_wavlm.json").read_text()))
        self.gen = Generator(h)
        self.gen.load_state_dict(torch.load(knnvc_dir / "prematch_g_02500000.pt", map_location="cpu")["generator"])
        self.gen.eval()
        self.gen.remove_weight_norm()
        self.gen.to(device)
        self.torch, self.device = torch, device

    def feats(self, wave: np.ndarray) -> np.ndarray:
        torch = self.torch
        with torch.inference_mode():
            x = torch.from_numpy(wave.astype(np.float32))[None].to(self.device)
            _, layers = self.wavlm.extract_features(x, output_layer=self.wavlm.cfg.encoder_layers, ret_layer_results=True)[0]
            return layers[LAYER][0].transpose(0, 1)[0].double().cpu().numpy()

    def vocode(self, X: np.ndarray) -> np.ndarray:
        torch = self.torch
        with torch.inference_mode():
            y = self.gen(torch.as_tensor(X, dtype=torch.float32)[None].to(self.device))
        return y.squeeze().float().cpu().numpy()


class W2V:
    """wav2vec2-base-960h: greedy CTC frame labels (content) and transcripts (WER)."""

    def __init__(self, assets: Path, device: str):
        import torch
        from transformers import Wav2Vec2ForCTC, Wav2Vec2Processor
        d = assets / "wav2vec2-base-960h"
        self.proc = Wav2Vec2Processor.from_pretrained(str(d), local_files_only=True)
        self.model = Wav2Vec2ForCTC.from_pretrained(str(d), local_files_only=True).to(device).eval()
        self.blank = int(self.proc.tokenizer.pad_token_id)
        self.n_labels = int(self.model.config.vocab_size)
        self.torch, self.device = torch, device

    def ids(self, wave):
        with self.torch.no_grad():
            x = self.proc(wave, sampling_rate=SR, return_tensors="pt").input_values.to(self.device)
            return self.model(x).logits.argmax(-1)[0].cpu().numpy()

    def text(self, wave) -> str:
        return self.proc.batch_decode(self.ids(wave)[None])[0]


class ECAPA:
    def __init__(self, assets: Path, device: str):
        import torch
        import torchaudio  # noqa: F401  (import before speechbrain)
        try:
            from speechbrain.inference.speaker import EncoderClassifier
        except ImportError:
            from speechbrain.pretrained import EncoderClassifier
        d = assets / "spkrec-ecapa-voxceleb"
        kw = dict(source=str(d), savedir=tempfile.mkdtemp(prefix="ecapa_"), overrides={"pretrained_path": str(d)},
                  run_opts={"device": device})
        try:
            from speechbrain.utils.fetching import LocalStrategy
            self.model = EncoderClassifier.from_hparams(local_strategy=LocalStrategy.COPY, **kw)
        except (ImportError, TypeError):
            self.model = EncoderClassifier.from_hparams(**kw)
        self.torch, self.device = torch, device

    def __call__(self, wave: np.ndarray) -> np.ndarray:
        with self.torch.no_grad():
            e = self.model.encode_batch(self.torch.as_tensor(wave, dtype=self.torch.float32)[None].to(self.device))
        return e.squeeze().double().cpu().numpy()


# ------------------------------------------------------------------------------------------------------ text
def _norm(t: str) -> list[str]:
    return re.sub(r"[^A-Z' ]", " ", t.upper()).split()


def word_errors(ref: str, hyp: str) -> tuple[int, int]:
    r, h = _norm(ref), _norm(hyp)
    d = list(range(len(h) + 1))
    for i in range(1, len(r) + 1):
        prev, d[0] = d[0], i
        for j in range(1, len(h) + 1):
            cur = min(d[j] + 1, d[j - 1] + 1, prev + (r[i - 1] != h[j - 1]))
            prev, d[j] = d[j], cur
    return d[len(h)], len(r)


def transcripts(files: list[Path]) -> dict[str, str]:
    out = {}
    for d in {f.parent for f in files}:
        for tf in d.glob("*.trans.txt"):
            for line in tf.read_text(encoding="utf-8").splitlines():
                k, _, v = line.partition(" ")
                out[k] = v
    return out


# ------------------------------------------------------------------------------------------------------ geometry
def mechanisms(ks=KS, qs=QS, cs=CS):
    m = [{"name": "identity", "fam": "control", "k": 0, "q": 0, "c": 0.0}]
    for k in ks:
        for c in cs:
            m.append({"name": f"F1_k{k}_c{c:g}", "fam": "F1", "k": k, "q": 0, "c": c})
    for q in qs:
        for c in cs:
            m.append({"name": f"F2_q{q}_c{c:g}", "fam": "F2", "k": 0, "q": q, "c": c})
    return m


def kept_basis(mech, B, A_):
    """Orthonormal basis (d x r) of the subspace the mechanism keeps."""
    if mech["fam"] == "F1":
        return B[:, :mech["k"]]
    if mech["fam"] == "F2":
        Aq = A_[:, :mech["q"]]
        w, V = np.linalg.eigh(np.eye(Aq.shape[0]) - Aq @ Aq.T)
        return V[:, w > 0.5]
    return None


def apply_mech(Z: np.ndarray, mech, Q, eps):
    """Frames Z (T x d, whitened) -> mechanism output (T x d, whitened). eps: noise in kept coordinates (r,)."""
    if mech["fam"] == "control":
        return Z
    return (Z @ Q + eps[None, :]) @ Q.T


def run(root: Path, out: Path, knnvc_dir: Path, assets: Path, device: str = "cpu", smoke: bool = False,
        log=print) -> dict:
    out.mkdir(parents=True, exist_ok=True)
    if (out / "results.json").exists():
        raise FileExistsError(f"{out / 'results.json'} exists")
    t0 = time.time()
    if smoke:
        spk_d, spk_e, ss_d, ss_e = "dev-clean", "dev-clean", slice(0, 4), slice(4, 8)
        mechs = [m for m in mechanisms() if m["name"] in ("identity", "F1_k16_c0", "F2_q4_c1")]
        ns, npop, R = [1, 4], [2, 3, 4], 20
    else:
        spk_d, spk_e, ss_d, ss_e = "dev-clean", "test-clean", None, None
        mechs, ns, npop, R = mechanisms(), A.NS, NPOP, A.R_POP
    U = {"dev": list_utterances(root, spk_d, N_UTT, N_UTT, ss_d, log, seed=SEED),
         "eval": list_utterances(root, spk_e, N_UTT, N_UTT, ss_e, log, seed=SEED)}
    if set(U["dev"]) & set(U["eval"]):
        raise RuntimeError("development and evaluation speakers overlap")
    import soundfile as sf
    kv, w2v, ec = KnnVC(knnvc_dir, device), W2V(assets, device), ECAPA(assets, device)
    log(f"ct A1: models loaded ({time.time() - t0:.0f} s); dev {len(U['dev'])} spk, eval {len(U['eval'])} spk")

    # pass 1: development frames -> whitening, content LDA, speaker scatter
    cache = out / "cache"
    cache.mkdir(exist_ok=True)
    d = 1024
    s1, s2, n = np.zeros(d), np.zeros((d, d)), 0
    cs_, cn = np.zeros((w2v.n_labels, d)), np.zeros(w2v.n_labels)
    dev_items = [(s, f) for s in sorted(U["dev"], key=speaker_key) for f in U["dev"][s]]
    for i, (s, f) in enumerate(dev_items):
        w, _ = sf.read(str(f), dtype="float32")
        X = kv.feats(w)
        lab = w2v.ids(w)
        T = min(len(X), len(lab))
        X, lab = X[:T], lab[:T]
        np.save(cache / f"{f.stem}.npy", X.astype(np.float32))
        s1 += X.sum(0); s2 += X.T @ X; n += T
        nb = lab != w2v.blank
        np.add.at(cs_, lab[nb], X[nb])
        cn += np.bincount(lab[nb], minlength=w2v.n_labels)
        if (i + 1) % 200 == 0:
            log(f"ct A1: pass 1 {i + 1}/{len(dev_items)} ({time.time() - t0:.0f} s)")
    geo = A.geometry({"wavlm_n": n, "wavlm_s1": s1, "wavlm_s2": s2, "wavlm_cs": cs_, "wavlm_cn": cn}, "wavlm",
                     kmax=max(KS))
    mu, W, B = geo["mu"], geo["W"], geo["B"]
    Cs = np.linalg.inv(W)
    Zbar = np.stack([((np.load(cache / f"{f.stem}.npy").astype(np.float64) - mu) @ W).mean(0) for _, f in dev_items])
    sd = np.array([s for s, _ in dev_items])
    G = np.stack([Zbar[sd == s].mean(0) for s in np.unique(sd)])
    G = G - G.mean(0)
    w, V = np.linalg.eigh(G.T @ G / len(G))
    A_ = V[:, np.argsort(w)[::-1][:max(QS)]]
    Qs, tau = {}, {}
    for m in mechs:
        Q = kept_basis(m, B, A_)
        Qs[m["name"]] = Q
        if Q is not None:
            _, Vw = A.manova(Zbar @ Q, sd)
            tau[m["name"]] = math.sqrt(m["c"] * float(np.trace(Vw) / Q.shape[1]))
    log(f"ct A1: geometry fitted ({time.time() - t0:.0f} s)")

    # pass 2: anonymise, vocode, embed (dev + eval), transcribe (eval)
    emb = {m["name"]: {"dev": [], "eval": []} for m in mechs}
    dev_means = {m["name"]: [] for m in mechs}
    werr = {m["name"]: [0, 0] for m in mechs}
    spk = {"dev": [], "eval": []}
    ex_dir = out / "examples"
    ex_dir.mkdir(exist_ok=True)
    for split in ("dev", "eval"):
        items = [(s, f) for s in sorted(U[split], key=speaker_key) for f in U[split][s]]
        trans = transcripts([f for _, f in items]) if split == "eval" else {}
        for ui, (s, f) in enumerate(items):
            if split == "dev":
                X = np.load(cache / f"{f.stem}.npy").astype(np.float64)
            else:
                w, _ = sf.read(str(f), dtype="float32")
                X = kv.feats(w)
            Z = (X - mu) @ W
            spk[split].append(s)
            for mi, m in enumerate(mechs):
                Q = Qs[m["name"]]
                if Q is None:
                    eps = None
                else:
                    rng = np.random.default_rng([SEED, ui, mi, 0 if split == "dev" else 1])
                    eps = tau[m["name"]] * rng.standard_normal(Q.shape[1])
                Zp = apply_mech(Z, m, Q, eps)
                if split == "dev" and Q is not None:
                    dev_means[m["name"]].append(Zp.mean(0) @ Q)
                y = kv.vocode(mu + Zp @ Cs)
                emb[m["name"]][split].append(ec(y))
                if split == "eval":
                    e_, nw = word_errors(trans.get(f.stem, ""), w2v.text(y))
                    werr[m["name"]][0] += e_; werr[m["name"]][1] += nw
                    if ui < 2:
                        sf.write(str(ex_dir / f"{m['name']}_{f.stem}.wav"), y, SR)
            if (ui + 1) % 100 == 0:
                log(f"ct A1: pass 2 {split} {ui + 1}/{len(items)} ({time.time() - t0:.0f} s)")
    import shutil
    shutil.rmtree(cache, ignore_errors=True)

    # prediction and attack
    rng = np.random.default_rng(SEED + 1)
    sd, se = np.array(spk["dev"]), np.array(spk["eval"])
    npop_e = [N for N in npop if N <= len(np.unique(se))]
    cells, summary = [], {}
    for m in mechs:
        Ed, Ee = np.array(emb[m["name"]]["dev"]), np.array(emb[m["name"]]["eval"])
        Bm_e, Vw_e = A.manova(Ed, sd)
        Tm = A._inv_sqrt(A._shrunk(Vw_e))
        obs = A.curves(Ee, se, Tm, 0.0, ns, npop_e, R, rng)
        summary[m["name"]] = {"wer": werr[m["name"]][0] / max(werr[m["name"]][1], 1), "fam": m["fam"]}
        if Qs[m["name"]] is None:
            summary[m["name"]]["observed"] = {n_: A.transition(obs[n_], npop_e) for n_ in ns}
            continue
        Bm, Vw = A.manova(np.array(dev_means[m["name"]]), sd)
        lam = A.spectrum(Bm, Vw, 0.0)
        for n_ in ns:
            I = A.predicted_I(lam, n_)
            V, _ = O.model_curve(lam, n_, npop_e, rng)
            pst, plnc = A.transition(V, npop_e)
            ost, olnc = A.transition(obs[n_], npop_e)
            cells.append({"mech": m["name"], "fam": m["fam"], "n": n_, "I": I, "pred_status": pst, "pred_logNc": plnc,
                          "calib_logNc": I + FIXED_C, "obs_status": ost, "obs_logNc": olnc,
                          "wer": summary[m["name"]]["wer"]})
        log(f"ct A1: {m['name']}: WER {summary[m['name']]['wer']:.3f}, lam_max {lam.max():.3f} ({time.time() - t0:.0f} s)")

    def verdict(key):
        sel = [c for c in cells if c["obs_status"] == "bracketed" and (key == "calib_logNc" or c["pred_status"] == "bracketed")]
        if len(sel) < MIN_CELLS:
            return {"verdict": "UNINFORMATIVE", "n_cells": len(sel)}
        p = np.array([c[key] for c in sel]); o = np.array([c["obs_logNc"] for c in sel])
        mae, r = float(np.mean(np.abs(p - o))), float(np.corrcoef(p, o)[0, 1])
        return {"verdict": "PASS" if (mae <= MAE_MAX and r >= R_MIN) else "FAIL", "n_cells": len(sel), "MAE": mae,
                "r": r, "share_obs_above_pred": float(np.mean(o > p))}
    res = {"preregistration": "docs/PREREGISTRATION_A1.md", "smoke": smoke, "A1_P1_derived": verdict("pred_logNc"),
           "A1_P2_calibrated": verdict("calib_logNc"), "mechanisms": summary,
           "n_speakers": {"dev": int(len(np.unique(sd))), "eval": int(len(np.unique(se)))},
           "seconds": round(time.time() - t0, 1)}
    res["decision"] = {"A1_P1_derived": res["A1_P1_derived"]["verdict"],
                       "A1_P2_calibrated": res["A1_P2_calibrated"]["verdict"]}
    if cells:
        with open(out / "cells.csv", "w", newline="", encoding="utf-8") as fh:
            wr = csv.DictWriter(fh, fieldnames=list(cells[0]), lineterminator="\n")
            wr.writeheader(); wr.writerows(cells)
    (out / "results.json").write_text(json.dumps(res, indent=2, default=float), encoding="utf-8")
    log(f"ct A1 decision: {res['decision']}")
    return res
