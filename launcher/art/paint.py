"""Paints the launcher's three scenes, one for each version the player can pick.
    python launcher/art/paint.py PICTURES launcher/assets
PICTURES is the folder of 1024 pixel places that tools/worldmap/bake.gd makes for the Shticker Book."""
import math,os,random,sys
from PIL import Image,ImageChops,ImageDraw,ImageFilter
IN,OUT=sys.argv[1:3]; K=2; W,H=1024*K,760*K; INK=(28,18,40); LAN=Image.LANCZOS
mix=lambda a,b,t:tuple(int(x+(y-x)*t) for x,y in zip(a,b))
def art(name,side): return Image.open(os.path.join(IN,name+'.png')).convert('RGBA').resize((int(side*K),)*2,LAN)
def put(s,name,x,y,side,fade=None,flip=False):
    im=art(name,side); im=im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im
    if fade: a=im.getchannel('A'); im=Image.blend(im.convert('RGB'),Image.new('RGB',im.size,fade[0]),fade[1]).convert('RGBA'); im.putalpha(a)
    X,Y=int(x*K-im.width/2),int(y*K-im.height*.644); lay=Image.new('RGBA',s.size); lay.paste(im,(X,Y)); s.alpha_composite(lay)
def glow(s,x,y,rx,ry,c,a,blur):
    m=Image.new('L',(W//4,H//4),0); k=K/4.; ImageDraw.Draw(m).ellipse(((x-rx)*k,(y-ry)*k,(x+rx)*k,(y+ry)*k),fill=a); s.paste(c,(0,0),m.filter(ImageFilter.GaussianBlur(blur*k)).resize((W,H),Image.BICUBIC))
def strokes(size,q,n,ang,lo,hi):
    """a grey sheet of brush marks, lighter and darker than the middle"""
    m=Image.new('L',(size[0]//2,size[1]//2),128); d=ImageDraw.Draw(m)
    for _ in range(n):
        x,y=q.uniform(-40,m.width),q.uniform(0,m.height); l=q.uniform(50,190); t=ang+q.uniform(-.12,.12); d.line((x,y,x+l*math.cos(t),y+l*math.sin(t)),fill=int(128+q.uniform(-lo,hi)),width=q.randint(2,9))
    return m.filter(ImageFilter.GaussianBlur(1.6)).resize(size,Image.BICUBIC)
def brushed(im,tex): g=Image.merge('RGB',(tex,)*3); return ImageChops.add(im,g,1,-128)
def hill(s,q,base,waves,top,low,line,tex):
    """rolling ground from its ridge down, with an ink edge"""
    X=range(-8,W+9,8); T=[(x,(base+sum(h*math.sin(x/K/w+p) for h,w,p in waves))*K+q.uniform(-1.1,1.1)) for x in X]
    m=Image.new('L',(W,H),0); ImageDraw.Draw(m).polygon(T+[(W+8,H+8),(-8,H+8)],fill=255); t=min(y for x,y in T); g=Image.new('RGB',(1,H)); [g.putpixel((0,y),mix(top,low,max(0,min(1,(y-t)/(230.*K))))) for y in range(H)]
    s.paste(brushed(g.resize((W,H)),tex),(0,0),m); d=ImageDraw.Draw(s)
    if line:
        for a,b in zip(T,T[1:]): d.line((a,b),fill=INK,width=int(line*K))
        for x,y in T: r=line*K/2; d.ellipse((x-r,y-r,x+r,y+r),fill=INK)
def cloud(s,q,x,y,w,c,low):
    B=[(x+w*(i/6.-.5),y-w*.13*math.sin(math.pi*(i+.5)/7)*q.uniform(.7,1.3),w*q.uniform(.12,.19)) for i in range(7)]; e=2.6
    d=ImageDraw.Draw(s)
    for r,f in((e,INK),(0,low)):
        for a,b,u in B: d.ellipse(((a-u-r)*K,(b-u*.8-r)*K,(a+u+r)*K,(b+u*.8+r)*K),fill=f)
    for a,b,u in B: d.ellipse(((a-u*.86)*K,(b-u*.76)*K,(a+u*.8)*K,(b+u*.42)*K),fill=c)
def scene(name,sky,light,far,near,hero,side,back,night,seed):
    q=random.Random(seed); g=Image.new('RGB',(1,H)); [g.putpixel((0,y),mix(sky[0],sky[1],min(1,y/(430.*K))**.9)) for y in range(H)]
    s=brushed(g.resize((W,H)),strokes((W,H),q,1500,-.5,9,9)).convert('RGBA'); cx,cy=296,150
    rays=Image.new('L',(W//2,H//2),0); d=ImageDraw.Draw(rays)
    for i in range(18):
        t=i*math.pi/9+.08; d.polygon([(cx*K/2,cy*K/2)]+[((cx+1300*math.cos(t+o))*K/2,(cy+1300*math.sin(t+o))*K/2) for o in(-.075,.075)],fill=light[1])
    s.paste(light[0],(0,0),rays.filter(ImageFilter.GaussianBlur(2)).resize((W,H),Image.BICUBIC)); glow(s,cx,cy,190,140,light[0],light[2],70)
    if night:
        d=ImageDraw.Draw(s)
        for _ in range(46):
            x,y,r=q.uniform(10,1014),q.uniform(8,300),q.choice((1.2,1.6,2.2,4.6,5.6)); P=[((x+math.sin(j*math.pi/5)*(r if j%2==0 else r*.45))*K,(y-math.cos(j*math.pi/5)*(r if j%2==0 else r*.45))*K) for j in range(10)]
            if r>4: d.line(P+P[:2],fill=INK,width=int(3*K),joint='curve')
            d.polygon(P,fill=(255,226,120))
    c=back['cloud']
    for x,y,w in((70,96,150),(520,66,120),(960,330,150),(600,300,110),(30,250,110)): cloud(s,q,x,y,w,c[0],c[1])
    tex=strokes((W,H),q,2400,-.35,16,14)
    hill(s,q,352,((22,150,.4),(9,61,2)),far[0],far[1],2.4,tex)
    for n,x,y,z in side: put(s,n,x,y,z,(back['haze'],.2))
    hill(s,q,424,((16,190,2.2),(6,70,.3)),near[0],near[1],3,tex); d=ImageDraw.Draw(s)
    for _ in range(130):
        x,y=q.uniform(0,1024),q.uniform(470,760); [d.line([(x*K+o*K,y*K),(x*K+o*1.8*K,(y-q.uniform(5,9))*K)],fill=mix(near[1],INK,.45),width=int(1.6*K)) for o in(-3,0,3)]
    glow(s,cx,492,232,60,INK,120,16); put(s,hero[0],cx,450,hero[1])
    for n,x,y,z in back['trees']: glow(s,x,y+2,z*.24,z*.08,INK,110,4); put(s,n,x,y,z)
    s.convert('RGB').save(os.path.join(OUT,'scene_'+name+'.jpg'),quality=86,optimize=True)
G=((168,214,104),(84,160,66)); g2=((132,206,84),(52,138,58))
scene('main',((52,142,236),(186,234,255)),((255,246,190),44,210),G,g2,('toontown_central',460),(('daisy_gardens',46,372,190),('donalds_dock',556,368,190)),{'cloud':((255,255,255),(196,220,244)),'haze':(190,226,250),'trees':(('grove',34,520,130),('grove',566,522,120),('grove',980,560,140))},0,4)
scene('experimental',((40,26,104),(176,122,214)),((255,190,240),34,150),((132,104,190),(84,62,150)),((112,86,184),(58,42,122)),('donalds_dreamland',460),(('minnies_melodyland',50,374,190),('the_brrrgh',556,370,190)),{'cloud':((232,214,250),(160,134,208)),'haze':(150,116,206),'trees':(('dream',34,522,120),('candy',566,524,120),('dream',980,560,130))},1,9)
scene('overhaul',((58,40,78),(250,158,92)),((255,214,130),44,210),((134,104,110),(86,66,84)),((112,96,104),(62,54,72)),('sellbot_hq',410),(('cashbot_hq',50,366,170),('lawbot_hq',556,362,170)),{'cloud':((214,176,176),(140,108,130)),'haze':(196,130,120),'trees':(('rubble',34,520,120),('rubble',566,524,120),('rubble',980,560,130))},0,7)
