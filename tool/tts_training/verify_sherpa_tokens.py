"""Checks that ja_text.encode() produces exactly the token ids sherpa-onnx
feeds a VITS model for the same phoneme-word text.

It exports a tiny "mirror" ONNX model whose audio output is its input ids,
loads it with the real sherpa-onnx runtime (same version as the app), and
compares. Run on a PC:  python verify_sherpa_tokens.py
Needs: torch, onnx, sherpa-onnx==1.13.8 (pyopenjtalk(-plus) optional).
"""

from __future__ import annotations

import sys
import tempfile
from pathlib import Path

import onnx
import torch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import ja_text  # noqa: E402


class Mirror(torch.nn.Module):
    def forward(self, x, x_length, noise_scale, length_scale, noise_scale_w, sid):
        # Touch every input so none is pruned from the graph.
        zero = (x_length.sum() + sid.sum()).float() * 0 + (noise_scale + length_scale + noise_scale_w).sum() * 0
        return (x.float() + zero).unsqueeze(1)


def export_mirror(d: Path) -> None:
    x = torch.tensor([[2, 3, 4]], dtype=torch.int64)
    args = (x, torch.tensor([3], dtype=torch.int64), torch.tensor([1.0]), torch.tensor([1.0]),
            torch.tensor([1.0]), torch.tensor([0], dtype=torch.int64))
    path = d / "model.onnx"
    torch.onnx.export(
        Mirror(), args, str(path), opset_version=13, dynamo=False,
        input_names=["x", "x_length", "noise_scale", "length_scale", "noise_scale_w", "sid"],
        output_names=["y"],
        dynamic_axes={"x": {0: "N", 1: "L"}, "x_length": {0: "N"}, "y": {0: "N", 2: "L"}},
    )
    m = onnx.load(str(path))
    for k, v in {**ja_text.SHERPA_METADATA_BASE, "n_speakers": 2, "sample_rate": 22050}.items():
        p = m.metadata_props.add()
        p.key, p.value = k, str(v)
    onnx.save(m, str(path))
    ja_text.write_tokens(d / "tokens.txt")
    ja_text.write_lexicon(d / "lexicon.txt")


def sherpa_ids(d: Path, text: str) -> list[int]:
    import sherpa_onnx

    cfg = sherpa_onnx.OfflineTtsConfig(
        model=sherpa_onnx.OfflineTtsModelConfig(
            vits=sherpa_onnx.OfflineTtsVitsModelConfig(
                model=str(d / "model.onnx"), lexicon=str(d / "lexicon.txt"), tokens=str(d / "tokens.txt")),
            num_threads=1, provider="cpu"),
        max_num_sentences=100,
    )
    tts = sherpa_onnx.OfflineTts(cfg)
    audio = tts.generate(text, sid=0, speed=1.0)
    return [int(round(v)) for v in audio.samples]


CASES = [
    "k o nn n i ch i w a .",
    "k o nn n i ch i w a , s e nn s e e !",
    "d o o sh i t a n o ?",
    "s u g o ix . ky o o m o g a nn b a r o o !",
    "a , i , u , e , o .",
    "ky o o m o ix ch i n i ch i g a nn b a r i m a sh o o .",
    "a i u e o",
    "a i u , e o",
    "nn . nn ?",
]


def main() -> int:
    with tempfile.TemporaryDirectory() as tmp:
        d = Path(tmp)
        export_mirror(d)
        try:
            import pyopenjtalk  # noqa: F401
            CASES.append(ja_text.phoneme_words("先生、今日も一日頑張りましょう！本当に？"))
        except ImportError:
            pass
        ok = True
        for words in CASES:
            got = sherpa_ids(d, words)
            want = ja_text.encode(words)
            # sherpa-onnx synthesizes sentence by sentence and may pad between
            # them; compare with zeros (pad id) removed.
            got_nz = [i for i in got if i != 0]
            same = got_nz == want
            ok &= same
            print(("OK  " if same else "DIFF") + f" {words}")
            if not same:
                print("  sherpa :", got)
                print("  encode :", want)
        print("ALL MATCH" if ok else "MISMATCH")
        return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
