# The casino furniture that the slot machine gives: a neon sign for the wall, a card table, a giant dice seat and a fountain.
#   blender -b -P tools/casino/furniture.py -- FOLDER [name ...]        (run from the project folder)
import sys,os; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','accessories'))
__file__=os.path.join(HERE,'pieces.py'); exec(open(__file__,encoding='utf8').read().split('\nALL=[')[0])
WOOD,WOOD2,FELT='#9a5a2c','#6e3a1a','#238a55'; BEANS=['#e8303a','#ff8a1f','#ffe02e','#46b84a','#2f8fee','#8a45d8','#ff72b6']
def front(a,x=0,y=0,z=0): turn(PARTS[a:],Matrix.Translation((x,y,z))@Matrix.Rotation(pi/2,4,'X'))
def rrect(w,h,r,n=6): return [(x+r*C(math.radians(q+90*i/n)),y+r*S(math.radians(q+90*i/n))) for x,y,q in((w-r,h-r,0),(-w+r,h-r,90),(-w+r,-h+r,180),(w-r,-h+r,270)) for i in range(n+1)]
def rounded_cube(size,r,paint,at,n=7):
    V=[];F=[];U=[]; h=size/2; k=h-r; L=[-h]+[-k-r*math.cos(pi/2*(i+.5)/3)*.9 for i in range(2)]+[-k,0,k]+[k+r*math.cos(pi/2*(1.5-i+.0)/3)*.9 for i in range(2)]+[h]; L=sorted(L); m=len(L)
    for axis in range(3):
        for s in(-1,1):
            b=len(V)
            for a in L:
                for c in L:
                    q=[0,0,0]; q[axis]=s*h; q[(axis+1)%3]=a; q[(axis+2)%3]=c*s; v=Vector(q); i=Vector([max(-k,min(k,t)) for t in v]); V.append(tuple(i+(v-i).normalized()*r+Vector(at)))
            for a in range(m-1):
                for c in range(m-1): F.append([b+a*m+c,b+(a+1)*m+c,b+(a+1)*m+c+1,b+a*m+c+1]); U.append([(.5,.5)]*4)
    add(V,F,paint,U)
def casino_neon():
    a=len(PARTS); slab(rrect(2.1,1.15,.3),.16,GOLD,bevel=.05); slab(rrect(1.92,.97,.2),.05,lambda u,v:mix('#35104f',(((np.arctan2(v-.5,(u-.5)*1.9)/(2*pi)*18)%1)<.5,'#47186a')),at=(0,0,.16)); front(a)
    def neon(P,c,w=.062,x=0,y=0): tube([(px+x,-.27,pz+y) for px,pz in P],w,c,8)
    arc=lambda cx,cy,rx,ry,a0,a1,n=14:[(cx+rx*C(math.radians(a0+(a1-a0)*i/n)),cy+ry*S(math.radians(a0+(a1-a0)*i/n))) for i in range(n+1)]
    for i,c in enumerate(('#ff4f7a','#ffd23c','#4fd8ff','#7dff6a','#ff9a2e','#ff6be0')):
        x=-1.43+i*.572; L=[[arc(0,0,.21,.36,50,310)],[[(-.22,-.36),(0,.36),(.22,-.36)],[(-.13,-.1),(.13,-.1)]],[arc(0,.18,.19,.18,40,270,10)+arc(0,-.18,.19,.18,90,-140,10)],[[(0,-.36),(0,.36)]],[[(-.2,-.36),(-.2,.36),(.2,-.36),(.2,.36)]],[arc(0,0,.22,.36,0,360,20)]][i]
        for P in L: neon(P,c,.062,x,.12)
    neon([(-1.5,-.5),(1.5,-.5)],'#ffd23c',.035); neon([(-1.5,-.62),(1.5,-.62)],'#ff4f7a',.035)
    for i in range(30):
        t=i/30; L=[(-1.99,-1.04),(1.99,-1.04),(1.99,1.04),(-1.99,1.04)]; per=[3.98,2.08,3.98,2.08]; d=t*sum(per); k=0
        while d>per[k]: d-=per[k]; k+=1
        p,q=L[k],L[(k+1)%4]; ball(.075,'#fff6c8' if i%2 else '#ffb03a',8,5,at=(p[0]+(q[0]-p[0])*d/per[k],-.18,p[1]+(q[1]-p[1])*d/per[k]))
def card_table():
    lathe([(0,0),(1.05,0),(1.1,.1),(1.0,.22),(.5,.34),(.34,.6),(.3,1.0),(.42,1.5),(.38,1.7),(.9,2.1),(0,2.1)],lambda u,v:mix(WOOD,((u*9%1)<.14,WOOD2)),36)
    ring(1.04,.07,GOLD,36,6,at=(0,0,.2)); ring(.36,.07,GOLD,24,6,at=(0,0,1.08))
    lathe([(0,2.1),(2.2,2.1),(2.36,2.16),(2.42,2.3),(2.34,2.44),(2.16,2.47),(2.1,2.42)],lambda u,v:mix(WOOD,(v>.45,'#b56c38')),48)
    def felt(u,v): r=np.hypot(u-.5,v-.5)*2; return mix(FELT,((r>.86)&(r<.89),'#f2d27a'),((r>.45)&(r<.475),'#f2d27a'),(suit_at(u,v,'spade',.11),'#1a6d42'))
    slab(circ(2.13,48),.02,felt,at=(0,0,2.42)); ring(2.13,.05,GOLD,48,6,at=(0,0,2.45))
    for x,y,r,k in((-.55,-1.25,14,'heart'),(-.05,-1.32,-4,'spade'),(.45,-1.24,-20,'diamond'),(-.35,1.3,170,'club'),(.2,1.32,190,'heart')): card(.52,.74,k,at=(x,y,2.45),rot=(0,0,r))
    for x,y,c,n in((1.15,-.55,RED,6),(1.45,-.15,'#3484e2',4),(1.1,.0,'#2ea65c',3),(-1.3,.45,RED,3),(-1.1,.85,'#8a45d8',5)):
        for i in range(n): lathe([(0,0),(.17,0),(.17,.07),(0,.075)],lambda u,v,c=c:mix(c,((u*8%1)<.35,'#ffffff')),16,at=(x+.015*S(i*2.1),y+.015*C(i*1.7),2.45+i*.075),rot=(0,0,i*17))
    for x,y,r in((-.75,-.45,20),(-.38,-.62,55)):
        box(.24,.24,.24,'#ffffff',.04,at=(x,y,2.57),rot=(0,0,r)); ball((.05,.05,.02),RED,8,5,at=(x,y,2.69))
def dice_seat():
    R=2.3; at={1:[(0,0)],2:[(-1,-1),(1,1)],3:[(-1,-1),(0,0),(1,1)],4:[(-1,-1),(1,1),(1,-1),(-1,1)],5:[(-1,-1),(1,1),(1,-1),(-1,1),(0,0)],6:[(-1,-1),(1,1),(1,-1),(-1,1),(-1,0),(1,0)]}
    rounded_cube(R,.42,'#fdf8ee',(0,0,R/2)); h=R/2+.005
    for n,f in((5,lambda a,b:((a,-h,R/2+b),(90,0,0))),(2,lambda a,b:((a,h,R/2+b),(90,0,0))),(3,lambda a,b:((h,a,R/2+b),(0,90,0))),(4,lambda a,b:((-h,a,R/2+b),(0,90,0)))):
        for p,q in at[n]: o,t=f(p*.55,q*.55); ball((.21,.21,.035),'#26232f' if n!=1 else RED,18,6,at=o,rot=t)
    lathe([(0,0),(.86,0),(1.0,.1),(1.02,.22),(.9,.36),(.5,.42),(0,.43)],lambda u,v:mix(RED,((u*12%1)<.06,'#a3162a')),36,at=(0,0,R-.02)); ring(.98,.05,GOLD,36,6,at=(0,0,R+.06)); ball((.11,.11,.05),GOLD,12,6,at=(0,0,R+.41))
def bean_fountain():
    lathe([(0,0),(1.95,0),(2.05,.12),(2.0,.3),(1.8,.34),(1.9,.9),(2.05,1.05),(2.02,1.2),(1.86,1.2),(1.78,1.0),(0,.95)],lambda u,v:mix('#f6e7ff',((u*12%1)<.12,'#d9b8f2'),((v>.62)&(v<.8),GOLD)),48)
    lathe([(0,.9),(.42,.9),(.3,1.2),(.24,1.7),(.36,2.1),(0,2.12)],GOLD,24); lathe([(0,2.0),(.4,2.05),(1.1,2.35),(1.2,2.5),(1.12,2.56),(.98,2.46),(0,2.36)],lambda u,v:mix('#f6e7ff',((u*12%1)<.12,'#d9b8f2')),40); ring(1.15,.06,GOLD,40,6,at=(0,0,2.53))
    lathe([(0,2.3),(.26,2.3),(.18,2.6),(.16,3.0),(.24,3.25),(0,3.26)],GOLD,20); lathe([(0,3.2),(.25,3.22),(.62,3.4),(.68,3.5),(.62,3.55),(.5,3.48),(0,3.42)],lambda u,v:mix('#f6e7ff',((u*12%1)<.12,'#d9b8f2')),32); ring(.65,.045,GOLD,32,6,at=(0,0,3.53)); lathe([(0,3.4),(.14,3.4),(.1,3.7),(.17,3.9),(0,3.92)],GOLD,16)
    for n,r,z,s in((52,1.7,1.05,.24),(20,.92,2.5,.19),(8,.42,3.5,.14)):
        for i in range(n): t=i*2.4; q=math.sqrt((i+.5)/n)*r; ball((s,s*.66,s*.66),BEANS[(i*5)%7],8,5,at=(q*C(t),q*S(t),z+.16*(1-q/r)),rot=(0,14*S(i),i*50))
ALL=[casino_neon,card_table,dice_seat,bean_fountain]
A=sys.argv[sys.argv.index('--')+1:]; OUT=A[0]; os.makedirs(OUT,exist_ok=True)
for f in ALL:
    if len(A)>1 and f.__name__ not in A[1:]: continue
    # Hats lie the way Panda has them. Furniture stands up, and its front looks along +Z.
    start(); f(); turn(PARTS,Matrix.Rotation(-pi/2,4,'X')); finish(f.__name__,OUT,1024,sun=(-.35,.8,.55))
