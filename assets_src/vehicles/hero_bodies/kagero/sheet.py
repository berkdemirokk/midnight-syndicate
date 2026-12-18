import sys
from PIL import Image
p=sys.argv[1]; names=sys.argv[2:]
ims=[Image.open(f"{p}_{n}.png") for n in names]
w,h=ims[0].size
cols=2 if len(ims)>2 else len(ims)
rows=(len(ims)+cols-1)//cols
sh=Image.new("RGB",(w*cols,h*rows))
for i,im in enumerate(ims): sh.paste(im,((i%cols)*w,(i//cols)*h))
sh.save(p+"_sheet.png")
