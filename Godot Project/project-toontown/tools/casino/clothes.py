# The casino shirts and the Gambler's outfit, which only the slot machine gives. Run from the project folder:
#   python tools/casino/clothes.py assets/toons/clothes/custom [names]
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','clothes'))
from cloth_kit import *; from PIL import ImageFont
def band(s,y0,y1,c,o=9,on='g'): s.put(on,[(-2*W,y0),(2*W,y0),(2*W,y1),(-2*W,y1)],c,o,.7,1)      # no edge shows in the middle of the front
Cloth.band=band
FACE='assets/gui/catalog/fonts/BowlbyOneSC-Regular.ttf'; RED,DARK,FELT=(226,44,58),(40,38,54),(34,140,88)
def heart(x,y,s): return turn(smooth([(0,-46),(40,-88),(88,-66),(90,-10),(48,48),(0,96),(-48,48),(-90,-10),(-88,-66),(-40,-88)],6),x,y,0,s)
def spade(x,y,s): return turn(smooth([(0,-96),(46,-40),(90,10),(74,66),(28,58),(20,64),(34,100),(-34,100),(-20,64),(-28,58),(-74,66),(-90,10),(-46,-40)],6),x,y,0,s)
def diamond(x,y,s): return [(x,y-100*s),(x+72*s,y),(x,y+100*s),(x-72*s,y)]
def club(x,y,s):
    P=[]
    for cx,cy,a0,a1 in((0,-48,150,390),(48,18,-60,130),(-48,18,50,240)): P+=[(cx+46*math.cos(math.radians(a)),cy+46*math.sin(math.radians(a))) for a in range(a0,a1+1,20)] if cx!=48 else [(cx+46*math.cos(math.radians(a)),cy+46*math.sin(math.radians(a))) for a in range(a0,a1+1,20)]+[(16,52),(32,98),(-32,98),(-16,52)]
    return turn(P,x,y,0,s)
SUITS=((heart,RED),(spade,DARK),(diamond,RED),(club,DARK))
def paste(c,on,im,x,y,a=0):             # a finished picture on the cloth, with a small shadow
    to=c.f if on=='f' else c.b; im=im.rotate(a,Image.BICUBIC,True); al=im.split()[3].filter(ImageFilter.GaussianBlur(9)).point(lambda v:int(v*.34)); at=(int(x+W/2-im.size[0]/2),int(y-im.size[1]/2))
    for p,d in((Image.merge('RGBA',[Image.new('L',im.size,v) for v in(36,22,48)]+[al]),(6,13)),(im,(0,0))):
        full=Image.new('RGBA',to.size); full.paste(p,(at[0]+d[0],at[1]+d[1])); to.alpha_composite(full)
def word(t,px,col,edge=None,w=14):
    f=ImageFont.truetype(FACE,px); im=Image.new('RGBA',(int(px*len(t)*1.1)+80,int(px*1.6))); d=ImageDraw.Draw(im); tw=d.textsize(t,font=f); o=((im.size[0]-tw[0])/2,(im.size[1]-tw[1])/2-px*.1)
    if edge:
        for i in range(24): d.text((o[0]+w*math.cos(i*math.pi/12),o[1]+w*math.sin(i*math.pi/12)),t,font=f,fill=edge+(255,))
    d.text(o,t,font=f,fill=col+(255,)); return im
def card(t,suit,w=210,h=300):
    shape,col=SUITS[suit]; R=24
    c2=Cloth(WHITE,2); c2.put('f',[(p[0],p[1]+500) for p in [(x+R*math.cos(math.radians(a)),y+R*math.sin(math.radians(a))) for x,y,q in((w/2-R,h/2-R,0),(-w/2+R,h/2-R,90),(-w/2+R,-h/2+R,180),(w/2-R,-h/2+R,270)) for a in range(q,q+91,15)]],WHITE,8,.5,0); c2.put('f',shape(12,530,.95),col,0,.5,0)
    n=word(t,84,col); c2.f.alpha_composite(n,(int(W/2-w/2+48-n.size[0]/2+(14 if len(t)>1 else 0)),int(500-h/2+54-n.size[1]/2)))
    return c2.f.crop((W//2-w//2-20,500-h//2-20,W//2+w//2+20,500+h//2+20))
def chip(c,on,x,y,r,col,mark=None):
    c.ball(on,x,y,r,col,9,False)
    for i in range(8): a=i*45; c.put(on,turn([(-r*.15,-r*.98),(r*.15,-r*.98),(r*.12,-r*.72),(-r*.12,-r*.72)],x,y,a),WHITE,0,0,0)
    c.put(on,oval(x,y,r*.68),dk(col,.78),5,.4,0); c.put(on,oval(x,y,r*.56),mix(col,WHITE,.16),0,.4,0)
    if mark is not None: s,k=SUITS[mark]; c.put(on,s(x,y,r*.0036),WHITE,0,.3,0)
def die(c,on,x,y,s,a,dots,col=WHITE,pip=DARK):
    R=.22; c.put(on,turn([(p*(1-R)+R*math.cos(math.radians(t)),q*(1-R)+R*math.sin(math.radians(t))) for p,q,b in((1,1,0),(-1,1,90),(-1,-1,180),(1,-1,270)) for t in range(b,b+91,15)],x,y,a,s),col,10)
    at={1:[(0,0)],2:[(-1,-1),(1,1)],3:[(-1,-1),(0,0),(1,1)],4:[(-1,-1),(1,1),(1,-1),(-1,1)],5:[(-1,-1),(1,1),(1,-1),(-1,1),(0,0)],6:[(-1,-1),(1,1),(1,-1),(-1,1),(-1,0),(1,0)]}[dots]
    for p,q in at: c.put(on,turn(oval(p*.52,q*.52,.17),x,y,a,s),pip,0,.4,0)
def sevens(p):
    V=(92,46,170); c=Cloth(V,61)
    for i in range(20): c.put('g',star(-W/2+i*W/20+30,120+(i*7%5)*205,(34,22)[i%2],rot=i),mix(V,WHITE,.3),0,.3,0)
    for on in('f','b'):
        c.put(on,smooth([(-330,300),(0,262),(330,300),(350,560),(330,800),(0,838),(-330,800),(-350,560)],6),GOLD,12); c.put(on,smooth([(-296,334),(0,300),(296,334),(312,560),(296,766),(0,800),(-296,766),(-312,560)],6),(66,20,96),8,.5,0)
        for k in(-1,0,1): paste(c,on,word('7',300,(255,70,84) if on=='f' else GOLD,(255,250,230),16),k*190,548-abs(k)*-10,-k*7)
        for i in range(18): a=i*math.pi/9; c.ball(on,338*math.cos(a)*(1.0 if abs(math.cos(a))>.2 else 1),550+272*math.sin(a),15,(255,250,200) if i%2 else (255,150,60),5,False)
    c.band(-60,62,GOLD); c.band(950,H+60,GOLD); shirt(c,p); plain_sleeve(p,V,GOLD,lambda s:[s.put('g',star(-900+i*300,320+(i%2)*240,70,rot=i),GOLD,8) for i in range(7)])
def flush(p):
    c=Cloth(FELT,62)
    for i in range(18): s,_=SUITS[i%4]; c.put('g',s(-W/2+i*W/18+40,90+(i*5%4)*270,.52),dk(FELT,.84),0,0,0)
    for i,t in enumerate(('10','J','Q','K','A')): k=i-2; paste(c,'f',card(t,0),k*118,540+abs(k)*abs(k)*18,-k*13)
    paste(c,'b',card('A',1,300,430),0,540,8); c.band(-60,62,(250,206,92)); c.band(960,H+60,(250,206,92)); shirt(c,p)
    plain_sleeve(p,FELT,(250,206,92),lambda s:[s.put('g',SUITS[i%4][0](-880+i*350,430,1.25),(255,250,240) if i%2 else RED,9) for i in range(6)])
def dice(p):
    R=(232,52,62); c=Cloth(R,63)
    for j in range(6):
        for i in range(12): c.put('g',oval(-W/2+(i+.5*(j%2))*W/12,70+j*180,34),(255,246,240),0,.4,0)
    die(c,'f',-150,470,170,-14,5); die(c,'f',160,650,150,18,3,DARK,WHITE); die(c,'b',0,540,220,10,6); c.band(-60,60,DARK); c.band(955,H+60,DARK); shirt(c,p)
    plain_sleeve(p,R,DARK,lambda s:[s.put('g',oval(-900+i*300,280+(i%2)*270,90),(255,246,240),0,.4,0) for i in range(7)])
def chips(p):
    N=(38,52,112); K=(RED,(52,128,226),(46,166,92),(150,80,206),(250,160,44)); c=Cloth(N,64)
    for j in range(5):
        for i in range(8): x,y=-W/2+(i+.5*(j%2))*256+c.r.uniform(-16,16),70+j*226+c.r.uniform(-16,16); chip(c,'g',x,y,104,K[(i*3+j*2)%5],(i+j)%4)
    c.band(-60,60,GOLD); c.band(962,H+60,GOLD); shirt(c,p); plain_sleeve(p,N,GOLD,lambda s:[chip(s,'g',-900+i*450,420,190,K[i%5],i%4) for i in range(5)])
def roulette(p):
    B=(112,24,44); c=Cloth(B,65); [c.line('g',[(-W/2+i*W/16,-20),(-W/2+i*W/16,H+20)],dk(B,.82),26) for i in range(16)]
    for on,R in(('f',330),('b',270)):
        y=540; c.ball(on,0,y,R,(150,88,46),12,False); c.ball(on,0,y,R*.9,GOLD,7,False)
        for i in range(20):
            a,b=i*math.pi/10,(i+1)*math.pi/10; c.put(on,[(0,y)]+[(R*.85*math.sin(a+(b-a)*t/4),y-R*.85*math.cos(a+(b-a)*t/4)) for t in range(5)],(46,160,92) if i==0 else RED if i%2 else DARK,0,.2,0)
        for i in range(20): a=i*math.pi/10; c.line(on,[(0,y),(R*.85*math.sin(a),y-R*.85*math.cos(a))],GOLD,6)
        c.ball(on,0,y,R*.5,(176,108,58),8,False); [c.tube(on,turn([(0,-R*.34),(0,R*.34)],0,y,a),20,GOLD,6) for a in(0,90)]; [c.ball(on,R*.34*math.sin(a),y-R*.34*math.cos(a),20,GOLD,6) for a in[i*math.pi/2 for i in range(4)]]; c.ball(on,0,y,R*.14,GOLD,7)
        c.ball(on,R*.5,y-R*.5,30,WHITE,7)
    c.band(-60,60,GOLD); c.band(962,H+60,GOLD); shirt(c,p); plain_sleeve(p,B,GOLD,lambda s:[s.put('g',[(-1024+i*256,-60),(-896+i*256,-60),(-896+i*256,H),(-1024+i*256,H)],(DARK,RED)[i%2],9,.4,0) for i in range(8)])
def jackpot(p):
    R=(214,40,56); c=Cloth(R,66); G='assets/gui/tutorial/gags/'; Q='assets/gui/quests/'
    for i in range(24): c.put('g',oval(-W/2+i*W/24+20,110+(i%2)*780,26),(255,240,170),6,.5,.4)
    c.put('f',smooth([(-340,290),(340,290),(360,320),(360,740),(340,770),(-340,770),(-360,740),(-360,320)],4),GOLD,12); c.put('f',smooth([(-310,322),(310,322),(324,338),(324,722),(310,738),(-310,738),(-324,722),(-324,338)],4),DARK,8,.3,0)
    for k,n in((-1,Q+'jellybean.png'),(0,G+'inventory_wedding.png'),(1,Q+'jellybean.png')):
        x=k*206; c.put('f',[(x-94,350),(x+94,350),(x+94,710),(x-94,710)],(255,250,232),7,.9,0); im=Image.open(n).convert('RGBA'); im=im.crop(im.getbbox()); s=170/max(im.size); paste(c,'f',im.resize((int(im.size[0]*s),int(im.size[1]*s)),Image.LANCZOS),x,530)
    for k in(-1,1): c.put('f',[(k*360,530),(k*326,500),(k*326,560)] if 0 else [(k*322,530),(k*372,496),(k*372,564)],(255,250,200),7)
    paste(c,'f',word('JACKPOT',120,(255,222,80),(110,10,34),12),0,196); paste(c,'b',word('SPIN',190,WHITE,(110,10,34),15),0,440); paste(c,'b',word('ME!',230,(255,222,80),(110,10,34),15),0,660)
    c.band(-60,58,GOLD); c.band(960,H+60,GOLD); shirt(c,p); plain_sleeve(p,R,GOLD,lambda s:[s.put('g',oval(-960+i*240,(260,560)[i%2],56),(255,240,170),8,.5,.4) for i in range(9)])
def gambler(p):
    S,V=(250,248,242),(44,36,62); c=Cloth(S,67); [c.line('g',[(-W/2+i*W/36,-20),(-W/2+i*W/36,H+20)],(198,204,226),9) for i in range(36)]
    for k in(-1,1):
        c.put('f',smooth([(k*150,-60),(k*560,-60),(k*560,H+60),(k*120,H+60),(k*30,940),(k*26,560),(k*90,300)],5),V,11)
        c.line('f',smooth([(k*150,-20),(k*96,300),(k*36,560),(k*38,930)],8,False),GOLD,13)
        for i,y in enumerate((170,420,670,920)): s,q=SUITS[(i+(k>0))%4]; c.put('f',s(k*(250+(i%2)*90),y,.5),(146,44,76) if i%2 else (88,72,120),0,.3,0)
    c.put('b',[(-W/2+300,-60),(W/2-300,-60),(W/2-300,H+60),(-W/2+300,H+60)],V,0,0,0)
    for j in range(5):
        for i in range(9): s,q=SUITS[(i+j)%4]; x=-600+i*150+(j%2)*75; c.put('b',s(x,110+j*205,.42),(146,44,76) if q==RED else (88,72,120),0,.3,0)
    for s,x in((spade,0),): c.put('b',s(x,500,2.1),GOLD,11); c.put('b',s(x,500,1.5),V,0,.3,0); paste(c,'b',word('A',130,GOLD),0,505)
    for y in(620,760,900): c.ball('f',0,y,27,GOLD,7)
    c.line('f',smooth([(0,700),(120,800),(250,750),(300,650)],10,False),(150,96,20),22); c.line('f',smooth([(0,700),(120,800),(250,750),(300,650)],10,False),GOLD,13)
    c.put('f',[(206,560),(370,540),(372,572),(208,594)],mix(V,WHITE,.25),8); paste(c,'f',card('A',0,150,210).crop((0,0,190,150)),-270,520,10); c.put('f',[(-380,566),(-176,588),(-178,622),(-384,602)],mix(V,WHITE,.25),8)
    for k in(-1,1): c.put('f',smooth([(0,190),(k*100,104),(k*210,86),(k*226,190),(k*210,296),(k*100,272)]),RED,11); [c.put('f',oval(k*a,b,13),(255,214,120),0,0,0) for a,b in((96,164),(160,136),(164,222),(104,224))]
    c.put('f',smooth([(-50,142),(50,142),(54,240),(-54,240)]),(190,28,50),9)
    shirt(c,p)
    def arm(s): [s.line('g',[(-W/2+i*W/20,-20),(-W/2+i*W/20,H+20)],(198,204,226),16) for i in range(20)]; s.band(330,470,(190,28,50),14); s.line('g',[(-W,362),(W,362)],GOLD,12); s.line('g',[(-W,438),(W,438)],GOLD,12)
    plain_sleeve(p,S,V,arm); D=(66,62,88)
    def low(s):
        c=Cloth(D,68); [c.line('g',[(-W/2+i*W/30,0),(-W/2+i*W/30,H)],(116,112,146),8) for i in range(30)]
        if s:
            [c.line('g',[(-W/2+i*W/10,140),(-W/2+i*W/10,H)],dk(D,.7),14) for i in range(10)]
        else: c.line('f',[(0,130),(0,460)],dk(D,.6),9)
        for i in range(16): q,k=SUITS[i%4]; c.put('g',q(-W/2+(i+.5)*W/16,820,.62),(240,76,88) if k==RED else (255,250,236),7,.6,.5)
        c.band(915,H+60,(190,28,50)); c.band(896,922,GOLD,6); c.band(-60,130,(190,28,50)); c.put('f',diamond(0,62,.95),GOLD,9); c.put('f',diamond(0,62,.55),RED,6,.6,0); return c
    c=low(False); shorts(c,p); c=low(True); skirt(c,p)
ALL=dict(lucky_sevens=sevens,royal_flush=flush,high_dice=dice,poker_chips=chips,roulette=roulette,jackpot=jackpot,gambler=gambler)
if __name__=='__main__':
    out=sys.argv[1]; os.makedirs(out,exist_ok=True)
    for n in(sys.argv[2].split(',') if len(sys.argv)>2 else ALL): ALL[n](out+'/'+n); print('made',n)
