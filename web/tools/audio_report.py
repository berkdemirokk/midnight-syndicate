#!/usr/bin/env python3
"""Numbers and spectrograms from the WAVs tools/audio_render.mjs wrote (numpy and Pillow only).
   python3 tools/audio_report.py shots/audio"""
import json, sys, wave
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

def load(p):
    with wave.open(str(p)) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.float64) / 32768
        return x.reshape(-1, w.getnchannels()), w.getframerate()

db = lambda v: 20 * np.log10(max(v, 1e-9))

def spectrogram(x, sr, path, title, marks, top=4000):
    n, hop = 8192, int(sr * 0.04)
    win = np.hanning(n)
    cols = [np.abs(np.fft.rfft(x[i:i + n] * win)) for i in range(0, len(x) - n, hop)]
    s = 20 * np.log10(np.array(cols).T / (n / 4) + 1e-7)
    f = np.fft.rfftfreq(n, 1 / sr)
    height = 480
    rows = np.geomspace(30, top, height)[::-1]
    img = np.array([np.interp(rows, f, s[:, i]) for i in range(s.shape[1])]).T
    v = np.clip((img + 90) / 70, 0, 1)
    rgb = np.stack([np.clip(v * 2.2 - 0.6, 0, 1), np.clip(v * 2 - 1, 0, 1), np.clip(np.where(v < 0.5, v * 1.4, 1.4 - v * 1.4), 0, 1) + np.clip(v * 3 - 2.3, 0, 1)], -1)
    pic = Image.new('RGB', (img.shape[1] + 50, height + 34), 'black')
    pic.paste(Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8)), (50, 20))
    d = ImageDraw.Draw(pic)
    d.text((54, 4), title, fill='white')
    for hz in (50, 100, 200, 400, 800, 1600, 3200):
        y = 20 + int(np.argmin(np.abs(rows - hz)))
        d.text((4, y - 6), f'{hz}', fill='white')
        d.line((44, y, 50, y), fill='white')
    for k, (t, name) in enumerate(marks):
        xx = 50 + int(t * sr / hop)
        d.line((xx, 20, xx, 20 + height), fill=(90, 90, 90))
        d.text((xx + 2, 22 + (k % 4) * 11), name[:22], fill=(200, 200, 200))
    pic.save(path)

def orders(x, sr, t, rpm, want=(1.5, 3, 4, 6), span=0.35):
    """Level at engine orders around time t, rpm known from the log."""
    seg = x[int((t - span / 2) * sr):int((t + span / 2) * sr)]
    s = np.abs(np.fft.rfft(seg * np.hanning(len(seg)), 1 << 17)) / (len(seg) / 4)
    f = np.fft.rfftfreq(1 << 17, 1 / sr)
    out = {}
    for o in want:
        hz = o * rpm / 60
        m = (f > hz * 0.96) & (f < hz * 1.04)
        out[o] = db(s[m].max())
    return out

def sections(meta):
    """Time spans per section name (an impact mark splits a section: join them again)."""
    out, marks = {}, [m for m in meta['marks'] if m[1] != 'impact']
    for (t, name), e in zip(marks, [t for t, _ in marks[1:]] + [meta['seconds']]):
        out.setdefault(name, []).append((t, e))
    return out

ENGINES = {'v6': 3, 'v8': 4, 'v12': 6, 'f6': 3, 'v8f': 4, 'v12r': 6, 'i6t': 3, 'v8b': 4, 'i5t': 2.5, 'v12g': 6, 'f6m': 3}  # firing order

def layers(folder):
    """Loudness of every group, soloed, and engine orders against the logged rpm."""
    buses = ['engine', 'rivals', 'tyres', 'air', 'fx', 'reflect', 'ambience', 'music', 'ui']
    for kind in ('after', 'tour'):
        for eng in ENGINES:
            files = {b: folder / f'{kind}_{eng}_{b}.wav' for b in buses}
            if not all(p.exists() for p in files.values()):
                continue
            meta = json.loads((folder / f'{kind}_{eng}_engine.json').read_text())
            data = {b: load(p) for b, p in files.items()}
            print(f'\n== {kind}_{eng}: rms dBFS of each group alone (after the limiter)')
            print('   ' + 'section'.ljust(32) + ''.join(b.rjust(9) for b in buses))
            for name, spans in sections(meta).items():
                row = []
                for b in buses:
                    x, sr = data[b]
                    seg = np.concatenate([x[int(a * sr):int(e * sr)] for a, e in spans])
                    row.append(db(np.sqrt((seg ** 2).mean())))
                print('   ' + name.ljust(32) + ''.join(f'{v:9.1f}' for v in row))
            if kind != 'tour':
                continue
            # The echo against the dry engine, and left against right, on the throttle half of each stop.
            print('   echo re dry engine (dB) and its left/right balance, throttle half of each stop')
            for name, spans in sections(meta).items():
                a = spans[0][0]
                cut = lambda b: data[b][0][int((a + 1) * data[b][1]):int((a + 4) * data[b][1])]
                e, r = cut('engine'), cut('reflect')
                lr = [db(np.sqrt((r[:, i] ** 2).mean())) for i in (0, 1)]
                lift = lambda b: data[b][0][int((a + 5) * data[b][1]):int((a + 8) * data[b][1])]
                town, motor = db(np.sqrt((lift('ambience') ** 2).mean())), db(np.sqrt((lift('engine') ** 2).mean()))
                print(f"   {name:32s} echo {db(np.sqrt((r ** 2).mean())) - db(np.sqrt((e ** 2).mean())):6.1f}   left {lr[0]:6.1f}  right {lr[1]:6.1f}   lifted off: town {town:6.1f}  engine {motor:6.1f}")
    print('\n== engine orders in the engine-only render, full throttle: dB under the strongest (order = cycles per crank turn)')
    want = (1, 1.5, 2, 2.5, 3, 4, 5, 6, 8, 12)
    print('   engine    t    rpm  firing Hz ' + ''.join(f'{o:>7}' for o in want))
    for eng, fire in ENGINES.items():
        p = folder / f'after_{eng}_engine.wav'
        if not p.exists():
            continue
        meta = json.loads(p.with_suffix('.json').read_text())
        x, sr = load(p)
        mono = x.mean(1)
        for t in (8.2, 10.0, 12.2, 13.8):
            row = min(meta['log'], key=lambda r: abs(r[0] - t))
            t0, rpm = row[0], row[4]
            o = orders(mono, sr, t0, rpm, want, 0.25)
            top = max(o.values())
            print(f'   {eng:5s} {t0:6.1f} {rpm:6d} {fire * rpm / 60:9.0f}  ' + ''.join(f'{o[k] - top:7.1f}' for k in want))

def main(folder):
    folder = Path(folder)
    for p in sorted(folder.glob('*.wav')):
        if json.loads(p.with_suffix('.json').read_text()).get('only'):
            continue
        meta = json.loads(p.with_suffix('.json').read_text())
        x, sr = load(p)
        mono = x.mean(1)
        marks = meta['marks']
        step = np.abs(np.diff(x, axis=0)).max()
        print(f"\n== {p.name}: peak {db(np.abs(x).max()):.2f} dBFS, clipped samples {(np.abs(x) >= 0.999).sum()}, "
              f"rms {db(np.sqrt((x ** 2).mean())):.1f} dBFS, largest sample step {step:.3f}")
        # A click is a jump far outside what its own surroundings do.
        d = np.abs(np.diff(mono))
        n = sr // 50
        local = np.array([np.percentile(d[i:i + n], 99.5) for i in range(0, len(d) - n, n)])
        worst = max(d[i * n:(i + 1) * n].max() / (local[i] + 0.004) for i in range(len(local)))
        print(f"   click test (largest step / local 99.5th percentile): {worst:.1f}")
        print('   section                        t      rms    peak   <200   200-800  0.8-3k   >3k (dB)')
        for name, spans in sections(meta).items():
            t = spans[0][0]
            seg = np.concatenate([mono[int(a * sr):int(e * sr)] for a, e in spans])
            s = np.abs(np.fft.rfft(seg)) ** 2 * 2 / len(seg) ** 2
            f = np.fft.rfftfreq(len(seg), 1 / sr)
            band = [10 * np.log10(s[(f >= a) & (f < b)].sum() + 1e-12) for a, b in ((20, 200), (200, 800), (800, 3000), (3000, 20000))]
            print(f"   {name:28s} {t:5.1f}  {db(np.sqrt((seg ** 2).mean())):6.1f} {db(np.abs(seg).max()):6.1f}  " + '  '.join(f'{v:6.1f}' for v in band))
        spectrogram(mono, sr, p.with_suffix('.png'), f"{p.stem}: 30 Hz - 4 kHz, log", [m for m in marks if m[1] != 'impact'])
    layers(folder)

if __name__ == '__main__': main(sys.argv[1] if len(sys.argv) > 1 else 'shots/audio')
