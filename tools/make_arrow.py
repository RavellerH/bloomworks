# Draws the arrow shown while building (assets/ui/flow_hat.png): a witch's hat with a crescent
# for a brim, a bow and a trail of stars, pointing up. Red: where the colour goes. Green: the shine.
# Blue: the bow. Alpha: all of it with its rim.
# Run: python tools/make_arrow.py
import math
from pathlib import Path
from PIL import Image,ImageChops,ImageDraw,ImageFilter
K=4; W,H=256*K,352*K
def bez(*p,n=40):
    out=[]
    for i in range(n+1):
        t=i/n; q=[(x*K,y*K) for x,y in p]
        while len(q)>1: q=[((1-t)*a[0]+t*b[0],(1-t)*a[1]+t*b[1]) for a,b in zip(q,q[1:])]
        out.append(q[0])
    return out
def star(cx,cy,r,k=.34): return [(cx*K+(r if i%2==0 else r*k)*K*math.sin(i*math.pi/4),cy*K-(r if i%2==0 else r*k)*K*math.cos(i*math.pi/4)) for i in range(8)]
cone=bez((128,12),(144,64),(166,104),(190,162))+bez((190,162),(128,142),(66,162))+bez((66,162),(90,104),(112,64),(128,12))
brim=bez((14,214),(52,132),(128,128),(128,128))+bez((128,128),(128,128),(204,132),(242,214))+bez((242,214),(196,176),(128,178))+bez((128,178),(60,176),(14,214))
fill=Image.new('L',(W,H),0); d=ImageDraw.Draw(fill); d.polygon(cone,fill=255); d.polygon(brim,fill=255)
for y,r in ((232,27),(286,20),(326,13)): d.polygon(star(128,y,r),fill=255)
seam=Image.new('L',(W,H),0); d=ImageDraw.Draw(seam)                          # where the brim meets the cone
d.line(bez((66,160),(96,140),(128,139))+bez((128,139),(160,140),(190,160)),fill=255,width=4*K,joint='curve')
bow=Image.new('L',(W,H),0); d=ImageDraw.Draw(bow)
for s in (-1,1):
    f=lambda x,y:(128+s*x,y)
    d.polygon(bez(f(0,134),f(20,104),f(50,104),f(44,134))+bez(f(44,134),f(48,164),f(18,160),f(0,134)),fill=255)
    d.polygon(bez(f(2,136),f(12,150),f(20,166))+bez(f(20,166),f(12,160),f(6,168))+bez(f(6,168),f(4,150),f(2,136)),fill=255)
line=ImageChops.subtract(bow.filter(ImageFilter.MaxFilter(4*K-1)),bow); d=ImageDraw.Draw(line); d.ellipse([117*K,123*K,139*K,145*K],fill=255)
knot=Image.new('L',(W,H),0); ImageDraw.Draw(knot).ellipse([120*K,126*K,136*K,142*K],fill=255)
bow=ImageChops.lighter(ImageChops.subtract(bow,line),knot); line=ImageChops.subtract(line,knot)
fill=ImageChops.lighter(ImageChops.subtract(ImageChops.subtract(fill,seam),line),bow)
shine=Image.new('L',(W,H),0); d=ImageDraw.Draw(shine); d.line(bez((122,64),(118,86),(108,104)),fill=255,width=6*K,joint='curve'); d.line(bez((40,186),(56,166),(76,156)),fill=255,width=6*K,joint='curve')
small=(256,352); fill=fill.resize(small,Image.LANCZOS); shine=ImageChops.multiply(shine.resize(small,Image.LANCZOS),fill); bow=bow.resize(small,Image.LANCZOS)
rim=fill.filter(ImageFilter.GaussianBlur(5)).point(lambda v:max(0,min(255,int((v-14)*9))))
Image.merge('RGBA',(fill,shine,bow,rim)).save(Path(__file__).resolve().parents[1]/'assets/ui/flow_hat.png')
