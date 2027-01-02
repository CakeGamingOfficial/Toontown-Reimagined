"""The Lost and Found of Cog Nation from the outside: a case as big as a house that the Cogs lost, and that everybody denies. The Toons
are in it. python hideout_front.py "<assets/cog_nation>"     writes hideout_front.glb, hideout_front.json and hideout_front_bits.glb."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import district_base
district_base.begin(None,'hideout_front','7b5aa8','463463','c9a86a')
from district_base import *
from lost_things import *
BZ,BW,BD,BH=-104.0,176.0,92.0,56.0; FRONT=BZ+BD/2; DARKW=hexc('5d3a20')
def luggage_tower(s,sizes,seed):
    """suitcases on top of each other, none of them straight. Somebody works in every one."""
    q=random.Random(seed); m=Mesh(); ledge(m,66,58); y=7.4; C=[LEATHER,TEAL,PLUM,TAN,TAPE,hexc('4a6a9c'),LEATHER]
    for n,(w,h,d) in enumerate(sizes):
        c=C[(n+seed)%7]
        with m.at(T(q.uniform(-3,3),y,q.uniform(-2,2))@RY(q.uniform(-9,9))):
            m.box((0,h/2,0),(w,h,d),c,bev=1.4); m.box((0,h*.60,0),(w+.8,1.0,d+.8),mul(c,.5),bev=0)
            for e in(-1,1):
                m.box((e*w*.33,h/2,0),(w*.07,h+.9,d+.9),DARKW,bev=.2); m.box((e*w*.33,h*.60,d/2+.9),(w*.1,h*.17,1.0),GOLD,bev=.2)
                for f in(-1,1): [m.ball((e*(w/2-.7),h/2+g*(h/2-.9),f*(d/2-.7)),(2.5,2.5,2.5),GOLD,9,6) for g in(-1,1)]
            block(m,(0,h*.30,0),(w*.5,h*.34,d+1.0),WIN_,'windows',13.0); m.tube([(-w*.13,h*.74,d/2),(-w*.12,h*.74,d/2+3.4),(w*.12,h*.74,d/2+3.4),(w*.13,h*.74,d/2)],.9,DARKW,8)
            for k in range(4): a=q.choice((-1,1)); m.box((a*w*q.uniform(.1,.24),h*q.uniform(.78,.9),d/2+.2+k*.03),(w*.11,h*.13,.3),q.choice(GAY),bev=0)
        y+=h
    return m,y
def stand_tower(s):
    """an umbrella stand that is full of theirs"""
    m=Mesh(); ledge(m,66,66); m.cyl((0,7.4,0),(0,62,0),23,WIN_,r2=27,n=32,mat='windows',cap=False); m.cyl((0,61,0),(0,62.5,0),26,INK,n=32)
    for y,r in((8,24),(26,25),(44,26.3),(62,27.8)): m.ring((0,y,0),r,1.5,GOLD,36,7)
    for k in range(12): a=2*PI*(k+.5)/12; m.cyl((23.4*math.sin(a),8,23.4*math.cos(a)),(27.6*math.sin(a),62,27.6*math.cos(a)),.9,COAT,n=6,cap=False)
    for a,t,c,b in((20,13,TAPE,8.6),(95,16,TEAL,7.9),(160,12,DUCK,8.2),(235,17,COAT,8.8),(300,12,hexc('3f78c8'),7.6)):
        with m.at(T(13*math.sin(math.radians(a)),42,13*math.cos(math.radians(a)))@RY(a)@RX(t)): brolly(m,S(b),c)
    with m.at(T(0,60,0)@RZ(5)): umbrella(m,S(6.2),PLUM,GOLD,False)
    return m
def lay():
    # the gatehouse under the case: riveted sheets, shutters that never opened and one big door that somebody has oiled
    A=Spot(0,0); m=Mesh(); G0,GW,GH=22.0,33.2,27.0
    for e in(-1,1):
        x=e*(BW/2+GW/2)/2; w=(BW-GW)/2; block(m,(x,BH/2,BZ),(w,BH,BD),WHITE,'rust',9.0); m.box((x,2.4,FRONT+.6),(w+2,4.8,3.0),DARK)
        for u in(.18,.5,.82):
            X0=e*(GW/2+w*u); m.sheets((X0,BH/2,FRONT+1),(5,BH,4),WHITE,'bolt',5.0); m.box((X0,BH-3,FRONT+1.4),(7,3,6),GOLD); m.box((X0,5,FRONT+1.6),(7,6,6),DARK)
    block(m,(0,(GH+BH)/2,BZ),(GW,BH-GH,BD),WHITE,'rust',9.0); block(m,(0,GH/2,BZ-16),(GW,GH,BD-32),WHITE,'rust',9.0)
    m.box((0,BH+1.4,BZ),(BW+6,3.6,BD+7),GOLD,bev=.8); m.box((0,BH+4.0,BZ),(BW+1,2.4,BD+2),DARK,bev=.5)
    for e in(-1,1): m.box((e*(GW/2-.2),GH/2,FRONT-13),(.5,GH,26),(70,72,84),bev=0)
    m.box((0,GH-.2,FRONT-13),(GW,.5,26),(40,40,50),bev=0); m.box((0,GH/2,FRONT-29.8),(GW,GH,.6),(12,11,16),bev=0); m.box((0,.2,FRONT-13),(GW,.3,30),hexc('4a4653'),bev=0)
    K=T(0,0,FRONT+.6)@S(1.35)
    with m.at(K): frame(m,24,20,IRON,0,3.2,4.4); [gear(m,(e*15.6,21.4,1.6),3.0,BRASS,10,1.0) for e in(-1,1)]
    A.put(m)
    p=A.x.p((0,0,FRONT-.2)); H.plan['gate']=[['hideout in']+[round(v,2) for v in(p[0],p[1],p[2])]+[round(A.turn,2)]]
    for e in(-1,1): A.solid((e*(BW/2+GW/2)/2,BH/2,BZ),((BW-GW)/2,BH,BD)); A.solid((e*(GW/2+2.6),16,FRONT+2),(5.6,32,6))
    A.solid((0,GH/2,BZ-18),(GW,GH,BD-36)); A.solid((0,BH/2+GH/2,BZ),(GW,BH-GH,BD))
    # the shutters: four windows where nobody has ever been served
    for n,(x,t) in enumerate(((-73,'CLOSED'),(-46.6,'NEXT\nWINDOW'),(46.6,'PREVIOUS\nWINDOW'),(73,'ALSO\nCLOSED'))):
        m=Mesh(); m.box((x,17,FRONT+1.2),(17.4,20,2.4),GOLD); m.box((x,17,FRONT+1.9),(15,17.6,2.0),hexc('59607a'),bev=0); [m.box((x,10+k*2.3,FRONT+3.0),(14.8,1.5,.5),hexc('7c86a0'),bev=0) for k in range(7)]; m.box((x,6.8,FRONT+4.4),(19,1.6,6),DARKW); m.box((x,17.5,FRONT+3.5),(11,7.4,.5),INK,bev=0)
        for i in range(8): u=x-8.8+17.6*(i+.5)/8; c=COAT if i%2 else CREAM; m.poly([(u-1.1,28.4,FRONT+8.6),(u+1.1,28.4,FRONT+8.6),(u+1.1,32.4,FRONT+1.2),(u-1.1,32.4,FRONT+1.2)],c); m.poly([(u-1.1,28.4,FRONT+8.6),(u-1.1,32.4,FRONT+1.2),(u+1.1,32.4,FRONT+1.2),(u+1.1,28.4,FRONT+8.6)],mul(c,.5)); m.slab([(u-1.1,28.5),(u-1.1,27.2),(u-.5,26.4),(u+.5,26.4),(u+1.1,27.2),(u+1.1,28.5)],FRONT+8.3,FRONT+8.6,c)
        bulb(m,(x,34.2,FRONT+2.6),1.2); A.put(m); A.words(t,(x,17.5,FRONT+3.85),10,6.2,'red' if n in(0,3) else 'amber'); A.light((x,18,FRONT+22),WARM,.75,420)
    # the board, and the face over the door
    m=Mesh(); board(m,98,14,42.4,FRONT+3.4,COAT); glare(m,T(0,57.4,FRONT+4.5),2.5); [gear(m,(e*53.6,42.4,FRONT+3.0),7.2,BRASS,12,2.0) for e in(-1,1)]; A.put(m); A.words('LOST & FOUND',(0,42.4,FRONT+4.9),92,11); A.bulbs(edge(100.4,16.4,0,42.4,FRONT+5.0,3.3),.8)
    m=Mesh(); board(m,40,4.6,31.6,FRONT+6.4,COAT); A.put(m); A.flash(['NOTHING IS LOST','NOBODY LOST IT','PLEASE STOP ASKING','WE KNOW WHERE IT IS'],(0,31.6,FRONT+7.9),38,3.3)
    for p,c,k,f in(((0,20,FRONT+34),WARM,1.05,900),((-60,44,FRONT+46),WARM,.8,1500),((60,44,FRONT+46),WARM,.8,1500),((0,86,FRONT+74),(1,.92,.84),1.25,5200),((-90,120,FRONT+60),(.95,.85,1),.7,4200),((90,120,FRONT+60),(.95,.85,1),.7,4200),((0,150,BZ+30),(1,.9,.8),.8,4200),((0,14,FRONT-8),WARM,.7,160)): A.light(p,c,k,f)
    # the case. It lies open on the roof, and everything that was in it looks out.
    y=BH+5.2; CW,CH,CD=164.0,30.0,80.0; m=Mesh(); L=hexc('a9652f'); I=hexc('7a3f6a')
    for d,w,z in((6,CW,BZ+CD/2-3),(6,CW,BZ-CD/2+3)): m.box((0,y+CH/2,z),(w,CH,d),L,bev=1.5)
    for e in(-1,1): m.box((e*(CW/2-3),y+CH/2,BZ),(6,CH,CD),L,bev=1.5)
    m.box((0,y+CH-7,BZ),(CW-10,2,CD-10),I,bev=0)
    for e in(-1,1):
        for f in(-1,1):
            for g in(0,1): m.ball((e*(CW/2-1.5),y+1.5+g*(CH-3),BZ+f*(CD/2-1.5)),(6.4,6.0,6.4),GOLD,14,8)
        m.box((e*46,y+CH/2,BZ+CD/2+.4),(8,CH+1,2.4),DARKW,bev=.3); m.box((e*46,y+CH*.72,BZ+CD/2+2.4),(13,11,2.6),GOLD,bev=.6); m.box((e*46,y+CH*.72,BZ+CD/2+4.0),(5,5,1.2),DARK,bev=.2)
    for u in range(-7,8):
        if abs(abs(u*10.6)-46)>7: m.ball((u*10.6,y+2.6,BZ+CD/2+.2),(1.0,1.0,.7),GOLD,7,4); m.ball((u*10.6,y+CH-2.6,BZ+CD/2+.2),(1.0,1.0,.7),GOLD,7,4)
    m.tube([(-15,y+17,BZ+CD/2),(-14,y+17,BZ+CD/2+7),(14,y+17,BZ+CD/2+7),(15,y+17,BZ+CD/2)],2.2,DARKW,10)
    with m.at(T(0,y+CH,BZ-CD/2+2)@RX(-22)):                                   # the lid leans back, with a pocket full of papers in it
        m.box((0,CD*.46,-7),(CW,CD*.92,12),L,bev=2.0); m.box((0,CD*.46,-.6),(CW-12,CD*.92-12,1.4),I,bev=0)
        for e in(-1,1):
            m.ball((e*(CW/2-2),CD*.92-2,-7),(6.4,6.4,8.0),GOLD,14,8); m.box((e*46,CD*.46,-7),(8,CD*.93,13.2),DARKW,bev=.3)
            for k in range(6): a=e*(20+k*9); m.ball((a,CD*.62+(k%2)*9,.4),(1.0,1.0,.6),GOLD,6,4)
        plate(m,[(-62,6),(62,6),(62,32),(-62,32)],.4,2.4,mul(I,1.25)); m.box((0,32,1.6),(126,2.0,3.0),GOLD,bev=.2)
        Q=random.Random(4)
        for k in range(9):
            with m.at(T(-52+k*13,34+Q.uniform(-2,5),.6)@RZ(Q.uniform(-12,12))): m.box((0,0,0),(10.6,17,.3),CREAM if k%2 else hexc('f2e2b4'),bev=0); [m.box((0,5-j*2.4,.25),(7.4,.7,.1),(Q.choice((INK,TAPE,hexc('6a7486')))),bev=0) for j in range(4)]
    y+=CH-6
    teddy(m,T(-44,y-3,BZ+9)@RY(14)@S(4.5))
    with m.at(T(1,y-6,BZ-10)@RZ(-7)@RX(5)): umbrella(m,S(6.6),TAPE,CREAM,False)
    duck(m,T(47,y-2,BZ+14)@RY(-22)@S(4.6))
    with m.at(T(18,y,BZ+20)@RZ(-13)@RY(-10)): topper(m,S(3.3))
    with m.at(T(-13,y-2,BZ+22)@RZ(12)): glasses(m,S(3.4))
    with m.at(T(74,y-4,BZ-16)@RZ(-16)): brolly(m,S(5.4),hexc('3f78c8'))
    with m.at(T(-74,y-4,BZ-12)@RZ(14)@RY(30)): key(m,S(5.6))
    shoe(m,T(28,y-3,BZ-6)@RY(30)@RX(-46)@S(3.0),hexc('7a4a34')); A.put(m,'case')
    m=Mesh()
    with m.at(T(-24,y+2,BZ+CD/2-3)): m.box((0,2.4,2.4),(7,2,10),TAPE,bev=.3)
    with m.at(T(-24,y+5.2,BZ+CD/2+2.5)@RZ(-4)): necktie(m,X(),25,TAPE)
    A.put(m,'case')
    # two towers of things that nobody has come for
    B=Spot(-148,-92,34); m,top=luggage_tower(B,((50,30,40),(42,22,34),(46,26,36),(34,20,28),(38,24,30)),2); B.put(m); B.solid((0,30,0),(66,60,58)); bowl=Mesh(); bowler(bowl,T(0,top,0)@RZ(-8)@S(4.6)); B.put(bowl); [B.light((e*26,y_,44),WARM,.6,1600) for e,y_ in((-1,30),(1,80))]
    m=Mesh(); board(m,34,6.6,0,0,COAT); C=Spot(-148,-92,34); C.x=B.x@T(0,20,34); m.box((0,-8,-.6),(2,14,2),IRON); C.put(m); C.words('LEFT LUGGAGE',(0,0,1.6),31,4.4); C.bulbs(edge(36.4,9.0,0,0,1.5,3.0),.6)
    B=Spot(148,-92,-34); B.put(stand_tower(B)); B.solid((0,30,0),(54,60,54)); B.solid((0,3,0),(66,7,66)); [B.light((e*26,y_,44),WARM,.6,1600) for e,y_ in((-1,30),(1,80))]; m=Mesh(); board(m,36,6.6,0,0,COAT); C=Spot(148,-92,-34); C.x=B.x@T(0,18,34.4); m.box((0,-7,-.6),(2,12,2),IRON); C.put(m); C.words('NO RAIN POLICY',(0,0,1.6),33,4.4); C.bulbs(edge(38.4,9.0,0,0,1.5,3.0),.6)
    # the belt that brings more of it: up out of the ground, round and in at the side
    pts=[(206,2,44),(206,34,-2),(206,46,-50),(176,50,-136),(88,46,-136)]; m=Mesh(); B=Spot(0,0)
    for (a,b) in zip(pts,pts[1:]):
        d=sub(b,a); L_=math.hypot(d[0],d[2]); g=yaw(d[0],d[2]); up=math.degrees(math.atan2(d[1],L_)); ln=math.sqrt(dot(d,d)); c=mix(a,b,.5)
        with m.at(T(*c)@RY(g)@RX(-up)): m.box((0,-1.2,0),(15,1.6,ln+2),INK,bev=0); [m.box((e*7.8,-.4,0),(1.2,3.4,ln+2),COAT,bev=.2) for e in(-1,1)]; [m.cyl((-7.4,-1.0,z),(7.4,-1.0,z),.9,STEEL,n=7) for z in[-ln/2+4+6*k for k in range(int(ln/6))]]
    for p in pts[1:]+[mix(pts[1],pts[2],.5),mix(pts[2],pts[3],.5)]:
        for e in(-1,1): m.cyl((p[0]+e*6,0,p[2]),(p[0]+e*3,p[1]-2,p[2]),1.3,IRON,n=8)
        m.box((p[0],1.2,p[2]),(17,2.4,7),DARK); B.solid((p[0],12,p[2]),(15,24,6))
    m.box((206,3,50),(24,6,22),DARK); m.box((206,11,53),(22,16,14),COAT,bev=.8); m.box((206,10,45.6),(15,12,1.4),INK,bev=0); scowl(m,T(206,15,60.2),1.5); B.put(m,'belt'); B.solid((206,9,48),(24,18,26)); H.plan['ride']=[[round(v,2) for v in B.x.p(add(p,(0,.2,0)))] for p in pts]
    # two question marks that go round and round, and never get an answer
    for e in(-1,1):
        B=Spot(e*92,42); m=Mesh(); m.lathe([(13,0),(13,2.6),(11.4,3.6),(8,3.6),(7,9),(8.4,10),(0,10)],STEEL,28); m.ring((0,3.3,0),12.2,.7,GOLD,30,6); m.ring((0,9.7,0),8.0,.7,GOLD,24,6); B.put(m); B.move('ask','Quest',(0,10.4,0),0,1.55,e); B.solid((0,20,0),(18,40,18)); B.solid((0,20,0),(18,40,18),45); B.light((0,24,18),WARM,.9,900)
    # boards, heaps and the street
    billboard(Spot(-206,30,68),['ALL THINGS\nACCOUNTED FOR','ZERO THINGS LOST\nSINCE LUNCH'],50,20,34); Spot(-206,30,68).solid((0,20,-4),(54,40,12))
    Q=random.Random(21)
    for x,z,r,n in((-112,-30,13,15),(112,-34,13,15),(-58,-36,8,7),(60,-36,8,7),(-196,84,15,16),(150,96,14,15),(-232,-40,14,12),(238,-96,14,12)):
        m=Mesh(); B=Spot(x,z); m.lathe([(r,0),(r*.8,r*.22),(r*.4,r*.46),(0,r*.52)],hexc('8a7a86'),14)
        for k in range(n): a=Q.uniform(0,2*PI); f=r*Q.random()**.6; m_=T(f*math.sin(a),(1-f/r)*r*.48,f*math.cos(a))@RY(Q.uniform(-60,60))@RZ(Q.uniform(-14,14)); thing(m,m_@S(1.25),Q.randrange(THINGS),Q)
        with m.at(T(0,r*.36,0)@RZ(Q.uniform(-14,14))): umbrella(m,S(1.5),Q.choice(GAY),CREAM,False)
        B.put(m); B.solid((0,r*.5,0),(r*1.5,r,r*1.5)); B.solid((0,r*.5,0),(r*1.5,r,r*1.5),45)
    G=mix((228,222,238),COAT,.16); street(-240,240,-198,195,G,'pave',.05); street(-22,22,-54,206,ROAD,'grey',.12); [street(e*22.7-.7,e*22.7+.7,-54,206,GOLD,'plain',.16) for e in(-1,1)]; street(-14,14,-56,116,hexc('6b4f9a'),'plain',.17); [street(e*12.6-.5,e*12.6+.5,-56,116,GOLD,'plain',.2) for e in(-1,1)]; [street(-.7,.7,120+i*12,127+i*12,GOLD,'plain',.17) for i in range(7)]
    for x,z in[(e*28,z) for e in(-1,1) for z in(156,118,76,34,-8)]+[(e*150,z) for e in(-1,1) for z in(-24,60)]+[(e*90,104) for e in(-1,1)]:
        q=Spot(x,z); p=q.x.p((0,0,0)); q.light((0,11,0),WARM,.95,260); bit('Lamp',p[0],p[2],inward(ANGLE),1.0); q.solid((0,6,0),(2.6,12,2.6))
    for x,z in((-60,96),(60,96),(-60,8),(60,8),(-236,110),(224,110),(-120,122),(112,128)): p=Spot(x,z).x.p((0,0,0)); bit('Tree',p[0],p[2],x*3,1.1); Spot(x,z).solid((0,8,0),(9,16,9))
    for x,z,t,w in((-30,166,60,'LOST?\nYOU ARE\nON YOUR OWN'),(30,146,-60,'FOUND:\nNOTHING'),(-30,136,50,'DO NOT\nDESCRIBE\nYOUR ITEM'),(31,170,-50,'WE NEVER\nHAD A\nDUCK'),(-34,54,50,'THE BEAR\nIS NOT\nOURS'),(34,54,-50,'THE BEAR\nIS NOT\nMINE EITHER'),(-36,-24,24,'TAKE\nNOTHING.\nLEAVE\nNOTHING.'),(36,-24,-24,'NO COGS\nPAST THIS\nPOINT.\nTOO SAD.')): easel(Spot(x,z,t,1.15),w)
finish(lay)
m=Mesh(); quest(m,X(),1.0); bit_('Quest',m)
Q=random.Random(3)
for n,k in enumerate((0,5,1,3,12,13,2,8)):
    m=Mesh(); thing(m,S(1.5),k,Q); bit_('Ride%d'%n,m)
save()
