"""The wallpaper, border, panelling, floor and moulding each house starts with. All drawn here.
python tools/estate_rooms/patterns.py assets/estate/rooms/tex"""
import sys,os,math,random
from PIL import Image,ImageDraw,ImageFilter
OUT=sys.argv[1]; K=3
def hx(s): return tuple(int(s[i:i+2],16) for i in(0,2,4))
def mu(c,k): return tuple(max(0,min(255,int(v*k))) for v in c)
def mx(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
class Sheet:
    """a picture that joins up with itself on every side"""
    def __init__(s,w,h,col): s.w,s.h=w,h; s.im=Image.new('RGB',(w*K,h*K),col); s.d=ImageDraw.Draw(s.im)
    def poly(s,P,c):
        for ox in(-s.w,0,s.w):
            for oy in(-s.h,0,s.h): s.d.polygon([((x+ox)*K,(y+oy)*K) for x,y in P],fill=c)
    def oval(s,x,y,a,b,c,rot=0):
        r=math.radians(rot); s.poly([(x+a*math.cos(t)*math.cos(r)-b*math.sin(t)*math.sin(r),y+a*math.cos(t)*math.sin(r)+b*math.sin(t)*math.cos(r)) for t in[2*math.pi*k/28 for k in range(28)]],c)
    def rect(s,x,y,w,h,c): s.d.rectangle([x*K,y*K,(x+w)*K-1,(y+h)*K-1],fill=c)
    def line(s,P,w,c):
        for ox in(-s.w,0,s.w):
            for oy in(-s.h,0,s.h): s.d.line([((x+ox)*K,(y+oy)*K) for x,y in P],fill=c,width=int(w*K),joint='curve')
    def grain(s,amount,seed,sx=1,sy=1):
        q=random.Random(seed); n=Image.new('L',(max(2,s.w//sx),max(2,s.h//sy))); n.putdata([q.randrange(256) for _ in range(n.width*n.height)]); n=n.resize(s.im.size,Image.BILINEAR)
        s.im=Image.composite(Image.new('RGB',s.im.size,(255,255,255)),Image.composite(s.im,Image.new('RGB',s.im.size,(0,0,0)),Image.new('L',s.im.size,255)),n.point(lambda v:int(max(0,v-128)*amount))); m=n.point(lambda v:int(max(0,128-v)*amount)); s.im=Image.composite(Image.new('RGB',s.im.size,(40,25,20)),s.im,m); s.d=ImageDraw.Draw(s.im)
    def save(s,name): s.im.resize((s.w,s.h),Image.LANCZOS).save(os.path.join(OUT,name+'.png'))
# ---- little emblems, about r tall ----------------------------------------------
def flower(s,x,y,r,c,c2):
    for k in range(5): a=2*math.pi*k/5-1.57; s.oval(x+r*.55*math.cos(a),y+r*.55*math.sin(a),r*.42,r*.36,c,math.degrees(a))
    s.oval(x,y,r*.3,r*.3,c2)
def shroom(s,x,y,r,c,c2):
    s.poly([(x-r*.22,y),(x+r*.22,y),(x+r*.3,y+r*.8),(x-r*.3,y+r*.8)],c2); s.poly([(x+r*.85*math.cos(a),y+r*.1-r*.8*math.sin(a)) for a in[math.pi*k/14 for k in range(15)]],c)
    for a,b,q in((-.35,-.3,.14),(.3,-.35,.17),(0,-.08,.1)): s.oval(x+a*r,y+b*r,q*r,q*r,(255,250,240))
def pump(s,x,y,r,c,c2):
    s.poly([(x-r*.1,y-r*.5),(x+r*.12,y-r*.5),(x+r*.25,y-r*.95),(x+r*.05,y-r*.95)],c2)
    for a,w,k in((-.5,.42,.86),(.5,.42,.86),(0,.42,1.0)): s.oval(x+a*r,y+r*.1,w*r,r*.65,mu(c,k))
def leaf(s,x,y,r,c,c2,rot=0):
    a=math.radians(rot); f=lambda u,v:(x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a)); s.poly([f(r*math.cos(math.pi*k/8)*1.0,r*.42*math.sin(math.pi*k/8)*(1 if k<=8 else -1)) for k in range(9)]+[f(-r*math.cos(math.pi*k/8),-r*.42*math.sin(math.pi*k/8)) for k in range(9)],c); s.line([f(-r*1.25,0),f(r*.8,0)],r*.09,c2)
def star(s,x,y,r,c,c2=None,n=5): s.poly([(x+(r if k%2==0 else r*.45)*math.sin(math.pi*k/n),y-(r if k%2==0 else r*.45)*math.cos(math.pi*k/n)) for k in range(2*n)],c)
def cherry(s,x,y,r,c,c2):
    s.line([(x-r*.4,y+r*.3),(x+r*.1,y-r*.8),(x+r*.45,y+r*.2)],r*.1,c2); s.oval(x-r*.42,y+r*.4,r*.38,r*.38,c); s.oval(x+r*.45,y+r*.3,r*.38,r*.38,mu(c,.9)); s.oval(x-r*.52,y+r*.28,r*.1,r*.1,(255,215,215)); leaf(s,x+r*.35,y-r*.75,r*.3,c2,mu(c2,.8),-20)
def anchor(s,x,y,r,c,c2=None):
    s.line([(x,y-r*.6),(x,y+r*.8)],r*.17,c); s.line([(x-r*.38,y-r*.3),(x+r*.38,y-r*.3)],r*.15,c); s.line([(x+r*.7*math.cos(a),y+r*.12+r*.7*math.sin(a)) for a in[math.pi*k/12 for k in range(13)]],r*.17,c); s.oval(x,y-r*.75,r*.2,r*.2,c)
    for k in(-1,1): s.poly([(x+k*r*.95,y+r*.2),(x+k*r*.5,y+r*.2),(x+k*r*.72,y-r*.18)],c)
def bat(s,x,y,r,c,c2=None):
    P=[(0,-.12),(.12,-.35),(.2,-.1),(.55,-.4),(1.1,-.28),(.95,.22),(.72,.05),(.5,.3),(.28,.12),(0,.45)]; s.poly([(x+a*r,y+b*r) for a,b in P]+[(x-a*r,y+b*r) for a,b in P[::-1]],c)
def planet(s,x,y,r,c,c2):
    s.oval(x,y,r*.6,r*.6,c); s.oval(x-r*.15,y-r*.2,r*.28,r*.2,mu(c,1.15)); s.line([(x+r*1.05*math.cos(t)*.95-r*.25*math.sin(t)*.3,y+r*.26*math.sin(t)-r*.35*math.cos(t)) for t in[-.35+3.85*k/20 for k in range(21)]],r*.13,c2)
# ---- floors ----------------------------------------------------------------------
def planks(name,c,seed,n=5,dark=.72,k=.13):
    s=Sheet(256,256,c); q=random.Random(seed); h=256/n
    for i in range(n):
        x=q.randrange(40,216)
        for j,(a,b) in enumerate(((0,x),(x,256))): s.rect(a,i*h,b-a,h,mu(c,q.uniform(1-k,1+k*.6)))
        for _ in range(9): y=i*h+q.uniform(4,h-4); a=q.uniform(0,256); s.line([(a,y),(a+q.uniform(20,60),y+q.uniform(-1.5,1.5))],1.1,mu(c,.86))
        s.rect(0,i*h,256,2.6,mu(c,dark)); s.rect(0,i*h+2.6,256,1.4,mu(c,1.12)); s.rect(x-1,i*h,2.6,h,mu(c,dark))
        for y in(.25,.75):
            for d in(-7,7): s.oval(x+d,i*h+h*y,1.7,1.7,mu(c,.6))
    s.save(name+'_floor')
def tiles(name,a,b,n=4,grout=None,emblem=None,seed=0):
    s=Sheet(256,256,a); q=random.Random(seed); w=256/n; g=grout or mu(a,.7)
    for i in range(n):
        for j in range(n):
            c=mu(a if (i+j)%2 else b,q.uniform(.95,1.04)); s.rect(i*w,j*w,w,w,g); s.rect(i*w+1.6,j*w+1.6,w-3.2,w-3.2,mu(c,.9)); s.rect(i*w+1.6,j*w+1.6,w-5,w-5,mu(c,1.1)); s.rect(i*w+4,j*w+4,w-8,w-8,c)
            if emblem and (i+j)%2==0: emblem(s,i*w+w/2,j*w+w/2,w*.3)
    s.save(name+'_floor')
def cobbles(name,a,moss,seed):
    s=Sheet(256,256,moss); q=random.Random(seed); n=6; w=256/n
    for i in range(n):
        for j in range(n):
            x=(i+.5+(.5 if j%2 else 0))*w+q.uniform(-4,4); y=(j+.5)*w+q.uniform(-4,4); r=w*q.uniform(.43,.5); c=mu(a,q.uniform(.86,1.08)); P=[(x+r*q.uniform(.9,1.08)*math.cos(t),y+r*.92*q.uniform(.9,1.08)*math.sin(t)) for t in[2*math.pi*k/11 for k in range(11)]]; s.poly([(u+1,v+2.5) for u,v in P],mu(moss,.62)); s.poly(P,c); s.poly([(x+(u-x)*.72-1.5,y+(v-y)*.72-2) for u,v in P],mu(c,1.08))
    for _ in range(60): x,y=q.uniform(0,256),q.uniform(0,256); s.oval(x,y,2.2,1.8,mu(moss,q.uniform(1.0,1.3)))
    s.save(name+'_floor')
def plates(name,c,line):
    s=Sheet(256,256,c)
    for i in range(2):
        for j in range(2):
            x,y=i*128,j*128; s.rect(x,y,128,128,mu(c,.62)); s.rect(x+2,y+2,124,124,mu(c,1.14)); s.rect(x+4,y+4,122,122,mu(c,1.0 if (i+j)%2 else .94))
            for a in(14,114):
                for b in(14,114): s.oval(x+a,y+b,4,4,mu(c,.7)); s.oval(x+a-.8,y+b-.8,2.8,2.8,mu(c,1.2))
            if (i+j)%2:
                for k in range(4): s.rect(x+34,y+36+k*16,60,7,mu(c,.78))
            else: s.rect(x+30,y+58,68,12,line); s.rect(x+30,y+58,68,3,mu(line,1.2))
    s.save(name+'_floor')
# ---- walls -----------------------------------------------------------------------
def paper(name,base,emblem,c,c2,r=19,stripe=None,seed=0,small=None):
    s=Sheet(256,256,base)
    if stripe:
        col,n=stripe; w=256/n/2
        for i in range(n): s.rect(i*2*w,0,w,256,col)
    for i,(x,y) in enumerate(((64,64),(192,192))): emblem(s,x,y,r,c,c2)
    for x,y in((192,64),(64,192)): (small or emblem)(s,x,y,r*(.55 if small else .8),c if small else mx(c,base,.35),c2)
    if not stripe:
        for x,y in((0,0),(128,128),(128,0),(0,128)): s.oval(x,y,2.6,2.6,mx(c,base,.45))
    s.save(name+'_paper')
def border(name,base,emblem,c,c2,edge):
    s=Sheet(128,128,base); s.rect(0,0,128,7,edge); s.rect(0,7,128,3,mu(edge,.8)); s.rect(0,118,128,10,edge); s.rect(0,115,128,3,mu(edge,1.12)); emblem(s,64,62,31,c,c2); s.oval(0,62,6,6,mx(c,base,.3)); s.save(name+'_border')
def panel(name,c,kind='boards',c2=None):
    s=Sheet(256,96,c)
    if kind=='boards':
        for i in range(8): s.rect(i*32,0,32,96,mu(c,1.0 if i%2 else .95)); s.rect(i*32,0,2.4,96,mu(c,.7)); s.rect(i*32+2.4,0,1.6,96,mu(c,1.13))
        for i in range(8): s.line([(i*32+18,12),(i*32+16,50),(i*32+19,88)],1.1,mu(c,.88))
    elif kind=='frames':
        for i in range(4): x=i*64; s.rect(x+8,16,48,64,mu(c,.78)); s.rect(x+11,20,45,60,mu(c,1.16)); s.rect(x+12,20,42,57,mu(c,.95))
        if c2:
            for i in range(4): s.poly([(i*64+33,30),(i*64+44,48),(i*64+33,67),(i*64+22,48)],c2)
    elif kind=='stripes':
        for i in range(8): s.rect(i*32,0,16,96,c2)
    elif kind=='metal':
        for i in range(2):
            x=i*128; s.rect(x,0,2.5,96,mu(c,.65)); s.rect(x+2.5,0,2,96,mu(c,1.18))
            for a in(12,116):
                for b in(14,82): s.oval(x+a,b,3.4,3.4,mu(c,.7)); s.oval(x+a-.7,b-.7,2.3,2.3,mu(c,1.2))
            s.rect(x+30,40,68,14,c2); s.rect(x+30,40,68,4,mu(c2,1.2))
    elif kind=='crust':
        for i in range(8): s.oval(i*32+16,50,17,60,mu(c,.86)); s.oval(i*32+14,48,14,56,mu(c,1.06))
    s.rect(0,0,256,5,mu(c,1.18)); s.rect(0,5,256,2.4,mu(c,.7)); s.rect(0,88,256,8,mu(c,.8)); s.save(name+'_panel')
def mould(name,c,c2=None):
    s=Sheet(256,64,c); s.rect(0,0,256,14,mu(c,.86)); s.rect(0,14,256,4,mu(c,1.16)); s.rect(0,46,256,4,mu(c,.76)); s.rect(0,50,256,14,mu(c,1.08))
    for i in range(8): s.oval(i*32+16,32,8,8,c2 or mu(c,.84)); s.oval(i*32+15,31,5,5,mu(c2 or c,1.14))
    s.save(name+'_mould')
W=(255,255,255)
paper('cottage',hx('fffdf6'),flower,hx('e98a86'),hx('ffd86a'),20,small=lambda s,x,y,r,c,c2:leaf(s,x,y,r,hx('a9c98f'),hx('8fb377'),35)); border('cottage',hx('fffaf0'),flower,hx('e47d78'),hx('ffd86a'),hx('cfa276')); panel('cottage',hx('c99a68'),'frames'); planks('cottage',hx('c58f58'),3); mould('cottage',hx('b98553'))
paper('mushroom',hx('f6e7c8'),shroom,hx('e0574c'),hx('fffaf0'),24,small=lambda s,x,y,r,c,c2:leaf(s,x,y,r,hx('9fbf7b'),hx('7fa35e'),-40)); border('mushroom',hx('dbe6b4'),shroom,hx('e0574c'),hx('fffaf0'),hx('8a6a45')); panel('mushroom',hx('a8794e')); cobbles('mushroom',hx('c9b592'),hx('7c9a55'),4); mould('mushroom',hx('d8574b'),hx('fff6e6'))
paper('pumpkin',hx('ffe6b8'),pump,hx('f09437'),hx('6f9440'),24,small=lambda s,x,y,r,c,c2:leaf(s,x,y,r*1.1,hx('8fae56'),hx('6f9440'),30)); border('pumpkin',hx('f9c986'),pump,hx('ec7f28'),hx('5f8436'),hx('7a4d29')); panel('pumpkin',hx('8c5a32')); tiles('pumpkin',hx('d9894a'),hx('c87338'),4,hx('8a4f28')); mould('pumpkin',hx('6f9440'),hx('f3a048'))
paper('treehouse',hx('d9e6b0'),lambda s,x,y,r,c,c2:[leaf(s,x+r*.6*math.cos(a),y+r*.6*math.sin(a),r*.5,c,c2,math.degrees(a)) for a in(-2.4,-1.57,-.7)],hx('7fae4e'),hx('5c8a3a'),30,small=lambda s,x,y,r,c,c2:cherry(s,x,y,r*1.2,hx('dc5148'),hx('5c8a3a'))); border('treehouse',hx('c6d998'),lambda s,x,y,r,c,c2:leaf(s,x,y,r,c,c2,-18),hx('79a848'),hx('557f34'),hx('7d5532')); panel('treehouse',hx('95683f')); planks('treehouse',hx('a87647'),9,6,.66,.17); mould('treehouse',hx('85592f'),hx('8fbb5c'))
paper('bigtop',hx('fff4dc'),star,hx('f7c23c'),None,17,(hx('f0675c'),4)); border('bigtop',hx('3f78bf'),star,hx('ffd75a'),None,hx('ffe9a8')); panel('bigtop',hx('fff1d2'),'stripes',hx('4a86cc')); tiles('bigtop',hx('f6e2b6'),hx('d95a50'),4,hx('b98a5e')); mould('bigtop',hx('f2b93a'),hx('e2574c'))
paper('pie',hx('fde6e6'),cherry,hx('d9405a'),hx('6fa052'),26,small=lambda s,x,y,r,c,c2:star(s,x,y,r*.7,W,None,6)); border('pie',hx('fff6ea'),cherry,hx('d9405a'),hx('6fa052'),hx('f29bb0')); panel('pie',hx('e2ab63'),'crust'); tiles('pie',hx('fff3e2'),hx('f4a9b8'),4,hx('dca9a0')); mould('pie',hx('fffaf2'),hx('dd4a62'))
paper('lighthouse',hx('eef6fb'),anchor,hx('4f86bf'),None,22,(hx('d6e8f4'),4),small=lambda s,x,y,r,c,c2:star(s,x,y,r*.8,hx('e2675c'))); border('lighthouse',hx('2f5f94'),anchor,hx('f7f2e2'),None,hx('e8c98f')); panel('lighthouse',hx('eef2f2')); planks('lighthouse',hx('cda373'),21,7,.6,.08); mould('lighthouse',hx('d9574a'),hx('fff6e6'))
paper('spooky',hx('5d4a80'),lambda s,x,y,r,c,c2:(s.oval(x,y,r,r,c),s.oval(x+r*.42,y-r*.12,r*.82,r*.82,hx('5d4a80')),star(s,x+r*.45,y-r*.1,r*.3,c)),hx('c9b45e'),None,17,small=lambda s,x,y,r,c,c2:bat(s,x,y,r*1.4,hx('3f3160'))); border('spooky',hx('8a72b8'),bat,hx('2f2448'),None,hx('43355f')); panel('spooky',hx('4b3a68'),'frames',hx('7fb35a')); tiles('spooky',hx('3a3050'),hx('8b7ab0'),4,hx('241d36')); mould('spooky',hx('3f3158'),hx('8dc25f'))
paper('rocket',hx('2b3d73'),planet,hx('f2a24a'),hx('ffe2a1'),24,small=lambda s,x,y,r,c,c2:star(s,x,y,r*.7,hx('fff3c4'))); border('rocket',hx('dfe7ee'),lambda s,x,y,r,c,c2:(s.rect(0,y-9,128,18,c),s.rect(0,y-9,128,5,mu(c,1.15))),hx('e2574c'),None,hx('9fb0c0')); panel('rocket',hx('c3cfda'),'metal',hx('4f9ad6')); plates('rocket',hx('aebccb'),hx('f0b03c')); mould('rocket',hx('d5dee6'),hx('5fc3ea'))
# one sheet to look at
n=['cottage','mushroom','pumpkin','treehouse','bigtop','pie','lighthouse','spooky','rocket']; I=Image.new('RGB',(9*200,560),(90,90,90))
for i,k in enumerate(n):
    y=4
    for part,h in(('mould',40),('paper',190),('border',60),('panel',70),('floor',190)): I.paste(Image.open(os.path.join(OUT,k+'_'+part+'.png')).resize((192,h)),(i*200+4,y)); y+=h
if len(sys.argv)>2: I.save(sys.argv[2])
