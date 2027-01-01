"""Paints the pictures for the Cog Nation city: lit office windows, paving and oil. python city_textures.py <folder>"""
import os,random,sys
from PIL import Image,ImageDraw
from office_textures import soft,N
OUT=sys.argv[1]
def windows():
    """a wall of offices, four across and four up. Somebody is always working late."""
    q=random.Random(7); im=Image.new('RGB',(N,N),(96,106,128)); d=ImageDraw.Draw(im); h=N//4
    for j in range(4):
        d.rectangle((0,j*h,N,j*h+9),fill=(66,74,94)); d.rectangle((0,j*h+9,N,j*h+14),fill=(150,162,184))
        for i in range(4):
            x,y=i*h,j*h; lit=q.random()<.62; c=q.choice([(255,214,112),(255,196,92),(255,230,150)]) if lit else q.choice([(42,48,72),(50,58,84)])
            d.rectangle((x,y+14,x+7,y+h),fill=(124,136,158)); d.rectangle((x+7,y+14,x+11,y+h),fill=(70,78,98)); d.rounded_rectangle((x+25,y+29,x+h-13,y+h-15),7,fill=(50,56,76)); d.rounded_rectangle((x+28,y+32,x+h-16,y+h-18),5,fill=c)
            hi=tuple(min(255,int(v*1.14)+8) for v in c); d.polygon([(x+34,y+h-22),(x+34,y+h-54),(x+70,y+36),(x+92,y+36)],fill=hi)
            if lit and q.random()<.45: s=(112,74,48); d.rounded_rectangle((x+54,y+66,x+78,y+88),5,fill=s); d.polygon([(x+44,y+h-18),(x+52,y+90),(x+80,y+90),(x+90,y+h-18)],fill=s)      # somebody at a desk
            d.rectangle((x+(h+12)//2-3,y+32,x+(h+12)//2+2,y+h-18),fill=(64,72,94)); d.rectangle((x+20,y+h-16,x+h-8,y+h-9),fill=(158,170,192)); [d.ellipse((a-4,y+19,a+4,y+27),fill=(162,174,196)) for a in(x+18,x+h-8)]
    return soft(im,.8)
def pave():
    """big steel flagstones with a brass stud where they meet"""
    q=random.Random(9); im=Image.new('RGB',(N,N),(84,92,110)); d=ImageDraw.Draw(im); h=N//2
    for i in range(2):
        for j in range(2):
            x,y=i*h,j*h; c=(168,178,196) if (i+j)%2 else (142,152,172); D=lambda k:tuple(int(min(255,v*k)) for v in c)
            d.rounded_rectangle((x+5,y+5,x+h-5,y+h-5),22,fill=D(1.14)); d.rounded_rectangle((x+5,y+11,x+h-9,y+h-5),22,fill=D(.78)); d.rounded_rectangle((x+11,y+12,x+h-12,y+h-12),18,fill=c)
            for _ in range(16): a,b=x+q.uniform(26,h-70),y+q.uniform(28,h-34); g=q.choice((.93,1.06)); d.ellipse((a,b,a+q.uniform(14,46),b+q.uniform(5,11)),fill=D(g))
            for _ in range(4): a,b=x+q.uniform(34,h-80),y+q.uniform(34,h-40); d.line((a,b,a+q.uniform(20,44),b+q.uniform(-7,7)),fill=D(.84),width=3)
    for i in(0,h,N):
        for j in(0,h,N): d.ellipse((i-21,j-19,i+21,j+23),fill=(80,62,40)); d.ellipse((i-20,j-21,i+20,j+19),fill=(214,160,70)); d.ellipse((i-12,j-15,i+8,j+3),fill=(250,210,124))
    return soft(im,1.0)
def oil():
    """thick black oil with every color lying on top of it"""
    q=random.Random(5); im=Image.new('RGB',(N,N),(38,34,56)); d=ImageDraw.Draw(im)
    for n in range(70):
        x,y,w=q.uniform(0,N),q.uniform(0,N),q.randint(8,22); c=q.choice([(64,54,98),(52,70,104),(88,60,104),(28,25,40),(28,25,40),(112,98,150)]); L=q.uniform(60,190)
        for a in(-N,0,N):
            for b in(-N,0,N): d.rounded_rectangle((x+a,y+b,x+a+w,y+b+L),w//2-1,fill=c)
    return soft(im,3.0)
if __name__=='__main__':
    for f in(windows,pave,oil): f().save(os.path.join(OUT,f.__name__+'.png'))
