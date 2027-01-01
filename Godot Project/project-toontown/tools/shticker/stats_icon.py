"""Draws the My Stats tab of the Shticker Book. Run from the project folder: python tools/shticker/stats_icon.py"""
from PIL import Image, ImageDraw
Z=4; INK=(43,29,79,255)
im=Image.new('RGBA',(256*Z,256*Z),(43,29,79,0)); d=ImageDraw.Draw(im)
def box(x,y,w,h,r,c): d.rounded_rectangle([v*Z for v in(x,y,x+w,y+h)],r*Z,fill=c)
def part(x,y,w,h,r,top,low):
    box(x,y,w,h,r,INK); e=10; x,y,w,h,r=x+e,y+e,w-2*e,h-2*e,max(r-e+3,3)
    face=Image.new('RGBA',im.size,(0,0,0,0)); g=ImageDraw.Draw(face)
    for n in range(int(h*Z)):
        t=n/(h*Z); g.line([(x*Z,y*Z+n),((x+w)*Z,y*Z+n)],fill=tuple(int(a+(b-a)*t) for a,b in zip(top,low))+(255,))
    m=Image.new('L',im.size,0); ImageDraw.Draw(m).rounded_rectangle([v*Z for v in(x,y,x+w,y+h)],r*Z,fill=255); im.paste(face,(0,0),m)
part(30,30,196,216,28,(226,160,92),(168,100,48))
part(50,58,156,170,14,(255,255,255),(226,232,250))
part(82,8,92,54,20,(214,222,250),(132,146,206))
for x,top,c in((68,150,((108,190,255),(34,120,232))),(110,112,((255,132,116),(226,42,48))),(152,82,((150,226,96),(54,170,62)))): part(x,top,36,212-top,9,*c)
im.resize((256,256),Image.LANCZOS).save('assets/gui/shticker/pages/stats.png')
