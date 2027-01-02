"""What the Rangers made of the Broom Closet of Pipeline Pass: two bunk beds of mops, a bucket for a table, and a map on a dust sheet.
python closet.py "<assets/cog_nation>"     Panda's Python will do.
Writes closet_home.glb, whose origin is the foot of the closet's door (the room goes back along -Z), and tex/closet_map.png."""
import sys,os,math,random
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pressure_point'))
from PIL import Image,ImageDraw,ImageFilter,ImageFont
import build as first
from build import *
OUT=sys.argv[1]; first.OUT_=OUT; FONT=os.path.join(OUT,'..','toons','fonts','LilitaOne-Regular.ttf')
WOOD_,WOODL,STEEL_,BLUE,GREEN,RED_,SHEET=hexc('a8713c'),hexc('c98a4a'),hexc('8b97ac'),hexc('4f86c6'),hexc('4a9e5c'),hexc('d8453a'),hexc('f3ead2')
def paint():
    """Wanda drew it. North is at the bottom."""
    q=random.Random(7); im=Image.new('RGB',(1024,768),(243,232,204)); d=ImageDraw.Draw(im); f=lambda s:ImageFont.truetype(FONT,s)
    shade=Image.new('L',im.size,0); s=ImageDraw.Draw(shade)
    for x in(190,455,700,900): s.line([(x,0),(x+q.randint(-50,50),768)],fill=150,width=26)
    im.paste((206,188,150),(0,0),shade.filter(ImageFilter.GaussianBlur(20))); d=ImageDraw.Draw(im); K,R,B,G=(70,52,48),(206,58,48),(54,108,178),(60,138,80)
    def line(P,c,w):
        P=[(x+q.uniform(-5,5),y+q.uniform(-5,5)) for a,b in zip(P,P[1:]) for x,y in((a[0]+(b[0]-a[0])*t/6,a[1]+(b[1]-a[1])*t/6) for t in range(6))]+[P[-1]]; d.line(P,fill=c,width=w,joint='curve'); [d.ellipse((x-w/2,y-w/2,x+w/2,y+w/2),fill=c) for x,y in P]
    def word(x,y,t,s,c):
        for l in t.split('\n'): w,h=d.textsize(l,font=f(s)); d.text((x-w/2,y),l,font=f(s),fill=c); y+=s*1.05
    line([(150,640),(300,600),(330,470),(520,430),(560,300),(760,280),(840,150)],B,15)
    for x,y in((420,560),(250,420),(640,420),(700,180)): line([(x-38,y+38),(x-38,y-38),(x+38,y-38),(x+38,y+38),(x-38,y+38)],K,8); line([(x-16,y+8),(x+16,y+8)],K,7); [d.ellipse((x+e*15-7,y-20,x+e*15+7,y-6),fill=R) for e in(-1,1)]
    for e in(-1,1): line([(520-28*e,402),(520+28*e,458)],R,15)
    word(520,464,'US! (MAYBE)',40,R); word(165,668,'WAY IN',44,G); word(860,76,'NOT HERE',42,K); word(262,292,'TOWERS\nDO NOT HUG',34,K); word(512,26,'COG NATION',76,K); word(780,560,'DEFINITELY\nDONALD\'S DOCK',40,B)
    line([(930,470),(930,660)],K,10); line([(904,620),(930,664),(956,620)],K,10); word(930,414,'NORTH',36,K); line([(790,650),(700,690)],B,8)
    d.ellipse((330,90,420,170),outline=(176,128,84),width=9); im.filter(ImageFilter.GaussianBlur(.7)).save(os.path.join(OUT,'tex','closet_map.png'))
paint(); TEX['cmap']={'file':'closet_map.png','tile':1.0}
def mop(m,x,h,c):
    """a mop that stands on its handle, and has its hair up in the air"""
    with m.at(x):
        m.cyl((0,0,0),(0,h,0),.26,WOODL,n=8); m.box((0,h+.05,0),(1.1,.4,.6),STEEL_,bev=.06)
        for k in range(9): a=2*PI*k/9; m.tube([(.25*math.sin(a),h+.2,.2*math.cos(a)),(.62*math.sin(a),h+.75,.55*math.cos(a)),(1.0*math.sin(a),h-.1-.25*(k%3),.9*math.cos(a))],.2,(c,mul(c,.86))[k%2],5)
def bunk(m,x,c1,c2):
    """9 long and 4 deep. It looks along +Z"""
    with m.at(x):
        for i in(-1,1):
            for j in(-1,1): mop(m,T(i*4.5,0,j*1.9),9.4,SHEET if i==j else hexc('e6cfa0'))
        for y,c,o in((1.9,c1,-.5),(6.4,c2,.7)):
            [m.cyl((-4.7,y,z),(4.7,y,z),.2,WOODL,n=6) for z in(-1.9,1.9)]; [m.cyl((-4.3+k*1.23,y+.12,-2.1),(-4.3+k*1.23,y+.12,2.1),.15,WOOD_,n=6) for k in range(8)]
            m.box((0,y+.5,0),(8.7,.6,3.5),SHEET,bev=.16); m.box((1.1+o*.3,y+.78,.1),(6.0,.42,3.8),c,bev=.14); m.box((1.1+o*.3,y+.45,2.0),(6.0,1.2,.16),mul(c,.85),bev=.05); [m.box((-1.0+o*.3+k*2.1,y+1.0,.1),(.5,.06,3.7),mix(c,WHITE,.5),bev=0) for k in range(3)]
            m.ball((-3.2,y+1.15,-.1),(1.0,.5,1.35),WHITE,10,6)           # a pillow
        m.tube([(4.75,0,2.15),(4.75,8.0,2.15)],.14,WOOD_,6); m.tube([(3.3,0,2.15),(3.3,8.0,2.15)],.14,WOOD_,6); [m.cyl((3.2,1.3+k*1.4,2.15),(4.85,1.3+k*1.4,2.15),.13,WOODL,n=6) for k in range(5)]
def sandwich(m,x):
    with m.at(x):
        for y,h,c,k in((0,.16,hexc('f0c27a'),1.0),(.16,.07,hexc('67b04a'),1.12),(.23,.1,hexc('ffc93d'),1.05),(.33,.16,hexc('f0c27a'),1.0)):
            P=[(-.75*k,-.5*k),(.75*k,-.5*k),(0,.72*k)]; 
            with m.at(T(0,y+h,0)@RX(-90)): m.slab(P,-h,0,c)
def table(m,x):
    """a bucket upside down, with a tray on it"""
    with m.at(x):
        m.lathe([(2.0,0),(2.05,.25),(1.5,2.7),(0,2.72)],STEEL_,18); m.ring((0,.5,0),2.0,.1,mul(STEEL_,.75),18,5); m.ring((0,2.5,0),1.55,.09,hexc('dfe8f2'),18,5); m.cyl((0,2.7,0),(0,2.98,0),2.7,WOODL,n=20); m.cyl((0,2.98,0),(0,3.02,0),2.45,WOOD_,n=20)
        for k in range(5): a=k*1.26+.3; sandwich(m,T(1.35*math.sin(a),3.02+(.5 if k==4 else 0),1.35*math.cos(a))@RY(k*70))
        m.cyl((0,3.02,0),(0,3.5,0),.3,hexc('fff6dc'),n=10); m.ball((0,3.72,0),(.12,.26,.12),hexc('ffb52e'),8,5)       # a candle
        for k in range(3): a=k*2.1+.8; m.cyl((3.9*math.sin(a),0,3.9*math.cos(a)),(3.9*math.sin(a),1.5,3.9*math.cos(a)),1.0,(BLUE,GREEN,RED_)[k],r2=.8,n=14); m.cyl((3.9*math.sin(a),1.5,3.9*math.cos(a)),(3.9*math.sin(a),1.62,3.9*math.cos(a)),.9,SHEET,n=14)
def chart(m,x):
    """10 wide. It hangs from a broom, and its foot is not quite straight"""
    with m.at(x):
        m.cyl((-6.0,7.7,.2),(5.4,7.7,.2),.2,WOODL,n=8); [m.box((6.1,7.7+(k-2)*.3,.2),(1.5,.28,.4),hexc('e8b45a') if k%2 else hexc('c98a34'),bev=0) for k in range(5)]; [m.box((e*4.3,7.55,.25),(.5,.6,.5),RED_,bev=.06) for e in(-1,1)]
        n=10; X_=lambda i:-5+10*i/n; z=lambda i:.18+.13*math.sin(i*1.9)
        for i in range(n): m.poly([(X_(i),.05*math.sin(i*2),z(i)),(X_(i+1),.05*math.sin(i*2+2),z(i+1)),(X_(i+1),7.5,z(i+1)),(X_(i),7.5,z(i))],WHITE,'cmap',flat=True,uv=[(i/n,1),((i+1)/n,1),((i+1)/n,0),(i/n,0)])
def rack(m,x):
    """eleven brooms, as they told everybody"""
    with m.at(x):
        m.box((0,6.0,.2),(11.6,.5,.4),WOOD_,bev=.05)
        for k in range(11):
            with m.at(T(-5.2+k*1.04,0,.75)@RZ((k*37%7-3)*1.1)): m.cyl((0,1.8,0),(0,7.4+.3*(k%3),0),.13,WOODL,n=6); m.slab([(-.5,0),(.5,0),(.3,1.6),(-.3,1.6)],-.25,.25,(hexc('e8b45a'),hexc('d9a02e'))[k%2]); m.box((0,1.45,0),(.72,.2,.6),RED_,bev=0)
m=Mesh(); bunk(m,T(16.9,0,-22.0)@RY(-90),BLUE,GREEN); bunk(m,T(-9.0,0,-29.4),RED_,hexc('8a62b8')); table(m,T(8.6,0,-11.4)); chart(m,T(-19.7,2.4,-9.6)@RY(90)); rack(m,T(13.4,0,-31.6)); one('closet_home',m)
