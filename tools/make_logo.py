# Draws the game's logo (assets/ui/logo.png) and the picture shown while the engine starts (assets/ui/boot.png).
# Run: python tools/make_logo.py
import math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops
P=(74,46,120,255); GOLD=(255,205,96,255)
def curve(p0,p1,p2,n=24): return [((1-t)**2*p0[0]+2*(1-t)*t*p1[0]+t*t*p2[0],(1-t)**2*p0[1]+2*(1-t)*t*p1[1]+t*t*p2[1]) for t in [i/n for i in range(n+1)]]
def star(cx,cy,r,k=.36):
    return [(cx+(r if i%2==0 else r*k)*math.sin(i*math.pi/4),cy-(r if i%2==0 else r*k)*math.cos(i*math.pi/4)) for i in range(8)]
def hat(w):
    """a witch's hat with a bent tip, w wide"""
    H=int(w*1.0); im=Image.new('RGBA',(w,H),(0,0,0,0)); d=ImageDraw.Draw(im); u=w/100
    cone=curve((24,76),(38,52),(46,22))+curve((46,22),(54,4),(80,10))+curve((80,10),(66,16),(66,30))+curve((66,30),(70,56),(78,76))
    body=(146,108,206,255); dark=(108,74,170,255)
    d.ellipse([2*u,64*u,98*u,90*u],fill=body); d.ellipse([12*u,66*u,90*u,82*u],fill=dark)
    d.polygon([(x*u,y*u) for x,y in cone],fill=body); d.pieslice([24*u,66*u,78*u,84*u],0,180,fill=body)
    band=[(28,66),(75,63),(78,75),(24,77)]; d.polygon([(x*u,y*u) for x,y in band],fill=GOLD); d.pieslice([24*u,68*u,78*u,84*u],0,180,fill=GOLD); 
    d.polygon(star(80*u,12*u,9*u),fill=(255,228,150,255)); return im
def moon(r):
    n=int(r*2.4); m=Image.new('L',(n,n),0); d=ImageDraw.Draw(m); c=n/2; d.ellipse([c-r,c-r,c+r,c+r],fill=255); d.ellipse([c-r*.45,c-r*1.12,c+r*1.35,c+r*.68],fill=0)
    im=Image.new('RGBA',(n,n),GOLD); im.putalpha(m); return im
def fit(p,t,w,s):
    f=ImageFont.truetype(p,s)
    while f.getlength(t)>w: s-=2; f=ImageFont.truetype(p,s)
    return f,s
def logo(a,b,W=1400,H=760,tip=0,ratio=.70):
    base=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(base); m=Image.new('L',(W,H),0); md=ImageDraw.Draw(m)
    f,s=fit(a,'Bloomworks',W-150,340); g,z=fit(b,'Witch of Moonwell',int(W*ratio),150); y1,y2=470,650; cx=W/2
    md.text((cx,y1),'Bloomworks',font=f,anchor='ms',fill=255); md.text((cx,y2),'Witch of Moonwell',font=g,anchor='ms',fill=255)
    ramp=Image.new('RGBA',(W,H)); rp=ramp.load()
    for y in range(H):
        t=min(1,max(0,(y-230)/(y1-230))); c=tuple(int(q+(r-q)*t) for q,r in zip((255,250,240),(255,205,232)))+(255,)
        if y>y1+75: c=(255,247,232,255)
        for x in range(W): rp[x,y]=c
    art=Image.new('RGBA',(W,H),(0,0,0,0)); art.paste(ramp,(0,0),m)
    x0=cx-f.getlength('Bloomworks')/2; h=hat(int(s*.62)).rotate(16,resample=Image.BICUBIC,expand=True)
    bb=f.getbbox('B',anchor='ls'); art.alpha_composite(h,(max(0,int(x0+(bb[0]+bb[2])/2-h.width*.56)),int(y1+bb[1]-h.height*.72+tip)))
    M=moon(z*.42); lx=cx-g.getlength('Witch of Moonwell')/2; art.alpha_composite(M,(int(lx-M.width-14),int(y2-z*.72)))
    ad=ImageDraw.Draw(art); rx=cx+g.getlength('Witch of Moonwell')/2
    for px,py,r in [(rx+48,y2-z*.32,30),(rx+92,y2-z*.68,16),(cx+f.getlength('Bloomworks')*.40,y1-s*.80,26),(cx+f.getlength('Bloomworks')*.455,y1-s*.66,14)]: ad.polygon(star(px,py,r),fill=GOLD)
    al=art.getchannel('A'); o=al
    for k in range(2): o=o.filter(ImageFilter.MaxFilter(13))
    o=o.filter(ImageFilter.GaussianBlur(1.5)).point(lambda v:min(255,int(v*1.6)))
    out=Image.new('RGBA',(W,H),(0,0,0,0)); e=Image.new('RGBA',(W,H),P); e.putalpha(o); sh=Image.new('RGBA',(W,H),P); sh.putalpha(o.filter(ImageFilter.GaussianBlur(16)).point(lambda v:int(v*.8)))
    for q in (sh,e,art): out.alpha_composite(q)
    return out

UI=Path(__file__).resolve().parents[1]/'assets/ui'; FONT=str(Path(__file__).parent/'fonts/BerkshireSwash-Regular.ttf')
L=logo(FONT,FONT); L=L.crop(L.getchannel('A').point(lambda v:255 if v>8 else 0).getbbox()); L.save(UI/'logo.png')
# The boot picture: the title's own view (tools/boot_view.jpg, photographed in the game), hazy, with the line that scripts/ui/waking.gd fills.
B=Image.open(Path(__file__).parent/'boot_view.jpg').convert('RGB').resize((1600,900),Image.LANCZOS).filter(ImageFilter.GaussianBlur(5))
haze=Image.new('RGB',(1600,900)); d=ImageDraw.Draw(haze)
for y in range(900): d.line([(0,y),(1600,y)],fill=tuple(round(i+(j-i)*y/899) for i,j in zip((196,166,222),(92,62,128))))
B=Image.blend(B,haze,.42).convert('RGBA')
w=820; l=L.resize((w,round(L.height*w/L.width)),Image.LANCZOS); B.alpha_composite(l,((1600-w)//2,215))
d=ImageDraw.Draw(B); d.text((800,215+l.height+40),'The island is waking up',font=ImageFont.truetype(str(UI/'fonts/MarcellusSC-Regular.ttf'),28),anchor='ma',fill=(255,246,228,255),stroke_width=3,stroke_fill=P)
bar=Image.new('RGBA',(1600,900),(0,0,0,0)); ImageDraw.Draw(bar).rounded_rectangle([558,698,1042,712],7,fill=P[:3]+(140,)); B.alpha_composite(bar)
B.convert('RGB').save(UI/'boot.png',optimize=True)
print(L.size)
