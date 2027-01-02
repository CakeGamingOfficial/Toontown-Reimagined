"""Paints the pictures of The Lockout: his face, his suit with the chains on it, the little locked doors on his walls, his floor and his signs.
python paint.py "<assets>"     Panda's Python will do. build.py uses what this writes."""
import sys,math,random,os
from PIL import Image,ImageDraw,ImageFilter,ImageChops,ImageFont
H=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pressure_point','paint.py'); SRC=open(H,encoding='utf-8').read(); exec(SRC[:SRC.index('def face():')])      # the same brushes
BR,BDK,BLT=(222,166,66),(138,88,34),(255,226,140); STEEL,SDK,SLT=(132,150,176),(70,84,112),(190,206,224); NAVY=(38,50,92)
def metal(w,h,c=BR,k=BDK,l=BLT):
    im=Image.new('RGB',(w,h),c)
    for x,q,e,a in((.06,.10,k,.8),(.94,.10,k,.8),(.28,.07,l,.85),(.68,.03,l,.6)): soft(im,lambda d:d.rectangle((int((x-q)*w),-60,int((x+q)*w),h+60),fill=255),e,w*.035,a)
    return im
def face():
    """the front of a padlock, 1000 wide and 840 high. His mouth is the keyhole."""
    im=metal(1000,840); soft(im,lambda d:d.rectangle((0,760,1000,840),fill=255),BDK,50,.85); soft(im,lambda d:d.rectangle((0,0,1000,50),fill=255),BLT,30,.8)
    soft(im,lambda d:d.rounded_rectangle((52,52,948,790),90,outline=255,width=16) if hasattr(d,'rounded_rectangle') else d.rectangle((52,52,948,790),outline=255,width=16),BDK,6,.9); im=grain(im,.22)
    for x in(92,908):
        for y in(92,750): rivet(im,x,y,24,(236,190,96))
    for s in(-1,1):
        X=lambda v:500+s*v; el=lambda d,a,b,y0,y1,f:d.ellipse((min(X(a),X(b)),y0,max(X(a),X(b)),y1),fill=f)
        soft(im,lambda d:el(d,60,400,210,470,255),(112,66,30),34,.95); soft(im,lambda d:el(d,200,410,490,690,255),BLT,34,.8)
        # small and close together, and sure that you left something open
        E=[(X(70),366),(X(110),318),(X(196),300),(X(280),316),(X(308),366),(X(262),414),(X(176),430),(X(104),412)]; P=[p[:2] for p in cr(E,20)]; d=ImageDraw.Draw(im); d.polygon(P,fill=(255,252,236)); m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon(P,fill=255); t=im.copy(); soft(t,lambda d:d.rectangle((0,280,1000,336),fill=255),(186,150,110),14,.9); d=ImageDraw.Draw(t); a=X(158); d.ellipse((a-46,326,a+46,430),fill=(74,112,176)); d.ellipse((a-25,348,a+25,406),fill=INK); d.ellipse((a-32,338,a-8,362),fill=(255,255,255)); im.paste(t,(0,0),m)
        brush(im,[(X(54),370,10),(X(104),318,20),(X(196),296,20),(X(290),312,14),(X(324),370,6)]); brush(im,[(X(98),420,5),(X(178),438,14),(X(270),420,5)]); brush(im,[(X(100),478,4),(X(190),506,15),(X(292),470,5)],(128,80,34)); brush(im,[(X(130),524,3),(X(200),540,9),(X(262),522,3)],(128,80,34))
        brush(im,[(X(38),296,40),(X(120),244,58),(X(230),200,54),(X(330),196,34),(X(392),226,6)],(44,28,22)); brush(im,[(X(70),270,5),(X(180),212,11),(X(310),186,4)],(116,76,48))
        brush(im,[(X(24),300,5),(X(36),232,15),(X(20),150,4)],(112,66,30)); brush(im,[(X(210),520,5),(X(262),620,20),(X(236),730,5)],(112,66,30))
    # the keyhole, with a worn bright edge
    d=ImageDraw.Draw(im); soft(im,lambda d:d.ellipse((350,470,650,770),fill=255),(150,96,40),26,.9)
    for g,c in((20,(250,214,120)),(10,(110,64,26)),(0,(20,12,16))): d=ImageDraw.Draw(im); d.ellipse((410-g,486-g,590+g,664+g),fill=c); d.polygon([(458-g,600),(542+g,600),(584+g*1.3,752+g),(416-g*1.3,752+g)],fill=c)
    im.resize((640,538),Image.LANCZOS).save(TEX+'vault_face.png'); grain(metal(512,512),.14).save(TEX+'vault_brass.png')
def boxes():
    """a wall of little locked doors, four by four. Each has a number, and most of the numbers are wrong"""
    im=Image.new('RGB',(1024,1024),SDK); N=(12,4,7,7,31,8,0,19,5,5,22,1,40,3,9,14); f=font(62)
    for k in range(16):
        x,y=(k%4)*256,(k//4)*256; v=((k*7)%5-2)*5; b=tuple(c+v for c in STEEL); soft(im,lambda d:d.rectangle((x+14,y+18,x+250,y+252),fill=255),(34,42,66),6,.9); d=ImageDraw.Draw(im); d.rectangle((x+10,y+10,x+244,y+244),fill=tuple(int(c*.72) for c in b)); d.rectangle((x+16,y+14,x+238,y+236),fill=b); d.rectangle((x+16,y+14,x+238,y+24),fill=SLT); d.rectangle((x+16,y+14,x+24,y+236),fill=SLT)
        d.rectangle((x+38,y+38,x+216,y+212),outline=tuple(int(c*.8) for c in b),width=6); d.rectangle((x+74,y+54,x+180,y+120),fill=(120,78,30)); d.rectangle((x+78,y+56,x+176,y+114),fill=(246,206,110)); t=str(N[k]); w,h=d.textsize(t,font=f); d.text((x+127-w/2,y+80-h/2),t,font=f,fill=INK)
        d.ellipse((x+104,y+138,x+150,y+184),fill=(120,78,30)); d.ellipse((x+108,y+138,x+146,y+178),fill=(236,182,80)); d.ellipse((x+119,y+146,x+135,y+162),fill=INK); d.polygon([(x+123,y+156),(x+131,y+156),(x+135,y+173),(x+119,y+173)],fill=INK)
        for a in(70,186): d.rectangle((x+216,y+a-16,x+240,y+a+16),fill=SDK)
    grain(im,.2,4,28).resize((512,512),Image.LANCZOS).save(TEX+'vault_wall.png')
def floor():
    """dark blue and cream, and the dark ones have a brass keyhole in them"""
    im=Image.new('RGB',(1024,1024)); d=ImageDraw.Draw(im)
    for r in range(2):
        for c in range(2):
            x,y=c*512,r*512; k=(r+c)%2; b=(226,214,184) if k==0 else (54,70,118); d.rectangle((x,y,x+512,y+512),fill=tuple(int(v*.7) for v in b)); d.rectangle((x+6,y+6,x+505,y+505),fill=b); d.rectangle((x+6,y+6,x+505,y+16),fill=tuple(min(255,int(v*1.18)) for v in b))
            if k: [(d.ellipse((x+186-g,y+110-g,x+326+g,y+250+g),fill=q),d.polygon([(x+226-g,y+220),(x+286+g,y+220),(x+330+g,y+398+g),(x+182-g,y+398+g)],fill=q)) for g,q in((12,(30,40,76)),(0,(222,170,74)))]
            else: [d.ellipse((x+a-14,y+e-14,x+a+14,y+e+14),fill=(176,160,124)) for a in(52,460) for e in(52,460)]
    grain(im,.22,4,26).resize((512,512),Image.LANCZOS).save(TEX+'vault_floor.png')
def signs():
    """eight on one sheet, two across and four down"""
    CR=(250,242,218); im=Image.new('RGB',(2048,2048),CR); d=ImageDraw.Draw(im); K=INK; RED=(200,44,34); W=(255,250,232); Y=(255,214,90); WD=(104,66,38)
    def put(k,rows,bg,rim):
        x,y=(k%2)*1024,(k//2)*512; d.rectangle((x,y,x+1024,y+512),fill=rim); d.rectangle((x+22,y+22,x+1002,y+490),fill=bg); [d.ellipse((x+a-12,y+b-12,x+a+12,y+b+12),fill=(214,164,84)) for a in(50,974) for b in(50,462)]
        for t,s,yy,c in rows:
            f=font(s)
            while d.textsize(t,font=f)[0]>880: s-=4; f=font(s)
            w,h=d.textsize(t,font=f); d.text((x+512-w/2,y+yy-h/2),t,font=f,fill=c)
    put(0,[('LOCK IT.',170,140,W),('THEN LOCK IT AGAIN.',120,320,Y)],NAVY,(222,170,74)); put(1,[('KEYS: 99',170,150,K),('LABELS: 0',170,340,RED)],CR,WD)
    put(2,[('BACK IN 5 MINUTES',112,140,K),('LOST KEY',200,320,RED)],(255,252,240),(176,160,120)); put(3,[('THE LOCKOUT',150,130,Y),('CHIEF EXECUTIVE',92,272,W),('OF CLOSED DOORS',110,384,W)],(74,44,30),(224,166,62))
    put(4,[('DO NOT OPEN',140,130,W),('DO NOT CLOSE',140,270,W),('DO NOT ASK',110,400,Y)],(160,44,38),CR); put(5,[('SECRET CODE',110,110,K),('1 - 2 - 3',200,270,RED),("DON'T TELL",90,420,K)],(255,214,90),NAVY)
    put(6,[('OPEN HOUSE?',140,150,K),('NEVER.',190,330,RED)],CR,NAVY); put(7,[('LOST KEYS',130,130,W),('SEE: EVERY DRAWER',100,280,Y),('AND UNDER THE MAT',90,400,W)],(46,98,92),CR)
    im.resize((1024,1024),Image.LANCZOS).save(TEX+'vault_signs.png')
    im=Image.new('RGB',(512,256),CR); d=ImageDraw.Draw(im)                        # the labels over the key hooks: MISC., four times, in four hands
    for k,(t,s,c) in enumerate((('MISC.',78,K),('MISC.',66,RED),('misc.',84,(40,70,140)),('MISC!',74,K))): x,y=(k%2)*256,(k//2)*128; d.rectangle((x+4,y+4,x+251,y+123),outline=WD,width=7); f=font(s); w,h=d.textsize(t,font=f); d.text((x+128-w/2,y+58-h/2),t,font=f,fill=c)
    im.save(TEX+'vault_tags.png')
def chain(im,pts,r,k):
    """links, one flat and one on its side, all along a line"""
    P=cr([(x,y,0) for x,y in pts],200); d=0.0; last=P[0]; n=0; D=ImageDraw.Draw(im)
    for p in P[1:]:
        d+=math.hypot(p[0]-last[0],p[1]-last[1])
        if d>=r*1.55:
            a=math.atan2(p[1]-last[1],p[0]-last[0]); d=0; n+=1; u,v=math.cos(a),math.sin(a); f=lambda q,e:(p[0]+q*u-e*v,p[1]+q*v+e*u); L=r*1.25; W=r*(.8 if n%2 else .34)
            ov=lambda L,W:[f(L*math.cos(t),W*math.sin(t)) for t in(2*math.pi*i/20 for i in range(20))]
            D.polygon(ov(L+4*k,W+4*k),fill=INK); D.polygon(ov(L,W),fill=(226,172,76))
            if n%2: D.polygon(ov(L*.55,W*.45),fill=(70,44,26))
            D.line([f(-L*.5,-W*.7),f(L*.3,-W*.7)],fill=(255,236,170),width=max(1,int(3*k)))
        last=p
def lock(im,x,y,s):
    d=ImageDraw.Draw(im); d.ellipse((x-15*s,y-34*s,x+15*s,y+4*s),outline=INK,width=max(2,int(11*s))); d.ellipse((x-13*s,y-32*s,x+13*s,y+4*s),outline=(206,214,226),width=max(1,int(6*s)))
    for g,c in((4,INK),(0,(232,178,80))): d.rectangle((x-(22+g)*s,y-(10+g)*s,x+(22+g)*s,y+(26+g)*s),fill=c)
    d.rectangle((x-18*s,y-7*s,x+18*s,y-2*s),fill=(255,232,160)); d.ellipse((x-6*s,y+1*s,x+6*s,y+12*s),fill=INK); d.polygon([(x-3*s,y+9*s),(x+3*s,y+9*s),(x+6*s,y+21*s),(x-6*s,y+21*s)],fill=INK)
def suit():
    """the Lawbot suit in navy, with chains for suspenders and a padlock wherever there was a button. The front of a coat is at the two sides of its picture."""
    for part in('blazer','sleeve','leg'):
        src=Image.open(CLOTH+'law_%s.png'%part).convert('RGB'); lum=src.convert('L'); im=Image.merge('RGB',(lum.point(lambda q:min(255,int(q*.66+2))),lum.point(lambda q:min(255,int(q*.80+4))),lum.point(lambda q:min(255,int(q*1.40+16)))))
        h,s,v=src.convert('HSV').split(); pale=ImageChops.multiply(s.point(lambda q:255 if q<70 else 0),v.point(lambda q:255 if q>150 else 0)).filter(ImageFilter.GaussianBlur(1)); im=Image.composite(src,im,pale)
        if part=='blazer':
            w,h=im.size; k=w/1024.0
            for s in(0,1):
                X=lambda x:(x if s==0 else 1024-x)*k
                chain(im,[(X(150),0),(X(172),190*k),(X(150),400*k),(X(128),640*k)],21*k,k); lock(im,X(128),600*k,1.5*k)
                lock(im,X(290),430*k,1.5*k)
            for y in(210,350,490): lock(im,20*k,y*k,1.15*k); lock(im,(1024-20)*k,y*k,1.15*k)
        im.save(CLOTH+'lockout_%s.png'%part)
if __name__=='__main__': [f() for f in(face,boxes,floor,signs,suit)]
