"""Draws the few gags that carry printing: bills, labels, the chart and SPLAT!"""
import math,os
from PIL import Image,ImageDraw,ImageFont
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'); FN=os.path.join(ROOT,'assets','toons','fonts','LilitaOne-Regular.ttf'); K=3
SPOTS={'1dollar':(0,0,480,270),'5dollar':(0,280,480,550),'10dollar':(0,560,480,830),'chart':(490,0,1022,410),'seltzer':(490,420,850,640),'tnt':(860,420,1022,640),'splat':(490,650,1022,982),'ton':(0,840,480,1022)}
def font(n): return ImageFont.truetype(FN,int(n*K))
def word(d,c,t,n,fill,edge=None,w=0):
    f=font(n); a=f.getbbox(t) if hasattr(f,'getbbox') else (0,0)+d.textsize(t,font=f); p=(c[0]*K-(a[0]+a[2])/2,c[1]*K-(a[1]+a[3])/2)
    d.text(p,t,font=f,fill=fill,**(dict(stroke_width=int(w*K),stroke_fill=edge) if edge else {}))
def bill(n,main,dark,light):
    im=Image.new('RGBA',(480*K,270*K),dark); d=ImageDraw.Draw(im); R=lambda a,b,c,e,r,**k:d.rounded_rectangle([a*K,b*K,c*K,e*K],r*K,**k) if hasattr(d,'rounded_rectangle') else d.rectangle([a*K,b*K,c*K,e*K],**k)
    R(10,10,470,260,18,fill=light); R(20,20,460,250,14,fill=main); R(28,28,452,242,12,fill=None,outline=light,width=3*K)
    for k in range(26): a=2*math.pi*k/26; d.pieslice([(240-104)*K,(135-104)*K,(240+104)*K,(135+104)*K],360*k/26,360*(k+.5)/26,fill=light)
    d.ellipse([(240-90)*K,(135-90)*K,(240+90)*K,(135+90)*K],fill=dark); d.ellipse([(240-80)*K,(135-80)*K,(240+80)*K,(135+80)*K],fill=(255,250,225,255)); word(d,(240,133),n,118 if len(n)<2 else 100,dark)
    for x,y in((72,75),(408,195)): word(d,(x,y),n,58 if len(n)<2 else 50,light)
    for x,y in((72,195),(408,75)): word(d,(x,y),'$',62,light)
    return im
def make(out):
    A=Image.new('RGBA',(1024*K//1,1024*K//1),(0,0,0,0)); put=lambda im,n:A.paste(im,(SPOTS[n][0]*K,SPOTS[n][1]*K))
    put(bill('1',(120,200,120,255),(26,92,50,255),(214,244,200,255)),'1dollar'); put(bill('5',(116,176,232,255),(28,66,140,255),(214,236,255,255)),'5dollar'); put(bill('10',(250,190,84,255),(150,74,14,255),(255,242,200,255)),'10dollar')
    im=Image.new('RGBA',(532*K,410*K),(250,251,255,255)); d=ImageDraw.Draw(im); word(d,(266,38),'COG PROFITS',46,(40,56,110,255))
    for k in range(6): y=85+48*k; d.line([60*K,y*K,500*K,y*K],fill=(205,214,232,255),width=3*K)
    d.line([60*K,75*K,60*K,335*K,505*K,335*K],fill=(40,56,110,255),width=7*K,joint='curve'); P=[(75,100),(130,135),(165,118),(225,200),(262,178),(330,262),(370,240),(452,322)]
    d.line([(x*K,y*K) for x,y in P],fill=(236,32,44,255),width=13*K,joint='curve'); [d.ellipse([(x-9)*K,(y-9)*K,(x+9)*K,(y+9)*K],fill=(236,32,44,255)) for x,y in P[:-1]]; d.polygon([(484*K,331*K),(462*K,286*K),(434*K,330*K)],fill=(236,32,44,255))
    for k,t in enumerate(('MON','TUE','WED','THU','FRI')): word(d,(108+88*k,366),t,26,(90,104,150,255))
    d.ellipse([400*K,92*K,480*K,172*K],fill=(255,212,46,255),outline=(40,56,110,255),width=4*K); [d.ellipse([x*K,117*K,(x+11)*K,136*K],fill=(40,56,110,255)) for x in(422,447)]; d.arc([418*K,118*K,462*K,158*K],15,165,fill=(40,56,110,255),width=5*K); put(im,'chart')
    im=Image.new('RGBA',(360*K,220*K),(18,120,62,255)); d=ImageDraw.Draw(im); d.rectangle([0,16*K,360*K,204*K],fill=(255,232,120,255)); d.rectangle([0,24*K,360*K,196*K],fill=(36,176,92,255))
    [d.ellipse([(x-r)*K,(y-r)*K,(x+r)*K,(y+r)*K],outline=(200,255,214,255),width=3*K) for x,y,r in((36,56,12),(62,166,9),(320,60,10),(300,170,14),(180,176,8),(110,48,8),(236,50,7))]; word(d,(180,108),'SELTZER',84,(255,255,255,255),(12,84,44,255),6); put(im,'seltzer')
    im=Image.new('RGBA',(162*K,220*K),(255,248,226,255)); d=ImageDraw.Draw(im); d.rectangle([6*K,6*K,156*K,214*K],outline=(42,36,48,255),width=5*K); t=Image.new('RGBA',(220*K,162*K),(0,0,0,0)); word(ImageDraw.Draw(t),(110,78),'TNT',112,(42,36,48,255)); t=t.rotate(90,expand=True); im.paste(t,(0,0),t); put(im,'tnt')
    im=Image.new('RGBA',(532*K,332*K),(255,60,40,0)); d=ImageDraw.Draw(im); x=30
    for ch,dy,n in zip('SPLAT!',(8,-6,4,-4,6,-8),(136,122,122,128,128,146)):
        f=font(n); b=f.getbbox(ch) if hasattr(f,'getbbox') else (0,0)+d.textsize(ch,font=f); w=b[2]-b[0]
        for g,c in((13,(66,10,24,255)),(6,(255,255,255,255)),(0,(240,30,44,255))): d.text((x*K-b[0],(166+dy)*K-(b[1]+b[3])/2),ch,font=f,fill=c,stroke_width=g*K,stroke_fill=c)
        x+=w/K+6
    put(im,'splat')
    im=Image.new('RGBA',(480*K,182*K),(238,242,250,255)); d=ImageDraw.Draw(im); d.rectangle([0,0,480*K,182*K],fill=(45,58,79,255)); word(d,(240,90),'10 TONS',118,(255,240,196,255)); put(im,'ton')
    A.resize((1024,1024),Image.LANCZOS).save(out,optimize=True)
    return {k:tuple((v+(.8 if i<2 else -.8))/1024 for i,v in enumerate(s)) for k,s in SPOTS.items()}
