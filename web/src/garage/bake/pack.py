"""Offline: draws the concrete texture, encodes the traced light and writes public/garage/. usage: pack.py <bake dir> <out dir>"""
import json, struct, sys
import numpy as np
from PIL import Image, ImageDraw
D, OUT = sys.argv[1], sys.argv[2]
only = sys.argv[3:] or ['light', 'city', 'concrete', 'room']
rng = np.random.default_rng(5)

def save(a, name, q):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype('u1')).save(f'{OUT}/{name}.webp', quality=q, method=6)
def noise(n, cells, seed):
    """Tileable value noise, n x n, with cells = (rows, columns)."""
    g = np.random.default_rng(seed).random(cells)
    y, x = np.arange(n) * cells[0] / n, np.arange(n) * cells[1] / n
    i, j = y.astype(int), x.astype(int); f, h = y - i, x - j; f, h = f * f * (3 - 2 * f), h * h * (3 - 2 * h)
    a = lambda p, q: g[(i + p) % cells[0]][:, (j + q) % cells[1]]
    return (a(0, 0) * (1 - h) + a(0, 1) * h) * (1 - f)[:, None] + (a(1, 0) * (1 - h) + a(1, 1) * h) * f[:, None]
def fbm(n, c, octs, seed, sx=1):
    return sum(noise(n, (c << o, max(1, int(c * sx)) << o), seed + o) * 0.5 ** o for o in range(octs)) / sum(0.5 ** o for o in range(octs))
def blur(a, r):
    """Gaussian blur that wraps."""
    n = a.shape[0]; f = np.fft.fftfreq(n); k = np.exp(-2 * (np.pi * r) ** 2 * (f[:, None] ** 2 + f[None] ** 2)); return np.fft.ifft2(np.fft.fft2(a) * k).real
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

if 'concrete' in only:  # one tile is 4 m of poured wall: 2 x 1 m panels cast against sawn boards, tie holes, blowholes, runs of damp, fine cracks
    n = 1024; m = n / 4; big, mid, fine = fbm(n, 3, 6, 1), fbm(n, 9, 6, 20), fbm(n, 64, 4, 40)
    Y, Xc = np.mgrid[0:n, 0:n]; h = 0.5 + (big - 0.5) * 0.5 + (mid - 0.5) * 0.12; col = 0.62 + (big - 0.5) * 0.85 + (mid - 0.5) * 0.22
    im = Image.new('L', (n, n), 0); d = ImageDraw.Draw(im)
    for r in range(4):
        y = int(r * m); d.line([(0, y), (n, y)], fill=255, width=3)
        for c in range(2): x = int((c * 2 + (r % 2)) * m) % n; d.line([(x, y), (x, y + m)], fill=255, width=3)
    board = np.zeros((n, n)); grain = fbm(n, 2, 3, 120, 48) - 0.5; edge = np.zeros(n)  # sawn boards 12.5 cm high leave steps and lengthwise grain
    for b in range(32): board[b * 32:(b + 1) * 32] = rng.uniform(-1, 1); edge[b * 32] = 1
    board = blur(board, 1.2); ridgeb = blur(np.repeat(edge[:, None], n, 1) * (0.35 + 0.65 * fbm(n, 3, 3, 130, 3)), 1.1)
    seam = np.asarray(im) / 255.0; wob = blur(seam, 1.1); tone = np.zeros((n, n))
    for r in range(4):
        for c in range(2): x0 = int((c * 2 + (r % 2)) * m); tone[int(r * m):int((r + 1) * m), np.arange(x0, x0 + int(2 * m)) % n] = rng.uniform(-0.07, 0.07)
    im = Image.new('L', (n, n), 0); d = ImageDraw.Draw(im)
    for r in range(4):
        for c in range(4): x, y = (c + 0.5) * m, (r + 0.5) * m; d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=255)
    tie = np.asarray(im) / 255.0
    pores = np.zeros((n, n))
    for _ in range(1500):
        x, y, s = rng.integers(0, n), rng.integers(0, n), rng.exponential(0.9) + 0.5; q = int(s + 2); yy, xx = np.mgrid[-q:q + 1, -q:q + 1]; pores[(yy + y) % n, (xx + x) % n] = np.maximum(pores[(yy + y) % n, (xx + x) % n], np.clip(s + 0.5 - np.hypot(xx, yy), 0, 1))
    runs = np.zeros((n, n))
    for _ in range(46):  # damp runs start at a seam and fade downwards
        x, y, l, w = rng.integers(0, n), int(rng.integers(0, 4) * m), rng.uniform(0.3, 1.7) * m, rng.uniform(3, 17); a = rng.uniform(0.25, 1); t = np.arange(int(l)); dx = (np.arange(-40, 41)); wx = w * (0.7 + 0.5 * np.sin(t / 37 + x))[:, None]; runs[np.ix_((y + t) % n, (x + dx) % n)] += a * np.exp(-(dx[None] / wx) ** 2) * ((1 - t / l) ** 1.4)[:, None]
    runs = np.clip(runs, 0, 1.2) * (0.5 + fbm(n, 4, 5, 90, 8)); ridge = 1 - np.abs(fbm(n, 4, 6, 60) * 2 - 1); crack = sm(0.988, 0.998, ridge) * sm(0.52, 0.66, big)
    h = h + board * 0.10 + ridgeb * 0.55 + grain * 0.10 - wob * 1.4 - blur(tie, 1) * 1.5 - pores * 0.9 - crack * 0.9; col = col + tone + board * 0.022 + grain * 0.10 - ridgeb * 0.16 - seam * 0.2 - blur(seam, 7) * 0.5 - tie * 0.42 - pores * 0.2 - runs * 0.26 - crack * 0.2 + sm(0.62, 0.8, mid) * 0.1
    col = np.clip(col, 0.1, 1); tint = (fbm(n, 2, 4, 70) - 0.5)[..., None] * np.array([0.12, 0.0, -0.14]) + np.array([1.0, 0.965, 0.92]); save(col[..., None] * tint, 'concrete_c', 80)
    hb = blur(h, 0.9); k = 1.7; nx, ny = (np.roll(hb, 1, 1) - np.roll(hb, -1, 1)) * k, (np.roll(hb, -1, 0) - np.roll(hb, 1, 0)) * k; l = np.sqrt(nx ** 2 + ny ** 2 + 1); wear = np.clip(fbm(n, 5, 6, 80) * 0.75 + fine * 0.25, 0, 1)
    save(np.stack([nx / l * 0.5 + 0.5, ny / l * 0.5 + 0.5, wear], -1), 'concrete_n', 84)

enc = lambda x, top: np.sqrt(np.clip(x / top, 0, 1))  # gamma 2 code: the shader squares it
if 'light' in only:
    S = 1024; a = np.fromfile(f'{D}/light.raw', 'f4').reshape(S, S, 7); save(enc(a[::-1, :, :3], 6), 'light', 88)
    n = a[::-1, :, 3:6] * 0.5 + 0.5; save(np.asarray(Image.fromarray((n * 255).astype('u1')).resize((512, 512), Image.BOX)) / 255.0, 'light_dir', 84)
if 'city' in only:
    a = np.fromfile(f'{D}/city.raw', 'f4').reshape(704, 2304, 3); hot = np.clip(a - 0.55, 0, 1.6)
    def g(r):
        k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / r) ** 2); k /= k.sum(); o = np.pad(hot, ((3 * r, 3 * r), (3 * r, 3 * r), (0, 0)), 'edge')
        return np.apply_along_axis(np.convolve, 1, np.apply_along_axis(np.convolve, 0, o, k, 'valid'), k, 'valid')
    a = a + g(5) * 0.35 + g(26) * 0.5  # air glow round lit windows
    save(enc(a, 3.4), 'city', 82)
if 'room' in only:
    ms = json.load(open(f'{D}/meshes.json')); v = np.fromfile(f'{D}/vlight.raw', 'f4').reshape(-1, 3); at, head, blob = 0, [], b''
    def pad(b): return b + b'\0' * (-len(b) % 4)
    for m in ms:
        n = len(m['p']) // 3; f = lambda k, c: np.array(m[k], 'f4').reshape(n, c); parts = [('position', 'f4', 3, 0, f('p', 3).tobytes()), ('normal', 'i1', 4, 1, np.pad((f('n', 3) * 127).round(), ((0, 0), (0, 1))).astype('i1').tobytes())]
        if 'l' in m: parts += [('lm', 'u2', 2, 1, (f('l', 2) * 65535).round().astype('u2').tobytes())]
        if 'uv' in m: parts += [('uv', 'f4', 2, 0, f('uv', 2).tobytes())]
        if 'c' in m:
            lit = v[at:at + n].copy(); at += n; p = f('p', 3); R = np.hypot(p[:, 0], p[:, 2]); ring = (R > 3.03) & (R < 3.2) & (np.abs(p[:, 1]) < 0.03); key = np.round(R * 500) * 1000 + np.round(p[:, 1] * 500)
            for k in np.unique(key[ring]): lit[ring & (key == k)] = lit[ring & (key == k)].mean(0)  # the steel ring touches its own lamp: even out the sampling noise round it
            parts += [('color', 'u1', 4, 1, np.concatenate([enc(f('c', 3), 1) * 255, f('mr', 2)[:, :1] * 255], 1).round().astype('u1').tobytes()), ('lit', 'u1', 4, 1, np.concatenate([enc(lit, 6) * 255, f('mr', 2)[:, 1:] * 255], 1).round().astype('u1').tobytes())]
        if 'e' in m: parts += [('color', 'f4', 3, 0, f('e', 3).tobytes())]
        h = {'name': m['name'], 'verts': n, 'attrs': []}
        for k, t, c, nm, b in parts: h['attrs'].append([k, t, c, nm, len(blob)]); blob += pad(b)
        ix = np.array(m['idx'], 'u2' if n < 65536 else 'u4'); h.update(idx=len(ix), at=len(blob), wide=int(n >= 65536)); blob += pad(ix.tobytes()); head.append(h)
    j = json.dumps({'floor': json.load(open(f'{D}/floor.json')), 'meshes': head}).encode(); j += b' ' * (-len(j) % 4); open(f'{OUT}/room.bin', 'wb').write(struct.pack('<I', len(j)) + j + blob)
