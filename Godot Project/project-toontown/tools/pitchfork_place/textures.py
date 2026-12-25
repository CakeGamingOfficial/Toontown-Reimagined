"""The three pictures this street needs that Haywire Highway did not have."""
from PIL import Image,ImageDraw,ImageFilter
import random,math,sys
out=sys.argv[1]; R=random.Random(7); N=512; Z=2
def bricks():
    im=Image.new('RGB',(N*Z,N*Z),(150,104,78)); d=ImageDraw.Draw(im); rows=8; cols=4; h=N*Z/rows; w=N*Z/cols
    for r in range(rows):
        for c in range(-1,cols+1):
            x=(c+(r%2)*.5)*w; seed=random.Random((r*31+((c+(0))%cols)*7+r%2)*13); k=seed.uniform(.86,1.08); base=seed.choice([(226,160,112),(216,142,98),(233,176,126),(207,134,96)]); col=tuple(min(255,int(v*k)) for v in base)
            d.rounded_rectangle([x+7,r*h+7,x+w-7,r*h+h-7],22,fill=col)
            d.line([(x+30,r*h+18),(x+w-30,r*h+18)],fill=tuple(min(255,v+18) for v in col),width=8); d.line([(x+30,r*h+h-17),(x+w-30,r*h+h-17)],fill=tuple(int(v*.86) for v in col),width=8)
            for _ in range(5): a=x+seed.uniform(.15,.85)*w; b=r*h+seed.uniform(.25,.75)*h; q=seed.uniform(3,8); d.ellipse([a-q*2,b-q,a+q*2,b+q],fill=tuple(int(v*.92) for v in col))
    im.resize((N,N),Image.LANCZOS).save(out+'/bricks.png')
def grass():
    im=Image.new('RGB',(N*Z,N*Z),(126,184,84)); d=ImageDraw.Draw(im)
    for i in range(2600):
        x,y=R.uniform(0,N*Z),R.uniform(0,N*Z); l=R.uniform(16,34); a=R.uniform(-.5,.5); c=R.choice([(112,170,74),(140,196,94),(150,204,102),(118,178,80)])
        for ox in(-N*Z,0,N*Z):
            for oy in(-N*Z,0,N*Z):
                if -40<x+ox<N*Z+40 and -40<y+oy<N*Z+40: d.polygon([(x+ox-4,y+oy),(x+ox+4,y+oy),(x+ox+l*math.sin(a),y+oy-l*math.cos(a))],fill=c)
    im.resize((N,N),Image.LANCZOS).save(out+'/grass.png')
def corn():
    W=N*Z; im=Image.new('RGBA',(W,W),(66,122,46,0)); d=ImageDraw.Draw(im)
    for layer,(n,dark) in enumerate([(11,.62),(9,.82),(8,1.0)]):
        for i in range(n):
            x=(i+.5+R.uniform(-.25,.25))*W/n; top=R.uniform(.1,.24)*W; g=lambda c:tuple(int(v*dark) for v in c)+(255,)
            for ox in(-W,0,W):
                X=x+ox; d.polygon([(X-11,W),(X+11,W),(X+6,top),(X-6,top)],fill=g((112,160,66)))
                q=random.Random(layer*50+i)
                for k in range(8):
                    y=top+40+k*(W-top)/8.4; s=1 if (k+i)%2 else -1; L=q.uniform(90,150); dr=q.uniform(20,90)
                    d.polygon([(X,y),(X+s*L*.45,y-46),(X+s*L,y+dr),(X+s*L*.42,y-14)],fill=g(q.choice([(92,150,58),(110,172,68),(78,134,52)])))
                if i%2==layer%2:
                    y=top+.27*W; s=1 if i%4<2 else -1; d.ellipse([X+s*16-16,y-54,X+s*16+16,y+34],fill=g((246,203,70))); d.polygon([(X,y+44),(X+s*40,y+4),(X+s*22,y+48)],fill=g((120,184,76)))
                for a in(-.6,-.3,0,.3,.6): d.line([(X,top+10),(X+70*math.sin(a),top-70*math.cos(a))],fill=g((226,188,96)),width=9)
    d.rectangle([0,int(W*.9),W,W],fill=None); im=im.resize((N,N),Image.LANCZOS); im.save(out+'/corn.png')
bricks(); grass(); corn()
