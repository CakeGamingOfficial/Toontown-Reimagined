"""Paints the pictures of The Pressure Point: his face, his suit, the bricks of his boiler house and the signs on its walls.
python paint.py "<assets>"     Panda's Python will do. build.py uses what this writes."""
import sys,math,random,os
from PIL import Image,ImageDraw,ImageFilter,ImageChops,ImageFont
A=sys.argv[1]; TEX=A+'/cog_nation/tex/'; CLOTH=A+'/cogs/cloth/'; R=random.Random(11); INK=(24,18,20)
IRON,IDK,ILT=(150,158,172),(84,90,106),(206,213,224)
font=lambda s:ImageFont.truetype(A+'/toons/fonts/LilitaOne-Regular.ttf',s)
def cr(pts,n=40):
    o=[]; q=[pts[0]]+list(pts)+[pts[-1]]
    for i in range(1,len(q)-2):
        for k in range(n):
            t=k/float(n); o.append(tuple(.5*((2*q[i][j])+(-q[i-1][j]+q[i+1][j])*t+(2*q[i-1][j]-5*q[i][j]+4*q[i+1][j]-q[i+2][j])*t*t+(-q[i-1][j]+3*q[i][j]-3*q[i+1][j]+q[i+2][j])*t**3) for j in range(len(q[i]))))
    return o+[tuple(pts[-1])]
def brush(im,pts,col=INK):
    d=ImageDraw.Draw(im)
    for x,y,w in cr(pts,70): r=w/2.0; d.ellipse((x-r,y-r,x+r,y+r),fill=col)
def soft(im,f,col,blur,a=1.0):
    m=Image.new('L',im.size,0); f(ImageDraw.Draw(m)); m=m.filter(ImageFilter.GaussianBlur(blur)).point(lambda v:int(v*a)); im.paste(Image.new('RGB',im.size,col),(0,0),m)
def grain(im,k=.3,s=3,amp=30):
    w,h=im.size; n=Image.effect_noise((w//s,h//s),amp).resize((w,h),Image.BICUBIC).filter(ImageFilter.GaussianBlur(1)); return Image.blend(im,ImageChops.overlay(im,Image.merge('RGB',(n,)*3)),k)
def rivet(im,x,y,r,c=(214,164,84)):
    soft(im,lambda d:d.ellipse((x-r*1.5,y-r*1.2,x+r*1.5,y+r*1.9),fill=255),(40,40,52),r*.5,.8); d=ImageDraw.Draw(im); d.ellipse((x-r,y-r,x+r,y+r),fill=tuple(int(v*.5) for v in c)); d.ellipse((x-r*.88,y-r*.95,x+r*.88,y+r*.75),fill=c); d.ellipse((x-r*.5,y-r*.65,x+r*.1,y-r*.1),fill=(255,240,200))
def face():
    """the front of the drum: 1000 wide and 1000 high, with room for the furnace door from 560 down"""
    im=Image.new('RGB',(1000,1000),IRON); g=Image.linear_gradient('L').resize((1000,1000)); im=Image.composite(Image.new('RGB',im.size,IDK),im,g.point(lambda v:int(v*.55))); im=Image.composite(Image.new('RGB',im.size,ILT),im,g.point(lambda v:int(max(0,150-v)*.7)))
    soft(im,lambda d:[d.rectangle((0,0,60,1000),fill=255),d.rectangle((940,0,1000,1000),fill=255)],IDK,50,.8); im=grain(im)
    for y in(46,): soft(im,lambda d:d.line((0,y+34,1000,y+34),fill=255,width=16),IDK,8,.9); ImageDraw.Draw(im).line((0,y+30,1000,y+30),fill=(62,66,80),width=7); [rivet(im,40+i*102.5,y-10,17) for i in range(10)]
    for s in(-1,1):
        X=lambda v:500+s*v
        soft(im,lambda d:d.ellipse((min(X(40),X(330)),190,max(X(40),X(330)),440),fill=255),(70,72,92),30,.95)
        soft(im,lambda d:d.ellipse((min(X(190),X(400)),430,max(X(190),X(400)),560),fill=255),ILT,26,.9)
        # a squinting eye, the color of a lit stove
        E=[(X(60),330),(X(120),296),(X(215),270),(X(292),236),(X(300),300),(X(262),366),(X(170),388),(X(92),368)]; d=ImageDraw.Draw(im); d.polygon([p[:2] for p in cr(E,20)],fill=(255,226,140))
        m=Image.new('L',im.size,0); ImageDraw.Draw(m).polygon([p[:2] for p in cr(E,20)],fill=255); t=im.copy(); soft(t,lambda d:d.line([(X(40),318),(X(160),280),(X(310),226)],fill=255,width=60),(214,112,40),16,.95); im.paste(t,(0,0),m)
        d=ImageDraw.Draw(im); a=X(164); d.ellipse((a-34,296,a+34,372),fill=INK); d.ellipse((a-20,310,a-2,330),fill=(255,250,230))
        brush(im,[(X(44),336,10),(X(100),378,20),(X(180),396,22),(X(268),370,18),(X(312),292,6)]); brush(im,[(X(96),424,4),(X(180),440,14),(X(280),408,5)],(56,54,70))
        brush(im,[(X(34),330,34),(X(110),282,60),(X(220),226,56),(X(330),170,30),(X(372),132,5)]); brush(im,[(X(60),300,5),(X(160),240,10),(X(280),182,4)],(92,92,108))
        brush(im,[(X(26),262,6),(X(36),206,16),(X(22),150,4)],(56,54,70)); brush(im,[(X(330),470,5),(X(392),560,20),(X(404),700,5)],(66,66,84))
    im.resize((640,640),Image.LANCZOS).save(TEX+'steam_face.png')
def iron():
    im=Image.new('RGB',(512,512),(172,178,190)); im=grain(im,.5,4,40)
    for x in(0,256):
        soft(im,lambda d:d.line((x+6,0,x+6,512),fill=255,width=14),IDK,6,.9); ImageDraw.Draw(im).line((x+3,0,x+3,512),fill=(70,74,88),width=5); soft(im,lambda d:d.line((x+16,0,x+16,512),fill=255,width=6),(226,231,238),3,.7)
        for y in range(32,512,64): rivet(im,x+36,y,11,(178,184,196)); rivet(im,x+226,y,11,(178,184,196))
    for _ in range(14): x,y,l=R.randrange(512),R.randrange(512),R.randrange(40,130); soft(im,lambda d:d.line((x,y,x,y+l),fill=255,width=R.randrange(8,22)),(176,104,58),8,.5)
    im.save(TEX+'steam_iron.png')
def brick():
    im=Image.new('RGB',(512,512),(96,66,60)); d=ImageDraw.Draw(im)
    for r in range(8):
        for c in range(-1,5):
            x=c*128+(64 if r%2 else 0); y=r*64; k=(r*7+(c%4)*13)%11; b=(168+k*4,92+k*2,72+k); d=ImageDraw.Draw(im); d.rounded_rectangle((x+5,y+5,x+122,y+58),10,fill=tuple(int(v*.72) for v in b)) if hasattr(d,'rounded_rectangle') else d.rectangle((x+5,y+5,x+122,y+58),fill=tuple(int(v*.72) for v in b)); d.rectangle((x+8,y+7,x+118,y+50),fill=b); d.rectangle((x+12,y+9,x+112,y+14),fill=tuple(min(255,int(v*1.18)) for v in b))
    im=grain(im.filter(ImageFilter.GaussianBlur(1.6)),.45,4,36); im.save(TEX+'steam_brick.png')
def dial():
    """the face of every gauge here: 0 on the left, 10 on the right, and red from 8 up. The needle turns from -120 to 120 degrees."""
    im=Image.new('RGB',(1024,1024),(252,243,218)); soft(im,lambda d:d.ellipse((30,30,994,994),outline=255,width=60),(196,160,104),34,.9); d=ImageDraw.Draw(im)
    for a,b,c in((0,4,(104,186,92)),(4,8,(244,190,58)),(8,10,(220,58,44))): d.pieslice((96,96,928,928),-210+a*24,-210+b*24,fill=c)
    d.ellipse((176,176,848,848),fill=(252,243,218)); f=font(118)
    for i in range(11):
        t=math.radians(-120+i*24); s,c=math.sin(t),-math.cos(t); d.line((512+s*300,512+c*300,512+s*416,512+c*416),fill=INK,width=16 if i%2==0 else 9)
        if i%2==0: w=str(i); tw,th=d.textsize(w,font=f); d.text((512+s*232-tw/2,512+c*232-th/2-10),w,font=f,fill=(190,36,30) if i>=8 else INK)
    f=font(64); w='PRESSURE'; tw,th=d.textsize(w,font=f); d.text((512-tw/2,700),w,font=f,fill=INK); im.resize((512,512),Image.LANCZOS).save(TEX+'steam_dial.png')
def signs():
    """four signs on one sheet, each 1024 by 512"""
    im=Image.new('RGB',(2048,1024),(252,243,218)); d=ImageDraw.Draw(im)
    def put(ix,iy,rows,bg,rim):
        x,y=ix*1024,iy*512; d.rectangle((x,y,x+1024,y+512),fill=rim); d.rectangle((x+22,y+22,x+1002,y+490),fill=bg); [d.ellipse((x+a-12,y+b-12,x+a+12,y+b+12),fill=(120,96,60)) for a in(50,974) for b in(50,462)]
        for t,s,yy,c in rows:
            f=font(s)
            while d.textsize(t,font=f)[0]>880: s-=4; f=font(s)
            w,h=d.textsize(t,font=f); d.text((x+512-w/2,y+yy-h/2),t,font=f,fill=c)
    K=INK; RED=(200,44,34); W=(255,248,226)
    put(0,0,[('DAYS SINCE',104,92,K),('LAST EXPLOSION',118,196,K)],(252,243,218),(196,52,40)); d.rectangle((412,262,612,472),fill=INK); f=font(210); w,h=d.textsize('0',font=f); d.text((512-w/2,362-h/2-24),'0',font=f,fill=(255,92,60))
    put(1,0,[('IN CASE OF FIRE',112,120,W),('LOOK BUSY',190,300,(255,214,90))],(178,40,34),(250,236,204))
    put(0,1,[('DO NOT LAUGH',132,130,K),('IT LETS THE HEAT OUT',104,262,K),('- The Management',78,392,RED)],(246,196,64),(40,40,50))
    put(1,1,[('BOILER ROOM',150,130,W),('NO COLD WATER',120,270,W),('NO COLD DRINKS. NO COLD FEET.',72,392,(255,214,90))],(46,98,92),(226,168,84)); im.save(TEX+'steam_signs.png')
def suit():
    """the Cashbot suit, cooked: the same green cloth gone mossy, copper where the gold was, and soot that came down his collar"""
    for part,new in(('blazer','blazer'),('sleeve','sleeve'),('leg','leg')):
        im=Image.open(CLOTH+'night_auditor_%s.png'%part).convert('RGB') if part!='sleeve' else Image.open(CLOTH+'cash_sleeve.png').convert('RGB')
        if part=='sleeve': im=im.point(lambda v:min(255,int(v*2.0+6)))
        h,s,v=im.convert('HSV').split(); gold=h.point(lambda q:255 if 24<=q<=52 else 0); bright=v.point(lambda q:255 if q>120 else 0); m=ImageChops.multiply(gold,bright)
        r,g,b=im.split(); base=Image.merge('RGB',(r.point(lambda q:min(255,int(q*1.18+4))),g.point(lambda q:int(q*.86)),b.point(lambda q:int(q*.70)))); cop=Image.merge('RGB',(r.point(lambda q:min(255,int(q*1.04))),g.point(lambda q:int(q*.66)),b.point(lambda q:int(q*.62))))
        im=Image.composite(cop,base,m.filter(ImageFilter.GaussianBlur(1)))
        if part!='blazer': soft(im,lambda d:d.rectangle((0,940,1024,1024),fill=255),(30,26,26),60,.7)
        else: soft(im,lambda d:d.rectangle((0,0,1024,110),fill=255),(28,24,24),60,.75)
        for _ in range(9): x,y,q=R.randrange(60,960),R.randrange(120,900),R.randrange(30,80); soft(im,lambda d:d.ellipse((x-q,y-q,x+q,y+q),fill=255),(34,28,26),26,.42)
        im.save(CLOTH+'pressure_point_%s.png'%new)
for f in(face,iron,brick,dial,signs,suit): f()
