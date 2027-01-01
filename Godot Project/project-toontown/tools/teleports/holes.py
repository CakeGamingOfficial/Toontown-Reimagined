# Paints the portable holes Clarabelle sells. Run from the project folder:  python tools/teleports/holes.py [FOLDER] [name ...]
# Each one has two pictures. NAME.png is the floor from above, where the hole itself has a radius of 100 and the picture
# reaches 170. NAME_bits.png is a strip of four little cutouts: the ones that stand around the hole, then what flies out.
import math,os,random,sys
from PIL import Image,ImageChops,ImageDraw,ImageFilter
sys.path.insert(0,'tools/gloves')
from gloves import INK,WHITE,blob,dk,edge,fat,mix,oval,smooth,star
Y,R,B,G,P,O,V=(255,214,60),(236,58,62),(66,150,240),(98,200,84),(255,120,180),(255,146,40),(150,92,214)
def ring(r,n=72,a0=0): return [(r*math.cos(a0+i*2*math.pi/n),r*math.sin(a0+i*2*math.pi/n)) for i in range(n)]
def wavy(r,deep,k,n=180,turn=0): return [((r+deep*math.sin(k*a+turn))*math.cos(a),(r+deep*math.sin(k*a+turn))*math.sin(a)) for a in[i*2*math.pi/n for i in range(n)]]
def scallop(r,deep,k,n=240): return [((r+deep*abs(math.sin(k*a/2)))*math.cos(a),(r+deep*abs(math.sin(k*a/2)))*math.sin(a)) for a in[i*2*math.pi/n for i in range(n)]]
def around(n,r,a0=0): return [(r*math.cos(a0+i*2*math.pi/n),r*math.sin(a0+i*2*math.pi/n),math.degrees(a0+i*2*math.pi/n)) for i in range(n)]
def turned(P,x,y,deg,s=1): a=math.radians(deg); return [(x+s*(p*math.cos(a)-q*math.sin(a)),y+s*(p*math.sin(a)+q*math.cos(a))) for p,q in P]
class Art:
    def __init__(s,half,side): s.k=side*2/(half*2.); s.half=half; s.side=side; s.im=Image.new('RGBA',(side*2,side*2))
    def put(s,P,c,o=2,soft=1,drop=0,clip=None):
        k=s.k; P=[((x+s.half)*k,(y+s.half)*k) for x,y in P]; pad=26; W=s.side*2
        x0,y0=int(max(0,min(p[0] for p in P)-pad)),int(max(0,min(p[1] for p in P)-pad)); x1,y1=int(min(W,max(p[0] for p in P)+pad)),int(min(W,max(p[1] for p in P)+pad)); w,h=x1-x0,y1-y0
        if w<2 or h<2: return
        m=Image.new('L',(w,h)); ImageDraw.Draw(m).polygon([(p[0]-x0,p[1]-y0) for p in P],fill=255); keep=None
        if clip: keep=Image.new('L',(w,h)); ImageDraw.Draw(keep).polygon([((x+s.half)*k-x0,(y+s.half)*k-y0) for x,y in clip],fill=255)
        def go(im,mask):
            if keep: mask=ImageChops.multiply(mask,keep)
            lay=im.convert('RGBA'); lay.putalpha(mask); base=s.im.crop((x0,y0,x1,y1)); s.im.paste(Image.alpha_composite(base,lay),(x0,y0))
        if drop: go(Image.new('RGB',(w,h),(36,22,48)),ImageChops.offset(m,4,8).filter(ImageFilter.GaussianBlur(8)).point(lambda v:int(v*.36*drop)))
        if o: go(Image.new('RGB',(w,h),edge(c)),m.filter(ImageFilter.GaussianBlur(o*k*.62)).point(lambda v:255 if v>22 else 0).filter(ImageFilter.GaussianBlur(1.5)))
        body=Image.new('RGB',(w,h),c)
        if soft:
            q=max(5,min(30,min(w-52,h-52)/6)); a=m.filter(ImageFilter.GaussianBlur(q)); body.paste(dk(c,.66),(0,0),ImageChops.subtract(m,ImageChops.offset(a,int(-q*.6),int(-q*.8))).point(lambda v:int(min(255,v*.8*soft)))); body.paste(mix(c,WHITE,.75),(0,0),ImageChops.subtract(m,ImageChops.offset(a,int(q*.7),int(q*.9))).point(lambda v:int(min(255,v*.6*soft))))
        go(body,m.filter(ImageFilter.GaussianBlur(.8)))
    def pit(s,top,deep,r=100):
        """The hole. Its wall shows at the far side, and it gets darker further down."""
        n=16
        for i in range(n): t=i/(n-1.); s.put([(x,y+9*t) for x,y in ring(r*(1-.30*t))],mix(top,deep,t**.7),o=0,soft=0,clip=ring(r))
    def shade(s,r=100):
        """The rim throws a shadow into the hole."""
        W=s.side*2; k=s.k; m=Image.new('L',(W,W)); d=ImageDraw.Draw(m); c=s.half*k; d.ellipse((c-r*k,c-r*k,c+r*k,c+r*k),fill=255); a=ImageChops.subtract(m,ImageChops.offset(m.filter(ImageFilter.GaussianBlur(14)),6,14)).point(lambda v:int(v*.6)); lay=Image.new('RGBA',(W,W),(20,10,34,0)); lay.putalpha(a); s.im=Image.alpha_composite(s.im,lay)
    def done(s): return s.im.resize((s.side,s.side),Image.LANCZOS)
class Hole:
    def __init__(s,seed=1): s.f=Art(170,512); s.bits=[Art(50,128) for _ in range(4)]; s.r=random.Random(seed)
    def save(s,folder,name):
        s.f.done().save(os.path.join(folder,name+'.png')); im=Image.new('RGBA',(512,128))
        for i,b in enumerate(s.bits): im.paste(b.done(),(i*128,0))
        im.save(os.path.join(folder,name+'_bits.png'))
# Little cutouts. The bottom of the picture (y = 48) is the ground.
def flower(b,c,mid=Y,leaf=(70,160,66)):
    b.put(fat([(0,48),(-2,20),(0,-8)],6),leaf); b.put(oval(-13,30,13,6,25),leaf); b.put(oval(13,24,13,6,-25),leaf)
    for i in range(7): a=i*2*math.pi/7; b.put(oval(18*math.sin(a),-17-18*math.cos(a),9,15,math.degrees(a)),c)
    b.put(oval(0,-17,11),mid)
def tulip(b,c): b.put(fat([(0,48),(2,18),(0,-6)],6),(70,160,66)); b.put(smooth([(4,46),(18,20),(24,-2),(14,14),(2,36)]),(84,180,76)); b.put(smooth([(-19,-34),(-9,-24),(0,-40),(9,-24),(19,-34),(19,-8),(0,6),(-19,-8)],5),c)
def petal(b,c): b.put(turned(smooth([(0,-34),(20,-6),(12,24),(0,32),(-12,24),(-20,-6)]),0,0,25),c,o=3)
def note(b,c,two=False):
    if two: b.put([(-26,-36),(30,-44),(30,-30),(-26,-22)],c); b.put(fat([(-23,-30),(-23,28)],7),c); b.put(fat([(27,-38),(27,20)],7),c); b.put(oval(-33,30,14,10,-20),c); b.put(oval(17,22,14,10,-20),c)
    else: b.put(smooth([(4,-42),(10,-24),(30,-10),(22,8),(18,-6),(4,-14)]),c); b.put(fat([(3,-40),(3,28)],7),c); b.put(oval(-8,30,16,11,-20),c)
def drop(b,c): b.put(smooth([(0,-40),(14,-10),(22,12),(12,32),(0,36),(-12,32),(-22,12),(-14,-10)]),c,o=3); b.put(oval(-8,14,4,8,15),WHITE,o=0,soft=0)
def bubble(b): b.put(ring(36),(178,226,255),o=3); b.put(ring(28),(206,240,255),o=0,soft=.4); b.put(oval(-13,-14,9,6,-40),WHITE,o=0,soft=0); b.put(oval(14,15,4),WHITE,o=0,soft=0)
def gear(b,c,s=1,y=0): b.put([(s*(q*math.cos(a)),y+s*(q*math.sin(a))) for i in range(9) for q,a in((28,(i-.32)*2*math.pi/9),(40,(i-.2)*2*math.pi/9),(40,(i+.2)*2*math.pi/9),(28,(i+.32)*2*math.pi/9))],c,o=3); b.put(ring(15*s,30) if not y else [(p,q+y) for p,q in ring(15*s,30)],dk(c,.45),o=2,soft=0)
def flame(b,s=1):
    F=lambda k,c:b.put([(x*k*s,48-(48-y)*k*s) for x,y in smooth([(0,-46),(12,-20),(26,-28),(30,10),(22,42),(0,48),(-22,42),(-30,8),(-20,-14),(-10,-6)])],c,o=3 if k==1 else 0,soft=.6)
    F(1,(236,58,40)); F(.72,(255,146,40)); F(.42,(255,226,90))
def cloud(b,c=WHITE,y=20,s=1): b.put([(x*s,y+q*s) for x,q in smooth([(-40,14),(-44,0),(-32,-14),(-18,-14),(-6,-28),(14,-26),(22,-12),(38,-12),(44,4),(36,16)])],c,o=3)
def bolt(b,c=Y): b.put([(6,-46),(-24,6),(-4,6),(-14,46),(26,-10),(6,-10),(22,-46)],c,o=3)
def coin(b): b.put(ring(34),(255,196,40),o=3); b.put(ring(25),(255,222,96),o=1.6,soft=.6); b.put(star(0,0,16),(255,178,30),o=1.4)
def gem(b,c): b.put([(-22,-24),(22,-24),(38,-4),(0,38),(-38,-4)],c,o=3); b.put([(-14,-6),(14,-6),(0,34)],mix(c,WHITE,.35),o=1.2,soft=0); b.put([(-22,-24),(-14,-6),(-38,-4)],mix(c,WHITE,.6),o=1.2,soft=0); b.put([(22,-24),(38,-4),(14,-6)],dk(c,.8),o=1.2,soft=0)
def snowflake(b):
    for c,w in((dk((120,180,240),.75),13),((236,248,255),7)):
        for i in range(6):
            a=i*60; b.put(turned(fat([(0,0),(0,-38)],w),0,0,a),c,o=0,soft=0); b.put(turned(fat([(-11,-32),(0,-21)],w*.8),0,0,a),c,o=0,soft=0); b.put(turned(fat([(11,-32),(0,-21)],w*.8),0,0,a),c,o=0,soft=0)
def balloon(b,c): b.put(fat([(0,6),(5,20),(-4,34),(0,48)],3),(120,110,130),o=0,soft=0); b.put([(-6,14),(6,14),(0,4)],c); b.put(smooth([(0,-46),(22,-36),(27,-14),(12,6),(0,10),(-12,6),(-27,-14),(-22,-36)]),c,o=3); b.put(oval(-11,-28,5,9,25),WHITE,o=0,soft=0)
def splotch(b,c,k): r=random.Random(k); P=[]; [P.extend([(18*math.cos(a-.3),18*math.sin(a-.3)),(l*math.cos(a-.1),l*math.sin(a-.1)),(l*math.cos(a+.1),l*math.sin(a+.1))]) for a,l in[(i*2*math.pi/8,r.uniform(28,42)) for i in range(8)]]; b.put(smooth(P,5),c,o=2.4)

def flowers():
    h=Hole(2); f=h.f; f.pit((120,82,52),(38,22,30))
    for x,y,a in around(26,122,.05): f.put(oval(x,y,31,11,a+h.r.uniform(-22,22)),h.r.choice(((74,166,70),(98,192,84),(58,142,64))),drop=.6)
    for i,(x,y,a) in enumerate(around(16,112)):
        c=(P,WHITE,Y,V)[i%4]
        for j in range(5): t=j*1.2566+i; f.put(oval(x+8*math.cos(t),y+8*math.sin(t),6.5),c,o=1.4)
        f.put(oval(x,y,5),O if c==Y else Y,o=1.2)
    f.shade(97); flower(h.bits[0],P); tulip(h.bits[1],R); flower(h.bits[2],WHITE); petal(h.bits[3],P); return h
def lily():
    h=Hole(); f=h.f; f.put(wavy(142,5,7),(70,170,190),soft=.6); f.pit((60,160,200),(14,50,92))
    for r in(122,134): f.put(wavy(r,3,9),(110,206,220),o=0,soft=0); f.put(wavy(r-3,3,9),(70,170,190),o=0,soft=0)
    f.pit((60,160,200),(14,50,92))
    for i,(x,y,a) in enumerate(around(9,120,.2)):
        s=(26,20,23)[i%3]; f.put(turned([(0,0)]+[(s*math.cos(t),s*math.sin(t)) for t in[.35+j*(2*math.pi-.7)/30 for j in range(31)]],x,y,a+40*i),(94,186,82),drop=.7)
        if i%3==0:
            for j in range(6): t=j*1.047; f.put(oval(x+9*math.cos(t),y+9*math.sin(t),8,4.5,math.degrees(t)),(255,170,206),o=1.4)
            f.put(oval(x,y,5),Y,o=1.2)
    f.shade(); b=h.bits[0]; gr=(110,200,80)
    b.put(smooth([(-36,46),(-30,22),(-24,2),(24,2),(30,22),(36,46)]),gr,o=3)
    for s in(-1,1): b.put(oval(s*17,-8,14),gr,o=3); b.put(oval(s*17,-10,9),WHITE); b.put(oval(s*15,-8,4),INK,o=0); b.put(oval(s*27,42,12,7),gr)
    b.put(fat([(x,16+9*math.cos(x/22.*1.57)) for x in range(-22,23,4)],4),(50,110,50),o=0,soft=0)
    c=h.bits[1]; c.put(fat([(0,48),(3,0),(0,-20)],4),(84,160,70)); c.put(oval(1,-22,8,20),(150,92,50)); c.put(fat([(0,48),(-16,10),(-26,-20)],(8,2)),(98,190,84)); c.put(fat([(2,48),(20,14),(28,-8)],(8,2)),(98,190,84))
    d=h.bits[2]
    for a in(-62,-32,0,32,62): d.put(turned(oval(0,-24,10,26),0,38,a),(255,176,210) if a else (255,206,226),o=2.4)
    d.put(oval(0,42,34,6),(94,186,82)); drop(h.bits[3],(110,206,240)); return h
def pie():
    h=Hole(); f=h.f; f.put(scallop(136,14,22),(222,158,84),drop=1)
    for x,y,a in around(44,140): f.put(turned(fat([(-9,0),(9,0)],3),x,y,a),(176,112,56),o=0,soft=0)
    f.put(scallop(122,10,14),(255,250,236),o=2.4); f.pit((255,238,210),(150,92,70))
    for x,y,a in around(12,113): f.put(oval(x,y,18),(255,252,242),o=2,drop=.5); f.put(turned(fat([(5*t*math.cos(t*2.2),5*t*math.sin(t*2.2)) for t in[.3+i*.1 for i in range(24)]],2.4),x,y,a),(226,208,186),o=0,soft=0)
    f.shade(96); b=h.bits[0]
    for y,s in((36,34),(18,25),(2,16)): b.put(oval(0,y,s,13),(255,252,242),o=2.6)
    b.put(oval(0,-16,14),(226,36,56),o=2.6); b.put(fat([(2,-28),(12,-44)],4),(90,150,60),o=1); b.put(oval(-5,-20,4,3),WHITE,o=0,soft=0)
    c=h.bits[1]; c.put([(-38,30),(34,8),(38,22),(-30,46)],(222,158,84)); c.put(smooth([(-38,26),(-18,4),(6,-8),(36,2),(34,14),(-34,34)]),(255,252,242),o=2.6); c.put(oval(6,-14,10),(226,36,56))
    for y,s in((36,28),(20,20),(6,11)): h.bits[2].put(oval(0,y,s,12),(255,226,236),o=2.6)
    splotch(h.bits[3],(255,252,242),4); return h
def donut():
    h=Hole(5); f=h.f; f.put(ring(156),(226,164,92),drop=1); f.put(wavy(146,5,11),(255,128,182),o=2.4); f.pit((214,150,80),(94,52,40)); f.put([(x*1.0,y) for x,y in wavy(104,3,9)],(255,128,182),o=0,soft=0) if 0 else None
    for i in range(60): a=i*2.4; r=h.r.uniform(110,138); f.put(turned(fat([(-6,0),(6,0)],4.6),r*math.cos(a),r*math.sin(a),h.r.uniform(0,180)),(Y,B,WHITE,G,V,O)[i%6],o=1.2,soft=.5)
    f.shade()
    for b,c,t in((h.bits[0],(255,128,182),(Y,B,WHITE)),(h.bits[1],(130,76,50),(P,Y,G)),(h.bits[2],WHITE,(R,B,G))):
        b.put([(x,y+12) for x,y in ring(36)],(226,164,92),o=3); b.put([(x,y+10) for x,y in wavy(31,2.5,7)],c,o=2); b.put([(x,y+12) for x,y in ring(11)],(110,64,44),o=2.4,soft=0)
        for i in range(12): a=i*.5236+.2; b.put(turned(fat([(-4,0),(4,0)],4),21*math.cos(a),11+21*math.sin(a),i*50),t[i%3],o=1,soft=0)
    h.bits[3].put(turned(fat([(-26,0),(26,0)],20),0,0,-30),WHITE,o=3); return h
def space():
    h=Hole(9); f=h.f; f.put(wavy(140,7,9),(70,54,150),soft=.5); f.put(wavy(126,6,8,turn=1),(108,78,206),o=0,soft=.5); f.pit((66,50,156),(14,10,44))
    for j in range(3): f.put(fat([((18+t*13)*math.cos(t+j*2.09),(18+t*13)*math.sin(t+j*2.09)) for t in[i*.12 for i in range(52)]],(16,2)),(166,110,236),o=0,soft=.4,clip=ring(99))
    f.put(oval(0,0,20),(255,236,190),o=0)
    for i in range(46): a=i*2.4; r=h.r.uniform(14,146); f.put(star(r*math.cos(a),r*math.sin(a),h.r.choice((3,4,6,9)),.42,4),WHITE if i%3 else Y,o=0,soft=0)
    f.shade(); b=h.bits[0]; b.put(oval(0,8,48,12,-18),(255,206,110),o=2.6); b.put([(x*.72,y*.72+8) for x,y in ring(38)],(244,130,90),o=2.6); b.put(fat([(-34,20),(0,16),(34,-2)],7),(255,206,110),o=1.6)
    c=h.bits[1]
    for s in(-1,1): c.put(smooth([(s*12,14),(s*28,30),(s*28,44),(s*10,32)]),R,o=2.4)
    c.put(smooth([(-10,34),(0,48),(10,34)]),O,o=2); c.put(smooth([(0,-48),(15,-22),(16,10),(10,34),(-10,34),(-16,10),(-15,-22)]),WHITE,o=2.8); c.put(oval(0,-10,8),(110,206,240),o=2.4); c.put(smooth([(0,-47),(11,-30),(0,-27),(-11,-30)]),R,o=1)
    h.bits[2].put(star(0,10,38),Y,o=3); h.bits[3].put(star(0,0,40,.4,4),(255,240,170),o=3); return h
def candy():
    h=Hole(); f=h.f; n=22; f.put(ring(146),R,drop=1)
    for i in range(n): a=i*2*math.pi/n; f.put([(r*math.cos(a+t+(146-r)*.012),r*math.sin(a+t+(146-r)*.012)) for r,t in((146,0),(133,0),(120,0),(107,0),(98,0),(98,math.pi/n),(107,math.pi/n),(120,math.pi/n),(133,math.pi/n),(146,math.pi/n))],WHITE,o=0,soft=0)
    f.pit((255,150,190),(120,30,80))
    for i,(x,y,a) in enumerate(around(11,122,.14)): f.put(oval(x,y,13),(G,Y,B,P,O)[i%5],o=2,drop=.7); f.put(oval(x-4,y-5,4,3),WHITE,o=0,soft=0)
    f.shade(); b=h.bits[0]; path=[(6,48),(6,-12)]+[(-9+15*math.cos(t),-14-17*math.sin(t)) for t in[i*math.pi/10 for i in range(11)]]+[(-24,-4)]; b.put(fat(path,13),WHITE,o=3)
    for y in(38,18,-2): b.put([(-.5,y),(12.5,y-9),(12.5,y-1),(-.5,y+8)],R,o=0,soft=.4)
    b.put(turned([(-4,-6.5),(4,-6.5),(4,6.5),(-4,6.5)],1,-26,-45),R,o=0,soft=0); b.put(turned([(-4,-6.5),(4,-6.5),(4,6.5),(-4,6.5)],-18,-26,40),R,o=0,soft=0)
    c=h.bits[1]; c.put(fat([(0,48),(0,0)],5),WHITE); c.put([(x*.82,y*.82-12) for x,y in ring(36)],P,o=3); c.put(fat([(1.35*t*math.cos(t*.8),1.35*t*math.sin(t*.8)-12) for t in[i*.4 for i in range(50)]],5),WHITE,o=0,soft=0)
    h.bits[2].put(smooth([(-28,46),(-24,8),(0,-12),(24,8),(28,46)]),G,o=3); h.bits[2].put(oval(-8,8,5,8,20),WHITE,o=0,soft=0)
    d=h.bits[3]; d.put([(-22,0),(-46,-18),(-46,18)],Y,o=2.4); d.put([(22,0),(46,-18),(46,18)],Y,o=2.4); d.put(oval(0,0,26,22),R,o=3); d.put(fat([(-8,-20),(2,0),(-6,20)],7),WHITE,o=0,soft=0); return h
def snow():
    h=Hole(4); f=h.f
    for x,y,a in around(15,124): f.put(oval(x,y,28+h.r.uniform(-4,6)),(240,248,255),o=2,drop=.5)
    f.put(ring(124),(240,248,255),o=0,soft=0); f.pit((150,206,246),(30,70,140))
    for i,(x,y,a) in enumerate(around(12,99,.1)): f.put(turned([(-9,-3),(9,-3),(0,26 if i%2 else 18)],x,y,a+90),(206,236,255),o=1.6,clip=ring(103))
    for i in range(24): a=i*2.4; r=h.r.uniform(110,142); f.put(star(r*math.cos(a),r*math.sin(a),4,.3,6),(150,206,246),o=0,soft=0)
    f.shade(); b=h.bits[0]; b.put(oval(0,30,24,19),WHITE,o=2.8); b.put(oval(0,-2,18,16),WHITE,o=2.8)
    for x in(-6,6): b.put(oval(x,-5,2.6),INK,o=0)
    b.put([(0,-2),(16,3),(0,4)],O,o=1.4); b.put([(-17,-14),(17,-14),(17,-19),(-17,-19)],INK); b.put([(-11,-19),(11,-19),(11,-38),(-11,-38)],INK); b.put([(-11,-20),(11,-20),(11,-26),(-11,-26)],R,o=0,soft=0); b.put(oval(0,24,2.6),INK,o=0); b.put(oval(0,34,2.6),INK,o=0); b.put(fat([(-17,10),(0,14),(17,10)],6),R,o=1.6)
    c=h.bits[1]; c.put([(-5,34),(5,34),(5,48),(-5,48)],(140,90,56))
    for y,s in((36,34),(16,27),(-4,19)): c.put(smooth([(0,y-34),(s*.5,y-14),(s,y),(0,y+5),(-s,y),(-s*.5,y-14)],4),(52,140,96),o=2.4); c.put(smooth([(0,y-34),(s*.36,y-18),(s*.1,y-15),(-s*.12,y-19),(-s*.36,y-17)],4),WHITE,o=0,soft=.4)
    d=h.bits[2]; [d.put([(x-w,48),(x+w,48),(x,48-t)],(170,220,250),o=2.4) for x,w,t in((-20,12,52),(18,13,60),(0,15,88))]; snowflake(h.bits[3]); return h
def lava():
    h=Hole(6); f=h.f; f.put(wavy(144,8,11),(92,76,92),drop=1)
    for i,(x,y,a) in enumerate(around(14,124,.1)): f.put(blob(x,y,23,i+3,7,.2),((112,94,108),(84,68,86))[i%2],o=2.4); 
    for i,(x,y,a) in enumerate(around(14,122,.32)): f.put(turned(fat([(-22,0),(-6,4),(6,-4),(22,1)],(2,5)),x,y,a),(255,140,40),o=0,soft=0)
    f.pit((255,206,70),(196,34,26))
    for i in range(7): a=i*2.4; r=18+i*10; f.put(blob(r*math.cos(a),r*math.sin(a),10+i,i+20),(255,186,60),o=0,soft=.5)
    f.shade(); flame(h.bits[0]); flame(h.bits[1],.72); b=h.bits[2]; b.put(smooth([(-38,48),(-16,-4),(-8,-12),(8,-12),(16,-4),(38,48)],4),(104,84,98),o=3); b.put(smooth([(-10,-12),(10,-12),(12,4),(5,0),(3,20),(-3,2),(-8,12)],4),(255,146,40),o=1.6); b.put(oval(0,-30,7),(255,186,60)); b.put(oval(-14,-26,5),(255,140,40)); b.put(oval(13,-22,4),(255,140,40)); flame(h.bits[3],.9); return h
def sea():
    h=Hole(7); f=h.f; f.put(wavy(146,5,8),(246,220,160),drop=.8,soft=.6)
    for i in range(70): a=i*2.4; r=h.r.uniform(106,142); f.put(oval(r*math.cos(a),r*math.sin(a),1.6),(206,172,110),o=0,soft=0)
    f.pit((54,180,214),(12,48,104))
    for i in range(9): a=i*2.4; r=20+i*7; f.put(ring(1),B,o=0) if 0 else f.put([(x*.05*(i%3+2)+r*math.cos(a),y*.05*(i%3+2)+r*math.sin(a)) for x,y in ring(60)],(150,226,246),o=1,soft=.5)
    for i,(x,y,a) in enumerate(around(10,124,.3)):
        if i%2: f.put(smooth(star(x,y,19,.45),3),(O,P)[i//2%2],o=2,drop=.6)
        else: f.put(turned(scallop(9,6,9),x,y,a),(255,206,206),o=2,drop=.6); f.put(turned(fat([(0,-9),(0,9)],1.6),x,y,a),(214,130,140),o=0,soft=0)
    f.shade(); b=h.bits[0]
    for p,w in(([(0,48),(-2,10),(0,-34)],11),([(-1,26),(-18,6),(-22,-18)],9),([(0,16),(17,-2),(22,-24)],9),([(-14,10),(-32,4)],7),([(12,2),(32,2)],7)): b.put(fat(p,w)+[],(255,110,120),o=2.6)
    for x,y in((0,-36),(-22,-20),(22,-26),(-34,4),(34,2)): b.put(oval(x,y,7),(255,110,120),o=0,soft=.4)
    c=h.bits[1]; [c.put(fat([(x+6*math.sin(t*.9+x),48-t*9*k) for t in range(0,10)],(12,2)),q,o=2.4) for x,k,q in((-16,.8,(66,170,100)),(16,.9,(66,170,100)),(0,1.05,(98,200,110)))]
    d=h.bits[2]; d.put([(18,10),(44,-10),(40,10),(44,32)],O,o=2.6); d.put(oval(-6,10,30,21),O,o=3); d.put(fat([(4,-9),(8,10),(4,29)],8),WHITE,o=0,soft=0); d.put(oval(-20,5,6),WHITE); d.put(oval(-21,5,3),INK,o=0); d.put(smooth([(-6,-10),(8,-24),(12,-8)]),O); bubble(h.bits[3]); return h
def rainbow():
    h=Hole(); f=h.f
    for r,c in((150,R),(142,O),(134,Y),(126,G),(118,B),(110,V)): f.put(ring(r),c,o=1.6 if r==150 else 0,soft=.25)
    f.pit((150,214,255),(60,90,190))
    for x,y,a in around(10,146,.3): [f.put(oval(x+p,y+q,s),WHITE,o=2 if s>10 else 0,soft=.6) for p,q,s in((-10,3,11),(10,4,11),(0,-3,14))]
    f.shade(); cloud(h.bits[0]); b=h.bits[1]
    for r,c in((42,R),(35,O),(28,Y),(21,G),(14,B)): b.put([(r*math.cos(t),40-r*1.5*math.sin(t)) for t in[i*math.pi/30 for i in range(31)]]+[(-r,48),(r,48)],c,o=2.6 if r==42 else 0,soft=.2)
    b.put([(7*math.cos(t),40-10*math.sin(t)) for t in[i*math.pi/20 for i in range(21)]]+[(-7,48),(7,48)],WHITE,o=1.4,soft=0); [b.put(oval(x,42,13,9),WHITE,o=2.4) for x in(-30,30)]
    c=h.bits[2]; [c.put(turned([(-5,-32),(5,-32),(0,-46)],0,8,i*45),O,o=2) for i in range(8)]; c.put([(x*.72,y*.72+8) for x,y in ring(37)],Y,o=3); [c.put(oval(s*9,4,3,5),INK,o=0) for s in(-1,1)]; c.put(fat([(x,13+6*math.cos(x/11.*1.57)) for x in range(-11,12,2)],3.4),INK,o=0,soft=0)
    h.bits[3].put(smooth([(0,34),(-34,2),(-30,-22),(-12,-28),(0,-14),(12,-28),(30,-22),(34,2)]),P,o=3); return h
def record():
    h=Hole(); f=h.f; f.put(ring(152),(44,40,56),drop=1)
    for r in range(146,100,-6): f.put(ring(r),(84,78,100),o=0,soft=0); f.put(ring(r-1.6),(44,40,56),o=0,soft=0)
    for a in(-.9,2.24): f.put([(150*math.cos(a),150*math.sin(a)),(150*math.cos(a+.3),150*math.sin(a+.3)),(100*math.cos(a+.3),100*math.sin(a+.3)),(100*math.cos(a),100*math.sin(a))],(122,116,146),o=0,soft=.6)
    f.put(ring(110),Y,o=2,soft=.4); f.pit((150,60,190),(30,14,60))
    for r in(84,66,48): f.put([(x,y+4) for x,y in wavy(r,3,8)],mix((150,60,190),WHITE,.12),o=0,soft=0); f.put([(x,y+5) for x,y in wavy(r-4,3,8)],mix((110,40,150),(30,14,60),(84-r)/50.),o=0,soft=0)
    f.shade(); note(h.bits[0],P); note(h.bits[1],B,True); note(h.bits[2],Y); note(h.bits[3],G); return h
def pumpkin():
    h=Hole(); f=h.f; f.put(scallop(132,20,10),(244,130,34),drop=1)
    for x,y,a in around(10,128): f.put(turned(fat([(-20,0),(18,0)],(3,5)),x,y,a),(206,94,20),o=0,soft=0)
    f.put(ring(108),(255,196,90),o=2); f.pit((255,186,60),(120,40,20))
    for i,(x,y,a) in enumerate(around(12,101,.1)): f.put(turned([(-12,-8),(12,-8),(9,17),(-9,17)] if i%2 else [(-12,-8),(12,-8),(0,22)],x,y,a+90),(244,130,34),o=2,clip=ring(104))
    f.shade(); 
    for b,k in((h.bits[0],0),(h.bits[1],1)):
        b.put(fat([(0,-12),(4,-34)],(12,8)),(110,150,60)); [b.put(oval(x,18,w,29),(244,130,34),o=2.8) for x,w in((-25,17),(25,17),(-11,18),(11,18),(0,14))]
        for s in(-1,1): b.put([(s*14-8,14),(s*14+8,14),(s*14,0)] if not k else ring(1),INK,o=0,soft=0) if not k else b.put([(x*.075+s*14,y*.075+8) for x,y in ring(100)],INK,o=0,soft=0)
        b.put([(-24,24),(-14,30),(-8,24),(0,31),(8,24),(14,30),(24,24),(14,39),(-14,39)] if not k else oval(0,31,9,11),INK,o=0,soft=0)
    g=h.bits[2]; g.put(smooth([(-26,46),(-26,-10),(0,-42),(26,-10),(26,46),(13,36),(0,46),(-13,36)],5),WHITE,o=3); [g.put(oval(s*9,-12,5,8),INK,o=0) for s in(-1,1)]; g.put(oval(0,8,6,8),INK,o=0)
    h.bits[3].put(smooth([(0,-6),(7,-18),(10,-6),(24,-22),(48,-14),(38,14),(24,6),(12,18),(0,26),(-12,18),(-24,6),(-38,14),(-48,-14),(-24,-22),(-10,-6),(-7,-18)],3),(70,54,100),o=2.6); [h.bits[3].put(oval(s*5,4,2.6),Y,o=0) for s in(-1,1)]; return h
def gears():
    h=Hole(); f=h.f; n=16; f.put([(q*math.cos(a),q*math.sin(a)) for i in range(n) for q,a in((134,(i-.3)*2*math.pi/n),(156,(i-.18)*2*math.pi/n),(156,(i+.18)*2*math.pi/n),(134,(i+.3)*2*math.pi/n))],(150,160,182),drop=1)
    f.put(ring(126),(178,188,208),o=1.6,soft=.6); [f.put(oval(x,y,6.5),(214,160,70),o=2) for x,y,a in around(12,116)]; f.pit((104,112,134),(26,24,42))
    for x,y,r in((-34,30,34),(38,-6,30),(-12,-44,24)): f.put([(x+r*q*math.cos(a),y+r*q*math.sin(a)) for i in range(9) for q,a in((.76,(i-.32)*.698),(1,(i-.2)*.698),(1,(i+.2)*.698),(.76,(i+.32)*.698))],(88,92,118),o=2,soft=.6); f.put(oval(x,y,r*.3),(40,38,60),o=1.4,soft=0)
    f.shade(); gear(h.bits[0],(214,160,70),1,6); gear(h.bits[1],(150,164,196),.8,14)
    b=h.bits[2]; b.put(fat([(0,48),(0,30),(-14,22),(14,12),(-14,2),(14,-8),(0,-16)],7),(170,180,200),o=2.4); b.put(oval(0,-26,20,14),R,o=2.8); gear(h.bits[3],(178,188,208),1); return h
def burrow():
    h=Hole(8); f=h.f
    for x,y,a in around(40,136): f.put(turned([(-6,-7),(-6,7),(20,h.r.uniform(-6,6))],x,y,a+h.r.uniform(-14,14)),h.r.choice(((98,192,84),(74,166,70))),o=1.6)
    f.put(wavy(136,4,13),(88,180,78),o=0,soft=0)
    for i,(x,y,a) in enumerate(around(20,114)): f.put(blob(x,y,17,i,7,.2),((160,108,68),(138,90,56))[i%2],o=2,drop=.4)
    f.pit((138,90,56),(36,20,26))
    for i in range(6): a=.5+i*1.05; f.put(turned(fat([(0,0),(12,4),(22,-3)],(5,1)),-96*math.cos(a),-96*math.sin(a),math.degrees(a)),(206,164,110),o=1.2,clip=ring(101))
    f.shade(); b=h.bits[0]
    for s in(-1,1): b.put(oval(s*13,-18,10,29,s*8),(214,206,214),o=2.8); b.put(oval(s*13,-16,5,21,s*8),(255,170,196),o=0)
    b.put(smooth([(-28,48),(-28,20),(-16,6),(16,6),(28,20),(28,48)]),(214,206,214),o=2.8); [b.put(oval(s*11,22,4,6),INK,o=0) for s in(-1,1)]; b.put(oval(0,33,5,4),(255,130,160),o=1.4); b.put([(-5,40),(5,40),(5,48),(-5,48)],WHITE,o=1.2,soft=0)
    c=h.bits[1]; [c.put(fat([(0,-2),(x*.5,-24),(x,-42)],(8,5)),G,o=2.2) for x in(-15,15,0)]; c.put(smooth([(-17,-4),(0,-10),(17,-4),(8,34),(0,50),(-8,34)]),O,o=3); [c.put(fat([(x,y),(x+11,y+1)],2.4),(206,96,20),o=0,soft=0) for x,y in((-13,6),(1,16),(-8,26))]
    d=h.bits[2]; [d.put(fat([(x*.3,48),(x*.6,20),(x,48-t)],(13,1)),(98,192,84),o=2.2) for x,t in((-28,50),(28,48),(-10,72),(12,78))]; h.bits[3].put(blob(0,0,30,4,7,.2),(150,100,62),o=3); return h
def mouth():
    h=Hole(); f=h.f; f.put(smooth([(150*math.cos(a)*(1.02),(128+12*abs(math.cos(a)))*math.sin(a)+(14*math.exp(-(math.cos(a)/.16)**2) if math.sin(a)<0 else 0)) for a in[i*2*math.pi/60 for i in range(60)]],3),(232,48,72),drop=1)
    f.put(fat([(-116,68),(-60,112),(0,122)],(3,9)),(255,150,164),o=0,soft=0); f.pit((140,24,50),(44,8,28)); f.put(smooth([(-54,92),(-58,40),(-26,14),(0,24),(26,14),(58,40),(54,92),(0,104)]),(255,124,146),o=2.4,clip=ring(100)); f.put(fat([(0,30),(0,92)],4),(220,84,110),o=0,soft=0)
    for i in range(7): a=math.pi*(1.14+i*.12); f.put(turned(smooth([(-14,-10),(14,-10),(13,16),(0,20),(-13,16)],4),98*math.cos(a),98*math.sin(a),math.degrees(a)+90),(255,252,240),o=2,clip=ring(101))
    for i in range(6): a=math.pi*(.2+i*.12); f.put(turned(smooth([(-12,-10),(12,-10),(11,10),(0,14),(-11,10)],4),98*math.cos(a),98*math.sin(a),math.degrees(a)+90),(255,252,240),o=2,clip=ring(101)) if i in(0,1,4,5) else None
    f.shade(); b=h.bits[0]
    b.put([(x,y+4) for x,y in ring(36)],WHITE,o=3); b.put(oval(3,10,18),(80,170,236),o=2); b.put(oval(4,12,9),INK,o=0); b.put(oval(-2,4,5),WHITE,o=0,soft=0); b.put([(36*math.cos(t),4+36*math.sin(t)) for t in[math.pi*(1.08+i*.042) for i in range(21)]],(150,214,110),o=2.4)
    c=h.bits[1]; c.put(smooth([(-24,-12),(-12,-22),(0,-14),(12,-22),(24,-12),(24,12),(15,46),(6,20),(-6,20),(-15,46),(-24,12)],5),(255,252,240),o=3)
    d=h.bits[2]; d.put(smooth([(-40,18),(-16,0),(0,8),(16,0),(40,18),(18,40),(-18,40)]),(232,48,72),o=3); d.put(fat([(-30,19),(0,24),(30,19)],5),(110,14,40),o=0,soft=0); [h.bits[3].put(oval(x,y,w),(232,48,72),o=0) for x,y,w in()]
    h.bits[3].put(smooth([(-44,0),(-16,-24),(0,-14),(16,-24),(44,0),(18,26),(-18,26)]),(255,90,130),o=3); h.bits[3].put(fat([(-32,0),(0,5),(32,0)],5),(140,20,56),o=0,soft=0); return h
def bath():
    h=Hole(3); f=h.f
    for i,(x,y,a) in enumerate(around(20,130)): f.put(oval(x,y,21+h.r.uniform(-4,5)),(236,248,255),o=1.8,soft=.7)
    for i,(x,y,a) in enumerate(around(26,114,.1)): f.put(oval(x,y,15+h.r.uniform(-3,3)),(246,252,255),o=1.4,soft=.6)
    f.pit((130,214,246),(30,96,170))
    for i in range(26): a=i*2.4; r=h.r.uniform(30,146); s=h.r.uniform(5,12); c=h.r.choice(((255,206,236),(206,226,255),(214,255,240))); f.put(oval(r*math.cos(a),r*math.sin(a),s),c,o=1.2,soft=.8); f.put(oval(r*math.cos(a)-s*.35,r*math.sin(a)-s*.35,s*.24),WHITE,o=0,soft=0)
    f.shade(); b=h.bits[0]; b.put(smooth([(-40,14),(-26,18),(-8,14),(4,4),(30,12),(28,36),(0,46),(-28,38)]),Y,o=3); b.put(oval(12,-10,20),Y,o=3); b.put(smooth([(26,-10),(46,-12),(46,-2),(28,0)]),O,o=2.4); b.put(oval(17,-15,4),INK,o=0); b.put(smooth([(-22,20),(2,18),(-4,32),(-18,32)]),(255,190,40),o=1.6)
    c=h.bits[1]; [c.put(oval(x,y,s),(240,250,255),o=2.4,soft=.8) for x,y,s in((-22,32,17),(22,33,16),(0,30,20),(-10,10,15),(12,12,14),(0,-6,12))]; d=h.bits[2]; d.put(ring(1),B,o=0); d.put([(x*.78,y*.78+16) for x,y in ring(36)],(178,226,255),o=3); d.put(oval(-9,6,7,5,-40),WHITE,o=0,soft=0); d.put([(x*.36+18,y*.36-26) for x,y in ring(36)],(255,206,236),o=2.6); bubble(h.bits[3]); return h
def treasure():
    h=Hole(11); f=h.f; f.put(wavy(142,6,9),(236,200,130),drop=.8,soft=.6)
    for i in range(54): a=i*2.4; r=h.r.uniform(108,140); f.put(oval(r*math.cos(a),r*math.sin(a),12,9.5,h.r.uniform(-40,40)),(255,200,50) if i%3 else (255,222,96),o=1.8,drop=.5); 
    f.pit((214,164,70),(70,36,24))
    for i,(x,y,a) in enumerate(around(9,122,.2)): c=(R,B,G,V)[i%4]; f.put(turned([(-9,-10),(9,-10),(14,-1),(0,14),(-14,-1)],x,y,a),c,o=2,drop=.6); f.put(turned([(-5,-3),(5,-3),(0,11)],x,y,a),mix(c,WHITE,.45),o=0,soft=0)
    f.shade(); b=h.bits[0]; b.put([(-36,14),(36,14),(32,47),(-32,47)],(166,104,58),o=3); b.put(smooth([(-36,8),(-34,-16),(-18,-28),(18,-28),(34,-16),(36,8)],4),(186,120,66),o=3); [b.put(oval(x,9,9,6),(255,206,60),o=2) for x in(-24,-8,8,24)]
    for x in(-22,22): b.put([(x-4,14),(x+4,14),(x+4,47),(x-4,47)],(255,206,60),o=1.4); b.put([(x-4,-25),(x+4,-25),(x+4,2),(x-4,2)],(255,206,60),o=1.4)
    b.put([(-7,16),(7,16),(7,32),(-7,32)],(255,226,110),o=1.8); b.put(oval(0,23,3),INK,o=0)
    c=h.bits[1]; [c.put(oval(x,y,17,7),(255,206,60),o=2.2) for x,y in((-15,42),(17,42),(0,34),(-3,26),(1,18),(-1,10))]; gem(h.bits[2],(80,190,250)); coin(h.bits[3]); return h
def storm():
    h=Hole(12); f=h.f
    for c,r,s in(((92,96,130),132,27),((122,128,166),120,22)): [f.put(oval(x,y,s+h.r.uniform(-4,4)),c,o=2,drop=.4) for x,y,a in around(15,r,r)]
    f.put(ring(112),(122,128,166),o=0,soft=0); f.pit((86,100,170),(20,20,54))
    for j in range(2): f.put(fat([((12+t*13)*math.cos(t+j*3.14),(12+t*13)*math.sin(t+j*3.14)) for t in[i*.12 for i in range(56)]],(3,13)),(120,140,210),o=0,soft=.4,clip=ring(98))
    for x,y,a in around(7,126,.4): f.put(turned([(3,-22),(-11,3),(-2,3),(-7,22),(12,-5),(3,-5),(10,-22)],x,y,a+90),Y,o=2,drop=.6)
    f.shade(); cloud(h.bits[0],(140,146,184),2,.95); [h.bits[0].put(turned(oval(0,0,3,7),x,y,12),(110,206,240),o=1.4) for x,y in((-24,32),(0,38),(24,32))]; bolt(h.bits[1]); cloud(h.bits[2],(112,116,154),-8,.8); h.bits[2].put([(2,4),(-14,28),(-2,28),(-8,48),(16,18),(4,18),(12,4)],Y,o=2.4); bolt(h.bits[3],(255,236,130)); return h
def paint():
    h=Hole(13); f=h.f; C=(R,Y,B,G,P,O,V)
    for i,(x,y,a) in enumerate(around(14,122)):
        P2=[]; r=h.r
        for j in range(9): t=j*.698; l=r.uniform(24,40); P2+=[(x+17*math.cos(t-.28),y+17*math.sin(t-.28)),(x+l*math.cos(t-.08),y+l*math.sin(t-.08)),(x+l*math.cos(t+.08),y+l*math.sin(t+.08))]
        f.put(smooth(P2,4),C[i%7],o=1.8,drop=.4)
    f.pit((250,250,255),(90,80,130))
    for i in range(7): f.put(fat([((20+t*12)*math.cos(t+i*.898),(20+t*12)*math.sin(t+i*.898)) for t in[j*.13 for j in range(52)]],(5,17)),C[i],o=0,soft=.4,clip=ring(99))
    f.put(oval(0,0,24),(60,50,90),o=0,soft=0); f.shade(); b=h.bits[0]
    b.put([(-25,-6),(25,-6),(22,47),(-22,47)],(206,212,226),o=3); b.put(oval(0,-6,25,8),B,o=2.4); b.put(smooth([(-24,-4),(-8,-2),(-8,24),(-14,30),(-18,22),(-20,8)]),B,o=1.6); b.put(fat([(25*math.cos(t),-8-30*math.sin(t)) for t in[i*math.pi/16 for i in range(17)]],3.4),(150,156,176),o=1.4)
    c=h.bits[1]; c.put(turned([(-5,4),(5,4),(4,46),(-4,46)],0,0,14),(206,140,76),o=2.4); c.put(turned([(-9,-10),(9,-10),(7,6),(-7,6)],0,0,14),(190,196,212),o=2.4); c.put(turned(smooth([(-10,-10),(-11,-26),(0,-46),(11,-26),(10,-10)],5),0,0,14),R,o=2.6)
    d=h.bits[2]; d.put([(-25,-6),(25,-6),(22,47),(-22,47)],(206,212,226),o=3); d.put(oval(0,-6,25,8),P,o=2.4); d.put(smooth([(4,-2),(22,-4),(20,14),(16,34),(10,38),(7,18)]),P,o=1.6); splotch(h.bits[3],WHITE,6); return h
def party():
    h=Hole(14); f=h.f; C=(R,Y,B,G,P,O,V); f.put(scallop(138,13,20),(255,250,240),drop=1); f.put(ring(130),P,o=2,soft=.5)
    for i in range(24): a=i*2*math.pi/24; f.put([(129*math.cos(a),129*math.sin(a)),(129*math.cos(a+.13),129*math.sin(a+.13)),(100*math.cos(a+.23),100*math.sin(a+.23)),(100*math.cos(a+.1),100*math.sin(a+.1))],(255,196,222),o=0,soft=0)
    f.pit((255,216,110),(170,60,110))
    for i in range(60): a=i*2.4; r=h.r.uniform(20,150); f.put(turned([(-4,-2.5),(4,-2.5),(4,2.5),(-4,2.5)],r*math.cos(a),r*math.sin(a),h.r.uniform(0,180)),C[i%7],o=.8,soft=0)
    f.shade(); balloon(h.bits[0],R); b=h.bits[1]; b.put([(-28,6),(28,6),(28,47),(-28,47)],B,o=3); b.put([(-33,-6),(33,-6),(33,9),(-33,9)],(96,176,255),o=2.8); b.put([(-6,-6),(6,-6),(6,47),(-6,47)],Y,o=1.6); [b.put(smooth([(0,-6),(s*10,-28),(s*28,-26),(s*24,-10)]),Y,o=2.4) for s in(-1,1)]; b.put(oval(0,-9,7),Y)
    balloon(h.bits[2],V); h.bits[3].put(turned([(-26,-15),(26,-15),(26,15),(-26,15)],0,0,20),WHITE,o=3); return h
def drain():
    h=Hole(); f=h.f; f.put(wavy(150,8,9),(236,250,255),soft=.7); f.put(wavy(140,7,9),(96,196,236),soft=.5)
    for i in range(5): f.put(fat([((14+t*23)*math.cos(t+i*1.257),(14+t*23)*math.sin(t+i*1.257)) for t in[j*.1 for j in range(54)]],(3,15)),((206,240,255),(60,150,214))[i%2],o=0,soft=.4)
    f.put(ring(34),(190,198,214),o=2); f.put(ring(26),(30,36,60),o=1.4,soft=0)
    for t in range(4): f.put(turned(fat([(-25,0),(25,0)],5),0,0,t*45),(190,198,214),o=1,soft=0)
    for b in h.bits: drop(b,(110,206,240))
    return h
def roulette():
    """Only from the slot machine."""
    h=Hole(21); f=h.f; f.put(ring(158),(150,88,46),drop=1); f.put(ring(150),(178,108,58),o=0,soft=.6); f.put(ring(144),(255,200,70),o=1.6,soft=.4); n=20
    for i in range(n):
        a=i*2*math.pi/n; b=a+2*math.pi/n; P=[(139*math.cos(a+(b-a)*t/4),139*math.sin(a+(b-a)*t/4)) for t in range(5)]+[(112*math.cos(b-(b-a)*t/4),112*math.sin(b-(b-a)*t/4)) for t in range(5)]
        f.put(P,(44,160,88) if i==0 else ((226,48,56),(44,40,56))[i%2],o=1,soft=.25)
        f.put(oval(125.5*math.cos(a+math.pi/n),125.5*math.sin(a+math.pi/n),5,3,math.degrees(a+math.pi/n)),WHITE,o=0,soft=0)
    f.put(ring(111),(255,200,70),o=1.6,soft=.4); f.pit((176,104,54),(44,18,20))
    for i in range(8): a=i*math.pi/4; f.put(fat([(96*math.cos(a),96*math.sin(a)+3),(58*math.cos(a),58*math.sin(a)+7)],(5,3)),(255,200,70),o=0,soft=.3,clip=ring(100))
    f.shade(); f.put(ring(8.5),WHITE,o=1.6,drop=.8) if 0 else f.put([(x+118,y-44) for x,y in ring(9)],WHITE,o=1.6,drop=.8)
    for b,c in((h.bits[0],(226,48,56)),(h.bits[1],(52,128,226))):
        b.put(ring(37),c,o=3)
        for i in range(6): t=i*math.pi/3; b.put(turned([(27,-6),(36,-7),(36,7),(27,6)],0,0,math.degrees(t)),WHITE,o=0,soft=0)
        b.put(ring(23),(255,246,224),o=1.8,soft=.4); b.put([(0,-15),(11,0),(0,15),(-11,0)],c,o=0,soft=0)
    b=h.bits[2]; b.put(turned([(-27,-27),(27,-27),(27,27),(-27,27)],0,4,14),WHITE,o=3); [b.put(oval(*turned([(x,y)],0,4,14)[0],6),INK,o=0,soft=0) for x,y in((-14,-14),(0,0),(14,14),(14,-14),(-14,14))]
    b=h.bits[3]; b.put(turned([(-22,-33),(22,-33),(22,33),(-22,33)],0,0,-12),(255,253,246),o=3); b.put(turned(smooth([(0,-10),(8,-18),(17,-12),(15,0),(0,18),(-15,0),(-17,-12),(-8,-18)]),0,0,-12),(226,48,56),o=0,soft=.4); return h
ALL=[roulette,drain,flowers,lily,pie,donut,space,candy,snow,lava,sea,rainbow,record,pumpkin,gears,burrow,mouth,bath,treasure,storm,paint,party]
if __name__=='__main__':
    out=sys.argv[1] if len(sys.argv)>1 else 'assets/toons/accessories/holes'
    for f in ALL:
        if len(sys.argv)<3 or f.__name__ in sys.argv[2:]: f().save(out,f.__name__)
