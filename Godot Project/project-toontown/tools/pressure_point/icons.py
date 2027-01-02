"""Draws the battle badges of The Pressure Point over the steel gear and the Toons' splat that the other badges have: icons.py assets/gui/effects [a sheet to look at]"""
import sys,math
from PIL import Image,ImageDraw,ImageFilter
D=sys.argv[1]; K=4; N=256*K; INK=(27,24,38,255)
P=lambda *q:[(x*K,y*K) for x,y in q]
def disc(a,b):
    im=Image.open(D+'/redline.png').convert('RGBA').resize((N,N),Image.LANCZOS); g=Image.new('RGBA',(N,N)); d=ImageDraw.Draw(g)
    for i in range(78*K,0,-2): t=i/(78.0*K); d.ellipse([N/2-i,N/2-i,N/2+i,N/2+i],fill=tuple(int(b[k]+(a[k]-b[k])*t) for k in range(3))+(255,))
    im.alpha_composite(g); return im
def draw(im,f,w=7):
    """the shapes, with an ink line around all of them"""
    l=Image.new('RGBA',(N,N)); f(ImageDraw.Draw(l)); a=l.split()[3].filter(ImageFilter.MaxFilter(3)).resize((N//4,N//4)).filter(ImageFilter.MaxFilter(w|1)).resize((N,N),Image.BICUBIC); im.paste(INK,(0,0),a); im.alpha_composite(l)
C=lambda d,x,y,r,c:d.ellipse([(x-r)*K,(y-r)*K,(x+r)*K,(y+r)*K],fill=c)
def cloud(d,x,y,s,c=(250,252,255,255),c2=(196,206,226,255)):
    B=[(-24,6,17),(-6,-8,22),(17,-2,19),(28,10,13),(0,12,18)]
    for a,b,r in B: C(d,x+a*s,y+b*s+4*s,r*s,c2)
    for a,b,r in B: C(d,x+a*s,y+b*s,r*s*.93,c)
def dial(d,x,y,r,deg):
    C(d,x,y,r,(212,128,62,255)); C(d,x,y,r*.84,(255,248,226,255))
    for lo,hi,c in((-120,-30,(96,186,96)),(-30,50,(246,190,60)),(50,120,(232,66,44))): d.arc([(x-r*.74)*K,(y-r*.74)*K,(x+r*.74)*K,(y+r*.74)*K],lo-90,hi-90,fill=c+(255,),width=int(r*.2*K))
    a=math.radians(deg-90); u,v=math.cos(a),math.sin(a); d.polygon(P((x+u*r*.7,y+v*r*.7),(x-v*r*.1-u*r*.12,y+u*r*.1-v*r*.12),(x+v*r*.1-u*r*.12,y-u*r*.1-v*r*.12)),fill=INK); C(d,x,y,r*.14,INK)
def save(im,n): im=im.resize((256,256),Image.LANCZOS); im.save('%s/%s.png'%(D,n)); return im
S=[]
im=disc((122,60,16),(232,150,52)); draw(im,lambda d:dial(d,128,128,54,35)); S.append(save(im,'heat_up'))
im=disc((96,12,18),(214,50,40)); draw(im,lambda d:[d.polygon(P((98,178),(104,128),(152,128),(158,178)),fill=(104,108,124,255)),d.rectangle(P((94,120),(162,134)),fill=(212,128,62,255)),cloud(d,126,92,1.15)]); S.append(save(im,'let_off'))
def pipe(d):
    for x0,x1 in((62,112),(144,194)): d.rectangle(P((x0,118),(x1,158)),fill=(214,126,62,255)); d.rectangle(P((x0,123),(x1,131)),fill=(246,176,112,255))
    d.polygon(P((112,118),(122,126),(114,136),(124,146),(112,158)),fill=(214,126,62,255)); d.polygon(P((144,118),(134,128),(142,138),(133,148),(144,158)),fill=(214,126,62,255))
    for x in(70,186): d.rectangle(P((x-7,110),(x+7,166)),fill=(170,92,44,255))
    cloud(d,128,92,.95); cloud(d,128,170,.5)
im=disc((96,12,18),(206,62,40)); draw(im,pipe); S.append(save(im,'pipe_burst'))
im=Image.open(D+'/toon.png').convert('RGBA').resize((N,N),Image.LANCZOS)
def crack(d):
    d.rounded_rectangle(P((82,86),(174,172)),14*K,fill=(132,138,156,255)) if hasattr(d,'rounded_rectangle') else d.rectangle(P((82,86),(174,172)),fill=(132,138,156,255)); d.rectangle(P((90,94),(166,104)),fill=(176,182,200,255))
    for x in(94,162):
        for y in(114,160): C(d,x,y,5,(212,128,62,255))
    d.line(P((132,84),(118,108),(138,124),(120,146),(132,174)),fill=INK,width=8*K); d.line(P((138,124),(156,134)),fill=INK,width=6*K)
    for x,y,s in((92,68,1.0),(128,56,1.25),(164,68,1.0)): d.polygon(P((x,y-17*s),(x+10*s,y+4*s),(x-10*s,y+4*s)),fill=(96,200,250,255)); C(d,x,y+5*s,10.4*s,(96,200,250,255)); C(d,x-3*s,y+5*s,3*s,(225,246,255,255))
draw(im,crack); S.append(save(im,'crack_up'))
if len(sys.argv)>2:
    q=Image.new('RGB',(1024,256),(120,150,120)); [q.paste(x,(i*256,0),x) for i,x in enumerate(S)]; q.save(sys.argv[2])
