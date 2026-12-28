"""Draws the Cog props that carry printing: the check, the pink slip, the newspaper and the rest."""
import math,random
from PIL import Image,ImageDraw
from pictures import K,font,word
SPOTS={'check':(0,0,590,348),'pink':(0,356,590,704),'news':(600,0,1022,422),'legal':(600,430,930,990),'tomato':(0,712,330,1022),'keys':(340,712,590,906),'stamp':(340,914,590,1022),'secret':(934,430,1022,990)}
def sheet(n,col):
    x0,y0,x1,y1=SPOTS[n]; w,h=x1-x0,y1-y0; im=Image.new('RGBA',(w*K,h*K),col); return im,ImageDraw.Draw(im),w,h
def lines(d,x0,x1,ys,col,w=4,seed=1,short=.35):
    q=random.Random(seed)
    for i,y in enumerate(ys): d.line([x0*K,y*K,(x1-(x1-x0)*q.uniform(0,short))*K,y*K],fill=col,width=int(w*K))
def frame(d,b,col,w): d.line([(b[0]*K,b[1]*K),(b[2]*K,b[1]*K),(b[2]*K,b[3]*K),(b[0]*K,b[3]*K),(b[0]*K,b[1]*K)],fill=col,width=int(w*K))
def stamp(im,t,size,c,turn,col,box=None,edge=9):
    f=font(size); s=Image.new('RGBA',im.size,(0,0,0,0)); d=ImageDraw.Draw(s); w,h=im.size[0]/K,im.size[1]/K; L=t.split('\n')
    for i,x in enumerate(L): word(d,(w/2,h/2+(i-(len(L)-1)/2)*size*.92),x,size,col)
    if box: frame(d,(w/2-box[0]/2,h/2-box[1]/2,w/2+box[0]/2,h/2+box[1]/2),col,edge)
    s=s.rotate(turn,resample=Image.BICUBIC); im.paste(s,(int((c[0]-w/2)*K),int((c[1]-h/2)*K)),s)
def make(out):
    A=Image.new('RGBA',(1024*K,1024*K),(0,0,0,255)); put=lambda im,n:A.paste(im,(SPOTS[n][0]*K,SPOTS[n][1]*K))
    im,d,w,h=sheet('check',(206,240,214,255)); ink=(38,84,72,255)
    for y in range(-h,h,26): d.line([0,(y+h)*K,w*K,(y+h//2)*K],fill=(190,230,202,255),width=7*K)
    frame(d,(12,12,w-12,h-12),(70,150,120,255),6); word(d,(150,50),'COG NATIONAL BANK',30,ink); word(d,(520,50),'1313',32,ink)
    d.line([40*K,150*K,400*K,150*K],fill=ink,width=4*K); d.rectangle([430*K,104*K,556*K,156*K],fill=(255,255,255,255)); frame(d,(430,104,556,156),ink,4); word(d,(493,131),'$ 0.00',34,ink); word(d,(120,130),'PAY TO: YOU',28,ink)
    d.line([40*K,220*K,556*K,220*K],fill=ink,width=4*K); d.line([330*K,290*K,556*K,290*K],fill=ink,width=4*K); word(d,(180,300),'|: 0000 000 0 :|',28,ink)
    P=[(345+q*8,278-22*math.sin(q*1.1)*(1-q/30)) for q in range(24)]; d.line([(x*K,y*K) for x,y in P],fill=(40,60,170,255),width=5*K)
    stamp(im,'INSUFFICIENT\nFUNDS',76,(w/2,h/2+16),12,(222,30,40,255),(500,170)); put(im,'check')
    im,d,w,h=sheet('pink',(255,176,204,255)); ink=(120,30,74,255); frame(d,(12,12,w-12,h-12),(236,92,146,255),7)
    word(d,(w/2,84),'FIRED!',120,(226,24,52,255),(255,255,255,255),7); word(d,(w/2,164),'NOTICE OF TERMINATION',32,ink); lines(d,60,530,(204,228,252),(206,92,142,255),7,4); word(d,(190,304),'With Love,',30,ink); d.line([290*K,316*K,530*K,316*K],fill=ink,width=4*K); word(d,(410,296),'Your Former Boss',26,ink); put(im,'pink')
    im,d,w,h=sheet('news',(244,240,226,255)); ink=(36,36,48,255); word(d,(w/2,38),'THE COG TIMES',46,ink); d.line([16*K,68*K,(w-16)*K,68*K],fill=ink,width=5*K); d.line([16*K,76*K,(w-16)*K,76*K],fill=ink,width=2*K)
    word(d,(w/2,118),'MARKET CRASH!',58,(216,26,38,255)); d.rectangle([18*K,156*K,236*K,316*K],fill=(214,224,238,255)); frame(d,(18,156,236,316),ink,3)
    for k in range(4): d.line([18*K,(184+32*k)*K,236*K,(184+32*k)*K],fill=(180,194,216,255),width=2*K)
    d.line([(x*K,y*K) for x,y in((32,180),(74,204),(98,190),(134,240),(158,226),(206,292))],fill=(220,30,44,255),width=9*K); d.polygon([(224*K,308*K),(214*K,270*K),(188*K,294*K)],fill=(220,30,44,255))
    lines(d,252,406,range(166,320,18),(128,128,140,255),6,2,.2)
    for x in(18,152,286): lines(d,x,x+118,range(338,410,16),(128,128,140,255),6,x,.25)
    put(im,'news')
    im,d,w,h=sheet('legal',(255,248,228,255)); ink=(58,46,66,255); frame(d,(12,12,w-12,h-12),(196,160,84,255),7); frame(d,(24,24,w-24,h-24),(196,160,84,255),2)
    word(d,(w/2,72),'LEGAL',66,ink); word(d,(w/2,126),'NOTICE',50,(200,26,40,255)); lines(d,44,286,range(176,390,22),(146,134,152,255),7,8,.3); d.line([44*K,470*K,176*K,470*K],fill=ink,width=4*K); d.line([((50+q*6)*K,(456-16*math.sin(q*1.3))*K) for q in range(19)],fill=(40,60,170,255),width=4*K)
    for x in(214,240): d.polygon([(x*K,460*K),((x+26)*K,460*K),((x+26)*K,530*K),((x+13)*K,512*K),(x*K,530*K)],fill=(52,120,220,255))
    P=[(240+(48 if q%2 else 40)*math.cos(math.pi*q/14),440+(48 if q%2 else 40)*math.sin(math.pi*q/14)) for q in range(28)]; d.polygon([(x*K,y*K) for x,y in P],fill=(212,26,38,255)); d.ellipse([212*K,412*K,268*K,468*K],fill=(246,90,84,255)); d.ellipse([220*K,420*K,260*K,460*K],fill=(212,26,38,255)); put(im,'legal')
    im,d,w,h=sheet('tomato',(28,150,72,255)); d.rectangle([0,0,w*K,16*K],fill=(255,214,64,255)); d.rectangle([0,(h-16)*K,w*K,h*K],fill=(255,214,64,255)); word(d,(w/2,66),'TOMATOES',46,(255,255,255,255),(14,84,42,255),5)
    d.ellipse([66*K,116*K,264*K,280*K],fill=(150,14,24,255)); d.ellipse([72*K,120*K,258*K,270*K],fill=(236,40,36,255)); d.ellipse([98*K,140*K,150*K,176*K],fill=(255,150,130,255)); d.polygon([((165+(52 if q%2==0 else 17)*math.sin(math.pi*q/6))*K,(134-(30 if q%2==0 else 12)*math.cos(math.pi*q/6))*K) for q in range(12)],fill=(96,206,70,255)); put(im,'tomato')
    im,d,w,h=sheet('keys',(255,250,236,255))
    for i,t in enumerate('123456789*0#'): word(d,((i%3+.5)*w/3,(i//3+.5)*h/4),t,44,(60,40,60,255))
    put(im,'keys')
    im,d,w,h=sheet('stamp',(226,30,46,255)); word(d,(w/2,h/2),'DENIED',72,(130,8,24,255)); frame(d,(8,8,w-8,h-8),(130,8,24,255),7); put(im.transpose(Image.FLIP_LEFT_RIGHT),'stamp')
    im,d,w,h=sheet('secret',(243,206,120,255)); t=Image.new('RGBA',(h*K,w*K),(243,206,120,255)); q=ImageDraw.Draw(t); word(q,(h/2,w/2-2),'TOP SECRET',74,(214,24,40,255)); frame(q,(28,8,h-28,w-8),(214,24,40,255),7); im.paste(t.rotate(90,expand=True),(0,0)); put(im,'secret')
    A.resize((1024,1024),Image.LANCZOS).save(out,optimize=True)
    return {k:tuple((v+(1.2 if i<2 else -1.2))/1024 for i,v in enumerate(s)) for k,s in SPOTS.items()}
