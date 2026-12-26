"""Side-by-side of lab renders and the design sheet: python3 tools/compare.py <sheet.png> -> shots/compare.png"""
import sys
from PIL import Image
s = Image.open(sys.argv[1]).convert('RGB')
crops = {'side': (337, 293, 951, 506), 'fq': (1275, 290, 1750, 515), 'rq': (1765, 290, 2165, 515), 'front': (5, 290, 330, 510), 'rear': (950, 290, 1265, 510)}
rows = []
for n, c in crops.items():
    a = s.crop(c); b = Image.open(f'shots/{n}.png').convert('RGB')
    h = 420; a = a.resize((int(a.width * h / a.height), h), 3); b = b.resize((int(b.width * h / b.height), h), 3)
    r = Image.new('RGB', (a.width + b.width, h), 'white'); r.paste(a, (0, 0)); r.paste(b, (a.width, 0)); rows.append(r)
o = Image.new('RGB', (max(r.width for r in rows), 420 * len(rows)), 'white')
for i, r in enumerate(rows): o.paste(r, (0, 420 * i))
o.save('shots/compare.png')
