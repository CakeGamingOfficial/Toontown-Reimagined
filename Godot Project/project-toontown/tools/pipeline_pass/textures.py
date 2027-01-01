"""Paints the rock, mud, steel and plank pictures. python textures.py <folder>"""
import os,random,sys
from PIL import Image,ImageDraw,ImageFilter
OUT=sys.argv[1]; N=512
def wrap(draw,x,y,r,f):
    for a in(-N,0,N):
        for b in(-N,0,N):
            if -r<x+a<N+r and -r<y+b<N+r: f(draw,x+a,y+b)
def soft(im,r):
    big=Image.new('RGB',(N*3,N*3)); [big.paste(im,(i*N,j*N)) for i in range(3) for j in range(3)]
    return big.filter(ImageFilter.GaussianBlur(r)).crop((N,N,2*N,2*N))
def blobs(base,cols,count,lo,hi,blur,seed):
    q=random.Random(seed); im=Image.new('RGB',(N,N),base); d=ImageDraw.Draw(im)
    for _ in range(count):
        c=q.choice(cols); r=q.uniform(lo,hi); k=q.uniform(.5,1); wrap(d,q.uniform(0,N),q.uniform(0,N),hi,lambda d,x,y:d.ellipse((x-r,y-r*k,x+r,y+r*k),fill=c))
    return soft(im,blur),q
def rock():
    im,q=blobs((196,160,124),[(206,170,132),(184,146,112),(214,180,142),(176,138,104)],420,14,52,7,3); d=ImageDraw.Draw(im)
    for _ in range(46):                # stones in the dirt: a dark rim, a face and a light top
        r=q.uniform(8,26); k=q.uniform(.6,.85); g=q.choice([(190,178,168),(172,158,148),(206,190,172)])
        def f(d,x,y):
            d.ellipse((x-r-3,y-r*k-2,x+r+3,y+r*k+5),fill=(136,104,80)); d.ellipse((x-r,y-r*k,x+r,y+r*k),fill=g); d.ellipse((x-r*.6,y-r*k*.78,x+r*.4,y-r*k*.05),fill=tuple(min(255,c+20) for c in g))
        wrap(d,q.uniform(0,N),q.uniform(0,N),40,f)
    return soft(im,1.1)
def mud():
    im,q=blobs((188,152,116),[(198,162,124),(176,140,106),(206,172,134),(166,130,98)],520,10,46,6,5); d=ImageDraw.Draw(im)
    for _ in range(70):
        r=q.uniform(2,6); g=q.choice([(216,186,150),(150,116,88)]); wrap(d,q.uniform(0,N),q.uniform(0,N),8,lambda d,x,y:d.ellipse((x-r,y-r*.7,x+r,y+r*.7),fill=g))
    return soft(im,1.0)
def steel():
    im,q=blobs((186,192,200),[(192,198,206),(178,184,194),(198,204,212)],200,20,70,14,7); d=ImageDraw.Draw(im); h=N//2
    for i in range(2):
        for j in range(2):
            x,y=i*h,j*h; d.rectangle((x,y,x+h-1,y+5),fill=(216,222,230)); d.rectangle((x,y,x+5,y+h-1),fill=(208,214,222)); d.rectangle((x,y+h-6,x+h-1,y+h-1),fill=(126,132,144)); d.rectangle((x+h-6,y,x+h-1,y+h-1),fill=(136,142,154))
            for a in(24,h//2,h-24):
                for b in(24,h-24): d.ellipse((x+a-7,y+b-6,x+a+7,y+b+8),fill=(128,134,146)); d.ellipse((x+a-7,y+b-8,x+a+6,y+b+5),fill=(212,218,226))
    return soft(im,.9)
def planks():
    q=random.Random(9); im=Image.new('RGB',(N,N)); d=ImageDraw.Draw(im)
    for i in range(4):
        y=i*128; c=q.choice([(206,160,108),(194,148,98),(214,170,118)]); d.rectangle((0,y,N,y+127),fill=c)
        for _ in range(16):
            a=q.uniform(8,118); d.line([(x,y+a+3*((x//64)%2)) for x in range(0,N+1,64)],fill=tuple(int(v*q.uniform(.86,1.06)) for v in c),width=q.choice((2,3,4)))
        d.rectangle((0,y+121,N,y+127),fill=(120,82,50)); d.rectangle((0,y,N,y+4),fill=tuple(min(255,v+22) for v in c))
    return soft(im,1.0)
def molten():
    im,q=blobs((246,128,34),[(252,150,40),(236,104,28),(255,176,56)],260,18,60,9,13); d=ImageDraw.Draw(im)
    for _ in range(44):                # bright streaks that run down with it
        r=q.uniform(5,13); k=q.uniform(2.2,5); g=q.choice([(255,214,92),(255,232,140),(214,78,26)]); wrap(d,q.uniform(0,N),q.uniform(0,N),70,lambda d,x,y:d.ellipse((x-r,y-r*k,x+r,y+r*k),fill=g))
    return soft(im,2.2)
os.makedirs(OUT,exist_ok=True)
for f in(rock,mud,steel,planks,molten): f().save(os.path.join(OUT,f.__name__+'.png'))
def metal():
    """painted metal to be tinted: nearly white, with soft patches, a brushed sheen and a few worn scratches"""
    im,q=blobs((226,227,230),[(238,239,242),(210,211,216),(248,248,250),(198,200,206)],260,16,58,11,21); d=ImageDraw.Draw(im)
    for _ in range(70):
        r=q.uniform(20,90); g=q.choice([(250,250,252),(244,244,246),(192,194,200)]); wrap(d,q.uniform(0,N),q.uniform(0,N),100,lambda d,x,y:d.line((x-r,y-r*.12,x+r,y+r*.12),fill=g,width=2))
    for _ in range(34):
        r=q.uniform(3,8); wrap(d,q.uniform(0,N),q.uniform(0,N),12,lambda d,x,y:(d.ellipse((x-r,y-r*.6,x+r,y+r*.6),fill=(184,186,192)),d.ellipse((x-r,y-r*.6+2,x+r,y+r*.6+2),fill=(240,240,243))))
    return soft(im,1.6)
metal().save(os.path.join(OUT,'metal.png'))
