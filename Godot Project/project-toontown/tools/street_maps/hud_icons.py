"""Draws the street map button and the chat buttons on the screen.

    python hud_icons.py <project folder>

Needs Pillow. The files keep the original's names, so nothing else has to change.
"""
import math,sys
from PIL import Image,ImageDraw,ImageFilter,ImageChops
ROOT=sys.argv[1]; N=1024
hx=lambda s:tuple(int(s[i:i+2],16) for i in(0,2,4))
INK=hx('241f4e')
def sh(c,k): return tuple(max(0,min(255,int(v*k))) for v in c)
def outlined(body,px,color):
    """The picture with a thick line around it, like the Shticker Book has."""
    a=body.getchannel('A').filter(ImageFilter.GaussianBlur(px*.5)).point(lambda v:255 if v>8 else 0).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(3))
    o=Image.new('RGBA',body.size,color+(255,)); o.putalpha(a); return Image.alpha_composite(o,body)
def shadow(im,dy=16):
    s=Image.new('RGBA',im.size,(10,12,40,0)); s.putalpha(ImageChops.offset(im.getchannel('A'),0,dy).filter(ImageFilter.GaussianBlur(12)).point(lambda v:int(v*.45))); return Image.alpha_composite(s,im)
def bez(a,b,c,d,n=40): return [tuple((1-t)**3*a[i]+3*(1-t)**2*t*b[i]+3*(1-t)*t*t*c[i]+t**3*d[i] for i in(0,1)) for t in(k/n for k in range(n+1))]
def chart(folds,lit,arrow):
    """The folded map. folds is where each crease stands, from left to right."""
    im=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(im); top,low,dip=190,800,64; P=[(x,(dip if i%2 else 0)) for i,x in enumerate(folds)]
    paper=[hx('fff0bf'),hx('f0cf86')] if not lit else [hx('fffbe0'),hx('fbe09c')]
    for i in range(len(P)-1):
        (x0,y0),(x1,y1)=P[i],P[i+1]; q=[(x0,top+y0),(x1,top+y1),(x1,low+y1),(x0,low+y0)]; d.polygon(q,fill=paper[i%2])
        # A little town: lawn, water and a road that runs over every fold.
        f=lambda u,v:(x0+(x1-x0)*u,top+y0+(y1-y0)*u+(low-top)*v); k=1.0 if i%2==0 else .86
        u0,u1=i/(len(P)-1),(i+1)/(len(P)-1); wave=lambda u:.62+.13*math.sin(u*6.6+.6); land=lambda u:.80+.05*math.sin(u*5)
        def strip(a,b,c): d.polygon([f(t/14,a(u0+(u1-u0)*t/14)) for t in range(15)]+[f(t/14,b(u0+(u1-u0)*t/14)) for t in range(14,-1,-1)],fill=sh(c,k))
        strip(lambda u:.07,lambda u:.93,hx('8fd45a')); strip(land,lambda u:.93,hx('55b8ea')); strip(lambda u:wave(u)-.075,lambda u:wave(u)+.075,hx('b98243')); strip(lambda u:wave(u)-.05,lambda u:wave(u)+.05,hx('f2c98a'))
        for u,v,c in(((.3,.30,'e8503c'),(.72,.40,'3f8fe0')) if i%2 else ((.34,.22,'f7b53a'),(.70,.36,'2f9f4f'))):
            a,b=f(u,v); w=(x1-x0)*.13; h=34; d.rectangle((a-w,b-h*.2,a+w,b+h),fill=sh(hx('fff6e2'),k),outline=INK,width=7); d.polygon([(a-w*1.35,b),(a,b-h*1.5),(a+w*1.35,b)],fill=sh(hx(c),k)); d.line([(a-w*1.35,b),(a,b-h*1.5),(a+w*1.35,b),(a-w*1.35,b)],fill=INK,width=7,joint='curve')
        d.line([(x0,top+y0),(x0,low+y0)],fill=INK if i==0 else hx('a9803f'),width=9)
    im=im.rotate(-7,Image.BICUBIC,center=(N/2,N/2)); im=outlined(im,30,INK)
    pin=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(pin); x,y=(folds[0]+folds[-1])/2+40,300; r=128
    d.polygon([(x-r*.86,y+r*.5),(x+r*.86,y+r*.5),(x,y+r*2.25)],fill=hx('e2382f')); d.ellipse((x-r,y-r,x+r,y+r),fill=hx('e2382f')); d.ellipse((x-r*.8,y-r*.86,x+r*.2,y+r*.05),fill=hx('f4685a')); d.ellipse((x-r*.62,y-r*.62,x+r*.62,y+r*.62),fill=hx('fff6e2'))
    d.polygon([(x+(74 if j%2==0 else 32)*math.sin(j*math.pi/5),y-(74 if j%2==0 else 32)*math.cos(j*math.pi/5)) for j in range(10)],fill=hx('f7b52a')); im=Image.alpha_composite(im,outlined(pin,26,INK))
    if arrow:
        a=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(a); s=1 if arrow=='open' else -1; cx,cy=770,800; g=lambda px,py:(cx+s*px,cy+py)
        d.ellipse((cx-150,cy-150,cx+150,cy+150),fill=hx('3fae3a') if s>0 else hx('e2382f')); d.ellipse((cx-128,cy-128,cx+128,cy+128),fill=hx('66d052') if s>0 else hx('f4604f'))
        if s>0: d.rectangle((cx-22,cy-78,cx+22,cy+78),fill=(255,255,255)); d.rectangle((cx-78,cy-22,cx+78,cy+22),fill=(255,255,255))
        else: d.line((cx-58,cy-58,cx+58,cy+58),fill=(255,255,255),width=46); d.line((cx+58,cy-58,cx-58,cy+58),fill=(255,255,255),width=46)
        im=Image.alpha_composite(im,outlined(a,22,INK))
    return shadow(im)
def chat(state,face,smile):
    """A gold ring like the friends button, with a speech bubble inside."""
    im=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(im); lit,down=state=='RLVR',state=='DN'; c=hx(face); c=sh(c,1.16) if lit else sh(c,.82) if down else c; y=10 if down else 0
    d.ellipse((40,66,984,1010),fill=INK); d.ellipse((40,28,984,972),fill=INK); d.ellipse((66,54,958,946),fill=hx('d9951f')); d.ellipse((66,54,958,920),fill=hx('ffd84f') if not lit else hx('fff08a')); d.ellipse((142,130,882,870),fill=INK); d.ellipse((160,148,864,852),fill=sh(c,.78)); d.ellipse((160,148,864,820),fill=c)
    g=Image.new('L',(N,N),0); q=ImageDraw.Draw(g); q.ellipse((190,170,834,640),fill=70); q.ellipse((150,300,874,980),fill=0); im.paste(Image.new('RGBA',(N,N),(255,255,255,255)),(0,0),ImageChops.multiply(g,im.getchannel('A')))
    b=Image.new('RGBA',(N,N),(0,0,0,0)); d=ImageDraw.Draw(b); W=hx('ffffff'); d.ellipse((236,268+y,788,656+y),fill=W); d.polygon([(318,560+y),(480,630+y),(300,770+y)],fill=W); im=Image.alpha_composite(im,outlined(b,24,INK)); d=ImageDraw.Draw(im)
    if smile:
        for x in(430,594): d.ellipse((x-34,372+y,x+34,470+y),fill=INK); d.ellipse((x-14,384+y,x+14,416+y),fill=W)
        d.arc((388,396+y,636,592+y),25,155,fill=INK,width=34)
    else:
        for x in(376,512,648): d.ellipse((x-46,416+y,x+46,508+y),fill=INK)
    return im
def save(im,path,size): im.resize((size,size),Image.LANCZOS).save(ROOT+'/assets/gui/'+path); print(path)
CLOSED=(330,470,600,720); OPEN=(90,300,512,724,934); HALF=(200,360,512,664,824)
for name,f,lit,arrow in(('mapClose',CLOSED,0,''),('mapTryToOpen',HALF,1,'open'),('mapOpen',OPEN,0,''),('mapTryToClose',HALF,1,'shut')): save(chart(f,lit,arrow),'questmap/tt_t_gui_qst_%s.png'%name,256)
for s in('UP','RLVR','DN'): save(chat(s,'3f8fe8',False),'speedchat/ChtBx_ChtBtn_%s.png'%s,128); save(chat(s,'4fbf4a',True),'speedchat/SpdCht_Btn_%s.png'%s,128)
