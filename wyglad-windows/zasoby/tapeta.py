import math,sys
from PIL import Image,ImageDraw,ImageFilter,ImageChops
W,H=2560,1440
# tlo: jasny, chlodny gradient
bg=Image.new('RGB',(W,H))
px=bg.load()
for y in range(H):
    for x in range(0,W):
        t=(x/W*0.6+y/H*0.4)
        r=int(214+(178-214)*t); g=int(230+(206-230)*t); b=int(246+(238-246)*t)
        px[x,y]=(r,g,b)
cx,cy=W*0.5,H*0.62
layer=Image.new('RGBA',(W,H),(0,100,210,0))
cols=[(0,90,200),(0,120,215),(30,150,240),(90,180,250),(0,70,170)]
for i in range(7):
    petal=Image.new('RGBA',(W,H),cols[i%len(cols)]+(0,))
    d=ImageDraw.Draw(petal)
    a=math.radians(-90+i*30-90)
    L=760-abs(i-3)*50
    ex,ey=cx+math.cos(a)*L*0.45,cy+math.sin(a)*L*0.45
    c=cols[i%len(cols)]
    d.ellipse([ex-L*0.55,ey-L*0.2,ex+L*0.55,ey+L*0.2],fill=c+(150,))
    petal=petal.rotate(-math.degrees(a),center=(ex,ey),resample=Image.BICUBIC,fillcolor=c+(0,))
    petal=petal.filter(ImageFilter.GaussianBlur(3))
    layer=Image.alpha_composite(layer,petal)
glow=layer.filter(ImageFilter.GaussianBlur(120)); glow.putalpha(glow.getchannel('A').point(lambda v:v//3))
out=Image.alpha_composite(bg.convert('RGBA'),glow)
out=Image.alpha_composite(out,layer)
out.convert('RGB').save(sys.argv[1],quality=92)
