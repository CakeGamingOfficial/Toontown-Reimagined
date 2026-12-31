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
# ---- the second twenty: hats ----
def octopus():
    P='#a45be8'; L='#d9b0ff'; ball((1.72,1.62,1.75),lambda u,v:mix(P,((np.sin(u*44)*np.sin(v*31)>.8)&(v>.55),'#8a3fd0')),24,12,at=(0,.1,2.05))
    for i in range(8):
        a=2*pi*(i+.5)/8; k=1 if i%2 else -1; pts=[]; 
        for r,z,w in ((1.0,1.0,0),(1.6,.55,.02),(2.0,.12,.06),(2.4,-.02,.14),(2.75,.15,.24),(2.85,.5,.3),(2.62,.72,.3),(2.42,.56,.27)): pts.append((r*C(a+k*w),r*S(a+k*w),z))
        tube(pts,[.5,.44,.38,.32,.26,.2,.15,.1],P,8)
        for r,z,w in ((2.42,.24,.14),(2.62,.36,.22)): ball(.1,L,6,4,at=(r*C(a+k*w),r*S(a+k*w),z+.05))
    for s in (-1,1): ball((.42,.26,.5),'#ffffff',14,8,at=(s*.58,-1.28,2.35),rot=(-10,0,s*20)); ball((.2,.12,.27),'#1b1722',10,6,at=(s*.55,-1.52,2.32)); ball((.28,.12,.17),'#ff8fc4',10,5,at=(s*1.05,-1.22,1.72),rot=(0,0,s*38))
    tube([(.36*C(t),-1.56-.03*S(t),1.78+.2*S(t)) for t in [pi+pi*i/8 for i in range(9)]],.05,'#4a1f78',5)
def dropped_cone():
    IC='#ff9cc8'; slab(blob(34,lambda a:1.95+.24*S(4*a+.5)+.14*S(7*a)),.5,IC,bevel=.16,at=(0,0,-.05)); ball((1.62,1.62,1.35),IC,24,10,at=(0,0,1.05))
    for i in range(9): a=2*pi*i/9; ball((.34,.34,.24),IC,10,5,at=(1.42*C(a),1.42*S(a),1.98))
    waf=lambda u,v:mix('#e6a552',(((u*14+v*7)%1<.13)|((u*14-v*7)%1<.13),'#b8732a')); lathe([(1.5,1.95),(1.56,2.2),(1.46,2.24),(.12,5.0),(0,5.05)],waf,26,at=(.05,0,0),rot=(-5,7,0))
    sp=['#ffe14a','#4ac3ff','#7ee05a','#ffffff','#a565e8','#ff5a4a']
    for i in range(26):
        a=i*2.4; e=.12+.5*((i*7)%10)/10; p=Vector((1.63*C(e)*C(a),1.63*C(e)*S(a),1.05+1.36*S(e))); box(.3,.09,.09,sp[i%6],0,at=p,rot=(i*40,i*61,i*53))
def popcorn():
    lathe([(0,0),(1.5,0),(1.95,2.7),(2.02,2.74),(2.0,2.84),(1.85,2.8)],lambda u,v:mix('#ffffff',((u*10%1<.5)&(v>.36),'#e2262f')),40)
    slab(circ(.78,24),.08,'#ffd62b',at=(0,-1.66,1.4),rot=(80.5,0,0)); slab(circ(.6,24),.12,'#e2262f',at=(0,-1.66,1.4),rot=(80.5,0,0))
    def star(): n=10; return [((.42 if i%2==0 else .19)*C(pi*i/5+pi/2),(.42 if i%2==0 else .19)*S(pi*i/5+pi/2)) for i in range(n)]
    slab(star(),.17,'#ffffff',at=(0,-1.66,1.4),rot=(80.5,0,0)); dome(1.85,.6,'#f3d98c',20,4,z=2.65)
    for i in range(40):
        q=(i+.5)/40; r=1.78*math.sqrt(q); a=i*2.4; z=2.85+.95*(1-q)+.1*S(i*3); c=('#fff8e2','#fff1c4','#ffe79a')[i%3]
        for k in range(2): b=a+k*3; ball(.27+.04*((i+k)%3),c,7,5,at=(r*C(a)+.15*C(b),r*S(a)+.15*S(b),z+.1*(k==1)))
def burger():
    B='#e8a04a'; lathe([(0,0),(1.85,0),(2.05,.18),(2.05,.42),(1.9,.6),(0,.6)],B,30); lathe([(0,.6),(2.0,.6),(2.14,.72),(2.14,1.0),(2.0,1.12),(0,1.12)],lambda u,v:mix('#6d3a1e',(np.sin(u*90)*np.sin(v*60)>.45,'#56290f')),30)
    slab([(-1.72,-1.72),(1.72,-1.72),(1.72,1.72),(-1.72,1.72)],.1,'#ffc526',at=(0,0,1.12),rot=(0,0,45))
    for i in range(4): a=pi/2*i; slab([(-.55,0),(.55,0),(0,.62)],.09,'#ffc526',at=(2.02*C(a),2.02*S(a),1.2),rot=(104,0,math.degrees(a)+90))
    lathe([(0,1.24),(1.9,1.24),(2.34,1.2),(2.4,1.3),(1.9,1.4),(0,1.4)],lambda u,v:mix('#6fc93f',((v>.42)&(v<.6),'#a4e86a')),56,lambda a,t:(1+.04*S(9*a)*(.2<t<.9),.14*S(11*a)*(.25<t<.85)))
    for i in range(3): a=2*pi*i/3+.4; lathe([(0,0),(1.0,0),(1.06,.1),(1.0,.2),(0,.2)],'#ea3a2c',20,at=(.98*C(a),.98*S(a),1.4))
    lathe([(0,1.62),(1.95,1.62),(2.12,1.8)]+[(2.12*C(pi/2*i/8) if i<8 else 0,1.85+1.45*S(pi/2*i/8)) for i in range(1,9)],lambda u,v:mix(B,(v<.42,'#f6cf8a')),32)
    for i in range(34): a=i*2.4; e=.42+1.05*((i+.5)/34); ball((.13,.08,.05),'#fff3cf',7,4,at=(2.13*C(e)*C(a),2.13*C(e)*S(a),1.86+1.46*S(e)),rot=(0,90-math.degrees(e),math.degrees(a)))
def birds_nest():
    W=['#8a5a2e','#a8743e','#6d4320','#c08d50']; lathe([(0,.1),(1.3,.12),(1.85,.5),(1.95,1.0),(1.6,1.15),(1.2,.75),(0,.6)],'#6d4320',26)
    for i in range(64):
        a=i*2.4; z=.22+.95*((i*13)%64)/64; r=1.62+.42*S(pi*(z-.05)/1.35)+.08*S(i*5); l=.45+.25*((i*7)%5)/5; t0=.18*S(i*3.1); tube([(r*C(a-l),r*S(a-l),z-t0),(r*1.04*C(a),r*1.04*S(a),z+.03),(r*C(a+l),r*S(a+l),z+t0)],.075+.02*(i%3),W[i%4],5)
    for x,y,r in ((-.62,-.35,18),(.75,.35,-20),(-.35,.72,10)): ball((.46,.46,.6),lambda u,v:mix('#8fdcf2',(np.sin(u*37+v*11)*np.sin(v*29)>.86,'#4a8fae')),14,8,at=(x,y,1.05),rot=(0,r,0))
    Y='#ffd42a'; ball((.62,.6,.62),Y,16,8,at=(.42,-.58,1.35)); ball(.52,Y,16,8,at=(.42,-.72,2.12))
    for s in (-1,1): ball((.09,.05,.12),'#1b1722',8,5,at=(.42+s*.2,-1.19,2.22)); ball((.2,.36,.3),'#ffbf14',10,5,at=(.42+s*.6,-.5,1.45),rot=(0,s*-24,0))
    lathe([(.17,0),(0,.36)],'#ff8420',8,at=(.42,-1.17,2.05),rot=(90,0,0)); [tube([(.42,-.7,2.58),(.42+.12*k,-.66,2.8),(.42+.24*k,-.6,2.9)],[.06,.05,.03],Y,5) for k in (-1,0,1)]
def cactus_pot():
    lathe([(0,0),(1.4,0),(1.72,1.45),(1.95,1.45),(1.98,2.0),(1.7,2.02),(1.66,1.8)],lambda u,v:mix('#d9713c',((v>.42)&(v<.47),'#f3b27c'),((v>.27)&(v<.31),'#f3b27c')),30); dome(1.68,.16,'#5b3a24',22,3,z=1.75)
    G=lambda u,v:mix('#4fae4a',(np.abs((u*10)%1-.5)<.1,'#8fdc6a'),(np.abs((u*10)%1-.5)>.42,'#2f8238')); rib=lambda n,q:lambda a,t:(1+q*C(n*a),0)
    lathe([(.72,1.7),(.84,2.4),(.86,3.4),(.7,4.1),(.4,4.5),(0,4.62)],G,40,rib(10,.07))
    for s,z,h in ((-1,2.7,1.0),(1,3.05,.8)): tube([(s*.6,0,z),(s*1.2,0,z+.02),(s*1.5,0,z+.3),(s*1.52,0,z+h*.8),(s*1.5,0,z+h+.15)],[.34,.36,.38,.35,.2],'#4fae4a',10); ball(.24,'#4fae4a',10,6,at=(s*1.5,0,z+h+.14))
    turn(flower(.75,'#ff6fb0','#ffd93a',7,.36,.2,.2),Matrix.Translation((.05,-.12,4.55))@Matrix.Rotation(.25,4,'X'))
    for i in range(22): a=2*pi*(i%10)/10; z=2.2+.25*(i%8); tube([(.88*C(a),.88*S(a),z),(1.08*C(a),1.08*S(a),z+.05)],[.035,.012],'#fff8dc',4)
    for s in (-1,1): ball((.1,.06,.15),'#1b1722',8,5,at=(s*.28,-.9,3.3))
    tube([(.2*C(t),-.93,3.02+.13*S(t)) for t in [pi+pi*i/6 for i in range(7)]],.035,'#1d4d22',5)
def teapot():
    W='#fffaf0'; Bl='#3a7be0'; body=lambda u,v:mix(W,((v>.8)&(v<.84),Bl),((v>.12)&(v<.17),Bl)); ball((1.95,1.85,1.5),body,28,12,at=(0,0,1.45)); lathe([(1.15,0),(1.25,.1),(1.05,.3)],Bl,24)
    lathe([(1.12,2.72),(1.16,2.84),(.9,3.05),(.4,3.2),(0,3.24)],W,24); ring(1.1,.08,Bl,24,6,at=(0,0,2.8)); ball(.3,'#ffc92e',12,8,at=(0,0,3.42))
    tube([(1.5,0,1.1),(2.2,0,1.25),(2.55,0,1.85),(2.7,0,2.5),(3.0,0,2.85)],[.55,.44,.33,.27,.3],W,12); ring(.28,.07,Bl,14,6,at=(3.0,0,2.86),rot=(0,40,0))
    tube([(-1.5,0,2.2),(-2.2,0,2.5),(-2.85,0,2.2),(-2.9,0,1.5),(-2.4,0,.95),(-1.65,0,.95)],.19,Bl,9)
    for x,z,k,c in ((0,1.6,1.25,'#ff6f91'),(-.85,1.2,.8,'#ffb43a'),(.85,1.25,.8,'#b46cf0')):
        y=-1.85*math.sqrt(max(0,1-(x/1.95)**2-((z-1.45)/1.5)**2)); n=Vector((x/1.95**2,y/1.85**2,(z-1.45)/1.5**2)).normalized(); turn(flower(.5*k,c,'#fff2a0',6,.2*k,.1,.15*k),Matrix.Translation(Vector((x,y,z))-n*.02)@n.to_track_quat('Z','Y').to_matrix().to_4x4())
def gumball_machine():
    R='#e2262f'; lathe([(0,0),(1.75,0),(1.8,.18),(1.35,.4),(1.2,1.25),(1.45,1.5),(1.5,1.62),(0,1.62)],R,28); ball(1.72,'#cfeefc',28,12,at=(0,0,2.95)); Z=['#ff4657','#ffd52e','#48b8ff','#6fd64a','#ff8a2a','#b765f2','#ffffff']
    for i in range(110):
        c=1-2*(i+.5)/110
        if c>.42: continue
        s=math.sqrt(1-c*c); a=i*2.39996; ball(.27,Z[(i*5)%7],8,5,at=(1.6*s*C(a),1.6*s*S(a),2.95+1.6*c))
    lathe([(1.0,4.3),(1.06,4.42),(.95,4.62),(.4,4.82),(0,4.84)],R,24); ball(.24,'#ffd52e',10,6,at=(0,0,4.98)); ball((.16,.08,.34),'#ffffff',8,5,at=(-.78,-1.3,3.72),rot=(-28,28,0))
    slab(circ(.36,18),.14,'#d3dbe4',at=(0,-1.22,.98),rot=(90,0,0)); box(.6,.14,.16,'#9fabb9',.03,at=(0,-1.42,.98),rot=(0,35,0)); box(.62,.2,.34,'#7a1016',.05,at=(0,-1.36,.4))
# ---- glasses ----
def donut_glasses():
    arms('#a5642c')
    for s in (-1,1):
        def e():
            ring(.53,.26,'#dc9a4e',26,10,at=(0,0,.05)); ring(.53,.245,'#ff7fb8' if s<0 else '#7a431f',26,10,at=(0,0,.12)); slab(circ(.32,18),.06,'#2a2230')
            for i in range(13): a=i*2.4; r=.53+.13*S(i*2.1); box(.15,.05,.05,('#ffffff','#ffe14a','#4ac3ff','#7ee05a')[i%4],0,at=(r*C(a),r*S(a),.355),rot=(0,0,i*57))
        eye(e,s*X)
def pizza_glasses():
    arms('#c9382c')
    def chz(u,v): return mix('#ffcf4a',(np.sin(u*23+1)*np.sin(v*19)>.72,'#ff9f2e'))
    for s in (-1,1):
        def e():
            slab([(0,-.92),(.72,.42),(.4,.55),(0,.6),(-.4,.55),(-.72,.42)],.14,chz,bevel=.05,edge='#e09a3e'); tube([(-.76,.44,.1),(-.4,.6,.12),(0,.66,.12),(.4,.6,.12),(.76,.44,.1)],[.13,.16,.17,.16,.13],'#d18a3a',8)
            for x,y,r in ((-.28,.22,.17),(.27,.14,.18),(-.02,-.3,.16)): lathe([(0,.1),(r,.1),(r,.17),(r*.85,.2),(0,.18)],'#d8372a',12,at=(x,y,0))
            for x,y,r in ((.02,.4,20),(.12,-.08,-50),(-.17,-.08,70)): ball((.1,.045,.04),'#4fae3a',6,4,at=(x,y,.17),rot=(0,0,r))
        eye(e,s*X)
def butterfly_glasses():
    arms('#3a2a55',bridge=False)
    ball((.12,.12,.42),'#3a2a55',10,8,at=(0,FY-.05,ZC)); [tube([(s*.04,FY-.05,ZC+.36),(s*.16,FY-.1,ZC+.75),(s*.36,FY-.1,ZC+.92)],.035,'#3a2a55',5) or ball(.08,'#ffcf2a',8,5,at=(s*.36,FY-.1,ZC+.93)) for s in (-1,1)]
    def wing(u,v): r=np.hypot(u-.5,v-.5)*2; return mix('#2b1d49',(r<.84,'#ff8a1f'),(r<.62,'#ffc62e'),(r<.3,'#2f9bf0'),(r<.14,'#ffffff'))
    for s in (-1,1):
        eye(lambda:(slab(blob(26,lambda a:.7+.16*C(2*(a-(pi/4 if s>0 else 3*pi/4)))),.1,wing,bevel=.05),),s*.92,ZC+.28); eye(lambda:(slab(blob(22,lambda a:.42+.07*C(2*(a+(pi/4 if s>0 else 3*pi/4)))),.12,wing,bevel=.05),),s*.72,ZC-.52)
def wiper_glasses():
    arms('#2f3440'); sq=[(.72*(abs(C(t))**.45)*(1 if C(t)>=0 else -1),.6*(abs(S(t))**.45)*(1 if S(t)>=0 else -1)) for t in [2*pi*(i+.5)/28 for i in range(28)]]
    for s in (-1,1):
        def e():
            slab(sq,.08,lambda u,v:mix('#a9e2fb',(np.abs(u-v*.6-.25)<.07,'#e4f7ff'),(np.abs(u-v*.6-.4)<.025,'#e4f7ff'))); tube([(x,y,.06) for x,y in sq+sq[:1]],.1,'#ffc62a',6,caps=False)
            tube([(.42,-.6,.16),(-.12,-.02,.2)],.05,'#2f3440',6); tube([(-.42,-.28,.2),(.12,.3,.2)],.065,'#1c1f27',6); ball(.1,'#2f3440',8,5,at=(.42,-.6,.16))
            for x,y,r in ((-.42,.3,.09),(-.12,.4,.07),(.46,.2,.08),(.36,-.18,.07)): ball((r,r*1.35,.05),'#4a9fe8',8,5,at=(x,y,.1))
        eye(e,s*X)
# ---- backpacks ----
def snail_shell():
    def g():
        n=64; P=[];R=[]
        for i in range(n+1):
            t=i/n; a=-1.1+t*2*pi*2.7; k=math.exp(-1.75*t); r=1.42*k; P.append((r*C(a),r*S(a),.35+.85*t)); R.append(max(.72*k,.1))
        tube(P,R,lambda u,v:mix('#f29a4a',((v*22)%1<.32,'#c65f2a'),(((v*22)%1>.32)&((v*22)%1<.42),'#ffd9a0')),14); ball(.2,'#ffd9a0',10,6,at=(P[-1][0],P[-1][1],P[-1][2]+.02)); ring(.7,.1,'#ffd9a0',20,6,at=P[0],rot=(90,0,math.degrees(-1.1)))
    back(g,(0,-.5,.1)); turn(PARTS,Matrix.Scale(1.15,4))
def cuckoo_clock():
    W='#9a5a2c'; D='#6b3817'
    def g():
        box(2.3,2.3,.9,lambda u,v:mix(W,(np.abs((v*5+.12*np.sin(u*9))%1)<.09,'#84491f')),.08,at=(0,0,.45))
        for s in (-1,1): box(2.15,.3,1.25,'#d8452f',.06,at=(s*.8,1.62,.5),rot=(0,0,-s*40)); 
        slab([(-1.15,1.1),(1.15,1.1),(0,2.05)],.85,W); slab(circ(.82,30),.1,'#fff6dc',at=(0,-.2,.9)); ring(.84,.09,'#ffc62e',30,6,at=(0,-.2,.95))
        for i in range(12): a=pi/6*i; box(.05 if i%3 else .09,.17,.04,D,0,at=(.66*S(a),-.2+.66*C(a),1.01),rot=(0,0,-30*i))
        tube([(0,-.2,1.04),(.0,.28,1.04)],.045,D,5); tube([(0,-.2,1.06),(.34,-.4,1.06)],.055,D,5); ball(.09,D,8,5,at=(0,-.2,1.05))
        slab(circ(.34,16,0,1.28),.04,'#2b1408',at=(0,0,.84)); ball((.24,.24,.3),'#3f9bf0',12,7,at=(0,1.24,1.05)); ball(.21,'#3f9bf0',12,7,at=(0,1.42,1.32)); lathe([(.09,0),(0,.28)],'#ff9a1f',7,at=(0,1.4,1.48))
        for s in (-1,1): ball(.05,'#1b1722',6,4,at=(s*.12,1.49,1.47)); box(.1,.5,.4,'#58a83f',.02,at=(s*.42,1.28,1.02)); tube([(s*.6,-1.1,.5),(s*.6,-1.75-.25*s,.5)],.03,'#c9cede',4); ball((.17,.32,.17),D,8,6,at=(s*.6,-1.98-.25*s,.5))
        tube([(0,-1.1,.55),(.16,-1.75,.55)],.04,'#ffc62e',5); slab(circ(.27,18,.18,-1.95),.1,'#ffc62e',at=(0,0,.5))
        for i,(x,y) in enumerate(((-1.0,-1.0),(1.0,-1.0))): ball((.3,.16,.07),'#58a83f',7,4,at=(x,y,.93),rot=(0,0,35 if i else -35))
    back(g,(0,-.7,.15))
def crayon_box():
    def lab(u,v): w=.12*np.sin(u*7); return mix('#6a45d6',((v>.74)&((u*7)%1<.5),'#ff8ac6'),((v>.74)&((u*7)%1>=.5),'#ffffff'),(np.abs(v-.74)<.02,'#ffd62b'),(np.abs(v-.1+w*.4)<.05,'#48c8ff'))
    def g():
        for i,(x,z,h,c) in enumerate(((-.84,.36,1.75,'#e8303a'),(-.42,.36,2.05,'#ff8a1f'),(0,.36,1.85,'#ffe02e'),(.42,.36,2.15,'#46b84a'),(.84,.36,1.7,'#2f8fee'),(-.63,.84,1.35,'#8a45d8'),(-.2,.84,1.5,'#ff72b6'),(.22,.84,1.3,'#8a5426'),(.65,.84,1.55,'#26c4c0'))):
            dark=tuple(int(q*.68*255) for q in hexc(c)); dk='#%02x%02x%02x'%dark; lathe([(.2,-1),(.2,h-.42)],lambda u,v,c=c,dk=dk:mix(c,(np.abs(v-.9)<.022,dk),(np.abs(v-.84)<.012,dk)),12,at=(x,0,z),rot=(-90,0,0)); lathe([(.2,h-.42),(.17,h-.38),(.075,h),(0,h+.02)],c,12,at=(x,0,z),rot=(-90,0,0))
        box(2.3,2.5,1.2,lab,.06,at=(0,-.45,.6)); st=[((.66 if i%2==0 else .33)*C(pi*i/5+pi/2),(.66 if i%2==0 else .33)*S(pi*i/5+pi/2)-.62) for i in range(10)]; slab(st,.09,'#ffd62b',at=(0,0,1.2))
        for q in (-1,1): ball((.07,.1,.04),'#1b1722',7,4,at=(q*.15,-.55,1.29))
        tube([(.16*C(t),-.68+.1*S(t),1.3) for t in [pi+pi*i/6 for i in range(7)]],.03,'#1b1722',5)
    back(g,(0,-.7,-.2)); 
def big_fan():
    def g():
        lathe([(0,0),(.5,0),(.55,.5),(.3,.7),(0,.72)],'#7f8b9c',18); Z=['#ff4f5e','#ffd12e','#4cc05a','#3f9bf0']
        slab(circ(1.6,34),.05,'#5a6678',at=(0,0,.42))
        for i in range(4): slab([(.1,-.16),(.7,-.56),(1.2,-.55),(1.5,-.1),(1.36,.42),(.8,.4),(.1,.16)],.08,Z[i],at=(0,0,.78),rot=(0,0,90*i+20))
        ball((.34,.34,.2),'#ffffff',14,7,at=(0,0,.88)); ring(1.68,.13,'#e9eef4',34,8,at=(0,0,.75)); ring(1.1,.035,'#d3dbe4',28,5,at=(0,0,1.16)); ring(.55,.035,'#d3dbe4',20,5,at=(0,0,1.24))
        for i in range(12): a=2*pi*i/12; tube([(.18*C(a),.18*S(a),1.27),(.9*C(a),.9*S(a),1.2),(1.45*C(a),1.45*S(a),1.02),(1.68*C(a),1.68*S(a),.8)],.032,'#d3dbe4',4)
        slab(circ(.2,14),.08,'#e8303a',at=(0,0,1.25))
        for i in range(3): x=1.5+.0*i; a=-pi/2+(i-1)*.22; tube([(1.8*C(a),1.8*S(a),.7),(1.86*C(a)+(i-1)*.12,-2.65-.2*(i%2),.78+.1*i)],[.07,.03],Z[i],5)
    back(g,(0,-.65,.1))
def strawberry_pack():
    def berry(u,v): k=np.floor(v*11); d=np.hypot(((u*13+.5*(k%2))%1-.5)*.62,((v*11)%1-.5)); return mix('#ea2b3c',(d<.2,'#ffd96a'),((d<.27)&(d>=.2),'#b8152a'))
    a=len(PARTS); lathe([(0,-1.95),(.45,-1.8),(1.0,-1.15),(1.42,-.3),(1.52,.45),(1.25,1.05),(.6,1.3),(0,1.3)],berry,32,at=(0,0,0),scale=(1.05,.78,1.05))
    for i in range(7): t=2*pi*i/7+.2; slab([(0,-.3),(.6,-.34),(1.25,-.02),(1.3,.02),(.6,.34),(0,.3)],.09,lambda u,v:mix('#4fae3a',(np.abs(v-.5)<.03,'#8fdc6a')),at=(.1*C(t),.08*S(t),1.44),rot=(0,9,math.degrees(t)))
    tube([(0,0,1.35),(.06,.02,1.8),(.28,.05,2.1)],[.15,.12,.14],'#6f9f3a',7); turn(PARTS[a:],Matrix.Translation((0,.45,-.1)))
    for s in (-1,1): ball((.13,.07,.18),'#1b1722',8,6,at=(s*.42,1.62,.25)); ball(.05,'#ffffff',6,4,at=(s*.42-.05,1.69,.32))
    tube([(.26*C(t),1.6,-.05+.2*S(t)) for t in [pi+pi*i/8 for i in range(9)]],.05,'#7a0f1e',5)
ALL=[cream_pie,rubber_duck,pancakes,watermelon,traffic_cone,toadstool,birthday_cake,daisy_crown,hypno_glasses,sunflower_shades,fried_egg_glasses,boing_glasses,wind_up_key,turtle_shell,guitar,balloon_bunch,seltzer_pack,
    octopus,dropped_cone,popcorn,burger,birds_nest,cactus_pot,teapot,gumball_machine,donut_glasses,pizza_glasses,butterfly_glasses,wiper_glasses,snail_shell,cuckoo_clock,crayon_box,big_fan,strawberry_pack]
A=sys.argv[sys.argv.index('--')+1:]; OUT=A[0]; os.makedirs(OUT,exist_ok=True)
for f in ALL:
    if len(A)>1 and f.__name__ not in A[1:]: continue
    start(); f()
    back_piece=f.__name__ in ('wind_up_key','turtle_shell','guitar','balloon_bunch','seltzer_pack','snail_shell','cuckoo_clock','crayon_box','big_fan','strawberry_pack')
    finish(f.__name__,OUT,1024 if f.__name__ in ('popcorn','gumball_machine','burger') else 512,sun=(-.35,.6,.75) if back_piece else (-.35,-.55,.8))
