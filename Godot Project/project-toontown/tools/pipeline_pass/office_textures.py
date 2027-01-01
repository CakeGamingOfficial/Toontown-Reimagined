"""Paints the pictures for Red Tape Row: filing drawers, office floor and falling forms. python office_textures.py <folder>"""
import os,random,sys
from PIL import Image,ImageDraw,ImageFilter
OUT=sys.argv[1]; N=512
def soft(im,r):
    big=Image.new('RGB',(N*3,N*3)); [big.paste(im,(i*N,j*N)) for i in range(3) for j in range(3)]
    return big.filter(ImageFilter.GaussianBlur(r)).crop((N,N,2*N,2*N))
def drawers():
    """four filing drawers: a worn face, a card in a brass holder and a brass handle that looks like a frown"""
    q=random.Random(4); im=Image.new('RGB',(N,N),(70,78,94)); d=ImageDraw.Draw(im); h=N//2
    for i in range(2):
        for j in range(2):
            x,y=i*h,j*h; c=q.choice([(150,162,180),(142,154,174),(158,168,184)]); D=lambda k:tuple(int(max(0,min(255,v*k))) for v in c)
            d.rounded_rectangle((x+8,y+8,x+h-9,y+h-9),14,fill=D(.62)); d.rounded_rectangle((x+8,y+8,x+h-13,y+h-15),14,fill=D(1.20)); d.rounded_rectangle((x+14,y+15,x+h-16,y+h-18),11,fill=c)
            for _ in range(9): a,b=x+q.uniform(30,h-60),y+q.uniform(24,h-36); d.line((a,b,a+q.uniform(14,40),b+q.uniform(-3,3)),fill=D(q.choice((.92,1.08))),width=3)
            d.rounded_rectangle((x+66,y+48,x+h-66,y+112),8,fill=(112,76,30)); d.rounded_rectangle((x+66,y+44,x+h-66,y+107),8,fill=(226,170,70)); d.rectangle((x+77,y+55,x+h-77,y+96),fill=(250,242,216))
            for k in range(3): d.line((x+86,y+65+k*10,x+h-86-(k*13)%30,y+65+k*10),fill=(132,124,120),width=4)
            d.arc((x+74,y+136,x+h-74,y+226),200,340,fill=(96,64,24),width=22); d.arc((x+74,y+131,x+h-74,y+221),200,340,fill=(232,178,78),width=17); d.arc((x+78,y+134,x+h-80,y+219),205,330,fill=(255,222,140),width=5)
            for a in(28,h-34):
                for b in(28,h-36): d.ellipse((x+a-8,y+b-6,x+a+8,y+b+9),fill=D(.66)); d.ellipse((x+a-8,y+b-8,x+a+6,y+b+5),fill=D(1.24))
    return soft(im,1.0)
def lino():
    q=random.Random(8); im=Image.new('RGB',(N,N)); d=ImageDraw.Draw(im); h=N//4
    for i in range(4):
        for j in range(4):
            c=(214,206,184) if (i+j)%2 else (118,132,140); k=q.uniform(.95,1.05); c=tuple(int(v*k) for v in c); d.rectangle((i*h,j*h,i*h+h,j*h+h),fill=c)
            for _ in range(13): x,y=i*h+q.uniform(8,h-22),j*h+q.uniform(8,h-12); g=q.choice((.90,1.08)); d.ellipse((x,y,x+q.uniform(6,20),y+q.uniform(4,9)),fill=tuple(int(min(255,v*g)) for v in c))
            d.line((i*h,j*h+h-2,i*h+h,j*h+h-2),fill=tuple(int(v*.74) for v in c),width=5); d.line((i*h+2,j*h,i*h+2,j*h+h),fill=tuple(int(min(255,v*1.12)) for v in c),width=4)
    return soft(im,1.0)
def paper():
    """forms, forms and more forms, lying every way up"""
    q=random.Random(12); im=Image.new('RGB',(N,N),(176,168,156))
    for n in range(95):
        w,h=q.randint(92,128),q.randint(118,156); s=Image.new('RGBA',(w+12,h+12),(0,0,0,0)); d=ImageDraw.Draw(s); c=q.choice([(250,246,232),(244,238,218),(252,250,242),(250,226,176),(236,240,244)]); d.rectangle((7,8,w+9,h+10),fill=(92,84,82,150)); d.rectangle((2,2,w+2,h+2),fill=c+(255,)); d.rectangle((12,12,w*.55,20),fill=(96,98,112,255))
        for k in range(int((h-44)/13)): d.line((12,32+k*13,w-12-q.randint(0,30),32+k*13),fill=(168,168,176,255),width=4)
        if n%3==0: d.ellipse((w*.52,h*.62,w*.52+34,h*.62+34),outline=(206,58,48,255),width=6)
        s=s.rotate(q.uniform(-50,50) if n%4 else q.uniform(0,360),expand=True,resample=Image.BICUBIC); x,y=q.randint(0,N),q.randint(0,N)
        for a in(-N,0,N):
            for b in(-N,0,N): im.paste(s,(x+a-s.width//2,y+b-s.height//2),s)
    return soft(im,.8)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    for f in(drawers,lino,paper): f().save(os.path.join(OUT,f.__name__+'.png'))
