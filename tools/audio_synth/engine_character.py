#!/usr/bin/env python3
"""Spectral character of real engines, measured from CC0 / CC BY 4.0 recordings, for the engine loop synthesis.

Reads the reference clips (not committed; see assets_src/third_party/audio_cc0/freesound-engine-references/source.json),
cuts a steady "idle" and a "rev" segment per family, and writes 1/3-octave levels (dB, relative to the energy in
125-500 Hz) to tools/audio_synth/data/engine_character.json. engine_layers.py pulls its synthesised loops toward these
envelopes above the firing orders, so the noise floor and the high-frequency slope are those of a real exhaust and
not of the filters in the synth. No audio of the recordings is shipped.

Run: py -3.10 tools/audio_synth/engine_character.py <dir with the 3 mp3 previews>
"""
import json
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "data", "engine_character.json")
CENTRES = [round(50.0 * 2 ** (i / 3.0), 1) for i in range(0, 23)]  # 50 Hz .. ~8 kHz
SEGMENTS = {  # family: {state: (file, start s, end s)}
    "v8": {"idle": ("v8_651534_hq.mp3", 6.0, 8.4), "rev": ("v8_651534_hq.mp3", 2.25, 4.0)},
    "i4": {"idle": ("i4_871323.mp3", 0.5, 4.0), "rev": ("i4_871323.mp3", 15.0, 18.0)},
    "sc": {"idle": ("sc_755999.mp3", 0.4, 1.4), "rev": ("sc_755999.mp3", 0.4, 1.4)},
}
REF_WIN = (125.0, 500.0)


def decode(path):
    tmp = os.path.join(tempfile.gettempdir(), "char_tmp.wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-ac", "1", "-ar", "44100", tmp], check=True)
    with wave.open(tmp, "rb") as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(np.float64) / 32768.0, w.getframerate()


def thirds(x, sr):
    sp = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2
    f = np.fft.rfftfreq(len(x), 1.0 / sr)
    e = np.array([sp[(f >= c / 2 ** (1 / 6)) & (f < c * 2 ** (1 / 6))].sum() + 1e-12 for c in CENTRES])
    ref = sp[(f >= REF_WIN[0]) & (f < REF_WIN[1])].sum() + 1e-12
    return 10.0 * np.log10(e / ref)


def main(argv):
    src = argv[0]
    cache = {}
    res = {"centres_hz": CENTRES, "ref_window_hz": REF_WIN, "curves_db": {}}
    for fam, states in SEGMENTS.items():
        res["curves_db"][fam] = {}
        for st, (fn, a, b) in states.items():
            if fn not in cache:
                cache[fn] = decode(os.path.join(src, fn))
            x, sr = cache[fn]
            res["curves_db"][fam][st] = [round(float(v), 1) for v in thirds(x[int(a * sr):int(b * sr)], sr)]
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w") as f:
        json.dump(res, f, indent=1)
    print(json.dumps(res["curves_db"], indent=0)[:600])


if __name__ == "__main__":
    main(sys.argv[1:])
