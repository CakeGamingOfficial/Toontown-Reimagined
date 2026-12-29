"""Draws the street map cards for the 17 streets of the original game.

    python original_streets.py <project folder> <output folder> [zone ...]

Needs Pillow. original_streets.json holds the real streets, and read_original_streets.py
made it. SPAN is _CORNER in scenes/quests/quest_map.gd, so the arrow and the pins keep
their places. The brushes come from street_maps.py.
"""
import json,math,os,random,sys
from PIL import Image,ImageDraw,ImageFilter,ImageChops
import street_maps as sm
from street_maps import hx,sh,Card,N,SS,SIZE,words,finish
HERE=os.path.dirname(os.path.abspath(__file__))
SPAN={1100:(596.44,146.41,28.04,-421.99),1200:(34.28,-47.72,-464.52,-546.52),1300:(713.4,361.58,-83.6,-435.42),2100:(161.74,-59.99,-512.66,-734.39),2200:(1.82,335.42,-641.98,-308.38),2300:(870.22,536.17,-89.18,-423.23),3100:(535.65,267,59.25,-209.4),3200:(429.65,561.22,-31.95,99.62),3300:(461.5,467.35,-27.9,-22.05),4100:(-98.88,349.37,-658.68,-210.43),4200:(283.29,658.08,-289.51,85.28),4300:(801.29,430.99,-5.51,-375.81),5100:(760.09,526.24,-139.51,-373.36),5200:(781.22,476.96,-123.38,-427.64),5300:(203.72,429.17,-390.28,-164.83),9100:(279.35,111.66,-423.45,-591.14),9200:(420.82,204.72,-220.18,-436.28)}
SLUG={1:'donalds_dock',2:'toontown_central',3:'the_burrrgh',4:'minnies_melody_land',5:'daisys_garden',9:'donalds_dreamland'}
C=lambda s:[hx(c) for c in s.split()]
# walk, road, road edge, lawn, pond ground, edge of the card, roofs, shop roofs, shop walls
LOOK={
 2:dict(walk='f9dc7e',road='dfb98a',edge='b98a55',lawn='8ccf4e',pond='e9cf8d',lip='8a6a34',roof=C('f2a24a e8785a f4c04e 6cb65a ef9468 d9603f f6cf6a'),shop=C('d8433a 2fa36b e0719a f08a2c'),wall='fff0c8'),
 1:dict(walk='e0924e',road='c9744a',edge='8f4a2b',lawn='c9803f',pond='c9803f',lip='6b3a22',roof=C('d8553c e3a03f 5b9a6a b9784a c94b4b 4f8fa8 d9b05a'),shop=C('2fb0c4 2f9f6a d63f34 f0b53a'),wall='f6dfb4'),
 4:dict(walk='fbc987',road='e8977c',edge='b35f55',lawn='f6b765',pond='fbd9a0',lip='9a5148',roof=C('ef8fa8 7fb0e8 f3d56a d97ab8 f0a07a 9a8fe0 f6b7c6'),shop=C('d8436a 3f86d8 9a5fd0 f0b53a'),wall='fff2e0'),
 5:dict(walk='86cf55',road='b57a48',edge='7a4c28',lawn='6fbf45',pond='6fbf45',lip='3f7a2c',roof=C('e8c65a c9a0e0 6fb8d8 f08ab0 f0a86a 8fd0a0 d98ad0'),shop=C('c44fb0 7a5fd0 f0629a 3f9fd0'),wall='fdf0f6'),
 3:dict(walk='f2f9ff',road='93abc4',edge='5f7f9f',lawn='ffffff',pond='dcefff',lip='6f9cc4',roof=C('5fa8d8 7fc4c8 8f9fd8 4f8fc0 a8c8e8 6fb0b0 9a8fd0'),shop=C('2f7fc8 2fa0b0 6f5fc0 d8554a'),wall='eaf6ff'),
 9:dict(walk='a79ce4',road='56508c',edge='322d63',lawn='8f86d4',pond='b9b0ea',lip='37316e',roof=C('8f6fc8 e0b35a 5f8ad0 c98fc8 7f7fd8 c9a06a 5fb0b8'),shop=C('3f8fd8 d86aa8 e0a13c 4fb0a8'),wall='e6dcff')}
def text_board(d,box,t,size,fill,ink,face,edge,lw=11):
    d.rounded_rectangle(box,34,fill=face,outline=edge,width=13); a=(box[0]+box[2])/2; h=(box[3]-box[1])/len(t)
    for i,w in enumerate(t): words(d,a,box[1]+h*(i+.5)+(4 if len(t)>1 and i==0 else -2 if len(t)>1 else 0),w,size,fill,ink,lw)
def blank(w,h): im=Image.new('RGBA',(w,h),(0,0,0,0)); return im,ImageDraw.Draw(im)
def small(im,w): return im.resize((w,int(w*im.height/im.width)),Image.LANCZOS)
def town():
    im,d=blank(640,560); O,K=hx('f08a2c'),hx('7a3f12')
    for x in(120,520): d.ellipse((x-112,8,x+112,232),fill=O,outline=K,width=14); d.ellipse((x-62,58,x+62,182),fill=hx('f9b45c'))
    d.polygon([(320,70),(560,250),(520,300),(120,300),(80,250)],fill=O); d.line([(60,262),(320,66),(580,262)],fill=K,width=20,joint='curve')
    d.ellipse((268,140,372,244),fill=hx('ffe27a'),outline=K,width=11); d.polygon([(320+(40 if i%2==0 else 17)*math.sin(i*math.pi/5),192-(40 if i%2==0 else 17)*math.cos(i*math.pi/5)) for i in range(10)],fill=hx('d8433a'))
    text_board(d,(22,240,618,520),['TOONTOWN','CENTRAL'],104,hx('fff6e2'),hx('1f5f2c'),hx('5fbf45'),hx('2c6a24')); return small(im,118)
def dock():
    im,d=blank(560,560); R=hx('d8362f'); W=hx('fff6e2')
    d.ellipse((20,20,540,540),fill=hx('7a1f1a')); d.ellipse((34,34,526,526),fill=R)
    for a in range(4): d.pieslice((34,34,526,526),a*90+28,a*90+62,fill=W)
    d.ellipse((120,120,440,440),fill=hx('3f9fd8'),outline=hx('7a1f1a'),width=13); d.line((280,140,280,190),fill=W,width=18)
    text_board(d,(6,178,554,398),["DONALD'S",'DOCK'],92,W,hx('123f6a'),hx('2f7fc0'),hx('123f6a')); return small(im,108)
def garden():
    im,d=blank(600,600); P,K=hx('f788c0'),hx('9a2f6f')
    for g,c in((13,K),(0,P)):
        for i in range(6): a=i*math.pi/3+.52; x,y=300+158*math.cos(a),300+158*math.sin(a); r=128+g; d.ellipse((x-r,y-r,x+r,y+r),fill=c)
    for i in range(6): a=i*math.pi/3+.52; x,y=300+150*math.cos(a),300+150*math.sin(a); d.ellipse((x-74,y-74,x+74,y+74),fill=hx('fbb2d8'))
    d.ellipse((180,150,420,390),fill=hx('ffd94f'),outline=K,width=11)
    text_board(d,(14,218,586,440),['DAISY','GARDENS'],100,hx('fff6fb'),hx('7a1f5a'),hx('e0509c'),hx('7a1f5a')); return small(im,108)
def melody():
    im,d=blank(680,520); K=hx('5a1f5f'); d.rounded_rectangle((20,60,660,500),40,fill=hx('e06ab8'),outline=K,width=14)
    for i in range(9): x=56+i*63; d.rectangle((x,290,x+63,474),fill=hx('fffaf2'),outline=K,width=7)
    for i in(0,1,3,4,5,7): x=56+(i+1)*63; d.rectangle((x-19,290,x+19,398),fill=hx('3a2440'))
    d.ellipse((60,8,124,72),fill=hx('d8433a'),outline=K,width=8); d.ellipse((172,8,236,72),fill=hx('d8433a'),outline=K,width=8); d.ellipse((120,20,176,66),fill=hx('f6b53a'),outline=K,width=8)
    words(d,340,132,"MINNIE'S",96,hx('fff6fb'),K,11); words(d,340,228,'MELODYLAND',92,hx('fff6fb'),K,11); return small(im,118)
def brrrgh():
    im,d=blank(640,470); K=hx('1d3f86'); d.polygon([(320,8),(460,212),(180,212)],fill=hx('6f9fe8'),outline=K); d.line([(180,212),(320,8),(460,212)],fill=K,width=15,joint='curve'); d.polygon([(320,16),(372,92),(344,80),(320,104),(296,80),(268,92)],fill=hx('ffffff'))
    text_board(d,(20,186,620,410),["THE BRRRGH"],96,hx('ffffff'),K,hx('4f8fe0'),K,12)
    q=[(26,196)]+[(26+i*49,196+(26 if i%2 else 54)) for i in range(1,12)]+[(614,196),(600,176),(40,176)]; d.polygon(q,fill=hx('f4fbff'))
    for x in(90,190,300,420,540): d.polygon([(x-17,398),(x+17,398),(x,398+52)],fill=hx('dff3ff'),outline=K)
    return small(im,116)
def cogs(name):
    def make():
        im,d=blank(640,440); W,K=hx('9a6a3c'),hx('3f2714'); d.rectangle((292,300,348,436),fill=sh(W,.8),outline=K,width=9)
        d.polygon([(20,60),(610,30),(626,170),(34,196)],fill=W,outline=K); d.line([(20,60),(610,30),(626,170),(34,196),(20,60)],fill=K,width=12,joint='curve'); d.polygon([(46,196),(604,186),(616,330),(30,322)],fill=sh(W,1.12)); d.line([(46,196),(604,186),(616,330),(30,322),(46,196)],fill=K,width=12,joint='curve')
        for y in(82,140,238,290): d.line([(60,y),(580,y-8)],fill=sh(W,.86),width=5)
        words(d,320,112,'WARNING!!',104,hx('ffe27a'),K,11); words(d,322,258,name+' HQ',98,hx('fff6e2'),K,11); return small(im,118)
    return make
BADGE={'tt':town,'dd':dock,'dg':garden,'mm':melody,'br':brrrgh,'dl':sm.dream_sign,'sellhq':cogs('SELLBOT'),'lawhq':cogs('LAWBOT'),'cashhq':cogs('CASHBOT')}
def mask(s,polys,grow=0):
    m=Image.new('L',(N,N),0); d=ImageDraw.Draw(m)
    for t in polys: d.polygon([s.p(t[i],-t[i+1]) for i in range(0,len(t),2)],fill=255)
    m=m.filter(ImageFilter.MaxFilter(5))
    if grow:
        q=m.resize((N//4,N//4),Image.BILINEAR); k=max(1,int(grow*s.k/4)); q=q.filter(ImageFilter.MaxFilter(k*2+1)); m=ImageChops.lighter(m,q.resize((N,N),Image.BICUBIC).point(lambda v:255 if v>127 else 0))
    return m
def fill(s,m,c,under=None): s.im.paste(under if under else Image.new('RGBA',(N,N),c+(255,)),(0,0),m)
def ground(s,hood,c,road):
    """The colour of the pavement or the road with its little marks."""
    im=Image.new('RGBA',(N,N),c+(255,)); d=ImageDraw.Draw(im); R=random.Random(hood*7+road); u=s.k
    if hood==1:
        step=5*u; y=0
        while y<N: d.line((0,y,N,y),fill=sh(c,.86),width=max(2,int(.35*u))); y+=step
        for i in range(int((N/u)**2/90)): x=R.random()*N; y=int(R.random()*N/step)*step; d.line((x,y,x,y+step),fill=sh(c,.86),width=max(2,int(.35*u)))
    elif road or hood in(2,4,9):
        for i in range(int((N/u)**2/34)):
            x,y=R.random()*N,R.random()*N; w,h=R.uniform(1.4,3.0)*u,R.uniform(1.1,1.9)*u; d.rectangle((x,y,x+w,y+h),outline=sh(c,.93),width=max(2,int(.25*u))) if R.random()<.7 else d.rectangle((x,y,x+w,y+h),fill=sh(c,1.05))
    elif hood==5:
        for i in range(int((N/u)**2/16)): x,y=R.random()*N,R.random()*N; d.line((x,y,x+R.uniform(-.5,.5)*u,y-1.6*u),fill=sh(c,R.choice([.9,1.08])),width=max(2,int(.4*u)))
    elif hood==3:
        for i in range(int((N/u)**2/120)): x,y=R.random()*N,R.random()*N; r=R.uniform(.8,2.4)*u; d.arc((x-r,y-r*.6,x+r,y+r*.6),200,340,fill=hx('d3e6f6'),width=max(2,int(.45*u)))
    return im
def palm(s,x,z,r):
    s.line([(x+1,z+1),(x,z-r*.5)],hx('8a5a34'),1.5); a,b=s.p(x,z-r*.6)
    for i in range(7):
        t=i*math.pi*2/7+.3; g=r*s.k*1.15; p,q=math.cos(t),math.sin(t); s.d.polygon([(a,b),(a+p*g*.55-q*g*.2,b+q*g*.55+p*g*.2),(a+p*g,b+q*g+g*.16),(a+p*g*.55+q*g*.2,b+q*g*.55-p*g*.2)],fill=hx('3fa24a') if i%2 else hx('56bb58'))
    s.disc(x,z-r*.6,1.1,hx('7a4a22'))
def fir(s,x,z,r):
    a,b=s.p(x,z); g=r*s.k
    for y,w,c in((.35,1.0,'2f8a6a'),(-.2,.78,'3a9c78'),(-.7,.52,'4aae88')):
        s.d.polygon([(a-w*g,b+y*g),(a+w*g,b+y*g),(a,b+(y-1.0)*g)],fill=hx(c)); s.d.polygon([(a-w*g*.42,b+(y-.58)*g),(a+w*g*.42,b+(y-.58)*g),(a,b+(y-1.0)*g)],fill=hx('ffffff'))
def bush(s,x,z,r,c,dots,R):
    s.tree(x,z,c,r)
    for i in range(5 if dots else 0): t=R.uniform(0,6.28); g=r*R.uniform(.2,.75); s.disc(x+g*math.cos(t),z+g*math.sin(t),r*.17,R.choice(dots),1.5)
def tree(s,hood,x,z,r,R):
    if hood==1: palm(s,x,z,r)
    elif hood==3: fir(s,x,z,r)
    elif hood==2: bush(s,x,z,r,R.choice(C('4ea83a 5fb846 43983a')),C('e0503a') if R.random()<.35 else None,R)
    elif hood==4: bush(s,x,z,r,R.choice(C('f0913c e87a3a f2a84a')),None,R)
    elif hood==5: bush(s,x,z,r,R.choice(C('3f9a3c 4fae44')),C('fbd94f f788c0 ffffff e0629a'),R)
    else: bush(s,x,z,r,R.choice(C('3fa8a0 4f9ab8 58b89a')),None,R)
def house(s,q,h,roof,wall,ridge):
    s.block(q,h,roof,wall,ridge)
def shop(s,q,roof,wall,R):
    """A shop is a tall house with a striped awning over its door side."""
    cx,cz=sum(p[0] for p in q)/4,sum(p[1] for p in q)/4; long=math.hypot(q[1][0]-q[0][0],q[1][1]-q[0][1])>=math.hypot(q[2][0]-q[1][0],q[2][1]-q[1][1]); s.block(q,15,roof,wall,'b' if long else 'a')
    a,b=q[0],q[1]; n=max(4,int(math.hypot(b[0]-a[0],b[1]-a[1])/4)); L=math.hypot(b[0]-a[0],b[1]-a[1]) or 1; o=((a[0]+b[0])/2-cx,(a[1]+b[1])/2-cz); k=math.hypot(*o) or 1; o=(o[0]/k*4.5,o[1]/k*4.5)
    for i in range(n):
        f=lambda t,g:s.p(a[0]+(b[0]-a[0])*t+o[0]*g,a[1]+(b[1]-a[1])*t+o[1]*g,6-3*g); s.d.polygon([f(i/n,0),f((i+1)/n,0),f((i+1)/n,1),f(i/n,1)],fill=hx('fffaf0') if i%2 else roof)
    s.d.line([s.p(*p,15) for p in q+q[:1]],fill=sh(roof,.5),width=max(2,int(.8*s.k)),joint='curve')
def hq(s,q,roof=hx('f3d34b')):
    cx,cz=sum(p[0] for p in q)/4,sum(p[1] for p in q)/4; r=17; o=[(cx+r*math.cos(i*math.pi/8),cz+r*math.sin(i*math.pi/8)) for i in range(16)]; s.block(o,16,roof,hx('3f7fc4')); s.disc(cx,cz,r*.76,sh(roof,1.12),16,line=hx('b88a1e'),lw=.7); a,b=s.p(cx,cz,16); words(s.d,a,b,'HQ',int(17*s.k),(255,255,255),hx('b22f2a'),max(3,int(1.5*s.k)))
def street(zone,D):
    hood=zone//1000; K=LOOK[hood]; a,b,c,e=SPAN[zone]; sm.SPAN[zone]=((a+c)/2,-(b+e)/2,a-c); s=Card(zone); R=random.Random(zone); g=lambda k:hx(K[k])
    flats=[]; sea=Image.new("L",(N,N),0); floor=mask(s,D["road"]+D["walk"]+D["curb"]+D["grass"]+D["pond"]+D["keys"],3)
    if hood==1:   # The Dock's HQ stands in the water.
        for w in D['shop']:
            if 'hq' in w[1].lower(): a,b=s.p(w[5]-27,-w[6]-27); c,e=s.p(w[5]+27,-w[6]+27); ImageDraw.Draw(sea).rectangle((a,b,c,e),fill=255)
        floor=ImageChops.lighter(floor,sea.filter(ImageFilter.MaxFilter(9)))
    def on(m,x,z):
        a,b=map(int,s.p(x,z)); return 0<=a<N and 0<=b<N and m.getpixel((a,b))>127
    for f in D['flat']:
        p,q=(f[0],f[1]),(f[2],f[3]); L=math.hypot(q[0]-p[0],q[1]-p[1])
        if L<1 or f[4]<8 or 'fence' in str(f[6]): continue
        n=(-(q[1]-p[1])/L*10,(q[0]-p[0])/L*10);
        if not any(on(floor,(p[0]+q[0])/2+n[0]*t,-(p[1]+q[1])/2-n[1]*t) for t in(-.3,0,.3)): continue   # scenery that stands off by itself
        flats.append(([(p[0],-p[1]),(q[0],-q[1]),(q[0]+n[0],-q[1]-n[1]),(p[0]+n[0],-p[1]-n[1])],f))
    road,walk,lawn,water,pond=(mask(s,D[k]) for k in('road','walk','grass','water','pond')); curb=mask(s,D["curb"]); walk=walk if hood==4 else ImageChops.lighter(walk,mask(s,D["keys"])); keys=mask(s,D['keys']) if D["keys"] and hood==4 else None
    land=mask(s,D['road']+D['walk']+D['curb']+D['grass']+D['water']+D['pond']+D['keys']+[[v for p in q for v in(p[0],-p[1])] for q,f in flats],2)
    land=ImageChops.lighter(land,sea)
    fill(s,ImageChops.offset(land,0,int(4.5*s.k)),g('lip')); fill(s,land,sh(g('walk'),.8)); fill(s,walk,None,ground(s,hood,g('walk'),0)); fill(s,pond,None,ground(s,hood,g('pond'),0))
    fill(s,sea,hx("43aee0")); fill(s,lawn,None,ground(s,5 if hood in(2,5) else hood,g('lawn'),0))
    big=ImageChops.lighter(road,curb).filter(ImageFilter.MaxFilter(3)); fill(s,big,g('edge')); r=ImageChops.lighter(road,ImageChops.multiply(road,road)); fill(s,r,None,ground(s,hood,g('road'),1))
    if keys:
        fill(s,keys,hx('fffaf2'))
        for t in D['keys']:
            x,y=(t[0]+t[2]+t[4])/3,-(t[1]+t[3]+t[5])/3
        im=Image.new('RGBA',(N,N),hx('fffaf2')+(255,)); d=ImageDraw.Draw(im); u=int(3.2*s.k)
        for i in range(0,N//u+1): d.line((i*u,0,i*u,N),fill=hx('6a4a5a'),width=max(2,int(.4*s.k))); d.line((0,i*u,N,i*u),fill=hx('6a4a5a'),width=max(2,int(.4*s.k)))
        H=Image.new('RGBA',(N,N),hx('fffaf2')+(255,)); V=H.copy(); dh,dv=ImageDraw.Draw(H),ImageDraw.Draw(V); w=max(2,int(.4*s.k))
        for i in range(0,N//u+1):
            dh.line((i*u,0,i*u,N),fill=hx('6a4a5a'),width=w); dv.line((0,i*u,N,i*u),fill=hx('6a4a5a'),width=w)
        # Keys lie across the pavement, so look at which way each strip runs.
        for img,wide in((H,1),(V,0)):
            part=[t for t in D['keys'] if t[-1:] and strip(D['keys'],t)==wide]
            if part: fill(s,mask(s,part),None,img)
        for t in strips(D['keys']):
            x0,x1,y0,y1=t; long=x1-x0>y1-y0; n=int((x1-x0 if long else y1-y0)/3.2)
            for i in range(1,n):
                if i%7 in(3,0): continue
                if long: xx=x0+i*3.2; s.rect((xx-.95,xx+.95,-y1,-y1+(y1-y0)*.58),hx('3a2440'))
                else: yy=y0+i*3.2; s.rect((x0,x0+(x1-x0)*.58,-yy-.95,-yy+.95),hx('3a2440'))
    if D['water']:
        fill(s,water.filter(ImageFilter.MaxFilter(9)),hx('7a5634')); fill(s,water,hx('43aee0')); box=water.getbbox(); cx,cy=(box[0]+box[2])/2,(box[1]+box[3])/2; q=water.resize((N//4,N//4)).filter(ImageFilter.MinFilter(9)).resize((N,N),Image.BICUBIC).point(lambda v:255 if v>127 else 0); shift=ImageChops.multiply(q,ImageChops.offset(q,-int(2*s.k),-int(2*s.k))); fill(s,shift,hx('6fc9f2'))
        wx,wz=(cx-N/2)/s.k+s.x,(cy-N/2)/s.k+s.z
        for p in D['prop']:
            if p[0]=='fishing_spot': x,z=p[1],-p[2]; L=math.hypot(wx-x,wz-z) or 1; u,v=(wx-x)/L,(wz-z)/L; s.line([(x-u*3,z-v*3),(x+u*6,z+v*6)],hx('6f4526'),6.2); s.line([(x-u*2.4,z-v*2.4),(x+u*5.4,z+v*5.4)],hx('b98350'),4.8)
    roofs={}
    for q,f in flats:
        c=tuple(int(255*v) for v in f[5]) if f[5] else None
        # The wall's own color, brightened a little so that it reads from above.
        near=R.choice(K['roof'])
        if c: near=min(K['roof'],key=lambda t:sum((t[i]-c[i])**2 for i in range(3))) if R.random()<.55 else near
        s.add(max(p[1] for p in q),house,s,q,8 if f[4]<21 else 11,near,sh(near,.72),'a' if R.random()<.5 else 'b')
    for w in D['shop']:
        q=[(p[0],-p[1]) for p in w[3]]
        if not q: continue
        if 'hq' in w[1].lower(): s.add(max(p[1] for p in q)+2,hq,s,q); continue
        cx,cz=sum(p[0] for p in q)/4,sum(p[1] for p in q)/4; q=[(cx+max(-19,min(19,p[0]-cx)),cz+max(-19,min(19,p[1]-cz))) for p in q]; s.add(max(p[1] for p in q)+1,shop,s,q,K['shop'][len(w[2] or w[0])%4],g('wall'),R)
    seen=[]
    for p in D['prop']:
        n,x,z=p[0].lower(),p[1],-p[2]
        if not on(land,x,z) or any((x-u)**2+(z-v)**2<36 for u,v in seen): continue
        if 'tree' in n or 'minnie_planter' in n or 'flowerbox_yellow' in n or 'flowerbox_pink' in n:
            seen.append((x,z)); s.add(z,tree,s,hood,x,z,6.2 if 'large' in n or 'palm' in n or 'fat' in n else 5.0 if 'tree' in n else 3.8,R)
        elif n in('dd_barrel','prop_crate'):
            seen.append((x,z)); s.add(z,(lambda x=x,z=z:s.block([(x-2,z-2),(x+2,z-2),(x+2,z+2),(x-2,z+2)],3,hx('c98b4d'),hx('8a5a30'))))
        elif 'fountain' in n:
            seen.append((x,z)); s.add(z,(lambda x=x,z=z:(s.disc(x,z,8,hx('e8d6f0'),line=hx('8a6fb0'),lw=.7),s.disc(x,z,5.8,hx('6fc9f2')),s.disc(x,z,2.2,hx('ffffff'),2))))
        elif 'park_table' in n: s.add(z,(lambda x=x,z=z:s.block([(x-3,z-2),(x+3,z-2),(x+3,z+2),(x-3,z+2)],2,hx('e0b070'),hx('9a6a3c'))))
        elif 'snow_pile' in n and 'full' in n: s.add(z,(lambda x=x,z=z:(s.disc(x,z,4.6,hx('c9dff2')),s.disc(x-.6,z-.9,3.8,hx('ffffff')))))
    s.flush(); badges=[]
    for t in D['tunnel']:
        k=t[0].split('_')[1]; badges.append((BADGE[k],t[2],-t[3]))
    finish(s,badges,'%s_%d_english.png'%(SLUG[hood],zone))
def strips(tris):
    """Pairs of triangles back into the strips of keys they came from."""
    out=[]
    for t in tris:
        b=(min(t[0::2]),max(t[0::2]),min(t[1::2]),max(t[1::2]))
        if b not in out: out.append(b)
    return out
def strip(tris,t): return 1 if max(t[0::2])-min(t[0::2])>max(t[1::2])-min(t[1::2]) else 0
if __name__=='__main__':
    D=json.load(open(HERE+'/original_streets.json')); want=[int(z) for z in sys.argv[3:]] or sorted(SPAN)
    for z in want: street(z,D[str(z)])
