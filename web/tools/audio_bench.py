#!/usr/bin/env python3
"""Numbers and spectrograms for tools/audio_bench.mjs (numpy and Pillow only).  py -3.10 tools/audio_bench.py before|after [car ...]
centroid: brightness, Hz. hnr: one engine cycle (two turns) against the next, dB: high = machine-like repeat.
flux: how much the spectrum changes between 46 ms frames. am: spread of the 10 ms envelope over its mean.
peak: true peak (4x oversampled), dBFS. lufs: K-weighted loudness, ungated."""
import json, sys
from pathlib import Path
import numpy as np
from audio_report import load, spectrogram, db

def kweight(x, sr):
    f = np.fft.rfftfreq(len(x), 1 / sr)
    shelf = 10 ** (4 / 20 * (f ** 2 / (f ** 2 + 1500 ** 2)))  # +4 dB head shelf
    hp = f ** 2 / (f ** 2 + 60 ** 2)
    return np.fft.irfft(np.fft.rfft(x) * shelf * hp, len(x))

def truepeak(x):
    n = len(x)
    s = np.fft.rfft(x)
    return np.abs(np.fft.irfft(s, n * 4) * 4).max()

def measure(x, sr, rpm, steady):
    n = 2048
    frames = [np.abs(np.fft.rfft(x[i:i + n] * np.hanning(n))) for i in range(0, len(x) - n, n)]
    s = np.array(frames)
    f = np.fft.rfftfreq(n, 1 / sr)
    centroid = (s ** 2 @ f).sum() / (s ** 2).sum()
    norm = s / (np.linalg.norm(s, axis=1, keepdims=True) + 1e-12)
    flux = np.mean(np.linalg.norm(np.diff(norm, axis=0), axis=1))
    env = np.sqrt(np.convolve(x ** 2, np.ones(480) / 480, 'valid'))[::240]
    hnr = None
    if steady:
        lag = 120 / rpm * sr
        r = []
        for l in range(int(lag * 0.97), int(lag * 1.03) + 1):
            a, b = x[:-l], x[l:]
            r.append((a * b).sum() / np.sqrt((a * a).sum() * (b * b).sum()))
        r = min(max(max(r), 1e-4), 0.9999)
        hnr = 10 * np.log10(r / (1 - r))
    return centroid, hnr, flux, env.std() / env.mean(), db(np.sqrt((x ** 2).mean()))

def main(tag, cars):
    folder = Path('shots/audio')
    for car in cars or ['kagero', 'halcyon', 'kante']:
        x, sr = load(folder / f'{tag}_{car}.wav')
        meta = json.loads((folder / f'{tag}_{car}.json').read_text())
        mono = x.mean(1)
        k = kweight(mono, sr)
        print(f"\n== {tag} {car} ({meta['engine']})  true peak {db(max(truepeak(x[:, 0]), truepeak(x[:, 1]))):.2f} dBFS  loudness {-0.691 + 10 * np.log10((k ** 2).mean() + 1e-12):.1f} LUFS")
        print('   part        rpm  centroid   hnr   flux    am    rms')
        for a, b, name in meta['plan']:
            seg = mono[int((a + 0.4) * sr):int((b - 0.05) * sr)]
            rpm = np.median([r for t, r, _ in meta['log'] if a + 0.4 <= t < b])
            c, h, fl, am, lv = measure(seg, sr, rpm, name in ('idle', 'mid', 'low load'))
            print(f"   {name:10s} {rpm:5.0f} {c:8.0f}  {'    -' if h is None else f'{h:5.1f}'}  {fl:5.3f}  {am:5.3f}  {lv:6.1f}")
        marks = [[a, n] for a, b, n in meta['plan']]
        spectrogram(mono, sr, folder / f'{tag}_{car}.png', f'{tag} {car}: 30 Hz - 8 kHz, log', marks, top=8000)

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2:])
