"""Draws the sheep's face for the laff meter and Make a Toon, shaded like the original faces.

    python make_face.py            (run it from the project folder; needs Pillow)
"""
from PIL import Image,ImageDraw,ImageFilter,ImageChops
N=480; S=N/60.0
def mask(draw):
    m=Image.new('L',(N,N),0); draw(ImageDraw.Draw(m)); return m
def puff(d,x,y,r): d.ellipse(((x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S),fill=255)
def ear(side):
    e=mask(lambda d:d.ellipse((1*S,15.5*S,18*S,24.5*S),fill=255)).rotate(18,Image.BICUBIC,center=(12*S,20*S)); return e if side<0 else e.transpose(Image.FLIP_LEFT_RIGHT)
def shaded(m,grey,soft,deep):
    """Light on the top and right edges and shade on the bottom and left ones."""
    b=m.filter(ImageFilter.GaussianBlur(soft*S)); k=int(soft*.8*S); dark=ImageChops.subtract(b,ImageChops.offset(b,-k,k)); lit=ImageChops.subtract(b,ImageChops.offset(b,k,-k))
    g=Image.new('L',(N,N),grey); g=ImageChops.add(g,lit.point(lambda v:int(v*.55))); g=ImageChops.subtract(g,dark.point(lambda v:int(v*deep))); im=Image.merge('RGBA',(g,g,g,m)); return im
face=mask(lambda d:d.ellipse((10*S,13*S,50*S,53*S),fill=255))
wool=mask(lambda d:[puff(d,*p) for p in((30,9.5,8),(20.5,11.5,7),(39.5,11.5,7),(13.5,17.5,5.6),(46.5,17.5,5.6),(25,14.5,5.4),(35,14.5,5.4),(30,15,5))])
ears=ImageChops.lighter(ear(-1),ear(1))
out=Image.new('RGBA',(N,N),(0,0,0,0)); whole=ImageChops.lighter(ImageChops.lighter(face,wool),ears)
glow=Image.new('RGBA',(N,N),(60,60,60,0)); glow.putalpha(ImageChops.offset(whole,-int(1*S),int(1.2*S)).filter(ImageFilter.GaussianBlur(1.2*S)).point(lambda v:int(v*.5))); out=Image.alpha_composite(out,glow)
for m,g,s,d in((ears,196,1.6,.5),(face,208,2.4,.5)): out=Image.alpha_composite(out,shaded(m,g,s,d))
for p in((13.5,17.5,5.6),(46.5,17.5,5.6),(20.5,11.5,7),(39.5,11.5,7),(30,9.5,8),(25,14.5,5.4),(35,14.5,5.4),(30,15,5)):
    m=mask(lambda d:puff(d,*p)); out=Image.alpha_composite(out,shaded(m,244,1.5,.34))
out.resize((120,120),Image.LANCZOS).save('assets/gui/tutorial/laff/sheephead.png')
