"""The pictures the Acorn Acres playground is painted with. They are pale, because every
model tints them: python textures.py "<project>/assets/neighborhoods/acorn_playground/tex" """
from PIL import Image,ImageDraw,ImageFilter
import random,math,sys
out=sys.argv[1]; N=512; Z=2; W=N*Z
def wrap(x,y,m=90):
    for ox in(-W,0,W):
        for oy in(-W,0,W):
            if -m<x+ox<W+m and -m<y+oy<W+m: yield x+ox,y+oy
def save(im,name): im.resize((N,N),Image.LANCZOS).save(out+'/'+name)
def leafpts(x,y,l,a,w=.42):
    c,s=math.cos(a),math.sin(a); q=[(0,-1),(w*.7,-.45),(w,.05),(w*.62,.6),(0,1),(-w*.62,.6),(-w,.05),(-w*.7,-.45)]
    return [(x+l*(u*c-v*s),y+l*(u*s+v*c)) for u,v in q]
def grass():
    R=random.Random(4); im=Image.new('RGB',(W,W),(136,186,78)); d=ImageDraw.Draw(im)
    for i in range(2600):
        x,y=R.uniform(0,W),R.uniform(0,W); l=R.uniform(16,34); a=R.uniform(-.5,.5); c=R.choice([(122,172,68),(150,198,88),(162,206,94),(130,180,74)])
        for X,Y in wrap(x,y): d.polygon([(X-4,Y),(X+4,Y),(X+l*math.sin(a),Y-l*math.cos(a))],fill=c)
    for i in range(17):
        x,y=R.uniform(0,W),R.uniform(0,W); l=R.uniform(15,22); a=R.uniform(0,6.28); c=R.choice([(233,152,58),(224,112,52),(240,190,76),(203,128,60)])
        for X,Y in wrap(x,y): d.polygon(leafpts(X+4,Y+6,l,a),fill=(112,154,64)); d.polygon(leafpts(X,Y,l,a),fill=c); d.line([leafpts(X,Y,l*.8,a)[0],leafpts(X,Y,l*1.25,a)[4]],fill=tuple(int(v*.78) for v in c),width=3)
    save(im,'grass.png')
def path():
    """packed earth with flat stones in it"""
    R=random.Random(9); im=Image.new('RGB',(W,W),(226,184,122)); d=ImageDraw.Draw(im)
    for i in range(500):
        x,y=R.uniform(0,W),R.uniform(0,W); r=R.uniform(10,46); c=R.choice([(232,192,130),(219,175,112),(236,198,138)])
        for X,Y in wrap(x,y): d.ellipse([X-r*1.5,Y-r*.6,X+r*1.5,Y+r*.6],fill=c)
    im=im.filter(ImageFilter.GaussianBlur(5)); d=ImageDraw.Draw(im); P=[]
    for i in range(900):
        x,y,r=R.uniform(0,W),R.uniform(0,W),R.uniform(34,84)
        if all(min(abs(x-a),W-abs(x-a))**2+min(abs(y-b),W-abs(y-b))**2>(r+q+16)**2 for a,b,q in P): P.append((x,y,r))
    for x,y,r in P:
        c=R.choice([(240,208,154),(232,196,140),(246,216,166)]); o=[(math.cos(k*.785)*r*R.uniform(.84,1.05),math.sin(k*.785)*r*R.uniform(.8,1.0)) for k in range(8)]
        for X,Y in wrap(x,y,110): d.polygon([(X+a*1.06,Y+b*1.06+5) for a,b in o],fill=(198,152,94)); d.polygon([(X+a,Y+b) for a,b in o],fill=c); d.line([(X+o[5][0]*.8,Y+o[5][1]*.8),(X+o[6][0]*.8,Y+o[6][1]*.8),(X+o[7][0]*.8,Y+o[7][1]*.8)],fill=tuple(min(255,v+10) for v in c),width=6)
    save(im.filter(ImageFilter.GaussianBlur(1.5)),'path.png')
def bark():
    R=random.Random(2); im=Image.new('RGB',(W,W),(226,220,214)); d=ImageDraw.Draw(im)
    for i in range(20):
        x0=W*(i+.5)/20; f,p,q=R.choice([1,2]),R.uniform(0,6.28),R.uniform(9,20); w=R.randint(8,18)
        L=[(x0+q*math.sin(2*math.pi*f*y/W+p)+7*math.sin(6*math.pi*y/W+p),y) for y in range(-20,W+40,20)]
        for ox in(-W,0,W): d.line([(x+ox+8,y) for x,y in L],fill=(248,244,238),width=w); d.line([(x+ox,y) for x,y in L],fill=(170,158,150),width=w)
    for i in range(7):
        x,y=R.uniform(0,W),R.uniform(0,W)
        for X,Y in wrap(x,y):
            for k,c in((44,(170,158,150)),(33,(232,226,220)),(21,(164,152,144)),(10,(214,206,200))): d.ellipse([X-k*.7,Y-k*1.2,X+k*.7,Y+k*1.2],fill=c)
    save(im.filter(ImageFilter.GaussianBlur(2)),'bark.png')
def leaves():
    """a puff of leaves"""
    R=random.Random(6); im=Image.new('RGB',(W,W),(214,208,200)); d=ImageDraw.Draw(im)
    for lay,(n,v) in enumerate(((330,222),(300,238),(230,252))):
        for i in range(n):
            x,y=R.uniform(0,W),R.uniform(0,W); l=R.uniform(36,56); a=R.uniform(-.9,.9)+(0 if R.random()<.8 else 3.1); k=v+R.randint(-9,9)
            for X,Y in wrap(x,y): d.polygon(leafpts(X+3,Y+9,l,a,.5),fill=(k-30,k-36,k-42)); d.polygon(leafpts(X,Y,l,a,.5),fill=(min(255,k),min(255,k-3),min(255,k-8)))
    save(im,'leaves.png')
def cap():
    """acorn cap scales"""
    im=Image.new('RGB',(W,W),(150,142,136)); d=ImageDraw.Draw(im); n=8; s=W/n; R=random.Random(3)
    for r in range(n*2+3,-3,-1):
        for c in range(-1,n+1):
            x=(c+(r%2)*.5+.5)*s; y=r*s/2; q=random.Random((r%(n*2))*31+c%n).randint(-10,10)
            for k,v in((1.0,168),(.86,222+q),(.5,240+q)): d.ellipse([x-s*.52*k,y-s*.62*k-s*.1*(1-k),x+s*.52*k,y+s*.62*k-s*.1*(1-k)],fill=(min(255,v),min(255,v-5),min(255,v-10)))
    save(im,'cap.png')
def planks():
    R=random.Random(5); im=Image.new('RGB',(W,W),(166,154,144)); d=ImageDraw.Draw(im); n=6; h=W/n
    for r in range(n):
        x=R.uniform(0,W*.5)
        for k in range(2):
            a=x+k*W/2; v=R.randint(222,246)
            for ox in(-W,0,W):
                d.rounded_rectangle([a+ox+5,r*h+5,a+ox+W/2-5,r*h+h-5],16,fill=(v,v-6,v-12))
                for q in range(4): y=r*h+h*(.2+.19*q); d.line([(a+ox+26+q*22,y),(a+ox+W/2-60+q*9,y+3)],fill=(v-20,v-28,v-36),width=5)
                for e in(24,W/2-24): d.ellipse([a+ox+e-7,r*h+h/2-7,a+ox+e+7,r*h+h/2+7],fill=(150,138,128))
    save(im.filter(ImageFilter.GaussianBlur(1)),'planks.png')
grass(); path(); bark(); leaves(); cap(); planks()
