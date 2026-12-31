# the Resistance Ranger uniform, our own drawing: shirts, sleeves, shorts and skirts for each HQ, and Lord Lowden Clear's coat
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import math,os
O='assets/resistance/uniform/'; os.makedirs(O,exist_ok=True); N=1024; C='assets/toons/clothes/catalog/'
GOLD,CREAM,INK,TAN,BR=(255,200,50),(255,244,214),(48,36,34),(206,164,102),(122,76,42)
def shade(im,src,lift=.45,roll=0):
    s=Image.open(C+src).convert('L').resize((N,N),Image.BICUBIC).filter(ImageFilter.GaussianBlur(18)); s=s.point(lambda v:int(255*(lift+(1-lift)*v/255))); return ImageChops.multiply(im,Image.merge('RGB',(s,s,s)))
def roll(im,f): return ImageChops.offset(im,int(N*f),0)
def star(d,x,y,r,c,o=INK,w=6):
    P=[(x+(r if k%2==0 else r*.46)*math.sin(math.pi*k/5),y-(r if k%2==0 else r*.46)*math.cos(math.pi*k/5)) for k in range(10)]; d.polygon(P,fill=c); d.line(P+P[:2],fill=o,width=w,joint='curve')
def badge(d,x,y,r,blue=(47,111,192)):
    d.ellipse((x-r,y-r,x+r,y+r),fill=CREAM,outline=INK,width=7); q=r*.84; d.ellipse((x-q,y-q,x+q,y+q),fill=blue); star(d,x,y-r*.04,r*.8,GOLD,w=5)
    p=r*.36; d.pieslice((x-p,y-p*.75,x+p,y+p*1.05),180,360,fill=CREAM,outline=INK,width=4); d.polygon([(x-p,y+p*.15),(x+p,y+p*.15),(x+p*.7,y+p*.62),(x-p*.7,y+p*.62)],fill=(201,140,74)); d.line([(x-p,y+p*.15),(x+p,y+p*.15),(x+p*.7,y+p*.62),(x-p*.7,y+p*.62),(x-p,y+p*.15)],fill=INK,width=4); d.ellipse((x-p*.2,y-p*.98,x+p*.2,y-p*.55),fill=(230,60,50))
def stitch(d,P,c,w=5,s=16):
    for a,b in zip(P,P[1:]):
        L=math.hypot(b[0]-a[0],b[1]-a[1]); n=max(1,int(L/(2*s)))
        for i in range(n): t,u=i/n,(i+.55)/n; d.line([(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t),(a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u)],fill=c,width=w)
def dk(c,k): return tuple(int(max(0,min(255,v*k))) for v in c)
def pocket(d,x,y,w,h,c):
    d.rounded_rectangle((x,y,x+w,y+h),14,fill=dk(c,1.1),outline=INK,width=7) if hasattr(d,'rounded_rectangle') else d.rectangle((x,y,x+w,y+h),fill=dk(c,1.1),outline=INK,width=7); d.polygon([(x-6,y),(x+w+6,y),(x+w+6,y+h*.28),(x+w/2,y+h*.46),(x-6,y+h*.28)],fill=dk(c,.86)); d.line([(x-6,y),(x+w+6,y),(x+w+6,y+h*.28),(x+w/2,y+h*.46),(x-6,y+h*.28),(x-6,y)],fill=INK,width=6); d.ellipse((x+w/2-11,y+h*.22,x+w/2+11,y+h*.22+22),fill=GOLD,outline=INK,width=4)
def shirt(name,c,scarf,lead,apron=False):
    im=Image.new('RGB',(N,N),c); d=ImageDraw.Draw(im); M=N//2     # the front is drawn in the middle
    trim=GOLD if lead else dk(c,.66)
    d.line([(M,250),(M,N)],fill=dk(c,.6),width=8); stitch(d,[(M+22,300),(M+22,N)],dk(c,1.35),4); [d.ellipse((M-13,y-13,M+13,y+13),fill=GOLD,outline=INK,width=4) for y in(520,680,840)]
    pocket(d,M-212,520,140,190,c); pocket(d,M+72,520,140,190,c); badge(d,M+142,410,78)
    if lead: star(d,M-175,420,38,GOLD); star(d,M-100,420,38,GOLD)
    else: d.rectangle((M-205,400,M-80,446),fill=CREAM,outline=INK,width=6); d.line([(M-188,423),(M-98,423)],fill=(120,100,90),width=7)
    # the yoke and the back's big badge
    for x in(0,N): d.arc((x-330,90,x+330,420),20,160,fill=dk(c,.62),width=7); badge(d,x,640,150)
    d.rectangle((0,N-70,N,N),fill=trim); d.line([(0,N-72),(N,N-72)],fill=INK,width=6)
    if apron:
        A=[(M-120,250),(M+120,250),(M+150,560),(M+330,640),(M+330,N),(M-330,N),(M-330,640),(M-150,560)]; d.polygon(A,fill=CREAM); d.line(A+[A[0]],fill=INK,width=8); [d.line([(x,650),(x,N)],fill=scarf,width=22) for x in range(M-280,M+300,80)]; [d.line([(x,300),(x,650)],fill=scarf,width=22) for x in(M-80,M,M+80)]; badge(d,M,600,130)
    # the neckerchief
    d.polygon([(0,0),(N,0),(N,190),(M+230,205),(M+40,350),(M-40,350),(M-230,205),(0,190)],fill=scarf); d.line([(0,190),(M-230,205),(M-40,350)],fill=INK,width=8); d.line([(M+40,350),(M+230,205),(N,190)],fill=INK,width=8); [d.ellipse((x-13,y-13,x+13,y+13),fill=CREAM) for x in range(40,N,96) for y in((62,134) if (x//96)%2 else(98,))]
    for k in(-1,1): P=[(M,330),(M+k*34,330),(M+k*112,520),(M+k*50,500),(M+k*8,540)]; d.polygon(P,fill=dk(scarf,.92)); d.line(P+[P[0]],fill=INK,width=7)
    d.ellipse((M-46,296,M+46,384),fill=dk(scarf,1.12),outline=INK,width=8)
    shade(roll(im,.42),'desat_shirt_1.png').resize((256,256),Image.LANCZOS).save(O+name+'_shirt.png')
    s=Image.new('RGB',(N,N),c); d=ImageDraw.Draw(s); d.rectangle((0,820,N,N),fill=GOLD if lead else dk(c,.7)); d.line([(0,818),(N,818)],fill=INK,width=16); [ (d.polygon([(330+0,560-k*120),(560,440-k*120),(790,560-k*120),(790,620-k*120),(560,500-k*120),(330,620-k*120)],fill=GOLD if lead else scarf)) for k in range(2 if lead else 1)]
    shade(s,'desat_sleeve_1.png').resize((128,128),Image.LANCZOS).save(O+name+'_sleeve.png')
def bottoms(name,c,belt,lead=False,apron=None):
    im=Image.new('RGB',(N,N),c); d=ImageDraw.Draw(im); F=530
    for x in(290,620): pocket(d,x,500,120,310,c)
    d.line([(F,130),(F,420)],fill=dk(c,.6),width=8); d.rectangle((0,N-60,N,N),fill=dk(c,.72)); d.line([(0,N-62),(N,N-62)],fill=INK,width=6)
    d.rectangle((0,0,820,125),fill=belt); d.line([(0,126),(820,126)],fill=INK,width=8); [d.rectangle((x,0,x+26,140),fill=dk(c,.9),outline=INK,width=4) for x in(70,250,390,650,760)]
    d.rectangle((F-62,4,F+62,122),fill=GOLD,outline=INK,width=8); star(d,F,66,44,CREAM,w=5)
    if apron: d.rectangle((280,0,780,700),fill=CREAM,outline=INK,width=8); [d.rectangle((x,8,x+22,692),fill=apron) for x in range(310,770,72)]; d.rectangle((420,260,640,480),fill=CREAM,outline=INK,width=7); star(d,530,370,70,GOLD)
    shade(im,'desat_shorts_1.png',.5).resize((256,256),Image.LANCZOS).save(O+name+'_shorts.png')
    im=Image.new('RGB',(N,N),c); d=ImageDraw.Draw(im); [d.line([(x,150),(x,N)],fill=dk(c,.74),width=9) for x in range(0,N,128)]; M=N//2
    [pocket(d,M+k-65,300,130,220,c) for k in(-190,190)]; d.rectangle((0,N-90,N,N-50),fill=GOLD if lead else dk(c,.7)); d.rectangle((0,0,N,120),fill=belt); d.line([(0,122),(N,122)],fill=INK,width=8); d.rectangle((M-62,4,M+62,118),fill=GOLD,outline=INK,width=8); star(d,M,62,42,CREAM,w=5)
    if apron: d.rectangle((M-250,0,M+250,760),fill=CREAM,outline=INK,width=8); [d.rectangle((x,8,x+22,752),fill=apron) for x in range(M-222,M+240,72)]; d.rectangle((M-110,280,M+110,500),fill=CREAM,outline=INK,width=7); star(d,M,390,70,GOLD)
    shade(roll(im,.5).rotate(180),'desat_skirt_1.png',.55).resize((256,256),Image.LANCZOS).save(O+name+'_skirt.png')
GREEN,LEAD=(74,158,92),(58,104,196)
for n,s in dict(sell=(226,62,70),cash=(255,190,40),law=(92,178,240),boss=(245,136,46),proto=(166,104,214)).items(): shirt(n,GREEN,s,0); shirt(n+'L',LEAD,s,1)
for n,s in dict(sell=(226,62,70),cash=(255,190,40),law=(92,178,240),boss=(245,136,46),proto=(166,104,214)).items(): shirt(n+'C',GREEN,s,0,True); bottoms(n+'C',(222,184,124),BR,False,s)
bottoms('khaki',(222,184,124),BR); bottoms('navy',(66,78,140),BR,True)
# Lord Lowden Clear's coat
c=(178,44,56); im=Image.new('RGB',(N,N),c); d=ImageDraw.Draw(im); M=N//2
d.polygon([(M-90,0),(M+90,0),(M+60,N),(M-60,N)],fill=CREAM); [d.line([(M-70,y),(M+70,y+18)],fill=(214,196,160),width=9) for y in(230,330,430)]
for k in(-1,1): d.polygon([(M+k*70,60),(M+k*230,40),(M+k*250,300),(M+k*95,560)],fill=LEAD); d.line([(M+k*70,60),(M+k*95,560),(M+k*250,300),(M+k*230,40)],fill=GOLD,width=20); [(d.ellipse((M+k*130-19,y-19,M+k*130+19,y+19),fill=GOLD,outline=INK,width=5),d.line([(M+k*60,y),(M+k*190,y)],fill=GOLD,width=14)) for y in(640,740,840)]
d.polygon([(M-300,150),(M-210,110),(M+300,820),(M+300,960)],fill=LEAD); d.line([(M-300,150),(M+300,960)],fill=GOLD,width=14); d.line([(M-210,110),(M+300,820)],fill=GOLD,width=14)
badge(d,M+150,430,80); star(d,M-190,560,46,GOLD); star(d,M-250,680,40,GOLD); [d.polygon([(M-60,80),(M,130),(M+60,80),(M+80,230),(M,170),(M-80,230)],fill=(250,250,250),outline=INK)]
for x in(0,N): badge(d,x,600,150)
d.rectangle((0,0,N,70),fill=GOLD); d.rectangle((0,N-60,N,N),fill=GOLD); d.line([(0,N-62),(N,N-62)],fill=INK,width=6)
shade(roll(im,.42),'desat_shirt_1.png').resize((256,256),Image.LANCZOS).save(O+'clear_shirt.png')
s=Image.new('RGB',(N,N),c); d=ImageDraw.Draw(s); d.rectangle((0,0,N,190),fill=GOLD); [d.line([(x,190),(x,270)],fill=GOLD,width=26) for x in range(20,N,52)]; d.rectangle((0,790,N,N),fill=LEAD); d.rectangle((0,770,N,820),fill=GOLD); shade(s,'desat_sleeve_1.png').resize((128,128),Image.LANCZOS).save(O+'clear_sleeve.png')
