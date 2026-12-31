# the five outfits that the Cog HQ tasklines pay: a shirt, a sleeve, shorts and a skirt for each, our own drawing.
# It also puts them in assets/catalog/issue.json, where only the wardrobe looks for them. Run it from the project folder.
from PIL import Image,ImageDraw,ImageFilter,ImageChops,ImageFont
import json,math,os,io
O='assets/toons/clothes/prizes/'; os.makedirs(O,exist_ok=True); N=1024; C='assets/toons/clothes/catalog/'; M=N//2
INK,CREAM,GOLD=(48,36,34),(255,246,222),(255,204,58)
FONT=lambda s: ImageFont.truetype('assets/toons/fonts/ImpressBT.ttf',s)
def dk(c,k): return tuple(int(max(0,min(255,v*k))) for v in c)
def shade(im,src,lift):
    s=Image.open(C+src).convert('L').resize((N,N),Image.BICUBIC).filter(ImageFilter.GaussianBlur(18)); s=s.point(lambda v:int(255*(lift+(1-lift)*v/255))); return ImageChops.multiply(im,Image.merge('RGB',(s,s,s)))
def poly(d,P,c,w=8): d.polygon(P,fill=c); d.line(P+P[:2],fill=INK,width=w,joint='curve')
def dot(d,x,y,r,c,w=7): d.ellipse((x-r,y-r,x+r,y+r),fill=c,outline=INK,width=w)
def gear(d,x,y,r,c,hole):
    P=[]
    for t in range(8):
        for a,q in((-.16,1),(.16,1),(.26,.76),(.52,.76)): g=(t+a)*math.pi/4; P.append((x+r*q*math.sin(g),y-r*q*math.cos(g)))
    poly(d,P,c,7); dot(d,x,y,r*.32,hole)
def words(d,x,y,t,s,c):
    f=FONT(s); w,h=d.textsize(t,font=f); d.text((x-w/2,y-h/2),t,font=f,fill=c)
def rect(d,x,y,w,h,c,o=7): d.rectangle((x-w/2,y-h/2,x+w/2,y+h/2),fill=c,outline=INK,width=o)
# front middle is x=M; the back is around x=0 and x=N
def sell(d):                                   # overalls over a yellow work shirt, with a gear on the bib
    B=(74,104,176); d.rectangle((0,0,N,N),fill=(255,198,60)); [d.line([(x,0),(x,N)],fill=(240,168,40),width=14) for x in range(0,N,96)]
    for x in(0,N): d.rectangle((x-330,560,x+330,N),fill=B); [d.polygon([(x+k*60,560),(x+k*110,560),(x+k*250,150),(x+k*190,150)],fill=B) for k in(-1,1)]
    d.rectangle((0,680,N,N),fill=B); d.line([(0,680),(M-240,680)],fill=INK,width=8); d.line([(M+240,680),(N,680)],fill=INK,width=8)
    poly(d,[(M-210,420),(M+210,420),(M+250,700),(M-250,700)],B); d.rectangle((M-246,690,M+246,N),fill=B)
    for k in(-1,1): poly(d,[(M+k*150,440),(M+k*205,440),(M+k*250,120),(M+k*190,120)],B); dot(d,M+k*176,450,26,GOLD)
    gear(d,M,590,105,(214,218,228),B); d.rectangle((0,N-60,N,N),fill=dk(B,.7))
def cash(d):                                   # a mint-green conductor's waistcoat over white, with coins for buttons
    G=(64,176,132); d.rectangle((0,0,N,N),fill=(250,252,246)); d.rectangle((0,250,N,N),fill=G)
    for x in(0,N): d.rectangle((x-360,130,x+360,N),fill=G); dot(d,x,520,130,GOLD); words(d,x,520,'HA',120,(170,104,10))
    [d.line([(x,130),(x,N)],fill=dk(G,.86),width=10) for x in range(28,N,64)]
    poly(d,[(M-190,60),(M+190,60),(M+20,560),(M-20,560)],(250,252,246)); d.line([(M,560),(M,N)],fill=INK,width=8)
    for y in(640,760,880): dot(d,M+44,y,34,GOLD)
    for k in(-1,1): poly(d,[(M,230),(M+k*120,170),(M+k*120,300)],(214,62,70)); rect(d,M+k*230,650,150,34,dk(G,.7))
    dot(d,M,235,34,(214,62,70)); d.line([(M+60,760),(M+150,830),(M+240,650)],fill=GOLD,width=14)
def law(d):                                    # a blue blazer with a very loud tie, and small print all over the lining
    B=(66,96,190); d.rectangle((0,0,N,N),fill=B); poly(d,[(M-170,40),(M+170,40),(M+30,640),(M-30,640)],(252,252,255))
    for k in(-1,1): poly(d,[(M+k*90,40),(M+k*260,90),(M+k*250,330),(M+k*190,350),(M+k*225,390),(M+k*20,690)],dk(B,1.28)); rect(d,M+k*235,720,160,30,dk(B,.7))
    poly(d,[(M-46,110),(M+46,110),(M+30,190),(M+70,540),(M,620),(M-70,540),(M-30,190)],(255,120,40)); [dot(d,M+x,y,17,(255,236,90),4) for x,y in((0,250),(-26,330),(28,390),(-20,460),(24,520),(0,150))]
    for y in(760,880): dot(d,M,y,28,GOLD)
    for x in(0,N):
        poly(d,[(x-150,330),(x+150,330),(x+150,760),(x-150,760)],CREAM); words(d,x,400,'JOKES',84,(200,40,40)); [d.line([(x-110,y),(x+(110 if y%80 else 30),y)],fill=(120,120,140),width=9) for y in range(480,720,40)]
    d.rectangle((0,N-50,N,N),fill=dk(B,.7))
def boss(d):                                   # argyle golf sweater
    A,Bc,Cc=(74,160,84),(255,226,120),(228,92,76); d.rectangle((0,0,N,N),fill=A); w,h=256,300
    for r in range(-1,5):
        for c in range(-1,6): x,y=c*w,180+r*h; d.polygon([(x,y-h/2),(x+w/2,y),(x,y+h/2),(x-w/2,y)],fill=Bc if (c+r)%2 else Cc)
    for c in range(-8,14):
        for s in(-1,1):
            for t in range(0,40,2): a=(c*w/2+s*t*w/40*2,t*h/20); b=(a[0]+s*w/20,a[1]+h/20); d.line([(a[0],a[1]+30),(b[0],b[1]+30)],fill=CREAM,width=7)
    poly(d,[(M-190,0),(M+190,0),(M,330)],(250,250,250)); [d.line([(M+k*210,0),(M,365)],fill=A,width=46) for k in(-1,1)]; [d.line([(M+k*236,0),(M,412)],fill=INK,width=8) for k in(-1,1)]
    d.rectangle((0,N-100,N,N),fill=dk(A,.8)); [d.line([(x,N-100),(x,N)],fill=dk(A,.6),width=8) for x in range(0,N,32)]; d.line([(0,N-100),(N,N-100)],fill=INK,width=8)
def proto(d):                                  # a lab coat that has had some accidents
    W=(246,248,252); d.rectangle((0,0,N,N),fill=W); poly(d,[(M-150,40),(M+150,40),(M+26,520),(M-26,520)],(150,98,206)); d.line([(M,520),(M,N)],fill=INK,width=8)
    for k in(-1,1): poly(d,[(M+k*90,30),(M+k*240,80),(M+k*235,330),(M+k*20,560)],(228,232,242))
    for y in(640,770,900): dot(d,M+40,y,26,(150,98,206))
    rect(d,M-190,600,170,170,(236,240,248)); [d.line([(M-250+i*40,540),(M-250+i*40,470)],fill=c,width=20) for i,c in enumerate(((230,60,60),(50,120,230),(60,180,80)))]
    for x,y,r,c in((M+200,760,70,(140,220,90)),(M+280,840,36,(140,220,90)),(M-180,850,54,(255,170,210)),(180,820,60,(255,214,80)),(860,700,48,(120,200,240))): d.ellipse((x-r,y-r,x+r,y+r),fill=c); [d.ellipse((x+r*1.2*math.cos(a)-r*.2,y+r*1.2*math.sin(a)-r*.2,x+r*1.2*math.cos(a)+r*.2,y+r*1.2*math.sin(a)+r*.2),fill=c) for a in(0.4,1.9,3.6,5)]
    for x in(0,N): poly(d,[(x-34,330),(x+34,330),(x+34,450),(x+130,640),(x-130,640),(x-34,450)],(206,232,250)); d.polygon([(x-84,560),(x+84,560),(x+120,632),(x-120,632)],fill=(140,220,90)); dot(d,x,380,14,(140,220,90),4)
    d.rectangle((0,N-40,N,N),fill=(214,220,232))
# name, what paints the front, sleeve colour, cuff, trousers, belt, stripe or check
SETS=[('factory','Factory',sell,(255,198,60),(74,104,176),(74,104,176),(56,80,142),None),('mint','Mint',cash,(250,252,246),(64,176,132),(44,92,84),(30,60,56),'line'),
 ('office','Office',law,(66,96,190),(252,252,255),(60,68,96),(38,42,62),'line'),('golf','Golf',boss,(74,160,84),(255,226,120),(236,214,160),(122,76,42),'check'),('lab','Lab',proto,(246,248,252),(150,98,206),(96,82,150),(62,52,104),None)]
rows=[]
for k,(slug,name,paint,sl,cuff,low,belt,kind) in enumerate(SETS):
    im=Image.new('RGB',(N,N)); d=ImageDraw.Draw(im); paint(d)
    shade(ImageChops.offset(im,int(N*.42),0),'desat_shirt_1.png',.45).resize((512,512),Image.LANCZOS).save(O+slug+'_shirt.png')
    im=Image.new('RGB',(N,N),sl); d=ImageDraw.Draw(im)
    if slug=='golf':
        for x in range(-1,5): d.polygon([(x*256,200),(x*256+128,420),(x*256,640),(x*256-128,420)],fill=(228,92,76) if x%2 else (255,226,120))
    if slug=='factory': [d.line([(x,0),(x,N)],fill=(240,168,40),width=14) for x in range(0,N,96)]
    d.rectangle((0,810,N,N),fill=cuff); d.line([(0,808),(N,808)],fill=INK,width=14)
    shade(im,'desat_sleeve_1.png',.45).resize((256,256),Image.LANCZOS).save(O+slug+'_sleeve.png')
    for piece in('shorts','skirt'):
        im=Image.new('RGB',(N,N),low); d=ImageDraw.Draw(im)
        if kind=='line' or (piece=='skirt' and not kind): [d.line([(x,0),(x,N)],fill=dk(low,1.35 if kind else .78),width=9) for x in range(16,N,64 if kind else 128)]
        if kind=='check':
            for t in range(0,N,170): d.rectangle((t,0,t+60,N),fill=(214,150,90)); 
            for t in range(0,N,170): d.rectangle((0,t,N,t+60),fill=(196,120,76)); d.line([(0,t+100),(N,t+100)],fill=(74,160,84),width=12); d.line([(t+100,0),(t+100,N)],fill=(74,160,84),width=12)
        d.rectangle((0,0,N,115),fill=belt); d.line([(0,117),(N,117)],fill=INK,width=8); d.rectangle((0,N-60,N,N),fill=dk(low,.72)); d.line([(0,N-62),(N,N-62)],fill=INK,width=6)
        f=530 if piece=='shorts' else M
        if slug=='factory': gear(d,f,62,52,(214,218,228),belt)
        else: rect(d,f,60,120,96,GOLD); 
        if piece=='shorts': d.line([(f,130),(f,420)],fill=dk(low,.6),width=8); [rect(d,x,330,150,22,dk(low,.65),5) for x in(300,720)]
        if piece=='skirt': im=ImageChops.offset(im,int(N*.5),0).rotate(180)      # a skirt's picture is kept upside down
        shade(im,'desat_%s_1.png'%piece,.52).resize((512,512),Image.LANCZOS).save(O+slug+'_'+piece+'.png')
    base=30101+k*10; P='res://'+O+slug+'_'
    mk=lambda i,n,g,p,m,s='',sk=False: {"kind":"clothing","id":base+i,"name":n,"price":0,"gender":g,"piece":p,"tex":base+i,"color":27,"map":P+m+'.png',"sleeve":s,"skirt":sk,"color_index":0,"prize":5101+k}
    rows+=[mk(0,name+' Shirt','','shirt','shirt',P+'sleeve.png'),mk(1,name+' Shorts','','bottom','shorts'),mk(2,name+' Skirt','','bottom','skirt','',True)]
J='assets/catalog/issue.json'; raw=io.open(J,encoding='utf8',newline='').read(); data=json.loads(raw)
data['clothes']=[r for r in data['clothes'] if r['id'] not in [q['id'] for q in rows]]+rows
out=json.dumps(data,ensure_ascii=False,indent=1)
if '\r\n' in raw: out=out.replace('\n','\r\n')
io.open(J,'w',encoding='utf8',newline='').write(out+(raw[len(raw.rstrip()):]))
