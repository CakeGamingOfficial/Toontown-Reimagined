"""Paints the pictures of The Clean Sweep: his polished face, his suit with the apron, the tiles and the shiny floor of his depot and the signs on its walls.
python paint.py "<assets>"     Panda's Python will do. build.py uses what this writes."""
import sys,math,random,os
from PIL import Image,ImageDraw,ImageFilter,ImageChops,ImageFont
H=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pressure_point','paint.py'); SRC=open(H,encoding='utf-8').read(); exec(SRC[:SRC.index('def face():')])      # the same brushes
CHROME,CDK,CLT=(176,190,206),(92,106,130),(236,243,250); CREAM=(250,242,218); BROWN=(122,76,42)
def metal(w,h):
    """polished: bright bands that run up and down, and nothing on it at all"""
    im=Image.new('RGB',(w,h),CHROME)
    for x,q,c,a in((.10,.10,CDK,.9),(.90,.10,CDK,.9),(.30,.07,CLT,.95),(.66,.035,CLT,.7),(.48,.06,CDK,.22)): soft(im,lambda d:d.rectangle((int((x-q)*w),-60,int((x+q)*w),h+60),fill=255),c,w*.035,a)
    return im
def face():
    """1000 wide and 1400 high. His mustache is made of bristles, so there is only skin where it goes"""
    im=metal(1000,1400); soft(im,lambda d:d.rectangle((0,1290,1000,1400),fill=255),CDK,60,.7); soft(im,lambda d:d.rectangle((0,0,1000,90),fill=255),CDK,50,.8); im=grain(im,.12)
    for s in(-1,1):
        X=lambda v:500+s*v; el=lambda d,a,b,y0,y1,f:d.ellipse((min(X(a),X(b)),y0,max(X(a),X(b)),y1),fill=f)
        soft(im,lambda d:el(d,50,330,360,660,255),(72,84,112),34,.9); soft(im,lambda d:el(d,170,400,690,880,255),CLT,30,.85)
        # half shut, and looking down at your shoes
        E=[(X(66),560),(X(110),486),(X(196),460),(X(284),470),(X(318),520),(X(276),596),(X(180),626),(X(100),606)]; d=ImageDraw.Draw(im); P=[p[:2] for p in cr(E,20)]; d.polygon(P,fill=(252,250,240)); m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon(P,fill=255); t=im.copy(); soft(t,lambda d:d.rectangle((0,430,1000,508),fill=255),(150,140,150),16,.9); d=ImageDraw.Draw(t); a=X(168); d.ellipse((a-52,520,a+52,640),fill=(70,128,112)); d.ellipse((a-28,546,a+28,616),fill=INK); d.ellipse((a-34,538,a-8,564),fill=(255,255,255)); im.paste(t,(0,0),m)
        # the lid
        d=ImageDraw.Draw(im); d.polygon([p[:2] for p in cr([(X(54),548),(X(100),470),(X(196),436),(X(296),446),(X(334),516),(X(250),530),(X(150),528)],20)],fill=(140,152,172)); brush(im,[(X(50),552,10),(X(140),528,20),(X(250),530,20),(X(338),516,8)]); brush(im,[(X(96),606,5),(X(180),634,15),(X(282),602,6)]); brush(im,[(X(60),470,6),(X(190),424,12),(X(322),446,4)],(70,80,104)); brush(im,[(X(110),668,4),(X(196),690,13),(X(296),654,5)],(84,94,120))
        # brows like two scrub brushes
        for k in range(15):
            u=k/14.0; x=44+u*310; y=404-math.sin(u*2.2)*66-u*6; l=62-abs(u-.45)*40; brush(im,[(X(x),y+14,15),(X(x+10),y-l*.5,15),(X(x+26),y-l,7)],(66,40,24)); brush(im,[(X(x+3),y+6,5),(X(x+14),y-l*.6,5)],(150,98,54))
        brush(im,[(X(36),416,18),(X(150),350,24),(X(270),336,22),(X(366),380,10)],(48,30,20))
        brush(im,[(X(28),470,5),(X(42),410,14),(X(26),330,4)],(70,80,104)); brush(im,[(X(350),760,5),(X(412),880,18),(X(398),1060,5)],(84,94,120))
    brush(im,[(360,1196,7),(440,1168,18),(560,1168,18),(640,1196,7)]); brush(im,[(430,1240,4),(500,1256,13),(570,1240,4)],(84,94,120))
    # a sparkle, because he polishes it
    for x,y,r in((770,210,86),(858,120,38)): d=ImageDraw.Draw(im); d.polygon([(x,y-r),(x+r*.16,y-r*.16),(x+r,y),(x+r*.16,y+r*.16),(x,y+r),(x-r*.16,y+r*.16),(x-r,y),(x-r*.16,y-r*.16)],fill=(255,255,255))
    im.resize((640,896),Image.LANCZOS).save(TEX+'sweep_face.png'); grain(metal(512,512),.1).save(TEX+'sweep_chrome.png')
def tile():
    """four by four, and every one of them has been polished"""
    im=Image.new('RGB',(512,512),(168,182,176)); d=ImageDraw.Draw(im)
    for r in range(4):
        for c in range(4):
            x,y=c*128,r*128; k=((r*5+c*3)%7)-3; b=(226+k*2,236+k*2,224+k*2); d.rectangle((x+5,y+5,x+122,y+122),fill=tuple(v-34 for v in b)); d.rectangle((x+5,y+5,x+118,y+118),fill=b); d.rectangle((x+9,y+9,x+114,y+15),fill=(255,255,250)); d.rectangle((x+9,y+9,x+15,y+114),fill=(248,252,246)); d.polygon([(x+66,y+20),(x+88,y+20),(x+28,y+92),(x+20,y+78)],fill=(246,251,246))
    im=grain(im.filter(ImageFilter.GaussianBlur(1.1)),.16,4,26); im.save(TEX+'sweep_tile.png')
def floor():
    """two colors, and a shine right across it"""
    im=Image.new('RGB',(1024,1024)); d=ImageDraw.Draw(im)
    for r in range(2):
        for c in range(2):
            x,y=c*512,r*512; b=(244,234,206) if (r+c)%2==0 else (74,142,134); d.rectangle((x,y,x+512,y+512),fill=tuple(int(v*.74) for v in b)); d.rectangle((x+5,y+5,x+506,y+506),fill=b)
            t=im.crop((x,y,x+512,y+512)); L=(255,253,240) if (r+c)%2==0 else (148,206,196); soft(t,lambda q:[q.polygon([(70+e,512),(150+e,512),(430+e,0),(350+e,0)],fill=255) for e in(0,)]+[q.polygon([(190,512),(214,512),(494,0),(470,0)],fill=255)],L,7,.75); soft(t,lambda q:q.rectangle((0,0,512,16),fill=255),L,7,.7); im.paste(t,(x,y))
    grain(im,.12,4,26).resize((512,512),Image.LANCZOS).save(TEX+'sweep_floor.png')
def signs():
    """eight on one sheet, two across and four down, each 1024 by 512"""
    im=Image.new('RGB',(2048,2048),CREAM); d=ImageDraw.Draw(im); K=INK; RED=(200,44,34); W=(255,250,232); Y=(255,214,90)
    def put(k,rows,bg,rim):
        x,y=(k%2)*1024,(k//2)*512; d.rectangle((x,y,x+1024,y+512),fill=rim); d.rectangle((x+22,y+22,x+1002,y+490),fill=bg); [d.ellipse((x+a-12,y+b-12,x+a+12,y+b+12),fill=(150,160,172)) for a in(50,974) for b in(50,462)]
        for t,s,yy,c in rows:
            f=font(s)
            while d.textsize(t,font=f)[0]>880: s-=4; f=font(s)
            w,h=d.textsize(t,font=f); d.text((x+512-w/2,y+yy-h/2),t,font=f,fill=c)
    put(0,[('DAYS SINCE',104,92,K),('LAST FOOTPRINT',118,196,K)],CREAM,(122,76,42)); d.rectangle((412,262,612,472),fill=INK); f=font(210); w,h=d.textsize('0',font=f); d.text((512-w/2,362-h/2-24),'0',font=f,fill=(255,92,60))
    put(1,[('WIPE YOUR FEET',124,130,W),('THEN LEAVE',180,300,Y)],(46,98,92),CREAM)
    put(2,[('WET',250,160,K),('FLOOR',190,350,RED)],(255,206,56),(255,206,56))
    put(3,[('NO CRUMBS. NO DUST.',104,110,W),('NO TOONS.',170,246,Y),('- Executive Vice President of Floors',62,396,W)],(150,42,36),CREAM)
    put(4,[('MISSING',180,120,RED),('BROOM 41',150,272,K),('REWARD: NONE',76,404,K)],(255,252,240),(122,76,42))
    put(5,[('SPOTLESS',190,170,W),('SOAP FLAKES',110,330,Y),('ONE SIZE FITS FLOOR',60,430,W)],(64,118,186),(255,214,90))
    put(6,[('3:00  SWEEP.',104,110,K),('3:05  SWEEP AGAIN.',104,230,K),('3:10  LOOK FOR BROOM 41.',104,350,RED)],(255,252,240),(176,160,120))
    put(7,[('THE CLEAN SWEEP',130,130,Y),('EXECUTIVE VICE PRESIDENT',88,272,W),('OF FLOORS',110,388,W)],(104,62,34),(224,166,62)); im.resize((1024,1024),Image.LANCZOS).save(TEX+'sweep_signs.png')
def numbers():
    """brass plates for the hooks, 34 to 49, four by four"""
    im=Image.new('RGB',(512,512),(224,166,62)); d=ImageDraw.Draw(im); f=font(84)
    for k in range(16):
        x,y=(k%4)*128,(k//4)*128; d.rectangle((x+4,y+4,x+123,y+123),fill=(150,98,30)); d.rectangle((x+8,y+8,x+119,y+119),fill=(240,188,84) if k!=7 else (222,70,52)); t=str(34+k); w,h=d.textsize(t,font=f); d.text((x+64-w/2,y+56-h/2),t,font=f,fill=INK if k!=7 else (255,246,220))
    im.save(TEX+'sweep_numbers.png')
def dust():
    im=Image.new('RGB',(512,512),(150,144,138)); im=grain(im,.5,10,60)
    for _ in range(170):
        x,y=R.randrange(512),R.randrange(512); a=R.random()*6.3; l=R.randrange(18,60); c=R.choice([(110,104,102),(188,182,172),(128,122,118),(206,200,188)]); brush(im,[(x,y,2),(x+l*.5*math.cos(a),y+l*.5*math.sin(a),5),(x+l*math.cos(a+.7),y+l*math.sin(a+.7),1)],c)
    im.filter(ImageFilter.GaussianBlur(1)).save(TEX+'sweep_dust.png')
def suit():
    """the Bossbot suit, pressed and brushed, and a cook's apron that has never met a stain. The front of a coat is at the two sides of its picture."""
    for part in('blazer','sleeve','leg'):
        im=Image.open(CLOTH+'boss_%s.png'%part).convert('RGB'); r,g,b=im.split(); lum=im.convert('L')
        im=Image.merge('RGB',(lum.point(lambda q:min(255,int(q*2.15+10))),lum.point(lambda q:min(255,int(q*1.42+4))),lum.point(lambda q:min(255,int(q*.86+2)))))
        h,s,v=Image.open(CLOTH+'boss_%s.png'%part).convert('RGB').convert('HSV').split(); pale=ImageChops.multiply(s.point(lambda q:255 if q<105 else 0),v.point(lambda q:255 if q>105 else 0)).filter(ImageFilter.GaussianBlur(1)); im=Image.composite(Image.merge('RGB',(lum.point(lambda q:min(255,int(q*1.16))),lum.point(lambda q:min(255,int(q*1.14))),lum.point(lambda q:min(255,int(q*1.02))))),im,pale)
        if part=='blazer':
            w,h=im.size; k=w/1024.0; L=lambda *q:[(x*k,y*k) for x,y in q]
            for s in(0,1):
                X=lambda x:x if s==0 else 1024-x; A=L((X(0),0),(X(262),0),(X(262),440),(X(176),640),(X(0),640)); soft(im,lambda d:d.polygon([(x+(8 if s==0 else -8)*k,y+10*k) for x,y in A],fill=255),(36,20,12),9*k,.7); d=ImageDraw.Draw(im); d.polygon(A,fill=(248,240,216))
                soft(im,lambda d:[d.rectangle(L((min(X(x),X(x+16)),0),(max(X(x),X(x+16)),600)),fill=255) for x in(70,150)],(214,202,176),12*k,.9)
                for P,c,q in((A[1:4],INK,7),(L((X(244),0),(X(244),432),(X(166),622),(X(0),622)),(196,70,48),9)): ImageDraw.Draw(im).line(P,fill=c,width=int(q*k))
                # half of the big pocket, with a folded cloth in it
                ImageDraw.Draw(im).polygon(L((X(0),60),(X(150),60),(X(150),270),(X(0),270)),fill=(236,226,198)); ImageDraw.Draw(im).line(L((X(0),60),(X(150),60),(X(150),270),(X(0),270)),fill=INK,width=int(6*k)); ImageDraw.Draw(im).polygon(L((X(40),262),(X(128),262),(X(112),330),(X(70),312)),fill=(222,66,48) if s==0 else (80,160,150))
        im.save(CLOTH+'clean_sweep_%s.png'%part)
for f in(face,tile,floor,signs,numbers,dust,suit): f()
