import sys
from PIL import Image, ImageFilter, ImageChops
ref=Image.open(sys.argv[1]).convert("RGBA")
me=Image.open(sys.argv[2]).convert("RGBA")
a=me.split()[3].point(lambda v:255 if v>40 else 0)
edge=ImageChops.subtract(a, a.filter(ImageFilter.MinFilter(5)))
col=Image.new("RGBA",ref.size,(255,40,0,255)); col.putalpha(edge)
ref.alpha_composite(col)
ref.convert("RGB").save(sys.argv[3])
