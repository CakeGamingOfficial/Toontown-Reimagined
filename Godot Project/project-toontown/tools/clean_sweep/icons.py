"""Draws the battle badges of The Clean Sweep the way The Pressure Point's are drawn: icons.py assets/gui/effects [a sheet to look at]"""
import sys,os,math
H=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','pressure_point','icons.py'); SRC=open(H,encoding='utf-8').read(); exec(SRC[:SRC.index("im=disc((122,60,16)")])      # the same gear, clouds and ink
G1,G2=(176,170,164,255),(128,122,120,255); R_=lambda d,a,b,c:d.rectangle(P(a,b),fill=c)
def mound(d,x,y,s):
    for a,b,r in((-26,8,18),(0,-4,26),(26,8,18),(-10,12,20),(12,12,20)): C(d,x+a*s,y+b*s,r*s,G2)
    for a,b,r in((-27,5,15),(-1,-8,22),(25,5,15),(-10,9,17),(11,9,17)): C(d,x+a*s,y+b*s,r*s,G1)
    d.rectangle(P((x-50*s,y+20*s),(x+50*s,y+42*s)),fill=(0,0,0,0))
    C(d,x-14*s,y+4*s,6*s,(214,160,62,255)); C(d,x-14*s,y+4*s,2.5*s,INK); C(d,x+16*s,y-2*s,5*s,(150,160,180,255))
def broom(d,x,y,s,a):
    u,v=math.cos(a),math.sin(a); f=lambda p,q:(x+(p*u-q*v)*s,y+(p*v+q*u)*s)
    d.polygon(P(f(-4,-64),f(4,-64),f(4,6),f(-4,6)),fill=(206,142,76,255)); d.polygon(P(f(-34,2),f(34,2),f(34,18),f(-34,18)),fill=(212,66,48,255))
    for k in range(8): e=-34+k*8.5; d.polygon(P(f(e,18),f(e+8.5,18),f((e+8.5)*1.18,46-(k%3)*4),f(e*1.18,46-(k%2)*4)),fill=((236,186,102,255),(204,146,66,255))[k%2])
im=disc((84,58,40),(196,156,110)); draw(im,lambda d:mound(d,128,132,1.25)); S.append(save(im,'dust_up'))
def swept(d): C(d,128,112,38,(160,156,154,255)); R_(d,(98,132),(158,172),(160,156,154,255)); [C(d,128+e*16,108,9,(255,250,230,255)) for e in(-1,1)]; [C(d,128+e*14,110,4,INK) for e in(-1,1)]; d.polygon(P((96,90),(122,102),(120,94)),fill=INK); d.polygon(P((160,90),(134,102),(136,94)),fill=INK); R_(d,(110,136),(146,148),INK); [R_(d,(112+k*9,138),(118+k*9,146),(230,230,224,255)) for k in range(4)]; C(d,84,166,16,G1); C(d,172,166,16,G1)
im=disc((96,12,18),(214,90,60)); draw(im,swept); S.append(save(im,'swept_up'))
im=disc((96,12,18),(214,90,60)); draw(im,lambda d:[mound(d,92,158,.62),broom(d,146,122,1.05,.62)]); S.append(save(im,'clean_sweep'))
def spring(d):
    d.rounded_rectangle(P((92,104),(164,178)),16*K,fill=(206,62,46,255)) if hasattr(d,'rounded_rectangle') else d.rectangle(P((92,104),(164,178)),fill=(206,62,46,255)); R_(d,(92,126),(164,134),(226,170,70,255)); C(d,112,152,8,INK); C(d,144,152,8,INK); C(d,112,152,4,(255,90,60,255)); C(d,144,152,4,(255,90,60,255)); cloud(d,128,88,1.1,(206,200,192,255),(150,144,138,255))
im=disc((70,40,10),(232,170,60)); draw(im,spring); S.append(save(im,'spring_clean'))
im=Image.open(D+'/toon.png').convert('RGBA').resize((N,N),Image.LANCZOS)
def achoo(d):
    C(d,100,116,34,(190,204,220,255)); C(d,112,98,9,(255,255,250,255)); C(d,114,98,4,INK); C(d,138,120,15,(232,120,110,255)); [d.polygon(P((92+k*8,134),(100+k*8,134),(103+k*10,156),(92+k*10,154)),fill=((236,186,102,255),(204,146,66,255))[k%2]) for k in range(6)]
    cloud(d,176,142,.72,(206,200,192,255),(150,144,138,255)); C(d,188,112,7,(206,200,192,255)); C(d,202,126,5,(206,200,192,255))
draw(im,achoo); S.append(save(im,'achoo'))
if len(sys.argv)>2:
    q=Image.new('RGB',(1280,256),(120,150,120)); [q.paste(x,(i*256,0),x) for i,x in enumerate(S)]; q.save(sys.argv[2])
