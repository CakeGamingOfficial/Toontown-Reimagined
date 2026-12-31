"""Paints the launcher's three scenes, one for each version the player can pick.
    python launcher/art/paint.py MAP CLOUDS TOONS launcher/assets
MAP is the big copy of the watercolor Shticker Book map, 2048 x 1536 (whole.jpg works too, but is softer).
CLOUDS is assets/gui/worldmap. TOONS is the folder of cut-outs that toons.gd makes.
Each scene is a close-up of the map, moved so that its place stands under the logo, with a sky painted above."""
import math,os,random,sys
from PIL import Image,ImageChops,ImageDraw,ImageEnhance,ImageFilter
MAP,CLOUDS,TOONS,OUT=sys.argv[1:5]; K=2; W,H=1024*K,760*K; INK=(28,18,40); LAN=Image.LANCZOS; CUB=Image.BICUBIC
sheet=Image.open(MAP).convert('RGB'); sheet=sheet if sheet.width==2048 else sheet.resize((2048,1536),LAN)
mix=lambda a,b,t:tuple(int(x+(y-x)*t) for x,y in zip(a,b))
def down(stops):
    """colors from the top of the window to the bottom: (y, color)"""
    g=Image.new('RGB',(1,760))
    for y in range(760):
        for (a,c),(b,d) in zip(stops,stops[1:]):
            if a<=y<=b: g.putpixel((0,y),mix(c,d,(y-a)/float(b-a)))
    return g.resize((W,H),Image.BILINEAR)
def gray(points):
    m=Image.new('L',(1,760))
    for y in range(760):
        for (a,c),(b,d) in zip(points,points[1:]):
            if a<=y<=b: m.putpixel((0,y),int(c+(d-c)*(y-a)/float(b-a)))
    return m.resize((W,H),Image.BILINEAR)
def crop(x,y):
    """the map from that corner, 1024 x 760, with the painting turned over past its torn edge"""
    T,B,L,R=46,1478,46,2000; big=sheet.crop((L,T,R,B)); w,h=big.size; out=Image.new('RGB',(w*3,h*3))
    flip,turn=big.transpose(Image.FLIP_LEFT_RIGHT),Image.FLIP_TOP_BOTTOM
    for i in range(3):
        for j in range(3): im=big if i==1 else flip; out.paste(im if j==1 else im.transpose(turn),(i*w,j*h))
    x,y=x-L+w,y-T+h; return out.crop((x,y,x+1024,y+760)).resize((W,H),LAN).filter(ImageFilter.UnsharpMask(3,70,2))
def grain():
    """paper, like the map's"""
    a=Image.effect_noise((1024,760),54).filter(ImageFilter.GaussianBlur(1.1)); b=a.filter(ImageFilter.GaussianBlur(6)); return ImageChops.subtract(a,b,1.6,128).resize((W,H),CUB)
def blotch(q,cells,blur):
    m=Image.new('L',(cells,cells)); m.putdata([q.randint(0,255) for _ in range(cells*cells)]); return m.resize((W,H),CUB).filter(ImageFilter.GaussianBlur(blur))
PAPER=grain()
def papered(im): return ImageChops.add(im,Image.merge('RGB',(PAPER,)*3),1,-128)
def ridge(q,base,waves):
    X=range(-8,W+9,6); T=[(x,(base+sum(h*math.sin(x/float(K)/w+p) for h,w,p in waves))*K) for x in X]
    m=Image.new('L',(W,H),0); ImageDraw.Draw(m).polygon(T+[(W+8,H+8),(-8,H+8)],fill=255); return m.filter(ImageFilter.GaussianBlur(2.2)),T
def cloud(s,name,x,y,w,tint,a):
    im=Image.open(os.path.join(CLOUDS,name+'.png')).convert('RGBA'); im=im.resize((int(w*K),int(w*K*im.height/im.width)),LAN); r=ImageChops.multiply(im.convert('RGB'),Image.new('RGB',im.size,tint))
    s.paste(r,(int(x*K-im.width/2),int(y*K-im.height/2)),im.getchannel('A').point(lambda v:int(v*a)))
def rays(s,cx,cy,color,a):
    m=Image.new('L',(W//2,H//2),0); d=ImageDraw.Draw(m)
    for i in range(16):
        t=i*math.pi/8+.1; d.polygon([(cx*K/2,cy*K/2)]+[((cx+1400*math.cos(t+o))*K/2,(cy+1400*math.sin(t+o))*K/2) for o in(-.085,.085)],fill=a)
    s.paste(color,(0,0),m.filter(ImageFilter.GaussianBlur(5)).resize((W,H),CUB))
def glow(s,x,y,r,c,a):
    m=Image.new('L',(W//8,H//8),0); k=K/8.; ImageDraw.Draw(m).ellipse([(x-r)*k,(y-r)*k,(x+r)*k,(y+r)*k],fill=a); s.paste(c,(0,0),m.filter(ImageFilter.GaussianBlur(r*.42*k)).resize((W,H),CUB))
def sun(s,x,y,size):
    """the map's own doughnut sun"""
    c=sheet.crop((1605,71,1709,175)).resize((int(size*K),)*2,LAN); n=c.width; m=Image.new('L',(n,n),0); ImageDraw.Draw(m).ellipse((n*.17,n*.17,n*.83,n*.83),fill=255)
    glow(s,x,y,size*1.5,(255,255,240),190); s.paste(c,(int(x*K-n/2),int(y*K-n/2)),m.filter(ImageFilter.GaussianBlur(n*.045)))
def bright(im): r=ImageEnhance.Color(ImageEnhance.Brightness(im.convert('RGB')).enhance(1.16)).enhance(1.12).convert('RGBA'); r.putalpha(im.getchannel('A')); return r
def toon(s,name,x,foot,tall,flip=False):
    """a cut-out with the map's ink line round it, and a soft shadow"""
    p=os.path.join(TOONS,name+'.png')
    if not os.path.exists(p): return
    im=Image.open(p).convert('RGBA'); im=bright(im); im=im.crop(im.getbbox()); im=im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im; im=im.resize((int(im.width*tall*K/im.height),int(tall*K)),LAN)
    b=6*K; f=Image.new('RGBA',(im.width+b*2,im.height+b*2)); f.paste(im,(b,b)); a=f.getchannel('A'); e=a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(.9)); X,Y=int(x*K-f.width/2),int(foot*K-f.height+b)
    m=Image.new('L',(W//4,H//4),0); k=K/4.; r=im.width/float(K)*.44; ImageDraw.Draw(m).ellipse([(x-r)*k,(foot-9)*k,(x+r)*k,(foot+7)*k],fill=120); s.paste(INK,(0,0),m.filter(ImageFilter.GaussianBlur(2)).resize((W,H),CUB))
    s.paste(INK,(X,Y),e); s.paste(f.convert('RGB'),(X,Y),a)
def scene(name,corner,sky,far,mist,shade,sundry,toons,seed,line=214):
    q=random.Random(seed); land=crop(*corner); s=sky(q,land)
    s=papered(s) if far else s
    if far:
        m,_=ridge(q,line-26,((15,120,.5),(7,47,2))); s.paste(ImageChops.multiply(papered(down(((0,far[0]),(line+40,far[1]),(760,far[1])))),Image.new('RGB',(W,H),(255,255,255))),(0,0),m)
        m,_=ridge(q,line,((9,160,2.4),(4,52,.2))); s.paste(land,(0,0),m)
        s.paste(mist[0],(0,0),ImageChops.multiply(m,gray(((0,0),(line-14,mist[1]),(line+70,0),(760,0)))))
    if shade: s=Image.composite(ImageChops.multiply(s,Image.new('RGB',s.size,shade[0])),s,gray(shade[1]))
    sundry(s,q)
    for t in toons: toon(s,*t)
    s.save(os.path.join(OUT,'scene_'+name+'.jpg'),quality=88,optimize=True)
def day(q,land):
    s=down(((0,(24,128,226)),(150,(92,190,250)),(240,(206,240,255)),(760,(206,240,255)))); s.paste((255,255,255),(0,0),blotch(q,9,30).point(lambda v:max(0,v-120)//3)); rays(s,74,92,(255,252,214),58); sun(s,74,92,104)
    for n,x,y,w in(('cloud_wide_a',505,60,170),('cloud_wide_b',40,206,170),('cloud_wide_b',575,196,130),('cloud_wide_a',980,60,150)): cloud(s,n,x,y,w,(255,255,255),.96)
    return s
def night(q,land):
    s=land.copy(); s.paste(papered(down(((0,(30,20,86)),(220,(84,52,150)),(760,(84,52,150))))),(0,0),gray(((0,255),(120,215),(215,0),(760,0)))); return s
def stars(s,q):
    d=ImageDraw.Draw(s)
    for x,y in((40,40),(108,96),(66,168),(120,28),(476,34),(520,96),(572,52),(468,158),(590,150),(20,110),(548,14),(990,66)):
        r=q.choice((5,7,9)); glow(s,x,y,r*2.4,(255,226,130),120); P=[((x+math.sin(j*math.pi/5+.2)*(r if j%2==0 else r*.46))*K,(y-math.cos(j*math.pi/5+.2)*(r if j%2==0 else r*.46))*K) for j in range(10)]; d=ImageDraw.Draw(s); d.polygon(P,fill=(255,232,96)); d.line(P+P[:2],fill=(150,96,30),width=3,joint='curve')
none=lambda s,q:None
scene('main',(665,374),day,((150,206,150),(120,188,104)),((226,246,226),120),None,none,(('main_a',78,546,204),('main_b',524,546,198)),4)
scene('experimental',(293,-103),night,None,None,((150,120,220),((0,0),(400,0),(520,190),(760,230))),stars,(('exp_a',78,546,196),('exp_b',528,546,196)),9)
