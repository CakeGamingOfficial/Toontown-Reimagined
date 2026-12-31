# A little painting kit for our own clothes. Everything is drawn wide (2048 x 1024) and squeezed to a square,
# because a Toon's body stretches the picture sideways. The front's middle is x=0; so is the back's.
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import math,random
W,H=2048,1024; C='assets/toons/clothes/catalog/'; CREAM,GOLD,WHITE,BLACK=(255,246,222),(255,200,54),(252,252,250),(44,42,58)
def dk(c,k): return tuple(int(max(0,min(255,v*k))) for v in c)
def mix(a,b,t): return tuple(int(p+(q-p)*t) for p,q in zip(a,b))
def ink(c): return mix(dk(c,.36),(46,28,44),.35)
def smooth(P,n=8,closed=True):          # a rounded line through the points
    k=len(P); out=[]
    for i in range(k if closed else k-1):
        a,b,c,d=[P[(i+j)%k] if closed else P[min(max(i+j,0),k-1)] for j in(-1,0,1,2)]
        for s in range(n):
            t=s/n; out.append(tuple(.5*(2*b[m]+(c[m]-a[m])*t+(2*a[m]-5*b[m]+4*c[m]-d[m])*t*t+(3*b[m]-a[m]-3*c[m]+d[m])*t**3) for m in(0,1)))
    return out if closed else out+[P[-1]]
def oval(x,y,rx,ry=None,rot=0,n=40):
    ry=ry or rx; r=math.radians(rot); return [(x+rx*math.cos(a)*math.cos(r)-ry*math.sin(a)*math.sin(r),y+rx*math.cos(a)*math.sin(r)+ry*math.sin(a)*math.cos(r)) for a in[i*2*math.pi/n for i in range(n)]]
def star(x,y,r,q=.46,k=5,rot=0): return [(x+(r if i%2==0 else r*q)*math.sin(math.pi*i/k+rot),y-(r if i%2==0 else r*q)*math.cos(math.pi*i/k+rot)) for i in range(2*k)]
def turn(P,x,y,a=0,s=1): r=math.radians(a); return [(x+s*(p[0]*math.cos(r)-p[1]*math.sin(r)),y+s*(p[0]*math.sin(r)+p[1]*math.cos(r))) for p in P]
def fat(P,w):                           # a line with thickness, as a shape
    L,R=[],[]
    for i,p in enumerate(P):
        a,b=P[max(i-1,0)],P[min(i+1,len(P)-1)]; l=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; q=w[min(i*len(w)//len(P),len(w)-1)] if isinstance(w,(list,tuple)) else w; nx,ny=-(b[1]-a[1])/l*q/2,(b[0]-a[0])/l*q/2; L.append((p[0]+nx,p[1]+ny)); R.append((p[0]-nx,p[1]-ny))
    return L+R[::-1]
class Cloth:
    def __init__(s,base,seed=1): s.g=Image.new('RGB',(W,H),base); s.f=Image.new('RGBA',(W,H)); s.b=Image.new('RGBA',(W,H)); s.r=random.Random(seed); s.base=base
    def put(s,on,P,c,o=9,soft=1,drop=1,line=None):      # one shape with soft shading, a dark edge and a small shadow
        if on=='g':                                     # the cloth itself goes all the way round
            for k in(-W,0,W):
                if max(p[0] for p in P)+k>-W/2-40 and min(p[0] for p in P)+k<W/2+40: s._put(s.g,[(p[0]+k,p[1]) for p in P],c,o,soft,drop,line)
        elif on=='fb': s._put(s.f,P,c,o,soft,drop,line); s._put(s.b,P,c,o,soft,drop,line)
        else: s._put(s.f if on=='f' else s.b,P,c,o,soft,drop,line)
    def _put(s,im,P,c,o,soft,drop,line):
        P=[(p[0]+W/2,p[1]) for p in P]; pad=46; x0,y0=int(min(p[0] for p in P))-pad,int(min(p[1] for p in P))-pad; w,h=int(max(p[0] for p in P))+pad-x0,int(max(p[1] for p in P))+pad-y0
        if w<=0 or h<=0: return
        Q=[(p[0]-x0,p[1]-y0) for p in P]; m=Image.new('L',(w,h)); ImageDraw.Draw(m).polygon(Q,fill=255); px=Image.new('RGBA',(w,h))
        if drop: d=ImageChops.offset(m,7,15).filter(ImageFilter.GaussianBlur(10)).point(lambda v:int(v*.34*drop)); d.paste(0,(0,0,w,10)); px=Image.merge('RGBA',[Image.new('L',(w,h),v) for v in(36,22,48)]+[d])
        body=Image.new('RGB',(w,h),c)
        if soft:
            q=max(6,min(26,min(w,h)/9)); a=m.filter(ImageFilter.GaussianBlur(q)); sh=ImageChops.subtract(m,ImageChops.offset(a,int(-q*.7),int(-q*.9))).point(lambda v:int(v*.62*soft)); hi=ImageChops.subtract(m,ImageChops.offset(a,int(q*.8),int(q))).point(lambda v:int(v*.5*soft))
            body.paste(Image.new('RGB',(w,h),mix(dk(c,.66),(70,40,110),.14)),(0,0),sh); body.paste(Image.new('RGB',(w,h),mix(c,(255,255,246),.72)),(0,0),hi)
        px.paste(body,(0,0),m)
        if o: ImageDraw.Draw(px).line(Q+Q[:2],fill=(line or ink(c))+(255,),width=o,joint='curve')
        if im.mode=='RGB': im.paste(px.convert('RGB'),(x0,y0),px.split()[3])
        else:
            box=(max(x0,0),max(y0,0),min(x0+w,W),min(y0+h,H))
            if box[2]<=box[0] or box[3]<=box[1]: return
            cut=im.crop(box); cut.alpha_composite(px.crop((box[0]-x0,box[1]-y0,box[2]-x0,box[3]-y0))); im.paste(cut,box[:2])
    def ball(s,on,x,y,r,c,o=7,shine=True):
        s.put(on,oval(x,y,r),c,o)
        if shine: s.put(on,oval(x-r*.34,y-r*.38,r*.26,r*.17,-35,14),mix(c,(255,255,255),.8),0,0,0)
    def tube(s,on,P,w,c,o=8,drop=1): s.put(on,fat(P,w),c,o,1,drop)
    def line(s,on,P,c,w=8): s.put(on,fat(P,w),c,0,0,0)
    def band(s,y0,y1,c,o=9,on='g'): s.put(on,[(-W,y0),(W,y0),(W,y1),(-W,y1)],c,o,.7,1)
    def bumps(s,y0,y1,c,n,d,on='g',up=False):          # a band with a scalloped edge
        P=[]; k=-1 if up else 1; e=y0 if up else y1
        for i in range(n*8+1): x=-W/2+W*i/(n*8); P.append((x,e+k*d*abs(math.sin(math.pi*i/8))))
        o=y1 if up else y0; s.put(on,[(-W/2-60,o)]+[(-W/2-60,e)]+P+[(W/2+60,e),(W/2+60,o)],c,9)
    def stitch(s,on,P,c,w=5,g=22):
        for a,b in zip(P,P[1:]):
            l=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(1,int(l/(2*g)))
            for i in range(n): t,u=i/n,(i+.55)/n; s.line(on,[(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t),(a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u)],c,w)
    def blob(s,x,y,rx,ry,k,j=.18): return smooth([(x+rx*(1+s.r.uniform(-j,j))*math.cos(a),y+ry*(1+s.r.uniform(-j,j))*math.sin(a)) for a in[i*2*math.pi/k for i in range(k)]])
    def flat(s):
        im=s.g.copy(); b=ImageChops.offset(s.b,W//2,0); im.paste(b.convert('RGB'),(0,0),b.split()[3]); im.paste(s.f.convert('RGB'),(0,0),s.f.split()[3]); return im
def folds(im,strength,seed,top=.0):     # soft creases that fan up from the hem
    r=random.Random(seed); w,h=im.size; m=Image.new('L',(w//4,h//4),128); d=ImageDraw.Draw(m)
    for i in range(9):
        x=(i+r.uniform(.2,.8))*w/36; y=h/4*r.uniform(top+.35,top+.62); e=x+r.uniform(-14,14); d.line([(e,y),(x,h/4)],fill=128-int(70*strength),width=5); d.line([(e+7,y+4),(x+8,h/4)],fill=128+int(80*strength),width=5)
    m=m.filter(ImageFilter.GaussianBlur(5)).resize((w,h),Image.BICUBIC); lo=m.point(lambda v:min(255,int(255-(128-v)*2)) if v<128 else 255); hi=m.point(lambda v:max(0,(v-128)*2)); im=ImageChops.multiply(im,Image.merge('RGB',(lo,lo,lo))); im.paste(Image.new('RGB',(w,h),(255,255,250)),(0,0),hi.point(lambda v:int(v*.6))); return im
def finish(im,src,middle,lift,path,size,seed=3,crease=.5,over=False):
    im=folds(im,crease,seed); im=ImageChops.offset(im,int((middle-.5)*im.size[0]),0).resize((1024,1024),Image.LANCZOS)
    if over: im=im.rotate(180)          # a skirt's picture is kept upside down: its hem is at the top
    s=Image.open(C+src).convert('L').resize((1024,1024),Image.BICUBIC).filter(ImageFilter.GaussianBlur(16)); s=s.point(lambda v:int(255*(lift+(1-lift)*v/255)))
    ImageChops.multiply(im,Image.merge('RGB',(s,s,s))).resize((size,size),Image.LANCZOS).save(path)
def shirt(c,path): finish(c.flat(),'desat_shirt_1.png',.94,.66,path+'_shirt.png',512)
def shorts(c,path): finish(c.flat(),'desat_shorts_1.png',.52,.6,path+'_shorts.png',512,5,.4)
def skirt(c,path): finish(c.flat(),'desat_skirt_1.png',.97,.66,path+'_skirt.png',512,6,.3,True)
def sleeve(c,path): finish(c.flat(),'desat_sleeve_1.png',.5,.62,path+'_sleeve.png',256,7,.2)
def plain_sleeve(path,base,cuff,extra=None,y=800,seed=2):
    c=Cloth(base,seed)
    if extra: extra(c)
    if cuff: c.band(y,H+60,cuff,16)
    sleeve(c,path)
