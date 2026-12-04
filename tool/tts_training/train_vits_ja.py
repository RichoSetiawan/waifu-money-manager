"""Japanese multi-speaker VITS for AegisLedger: prepare -> train -> export.

Built on the original VITS (Jaehyeon Kim, MIT license,
https://github.com/jaywalnut310/vits), used unchanged at a pinned commit.
The training loop is our own so it runs the same on CPU (smoke test) and on
Kaggle 2x T4 (torchrun, DDP, fp16). The export produces the exact format
sherpa-onnx loads (the app's TTS runtime); text goes through ja_text.py.

  python train_vits_ja.py prepare --raw /kaggle/input/<dataset>/Dataset
  torchrun --nproc_per_node=2 train_vits_ja.py train [--pretrained pretrained_vctk.pth]
  python train_vits_ja.py export

Everything lives under --work (default /kaggle/working/aegis_vits).
"""

from __future__ import annotations

import argparse
import json
import math
import os
import random
import re
import subprocess
import sys
import time
import types
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import ja_text  # noqa: E402

VITS_REPO = "https://github.com/jaywalnut310/vits.git"
VITS_COMMIT = "2e561ba58618d021b5b8323d3765880f7e0ecfdb"

# ------------------------------------------------------------------ config

# Speakers = the roles your friend read. Folder names are matched to these
# (case and punctuation ignored). The order fixes the speaker ids in the
# model: append new roles at the end, never reorder after training starts.
SPEAKERS = [
    "Kiana", "anis", "rapi", "marian", "bronya",
    "elysia", "firefly", "andersen", "topaz", "Azusa",
    "Mika", "Saori", "Wakamo", "Hoshino", "Yuuka",
]
# Extra folder names that belong to a speaker above (e.g. {"rio": "Yuuka"}
# only if that really is the same voice). Unmatched folders are skipped.
ALIASES: dict[str, str] = {}

SAMPLE_RATE = 22050
MIN_SEC, MAX_SEC = 0.6, 11.0

HPS = {
    "train": {
        "learning_rate": 2e-4, "betas": [0.8, 0.99], "eps": 1e-9,
        "batch_size": 16,            # per GPU (T4 16 GB, fp16)
        "lr_decay": 0.999875, "segment_size": 8192,
        "c_mel": 45.0, "c_kl": 1.0, "fp16": True,
        "log_every": 100, "sample_every": 2000, "save_every": 2000,
        "keep_checkpoints": 2,
    },
    "data": {
        "sampling_rate": SAMPLE_RATE, "filter_length": 1024, "hop_length": 256,
        "win_length": 1024, "n_mel_channels": 80, "mel_fmin": 0.0, "mel_fmax": None,
    },
    "model": {  # VITS base (same shapes as the public VCTK checkpoint)
        "inter_channels": 192, "hidden_channels": 192, "filter_channels": 768,
        "n_heads": 2, "n_layers": 6, "kernel_size": 3, "p_dropout": 0.1,
        "resblock": "1", "resblock_kernel_sizes": [3, 7, 11],
        "resblock_dilation_sizes": [[1, 3, 5], [1, 3, 5], [1, 3, 5]],
        "upsample_rates": [8, 8, 2, 2], "upsample_initial_channel": 512,
        "upsample_kernel_sizes": [16, 16, 4, 4], "n_layers_q": 3,
        "use_spectral_norm": False, "gin_channels": 256,
    },
}


def paths(work: Path) -> types.SimpleNamespace:
    return types.SimpleNamespace(
        work=work,
        wavs=work / "wavs",
        filelist=work / "filelist.txt",
        val_list=work / "val.txt",
        speakers=work / "speakers.json",
        ckpt=work / "checkpoints",
        samples=work / "samples",
        export=work / "export",
        vits=work / "vits_src",
    )


def normalize_name(s: str) -> str:
    return re.sub(r"[^a-z0-9]", "", s.strip().lower())


# ----------------------------------------------------------------- prepare

def parse_voice_text(txt_path: Path) -> dict[str, str]:
    """`file|text`, `file<TAB>text` or `file: text` lines -> {stem: text}."""
    mapping = {}
    for line in txt_path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = line.strip()
        if not line:
            continue
        key = text = None
        for sep in ("|", "\t"):
            if sep in line:
                parts = [p.strip() for p in line.split(sep)]
                if len(parts) >= 2:
                    key, text = Path(parts[0]).stem, parts[-1]
                break
        else:
            m = re.match(r"^([^\s:|]+)\s*[:\-]\s*(.+)$", line)
            if m:
                key, text = Path(m.group(1).strip()).stem, m.group(2).strip()
        if key and text:
            mapping[key] = text
    return mapping


def load_audio(path: Path) -> np.ndarray:
    """Mono float32 at SAMPLE_RATE (soundfile, else ffmpeg)."""
    try:
        import soundfile as sf
        from scipy.signal import resample_poly

        wav, sr = sf.read(str(path), dtype="float32", always_2d=True)
        wav = wav.mean(axis=1)
        if sr != SAMPLE_RATE:
            g = math.gcd(sr, SAMPLE_RATE)
            wav = resample_poly(wav, SAMPLE_RATE // g, sr // g).astype(np.float32)
        return wav
    except Exception:
        out = subprocess.run(
            ["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "1", "-ar", str(SAMPLE_RATE), "-"],
            check=True, capture_output=True).stdout
        return np.frombuffer(out, dtype=np.float32).copy()


def trim_and_normalize(wav: np.ndarray) -> np.ndarray:
    """Cut leading/trailing silence (-40 dB, 60 ms margin); RMS -20 dBFS,
    peaks below 0.95."""
    frame = int(0.02 * SAMPLE_RATE)
    if len(wav) > frame * 3:
        n = len(wav) // frame
        rms = np.sqrt((wav[: n * frame].reshape(n, frame) ** 2).mean(axis=1) + 1e-12)
        voiced = np.where(20 * np.log10(rms / (rms.max() + 1e-12) + 1e-12) > -40)[0]
        if len(voiced):
            margin = 3
            a = max(0, (voiced[0] - margin) * frame)
            b = min(len(wav), (voiced[-1] + 1 + margin) * frame)
            wav = wav[a:b]
    rms = math.sqrt(float((wav ** 2).mean()) + 1e-12)
    wav = wav * (10 ** (-20 / 20) / rms)
    peak = float(np.abs(wav).max()) + 1e-9
    if peak > 0.95:
        wav = wav * (0.95 / peak)
    return wav.astype(np.float32)


def prepare(args) -> None:
    import soundfile as sf

    P = paths(Path(args.work))
    P.wavs.mkdir(parents=True, exist_ok=True)
    raw = Path(args.raw)
    assert raw.exists(), f"dataset not found: {raw}"
    alias_to_id = {normalize_name(n): i for i, n in enumerate(SPEAKERS)}
    for a, target in ALIASES.items():
        alias_to_id[normalize_name(a)] = SPEAKERS.index(target)

    rows, skipped_folders, missing, too_short, too_long, bad_text = [], set(), 0, 0, 0, 0
    per_speaker = [0.0] * len(SPEAKERS)
    for txt in sorted(raw.rglob("voice_text.txt")):
        folder = txt.parent
        sid = next((alias_to_id[normalize_name(p)] for p in reversed(folder.relative_to(raw).parts)
                    if normalize_name(p) in alias_to_id), None)
        if sid is None:
            skipped_folders.add(str(folder.relative_to(raw)))
            continue
        wavs = {p.stem.lower(): p for p in folder.rglob("*") if p.suffix.lower() in (".wav", ".flac", ".ogg", ".mp3")}
        for stem, text in parse_voice_text(txt).items():
            src = wavs.get(stem.lower())
            if src is None:
                missing += 1
                continue
            try:
                words = ja_text.phoneme_words(text)
            except Exception as e:
                print(f"[skip text] {src.name}: {e}")
                bad_text += 1
                continue
            if len(ja_text.encode(words)) < 3:
                bad_text += 1
                continue
            utt = re.sub(r"[^A-Za-z0-9_-]", "_", f"{sid:02d}_{normalize_name(SPEAKERS[sid])}_{src.stem}")
            out = P.wavs / f"{utt}.wav"
            if not out.exists():
                try:
                    wav = trim_and_normalize(load_audio(src))
                except Exception as e:
                    print(f"[skip audio] {src}: {e}")
                    continue
                sec = len(wav) / SAMPLE_RATE
                if sec < MIN_SEC:
                    too_short += 1
                    continue
                if sec > MAX_SEC:
                    too_long += 1
                    continue
                sf.write(str(out), wav, SAMPLE_RATE, subtype="PCM_16")
            per_speaker[sid] += sf.info(str(out)).duration
            rows.append(f"{out.name}|{sid}|{words}|{text.strip()}")

    assert rows, "no usable clips"
    random.Random(1234).shuffle(rows)
    # A few held-out lines per speaker, used for samples during training.
    val, train, seen = [], [], {}
    for r in rows:
        sid = int(r.split("|")[1])
        if seen.get(sid, 0) < 2:
            val.append(r)
            seen[sid] = seen.get(sid, 0) + 1
        else:
            train.append(r)
    P.filelist.write_text("\n".join(train) + "\n", encoding="utf-8")
    P.val_list.write_text("\n".join(val) + "\n", encoding="utf-8")
    P.speakers.write_text(json.dumps({str(i): n for i, n in enumerate(SPEAKERS)}, ensure_ascii=False, indent=2),
                          encoding="utf-8")
    print("Minutes per speaker:")
    for i, n in enumerate(SPEAKERS):
        flag = "" if per_speaker[i] >= 20 * 60 else "   <-- under 20 min: will sound weaker"
        print(f"  {i:2d} {n:10s} {per_speaker[i] / 60:6.1f}{flag}")
    print(f"clips: train {len(train)}, val {len(val)} | missing wav {missing}, bad text {bad_text}, "
          f"too short {too_short}, too long {too_long}")
    if skipped_folders:
        print("Skipped folders (no matching speaker; add to SPEAKERS/ALIASES if needed):")
        for f in sorted(skipped_folders):
            print("  ", f)


# -------------------------------------------------------------- VITS import

def import_vits(P) -> types.SimpleNamespace:
    """Original VITS modules + a numba/numpy replacement for its Cython
    monotonic alignment (no compiler needed)."""
    if not (P.vits / "models.py").exists():
        P.vits.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "clone", "-q", VITS_REPO, str(P.vits)], check=True)
        subprocess.run(["git", "-C", str(P.vits), "checkout", "-q", VITS_COMMIT], check=True)
    sys.path.insert(0, str(P.vits))
    sys.modules["monotonic_align"] = _monotonic_align_module()
    import commons
    import losses
    import models
    return types.SimpleNamespace(commons=commons, losses=losses, models=models)


def _monotonic_align_module() -> types.ModuleType:
    import torch

    def _each(path, value, t_y, t_x):
        max_neg = -1e9
        index = t_x - 1
        for y in range(t_y):
            for x in range(max(0, t_x + y - t_y), min(t_x, y + 1)):
                v_cur = max_neg if x == y else value[y - 1, x]
                if x == 0:
                    v_prev = 0.0 if y == 0 else max_neg
                else:
                    v_prev = value[y - 1, x - 1]
                value[y, x] += max(v_prev, v_cur)
        for y in range(t_y - 1, -1, -1):
            path[y, index] = 1
            if index != 0 and (index == y or value[y - 1, index] < value[y - 1, index - 1]):
                index -= 1

    try:
        from numba import njit, prange

        each = njit(cache=False, nogil=True)(_each)

        @njit(parallel=True, nogil=True)
        def batch(paths_, values, t_ys, t_xs):
            for i in prange(paths_.shape[0]):
                each(paths_[i], values[i], t_ys[i], t_xs[i])
    except ImportError:  # slow, fine for a smoke test
        def batch(paths_, values, t_ys, t_xs):
            for i in range(paths_.shape[0]):
                _each(paths_[i], values[i], int(t_ys[i]), int(t_xs[i]))

    def maximum_path(neg_cent, mask):
        device, dtype = neg_cent.device, neg_cent.dtype
        value = neg_cent.data.cpu().numpy().astype(np.float32)
        path = np.zeros(value.shape, dtype=np.int32)
        t_t = mask.sum(1)[:, 0].data.cpu().numpy().astype(np.int32)
        t_s = mask.sum(2)[:, 0].data.cpu().numpy().astype(np.int32)
        batch(path, value, t_t, t_s)
        return torch.from_numpy(path).to(device=device, dtype=dtype)

    m = types.ModuleType("monotonic_align")
    m.maximum_path = maximum_path
    return m


# ------------------------------------------------------------- audio / mel

_MEL_CACHE: dict = {}


def mel_basis(sr: int, n_fft: int, n_mels: int, fmin: float, fmax: float | None):
    """librosa.filters.mel (Slaney scale and norm) without librosa."""
    fmax = fmax or sr / 2.0

    def hz_to_mel(f):
        f = np.asanyarray(f, dtype=np.float64)
        mel = f / (200.0 / 3)
        log = f >= 1000.0
        return np.where(log, 15.0 + np.log(np.maximum(f, 1e-10) / 1000.0) / (np.log(6.4) / 27.0), mel)

    def mel_to_hz(m):
        m = np.asanyarray(m, dtype=np.float64)
        f = m * (200.0 / 3)
        log = m >= 15.0
        return np.where(log, 1000.0 * np.exp((np.log(6.4) / 27.0) * (m - 15.0)), f)

    fft = np.linspace(0, sr / 2.0, 1 + n_fft // 2)
    mel_f = mel_to_hz(np.linspace(hz_to_mel(fmin), hz_to_mel(fmax), n_mels + 2))
    fdiff = np.diff(mel_f)
    ramps = mel_f[:, None] - fft[None, :]
    w = np.zeros((n_mels, len(fft)))
    for i in range(n_mels):
        lower = -ramps[i] / fdiff[i]
        upper = ramps[i + 2] / fdiff[i + 1]
        w[i] = np.maximum(0, np.minimum(lower, upper))
    w *= (2.0 / (mel_f[2:n_mels + 2] - mel_f[:n_mels]))[:, None]
    return w.astype(np.float32)


def spectrogram(y, n_fft, hop, win):
    import torch

    key = (str(y.device), y.dtype, win)
    if key not in _MEL_CACHE:
        _MEL_CACHE[key] = torch.hann_window(win, device=y.device, dtype=y.dtype)
    pad = (n_fft - hop) // 2
    y = torch.nn.functional.pad(y.unsqueeze(1), (pad, pad), mode="reflect").squeeze(1)
    spec = torch.stft(y, n_fft, hop_length=hop, win_length=win, window=_MEL_CACHE[key], center=False,
                      pad_mode="reflect", normalized=False, onesided=True, return_complex=True)
    return torch.sqrt(spec.real.pow(2) + spec.imag.pow(2) + 1e-6)


def spec_to_mel(spec, d):
    import torch

    key = ("mel", str(spec.device), spec.dtype)
    if key not in _MEL_CACHE:
        _MEL_CACHE[key] = torch.from_numpy(
            mel_basis(d["sampling_rate"], d["filter_length"], d["n_mel_channels"], d["mel_fmin"], d["mel_fmax"])
        ).to(device=spec.device, dtype=spec.dtype)
    return torch.log(torch.clamp(torch.matmul(_MEL_CACHE[key], spec), min=1e-5))


def wav_to_mel(y, d):
    return spec_to_mel(spectrogram(y, d["filter_length"], d["hop_length"], d["win_length"]), d)


# ------------------------------------------------------------------- data

class ClipDataset:
    def __init__(self, P, list_file: Path, d: dict):
        import soundfile as sf

        self.P, self.d = P, d
        self.items = []
        for line in list_file.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            name, sid, words = line.split("|")[:3]
            ids = ja_text.encode(words)
            if len(ids) < 3:
                continue
            frames = sf.info(str(P.wavs / name)).frames // d["hop_length"]
            self.items.append((name, int(sid), ids, frames))
        self.lengths = [it[3] for it in self.items]

    def __len__(self):
        return len(self.items)

    def __getitem__(self, i):
        import soundfile as sf
        import torch

        name, sid, ids, _ = self.items[i]
        wav_path = self.P.wavs / name
        spec_path = wav_path.with_suffix(".spec.pt")
        audio, sr = sf.read(str(wav_path), dtype="float32")
        assert sr == self.d["sampling_rate"], f"{name}: {sr} Hz"
        audio = torch.from_numpy(audio).unsqueeze(0)
        if spec_path.exists():
            spec = torch.load(spec_path, weights_only=True)
        else:
            spec = spectrogram(audio, self.d["filter_length"], self.d["hop_length"], self.d["win_length"]).squeeze(0)
            # Atomic: two GPU processes may cache the same clip at once.
            tmp = spec_path.with_suffix(f".{os.getpid()}.tmp")
            torch.save(spec, tmp)
            os.replace(tmp, spec_path)
        return torch.LongTensor(ids), spec, audio, torch.LongTensor([sid])


def collate(batch):
    import torch

    batch = sorted(batch, key=lambda b: b[1].size(1), reverse=True)
    n = len(batch)
    max_x = max(b[0].size(0) for b in batch)
    max_s = max(b[1].size(1) for b in batch)
    max_y = max(b[2].size(1) for b in batch)
    x = torch.zeros(n, max_x, dtype=torch.long)
    spec = torch.zeros(n, batch[0][1].size(0), max_s)
    y = torch.zeros(n, 1, max_y)
    xl, sl, yl, sid = (torch.zeros(n, dtype=torch.long) for _ in range(4))
    for i, (t, s, a, k) in enumerate(batch):
        x[i, : t.size(0)] = t
        spec[i, :, : s.size(1)] = s
        y[i, :, : a.size(1)] = a
        xl[i], sl[i], yl[i], sid[i] = t.size(0), s.size(1), a.size(1), k
    return x, xl, spec, sl, y, yl, sid


class BucketSampler:
    """Similar-length batches, sharded across DDP ranks."""

    def __init__(self, lengths, batch_size, rank, world, seed=1234):
        self.lengths, self.bs, self.rank, self.world, self.seed = lengths, batch_size, rank, world, seed
        self.epoch = 0

    def set_epoch(self, e):
        self.epoch = e

    def _batches(self):
        rng = random.Random(self.seed + self.epoch)
        order = sorted(range(len(self.lengths)), key=lambda i: (self.lengths[i], rng.random()))
        batches = [order[i:i + self.bs] for i in range(0, len(order), self.bs)]
        rng.shuffle(batches)
        usable = len(batches) - len(batches) % self.world if len(batches) >= self.world else len(batches)
        return batches[:usable][self.rank::self.world] if self.world > 1 else batches

    def __iter__(self):
        return iter(self._batches())

    def __len__(self):
        return len(self._batches())


# ------------------------------------------------------------------ train

def build_models(V, n_vocab, n_speakers, device):
    h = HPS
    net_g = V.models.SynthesizerTrn(
        n_vocab, h["data"]["filter_length"] // 2 + 1, h["train"]["segment_size"] // h["data"]["hop_length"],
        n_speakers=n_speakers, **{k: v for k, v in h["model"].items() if k != "use_spectral_norm"},
    ).to(device)
    net_d = V.models.MultiPeriodDiscriminator(h["model"]["use_spectral_norm"]).to(device)
    return net_g, net_d


def load_pretrained(net_g, path: str, log) -> None:
    """Fine-tune start: copy every tensor whose name and shape match (the
    acoustic model, flow and HiFi-GAN). The text embedding and speaker
    embedding differ and stay freshly initialised."""
    import torch

    ckpt = torch.load(path, map_location="cpu", weights_only=True)  # never unpickle code from a download
    src = ckpt.get("model", ckpt)
    dst = net_g.state_dict()
    copied = skipped = 0
    for k, v in dst.items():
        s = src.get(k)
        if s is not None and s.shape == v.shape:
            dst[k] = s
            copied += 1
        else:
            skipped += 1
    net_g.load_state_dict(dst)
    log(f"pretrained: copied {copied} tensors, kept {skipped} new (text/speaker embeddings)")


def train(args) -> None:
    import torch
    import torch.distributed as dist
    from torch.nn import functional as F
    from torch.nn.parallel import DistributedDataParallel as DDP

    P = paths(Path(args.work))
    world = int(os.environ.get("WORLD_SIZE", "1"))
    rank = int(os.environ.get("RANK", "0"))
    local = int(os.environ.get("LOCAL_RANK", "0"))
    cuda = torch.cuda.is_available() and not args.cpu
    if world > 1:
        dist.init_process_group("nccl" if cuda else "gloo")
    device = torch.device(f"cuda:{local}" if cuda else "cpu")
    if cuda:
        torch.cuda.set_device(device)
    torch.manual_seed(1234 + rank)
    h = HPS
    if args.smoke:
        h["train"].update(batch_size=2, segment_size=4096, log_every=1, sample_every=10 ** 9, save_every=10 ** 9)
    fp16 = cuda and h["train"]["fp16"]
    is_main = rank == 0

    def log(msg):
        if is_main:
            print(time.strftime("%H:%M:%S"), msg, flush=True)

    V = import_vits(P)
    speakers = json.loads(P.speakers.read_text(encoding="utf-8"))
    data = ClipDataset(P, P.filelist, h["data"])
    log(f"{len(data)} clips, {len(speakers)} speakers, {world} process(es), fp16={fp16}")
    sampler = BucketSampler(data.lengths, h["train"]["batch_size"], rank, world)
    loader = torch.utils.data.DataLoader(data, batch_sampler=sampler, collate_fn=collate,
                                         num_workers=args.workers, pin_memory=cuda,
                                         persistent_workers=args.workers > 0)

    net_g, net_d = build_models(V, len(ja_text.TOKENS), len(speakers), device)
    t = h["train"]
    optim_g = torch.optim.AdamW(net_g.parameters(), t["learning_rate"], betas=t["betas"], eps=t["eps"])
    optim_d = torch.optim.AdamW(net_d.parameters(), t["learning_rate"], betas=t["betas"], eps=t["eps"])
    scaler = torch.amp.GradScaler("cuda", enabled=fp16)
    step, epoch = 0, 1

    P.ckpt.mkdir(parents=True, exist_ok=True)
    latest = sorted(P.ckpt.glob("ckpt_*.pt"))
    if latest:
        c = torch.load(latest[-1], map_location="cpu", weights_only=True)
        net_g.load_state_dict(c["g"])
        net_d.load_state_dict(c["d"])
        optim_g.load_state_dict(c["optim_g"])
        optim_d.load_state_dict(c["optim_d"])
        scaler.load_state_dict(c["scaler"])
        step, epoch = c["step"], c["epoch"]
        log(f"resumed {latest[-1].name}: step {step}, epoch {epoch}")
    elif args.pretrained:
        load_pretrained(net_g, args.pretrained, log)

    sched_g = torch.optim.lr_scheduler.ExponentialLR(optim_g, t["lr_decay"], last_epoch=epoch - 2)
    sched_d = torch.optim.lr_scheduler.ExponentialLR(optim_d, t["lr_decay"], last_epoch=epoch - 2)
    if world > 1:
        net_g = DDP(net_g, device_ids=[local] if cuda else None)
        net_d = DDP(net_d, device_ids=[local] if cuda else None)
    G = net_g.module if world > 1 else net_g

    def save():
        if not is_main:
            return
        path = P.ckpt / f"ckpt_{step:08d}.pt"
        torch.save({"g": G.state_dict(), "d": (net_d.module if world > 1 else net_d).state_dict(),
                    "optim_g": optim_g.state_dict(), "optim_d": optim_d.state_dict(),
                    "scaler": scaler.state_dict(), "step": step, "epoch": epoch,
                    "speakers": speakers, "tokens": ja_text.TOKENS, "hps": h}, path)
        for old in sorted(P.ckpt.glob("ckpt_*.pt"))[:-t["keep_checkpoints"]]:
            old.unlink()
        log(f"saved {path.name}")

    @torch.no_grad()
    def samples():
        if not is_main or not P.val_list.exists():
            return
        import soundfile as sf

        G.eval()
        P.samples.mkdir(parents=True, exist_ok=True)
        for line in P.val_list.read_text(encoding="utf-8").splitlines()[: args.num_samples]:
            name, sid, words = line.split("|")[:3]
            x = torch.LongTensor([ja_text.encode(words)]).to(device)
            audio = G.infer(x, torch.LongTensor([x.size(1)]).to(device), sid=torch.LongTensor([int(sid)]).to(device),
                            noise_scale=0.667, noise_scale_w=0.8, length_scale=1.0)[0][0, 0].float().cpu().numpy()
            sf.write(str(P.samples / f"step{step:08d}_{speakers[sid]}_{Path(name).stem}.wav"), audio, SAMPLE_RATE)
        G.train()

    deadline = time.time() + args.max_hours * 3600 if args.max_hours else None
    stop = False
    while not stop:
        sampler.set_epoch(epoch)
        net_g.train()
        net_d.train()
        for x, xl, spec, sl, y, yl, sid in loader:
            x, xl, spec, sl, y, yl, sid = (v.to(device, non_blocking=True) for v in (x, xl, spec, sl, y, yl, sid))
            with torch.amp.autocast("cuda", enabled=fp16):
                y_hat, l_length, _attn, ids_slice, _x_mask, z_mask, (z, z_p, m_p, logs_p, m_q, logs_q) = \
                    net_g(x, xl, spec, sl, sid)
                mel = spec_to_mel(spec.float(), h["data"])
                seg = t["segment_size"] // h["data"]["hop_length"]
                y_mel = V.commons.slice_segments(mel, ids_slice, seg)
                y_hat_mel = wav_to_mel(y_hat.squeeze(1).float(), h["data"])
                y = V.commons.slice_segments(y, ids_slice * h["data"]["hop_length"], t["segment_size"])
                y_d_r, y_d_g, _, _ = net_d(y, y_hat.detach())
                with torch.amp.autocast("cuda", enabled=False):
                    loss_disc, _, _ = V.losses.discriminator_loss(y_d_r, y_d_g)
            optim_d.zero_grad(set_to_none=True)
            scaler.scale(loss_disc).backward()
            scaler.unscale_(optim_d)
            V.commons.clip_grad_value_(net_d.parameters(), None)
            scaler.step(optim_d)

            with torch.amp.autocast("cuda", enabled=fp16):
                y_d_r, y_d_g, fmap_r, fmap_g = net_d(y, y_hat)
                with torch.amp.autocast("cuda", enabled=False):
                    loss_dur = torch.sum(l_length.float())
                    loss_mel = F.l1_loss(y_mel.float(), y_hat_mel.float()) * t["c_mel"]
                    loss_kl = V.losses.kl_loss(z_p.float(), logs_q.float(), m_p.float(), logs_p.float(),
                                               z_mask) * t["c_kl"]
                    loss_fm = V.losses.feature_loss(fmap_r, fmap_g)
                    loss_gen, _ = V.losses.generator_loss(y_d_g)
                    loss_g = loss_gen + loss_fm + loss_mel + loss_dur + loss_kl
            optim_g.zero_grad(set_to_none=True)
            scaler.scale(loss_g).backward()
            scaler.unscale_(optim_g)
            V.commons.clip_grad_value_(net_g.parameters(), None)
            scaler.step(optim_g)
            scaler.update()
            step += 1

            if step % t["log_every"] == 0:
                log(f"ep {epoch} step {step} | d {loss_disc.item():.3f} g {loss_gen.item():.3f} "
                    f"fm {loss_fm.item():.3f} mel {loss_mel.item():.3f} dur {loss_dur.item():.3f} "
                    f"kl {loss_kl.item():.3f} | lr {optim_g.param_groups[0]['lr']:.2e}")
            if step % t["sample_every"] == 0:
                samples()
            if step % t["save_every"] == 0:
                save()
            if args.max_steps and step >= args.max_steps:
                stop = True
            if deadline and time.time() > deadline:
                stop = True
            if world > 1 and step % 20 == 0:
                # All ranks must stop at the same step, or DDP waits forever.
                flag = torch.tensor([1.0 if stop else 0.0], device=device)
                dist.all_reduce(flag, op=dist.ReduceOp.MAX)
                stop = bool(flag.item())
            elif world > 1:
                stop = bool(args.max_steps and step >= args.max_steps)
            if stop and deadline and time.time() > deadline:
                log("time limit reached: saving and stopping (resume in a new session)")
            if stop:
                break
        else:
            epoch += 1
            sched_g.step()
            sched_d.step()
    save()
    samples()
    if world > 1:
        dist.destroy_process_group()


# ----------------------------------------------------------------- export

def export(args) -> None:
    import onnx
    import torch

    P = paths(Path(args.work))
    V = import_vits(P)
    ckpts = sorted(P.ckpt.glob("ckpt_*.pt"))
    assert ckpts, f"no checkpoint in {P.ckpt}"
    c = torch.load(ckpts[-1], map_location="cpu", weights_only=True)
    assert c["tokens"] == ja_text.TOKENS, "token table changed since training"
    speakers = c["speakers"]
    net_g, _ = build_models(V, len(ja_text.TOKENS), len(speakers), "cpu")
    net_g.load_state_dict(c["g"])
    net_g.eval()
    net_g.dec.remove_weight_norm()

    class OnnxModel(torch.nn.Module):  # same interface as sherpa-onnx's VITS export scripts
        def __init__(self, m):
            super().__init__()
            self.model = m

        def forward(self, x, x_lengths, noise_scale, length_scale, noise_scale_w, sid):
            return self.model.infer(x=x, x_lengths=x_lengths, sid=sid, noise_scale=noise_scale,
                                    length_scale=length_scale, noise_scale_w=noise_scale_w)[0]

    P.export.mkdir(parents=True, exist_ok=True)
    out = P.export / "model.onnx"
    x = torch.LongTensor([ja_text.encode("k o nn n i ch i w a .")])
    torch.onnx.export(
        OnnxModel(net_g),
        (x, torch.LongTensor([x.size(1)]), torch.tensor([0.667]), torch.tensor([1.0]), torch.tensor([0.8]),
         torch.LongTensor([0])),
        str(out), opset_version=13, dynamo=False,
        input_names=["x", "x_length", "noise_scale", "length_scale", "noise_scale_w", "sid"],
        output_names=["y"],
        dynamic_axes={"x": {0: "N", 1: "L"}, "x_length": {0: "N"}, "y": {0: "N", 2: "L"}},
    )
    meta = {**ja_text.SHERPA_METADATA_BASE, "n_speakers": len(speakers), "sample_rate": SAMPLE_RATE,
            "speaker_names": ",".join(speakers[str(i)] for i in range(len(speakers))),
            "training_step": c["step"]}
    m = onnx.load(str(out))
    for k, v in meta.items():
        p = m.metadata_props.add()
        p.key, p.value = k, str(v)
    onnx.save(m, str(out))
    ja_text.write_tokens(P.export / "tokens.txt")
    ja_text.write_lexicon(P.export / "lexicon.txt")
    (P.export / "speakers.json").write_text(json.dumps(speakers, ensure_ascii=False, indent=2), encoding="utf-8")
    try:
        from onnxruntime.quantization import QuantType, quantize_dynamic

        quantize_dynamic(str(out), str(P.export / "model.int8.onnx"), weight_type=QuantType.QUInt8)
    except Exception as e:  # optional
        print("int8 quantization skipped:", e)
    print(f"exported step {c['step']} -> {P.export}")
    for f in sorted(P.export.iterdir()):
        print(f"  {f.name}  {f.stat().st_size / 1e6:.1f} MB")
    _check_with_sherpa(P, speakers)


def _check_with_sherpa(P, speakers) -> None:
    """Synthesize one line per speaker with the real sherpa-onnx runtime."""
    try:
        import sherpa_onnx
        import soundfile as sf
    except ImportError:
        print("sherpa-onnx not installed: skipping the runtime check (pip install sherpa-onnx==1.13.8)")
        return
    # fp32: on CPU the int8 version is smaller but slower (HiFi-GAN convs).
    model = P.export / "model.onnx"
    tts = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(
        model=sherpa_onnx.OfflineTtsModelConfig(
            vits=sherpa_onnx.OfflineTtsVitsModelConfig(
                model=str(model), lexicon=str(P.export / "lexicon.txt"), tokens=str(P.export / "tokens.txt"),
                noise_scale=0.667, noise_scale_w=0.8, length_scale=1.0),
            num_threads=4, provider="cpu")))
    words = ja_text.phoneme_words("お疲れさまです、先生。今日も一日がんばりましょう！")
    out_dir = P.export / "sherpa_check"
    out_dir.mkdir(exist_ok=True)
    for i in range(len(speakers)):
        a = tts.generate(words, sid=i, speed=1.0)
        sf.write(str(out_dir / f"{i:02d}_{speakers[str(i)]}.wav"), np.array(a.samples, dtype=np.float32), a.sample_rate)
    print(f"sherpa-onnx check: {len(speakers)} wav files in {out_dir}")


# -------------------------------------------------------------------- main

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("stage", choices=["prepare", "train", "export"])
    ap.add_argument("--work", default="/kaggle/working/aegis_vits")
    ap.add_argument("--raw", default="/kaggle/input/dataset-voice/Dataset")
    ap.add_argument("--pretrained", default=None, help="pretrained_vctk.pth to fine-tune from")
    ap.add_argument("--max-hours", type=float, default=11.0, help="stop and save before Kaggle's 12 h limit")
    ap.add_argument("--max-steps", type=int, default=0)
    ap.add_argument("--workers", type=int, default=2)
    ap.add_argument("--num-samples", type=int, default=6)
    ap.add_argument("--cpu", action="store_true")
    ap.add_argument("--smoke", action="store_true", help="tiny batches for a quick local test")
    args = ap.parse_args()
    {"prepare": prepare, "train": train, "export": export}[args.stage](args)


if __name__ == "__main__":
    main()
