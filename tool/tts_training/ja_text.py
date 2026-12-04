"""Japanese text front end shared by training (Kaggle) and the app's pack
generator.

The app runs the model through sherpa-onnx, which has no Japanese G2P. So
Japanese text is converted to phonemes *ahead of time* (pyopenjtalk, on the
PC/Kaggle), written as space-separated lowercase "phoneme words", e.g.

    こんにちは、先生！  ->  "k o nn n i ch i w a , s e nn s e e !"

sherpa-onnx then maps every word through lexicon.txt to a token and inserts
the " " token after each word (its non-Chinese lexicon path). Training uses
`encode()` below, which reproduces that exact token sequence, so the model
sees at training time what it gets in the app. `verify_sherpa_tokens.py`
checks this against the real sherpa-onnx runtime.
"""

from __future__ import annotations

import re
from pathlib import Path

# OpenJTalk phoneme set (HTS labels). Upper-case vowels are devoiced, N is
# the moraic nasal, cl the geminate closure; pau is a pause.
OPENJTALK_PHONEMES = [
    "a", "i", "u", "e", "o", "A", "I", "U", "E", "O", "N", "cl",
    "k", "ky", "kw", "g", "gy", "gw", "s", "sh", "z", "j", "t", "ts", "ty", "ch",
    "d", "dy", "n", "ny", "h", "hy", "f", "b", "by", "p", "py", "m", "my",
    "r", "ry", "w", "y", "v",
]

# sherpa-onnx lower-cases the input text and the lexicon words, so phonemes
# that differ only by case need distinct lower-case aliases. Letters only:
# other characters could be split off as punctuation.
_ALIAS = {"A": "ax", "I": "ix", "U": "ux", "E": "ex", "O": "ox", "N": "nn"}


def alias(phoneme: str) -> str:
    return _ALIAS.get(phoneme, phoneme)


PHONEME_WORDS = [alias(p) for p in OPENJTALK_PHONEMES]
assert len(set(PHONEME_WORDS)) == len(PHONEME_WORDS)
assert all(w.isascii() and w.isalpha() and w == w.lower() for w in PHONEME_WORDS)

# Punctuation kept as tokens: "," (pause), and the sentence ends that shape
# intonation. sherpa-onnx breaks sentences on . ; ! ? - :
PUNCTUATION = [",", ".", "?", "!"]
SENTENCE_BREAKS = {".", ";", "!", "?", "-", ":"}

PAD = "_"
BLANK = " "
# Token table: id 0 = pad, 1 = blank (" ", required by sherpa-onnx), then
# punctuation, then phoneme words. Never reorder: ids are baked into models.
TOKENS = [PAD, BLANK] + PUNCTUATION + PHONEME_WORDS
TOKEN_ID = {t: i for i, t in enumerate(TOKENS)}

_END = {"？": "?", "?": "?", "！": "!", "!": "!"}
_PAUSE_CHARS = "、，,・…‥―─〜～"
_SENTENCE_SPLIT = re.compile(r"(?<=[。．！？!?])")


def phoneme_words(text: str) -> str:
    """Japanese text -> space-separated phoneme words with punctuation.

    Each sentence ends with ".", "?" or "!"; pauses inside become ",".
    """
    import pyopenjtalk  # pyopenjtalk-plus provides the same module

    out: list[str] = []
    for sentence in _SENTENCE_SPLIT.split(text.strip()):
        sentence = sentence.strip()
        if not sentence:
            continue
        end = "."
        for ch in reversed(sentence):
            if ch in _END:
                end = _END[ch]
                break
            if ch not in "。．」』）)」 　":
                break
        words: list[str] = []
        for ph in pyopenjtalk.g2p(sentence).split():
            if ph in ("pau", "sil"):
                if words and words[-1] != ",":
                    words.append(",")
                continue
            if ph not in _ALIAS and ph not in OPENJTALK_PHONEMES:
                raise ValueError(f"unknown phoneme {ph!r} in {sentence!r}")
            words.append(alias(ph))
        while words and words[-1] == ",":
            words.pop()
        if words:
            out.extend(words + [end])
    return " ".join(out)


def encode(words: str) -> list[int]:
    """Token ids exactly as sherpa-onnx builds them from `words` (its
    non-Chinese lexicon path; add_blank = 0): every word's token followed by
    the blank, punctuation as its own token, the trailing blank removed.
    """
    ids: list[int] = []
    for w in words.lower().split():
        if w in PUNCTUATION:
            ids.append(TOKEN_ID[w])
            if w in SENTENCE_BREAKS:
                ids.append(TOKEN_ID[BLANK])
            continue
        if w not in TOKEN_ID:
            continue  # sherpa-onnx skips out-of-vocabulary words too
        ids.append(TOKEN_ID[w])
        ids.append(TOKEN_ID[BLANK])
    # sherpa-onnx drops the blank after a final *word*, but keeps the one
    # that follows a sentence break (verified with verify_sherpa_tokens.py).
    breaks = {TOKEN_ID[p] for p in PUNCTUATION if p in SENTENCE_BREAKS}
    if len(ids) >= 2 and ids[-1] == TOKEN_ID[BLANK] and ids[-2] not in breaks:
        ids.pop()
    return ids


def write_tokens(path: Path) -> None:
    path.write_text("".join(f"{t} {i}\n" for i, t in enumerate(TOKENS)), encoding="utf-8")


def write_lexicon(path: Path) -> None:
    path.write_text("".join(f"{w} {w}\n" for w in PHONEME_WORDS), encoding="utf-8")


SHERPA_METADATA_BASE = {
    "model_type": "vits",
    "comment": "aegis-ja",
    # Any non-empty value other than "Chinese" selects sherpa-onnx's
    # whitespace/lexicon path used by encode().
    "language": "Japanese",
    "add_blank": 0,
    "punctuation": " ".join(PUNCTUATION),
}
