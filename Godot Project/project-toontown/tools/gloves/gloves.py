# Paints our own gloves. Run from the project folder:  python tools/gloves/gloves.py [FOLDER] [name ...]
# Positions are in the 256 x 512 layout of docs/glove-guide/glove_guide.png: the palm is the top half, the back of the
# hand the bottom half, the cuff is at the left and the fingertips at the right.
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import json,math,random,struct,sys,os
K=8; W,H=256*K,512*K; WHITE,INK=(252,252,250),(44,42,58)
def dk(c,k): return tuple(int(max(0,min(255,v*k))) for v in c)
def mix(a,b,t): return tuple(int(p+(q-p)*t) for p,q in zip(a,b))
def edge(c): return mix(dk(c,.38),(46,28,44),.35)
def oval(x,y,rx,ry=None,rot=0,n=36):
    ry=ry or rx; r=math.radians(rot); return [(x+rx*math.cos(a)*math.cos(r)-ry*math.sin(a)*math.sin(r),y+rx*math.cos(a)*math.sin(r)+ry*math.sin(a)*math.cos(r)) for a in[i*2*math.pi/n for i in range(n)]]
def smooth(P,n=8):
    k=len(P); out=[]
    for i in range(k):
        a,b,c,d=[P[(i+j)%k] for j in(-1,0,1,2)]
        for s in range(n):
            t=s/n; out.append(tuple(.5*(2*b[m]+(c[m]-a[m])*t+(2*a[m]-5*b[m]+4*c[m]-d[m])*t*t+(3*b[m]-a[m]-3*c[m]+d[m])*t**3) for m in(0,1)))
    return out
def blob(x,y,r,seed,k=8,wob=.22): R=random.Random(seed); return smooth([(x+r*(1+R.uniform(-wob,wob))*math.cos(i*2*math.pi/k),y+r*(1+R.uniform(-wob,wob))*math.sin(i*2*math.pi/k)) for i in range(k)])
def star(x,y,r,q=.46,k=5): return [(x+(r if i%2==0 else r*q)*math.sin(math.pi*i/k),y-(r if i%2==0 else r*q)*math.cos(math.pi*i/k)) for i in range(2*k)]
def fat(P,w):
    L,R=[],[]
    for i,p in enumerate(P):
        a,b=P[max(i-1,0)],P[min(i+1,len(P)-1)]; l=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; q=(w[0]+(w[1]-w[0])*i/(len(P)-1)) if isinstance(w,tuple) else w; nx,ny=-(b[1]-a[1])/l*q/2,(b[0]-a[0])/l*q/2; L.append((p[0]+nx,p[1]+ny)); R.append((p[0]-nx,p[1]-ny))
    return L+R[::-1]
def back(P,x=112,y=430,s=1): return [(x+q*.76*s,y-p*s) for p,q in P]      # upright while the arms hang down
def palm(P,x=126,y=166,s=1): return [(x-q*s,y+p*s) for p,q in P]          # upright on a raised hand
def hands():
    """The outline of both halves, off the hands of a Toon."""
    data=open('assets/toons/parts/torso_ms.glb','rb').read(); n=struct.unpack_from('<I',data,12)[0]; J=json.loads(data[20:20+n].decode()); B=data[28+n:]
    def rows(i):
        a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; f='<'+{5123:'H',5125:'I',5126:'f'}[a['componentType']]*{'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]; s=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride') or struct.calcsize(f); return [struct.unpack_from(f,B,s+st*k) for k in range(a['count'])]
    m=Image.new('L',(1024,2048)); d=ImageDraw.Draw(m)
    for o in J['nodes']:
        if 'mesh' in o and o.get('name','').startswith('hands'):
            for p in J['meshes'][o['mesh']]['primitives']:
                uv=rows(p['attributes']['TEXCOORD_0']); ix=[r[0] for r in rows(p['indices'])] if 'indices' in p else list(range(len(uv)))
                for k in range(0,len(ix),3): d.polygon([(uv[j][0]*1024,uv[j][1]*2048) for j in ix[k:k+3]],fill=255)
    return m
OUTLINE=hands()
class Glove:
    def __init__(s,base,seed=1): s.im=Image.new('RGB',(W,H),base); s.base=base; s.r=random.Random(seed); s.lines=True; s.gloss=0
    def put(s,P,c,o=1.6,soft=1,drop=1,half=None):
        P=[(p[0]*K,p[1]*K) for p in P]; pad=30; x0,y0=int(min(p[0] for p in P))-pad,int(min(p[1] for p in P))-pad; w,h=int(max(p[0] for p in P))+pad-x0,int(max(p[1] for p in P))+pad-y0
        Q=[(p[0]-x0,p[1]-y0) for p in P]; m=Image.new('L',(w,h)); ImageDraw.Draw(m).polygon(Q,fill=255); keep=Image.new('L',(w,h),255)
        if half is not None: keep.paste(0,(0,0,w,h)); a,b=(0,H//2) if half=='p' else (H//2,H); keep.paste(255,(0,max(a-y0,0),w,max(min(b-y0,h),0)))
        go=lambda im,mask: s.im.paste(im,(x0,y0),ImageChops.multiply(mask,keep))
        if drop: go(Image.new('RGB',(w,h),(36,22,48)),ImageChops.offset(m,5,10).filter(ImageFilter.GaussianBlur(9)).point(lambda v:int(v*.36*drop)))
        if o: d=m.filter(ImageFilter.GaussianBlur(o*K*.62)).point(lambda v:255 if v>22 else 0).filter(ImageFilter.GaussianBlur(2)); go(Image.new('RGB',(w,h),edge(c)),d)
        body=Image.new('RGB',(w,h),c)
        if soft:
            q=max(8,min(34,min(w-60,h-60)/6)); a=m.filter(ImageFilter.GaussianBlur(q)); body.paste(dk(c,.66),(0,0),ImageChops.subtract(m,ImageChops.offset(a,int(-q*.6),int(-q*.8))).point(lambda v:int(min(255,v*.8*soft)))); body.paste(mix(c,WHITE,.75),(0,0),ImageChops.subtract(m,ImageChops.offset(a,int(q*.7),int(q*.9))).point(lambda v:int(min(255,v*.6*soft))))
        go(body,m.filter(ImageFilter.GaussianBlur(1)))
    def cuff(s,c,x=33,**k):
        for y in(0,256): s.put([(-9,y-9),(x,y-9),(x,y+265),(-9,y+265)],c,half='p' if y==0 else 'b',**k)
    def ring(s,x,w,c,**k):
        for y in(0,256): s.put([(x,y-9),(x+w,y-9),(x+w,y+265),(x,y+265)],c,half='p' if y==0 else 'b',**k)
    def fill(s,c,half): s.im.paste(c,(0,0,W,H//2) if half=='p' else (0,H//2,W,H))
    def save(s,path):
        im=s.im.resize((1024,2048),Image.LANCZOS)
        # From far away a tall Toon in shorts only shows this one spot.
        ImageDraw.Draw(im).rectangle((213*4-8,259*4,242*4+8,316*4),fill=s.base)
        shade=Image.new('L',im.size,255)
        for a in(0,1024):
            part=OUTLINE.crop((0,a,1024,a+1024)); big=Image.new('L',(1224,1224)); big.paste(part,(100,100)); soft=big.filter(ImageFilter.GaussianBlur(30)).crop((100,100,1124,1124))
            lit=soft.point(lambda v:int(255*(.60+.40*min(1,max(0,(v-118)/92.)))**1.0)).point(lambda v,a=a:int(v*(.95 if a==0 else 1)))
            # Past the outline is plain, since the simple hands far away show that too.
            shade.paste(238,(0,a,1024,a+1024)); shade.paste(lit,(0,a),part.filter(ImageFilter.MaxFilter(21)).filter(ImageFilter.GaussianBlur(3)))
        if s.lines:                         # the three short lines that hint at fingers
            d=ImageDraw.Draw(shade); l=Image.new('L',im.size); e=ImageDraw.Draw(l)
            for y in(408,440,470): e.line([(150*4,y*4),(236*4,(y+(432-y)*.12)*4)],fill=255,width=11)
            shade.paste(110,(0,0),l.filter(ImageFilter.GaussianBlur(4)).point(lambda v:int(v*.75)))
        im=ImageChops.multiply(im,Image.merge('RGB',[shade,shade.point(lambda v:int(v*.985)),shade.point(lambda v:min(255,int(v*1.01)))]))
        if s.gloss:
            l=Image.new('L',im.size); d=ImageDraw.Draw(l)
            for y0 in(372,): d.line([(60*4,y0*4),(120*4,(y0+4)*4),(210*4,(y0+8)*4)],fill=255,width=30)
            d.line([(60*4,122*4),(200*4,112*4)],fill=200,width=24); d.ellipse((222*4,384*4,236*4,392*4),fill=255)
            im.paste((255,255,255),(0,0),l.filter(ImageFilter.GaussianBlur(9)).point(lambda v:int(v*s.gloss)))
        im.resize((512,1024),Image.LANCZOS).save(path)

def ladybug():
    g=Glove((226,44,40)); g.gloss=.5; g.lines=False; g.put(fat([(30,425),(262,425)],5),INK,o=0,soft=0,drop=0)
    for x,y,r in((72,392,14),(122,378,12),(168,396,15),(218,384,11),(72,462,14),(122,476,12),(168,456,15),(218,468,11),(100,310,11)): g.put(oval(x,y,r*.82,r),INK,o=0)
    for x,y in((66,140),(110,196),(116,120),(166,164),(214,124),(212,206),(98,56)): g.put(oval(x,y,12),INK,o=0)
    g.cuff(INK); return g
def bumblebee():
    g=Glove((255,205,40)); g.lines=False
    for x in(68,122,176,230): g.ring(x,24,INK,o=0,soft=.6,drop=0)
    for s in(-1,1): g.put(back(oval(s*30,-4,27,40,s*28)),(214,238,255),o=2)
    g.put(back(oval(0,2,11,27)),(255,226,120),o=2); g.cuff((255,240,190))
    for y in range(108,256,11): g.put(oval(34,y,7,8),(255,240,190),o=0); g.put(oval(34,y+264,7,8),(255,240,190),o=0)
    return g
def watermelon():
    g=Glove((58,160,66)); g.lines=False
    for i,y in enumerate(range(270,516,33)): g.put(fat([(x,y+7*math.sin(x/13+i)) for x in range(24,264,4)],13),(24,100,44),o=0,drop=0,soft=.4)
    g.fill((244,70,82),'p'); hub=(140,164)
    g.put(oval(140,164,124,92),(232,250,196),o=0,half='p',soft=0,drop=0); g.put(oval(140,164,116,84),(244,70,82),o=0,half='p',soft=.5,drop=0)
    for i in range(9): a=i*2*math.pi/9+.3; g.put(oval(140+68*math.cos(a),164+50*math.sin(a),8,5,math.degrees(a)),INK,o=0,half='p')
    for i in range(4): a=i*math.pi/2+.6; g.put(oval(140+28*math.cos(a),164+22*math.sin(a),7,4.5,math.degrees(a)),INK,o=0,half='p')
    g.put(oval(96,64,7,4.5,60),INK,o=0); g.cuff((186,232,120)); g.ring(28,5,(24,100,44),o=0); return g
def rainbow():
    g=Glove((120,206,255)); g.lines=False
    for i,c in enumerate(((236,58,62),(255,146,40),(255,222,60),(84,196,84),(62,142,240),(142,84,206))): g.ring(72+i*24,26,c,o=0,soft=.5,drop=.5)
    g.ring(216,60,(150,220,255),o=0,soft=.3,drop=0); g.cuff(WHITE,o=0)
    for y0 in(100,364):
        for i,y in enumerate(range(y0,y0+166,17)): g.put(oval(36+(i%2)*7,y,16,13),WHITE,o=0,drop=.6)
    return g
def bones():
    g=Glove((58,54,78)); g.lines=False; B=(250,246,232)
    def bone(x0,y0,x1,y1,w):
        a=math.atan2(y1-y0,x1-x0); n=(-math.sin(a)*w*.6,math.cos(a)*w*.6)
        for k in(-1,1):
            for x,y in((x0,y0),(x1,y1)): g.put(oval(x+n[0]*k,y+n[1]*k,w*.62),B,o=0,drop=.5)
        g.put(fat([(x0,y0),(x1,y1)],w),B,o=0,drop=0)
    for h in(0,-264):
        for i,y in enumerate((386,428,470)):
            y+=h; t=y+(428+h-y)*.18; bone(82,428+h+(y-428-h)*.72,132,y,9); bone(152,y,182,(y+t)/2,8.5); bone(202,t+(y-t)*.4,226,t,7.5)
        bone(100,350+h,106,318+h,8.5); bone(110,300+h,116,280+h,7.5)
        for y in(406,450): g.put(oval(56,y+h,9,10),B,o=0)
    g.cuff((255,140,40)); return g
def daisy():
    g=Glove((116,202,92)); g.lines=False
    def flower(P,x,y,s):
        for i in range(8): a=i*math.pi/4; g.put(P(oval(17*math.sin(a),-17*math.cos(a),7.5,14,math.degrees(a)),x,y,s),WHITE,o=1.4,drop=.6)
        g.put(P(oval(0,0,10.5),x,y,s),(255,200,40),o=1.4)
    for x,y,a in((60,472,30),(64,384,-30),(170,480,-20),(176,372,20)): g.put(oval(x,y,18,8,a),(62,150,62),o=1.2)
    flower(back,112,428,1.55); flower(back,200,404,.85); flower(back,196,470,.7); flower(palm,130,166,1.7); flower(palm,210,140,.75); flower(palm,84,64,.65)
    g.cuff((255,226,96)); return g
def zebra():
    g=Glove(WHITE,4); g.lines=False
    for h in(0,256):
        for i in range(8):
            x=52+i*27; y0,y1=h-4,h+262; wav=lambda y,i=i: 9*math.sin(y/21+i*1.9)
            if i%2: P=[(x+wav(y),y) for y in range(int(h+150),y1,4)]; g.put(fat(P,(3,15)),INK,o=0,soft=0,drop=0,half='p' if h==0 else 'b'); P=[(x+wav(y),y) for y in range(y0,int(h+128),4)]; g.put(fat(P,(15,3)),INK,o=0,soft=0,drop=0,half='p' if h==0 else 'b')
            else: g.put(fat([(x+wav(y),y) for y in range(y0,y1,4)],12+g.r.random()*3),INK,o=0,soft=0,drop=0,half='p' if h==0 else 'b')
    g.cuff((236,60,130)); return g
def tiger():
    g=Glove((255,150,42)); D=(64,38,40)
    g.lines=False; g.fill((255,236,206),'p')
    for i,x in enumerate((58,96,134,172,210)):
        for y0,y1 in((512,452),(330,400)): g.put(fat([(x+(t*14),y0+(y1-y0)*t) for t in[j/8 for j in range(9)]],(17,1.5)),D,o=0,soft=0,drop=0,half='b')
    for y in(290,312): g.put(fat([(60,y),(108,y-6)],(9,1)),D,o=0,soft=0,drop=0)
    P=(255,150,160); g.put(palm(smooth([(-28,18),(-20,-8),(0,-16),(20,-8),(28,18),(12,26),(-12,26)])),P,o=1.6)
    for x,y in((-34,-30),(-12,-46),(12,-46),(34,-30)): g.put(palm(oval(x,y,10,12)),P,o=1.4)
    g.cuff((255,246,228)); return g
def cow():
    g=Glove(WHITE); g.lines=False
    for x,y,r,k in((78,396,25,3),(140,462,29,5),(196,392,27,8),(232,470,20,9),(66,486,17,11),(108,300,17,12)): g.put([(112+(p-112)*1,q) for p,q in blob(x,y,r,k)],(60,52,60),o=0,soft=.6,drop=0)
    g.fill((255,190,196),'p'); g.put(palm(smooth([(-34,22),(-30,-6),(0,-20),(30,-6),(34,22),(0,34)])),(255,150,164),o=1.6)
    for x,y in((-13,8),(13,8)): g.put(palm(oval(x,y,6,8)),(190,84,106),o=0,drop=0)
    g.cuff((206,50,52)); g.put(oval(40,428,14,17),(255,204,60),o=2); g.put(oval(46,428,4,4),INK,o=0,drop=0); g.put(oval(24,166,11,14),(255,204,60),o=2,half='p'); return g
def piano():
    g=Glove((206,40,48)); g.lines=False; g.gloss=.35
    for h in(0,256):
        q='p' if h==0 else 'b'; g.put([(104,h+70),(262,h+70),(262,h+262),(104,h+262)],INK,o=0,half=q)
        for i in range(7): y=h+76+i*26; g.put([(110,y),(262,y),(262,y+23.5),(110,y+23.5)],WHITE,o=0,soft=.35,drop=0,half=q)
        for i in(0,1,3,4,5): y=h+101+i*26; g.put([(108,y-8.5),(184,y-8.5),(184,y+8.5),(108,y+8.5)],INK,o=0,soft=.5,half=q)
        g.put([(96,h+60),(106,h+60),(106,h+262),(96,h+262)],(255,204,60),o=1.2,half=q)
    g.cuff(INK); g.ring(27,6,(255,204,60),o=0); return g
def thunder():
    g=Glove((52,62,150)); g.lines=False; Y=(255,218,50); Z=[(8,-44),(-26,6),(-5,6),(-14,44),(27,-10),(6,-10),(22,-44)]
    g.put(back(Z,134,428,1.35),Y,o=2.4); g.put(back(Z,206,384,.5),Y,o=1.6); g.put(back(Z,206,474,.5),Y,o=1.6); g.put(palm(Z,130,166,1.35),Y,o=2.4); g.put(back(Z,104,310,.42),Y,o=1.4); g.put(palm(Z,96,54,.42),Y,o=1.4); g.cuff(Y); return g
def flames():
    g=Glove((62,48,62)); g.lines=False; g.gloss=.2
    for h in(0,256):
        q='p' if h==0 else 'b'
        for c,L in(((226,48,36),1.0),((255,134,30),.74),((255,222,70),.46)):
            P=[(-9,h-9)]
            for i in range(9):
                y=h+i*32-6; t=(150,196,128,206,150,214,140,190,150)[i]*L; P+=[(36+44*L,y-14),(t*.72+20,y-9),(t+14,y+1),(t*.7+20,y+8)]
            g.put(smooth(P+[(40,h+270),(-9,h+270)],5),c,o=0,soft=.4,drop=0,half=q)
    g.cuff((226,48,36)); return g
def night():
    g=Glove((62,58,142),7); g.lines=False
    for x,y,r in((170,480,46),(70,392,40),(180,100,50),(90,200,44)): g.put(oval(x,y,r*1.2,r*.62,20),(94,80,178),o=0,soft=0,drop=0)
    M=(255,232,130); m=lambda P,s:P([(30*math.cos(a)-8,30*math.sin(a)) for a in[math.radians(d) for d in range(50,311,8)]]+[(24*math.cos(a)+7,25*math.sin(a)) for a in[math.radians(d) for d in range(290,69,-8)]],s=s,**{'x':124 if P is back else 128})
    g.put(m(back,1.35),M,o=2); g.put(m(palm,1.35),M,o=2)
    for x,y,s in((186,392,12),(210,452,15),(172,484,9),(66,462,10),(66,388,12),(106,308,11)): g.put(back(star(0,0,1),x,y,s),WHITE if s<11 else M,o=1)
    for x,y,s in((198,130,13),(208,200,11),(70,128,11),(74,206,12),(90,60,11)): g.put(palm(star(0,0,1),x,y,s),WHITE if s<12 else M,o=1)
    g.cuff((255,214,80)); return g
def strawberry():
    g=Glove((236,48,62)); g.lines=False; g.gloss=.35
    for h in(4,260):
        for i in range(8):
            for j in range(8): x,y=66+i*25,h+j*34+(i%2)*17; g.put(oval(x,y,5.5,3.2),(255,226,120),o=1.2,drop=0,soft=0,half='p' if h<9 else 'b')
    G=(84,176,62)
    for h in(0,256):
        for i in range(6): y=h+84+i*33; g.put(smooth([(20,y-17),(46,y-11),(68,y),(46,y+11),(20,y+17)]),G,o=1.4,half='p' if h==0 else 'b')
    g.cuff(dk(G,.86)); return g
def swirly():
    g=Glove((255,112,178)); g.lines=False
    def spiral(f,x,y,R): g.put(oval(x,y,R*(.76 if f is back else 1)*1.06,R*1.06),(255,238,120),o=2); g.put(f(fat([(a/21.*R*.98/1.05*math.cos(a),a/21.*R*.98/1.05*math.sin(a)) for a in[i*.12 for i in range(3,176)]],R*.155),x,y),(130,70,200),o=0,soft=0,drop=0)
    spiral(back,116,428,62); spiral(palm,128,166,62); spiral(back,206,392,20); spiral(back,206,466,20); spiral(palm,214,160,20); spiral(back,104,308,18); spiral(palm,96,54,18); g.cuff((130,70,200)); return g
def pizza():
    g=Glove((255,208,88)); g.lines=False
    for h in(0,256): g.put(smooth([(-9,h-9)]+[(46+9*math.sin(i*1.7),h+i*24) for i in range(12)]+[(-9,h+270)],6),(216,58,40),o=0,half='p' if h==0 else 'b',drop=0)
    for x,y,r in((92,396,19),(152,440,20),(96,474,17),(204,392,18),(212,466,16),(104,306,13),(94,140,18),(148,186,20),(98,212,14),(198,130,18),(206,204,15),(94,56,13)):
        q=.78 if y>256 else 1; g.put(oval(x,y,r*q,r),(204,54,44),o=1.8)
        for a in(20,150,260): g.put(oval(x+r*q*.45*math.cos(math.radians(a)),y+r*.45*math.sin(math.radians(a)),2.4,2.8),(150,30,32),o=0,soft=0,drop=0)
    for x,y,a in((130,392,30),(182,482,-40),(174,412,70),(66,436,80),(130,132,-30),(176,162,50),(170,220,10),(64,178,80)): g.put(oval(x,y,10,4,a),(70,160,60),o=1)
    g.cuff((222,156,80)); return g
def dino():
    g=Glove((92,186,84)); g.lines=False
    for x,y,r in((70,372,9),(98,384,6),(160,368,8),(200,380,6),(72,484,9),(110,488,6),(164,490,8),(204,478,6),(104,330,7),(122,300,5)): g.put(oval(x,y,r*.8,r),(58,142,70),o=0,drop=0)
    for i,x in enumerate((60,98,136,174)): g.put(smooth([(x-21,428-15),(x-21,428+15),(x+8,428+11),(x+24,428),(x+8,428-11)],5),(255,150,50),o=2)
    g.fill((236,232,160),'p')
    for x in(66,96,126,156,186): g.put([(x,-9),(x+3,-9),(x+3,265),(x,265)],(196,186,110),o=0,soft=0,drop=0,half='p')
    for y in(382,426,470,110,162,214): g.put(smooth([(212,y-19),(212,y+19),(244,y+11),(270,y),(244,y-11)],5),(255,248,226),o=2)
    g.cuff((58,142,70)); return g
def froggy():
    g=Glove((110,200,80)); g.lines=False; g.gloss=.2
    for s in(-1,1):
        g.put(back(oval(s*31,-34,24,26)),(110,200,80),o=2.2); g.put(back(oval(s*31,-35,17,19)),WHITE,o=1.4); g.put(back(oval(s*28,-31,8,11)),INK,o=0,drop=0); g.put(back(oval(s*28-3,-36,3)),WHITE,o=0,drop=0,soft=0); g.put(back(oval(s*46,22,11,8)),(255,150,160),o=0,drop=0)
        g.put(back(oval(s*7,2,2.6,3.2)),(50,110,50),o=0,drop=0)
    g.put(back(fat([(x,24+20*math.cos(x/40*math.pi/2)) for x in range(-40,41,4)],6)),(150,40,52),o=0,drop=0,soft=0)
    g.put(back(smooth([(-12,42),(12,42),(11,62),(0,70),(-11,62)])),(255,110,130),o=1.6)
    g.fill((224,240,150),'p')
    for x,y,r in((212,112,15),(224,164,16),(212,214,15),(98,34,13),(116,164,34)): g.put(oval(x,y,r),(255,176,130),o=1.8)
    g.cuff((255,120,170)); g.put(back([(-22,-12),(0,-3),(22,-12),(22,12),(0,3),(-22,12)],44,428,1.0),(255,120,170),o=2); g.put(oval(44,428,5,6),(255,190,214),o=1.4); return g
def splat():
    g=Glove((250,248,242),5); C=((236,58,62),(255,206,44),(66,150,240),(98,200,84),(240,100,190),(255,140,40),(140,84,206))
    g.lines=False
    def splash(x,y,r,c,k):
        R=random.Random(k); q=.78 if y>256 else 1; P=[]; n=9
        for i in range(n):
            a=i*2*math.pi/n+R.uniform(-.12,.12); l=r*R.uniform(1.0,1.5); P+=[(x+q*r*.66*math.cos(a-.3),y+r*.66*math.sin(a-.3)),(x+q*l*math.cos(a-.08),y+l*math.sin(a-.08)),(x+q*l*math.cos(a+.08),y+l*math.sin(a+.08))]
        g.put(smooth(P,5),c,o=0,soft=.8,drop=.6)
        for i in range(3): a=R.uniform(0,6.3); g.put(oval(x+q*r*1.75*math.cos(a),y+r*1.75*math.sin(a),r*.14*q+1,r*.14+1),c,o=0,drop=0)
    for i,(x,y,r) in enumerate(((86,392,27),(144,462,30),(182,388,25),(222,452,22),(76,474,21),(104,306,17),(86,204,24),(130,136,31),(188,196,27),(212,126,21),(94,54,17))): splash(x,y,r,C[i%7],i+3)
    g.cuff((66,150,240)); return g
def sock():
    A=(70,170,176); g=Glove(A); g.lines=False
    for x in range(44,262,9): g.ring(x,1.6,dk(A,.86),o=0,soft=0,drop=0)
    g.ring(206,70,(244,120,70),o=1.2,drop=0)
    for x in(66,84): g.ring(x,9,(255,232,150),o=0,soft=.3,drop=0)
    for s,c in((-1,(255,206,60)),(1,(236,70,90))):
        g.put(oval(146,428+s*33,17,22),c,o=2); g.put(oval(146,428+s*33,11,14),dk(c,1.1),o=0,drop=0,soft=.5)
        for a,b in((-1,-1),(1,-1),(-1,1),(1,1)): g.put(oval(146+a*4,428+s*33+b*5,2.4,3),INK,o=0,drop=0,soft=0)
    for i in range(5): g.put(fat([(112-i%2*3,404+i*12),(124,410+i*9)],4.5),(255,120,60),o=1)
    g.put([(112,80),(262,80),(262,250),(112,250)],(206,54,70),o=2,half='p'); g.put(smooth([(100,136),(150,130),(204,144),(214,166),(204,188),(150,202),(100,196)]),(255,130,150),o=2); g.put(fat([(112,166),(196,166)],4),(220,90,116),o=0,drop=0,soft=0)
    g.cuff((255,232,150)); return g
ALL=[ladybug,bumblebee,watermelon,rainbow,bones,daisy,zebra,tiger,cow,piano,thunder,flames,night,strawberry,swirly,pizza,dino,froggy,splat,sock]
if __name__=='__main__':
    out=sys.argv[1] if len(sys.argv)>1 else 'assets/toons/accessories/gloves'
    for f in ALL:
        if len(sys.argv)<3 or f.__name__ in sys.argv[2:]: f().save(os.path.join(out,f.__name__+'.png'))
