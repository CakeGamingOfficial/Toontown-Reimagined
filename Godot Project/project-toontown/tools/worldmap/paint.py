"""Turns bake.gd's pictures into the Shticker Book's map: outlines round every place, and roads,
tunnels, scenery, a title and a frame on the land.
    python tools/worldmap/paint.py PICTURES ../../assets/gui/worldmap"""
import json,math,os,random,sys
from PIL import Image,ImageChops,ImageDraw,ImageFilter,ImageFont
HERE=os.path.dirname(os.path.abspath(__file__)); IN,OUT=sys.argv[1:3]; K=2; W,H=1600*K,1200*K; INK=(41,28,61)
FONT=os.path.join(HERE,'..','..','assets','toons','fonts','LilitaOne-Regular.ttf'); LAN=Image.LANCZOS
note=json.load(open(os.path.join(IN,'_map.json'))); AREAS={a['zone']:a for a in note['areas']}
hexc=lambda h:tuple(int(h[i:i+2],16) for i in(0,2,4)); mix=lambda a,b,t:tuple(int(x+(y-x)*t) for x,y in zip(a,b))
def sticker(name,side,line=0): return Image.open(os.path.join(IN,name+'.png')).convert('RGBA').resize((side,side),LAN)
def put(sheet,im,at,mid=(.5,.644)): sheet.alpha_composite(im,(max(0,int(at[0]-im.width*mid[0])),max(0,int(at[1]-im.height*mid[1]))))
def shade(sheet,at,rx,ry,dark=80):
    m=Image.new('L',(int(rx*2.6),int(ry*2.6)),0); ImageDraw.Draw(m).ellipse((rx*.3,ry*.3,rx*2.3,ry*2.3),fill=dark); m=m.filter(ImageFilter.GaussianBlur(ry*.14)); sheet.paste(INK,(int(at[0]-rx*1.3),int(at[1]-ry*1.3)),m)
def stroke(d,P,w,c):
    d.line(P,fill=c,width=int(w))
    for x,y in P: d.ellipse((x-w/2,y-w/2,x+w/2,y+w/2),fill=c)
def shaky(P,n,amp):
    """a straight-edged path drawn by hand"""
    out=[]
    for a,b in zip(P,P[1:]):
        L=max(1,int(math.hypot(b[0]-a[0],b[1]-a[1])/n)); out+=[(a[0]+(b[0]-a[0])*i/L+(q.uniform(-amp,amp) if i else 0),a[1]+(b[1]-a[1])*i/L+(q.uniform(-amp,amp) if i else 0)) for i in range(L)]
    return out+[P[-1]]
def outside(p,a,f=1.): return math.hypot(p[0]/K-a['at'][0],(p[1]/K-a['at'][1])*1.5)>a['size']*.5*f
def ribbon(P,w,sq=.72):
    """a street's outline with sharp corners. Across is narrower than along, as if seen from above at a slant."""
    L=[];R=[]
    for i,p in enumerate(P):
        g=lambda a,b:(lambda l:((b[0]-a[0])/l,(b[1]-a[1])/l))(math.hypot(b[0]-a[0],b[1]-a[1]) or 1)
        u=g(P[i-1],p) if i else g(p,P[1]); v=g(p,P[i+1]) if i<len(P)-1 else u; n=(-u[1]-v[1],u[0]+v[0]); l=math.hypot(*n) or 1; n=(n[0]/l,n[1]/l); k=w/2/max(.5,n[0]*-u[1]+n[1]*u[0])
        L.append((p[0]+n[0]*k,p[1]+n[1]*k*sq)); R.append((p[0]-n[0]*k,p[1]-n[1]*k*sq))
    return L+R[::-1]
q=random.Random(12); sheet=Image.open(os.path.join(IN,'_land.png')).convert('RGBA'); d=ImageDraw.Draw(sheet); LINE=(28,18,36)
near=lambda x,y,b,f=1.:abs(x-b['at'][0])<b['size']*.56*f and -.66*b['size']*f<y-b['at'][1]<.42*b['size']*f
paths=[[(x*K,y*K) for x,y in r['line']] for r in note['roads']]; along=[(a[0]+(b[0]-a[0])*t/12,a[1]+(b[1]-a[1])*t/12) for P in paths for a,b in zip(P,P[1:]) for t in range(13)]
wet=lambda x,y,m=0:any((lambda t:math.hypot(x-a-(c-a)*t,y-b-(e-b)*t)<w+m)(max(0,min(1,((x-a)*(c-a)+(y-b)*(e-b))/((c-a)**2+(e-b)**2)))) for a,b,c,e,w in note['waters'])
# rolling hills behind everything, like airbrushed humps with an ink top
def hill(x,y,w,h,c):
    n=40; T=[(x+w*(i/n-.5),y-h*math.sin(math.pi*i/n)**.8+math.sin(i*1.9)*h*.03) for i in range(n+1)]; m=Image.new('L',sheet.size,0); ImageDraw.Draw(m).polygon(T,fill=255)
    box=(int(x-w/2-4),int(y-h*1.15),int(x+w/2+4),int(y+4)); m=m.crop(box); g=Image.new('L',(1,m.height)); [g.putpixel((0,i),int(235*max(0,1-i/m.height)**1.1)) for i in range(m.height)]
    sheet.paste(c,box[:2],ImageChops.multiply(m,g.resize(m.size))); stroke(ImageDraw.Draw(sheet),T[3:-3],3*K,LINE)
for x,y,w,h,c in((560,520,170,46,(134,208,84)),(660,560,120,34,(150,220,92)),(905,560,130,40,(128,200,84)),(985,560,110,30,(160,206,104)),(330,745,130,34,(196,206,92)),(420,730,120,38,(160,208,86)),(935,1060,150,38,(110,190,74)),(1240,1085,150,38,(116,196,76)),(600,905,110,32,(130,204,80)),(320,960,110,28,(130,170,110)),(1500,1000,130,36,(128,190,80)),(280,1120,150,36,(134,204,84)),(1420,840,1,1,(0,0,0))):
    if w>1: hill(x*K,y*K,w*K,h*K,c)
# little ink ticks in the grass
for _ in range(900):
    x,y=q.uniform(60,1540),q.uniform(200,1150)
    if wet(x,y,14) or any(near(x,y,b,1.02) for b in note['areas']) or any(math.hypot(x*K-a,y*K-b)<30*K for a,b in along): continue
    if q.random()<.16: c=mix(sheet.getpixel((int(x*K),int(y*K)))[:3],LINE,.42); [d.line([(x*K+o*K,y*K),(x*K+(o*1.7)*K,(y-q.uniform(5,8))*K)],fill=c,width=int(1.6*K)) for o in(-3,0,3)]
# streets
tone=lambda r,k:hexc(AREAS[r['to'] if k and r['to'] else r['from']]['road'])
for r,P in zip(note['roads'],paths):
    g=(r['gate'][0]*K,r['gate'][1]*K); best=(9e9,0,0)
    for i,(a,b) in enumerate(zip(P,P[1:])):
        for t in range(41):
            e=math.hypot(a[0]+(b[0]-a[0])*t/40-g[0],a[1]+(b[1]-a[1])*t/40-g[1])
            if e<best[0]: best=(e,i,t/40)
    _,i,t=best; a,b=P[i],P[i+1]; m=(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t); parts=[(P[:i+1]+[m],0),([m]+P[i+1:],1)] if r['to'] else [(P,0)]
    for Q,k in parts:
        Q=[p for j,p in enumerate(Q) if not j or math.hypot(p[0]-Q[j-1][0],p[1]-Q[j-1][1])>2]
        if len(Q)<2: continue
        c=tone(r,k); E=ribbon(Q,34*K); E=shaky(E+E[:1],14*K,.9*K); d.polygon(E,fill=c); I=ribbon(Q,17*K); d.polygon(I,fill=mix(c,(255,255,255),.26)); d.line(E+E[:1],fill=LINE,width=int(3.4*K),joint='curve')
        for x,y in E: d.ellipse((x-1.7*K,y-1.7*K,x+1.7*K,y+1.7*K),fill=LINE)
# scenery, back to front
spots=[]
for a in note['areas']:
    if not a['scenery']: continue
    n=0
    for _ in range(700):
        t=q.uniform(0,6.283); f=q.uniform(.56,.8)*a['size']; x,y=a['at'][0]+f*math.cos(t),a['at'][1]+f*math.sin(t)*.8
        if n>=5: break
        if not(60<x<1540 and 175<y<1140) or wet(x,y,20) or any(math.hypot(x*K-u,y*K-v)<40*K for u,v in along) or any(math.hypot(x-u,y-v)<50 for u,v,s in spots) or any(near(x,y,b,1.) for b in note['areas']): continue
        spots.append((x,y,a['scenery'])); n+=1
for x,y,s in sorted(spots,key=lambda v:v[1]): shade(sheet,(x*K,(y+3)*K),22*K,8*K,80); put(sheet,sticker(s,104*K),(x*K,y*K))
for r in note['roads']:
    x,y=r['gate'][0]*K,r['gate'][1]*K; shade(sheet,(x,y+14*K),34*K,12*K,110); put(sheet,sticker('tunnel' if r['to'] else 'roadworks',(108 if r['to'] else 112)*K),(x,y+(16 if r['to'] else 8)*K))
for x,y,s in((1345,548,86),(1520,505,72),(520,600,66)): put(sheet,sticker('sailboat',s*K),(x*K,y*K))
def words(im,xy,text,px,fill,edge=INK,line=5):
    f=ImageFont.truetype(FONT,int(px*K)); d=ImageDraw.Draw(im); b=f.getbbox(text); w,h=b[2],b[3]; x,y=xy[0]*K-w/2,xy[1]*K-h/2; r=line*K
    m=Image.new('L',(w+4*r,h+4*r),0); ImageDraw.Draw(m).text((2*r,2*r),text,font=f,fill=255); fat=m
    for _ in range(int(r)//4+1): fat=fat.filter(ImageFilter.MaxFilter(9))
    im.paste(edge,(int(x-2*r),int(y-2*r+3*K)),fat); im.paste(edge,(int(x-2*r),int(y-2*r)),fat); im.paste(fill,(int(x-2*r),int(y-2*r)),m)
# title ribbon
d=ImageDraw.Draw(sheet); cx,cy=800,74; k=lambda P:[(x*K,y*K) for x,y in P]
bow=lambda x:-10*(1-((x-cx)/212)**2)
def band(x0,x1,h,dy=0): X=[x0+(x1-x0)*i/40 for i in range(41)]; return [(x,cy-h+bow(x)+dy) for x in X]+[(x,cy+h+bow(x)+dy) for x in X[::-1]]
for s in(-1,1):
    T=[(cx+s*170,cy-14),(cx+s*268,cy-8),(cx+s*242,cy+22),(cx+s*268,cy+52),(cx+s*170,cy+46)]; d.polygon(k(T),fill=(196,38,60)); d.line(k(T+T[:1]),fill=INK,width=5*K,joint='curve'); F=[(cx+s*170,cy+34),(cx+s*211,cy+37),(cx+s*170,cy+50)]; d.polygon(k(F),fill=INK)
B=band(cx-212,cx+212,36); d.polygon(k(B),fill=(240,66,80)); d.line(k(B+B[:2]),fill=INK,width=6*K,joint='curve')
for h in(-28,28): d.line(k([(x,cy+h+bow(x)) for x in range(cx-202,cx+203,4)]),fill=(255,214,72),width=4*K,joint='curve')
words(sheet,(cx,cy-10),'TOONTOWN',56,(255,240,150))
# places, for the book and for one whole picture
os.makedirs(OUT,exist_ok=True); whole=sheet.copy()
for a in sorted(note['areas'],key=lambda a:a['at'][1]):
    s=int(a['size']*1.25*K); at=(a['at'][0]*K,a['at'][1]*K); [shade(im,(at[0],at[1]+8*K),a['size']*.5*K,a['size']*.35*K,70) for im in(sheet,)]; put(whole,sticker(a['picture'],s),at)
    n=int(a['size']*1.45); sticker(a['picture'],n,2.3).save(os.path.join(OUT,a['picture']+'.png'))
sticker('fog',400,3).save(os.path.join(OUT,'fog.png')); p=sticker('pin',512,14); p.crop(p.getbbox()).resize((80,int(80*(p.getbbox()[3]-p.getbbox()[1])/(p.getbbox()[2]-p.getbbox()[0]))),LAN).save(os.path.join(OUT,'pin.png'))
def frame(im):
    """fades out in brushy strokes, so it looks painted straight onto the page"""
    m=Image.new('L',(W//4,H//4),0); D=ImageDraw.Draw(m); w,h=m.size
    for _ in range(420):
        t=q.random(); i=q.uniform(9,17); s=q.uniform(12,26); x,y=q.choice(((t*w,i),(t*w,h-i),(i,t*h),(w-i,t*h))); x=min(max(x,i),w-i); y=min(max(y,i),h-i); D.ellipse((x-s*.75 if 0 else max(3,x-s),max(3,y-s*.6),min(w-3,x+s),min(h-3,y+s*.6)),fill=255)
    D.rectangle((14,14,w-14,h-14),fill=255); m=m.filter(ImageFilter.GaussianBlur(1.6)).resize((W,H),Image.BICUBIC); im=im.copy(); im.putalpha(m); return im
frame(sheet).resize((1600,1200),LAN).save(os.path.join(OUT,'land.webp'),quality=94,method=4)
whole.convert('RGB').resize((1200,900),LAN).save(os.path.join(OUT,'whole.jpg'),quality=88)
