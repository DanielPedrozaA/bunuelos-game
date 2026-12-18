import sys
from PIL import Image, ImageFilter
im=Image.open(sys.argv[1]).convert('RGBA'); a=im.split()[3].point(lambda v:255 if v>40 else 0)
k=int(sys.argv[3]) if len(sys.argv)>3 else 21
borde=a.filter(ImageFilter.MaxFilter(k)).filter(ImageFilter.GaussianBlur(1.2))
fondo=Image.new('RGBA',im.size,(0x3a,0x22,0x10,0)); fondo.putalpha(borde)
fondo.alpha_composite(im); fondo=fondo.resize((512,512),Image.LANCZOS); fondo.save(sys.argv[2])
