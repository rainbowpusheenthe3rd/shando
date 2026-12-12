r"""Voice the Ancestor's lines (lines_orc.tsv) in his voice: VoxCPM2 with anchor.wav as the reference (12 Dec 2026).

The voice: Luke's pick from two rounds of designed voices, "hearth" at guidance 1.6 and seed 23 (a weathered orc
warrior elder speaking as an ancestor spirit), kept as D:\voice_chat\wow_spirit\orc\anchor.wav. Every line is read
with that clip as reference at the same guidance and seed, so they share one voice. Two steps, two venvs, as Shan'do's
(tools/elfvoice.py in the spirit studio):

  1. D:\Organiser\voice_assistant\.venv-voxcpm\Scripts\python.exe tools/orcvoice.py          -> wavs in ...\orc\Shando\
  2. D:\voice_chat\.venv\Scripts\python.exe tools/orcvoice.py --mp3                           -> sounds/<key>.mp3

Step 1 skips a line whose wav exists with a .txt sidecar matching its text, so edited lines are re-recorded (the old
take moves to old\, never deleted). Step 2 adds a short, dark room: a voice by a fire in a canyon, not a moonwell.
"""
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STAGE = Path(r"D:\voice_chat\wow_spirit\orc")
CFG, SEED = 1.6, 23


def lines():
    """(key, text) for every line in lines_orc.tsv."""
    out = []
    for row in (ROOT / "lines_orc.tsv").read_text(encoding="utf-8").splitlines():
        if row.strip():
            k, _kind, text = row.split("\t")
            out.append((k, text))
    return out


def stale(k, text):
    """True if the line has no take, or its take was made from different text."""
    wav = STAGE / "Shando" / f"{k}.wav"
    side = wav.with_suffix(".txt")
    return not wav.exists() or not side.exists() or side.read_text(encoding="utf-8") != text


def render():
    import numpy as np
    import soundfile as sf
    from voxcpm.core import VoxCPM

    todo = [l for l in lines() if stale(*l)]
    print(f"{len(todo)} lines to render", flush=True)
    if not todo:
        return
    model = VoxCPM.from_pretrained(hf_model_id="D:/Organiser/voice_assistant/models/VoxCPM2", load_denoiser=False,
                                   optimize=False)
    (STAGE / "Shando").mkdir(exist_ok=True)
    for i, (k, text) in enumerate(todo, 1):
        wav = np.asarray(model.generate(text=text, reference_wav_path=str(STAGE / "anchor.wav"), cfg_value=CFG,
                                        inference_timesteps=10, seed=SEED), dtype=np.float32)
        out = STAGE / "Shando" / f"{k}.wav"
        if out.exists():  # the text changed: keep the old take
            old = STAGE / "Shando" / "old"
            old.mkdir(exist_ok=True)
            n = len(list(old.glob(f"{k}.*.wav"))) + 1
            out.replace(old / f"{k}.{n}.wav")
            out.with_suffix(".txt").replace(old / f"{k}.{n}.txt")
        sf.write(out, wav / max(1e-6, np.abs(wav).max()) * 0.89, model.tts_model.sample_rate)
        out.with_suffix(".txt").write_text(text, encoding="utf-8")
        print(f"{i}/{len(todo)} {k}", flush=True)


ROOM_SECONDS = 1.1   # a short room: canyon walls near a fire, not a stone well
ROOM_WET = 0.10


def room(wav, sr, seed=13):
    """A short, dark reverb under the voice."""
    import numpy as np
    rng = np.random.default_rng(seed)
    t = np.arange(int(ROOM_SECONDS * sr)) / sr
    ir = rng.standard_normal(len(t)) * np.exp(-t * 6.9 / ROOM_SECONDS)
    ir = np.convolve(ir, np.ones(24) / 24, mode="same")      # darker still than hers: no air on top
    ir[: int(0.015 * sr)] = 0
    size = 1 << int(np.ceil(np.log2(len(wav) + len(ir))))
    wet = np.fft.irfft(np.fft.rfft(wav, size) * np.fft.rfft(ir, size), size)[: len(wav) + len(ir)]
    wet /= max(1e-9, np.abs(wet).max())
    out = np.concatenate([wav, np.zeros(len(ir))]) + ROOM_WET * wet
    return (out / max(1e-9, np.abs(out).max()) * 0.89).astype(np.float32)


def to_mp3():
    import tempfile
    import wave
    import numpy as np
    sys.path.insert(0, r"D:\wow_addons\_spirit-studio\tools")
    from herbalore import mp3
    tmp = Path(tempfile.gettempdir()) / "orcvoice_room.wav"
    for k, _ in lines():
        src = STAGE / "Shando" / f"{k}.wav"
        if not src.exists():
            continue
        with wave.open(str(src)) as w:
            x, sr = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(np.float32) / 32768, w.getframerate()
        y = room(x, sr)
        with wave.open(str(tmp), "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(sr)
            w.writeframes((np.clip(y, -1, 1) * 32767).astype("<i2").tobytes())
        mp3(tmp, ROOT / "sounds" / f"{k}.mp3")
    print("mp3s written", flush=True)


if __name__ == "__main__":
    to_mp3() if "--mp3" in sys.argv else render()
