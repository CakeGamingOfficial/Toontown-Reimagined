# Our ten shorts, each made as a skirt too. python tools/clothes/bottoms.py out_folder [names]
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from cloth_kit import *; from shirts import daisy,bolt; from outfits import belt,hem,fly,pockets,pleats,moon,both
def denim(s):
    A=(70,116,186); c=Cloth(A,61); pleats(c,A,12) if s else fly(c,A); [c.stitch('g',[(-W/2,y),(W/2,y)],(255,190,90),7) for y in(166,880)]
    for x,y,a,col,m in((-220,470,-8,(236,70,90),0),(210,360,10,(255,206,60),1),(190,730,-6,(96,190,110),2),(-660,420,8,(255,146,60),1),(-900,700,-10,(170,110,226),0),(640,560,6,(236,70,90),2),(880,330,-8,(80,200,200),0)):
        c.put('g',turn([(-110,-105),(110,-105),(110,105),(-110,105)],x,y,a),col,9); c.stitch('g',turn([(-90,-86),(90,-86),(90,86),(-90,86),(-90,-86)],x,y,a),CREAM,8,14)
        if m==0: [c.put('g',oval(x+p,y+q,22),CREAM,0,0,0) for p,q in((-44,-40),(44,-40),(0,4),(-44,46),(44,46))]
        elif m==1: c.put('g',star(x,y,62),(255,250,236),7)
        else: [c.line('g',turn([(-88,k),(88,k)],x,y,a),CREAM,16) for k in(-44,0,44)]
    hem(c,mix(A,WHITE,.35),940); belt(c,dk(A,.72)); return c
def dots(s):
    c=Cloth((230,52,70),62); [c.put('g',oval(-W/2+(i+.5*(j%2))*205+50,230+j*165,62),WHITE,0,.4,0) for j in range(5) for i in range(10)]
    if s: c.bumps(870,H+60,WHITE,20,34,'g',True)
    else: hem(c,WHITE,920)
    c.band(-60,120,(54,52,74)); [c.put('f',smooth([(0,70),(k*90,-6),(k*180,0),(k*186,130),(k*90,150)]),(255,206,60),9) for k in(-1,1)]; c.ball('f',0,72,38,(255,206,60),8); return c
def picnic(s):
    c=Cloth((253,250,244),63); R=(226,60,66)
    for x in range(-W//2,W//2,170): c.put('g',[(x,90),(x+85,90),(x+85,H+60),(x,H+60)],mix(R,WHITE,.42),0,0,0)
    for j,y in enumerate(range(130,H,150)):
        c.put('g',[(-W,y),(W,y),(W,y+75),(-W,y+75)],mix(R,WHITE,.42),0,0,0); [c.put('g',[(x,y),(x+85,y),(x+85,y+75),(x,y+75)],R,0,0,0) for x in range(-W//2,W//2,170)]
    hem(c,(96,180,84),930)
    for i in range(9):          # the ants have found it
        x=-W/2+i*228+60; y=860+(i%2)*14; [c.put('g',oval(x+a,y,r,r*.85),(60,44,54),0,.8,0) for a,r in((-42,30),(0,22),(38,26))]; [c.line('g',[(x+a,y+14),(x+a*1.5,y+52)],(60,44,54),9) for a in(-30,-4,24)]; c.line('g',[(x+50,y-18),(x+72,y-52)],(60,44,54),8); c.put('g',c.blob(x-4,y-50,44,26,7,.2),(255,206,90),6)
    belt(c,(150,98,62)); return c
def rainbow(s):
    K=[(236,64,72),(255,146,44),(255,218,56),(96,196,90),(70,160,236),(156,98,220)]; c=Cloth(K[0],64); [c.band(120+i*140,120+i*140+(150 if i<5 else 300),k,0) for i,k in enumerate(K)]; [c.line('g',[(-W,120+i*140),(W,120+i*140)],WHITE,14) for i in range(7)]
    for x in range(-W//2,W//2,512): c.put('g',turn(smooth([(-250,40),(-230,-60),(-140,-90),(-90,-180),(40,-190),(110,-110),(210,-100),(262,-10),(230,70),(100,90),(-100,90)]),x+256,H-40,0,.8),(250,252,255),10)
    belt(c,(250,252,255),GOLD,120,True); return c
def rod(s):
    c=Cloth((52,48,68),65)
    for col,k,dy in(((232,52,48),1.0,0),((255,140,40),.74,60),((255,222,70),.46,120)):
        P=[(-W/2-60,H+60),(-W/2-60,800+dy)]
        for i in range(9): x=-W/2+i*256; P+=[(x+20,820+dy),(x+60*k,560+dy*1.6-(i%2)*120*k),(x+108,760+dy),(x+150,690+dy),(x+190*1,420+dy*2.2+(i%3)*70),(x+226,800+dy)]
        c.put('g',smooth(P+[(W/2+60,H+60)],5),col,10)
    [c.ball('f',k*250,230,30,(206,212,226),7) for k in(-1,1)]; fly(c,(52,48,68)) if not s else None; belt(c,(232,52,48),(206,212,226)); return c
def sunny(s):
    c=Cloth((92,180,232),66); c.bumps(700,H+60,(96,182,78),14,50,'g',True)
    for i in range(10): x=-W/2+i*205+60; y=430+(i%2)*170; c.tube('g',[(x,y),(x+10,H+40)],24,(66,146,66),7); c.put('g',turn(smooth([(0,0),(60,-50),(120,-40),(70,16)]),x+6,y+260,0),(98,196,88),7); daisy(c,'g',x,y,132,(255,202,44),(140,86,50),11)
    belt(c,(140,94,58)); return c
def night(s):
    c=Cloth((44,50,120),67); [c.put('g',star(c.r.uniform(-W/2,W/2),c.r.uniform(160,700),c.r.choice((20,28,44)),.4,(4,5)[i%2]),(255,236,150),0,.4,0) for i in range(46)]; c.put('f',moon(200,380,120,-24),(255,224,110),10); c.put('b',moon(-160,380,120,-24),(255,224,110),10)
    for col,y,n,h in(((66,74,160),800,9,130),((34,38,96),890,12,90)):
        P=[(-W/2-60,H+60),(-W/2-60,y)]; [P.extend([(x,y-c.r.uniform(.3,1)*h if 0 else y-((i*7)%5)/5*h),(x+W/n*.92,y-((i*7)%5)/5*h)]) for i,x in enumerate([-W/2+k*W/n for k in range(n)])]; c.put('g',P+[(W/2+60,y),(W/2+60,H+60)],col,8); [c.put('g',[(x+a,y+14),(x+a+30,y+14),(x+a+30,y+54),(x+a,y+54)],(255,224,110),0,0,0) for i,x in enumerate([-W/2+k*W/n for k in range(n)]) for a in(36,100) if (i+a)%3]
    belt(c,(255,206,60),(255,250,230),120,True); return c
def candy(s):
    A=(255,170,206); c=Cloth(A,68); [c.line('g',[(x,100),(x+200,H+40)],(255,204,226),50) for x in range(-W//2-200,W//2,146)]
    for i in range(12):
        x,y=-W/2+(i%6)*341+(170 if i>5 else 0)+40,330+(i//6)*340; k=((236,64,90),(255,160,50),(92,196,110),(90,150,240),(170,100,226),(255,210,60))[i%6]; c.tube('g',[(x,y+80),(x+14,y+240)],18,WHITE,6); c.put('g',oval(x,y,112),WHITE,10)
        [c.put('g',[(x,y)]+[(x+q*106*math.cos(t+q*1.0),y+q*106*math.sin(t+q*1.0)) for q in(.35,.7,1)]+[(x+106*math.cos(t+1.0+w),y+106*math.sin(t+1.0+w)) for w in(.2,.4,.6)]+[(x+q*106*math.cos(t+.6+q*1.0),y+q*106*math.sin(t+.6+q*1.0)) for q in(.7,.35)],k,0,0,0) for t in[u*2*math.pi/5 for u in range(5)]]
    c.bumps(940,H+60,WHITE,18,26,'g',True); belt(c,(126,206,232),(236,64,90),120,True); return c
def scales(s):
    K=[(38,178,178),(56,196,170),(82,206,190),(44,158,188)]; c=Cloth(K[0],69)
    for j in range(9,-1,-1): 
        for i in range(15): x,y=-W/2+(i+.5*(j%2))*W/14,130+j*96; c.put('g',[(x+80*math.cos(t),y+96*math.sin(t)) for t in[q*math.pi/12 for q in range(13)]]+[(x-80,y-20),(x+80,y-20)],K[(i*2+j*3)%4],8,.8,.5)
    c.bumps(930,H+60,(255,150,130),14,40,'g',True); c.band(-60,120,(255,206,120)); c.put('f',smooth([(0,150),(-90,70),(-110,10),(-50,-16),(0,-22),(50,-16),(110,10),(90,70)]),(255,150,130),10); [c.line('f',[(0,132),(x,8)],(206,96,90),9) for x in(-60,0,60)]; return c
def piano(s):
    c=Cloth((58,54,86),70)
    for i in range(16):
        x=-W/2+i*128; y=400+80*math.sin(i*.78); col=((255,206,60),(255,110,150),(110,206,240),(130,214,120))[i%4]
        if i%2==0: c.put('g',oval(x+40,y+70,40,30,-20),col,8); c.tube('g',[(x+74,y+60),(x+74,y-90)],16,col,6); c.put('g',smooth([(x+70,y-96),(x+136,y-50),(x+128,y+10),(x+100,y-36),(x+70,y-50)]),col,6)
    c.band(660,H+60,WHITE,11); [c.line('g',[(x,664),(x,H)],(120,120,140),9) for x in range(-W//2,W//2,128)]; [c.put('g',[(x-38,664),(x+38,664),(x+38,870),(x-38,870)],BLACK,7) for i,x in enumerate(range(-W//2,W//2,128)) if i%8 not in(0,3)]; c.band(640,676,(226,54,66),6); belt(c,(226,54,66)); return c
ALL=dict(denim_patch=denim,polka_dot=dots,picnic=picnic,rainbow_stripe=rainbow,hot_rod=rod,sunflower=sunny,city_night=night,lollipop=candy,fish_scale=scales,piano=piano)
if __name__=='__main__':
    out=sys.argv[1]; os.makedirs(out,exist_ok=True)
    for n in(sys.argv[2].split(',') if len(sys.argv)>2 else ALL): both(out+'/'+n,ALL[n])
