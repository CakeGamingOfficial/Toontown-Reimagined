# Our own hats, glasses and backpacks. blender -b -P tools/accessories/pieces.py -- FOLDER [name ...]
import sys,os,math; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
pi=math.pi; C=math.cos; S=math.sin
def circ(r,n=20,x=0,y=0): return [(x+r*C(2*pi*i/n),y+r*S(2*pi*i/n)) for i in range(n)]
# ---- hats ----
def cream_pie():
    lathe([(0,0),(1.45,0),(2.0,.75),(2.3,.8),(2.3,.88),(1.9,.88)],lambda u,v:mix('#c9d3de',((u*24%1<.5)&(v<.8)&(v>.35),'#aab7c6')),32)
    ring(1.98,.26,lambda u,v:mix('#e2a04a',((u*16%1<.22),'#b9742a')),32,8,at=(0,0,.98))
    dome(1.8,.75,'#fff6df',24,5,z=.9)
    puff=[(0,0),(.55,.05),(.62,.25),(.46,.5),(.2,.68),(0,.86)]; tw=lambda a,t:(1+.1*C(5*a+t*5),0)
    for n,R,z,s in ((9,1.3,1.1,.95),(5,.62,1.55,1.0)):
        for i in range(n): lathe(puff,'#fffaf0',10,tw,at=(R*C(2*pi*i/n),R*S(2*pi*i/n),z),scale=s)
    lathe(puff,'#fffaf0',12,tw,at=(0,0,1.95),scale=1.15); ball(.4,'#e0202e',14,8,at=(0,0,3.05)); tube([(0,0,3.4),(.08,.05,3.7),(.3,.1,3.95)],.05,'#4f8a2a',6)
def rubber_duck():
    Y='#ffd21f'; ball((1.68,1.95,1.2),Y,22,10,at=(0,.12,.85)); lathe([(.7,0),(.55,.45),(.25,.95),(0,1.15)],Y,12,at=(0,1.45,1.05),rot=(-38,0,0))
    ball(1.08,Y,20,10,at=(0,-.75,2.5)); lathe([(.32,0),(.2,.3),(0,.55)],Y,8,at=(0,-.6,3.45),rot=(-30,0,0))
    ball((.62,.62,.17),'#ff8a1c',16,6,at=(0,-1.85,2.42),rot=(12,0,0)); ball((.5,.5,.14),'#e56a0c',14,6,at=(0,-1.7,2.22),rot=(-8,0,0))
    for s in (-1,1):
        ball((.23,.12,.32),'#1c1a22',12,8,at=(s*.45,-1.66,2.86),rot=(-12,0,s*24)); ball(.08,'#ffffff',8,6,at=(s*.42-.05,-1.78,2.98))
        ball((.3,.95,.55),'#ffc400',14,8,at=(s*1.55,.3,1.1),rot=(-14,0,s*6))
def pancakes():
    for i,(x,y,r) in enumerate(((0,0,1.95),(.14,-.1,1.88),(-.12,.08,1.95),(.06,.05,1.85))):
        lathe([(0,0),(r*.9,.0),(r,.1),(r*1.02,.24),(r*.96,.4),(r*.8,.46),(0,.46)],lambda u,v:mix('#f3c777',((v>.565)|(v<.4),'#c57b2c'),((v>.6)&(v<.62),'#b06a22')),26,at=(x,y,i*.45),rot=(0,0,i*40))
    z=1.83; syr=lambda a:1.45+.22*S(3*a)+.12*S(5*a+1); slab(blob(30,syr),.1,'#8a3f10',at=(.06,.05,z-.01))
    for a,l in ((-1.7,1.15),(-.6,.7),(.6,1.2),(1.9,.85),(3.0,1.0),(4.0,.6)):
        c,s=C(a),S(a); tube([(1.3*c,1.3*s,z+.04),(1.8*c,1.8*s,z+.0),(2.04*c,2.04*s,z-.22),(2.07*c,2.07*s,z-l*.7),(2.07*c,2.07*s,z-l)],[.17,.2,.18,.16,.2],'#9c4a14',8)
        ball(.21,'#9c4a14',8,6,at=(2.07*c,2.07*s,z-l))
    box(.85,.85,.34,'#ffe978',.09,at=(.05,0,z+.24),rot=(5,-4,24)); dome(.62,.1,'#ffe978',14,3,at=(.05,0,z+.07))
def watermelon():
    def skin(u,v):
        w=u*10+.16*np.sin(v*26)+.1*np.sin(v*61+u*20); return mix('#7ed04a',(np.abs(w%1-.5)<.2,'#2c8a33'),(np.abs(w%1-.5)<.1,'#1c6b2a'))
    lathe([(2.42,-.12),(2.5,.1)]+[(2.5*C(pi/2*i/9) if i<9 else 0,.1+2.45*S(pi/2*i/9)) for i in range(1,10)],skin,34)
    lathe([(2.05,-.02),(2.18,-.17),(2.42,-.14)],lambda u,v:mix('#f6fbe0',(v<.55,'#f2434f')),34)
    lathe([(2.05,.5),(2.05,-.02)],'#e2323f',34)
    lathe([(.34,2.46),(.2,2.6),(.15,2.9)],'#6f8f2e',9); tube([(0,0,2.8),(.05,-.1,3.15),(.3,-.25,3.3)],[.14,.12,.09],'#7d9a35',7)
    tube([(0+.5*t+.22*C(t*7),-.1+.22*S(t*7)-.2*t,3.0+.18*t) for t in [i/16*2 for i in range(17)]],.055,'#5cae35',5)
    for r,x in ((20,.55),(150,-.6)): slab([(0,-.1),(.35,-.35),(.75,-.3),(1.05,0),(.75,.3),(.35,.35),(0,.1)],.06,lambda u,v:mix('#4aa838',(np.abs(v-.5)<.03,'#7fd05a')),at=(0,0,2.72),rot=(-8,22,r))
def traffic_cone():
    box(3.7,3.7,.34,'#f0610f',.16,at=(0,0,.12)); box(3.2,3.2,.2,'#d94f06',.08,at=(0,0,.38))
    lathe([(1.4,.45),(1.3,.6),(.34,4.3),(.26,4.4),(.14,4.36),(.12,4.0)],lambda u,v:mix('#ff7417',((v>.2)&(v<.4),'#ffffff'),((v>.58)&(v<.72),'#ffffff')),26)
def toadstool():
    lathe([(1.66,-.2),(1.6,.2),(1.46,.9),(1.5,1.2)],lambda u,v:mix('#fff3d8',(u*18%1<.12,'#ead9b2')),20)
    lathe([(1.4,1.12),(1.95,.92),(2.6,.82)],lambda u,v:mix('#f7e6c4',(u*40%1<.3,'#d9bf90')),30)
    R=2.7; prof=[(2.6,.82),(2.72,.98)]+[(R*C(pi/2*i/8) if i<8 else 0,1.05+2.15*S(pi/2*i/8)) for i in range(1,9)]; lathe(prof,'#e3262f',30)
    def dot(a,e,r):
        p=Vector((R*C(e)*C(a),R*C(e)*S(a),1.05+2.15*S(e))); n=Vector((C(e)*C(a)/R,C(e)*S(a)/R,S(e)/2.15)).normalized(); q=n.to_track_quat('Z','Y').to_euler(); dome(r,r*.22,'#fffaf0',14,3,at=p-n*.03,rot=[math.degrees(x) for x in q])
    dot(0,pi/2,.6)
    for i in range(5): dot(-pi/2+i*2*pi/5,.78,.52)
    for i in range(8): dot(-pi/2+pi/8+i*pi/4,.26,.36 if i%2 else .46)
def birthday_cake():
    cr='#ff8fc0'; ca=lambda u,v:mix('#fbe3a8',(np.abs(v-.5)<.09,'#e2435c'))
    for r,z,h in ((1.75,0,1.15),(1.12,1.25,.9)):
        lathe([(r,z),(r,z+h)],ca,28); lathe([(0,z),(r,z)],'#fbe3a8',28)
        drip=[.3+.32*(.5+.5*S(i*2.4)) if i%2 else .12 for i in range(28)]
        lathe([(r*1.03,0),(r*1.08,.16),(r*1.05,.3),(r*.9,.36),(0,.36)],cr,28,lambda a,t,d=drip:(1,-d[int(round(a/(2*pi)*28))%28]*(1-t)**3*1.5),at=(0,0,z+h-.18))
        n=int(r*9); 
        for i in range(n): ball(.15,'#fffaf2',8,5,at=(r*1.05*C(2*pi*i/n),r*1.05*S(2*pi*i/n),z+.07))
    sp=['#ffe14a','#4ac3ff','#7ee05a','#ffffff','#a565e8']
    for i in range(20): a=i*2.4; box(.24,.07,.07,sp[i%5],0,at=((1.25+.18*(i%3))*C(a),(1.25+.18*(i%3))*S(a),1.4),rot=(0,0,i*53))
    for i in range(5):
        a=-pi/2+i*2*pi/5; x,y=.68*C(a),.68*S(a); c=sp[(i*2)%5] if i!=4 else '#ff6a3a'
        lathe([(.1,2.25),(.1,3.05),(0,3.08)],lambda u,v,c=c:mix('#ffffff',((u+v*3)%.5<.25,c)),10,at=(x,y,0)); lathe([(0,0),(.12,.14),(.1,.26),(0,.52)],lambda u,v:mix('#ffd22e',(v>.62,'#ff8a1f')),8,at=(x,y,3.08))
def flower(R,petal,mid,n=8,r=.26,dome_h=.12,w=.15):
    a=len(PARTS)
    for i in range(n): ball((r,w,.05),petal,6,3,at=(R*.62*C(2*pi*i/n),R*.62*S(2*pi*i/n),.03+.015*(i%2)),rot=(0,-10,360*i/n))
    dome(R*.36,dome_h,mid,8,2,at=(0,0,.03)); return PARTS[a:]
def daisy_crown():
    R=1.3
    for k in range(2): tube([((R+.09*C(6*t+k*pi))*C(t),(R+.09*C(6*t+k*pi))*S(t),.55+.1*S(6*t+k*pi)) for t in [2*pi*i/44 for i in range(45)]],.085,('#4c9a3a','#6cb84a')[k],5,caps=False)
    for i in range(9):
        t=-pi/2+2*pi*i/9; out=Vector((C(t),S(t),.42)).normalized(); m=Matrix.Translation(Vector((R*1.08*C(t),R*1.08*S(t),.62)))@out.to_track_quat('Z','Y').to_matrix().to_4x4(); big=1.35 if i%3==0 else 1.1
        turn(flower(.42,('#ffffff','#ffd9ec','#fff6c9')[i%3],'#ffb81c'),m@Matrix.Scale(big,4))
        t+=pi/9; out=Vector((C(t),S(t),-.2)).normalized(); m=Matrix.Translation(Vector((R*1.06*C(t),R*1.06*S(t),.55)))@out.to_track_quat('Z','Y').to_matrix().to_4x4(); a=len(PARTS)
        for q in (35,145): ball((.24,.11,.04),'#58a83f',6,3,at=(.17*C(math.radians(q)),.17*S(math.radians(q)),.05),rot=(0,0,q))
        turn(PARTS[a:],m)
# ---- glasses ----
X=.86; FY=-1.5; ZC=.2; FRONT=Matrix.Rotation(pi/2,4,'X')      # a flat shape laid on the Toon's face, looking forward
def arms(paint,x=1.55,z=.25,bridge=True):
    for s in (-1,1): tube([(s*x,FY,z),(s*(x+.08),FY+.12,z),(s*(x+.07),.7,z),(s*(x+.05),1.05,z-.12)],.075,paint,6)
    if bridge: tube([(-.3,FY,z+.02),(-.12,FY-.03,z+.13),(.12,FY-.03,z+.13),(.3,FY,z+.02)],.08,paint,6)
def eye(make,x,z=ZC,y=FY,r=0):
    a=len(PARTS); make(); turn(PARTS[a:],Matrix.Translation((x,y,z))@FRONT@Matrix.Rotation(math.radians(r),4,'Z'))
def hypno_glasses():
    def spiral(u,v): x=u-.5;y=v-.5; r=np.hypot(x,y); return mix('#ffffff',((np.arctan2(y,x)/(2*pi)+r*5.4)%1<.5,'#2a1240'),(r<.035,'#2a1240'))
    arms('#8a35d0')
    for s in (-1,1): eye(lambda:(slab(circ(.74,28),.1,spiral),ring(.76,.11,'#8a35d0',28,8,at=(0,0,.06))),s*X)
def sunflower_shades():
    arms('#4e9a35')
    def f():
        for k,(c,R) in enumerate((('#ff9d12',.62),('#ffcf1f',.58))):
            for i in range(10): t=2*pi*(i+k*.5)/10; ball((.3,.17,.05),c,8,4,at=(R*C(t),R*S(t),.03+k*.06),rot=(0,0,math.degrees(t)))
        dome(.46,.14,lambda u,v:mix('#5a3214',((np.floor(u*22)+np.floor(v*7))%2<1,'#3c1f0c'),(v>.72,'#6e431c')),22,5,at=(0,0,.09))
    for s in (-1,1): eye(f,s*X,ZC+.05)
def fried_egg_glasses():
    arms('#33333d')
    for s in (-1,1): eye(lambda:(slab(blob(28,lambda a:.72+.09*S(3*a+s)+.05*S(5*a+2*s)),.12,'#ffffff',bevel=.12),dome(.35,.24,'#ffb612',18,5,at=(.03*s,0,.12)),ball((.07,.05,.03),'#fff2b8',8,4,at=(-.1,.13,.33))),s*X,ZC,r=20*s)
def boing_glasses():
    arms('#e0262f')
    for s in (-1,1):
        def e():
            ring(.62,.12,'#e0262f',20,6,at=(0,0,.05)); slab(circ(.6,20),.05,'#23202c'); n=45; L=1.25
            tube([(.3*C(i/n*5*2*pi)+s*.12*(i/n)**2,.3*S(i/n*5*2*pi)-.38*(i/n)**2,.05+L*i/n) for i in range(n+1)],.055,'#b9c4d2',4)
            q=(s*.12,-.42,L+.42); ball(.5,'#ffffff',14,8,at=q); ball((.25,.25,.1),'#2f9be8',14,6,at=(q[0]+s*.04,q[1]-.03,q[2]+.44)); ball((.14,.14,.06),'#17141d',12,5,at=(q[0]+s*.04,q[1]-.03,q[2]+.52)); ball(.06,'#ffffff',6,4,at=(q[0]-.05,q[1]+.09,q[2]+.53))
        eye(e,s*X)
# ---- backpacks ----
BACK=Matrix.Rotation(-pi/2,4,'X')@Matrix.Scale(-1,4,(0,1,0))      # a flat shape (x across, y up) laid on the back, looking backward
def back(make,at=(0,0,0),r=0):
    a=len(PARTS); make()
    m=Matrix.Translation(at)@Matrix(((-1,0,0,0),(0,0,1,0),(0,1,0,0),(0,0,0,1)))@Matrix.Rotation(math.radians(r),4,'Z'); turn(PARTS[a:],m)
G='#f2b92e'; GD='#c98a17'
def wind_up_key():
    back(lambda:(lathe([(0,0),(.8,0),(.8,.16),(.62,.26),(0,.26)],GD,22),lathe([(.26,.2),(.24,2.2),(.34,2.25),(.34,2.5),(0,2.55)],G,14),[ball(.1,'#fff0b0',8,5,at=(.62*C(i*pi/2+.78),.62*S(i*pi/2+.78),.24)) for i in range(4)]),(0,-1.0,.1))
    def bow():
        for s in (-1,1): ring(.86,.27,G,26,10,at=(s*1.12,.1,0))
        ball((.42,.62,.32),G,14,8); ball((.2,.34,.36),GD,10,6)
    back(bow,(0,1.25,.1),-22)
def turtle_shell():
    def hexes(u,v):
        a=2*pi*u; r=(1-v)*3.0; x=r*np.cos(a); y=r*np.sin(a); s=.92; best=[np.full(u.shape,9.),np.full(u.shape,9.)]
        for i in range(-4,5):
            for j in range(-4,5):
                d=np.hypot(x-s*1.5*i,y-s*math.sqrt(3)*(j+(i%2)/2)); b0=np.minimum(best[0],d); best[1]=np.where(d<best[0],best[0],np.minimum(best[1],d)); best[0]=b0
        g=best[1]-best[0]; return mix('#5aa83c',(best[0]<.42,'#7cc653'),(g<.16,'#2f6b2a'))
    a=len(PARTS); lathe([(1.78,.02)]+[(1.78*C(pi/2*i/9) if i<9 else 0,.02+1.35*S(pi/2*i/9)) for i in range(1,10)],hexes,34); ring(1.8,.24,lambda u,v:mix('#f0d58a',(u*14%1<.1,'#c79f4c')),34,8); dome(1.75,.25,'#e8cc85',24,3,rot=(180,0,0)); m=Matrix(((-1,0,0,0),(0,0,1,0),(0,1.22,0,0),(0,0,0,1))); turn(PARTS[a:],Matrix.Translation((0,-.2,.12))@Matrix.Rotation(-.1,4,'X')@m)
def guitar():
    def out(a): return 1.0
    pts=[]
    for i in range(40):
        t=2*pi*i/40; y=S(t)*1.75; w=(1.28+.0*y)*abs(C(t))**.75*(1-.2*S(t)); w*=1-.3*math.exp(-((y-.35)/.45)**2); pts.append((w*(1 if C(t)>=0 else -1),y-.6))
    def wood(u,v): x=(u-.5)/.38;y=(v-.5)/.5; r=np.hypot(x,y); k=np.clip((r-.45)/.5,0,1); return [hexc('#f7a53a')[i]*(1-k)+hexc('#a8371a')[i]*k for i in range(3)]
    def g():
        slab(pts,.62,wood,bevel=.04,edge='#8c3a1a'); ring(.42,.06,'#fff0c8',22,6,at=(0,-.15,.63)); slab(circ(.42,22,0,-.15),.02,'#2a1408',at=(0,0,.62))
        box(.42,3.0,.2,lambda u,v:mix('#5b3016',(v*9%1<.12,'#f0dca8')),.03,at=(0,1.75,.66)); box(.64,.8,.2,'#8c3a1a',.06,at=(0,3.5,.62)); box(.95,.2,.12,'#4a2410',.03,at=(0,-1.35,.67))
        for s in (-1,1):
            for q in range(3): ball(.1,'#f2e6c8',8,5,at=(s*.42,3.25+q*.25,.64))
        for k in range(4): x=(k-1.5)*.1; tube([(x,-1.35,.76),(x,3.2,.79)],.018,'#fff8e0',4)
    back(g,(0,-.4,-.2),24); turn(PARTS,Matrix.Scale(1.14,4))
def balloon_bunch():
    box(1.5,.8,1.5,'#3a78e0',.16,at=(0,-.35,-.2)); box(1.1,.24,.6,'#2a5cc0',.08,at=(0,.12,-.4)); box(1.52,.82,.2,'#ffcf2a',.05,at=(0,-.35,.36))
    for i,(x,y,z,c) in enumerate(((-1.05,.75,3.0,'#ff3f4d'),(1.05,.8,3.1,'#2fa4ff'),(0,1.35,2.45,'#ffd21f'),(-.45,.6,4.35,'#5fd04a'),(.65,1.0,4.6,'#b45cf0'),(0,2.0,3.75,'#ff8a1f'))):
        lathe([(0,-1.02),(.16,-1.0),(.1,-.88),(.48,-.62),(.84,-.15),(.92,.22),(.74,.7),(.38,.96),(0,1.04)],c,16,at=(x,y,z),rot=(-6*y,14*x,0)); ball((.13,.07,.2),'#ffffff',8,5,at=(x-.38,y+.68,z+.48),rot=(20,20,0)); tube([(0,.05,.5),(x*.45,y*.55,(z-1)*.55+.3),(x-.23*x,y+.1*y,z-.98)],.028,'#f5f5f5',4)
def seltzer_pack():
    glass=lambda u,v:mix('#7fd4f5',(np.abs(u*8%1-.3)<.08,'#c4f0ff'),(v>.86,'#a6e2f8'))
    for s in (-1,1): 
        lathe([(0,-2.2),(.74,-2.2),(.84,-2.05),(.84,.7),(.7,1.15),(.36,1.5)],glass,20,at=(s*.86,0,0)); lathe([(.4,1.42),(.44,1.75),(.34,1.8),(.3,2.1),(.36,2.15),(.36,2.4),(0,2.5)],'#cfd8e2',14,at=(s*.86,0,0))
        tube([(s*.86,.2,2.25),(s*.9,.7,2.3),(s*.95,1.0,2.1),(s*.95,1.05,1.8)],[.14,.13,.12,.15],'#aeb9c7',8); box(.16,.75,.1,'#e0262f',.03,at=(s*.86,.3,2.6),rot=(16,0,0))
        lathe([(.87,-1.5),(.87,-1.25)],'#e0262f',20,at=(s*.86,0,0)); lathe([(.87,.25),(.87,.5)],'#e0262f',20,at=(s*.86,0,0))
        a=len(PARTS); n=20; slab([((.52 if i%2 else .36)*C(pi*i/n*2),(.52 if i%2 else .36)*S(pi*i/n*2)) for i in range(n)],.06,'#ffd62b'); slab(circ(.27,14),.09,'#e0262f'); turn(PARTS[a:],Matrix.Translation((s*.86,.83,-.5))@Matrix(((-1,0,0,0),(0,0,1,0),(0,1,0,0),(0,0,0,1))))
    box(1.0,.5,.9,'#4a5566',.1,at=(0,-.45,-.4))
ALL=[cream_pie,rubber_duck,pancakes,watermelon,traffic_cone,toadstool,birthday_cake,daisy_crown,hypno_glasses,sunflower_shades,fried_egg_glasses,boing_glasses,wind_up_key,turtle_shell,guitar,balloon_bunch,seltzer_pack]
A=sys.argv[sys.argv.index('--')+1:]; OUT=A[0]; os.makedirs(OUT,exist_ok=True)
for f in ALL:
    if len(A)>1 and f.__name__ not in A[1:]: continue
    start(); f()
    back_piece=f.__name__ in ('wind_up_key','turtle_shell','guitar','balloon_bunch','seltzer_pack')
    finish(f.__name__,OUT,sun=(-.35,.6,.75) if back_piece else (-.35,-.55,.8))
