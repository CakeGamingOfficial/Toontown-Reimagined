"""Draws the frog's face for the laff meter and Make a Toon, shaded like the original faces.

    python make_face.py            (run it from the project folder; needs Pillow)
"""
from PIL import Image,ImageDraw,ImageFilter,ImageChops
N=480; S=N/60.0
def mask(draw):
    m=Image.new('L',(N,N),0); draw(ImageDraw.Draw(m)); return m
def oval(x,y,w,h): return mask(lambda d:d.ellipse(((x-w)*S,(y-h)*S,(x+w)*S,(y+h)*S),fill=255))
def shaded(m,grey,soft,deep):
    """Light on the top and right edges and shade on the bottom and left ones."""
    b=m.filter(ImageFilter.GaussianBlur(soft*S)); k=int(soft*.8*S); dark=ImageChops.subtract(b,ImageChops.offset(b,-k,k)); lit=ImageChops.subtract(b,ImageChops.offset(b,k,-k))
    g=Image.new('L',(N,N),grey); g=ImageChops.add(g,lit.point(lambda v:int(v*.55))); g=ImageChops.subtract(g,dark.point(lambda v:int(v*deep))); return Image.merge('RGBA',(g,g,g,m))
def round_off(m,soft): return m.filter(ImageFilter.GaussianBlur(soft*S)).point(lambda v:max(0,min(255,(v-122)*14)))
# One soft shape: a wide head that grows into two bumps, each right above an eye.
bumps=ImageChops.lighter(oval(19.6,18.6,10.2,11.4),oval(40.4,18.6,10.2,11.4)); head=ImageChops.lighter(oval(30,34,21.6,18.4),oval(30,37.4,24.4,13.2)); whole=round_off(ImageChops.lighter(bumps,head),1.3)
out=Image.new('RGBA',(N,N),(0,0,0,0)); glow=Image.new('RGBA',(N,N),(60,60,60,0)); glow.putalpha(ImageChops.offset(whole,-int(1*S),int(1.2*S)).filter(ImageFilter.GaussianBlur(1.2*S)).point(lambda v:int(v*.5))); out=Image.alpha_composite(out,glow)
out=Image.alpha_composite(out,shaded(whole,206,2.2,.5))
# A light spot on each bump, so they read as round.
shine=ImageChops.lighter(oval(21.2,12.4,4.6,3.4),oval(42,12.4,4.6,3.4)).filter(ImageFilter.GaussianBlur(1.7*S)).point(lambda v:int(v*.55)); w=Image.new('RGBA',(N,N),(255,255,255,0)); w.putalpha(ImageChops.multiply(shine,whole)); out=Image.alpha_composite(out,w)
out.resize((120,120),Image.LANCZOS).save('assets/gui/tutorial/laff/froghead.png')
