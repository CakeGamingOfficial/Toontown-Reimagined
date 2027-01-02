"""Draws the street map cards for the streets that never had one.

    python street_maps.py <project folder> <output folder> [barnyard haywire pitchfork sleep hickory driftwood smore pancake pipeline tape]

Needs Pillow. North on a card is -Z in the scene. SPAN is what each card covers:
middle x, middle z and width, and _CORNER in scenes/quests/quest_map.gd must match.
"""
import json,math,os,random,sys
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops
ROOT,OUT=sys.argv[1],sys.argv[2]; HERE=os.path.dirname(os.path.abspath(__file__))
SIZE,SS=1024,3; N=SIZE*SS
SPAN={7100:(40,132,500),7200:(-104,184,640),7300:(129,250,690),9300:(28,30,640),19100:(0,0,380),1400:(10,4,472),19200:(-20,0,400),19300:(20,3,380),20100:(182,-162,600),20200:(-190,-170,560),20400:(0,0,3520)}
LEAN=.42  # how far a roof stands above its walls, for each unit of height
FARM=ROOT+'/assets/neighborhoods/funny_farm/'
FONT=ROOT+'/assets/toons/fonts/ImpressBT.ttf'
def hx(s): return tuple(int(s[i:i+2],16) for i in(0,2,4))
def sh(c,k): return tuple(max(0,min(255,int(v*k))) for v in c)
class Card:
    def __init__(s,zone):
        s.x,s.z,s.w=SPAN[zone]; s.k=N/s.w; s.im=Image.new('RGBA',(N,N),(0,0,0,0)); s.d=ImageDraw.Draw(s.im); s.later=[]
    def p(s,x,z,y=0): return ((x-s.x)*s.k+N/2,(z-s.z-y*LEAN)*s.k+N/2)
    def poly(s,pts,c,y=0,line=None,lw=.5):
        q=[s.p(a,b,y) for a,b in pts]; s.d.polygon(q,fill=c)
        if line: s.d.line(q+[q[0]],fill=line,width=max(1,int(lw*s.k)),joint='curve')
    def rect(s,r,c,grow=0): s.poly([(r[0]-grow,r[2]-grow),(r[1]+grow,r[2]-grow),(r[1]+grow,r[3]+grow),(r[0]-grow,r[3]+grow)],c)
    def disc(s,x,z,r,c,y=0,line=None,lw=.6):
        a,b=s.p(x,z,y); q=r*s.k; s.d.ellipse((a-q,b-q,a+q,b+q),fill=c,outline=line,width=max(1,int(lw*s.k)))
    def line(s,pts,c,w,y=0): s.d.line([s.p(a,b,y) for a,b in pts],fill=c,width=max(1,int(w*s.k)),joint='curve')
    def block(s,pts,h,roof,wall,ridge=None,y=0):
        """A house from its footprint: the walls that face south, then the roof."""
        area=sum(a[0]*b[1]-b[0]*a[1] for a,b in zip(pts,pts[1:]+pts[:1]))
        if area<0: pts=pts[::-1]
        for a,b in zip(pts,pts[1:]+pts[:1]):
            if a[0]-b[0]>.05:   # faces the bottom of the card
                q=[s.p(*a,y),s.p(*b,y),s.p(*b,y+h),s.p(*a,y+h)]; s.d.polygon(q,fill=sh(wall,.95))
        s.poly(pts,roof,y+h)
        if ridge:
            m=lambda a,b:((a[0]+b[0])/2,(a[1]+b[1])/2); i=0 if ridge=='a' else 1; P=pts[i:]+pts[:i]
            s.poly([m(P[0],P[1]),P[1],P[2],m(P[2],P[3])],sh(roof,.8),y+h)
        s.d.line([s.p(*a,y+h) for a in pts+pts[:1]],fill=sh(roof,.62),width=max(1,int(.45*s.k)),joint='curve')
    def add(s,z,f,*a): s.later.append((z,len(s.later),f,a))
    def flush(s):
        for z,i,f,a in sorted(s.later,key=lambda r:r[:2]): f(*a)
        s.later=[]
    def tree(s,x,z,c,r=5):
        s.disc(x+.6,z+1.0,r*.95,(0,0,0,0) if 0 else sh(c,.45)); 
        for a,b,q,k in((0,0,1,.78),(-.28,-.2,.66,1.0),(.3,-.1,.55,.92),(-.1,.32,.5,.9),(-.3,-.34,.3,1.18)): s.disc(x+a*r,z+b*r,q*r,sh(c,k),1.5)
    def mask(s): return s.im.getchannel('A')
def tri(m,s,f): ImageDraw.Draw(m).polygon([s.p(f[i],f[i+1]) for i in(0,2,4)],fill=255)
def grow(m,px):
    """Widens a shape by px and rounds its corners."""
    small=m.resize((N//6,N//6)); k=max(1,int(px/6)); small=small.filter(ImageFilter.GaussianBlur(k*.62)); return small.point(lambda v:255 if v>16 else 0).filter(ImageFilter.GaussianBlur(3)).resize((N,N),Image.BICUBIC).point(lambda v:max(0,min(255,(v-108)*7)))
def plate(s,rects,discs,col,edge,px,speck):
    m=Image.new('L',(N,N),0); d=ImageDraw.Draw(m)
    for r in rects: d.rectangle((*s.p(r[0],r[2]),*s.p(r[1],r[3])),fill=255)
    for x,z,r in discs: a,b=s.p(x,z); q=r*s.k; d.ellipse((a-q,b-q,a+q,b+q),fill=255)
    m=grow(m,px*s.k); lip=ImageChops.offset(m,0,int(3.2*s.k)); s.im.paste(Image.new('RGBA',(N,N),edge+(255,)),(0,0),lip)
    face=Image.new('RGBA',(N,N),col+(255,)); speck(s,ImageDraw.Draw(face)); s.im.paste(face,(0,0),m); return m
def finish(s,badges,name):
    a=s.mask(); g=ImageChops.offset(a,0,int(N*.006)).resize((SIZE,SIZE)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(SIZE*.017)).point(lambda v:int(v*.85))
    o=Image.new('RGBA',(SIZE,SIZE),(0,0,0,0)); o.putalpha(g); body=s.im.resize((SIZE,SIZE),Image.LANCZOS); o=Image.alpha_composite(o,body)
    for f,x,z in badges:
        b=f(); px,py=s.p(x,z); px,py=px/SS,py/SS; q=Image.new('RGBA',(SIZE,SIZE),(0,0,0,0)); q.paste(b,(int(max(4,min(SIZE-4-b.width,px-b.width/2))),int(max(4,min(SIZE-4-b.height,py-b.height/2)))))
        g=Image.new('RGBA',(SIZE,SIZE),(0,0,0,0)); g.putalpha(q.getchannel('A').filter(ImageFilter.GaussianBlur(5)).point(lambda v:int(v*.7))); o=Image.alpha_composite(Image.alpha_composite(o,g),q)
    o.save(OUT+'/'+name); print(name)
# signs at the tunnels
def words(d,x,y,t,size,fill,line,lw): d.text((x,y),t,font=ImageFont.truetype(FONT,size),fill=fill,stroke_width=lw,stroke_fill=line,anchor='mm')
def farm_sign():
    im=Image.new('RGBA',(600,520),(0,0,0,0)); d=ImageDraw.Draw(im); R=hx('c8342b'); W=hx('fff6e2')
    B=[(60,500),(60,250),(120,130),(300,30),(480,130),(540,250),(540,500)]; d.polygon(B,fill=R)
    for x in range(110,540,50): d.line((x,130,x,500),fill=sh(R,.86),width=5)
    d.line([(40,262),(112,122),(300,18),(488,122),(560,262)],fill=hx('6b4a35'),width=34,joint='curve'); d.line([(60,250),(60,500),(540,500),(540,250)],fill=W,width=16,joint='curve')
    d.ellipse((255,92,345,182),fill=hx('4a2f22'),outline=W,width=12); d.line((300,92,300,182),fill=W,width=8); d.line((255,137,345,137),fill=W,width=8)
    d.rounded_rectangle((14,212,586,442),36,fill=hx('f7c948'),outline=hx('7a4a1e'),width=14)
    words(d,300,275,'FUNNY',118,W,hx('a5271f'),12); words(d,300,378,'FARM',118,W,hx('a5271f'),12); return im.resize((104,90),Image.LANCZOS)
def dream_sign():
    im=Image.new('RGBA',(680,460),(0,0,0,0)); d=ImageDraw.Draw(im); C=hx('6d5fc0')
    for c,g in((hx('3c3280'),14),(C,0)):
        for x,y,r in((130,250,110),(250,150,120),(410,140,125),(550,240,115),(240,310,120),(400,320,125),(330,230,150)): d.ellipse((x-r-g,y-r-g,x+r+g,y+r+g),fill=c)
    M=hx('ffe27a'); m=Image.new('L',im.size,0); q=ImageDraw.Draw(m); q.ellipse((265,45,405,185),fill=255); q.ellipse((305,30,435,160),fill=0); im.paste(M,(0,0),m)
    for x,y,r in((180,150,22),(480,110,26),(545,185,16),(235,85,14)): d.polygon([(x+(r if i%2==0 else r*.42)*math.sin(i*math.pi/5),y-(r if i%2==0 else r*.42)*math.cos(i*math.pi/5)) for i in range(10)],fill=hx('fff3b8'))
    d.rounded_rectangle((18,212,662,344),50,fill=hx('8f82e0'),outline=hx('ffe27a'),width=12); words(d,340,278,'DREAMLAND',106,hx('fff3b8'),hx('3c3280'),11); return im.resize((118,80),Image.LANCZOS)
# parts the farm streets share
def pond(s,x,z,r,ring,walk):
    s.disc(x,z,r,walk,line=sh(walk,.75)); s.disc(x,z,r*.76,ring); s.disc(x,z,r*.55,hx('8a5a34')); s.disc(x,z,r*.51,hx('49b2e4')); s.disc(x-r*.08,z-r*.08,r*.34,hx('6cc8f0'))
    for a in range(4): c,q=math.cos(a*math.pi/2),math.sin(a*math.pi/2); s.line([(x+c*r*.72,z+q*r*.72),(x+c*r*.40,z+q*r*.40)],hx('b07a45'),r*.13)
def turn(x,z,yaw,pts):
    t=math.radians(yaw); c,q=math.cos(t),math.sin(t); return [(x+a*c+b*q,z-a*q+b*c) for a,b in pts]
def hq(s,x,z,yaw,w=26,d=16):
    B=turn(x,z,yaw,[(-w/2,-d),(w/2,-d),(w/2,0),(-w/2,0)]); s.block(B,12,hx('f3d34b'),hx('3f7fc4'),'a'); cx,cz=sum(p[0] for p in B)/4,sum(p[1] for p in B)/4; a,b=s.p(cx,cz,12); words(s.d,a,b,'HQ',int(12*s.k),(255,255,255),hx('b22f2a'),int(1.1*s.k))
def shop(s,kind,x,z,yaw,w,d,look,big=1.0):
    roof,wall,shape=look; w=max(w*big,11); d=max(d*big,9)
    if shape=='o':
        c=turn(x,z,yaw,[(0,-d/2)])[0]; r=min(w,d)*.5; q=[(c[0]+r*math.cos(i*math.pi/10),c[1]+r*math.sin(i*math.pi/10)) for i in range(20)]; s.block(q,9,roof,wall); s.disc(c[0]-r*.2,c[1]-r*.2,r*.45,sh(roof,1.16),9)
    elif shape=='t':
        c=turn(x,z,yaw,[(0,-d/2)])[0]; r=min(w,d)*.55; q=[(c[0]+r*math.cos(i*math.pi/6),c[1]+r*math.sin(i*math.pi/6)) for i in range(12)]; s.block(q,5,roof,wall)
        for i in range(0,12,2): s.d.polygon([s.p(*q[i],5),s.p(*q[i+1],5),s.p(*c,11)],fill=wall)
    else: s.block(turn(x,z,yaw,[(-w/2,-d),(w/2,-d),(w/2,0),(-w/2,0)]),9,roof,wall,'a' if shape=='a' else 'b')
def farm(zone,D,roads,col,walk,road,trees,looks,ground,edge,px,speck,discs,extra,name,badges,gap,hqs,yard=[]):
    s=Card(zone); R=random.Random(zone); rects=[r for r in D['deck']]
    m=plate(s,rects+roads,discs,ground,edge,px,speck); inner=Image.new('L',(N,N),0); q=ImageDraw.Draw(inner)
    for r in rects+roads: q.rectangle((*s.p(r[0]-gap,r[2]-gap),*s.p(r[1]+gap,r[3]+gap)),fill=255)
    for x,z,r in discs: a,b=s.p(x,z); g=(r+5)*s.k; q.ellipse((a-g,b-g,a+g,b+g),fill=255)
    for r in rects+roads: s.rect(r,sh(walk,.72),1.0)
    for r in rects: s.rect(r,walk)
    for r in roads: s.rect(r,sh(road,.8),.9)
    for r in roads: s.rect(r,road)
    extra(s,R)
    shops=[p for p in D['place'] if p.get('b')]
    for p in shops:
        k=p['m'].rsplit('_',1)[0]; k=k if k in looks else p['m']; s.add(p['p'][2],shop,s,k,p['p'][0],p['p'][2],p['yaw'],p.get('w',12),p.get('d',10),looks[k],1.25)
    s.add(hqs[1],hq,s,*hqs)
    keep=[(p['p'][0],p['p'][2],13) for p in shops]+[(hqs[0],hqs[1],24)]+yard; done=0
    for i in range(6000):
        x,z=s.x+R.uniform(-.5,.5)*s.w,s.z+R.uniform(-.5,.5)*s.w; a,b=map(int,s.p(x,z)); e=int(5*s.k)
        if not(e<a<N-e and e<b<N-e) or min(m.getpixel((a+u*e,b+v*e)) for u,v in((0,0),(1,0),(-1,0),(0,1),(0,-1)))<200 or inner.getpixel((a,b)) or any((x-u)**2+(z-v)**2<r*r for u,v,r in keep): continue
        r=R.uniform(3.6,5.2); keep.append((x,z,10.5)); s.add(z,s.tree,x,z,R.choice(trees),r); done+=1
        if done>95: break
    s.flush(); finish(s,badges,name)
def load(f): return json.load(open(f))
J=lambda r,w,sp='a':(hx(r),hx(w),sp)
def barnyard():
    D=load(FARM+'barnyard_new/barnyard_street.json'); looks={'red-barn':J('8d5a3c','c8342b'),'milk-can':J('eef2f4','b9c4cc','o'),'corn-crib':J('c98b3d','e8c65a'),'apple-orchard':J('d8433a','f1dfb8'),'jam-shop':J('a02c5c','f3c9d6','o'),'flour-bakery':J('f2e3c4','c98b55'),'tractor-garage':J('4c8a3f','e9d9a8','b'),'beehive-honey-stand':J('efb63a','c9862a','o'),'chicken-roof':J('f7f3ea','d8504a'),'carrot-root-cellar':J('f08a35','7d5a3a'),'greenhouse':J('bfe8e2','7fc3a9','b'),'pumpkin-pie':J('ee8b2f','a45a24','o'),'farm-tool-shed':J('5f86a8','8fb0c8'),'windmill':J('d9d3c4','a33a30','o'),'farm-parcel':J('c79a62','a87a45','b'),'flower-bulb':J('e87fb2','7bb661','o'),'seed-packet':J('f4e08a','5f9e4c','b'),'produce-market':J('5fae58','f0e2b8'),'pickle-barrel':J('6e9a3c','8a5a34','o'),'wool-shop':J('fbfbf6','b08fc4','o')}
    roads=[(-72,94,-11,11),(72,94,-11,105),(35,131,107,223),(-144,35,154,176),(-144,-122,154,311),(-144,62,289,311)]
    def speck(s,d):
        R=random.Random(4)
        for i in range(2600): x,y=R.random()*N,R.random()*N; d.line((x,y,x+R.uniform(-3,3),y-9),fill=R.choice([hx('6dbb45'),hx('8bd35f')]),width=3)
    def extra(s,R):
        s.rect((-122,-82,212,260),hx('8a5a38')); s.disc(-104,236,13,hx('6f452a')); [s.disc(-82-q,z,3,hx('f0a6b4')) for q,z in((4,220),(5,229),(4,246))]
        for q in([(-72,0),(83,0),(83,112)],[(35,165),(-133,165),(-133,300),(62,300)]):
            for k in(-3.6,3.6):
                o=[]
                for i,(x,z) in enumerate(q):
                    a=q[i-1] if i else None; b=q[i+1] if i+1<len(q) else None; f=lambda u,v:((v[0]>u[0])-(v[0]<u[0]),(v[1]>u[1])-(v[1]<u[1])); D1=f(a,(x,z)) if a else (0,0); D2=f((x,z),b) if b else (0,0)
                    o.append((x-k*(D1[1]+D2[1]),z+k*(D1[0]+D2[0])))
                s.line(o,hx('b98a55'),1.3)
        s.disc(83,165,46,hx('b98a55')); s.disc(83,165,44,hx('d3a36c')); pond(s,83,165,37,hx('7ccb4e'),hx('a9a49a'))
    farm(7100,D,roads,None,hx('b98350'),hx('d3a36c'),[hx('4ea03a'),hx('5fb246'),hx('3f8f3c')],looks,hx('7cc850'),hx('4f8f35'),27,speck,[],extra,'funny_farm_7100_english.png',[(farm_sign,-88,-2),(dream_sign,86,300)],3,(-77.3,136.2+8,0),[(-102,226,24),(-102,246,24)])
def haywire():
    D=load(FARM+'haywire/haywire_street.json'); looks={'diner':J('d8dde0','cf3e3a','b'),'tires':J('3d4046','6b7078','o'),'signpost':J('4d9a5b','f0e6c8','b'),'hat':J('b07a45','8a5a34','o'),'pump':J('e04b3c','f3efe4'),'hayhouse':J('edc65a','c99a38'),'boot':J('a55b34','7b4226'),'scarecrow':J('6f8fc4','d9b06a'),'popcorn':J('fff3c9','d8433a','t'),'fiddle':J('c4702f','8f4a22','o'),'toolbox':J('d23b35','a52c28','b'),'wires':J('5aa0a8','e8dcb8'),'cow':J('fbfbfb','4a4a4a'),'clock':J('f5e6b4','5f7fae','o'),'teapot':J('9fc9e8','6f9fc8','o'),'washtub':J('b9c9d2','8fa3ae','o')}
    roads=[(-74,62,-11,11),(62,150,-44,44),(95,117,44,150),(-32,117,139,161),(-106,-32,114,186),(-263,-106,139,161),(-350,-262,106,194),(-317,-295,194,381),(-317,-187,359,381),(-188,-100,326,414)]
    def speck(s,d):
        R=random.Random(4)
        for i in range(2600): x,y=R.random()*N,R.random()*N; d.line((x,y,x+R.uniform(-3,3),y-10),fill=R.choice([hx('d9ad48'),hx('f7da86')]),width=3)
    def extra(s,R):
        Y=hx('f6cf3f')
        for a,b,wide in((-70,60,1),(50,136,0),(-250,-108,1),(-30,92,1),(198,356,0),(-292,-190,1)):
            c={(-70,60):0,(50,136):106,(-250,-108):150,(-30,92):150,(198,356):-306,(-292,-190):370}[(a,b)]; n=int((b-a)*2); q=[(a+(b-a)*i/n,c+3.2*math.sin(i*.42)) for i in range(n+1)]; s.line(q if wide else [(v,u) for u,v in q],Y,1.1)
        for x,z,r in((106,0,24),(-70,150,16),(-306,150,22),(-144,370,22)):
            for k in(6,11): 
                if r+k<38: a,b=s.p(x,z); g=(r+k)*s.k; s.d.ellipse((a-g,b-g,a+g,b+g),outline=Y,width=int(.8*s.k))
            s.disc(x,z,r,hx('a3bf4c'),line=hx('f4ecd8'),lw=1.4)
        s.disc(106,0,11,hx('d8cfb8')); s.disc(106,0,6,hx('e0702f')); s.block([(-77,143),(-63,143),(-63,157),(-77,157)],6,hx('d9a23a'),hx('a87425'),'a'); s.block(turn(-306,157,12,[(-9,-14),(9,-14),(9,0),(-9,0)]),6,hx('8a5a34'),hx('6b4325'),'b'); s.disc(-306,150,3.5,hx('f0e6d0'),6)
        for i in range(26): a,g=R.uniform(0,6.28),R.uniform(0,10); s.disc(-144+g*math.cos(a),370+g*math.sin(a),2.6,R.choice([hx('8f5a3a'),hx('c9862a'),hx('b8433a'),hx('6b7078')]),3)
        s.rect((-62,-46,186,222),hx('d8bd86')); pond(s,-54,246,42,hx('8cc24a'),hx('d8bd86'))
    farm(7200,D,roads,None,hx('e2d3b0'),hx('7a7f92'),[hx('8cc24a'),hx('ef9a35'),hx('e0643a')],looks,hx('ecc766'),hx('b98a35'),30,speck,[(-54,246,42)],extra,'funny_farm_7200_english.png',[(farm_sign,-92,-2)],3,(-41.9,100,0))
def pitchfork():
    D=load(FARM+'pitchfork/pitchfork_street.json'); looks={'pumpkin':J('f08a2c','c8641e','o'),'tent':J('d8362f','fff6e2','t'),'egg':J('7fb0c4','f4efe2'),'corn':J('4c9a45','c8342b'),'fork':J('8f5a35','4f7ba8'),'cider':J('a0682f','7b4a22','o'),'pie':J('f0c27a','b9824a','o'),'apple':J('d83430','a82420','o'),'cart':J('4a8fd0','e8c65a','b'),'jam':J('8a4fb0','f3e2ee','o'),'melon':J('4f9e48','2f7a38','o'),'pig':J('f4a9bd','d98aa0','o'),'honey':J('efb63a','4f7fc0','o')}
    roads=[(-74,82,-11,11),(82,158,-38,38),(109,131,38,281),(-70,131,259,281),(-150,-70,230,310),(-121,-99,310,511),(-121,120,489,511),(120,200,460,540)]
    def speck(s,d):
        R=random.Random(4); step=int(6.5*s.k)
        for y in range(0,N,step):
            for x in range(0,N,int(3.6*s.k)): a=x+R.uniform(-4,4); d.ellipse((a-9,y-13,a+9,y+13),fill=R.choice([hx('4a9a3c'),hx('57a845'),hx('66b84e')])); d.ellipse((a-4,y-15,a+4,y-6),fill=hx('e3c35a'))
    def extra(s,R):
        r1,w1=hx('d8362f'),hx('fff6e2')
        for r in roads:
            for x0,z0,x1,z1 in((r[0],r[2],r[1],r[2]),(r[0],r[3],r[1],r[3]),(r[0],r[2],r[0],r[3]),(r[1],r[2],r[1],r[3])):
                n=max(1,int((abs(x1-x0)+abs(z1-z0))/7)); 
                for i in range(n):
                    a,b=i/n,(i+1)/n; mx,mz=x0+(x1-x0)*(a+b)/2,z0+(z1-z0)*(a+b)/2
                    if any(q[0]+1<mx<q[1]-1 and q[2]+1<mz<q[3]-1 or (q!=r and q[0]-1<=mx<=q[1]+1 and q[2]-1<=mz<=q[3]+1) for q in roads): continue
                    s.line([(x0+(x1-x0)*a,z0+(z1-z0)*a),(x0+(x1-x0)*b,z0+(z1-z0)*b)],r1 if i%2 else w1,2.2)
        for x,z,r in((120,0,20),(-110,270,24),(160,500,22)): s.disc(x,z,r,hx('7cc850'),line=w1,lw=2)
        s.disc(118,3,9,hx('e8c65a')); s.line([(118,2),(118,-14)],hx('8f5a35'),2.6); s.line([(110,-22),(110,-15),(126,-15),(126,-22)],hx('8d97a3'),2.4); s.line([(118,-15),(118,-24)],hx('8d97a3'),2.4)
        x,z=-110,266; a,b=s.p(x,z); g=17*s.k; s.line([(x-10,z+15),(x,z),(x+10,z+15)],hx('3f6fb8'),2.6); s.d.ellipse((a-g,b-g,a+g,b+g),outline=r1,width=int(2*s.k))
        for i in range(10): c,q=math.cos(i*math.pi/5),math.sin(i*math.pi/5); s.line([(x,z),(x+17*c,z+17*q)],w1,.9); s.disc(x+17*c,z+17*q,3.3,[hx('f08a2c'),hx('4f9e48'),hx('d83430'),hx('efb63a'),hx('f4a9bd')][i%5])
        s.disc(x,z,2.6,hx('efb63a'))
        c=(160,500); q=[(c[0]+15*math.cos(i*math.pi/8),c[1]+15*math.sin(i*math.pi/8)) for i in range(16)]; s.block(q,7,r1,hx('e8c65a')); [s.d.polygon([s.p(*q[i],7),s.p(*q[(i+1)%16],7),s.p(*c,12)],fill=w1 if i%2 else r1) for i in range(16)]; s.disc(*c,1.8,hx('efb63a'),12)
        s.rect((-4,24,225,252),hx('dcd2bf')); pond(s,10,199,43,hx('7cc850'),hx('dcd2bf')); [s.disc(10+a,199+b,2.6,k) for a,b,k in((-9,-6,hx('d83430')),(8,-9,hx('8ccf4a')),(10,7,hx('efb63a')),(-6,9,hx('d83430')))]
    farm(7300,D,roads,None,hx('dcd2bf'),hx('c47a52'),[hx('ef9a35'),hx('d9542f'),hx('8cc24a'),hx('e8b23a')],looks,hx('3f8a35'),hx('2c6428'),30,speck,[(10,199,42)],extra,'funny_farm_7300_english.png',[(farm_sign,-92,-2)],3,(10,296,180))
def sleep():
    D=load(HERE+'/sleep_street.json'); s=Card(9300); R=random.Random(9)
    def m(keys):
        o=Image.new('L',(N,N),0); [tri(o,s,f) for k in keys for f in D[k]]; return o.filter(ImageFilter.MaxFilter(5))
    whole=m(['road','walk','garden','water']); lip=ImageChops.offset(whole,0,int(2.6*s.k)); fill=lambda c,k:s.im.paste(Image.new('RGBA',(N,N),c+(255,)),(0,0),k)
    fill(hx('3a3768'),lip); fill(hx('8f8cc4'),whole); fill(hx('7d86c0'),m(['garden'])); road=m(['road']); fill(hx('45436f'),road.filter(ImageFilter.MaxFilter(9))); fill(hx('5f5c92'),road); fill(hx('4a7fd0'),m(['water']))
    P=whole; roofs=[hx(c) for c in('7a6fc4','5f8ac8','9a7cc8','56619e','c48fc0','6fa8b8','8a86d8')]
    def side(a,b):
        L=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; n=((b[1]-a[1])/L,-(b[0]-a[0])/L); c=((a[0]+b[0])/2,(a[1]+b[1])/2)
        def on(k):
            u,v=map(int,s.p(c[0]+n[0]*k,c[1]+n[1]*k)); return 0<=u<N and 0<=v<N and P.getpixel((u,v))>128
        t=sum(on(-k)-on(k) for k in(3,6,9)); return n if t>=0 else (-n[0],-n[1])
    for w in D['wall']:
        a,b=(w[0],w[1]),(w[2],w[3]); c=R.choice(roofs); u,v=map(int,s.p((a[0]+b[0])/2,(a[1]+b[1])/2)); g=int(5*s.k)
        if not P.crop((u-g,v-g,u+g,v+g)).getbbox(): continue   # it stands off the pavement
        n=side(a,b); k=8; q=[a,b,(b[0]+n[0]*k,b[1]+n[1]*k),(a[0]+n[0]*k,a[1]+n[1]*k)]; s.add(max(p[1] for p in q),s.block,q,9,c,sh(c,.72))
    looks={'A1':hx('e0a13c'),'B1':hx('d86a8c'),'C1':hx('c8843c'),'D1':hx('4fb0a8'),'E1':hx('e05f52')}
    for w in D['shop']:
        a,b=(w[1],w[2]),(w[3],w[4]); n=side(a,b); c=looks[w[0]]; f=lambda p,k:(p[0]+n[0]*k,p[1]+n[1]*k); q=[f(a,-1),f(b,-1),f(b,14),f(a,14)]; s.add(max(p[1] for p in q)+1,s.block,q,14,c,sh(c,.72),'b')
    q=[(-144+17*math.cos(i*math.pi/10),-42+17*math.sin(i*math.pi/10)) for i in range(20)]
    def tower(): s.block(q,12,hx('f3d34b'),hx('6d5fc0')); a,b=s.p(-144,-42,12); words(s.d,a,b,'HQ',int(14*s.k),(255,255,255),hx('b22f2a'),int(1.1*s.k))
    s.add(-26,tower); s.flush(); finish(s,[(dream_sign,131,-258),(farm_sign,7,312)],'donalds_dreamland_9300_english.png')
def acorn_sign():
    im=Image.new('RGBA',(600,520),(0,0,0,0)); d=ImageDraw.Draw(im); B,E=hx('8a5530'),hx('4a2a16')
    d.ellipse((130,150,470,505),fill=hx('d99a4e'),outline=E,width=14); d.polygon([(92,232),(110,120),(210,62),(390,62),(490,120),(508,232)],fill=B); d.line([(92,232),(110,120),(210,62),(390,62),(490,120),(508,232),(92,232)],fill=E,width=14,joint='curve'); d.line((300,66,322,14),fill=E,width=30)
    d.rounded_rectangle((14,222,586,448),36,fill=hx('f7c948'),outline=hx('7a4a1e'),width=14); words(d,300,284,'ACORN',112,hx('fff6e2'),hx('a5471f'),12); words(d,300,386,'ACRES',112,hx('fff6e2'),hx('a5471f'),12); return im.resize((104,90),Image.LANCZOS)
def hickory():
    D=load(ROOT+'/assets/neighborhoods/acorn_playground/hickory/hickory_street.json'); s=Card(19100); R=random.Random(19)
    T=[hx('e8862c'),hx('d9502c'),hx('f0b53a'),hx('b9a63a'),hx('c96f2a')]; arc=lambda x,z,a,b:[(x+52*math.sin(math.radians(t)),z-52*math.cos(math.radians(t))) for t in range(a,b+1,5)]
    way=[(156,-104)]+[(-100-52*math.sin(math.radians(t)),-52-52*math.cos(math.radians(t))) for t in range(0,181,5)]+arc(100,52,0,180)+[(-156,104)]
    def shape(half,plaza,px,py,grow_=0):
        m=Image.new('L',(N,N),0); d=ImageDraw.Draw(m); q=[s.p(*a) for a in way]; w=int(half*2*s.k); d.line(q,fill=255,width=w,joint='curve')
        for a in q[1:-1]: d.ellipse((a[0]-w/2,a[1]-w/2,a[0]+w/2,a[1]+w/2),fill=255)
        for x,z,rx,rz in((-20,104,plaza,plaza),(-58,46,px,py)): a,b=s.p(x,z); d.ellipse((a-rx*s.k,b-rz*s.k,a+rx*s.k,b+rz*s.k),fill=255)
        return m
    land=grow(shape(47,52,50,40),10*s.k); lip=ImageChops.offset(land,0,int(3.2*s.k)); fill=lambda c,m:s.im.paste(Image.new('RGBA',(N,N),c+(255,)),(0,0),m)
    fill(hx('8a5a2c'),lip); face=Image.new('RGBA',(N,N),hx('d9b24c')+(255,)); d=ImageDraw.Draw(face)
    for i in range(2600): x,y=R.random()*N,R.random()*N; d.line((x,y,x+R.uniform(-3,3),y-9),fill=R.choice([hx('c99c3a'),hx('ecc968')]),width=3)
    s.im.paste(face,(0,0),land); fill(hx('b9c862'),shape(22,27,37,25)); fill(hx('9a6a3c'),shape(12.6,26.6,0,0)); fill(hx('d9ab70'),shape(11,25,0,0)); s.rect((-63,-53,9,28),hx('d9ab70'))
    a,b=s.p(-58,46); 
    for c,k in((hx('8a5a34'),1.06),(hx('49b2e4'),1),(hx('7ccdf2'),.72)): s.d.ellipse((a-29*k*s.k,b-17*k*s.k,a+29*k*s.k,b+17*k*s.k),fill=c)
    for q in D['dock']: t=math.radians(q[3]); s.line([(q[0]-3*math.sin(t),q[2]-3*math.cos(t)),(q[0]+10*math.sin(t),q[2]+10*math.cos(t))],hx('b07a45'),5)
    s.add(74,s.block,[(-54,63),(-38,63),(-38,74),(-54,74)],10,hx('8a5530'),hx('c9473a'),'a')
    def wheel(): s.disc(-55.6,61,6.5,hx('6b4325')); s.disc(-55.6,61,4.6,hx('c99a62')); s.disc(-55.6,61,1.6,hx('6b4325'))
    s.add(75,wheel)
    sys.path.insert(0,HERE+'/../hickory_hollow'); from hollow_names import SHOPS
    C=dict(shroom=['d8362f','4f9fd8','9a62c0','ef8a2f'],tree=['e8862c','b9a63a','d9502c','f0b53a'],cabin=['5f9a45','a8456e','d9822f','4a7fb5'],acorn=['8a5530','b2453a','6f8a3a','4f6fa8'],stump=['f0b53a','c96f2a','e8862c','d9502c'],bird=['3f7fc4','d8432f','8a5aa8','3f8f9a'])
    W=dict(shroom='f7ead0',tree='8a5a34',cabin='a8703f',acorn='dca05a',stump='8a5a34',bird='f1c84f'); G=dict(shroom='o',tree='o',cabin='a',acorn='o',stump='t',bird='b')
    for p,k in zip(D['place'],SHOPS): s.add(p['p'][2],shop,s,k[1],p['p'][0],p['p'][2],p['yaw'],p['w'],p['d'],(hx(C[k[1]][k[2]]),hx(W[k[1]]),G[k[1]]),1.12)
    s.add(-21,hq,s,0,-21,0,22,17)
    def log():
        s.block([(133,34),(169,34),(169,70),(133,70)],12,hx('8a5a34'),hx('5e3a20'),'b'); a,b=s.p(151,70,4); s.d.ellipse((a-13*s.k,b-6*s.k,a+13*s.k,b+6*s.k),fill=hx('3a2418'))
        for x,z,r in((140,44,3),(158,60,3.4),(150,38,2.4),(162,42,2.2)): s.disc(x,z,r,R.choice([hx('d8362f'),hx('f0b53a')]),14)
    s.add(70,log)
    def nut(): s.disc(-20,104,10,hx('c9955a'),2,line=hx('7a4a1e'),lw=1); s.block([(-24,100),(-16,100),(-16,107),(-24,107)],15,hx('3558a8'),hx('d23c34')); s.disc(-20,102,3.4,hx('fbd3a4'),17); s.disc(-20,100,3.6,hx('3558a8'),21)
    s.add(107,nut)
    keep=[(p['p'][0],p['p'][2]+(-5 if p['yaw']==0 else 5),12) for p in D['place']]+[(0,-29,17),(151,52,24),(-46,68,14)]; inner=shape(19,28,37,25); done=0
    for i in range(9000):
        x,z=R.uniform(-186,186),R.uniform(-186,186); a,b=map(int,s.p(x,z)); e=int(5*s.k)
        if not(e<a<N-e and e<b<N-e) or min(land.getpixel((a+u*e,b+v*e)) for u,v in((0,0),(1,0),(-1,0),(0,1),(0,-1)))<200 or inner.getpixel((a,b)) or any((x-u)**2+(z-v)**2<r*r for u,v,r in keep): continue
        keep.append((x,z,7.6)); s.add(z,s.tree,x,z,R.choice(T),R.uniform(4.2,5.8)); done+=1
        if done>190: break
    s.flush(); finish(s,[(acorn_sign,168,-104)],'acorn_acres_19100_english.png')
def dock_sign():
    im=Image.new('RGBA',(600,520),(0,0,0,0)); d=ImageDraw.Draw(im); E=hx('6b4325'); W=hx('fff6e2')
    d.ellipse((92,20,508,436),fill=hx('d8432f'),outline=hx('7e1f18'),width=14)
    for a in range(45,406,90): d.pieslice((99,27,501,429),a-17,a+17,fill=W)
    d.ellipse((196,124,404,332),fill=hx('49b2e4'),outline=hx('7e1f18'),width=12)
    d.rounded_rectangle((14,222,586,448),36,fill=hx('f7c948'),outline=E,width=14); words(d,300,284,"DONALD'S",100,W,hx('2f5fa8'),12); words(d,300,386,'DOCK',116,W,hx('2f5fa8'),12); return im.resize((104,90),Image.LANCZOS)
def driftwood():
    D=load(ROOT+'/assets/neighborhoods/donalds_dock/driftwood/driftwood_street.json'); s=Card(1400); R=random.Random(14); A,C=-86,98
    sys.path.insert(0,HERE+'/../driftwood_drive'); from drift_names import SHOPS
    isle=[(136,A-2,100,60,'f0d595'),(-125,A-1,90,58,'7fc25a'),(-103,C+4,108,54,'7fc25a'),(138,C+2,97,54,'d9b24c')]
    def blob(cx,cz,rx,rz,g=0,seed=0): return [(cx+(rx+g)*(1+.05*math.sin(3*t+seed)+.03*math.sin(5*t+seed*2))*math.copysign(abs(math.cos(t))**.72,math.cos(t)),cz+(rz+g)*(1+.05*math.sin(2*t+seed)+.03*math.sin(5*t+seed))*math.copysign(abs(math.sin(t))**.72,math.sin(t))) for t in [i*math.pi/60 for i in range(120)]]
    # the sea is a round-cornered sheet the islands sit in
    a,b=s.p(-216,-148); u,v=s.p(236,160); s.d.rounded_rectangle((a,b+3*s.k,u,v+3.4*s.k),30*s.k,fill=hx('1f7fae')); s.d.rounded_rectangle((a,b,u,v),30*s.k,fill=hx('3fb0de')); sea=s.mask().copy()
    for i in range(170):
        x,z=R.uniform(-206,226),R.uniform(-140,152); s.d.arc((*s.p(x-4,z-2),*s.p(x+4,z+2)),190,350,fill=hx('8ed8f2'),width=int(.7*s.k))
    for i,(cx,cz,rx,rz,c) in enumerate(isle): s.poly(blob(cx,cz,rx,rz,7,i),hx('8fe0ee'))
    for i,(cx,cz,rx,rz,c) in enumerate(isle):
        s.poly([(x,z+3.4) for x,z in blob(cx,cz,rx,rz,0,i)],hx('b98f52')); s.poly(blob(cx,cz,rx,rz,0,i),hx('f0d595')); s.poly(blob(cx,cz,rx-7,rz-7,0,i),hx(c))
    im=Image.new('L',(N,N),0); im.paste(sea); over=ImageChops.subtract(s.mask(),im); clear=Image.new('RGBA',(N,N),(0,0,0,0)); s.im.paste(clear,(0,0),over.point(lambda q:255 if q else 0)); s.d=ImageDraw.Draw(s.im)
    way=[[(188,A),(-150,A)],[(-150,C),(188,C)]]
    for w,c in((24,'8a6238'),(21.5,'c99a62')):
        for q in way: s.line(q,hx(c),w)
        s.line([(-140,A),(-156,A+.5),(-176,A+11),(-188,A+27),(-192,-44)],hx(c),w); s.line([(-192,58),(-188,C-26),(-176,C-11),(-156,C-.5),(-140,C)],hx(c),w)
    for x in range(-150,188,7):
        for z in(A,C): s.line([(x,z-10.5),(x,z+10.5)],hx('b1814c'),.7)
    s.rect((-204,-180,-48,62),hx('6b4a2e')); 
    for i,z in enumerate(range(-47,61,6)): t=R.uniform(-1.2,1.2); s.poly([(-204,z+t),(-180,z-t),(-180,z+4.6-t),(-204,z+4.6+t)],hx(['c48f58','b07a45','d3a46c'][i%3]))
    s.rect((9,41,81,115),hx('6b4a2e')); 
    for i,x in enumerate(range(9,41,4)): s.rect((x,x+3.2,81.5,114.5),hx(['c48f58','b07a45'][i%2]))
    for q in D['dock']: s.line([(q[0],q[2]+12),(q[0],q[2]-4)],hx('8a5a34'),8); s.line([(q[0],q[2]+12),(q[0],q[2]-4)],hx('c48f58'),6.4)
    def tower(x):
        for z in(C-15,C+15): s.block([(x-5,z-5),(x+5,z-5),(x+5,z+5),(x-5,z+5)],17,hx('d8432f'),hx('f3ead2'),'a')
    for z in(C-9,): s.add(z-5,tower,6); s.add(z-5,tower,44)
    def wreck():
        H=hx('8a5530'); s.poly([(-50,A-16),(36,A-17),(60,A),(36,A+17),(-50,A+16)],sh(H,.6),4); s.poly([(-50,A-13),(34,A-14),(54,A),(34,A+14),(-50,A+13)],hx('b07a45'),9)
        for x in range(-44,36,8): s.line([(x,A-13),(x,A+13)],hx('8f6038'),.8,9)
        s.line([(-50,A-15),(35,A-16),(58,A),(35,A+16),(-50,A+15),(-50,A-15)],sh(H,1.05),3,10); s.poly([(-50,A-15),(-34,A-15),(-34,A+15),(-50,A+15)],hx('c9773f'),17)
        for x,h,w in((-12,48,17),(20,38,13)): s.line([(x,A),(x,A)],H,3,9); s.d.line([s.p(x,A,9),s.p(x,A,h)],fill=sh(H,.7),width=int(2.6*s.k)); q=[s.p(x-w,A,h-4),s.p(x+w,A,h-7),s.p(x+w-3,A,h-24),s.p(x+3,A,h-20),s.p(x-w+2,A,h-25)]; s.d.polygon(q,fill=hx('f7ecd2')); s.d.line(q+q[:1],fill=hx('b79f76'),width=int(.8*s.k))
    s.add(A+16,wreck)
    def inky():
        K,L=hx('f07fb0'),hx('c4508a'); x0,z0=3,14
        for a in(-155,-115,-65,-25,25,155):
            t=math.radians(a); P=[(x0+math.cos(t)*r+math.sin(r*.22+a)*3,z0+6+math.sin(t)*r*.55) for r in range(10,42,3)]
            for i,(x,z) in enumerate(P): s.disc(x,z,5.2-i*.36,L); 
            for i,(x,z) in enumerate(P): s.disc(x,z-.6,4.4-i*.34,K)
        s.disc(x0,z0,18,L); s.disc(x0,z0-.8,17,K); s.disc(x0-5,z0-7,6,hx('f9a9cb'))
        for x in(-6.4,6.4): s.disc(x0+x,z0+2,5,(255,255,255)); s.disc(x0+x*.9,z0+3.2,2.7,hx('2a1a3c')); s.disc(x0+x*.9-1,z0+2.2,.9,(255,255,255))
        s.d.arc((*s.p(x0-6,z0+3),*s.p(x0+6,z0+12)),20,160,fill=hx('7a2350'),width=int(1.3*s.k))
        q=s.p(x0,z0-15); k=s.k; s.d.ellipse((q[0]-13*k,q[1]-9*k,q[0]+13*k,q[1]+4*k),fill=(255,255,255),outline=hx('b9c7d8'),width=int(.8*k)); s.d.rounded_rectangle((q[0]-10*k,q[1]-1*k,q[0]+10*k,q[1]+5*k),int(2*k),fill=hx('2f5fa8'))
    s.add(20,inky)
    C_=dict(helmet=['d9a441','c77f3a','4fa3a0','b8bfc9'],chest=['b2453a','8a5530','3f7fc4','6f8a3a'],fish=['ef8a2f','4f9fd8','e2559f','6fb84a'],tower=['5f9a45','c9473a','4a7fb5','d9822f'],bottle=['8fd3c8','9fd0ea','a7dba0','c9b8ea'],stern=['c9473a','3558a8','d9a441','6a4a9a'])
    F=dict(helmet='o',chest='a',fish='o',tower='b',bottle='a',stern='b'); W=dict(helmet='b98a3a',chest='a8703f',fish='f7ead0',tower='a08263',bottle='5b8f88',stern='8a5530')
    for p,k in zip(D['place'],SHOPS):
        if k[1] not in C_: raise SystemExit('shape '+k[1])
        s.add(p['p'][2],shop,s,k[1],p['p'][0],p['p'][2],p['yaw'],p['w'],p['d'],(hx(C_[k[1]][k[2]%4]),hx(W[k[1]]),F[k[1]]),1.1)
    def tug():
        x,z=-44,78; s.block([(x-19,z-14),(x+15,z-14),(x+21,z-7),(x+15,z),(x-19,z)],7,hx('d3a46c'),hx('c9372c')); s.block([(x-11,z-12),(x+11,z-12),(x+11,z-1),(x-11,z-1)],15,hx('f3d34b'),hx('3f7fc4'),'a'); a,b=s.p(x-14,z-7,8); k=s.k; s.d.rectangle((a-3*k,b-10*k,a+3*k,b),fill=hx('e8a02c')); s.d.rectangle((a-3*k,b-10*k,a+3*k,b-7*k),fill=hx('2a2f3c')); a,b=s.p(x,z-6,15); words(s.d,a,b,'HQ',int(12*s.k),(255,255,255),hx('b22f2a'),int(1.1*s.k))
    s.add(78,tug)
    def cart(): s.block([(-20,75),(-10,75),(-10,81),(-20,81)],6,hx('d8432f'),hx('f7ead0'),'a')
    s.add(81,cart)
    def palm(x,z):
        s.d.line([s.p(x,z),s.p(x+1.5,z,9)],fill=hx('8a5a34'),width=int(1.8*s.k)); q=s.p(x+1.5,z,9)
        for a in range(0,360,60):
            t=math.radians(a+20); e=(q[0]+7*s.k*math.cos(t),q[1]+(4.6*math.sin(t)+1)*s.k); s.d.line([q,((q[0]+e[0])/2,(q[1]+e[1])/2-2*s.k),e],fill=hx('3f8f3a') if a%120 else hx('62b548'),width=int(2.4*s.k),joint='curve')
    keep=[(p['p'][0],p['p'][2]+(-6 if p['yaw']==0 else 6),12.5) for p in D['place']]+[(-44,68,24),(-15,78,10)]+[(q[0],q[2]+4,10) for q in D['dock']]; done=0; T=[hx('e8862c'),hx('d9502c'),hx('f0b53a'),hx('c96f2a')]
    for i in range(6000):
        k=R.randrange(4); cx,cz,rx,rz,_=isle[k]; t=R.random()*6.283; r=math.sqrt(R.random())*.86; x,z=cx+rx*r*math.cos(t),cz+rz*r*math.sin(t)
        if min(abs(z-A),abs(z-C))<17 or abs(x+192)<17 or -52<x<64 and z<0 or any((x-u)**2+(z-v)**2<q*q for u,v,q in keep): continue
        keep.append((x,z,12)); s.add(z,*((s.tree,x,z,R.choice(T),R.uniform(4,5.4)) if k==3 else (palm,x,z))); done+=1
    s.flush(); finish(s,[(dock_sign,196,A-4),(acorn_sign,196,C+4)],'donalds_dock_1400_english.png')
def painter(s):
    def shape(lines,half,discs=()):
        m=Image.new('L',(N,N),0); d=ImageDraw.Draw(m); w=int(half*2*s.k)
        for L in lines:
            q=[s.p(*a) for a in L]; d.line(q,fill=255,width=w,joint='curve')
            for a in q: d.ellipse((a[0]-w/2,a[1]-w/2,a[0]+w/2,a[1]+w/2),fill=255)
        for x,z,rx,rz in discs: a,b=s.p(x,z); d.ellipse((a-rx*s.k,b-rz*s.k,a+rx*s.k,b+rz*s.k),fill=255)
        return m
    return shape,lambda c,m:s.im.paste(Image.new('RGBA',(N,N),c+(255,)),(0,0),m)
def meadow(s,R,land,edge,base,flecks):
    lip=ImageChops.offset(land,0,int(3.2*s.k)); s.im.paste(Image.new('RGBA',(N,N),edge+(255,)),(0,0),lip); face=Image.new('RGBA',(N,N),base+(255,)); d=ImageDraw.Draw(face)
    for i in range(2600): x,y=R.random()*N,R.random()*N; d.line((x,y,x+R.uniform(-3,3),y-9),fill=R.choice(flecks),width=3)
    s.im.paste(face,(0,0),land)
def fir(s,x,z,c,r=5):
    for i in range(3): w=r*(1-.26*i); y=2.2*i*r*.55; s.d.polygon([s.p(x-w,z+.6*r,y),s.p(x+w,z+.6*r,y),s.p(x,z+.6*r,y+r*2.6)],fill=sh(c,.72+.16*i))
def sprinkle(s,R,land,inner,keep,made,most):
    done=0; e=int(5*s.k)
    for i in range(9000):
        x,z=R.uniform(s.x-s.w/2,s.x+s.w/2),R.uniform(s.z-s.w/2,s.z+s.w/2); a,b=map(int,s.p(x,z))
        if not(e<a<N-e and e<b<N-e) or min(land.getpixel((a+u*e,b+v*e)) for u,v in((0,0),(1,0),(-1,0),(0,1),(0,-1)))<200 or inner.getpixel((a,b)) or any((x-u)**2+(z-v)**2<r*r for u,v,r in keep): continue
        keep.append((x,z,8.4)); s.add(z,made,x,z); done+=1
        if done>most: break
back=lambda p,k:turn(p['p'][0],p['p'][2],p['yaw'],[(0,-k)])[0]
def smore():
    D=load(ROOT+'/assets/neighborhoods/acorn_playground/smore/smore_street.json'); s=Card(19200); R=random.Random(20); shape,fill=painter(s)
    ring=[(100*math.cos(math.radians(a)),100*math.sin(math.radians(a))) for a in range(0,361,4)]; stems=[[(0,-184),(0,-100)],[(0,100),(0,184)]]; paths=[[(14*math.cos(math.radians(a)),14*math.sin(math.radians(a))),(92*math.cos(math.radians(a)),92*math.sin(math.radians(a)))] for a in(81,180)]+[[(-138,0),(-110,0)]]
    land=grow(shape([ring]+stems,47,[(0,0,70,70),(-168,0,46,74)]),10*s.k); meadow(s,R,land,hx('6b5a2c'),hx('86b84a'),[hx('6fa23c'),hx('a2cc62')])
    fill(hx('b4d06c'),shape([ring]+stems,22,[(0,0,42,42),(-150,0,40,48)])); fill(hx('9a6a3c'),shape([ring]+stems,12.6)); fill(hx('d9ab70'),shape([ring]+stems,11)); fill(hx('9a6a3c'),shape(paths,5.4,[(0,0,16.4,16.4)])); fill(hx('d9ab70'),shape(paths,4.2,[(0,0,15,15)]+[]))
    a,b=s.p(-172,0)
    for c,k in((hx('8a5a34'),1.06),(hx('49b2e4'),1),(hx('7ccdf2'),.72)): s.d.ellipse((a-34*k*s.k,b-60*k*s.k,a+34*k*s.k,b+60*k*s.k),fill=c)
    for q in D['dock']: t=math.radians(q[3]); s.line([(q[0]-3*math.sin(t),q[2]-3*math.cos(t)),(q[0]+10*math.sin(t),q[2]+10*math.cos(t))],hx('b07a45'),5)
    for x,z,c in((-176,-34,'d8432f'),(-184,20,'f0b53a')): s.poly([(x-3,z-9),(x,z-12),(x+3,z-9),(x+3,z+9),(x,z+12),(x-3,z+9)],hx(c)); s.poly([(x-1.6,z-8),(x+1.6,z-8),(x+1.6,z+8),(x-1.6,z+8)],hx('d9a566'))
    s.disc(-172,-6,4.4,hx('9a6440')); s.disc(-172,-.4,2.8,hx('b07a50')); s.disc(-172,-12,2.8,hx('6b4630'))
    sys.path.insert(0,HERE+'/../smore_street'); from smore_names import SHOPS
    C=dict(tent=['e2574a','8f6fc8','f2b63a','3f86c8'],van=['3f8fd8','e2574a','4fae96','9a6fce'],canoe=['ee8a3c','3f7fd0','4fae96','e2574a'],pack=['f0b43a','7fae48','3f7fc8','d8504a'],lantern=['3f9f97','d8453a','eab23a','6f9f3a'],mug=['dc4f48','4a86d0','f0924a','9a6fce']); W=dict(tent='fff0cf',van='fff3dc',canoe='a8693c',pack='9c6238',lantern='ffe08a',mug='f2e2cc'); G=dict(tent='b',van='a',canoe='b',pack='a',lantern='o',mug='o')
    for p,k in zip(D['place'],SHOPS): s.add(p['p'][2],shop,s,k[1],p['p'][0],p['p'][2],p['yaw'],p['w'],p['d'],(hx(C[k[1]][k[2]]),hx(W[k[1]]),G[k[1]]),1.12)
    s.add(-64,hq,s,0,-79,180,20,16)
    def tent():
        for i in range(8): z0,z1=-17+34*i/8,-17+34*(i+1)/8; c=[hx('f28a3a'),hx('fff0cf')][i%2]; s.d.polygon([s.p(76,z0),s.p(76,z1),s.p(99,z1,20),s.p(99,z0,20)],fill=c); s.d.polygon([s.p(122,z0),s.p(122,z1),s.p(99,z1,20),s.p(99,z0,20)],fill=sh(c,.82))
        s.d.polygon([s.p(76,17),s.p(122,17),s.p(99,17,20)],fill=hx('fff0cf')); s.d.polygon([s.p(88,17),s.p(110,17),s.p(99,17,14)],fill=hx('5a3a34'))
    s.add(18,tent)
    def fire():
        for a in range(0,360,36): s.disc(9*math.cos(math.radians(a)),9*math.sin(math.radians(a)),2.4,hx('a9a4ad'))
        for w,h_,c in((7,16,'ee5a2c'),(5,11,'fb9a2e'),(3,7,'ffdc5e')): s.d.polygon([s.p(-w,3),s.p(w,3),s.p(w*.6,3,h_*.6),s.p(0,3,h_*1.4),s.p(-w*.6,3,h_*.6)],fill=hx(c))
        for y,h_,c in((26,3,'dba463'),(30,3,'6b3f28'),(34,9,'fff8ea'),(45,3,'dba463')): a,b=s.p(-9,0,y+h_),s.p(9,0,y); s.d.rectangle((*a,*b),fill=hx(c))
        for x in(-3,3): s.disc(x,0,1.1,hx('35211c'),39)
    s.add(6,fire)
    keep=[(*back(p,6),12) for p in D['place']]+[(0,-70,17),(99,0,28),(-172,0,40),(-172,34,38),(-172,-34,38)]; F=[hx('4f9a52'),hx('3f8a57'),hx('68a84a')]; T=[hx('e8862c'),hx('f0b53a'),hx('d9502c')]
    sprinkle(s,R,land,shape([ring]+stems+paths,19,[(0,0,44,44),(-160,0,38,46)]),keep,lambda x,z:(fir(s,x,z,F[int(x)%3],5.2) if int(x*3+z)%4 else s.tree(x,z,T[int(z)%3],4.6)),170)
    s.flush(); finish(s,[(acorn_sign,0,-190)],'acorn_acres_19200_english.png')
def pancake():
    D=load(ROOT+'/assets/neighborhoods/acorn_playground/pancake/pancake_street.json'); s=Card(19300); R=random.Random(21); shape,fill=painter(s); ss=lambda t:t*t*(3-2*t)
    P=lambda a,r:(r*math.cos(math.radians(a)),r*math.sin(math.radians(a)))
    low=[(-134,130),(-60,130),(-24,127.8)]+[P(a,124) for a in range(86,-161,-4)]+[P(a,124-55*ss((200-a)/90)) for a in range(200,109,-3)]; up=[P(a,44+25*max(0,min(1,(a-40)/70))) for a in range(200,39,-4) if a<=112]+[P(a,44) for a in range(0,361,4)]
    land=grow(shape([low],47,[(0,0,110,110),(168,0,30,34)]),10*s.k); meadow(s,R,land,hx('8a5a2c'),hx('d9b24c'),[hx('c99c3a'),hx('ecc968')])
    fill(hx('b9c862'),shape([low],22)); fill(hx('9a6a3c'),shape([low],12.6)); fill(hx('d9ab70'),shape([low],11))
    wall=lambda m,h_:([fill(hx(['c07a3a','eab061'][i%2]),ImageChops.offset(m,0,int((h_-i*h_/6)*s.k))) for i in range(6)])
    top=shape([up[:1]+up[1:]],24,[(0,0,82,82)]); wall(top,8); fill(hx('c07a3a'),top); fill(hx('b9c862'),shape([up],22.4,[(0,0,80,80)])); ramp=[P(a,124-55*ss((200-a)/90)) for a in range(200,109,-3)]; fill(hx('c07a3a'),shape([ramp],13.6)); fill(hx('d9ab70'),shape([ramp],11)); fill(hx('9a6a3c'),shape([up],12.6)); fill(hx('d9ab70'),shape([up,ramp],11))
    cliff=Image.new('L',(N,N),0); ImageDraw.Draw(cliff).rectangle((*s.p(140,-26),*s.p(206,26)),fill=255); wall(cliff,8); fill(hx('b9c862'),cliff); s.rect((44,82,-5.5,5.5),hx('d9ab70')); s.rect((140,206,-6,6),hx('d9ab70'))
    s.rect((80,142,-7.6,11),hx('8a5530')); 
    for i in range(16): s.rect((80+62*i/16,80+62*(i+1)/16,-7.6,7.6),[hx('ffcf8c'),hx('e0a050')][i%2])
    a,b=s.p(0,11.5)
    for c,k in((hx('ffdf9e'),1.08),(hx('b85f1c'),1),(hx('d98a3c'),.72)): s.d.ellipse((a-27*k*s.k,b-15*k*s.k,a+27*k*s.k,b+15*k*s.k),fill=c)
    for q in D['dock']: t=math.radians(q[3]); s.line([(q[0]-3*math.sin(t),q[2]-3*math.cos(t)),(q[0]+9*math.sin(t),q[2]+9*math.cos(t))],hx('b07a45'),4.4)
    sys.path.insert(0,HERE+'/../pancake_pass'); from pancake_names import SHOPS
    C=dict(stack=['f0b868']*4,syrup=['f2c14a','4f9fd8','5f9a45','d8432f'],toaster=['f07f52','f2c23f','4fae9f','8f7fd8'],waffle=['fff6e6','fff6e6','ffd6e2','8a5636'],egg=['fff2dc']*4,bowl=['3fa6a0','f2b93f','e8703f','4a86d0']); W=dict(stack='c98a44',syrup='c4681e',toaster='c3ccd3',waffle='e0a050',egg='7fae48',bowl='fff0d0'); G=dict(stack='o',syrup='o',toaster='a',waffle='b',egg='o',bowl='o')
    def topping(k,p):
        x,z=back(p,p['d']*.5)
        if k[1]=='stack': s.disc(x,z,5,hx('b85f1c'),9.5); s.poly([(x-2,z-2),(x+2,z-2),(x+2,z+2),(x-2,z+2)],hx('ffe27a'),11)
        if k[1]=='egg': s.disc(x,z,4,hx('ffb92e'),10)
        if k[1]=='bowl': [s.disc(x+3.4*math.cos(i*1.05),z+3.4*math.sin(i*1.05),1.7,hx(['d8432f','fbae35','5f9a45','9a6fce','4f9fd8','e2559f'][i]),9.5) for i in range(6)]
        if k[1]=='waffle': [s.disc(x+a,z+c,1.5,hx('d8432f'),11) for a,c in((-3,0),(3,0),(0,-3),(0,3))]
    for p,k in zip(D['place'],SHOPS): s.add(p['p'][2],shop,s,k[1],p['p'][0],p['p'][2],p['yaw'],p['w'],p['d'],(hx(C[k[1]][k[2]]),hx(W[k[1]]),G[k[1]]),1.12); s.add(p['p'][2]+.1,topping,k,p)
    def pot():
        q=[(5+9*math.cos(i*math.pi/10),93+9*math.sin(i*math.pi/10)) for i in range(20)]; s.line([(13,93),(20,90),(20,98),(13,99)],hx('f6c944'),2.6,8); s.block(q,14,hx('f6c944'),hx('3f7fd0')); a,b=s.p(5,93,14); words(s.d,a,b,'HQ',int(11*s.k),(255,255,255),hx('b22f2a'),int(1.1*s.k))
    s.add(103,pot)
    def stack():
        for i in range(8): s.disc(.7*math.sin(i*2),-14,15.6-.3*i,hx('c98a44'),i*4,line=hx('9a5f28')); s.disc(.7*math.sin(i*2),-14,15-.3*i,hx('f0b868') if i<7 else hx('b85f1c'),i*4+1.6)
        s.d.polygon([s.p(-3,-2,28),s.p(4,-2,28),s.p(5,6,0),s.p(-3,6,0)],fill=hx('b85f1c')); s.poly([(-8,-20),(-3,-20),(-3,-15),(-8,-15)],hx('ffe27a'),33)
        s.d.polygon([s.p(4,-13,38),s.p(8,-13,46),s.p(20,-13,47),s.p(21,-13,33),s.p(8,-13,33)],fill=hx('cf7326')); [s.disc(x,-13,1.5,(255,255,255),42) for x in(12,16)]; [s.disc(x,-13,.7,hx('35211c'),42) for x in(12,16)]
    s.add(2,stack)
    keep=[(*back(p,6),12) for p in D['place']]+[(5,92,17),(110,0,20),(0,0,84)]; T=[hx('e8862c'),hx('d9502c'),hx('f0b53a'),hx('b9a63a'),hx('c96f2a')]
    sprinkle(s,R,land,shape([low],19,[(170,0,34,28)]),keep,lambda x,z:s.tree(x,z,T[int(x+z)%5],4.9),150)
    s.flush(); finish(s,[(acorn_sign,-140,128)],'acorn_acres_19300_english.png')
def gear(s,x,z,r,c,y=0,n=10,hole=.38):
    a,b=s.p(x,z,y); k=r*s.k
    s.d.polygon([(a+k*q*math.cos(t),b+k*q*math.sin(t)) for i in range(n) for q,t in(((1,(i-.3)*2*math.pi/n)),((1,(i+.1)*2*math.pi/n)),((.78,(i+.24)*2*math.pi/n)),((.78,(i+.56)*2*math.pi/n)))],fill=c,outline=sh(c,.55)); s.disc(x,z,r*hole,sh(c,.5),y)
def nation_sign():
    im=Image.new('RGBA',(600,520),(0,0,0,0)); d=ImageDraw.Draw(im); I=hx('2b2d36')
    for i in range(12):
        t=i*math.pi/6; d.polygon([(300+q*math.cos(t+u),250+q*math.sin(t+u)) for q,u in((170,-.2),(238,-.12),(238,.12),(170,.2))],fill=hx('f2bd3c'),outline=I)
    d.ellipse((92,42,508,458),fill=hx('f2bd3c'),outline=I,width=12); d.rounded_rectangle((140,70,460,330),40,fill=hx('8f9bb0'),outline=I,width=12)
    for k in(-1,1):
        d.ellipse((300+k*78-52,128,300+k*78+52,232),fill=hx('e23a2e'),outline=I,width=9); d.ellipse((300+k*70-14,172,300+k*70+14,200),fill=hx('ffe9a0')); d.polygon([(300+k*12,172),(300+k*150,96),(300+k*150,140),(300+k*12,206)],fill=I)
    d.rectangle((185,256,415,304),fill=(255,255,255),outline=I,width=8); [d.line((x,256,x,304),fill=I,width=8) for x in(231,277,323,369)]
    d.rounded_rectangle((10,312,590,506),30,fill=hx('3a3f4c'),outline=hx('f2bd3c'),width=14); words(d,300,366,'COG',100,hx('ffe08a'),I,10); words(d,300,452,'NATION',100,hx('ffe08a'),I,10); return im.resize((110,95),Image.LANCZOS)
def cabin_sign():
    im=Image.new('RGBA',(600,520),(0,0,0,0)); d=ImageDraw.Draw(im); B=hx('a5683a')
    d.rectangle((110,190,490,440),fill=B,outline=hx('5b3820'),width=12); [d.line((110,y,490,y),fill=hx('7c4b28'),width=8) for y in range(232,440,42)]; d.polygon([(50,210),(300,40),(550,210)],fill=hx('4f8f4a'),outline=hx('2c5a2c'))
    d.rounded_rectangle((20,270,580,470),34,fill=hx('f7e7c0'),outline=hx('5b3820'),width=14); words(d,300,325,'ELEVATOR',98,hx('d9502c'),hx('fff6e2'),6); words(d,300,414,'UP',98,hx('d9502c'),hx('fff6e2'),6); return im.resize((104,90),Image.LANCZOS)
def pipeline():
    """The tunnel seen with its roof off. The road is both lanes of the Cogs' own walk."""
    F=ROOT+'/assets/cog_nation/'; D=load(F+'pipeline_pass.json'); W=load(F+'pipeline_pass_suits.json'); s=Card(20100); R=random.Random(33); shape,fill=painter(s)
    way=[(p[0],p[2]) for p in W['points']]; way=way+way[:1]; far=D['far']; ends=[[(0,-4),(0,44)],[(way[len(way)//2][0],way[len(way)//2][1]),(far[0],far[1])]]; L=[way]+ends
    hx0,hz0=D['hide'][0],D['hide'][2]
    land=grow(shape(L,44,[(hx0,hz0,26,26)]),8*s.k); lip=ImageChops.offset(land,0,int(6*s.k)); fill(hx('4a2f22'),lip); fill(hx('8a5a3c'),land)
    d=ImageDraw.Draw(s.im)
    for i in range(1500):
        x,z=R.uniform(s.x-s.w/2,s.x+s.w/2),R.uniform(s.z-s.w/2,s.z+s.w/2); a,b=map(int,s.p(x,z))
        if 30<a<N-30 and 30<b<N-30 and min(land.getpixel((a+u,b+v)) for u,v in((0,0),(24,0),(-24,0),(0,24),(0,-24)))>200: r=R.uniform(1,3.2); s.disc(x,z,r,hx(R.choice(['9c6a48','7a4e34','a87854'])),0,hx('5f3c28'),.3)
    fill(hx('6a4630'),shape(L,27)); fill(hx('f2bd3c'),shape(L,15.5)); fill(hx('2f323c'),shape(L,14.2)); fill(hx('9aa3b2'),shape(L,13))
    for k in range(len(way)-1):                      # the joins of the steel plates
        a,b=way[k],way[k+1]; l=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; u=((b[0]-a[0])/l,(b[1]-a[1])/l); s.line([(a[0]-u[1]*4,a[1]+u[0]*4),(a[0]+u[1]*4,a[1]-u[0]*4)],hx('7d8696'),.9)
    C={2:'7a4a2c',5:'3f8f5a',8:'4f7fc4',11:'4f5fa8',14:'a8466a'}
    def tower(x,z,t,c):
        # The front looks the way the plan turns it, and the tower stands behind it.
        q=turn(x,z,t,[(-18,2),(18,2),(18,-20),(-18,-20)]); s.block(q,24,hx('5c6270'),hx(c),None); m=turn(x,z,t,[(0,-9)])[0]; gear(s,m[0],m[1],11.5,hx('f2bd3c'),24)
        for k in(-1,1): s.disc(m[0]+k*4.2,m[1]-.5,3.5,hx('e23a2e'),24,hx('2b2d36'),.6); a=s.p(m[0]+k*.5,m[1]-1,24); b=s.p(m[0]+k*8.6,m[1]-5.6,24); s.d.line([a,b],fill=hx('2b2d36'),width=int(2*s.k))
    for b,x,y,z,t in D['deep']: s.add(z+8,tower,x,z,t,C[b])
    def office(x,z,t,i):
        q=turn(x,z,t,[(-11,1),(11,1),(11,-11),(-11,-11)]); s.block(q,12,hx(['8d95a6','a89a86','7f8c86'][i%3]),hx('6b7180')); m=turn(x,z,t,[(0,-5)])[0]; s.disc(m[0],m[1],3,hx('f2bd3c'),12,hx('2b2d36'),.5)
    near=[(r[1],r[3]) for r in D['deep']]; done=[]; road=shape(L,17); on=lambda m,x,z:m.getpixel(tuple(int(max(0,min(N-1,v))) for v in s.p(x,z)))>0
    for i,r in enumerate(D['label']):
        x,z,t=r[1],r[3],r[4]
        if r[7]!='amber' or on(road,x,z) or math.hypot(x-hx0,z-hz0)<14 or any(math.hypot(x-a,z-b)<30 for a,b in near+done): continue
        done.append((x,z)); s.add(z+4,office,x,z,t,i)
    for r in D['spin'][::2]:
        if on(land,r[0],r[2]): s.add(r[2],gear,s,r[0],r[2],r[4]*1.15,hx('c98b3a'),r[1]*.5)
    # The hideout is a secret, so it is left off.
    s.flush(); finish(s,[(cabin_sign,0,52),(nation_sign,far[0],far[1]-10)],'cog_nation_20100_english.png')
def pass_sign():
    im=Image.new('RGBA',(600,520),(0,0,0,0)); d=ImageDraw.Draw(im); I=hx('2b2d36'); C=hx('b9633a')
    d.rounded_rectangle((90,60,510,210),70,fill=C,outline=I,width=12); [d.rounded_rectangle((x,40,x+70,230),16,fill=hx('f2bd3c'),outline=I,width=10) for x in(60,265,470)]
    d.rounded_rectangle((10,270,590,490),34,fill=hx('3a3f4c'),outline=hx('f2bd3c'),width=14); words(d,300,330,'PIPELINE',96,hx('ffe08a'),I,10); words(d,300,426,'PASS',96,hx('ffe08a'),I,10); return im.resize((110,95),Image.LANCZOS)
def tape():
    """Red Tape Row: a checkered floor with a red carpet, between filing cabinets, and the hall with no bottom."""
    F=ROOT+'/assets/cog_nation/'; D=load(F+'red_tape_row.json'); W=load(F+'red_tape_row_suits.json'); s=Card(20200); R=random.Random(8); shape,fill=painter(s)
    way=[(p[0],p[2]) for p in W['points']]; h=len(way)//2; mid=[((way[i][0]+way[-i-2][0])/2,(way[i][1]+way[-i-2][1])/2) for i in range(h)]; far=D['far']; L=[[(0,40)]+mid+[tuple(far)]]; hall=(-195,-150); pit=[(hall[0],hall[1],60,108)]
    land=grow(shape(L,50,pit),6*s.k); lip=ImageChops.offset(land,0,int(6*s.k)); fill(hx('2b303c'),lip); fill(hx('7f8da6'),land); d=ImageDraw.Draw(s.im)
    def inside(m,x,z,g=0): a,b=s.p(x,z); return all(0<=int(a+u)<N and 0<=int(b+v)<N and m.getpixel((int(a+u),int(b+v)))>0 for u,v in((-g,-g),(g,-g),(-g,g),(g,g)))
    for i in range(-60,61):                          # the tops of the cabinets
        for j in range(-60,61):
            x,z=s.x+i*8,s.z+j*8
            if inside(land,x,z,int(3.6*s.k)): s.d.polygon([s.p(x+a*3.5,z+b*3.5) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))],fill=hx(['8f9db6','97a5bd','8896af'][(i*7+j*3)%3]),outline=hx('5d6a82')); s.disc(x,z+1.2,1.0,hx('f2bd3c'),0)
    fill(hx('efe6c8'),shape([],1,[(hall[0],hall[1],46,92)]))
    for i in range(240):
        x,z=hall[0]+R.uniform(-31,31),hall[1]+R.uniform(-64,64); t=R.uniform(0,180); s.d.polygon([s.p(*q) for q in turn(x,z,t,[(-3,4),(3,4),(3,-4),(-3,-4)])],fill=hx(R.choice(['fffaf0','f7e3a8','e9edf2'])),outline=hx('b5a98c'))
    fill(hx('3a4050'),shape(L,33)); floor=shape(L,31); fill(hx('cfc8b2'),floor)
    for i in range(-60,61):
        for j in range(-60,61):
            x,z=s.x+i*8,s.z+j*8
            if (i+j)%2 and inside(floor,x,z,int(3.8*s.k)): s.d.polygon([s.p(x+a*4,z+b*4) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))],fill=hx('8d9ca2'))
    fill(hx('f2bd3c'),shape(L,11.5)); fill(hx('d23b32'),shape(L,10))
    C={17:'a8466a',20:'3f8f5a',23:'4f7fc4',26:'d98240',29:'7a4a2c'}
    def tower(x,z,t,c):
        q=turn(x,z,t,[(-16,2),(16,2),(16,-15),(-16,-15)]); s.block(q,30,hx(c),hx('5c6270'),None); m=turn(x,z,t,[(0,-6)])[0]; gear(s,m[0],m[1],10,hx('f2bd3c'),30)
        for k in(-1,1): s.disc(m[0]+k*4,m[1]-.5,3.6,hx('fff3d0'),30,hx('2b2d36'),.7); s.disc(m[0]+k*3.6,m[1],1.9,hx('e23a2e'),30)
    for b,x,y,z,t in D['deep']: s.add(z+8,tower,x,z,t,C[b])
    def stamp():
        x,z=D['stamp'][0],D['stamp'][2]; s.block(turn(x,z,0,[(-15,13),(15,13),(15,-13),(-15,-13)]),8,hx('7a4a34'),hx('9a6244'),None); s.block(turn(x,z,0,[(-9,7),(9,7),(9,-7),(-9,-7)]),16,hx('d2352f'),hx('f2bd3c'),None); s.disc(x,z,5,hx('7a4a34'),26,hx('3c2418'),.7)
    s.add(D['stamp'][2]+10,stamp); s.flush(); finish(s,[(pass_sign,0,50),(nation_sign,far[0],far[1]-8)],'cog_nation_20200_english.png')
CORP=ROOT+'/assets/gui/cogs/%sIcon.png'
def tag(t,c,size=25,ink='fff6e2'):
    """A name on a board, as big as it will be on the card."""
    def draw():
        L=t.split('\n'); f=ImageFont.truetype(FONT,size*3); w=max(f.getsize(a)[0] for a in L)+size*2; h=int(len(L)*size*3.05+size*1.1); im=Image.new('RGBA',(w,h),(0,0,0,0)); d=ImageDraw.Draw(im)
        d.rounded_rectangle((3,3,w-4,h-4),int(size*.9),fill=hx('2b2d36'),outline=hx(c),width=8)
        for i,a in enumerate(L): words(d,w/2,size*.55+size*3.05*(i+.5),a,size*3,hx(ink),hx('15161c'),5)
        return im.resize((w//3,h//3),Image.LANCZOS)
    return draw
def stop_sign():
    im=Image.new('RGBA',(150,150),(0,0,0,0)); d=ImageDraw.Draw(im); I=hx('2b2d36'); d.ellipse((6,6,144,144),fill=hx('f2bd3c'),outline=I,width=9); d.rounded_rectangle((40,30,110,108),16,fill=hx('d23b32'),outline=I,width=7)
    d.rectangle((50,46,100,70),fill=hx('dff0ff'),outline=I,width=5); [d.ellipse((x-7,82,x+7,96),fill=hx('ffe9a0')) for x in(57,93)]; d.line((46,122,60,108),fill=I,width=8); d.line((104,122,90,108),fill=I,width=8); return im.resize((42,42),Image.LANCZOS)
def city():
    """The Cog Nation city: Chairman Tower in its ring of lava, with the districts round it and the train between them."""
    D=load(ROOT+'/assets/cog_nation/cog_city.json'); s=Card(20400); R=random.Random(20400); shape,fill=painter(s); I=hx('2b2d36'); gold=hx('f2bd3c')
    at=lambda deg,r:(r*math.sin(math.radians(deg)),-r*math.cos(math.radians(deg))); ring=lambda r:[at(a,r) for a in range(0,361,3)]
    land=shape([[(0,1500),(0,1640)]],95,[(0,0,1590,1590)]); lip=ImageChops.offset(land,0,int(36*s.k)); lip.paste(0,(0,0,N,N//4)); fill(hx('2b303c'),lip); fill(hx('7f8da6'),land); px=land.load()
    for i in range(-38,39):                          # plates with a rivet
        for j in range(-38,42):
            x,z=i*43,j*43; q=[s.p(x+a*19,z+b*19) for a,b in((-1,-1),(1,-1),(1,1),(-1,1))]
            if all(0<=u<N and 0<=v<N and px[int(u),int(v)] for u,v in q): s.d.polygon(q,fill=hx(['8f9db6','97a5bd','8896af'][(i*7+j*3)%3])); s.disc(x,z,4,hx('b9c3d6'))
    P={250:('a8466a','Sales'),208:('3f8f5a','Money'),152:('4f7fc4','Legal'),110:('8a5a36','Corp'),62:('d98240','Proto')}; bear=lambda g:(180-g)%360   # the plan counts from the front of the plaza
    way=dict((g,at(bear(g),1)) for g in list(P)+[298,26]); far=1300
    roads=[[(x*470,z*470),(x*far,z*far)] for x,z in way.values()]
    def street(L,w): fill(hx('f2bd3c'),shape(L,w+5)); fill(hx('3f4554'),shape(L,w))
    for r in(1500,800,612): street([ring(r)],17)
    for g,(c,_) in list(P.items())+[(298,('7d5a9c','')),(26,('b08a5a',''))]:
        x,z=way[g][0]*far,way[g][1]*far; h=(225 if g!=26 else 105); t=math.degrees(math.atan2(way[g][0],way[g][1])); x,z=(x,z) if g!=26 else (D['plot'][0],D['plot'][2])
        for grow_,col in((16,I),(0,hx(c))): s.poly(turn(x,z,t,[(-h-grow_,h+grow_),(h+grow_,h+grow_),(h+grow_,-h-grow_),(-h-grow_,-h-grow_)]),col)
        if g!=26: s.poly(turn(x,z,t,[(-h+24,h-24),(h-24,h-24),(h-24,-h+24),(-h+24,-h+24)]),tuple(int(v*.62+255*.38) for v in hx(c)))
    street(roads,23)
    fill(I,shape([],1,[(0,0,606,606)])); fill(hx('f08a24'),shape([],1,[(0,0,590,590)]))
    for i in range(150): a,r=R.uniform(0,360),R.uniform(500,575); x,z=at(a,r); s.disc(x,z,R.uniform(5,13),hx(R.choice(['ffc04a','ffd76a','d9601c'])))
    street([[(x*455,z*455),(x*640,z*640)] for x,z in way.values()],23)
    fill(I,shape([],1,[(0,0,486,486)])); fill(hx('cfc8b2'),shape([],1,[(0,0,470,470)]))
    for r in(440,400): s.d.ellipse((*s.p(-r,-r),*s.p(r,r)),outline=hx('b3372f' if r==440 else 'd9a63a'),width=9)
    fill(gold,shape([[(0,350),(0,1640)]],37)); fill(hx('d23b32'),shape([[(0,350),(0,1640)]],28))
    def office(x,z,t,w,h,c): s.block(turn(x,z,t,[(-w,22),(w,22),(w,-22),(-w,-22)]),h,hx(c),hx('4c5468'),None)
    for r,n in((700,58),(890,70)):                   # the offices between the rings
        for i in range(n):
            a=i*360.0/n; x,z=at(a,r)
            if abs(x)<85 and z>0 or any(abs(x*w[1]-z*w[0])<78 and x*w[0]+z*w[1]>0 for w in way.values()): continue
            s.add(z,office,x,z,-a,R.uniform(20,29),R.uniform(40,130),R.choice(['6b7488','59627a','7a8296','4f6a8f','8a6a5a','5f7f74']))
    def hall(x,z,t,w,h,c,k): s.block(turn(x,z,t,[(-w,w*.7),(w,w*.7),(w,-w*.7),(-w,-w*.7)]),h,hx(c),hx(k),None)
    for g,(c,_) in P.items():
        X,Z=way[g][0]*far,way[g][1]*far; t=math.degrees(math.atan2(way[g][0],way[g][1]))
        for u,v,w,h in((-150,120,38,90),(150,120,38,120),(-150,-30,34,70),(150,-30,34,80),(-130,-150,32,60),(130,-150,32,60),(0,165,62,170)):
            q=turn(X,Z,t,[(u,v)])[0]; s.add(q[1],hall,q[0],q[1],t,w,h,c,'5c6270')
    X,Z=way[298][0]*far,way[298][1]*far
    for i in range(46):                              # what the Toons lost, in heaps
        a,r=R.uniform(0,6.3),R.uniform(20,175); s.disc(X+r*math.cos(a),Z+r*math.sin(a),R.uniform(12,24),hx(R.choice(['f7c948','e85d75','6fc3df','8fd18a','f3efe2','c58be0'])),0,I,5)
    def tower():
        s.block([(-225,40),(225,40),(225,-330),(-225,-330)],560,hx('3a4668'),hx('4b5a86'),None)
        for x in range(-195,200,30): s.line([(x,40),(x,40)],gold,1); s.d.line([s.p(x,40,40),s.p(x,40,545)],fill=hx('6b7cb0'),width=5)
        s.d.polygon([s.p(a,40,y) for a,y in((-95,555),(95,555),(0,300))],fill=hx('f4f1e6'),outline=I); s.d.polygon([s.p(a,40,y) for a,y in((-26,555),(26,555),(17,500),(40,210),(0,150),(-40,210),(-17,500))],fill=hx('d23b32'),outline=I)
        q=[s.p(a,40,y) for a,y in((-225,0),(225,0),(225,560),(-225,560))]; s.d.line(q+[q[0]],fill=I,width=13,joint='curve')
        s.d.rectangle((*s.p(-60,40,95),*s.p(60,40,0)),fill=hx('ffb43c'),outline=I,width=9)
    def hand(k):
        x=k*310; s.block([(x-62,40),(x+62,40),(x+62,-90),(x-62,-90)],240,hx('3a4668'),hx('4b5a86'),None)
        for u,v,r in((0,120,82),(-62,185,31),(-21,204,32),(21,204,32),(62,185,31),(-k*92,110,33)): s.disc(x+u,v,r+7,I,0)
        for u,v,r in((0,120,82),(-62,185,31),(-21,204,32),(21,204,32),(62,185,31),(-k*92,110,33)): s.disc(x+u,v,r,hx('fbf7ee'),0)
    s.add(41,tower); s.add(60,hand,-1); s.add(61,hand,1); s.flush()
    line=[(a[0],a[2]) for a in D['rail']['path'][::8]]; line.append(line[0])
    for c,w in((I,30),(gold,20)): s.d.line([s.p(*a) for a in line],fill=c,width=int(w*s.k),joint='curve')
    for a,b in zip(line[::3],line[1::3]): s.disc(a[0],a[1],6,hx('8a5f1c'))
    B=[(stop_sign,a[2],a[4]) for a in D['station']]
    for g,t in((250,'HARD SELL\nHEIGHTS'),(208,'PENNY PINCHER\nPLACE'),(152,'OBJECTION\nJUNCTION'),(110,'CORNER OFFICE\nCOMMONS'),(62,'BETA\nBLOCK')):
        c,n=P[g]; X,Z=way[g][0]*far,way[g][1]*far
        def crest(n=n): im=Image.new('RGBA',(84,84),(0,0,0,0)); ImageDraw.Draw(im).ellipse((1,1,82,82),fill=hx('f3efe2'),outline=I,width=5); q=Image.open(CORP%n).convert('RGBA').resize((60,60),Image.LANCZOS); im.alpha_composite(q,(12,12)); return im
        up=-1 if g in(250,208,152,110) else 1; B+=[(crest,X,Z-35 if up>0 else Z+66),(tag(t,{'a8466a':'e06a94','3f8f5a':'5fc47e','4f7fc4':'6fa4ee','8a5a36':'c98a58','d98240':'f29a50'}[c]),X,Z+(175 if up>0 else -148))]
    B+=[(tag('LOST & FOUND','b48be0',22),X0,Z0+190) for X0,Z0 in[(way[298][0]*far,way[298][1]*far)]]+[(tag('COMING\nSOON','f2bd3c',21),D['plot'][0],D['plot'][2]+10),(tag('CHAIRMAN PLAZA','f2bd3c',25),0,305),(tag('RED TAPE ROW','e0564c',22),0,1665)]
    finish(s,B,'cog_nation_20400_english.png')
ALL=dict(barnyard=barnyard,haywire=haywire,pitchfork=pitchfork,sleep=sleep,hickory=hickory,driftwood=driftwood,smore=smore,pancake=pancake,pipeline=pipeline,tape=tape,city=city)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    for f in sys.argv[3:] or ALL: ALL[f]()
