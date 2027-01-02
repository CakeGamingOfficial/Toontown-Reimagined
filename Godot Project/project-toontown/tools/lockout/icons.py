"""Draws the battle badges of The Lockout the way The Pressure Point's are drawn: icons.py assets/gui/effects [a sheet to look at]"""
import sys,os,math
H=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pressure_point','icons.py'); SRC=open(H,encoding='utf-8').read(); exec(SRC[:SRC.index("im=disc((122,60,16)")])      # the same gear and ink
G,GD,GL,ST,SL=(232,178,76,255),(168,112,40,255),(255,222,134,255),(178,192,214,255),(226,234,244,255)
def box(d,x0,y0,x1,y1,r,c): d.rounded_rectangle(P((x0,y0),(x1,y1)),r*K,fill=c) if hasattr(d,'rounded_rectangle') else d.rectangle(P((x0,y0),(x1,y1)),fill=c)
def padlock(d,x,y,s,up=0,turn=0):
    w=34*s; cy=y-22*s-up*s
    d.arc(P((x-w*.72+turn,cy-w*.95),(x+w*.72+turn,cy+w*.5)),180,360,fill=ST,width=int(11*s*K)); d.rectangle(P((x-w*.72+turn,cy-w*.25),(x-w*.72+turn+11*s,y-14*s-(up*s if turn else 0))),fill=ST); d.rectangle(P((x+w*.72+turn-11*s,cy-w*.25),(x+w*.72+turn,y-14*s-up*s*.4)),fill=ST)
    box(d,x-w,y-20*s,x+w,y+34*s,8*s,GD); box(d,x-w+3*s,y-17*s,x+w-3*s,y+30*s,7*s,G); d.rectangle(P((x-w+9*s,y-13*s),(x+w-9*s,y-8*s)),fill=GL)
    C(d,x,y+2*s,8*s,INK); d.polygon(P((x-4*s,y+4*s),(x+4*s,y+4*s),(x+8*s,y+22*s),(x-8*s,y+22*s)),fill=INK)
def key(d,x,y,s,a,c=G,h=GL):
    u,v=math.cos(a),math.sin(a); f=lambda p,q:(x+(p*u-q*v)*s,y+(p*v+q*u)*s)
    d.polygon(P(f(10,-5),f(62,-5),f(62,5),f(10,5)),fill=c); d.polygon(P(f(44,5),f(52,5),f(52,18),f(44,18)),fill=c); d.polygon(P(f(54,5),f(62,5),f(62,22),f(54,22)),fill=c); C(d,*(f(0,0)+(19*s,c))); C(d,*(f(-2,-2)+(14*s,h))); C(d,*(f(0,0)+(8*s,INK)))
im=disc((70,44,10),(232,178,84)); draw(im,lambda d:padlock(d,128,136,1.35)); S.append(save(im,'lock_up'))
im=disc((96,12,18),(222,92,52)); draw(im,lambda d:[padlock(d,94,122,.78),padlock(d,162,122,.78),padlock(d,128,158,.86)]); S.append(save(im,'under_lock'))
im=Image.open(D+'/toon.png').convert('RGBA').resize((N,N),Image.LANCZOS)
def lost(d):
    d.arc(P((88,70),(168,150)),0,360,fill=ST,width=8*K)
    for k,(a,c,h) in enumerate(((.5,G,GL),(1.2,ST,SL),(1.95,(206,126,72,255),(240,180,120,255)),(2.7,G,GL))): key(d,128+40*math.cos(a),110+40*math.sin(a),.72,a,c,h)
draw(im,lost); S.append(save(im,'lost_keys'))
def bolt(d): box(d,70,104,186,146,10,(126,142,170,255)); box(d,60,112,204,138,8,ST); d.rectangle(P((70,116),(196,122)),fill=SL); box(d,86,94,116,156,6,G); box(d,144,94,174,156,6,G); [C(d,x,y,4.5,GD) for x in(101,159) for y in(102,148)]; box(d,122,84,136,118,5,GD); C(d,129,82,11,GL)
im=disc((96,12,18),(222,60,44)); draw(im,bolt); S.append(save(im,'dead_bolt'))
if len(sys.argv)>2:
    q=Image.new('RGB',(1024,256),(120,150,120)); [q.paste(x,(i*256,0),x) for i,x in enumerate(S)]; q.save(sys.argv[2])
