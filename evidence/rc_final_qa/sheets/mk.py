from PIL import Image
import os,sys
Q=os.path.dirname(os.path.abspath(__file__))+"/.."
ids=open(Q+"/car_ids.txt").read().split()
for i in ids:
    ims=[Image.open(f"{Q}/cars/{i}_{a}.png").convert("RGB") for a in ("front34","side","rear34","top")]
    w,h=ims[0].size; tw=640; th=int(h*tw/w)
    s=Image.new("RGB",(tw*2,th*2))
    for k,im in enumerate(ims): s.paste(im.resize((tw,th)),((k%2)*tw,(k//2)*th))
    s.save(f"{Q}/sheets/car_{i}.jpg",quality=82)
d=["maslak","bogaz","galata","taksim","nisantasi","dolapdere","yildirim"]
tw=640
for tod in ("day","night"):
    ims=[Image.open(f"{Q}/districts/{t}_{tod}_low.png").convert("RGB") for t in d]
    th=int(ims[0].size[1]*tw/ims[0].size[0])
    s=Image.new("RGB",(tw*2,th*4))
    for k,im in enumerate(ims): s.paste(im.resize((tw,th)),((k%2)*tw,(k//2)*th))
    s.save(f"{Q}/sheets/districts_{tod}.jpg",quality=82)
