"""What the missing Rangers left behind, and the three locks on the Broom Closet of Pipeline Pass.
python ranger_things.py "<assets/cog_nation>"     Panda's Python will do.
Everything stands on its origin and looks along +Z. The locks are made to hang on hide_door.glb."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from district_base import *
WOOD_,STEEL_,BOLT=hexc('a8713c'),hexc('6d7688'),hexc('c7cedb')
SCARF,SCARF2=hexc('3f9a4c'),hexc('e9e2b8')

def dustpan(m,c):
    m.slab([(-1.05,-.95),(1.05,-.95),(.72,.25),(-.72,.25)],0,.16,c); m.box((0,-.86,.22),(2.1,.2,.2),mul(c,.7)); m.box((0,.75,.1),(.36,1.1,.2),mul(c,.8))
def mop(m,c):
    m.box((0,.55,.1),(.26,1.7,.2),WOOD_); m.box((0,-.3,.14),(1.2,.3,.28),STEEL_)
    for k in range(5): m.box((-.52+k*.26,-.78-.1*(k%2),.12),(.2,.8,.2),c)
def broom(m,c):
    m.box((0,.6,.1),(.26,1.7,.2),WOOD_); m.slab([(-.95,-1.1),(.95,-1.1),(.45,-.15),(-.45,-.15)],0,.2,c); m.box((0,-.28,.16),(1.15,.2,.2),TAPE); m.box((0,-.52,.16),(1.4,.14,.2),TAPE)

def lock(picture,tint,lean):
    """a steel bar right across the door, and a padlock that is much too big for it"""
    m=Mesh(); m.box((0,0,1.05),(13.4,1.25,.5),STEEL_,bev=.1); m.box((0,.5,1.32),(13.2,.16,.1),BOLT); m.box((0,-.5,1.32),(13.2,.16,.1),mul(STEEL_,.6))
    for s in(-1,1):
        m.box((s*6.1,0,1.2),(1.5,2.3,.9),IRON,bev=.12)
        for y in(-.7,.7): m.ball((s*6.1,y,1.68),(.3,.3,.2),BOLT,8,5)
    with m.at(T(0,-.1,1.75)@RZ(lean)):
        m.tube([(-1.1,-1.0,0),(-1.1,.3,0),(-.75,1.05,0),(0,1.35,0),(.75,1.05,0),(1.1,.3,0),(1.1,-1.0,0)],.3,BOLT,8)
        m.box((0,-2.5,0),(4.0,3.5,1.1),tint,bev=.25); m.box((0,-2.5,.57),(3.4,2.9,.08),mul(tint,.72)); m.box((0,-2.5,.62),(3.1,2.6,.08),CREAM)
        for a in(-1,1):
            for b in(-1,1): m.ball((a*1.82,-2.5+b*1.56,.56),(.16,.16,.12),INK,6,4)
        with m.at(T(0,-2.5,.67)@S(.98,.98,1)): picture(m,mul(tint,.8))
    return m

def sheet():
    """a clipboard on a post, for everybody who goes into the tunnel"""
    m=Mesh(); m.box((0,1.7,-.25),(.5,3.4,.4),WOOD_); m.box((0,.15,-.2),(2.2,.3,1.3),mul(WOOD_,.8))
    with m.at(T(0,4.6,0)@RX(-16)):
        m.box((0,0,0),(3.9,4.9,.22),mul(WOOD_,1.1)); m.box((0,-.15,.13),(3.4,4.2,.05),CREAM); m.box((0,2.15,.2),(1.5,.5,.3),STEEL_,bev=.08); m.box((0,2.5,.2),(.7,.35,.3),BOLT)
        m.tube([(1.75,2.2,.15),(2.1,1.0,.35),(2.0,-.4,.4),(1.95,-.9,.4)],.05,INK,5); m.cyl((1.95,-.9,.4),(1.9,-2.1,.4),.12,hexc('f5b62c'),n=6); m.cyl((1.9,-2.1,.4),(1.89,-2.4,.4),.12,WOOD_,r2=.02,n=6)
    return m
def scarf():
    """dropped in a heap, with one end still showing its stripes and its fringe"""
    m=Mesh(); m.ring((0,.35,0),1.15,.42,lambda i,j:SCARF2 if i%5==4 else SCARF,20,7); m.ring((.15,.85,-.1),.85,.38,lambda i,j:SCARF2 if i%5==2 else SCARF,20,7)
    for k in range(6): m.box((1.0+k*.45,.16+.05*(k%2),.9+k*.18),(.5,.16,1.0),SCARF2 if k%3==2 else SCARF)
    for k in range(4): m.box((3.75,.12,1.45+k*.25),(.5,.08,.1),SCARF)
    return m
def sandwich():
    """number 37 of 40"""
    m=Mesh(); tri=lambda k:[(-1.5*k,-.9*k),(1.5*k,-.9*k),(0,1.35*k)]
    with m.at(T(0,1.0,0)@RX(-62)):
        for z,t,c,k in((0,.36,hexc('e8b36a'),1.0),(.36,.14,hexc('67b04a'),1.12),(.5,.16,hexc('ffc93d'),1.06),(.66,.16,hexc('e2543f'),.98),(.82,.12,hexc('67b04a'),1.1),(.94,.36,hexc('e8b36a'),1.0)): m.slab(tri(k),z,z+t,hexc('f7dfae') if c==hexc('e8b36a') else c,c)
        m.cyl((0,-.05,1.2),(0,-.05,2.3),.05,WOOD_,n=5); m.ball((0,-.05,2.35),(.26,.26,.3),hexc('7ba83b'),9,6); m.ball((0,-.05,2.6),(.09,.09,.06),TAPE,6,4)
    return m
def chart():
    """the map. The arrow for north points at the floor."""
    m=Mesh()
    with m.at(T(0,1.55,0)@RX(-14)):
        for k in range(4):
            x0,x1=-2.0+k,-1.0+k; z0,z1=(0,.22)if k%2==0 else(.22,0); m.poly([(x0,-1.3,z0),(x1,-1.3,z1),(x1,1.3,z1),(x0,1.3,z0)],mul(hexc('f0dfae'),1.0 if k%2 else .9)); m.poly([(x0,1.3,z0),(x1,1.3,z1),(x1,-1.3,z1),(x0,-1.3,z0)],hexc('d9c48d'))
        for a,b in(((-1.6,.9),(-.9,.4)),((-.9,.4),(-.1,.7)),((-.1,.7),(.5,-.1)),((.5,-.1),(1.2,-.4))): m.cyl((a[0],a[1],.27),(b[0],b[1],.27),.07,TAPE,n=5)
        for r in(-45,45):
            with m.at(T(1.45,-.65,.3)@RZ(r)): m.box((0,0,0),(.75,.17,.08),TAPE)
        m.slab([(-1.75,-.55),(-1.25,-.55),(-1.5,-1.15)][::-1],.24,.3,INK); m.box((-1.5,-.3,.27),(.14,.6,.06),INK)
    return m
nodes=[dict(name='Lock1',mesh=lock(dustpan,hexc('4f86c6'),0)),dict(name='Lock2',mesh=lock(mop,hexc('5ba05a'),5)),dict(name='Lock3',mesh=lock(broom,hexc('d9a02e'),-4)),
    dict(name='Sheet',mesh=sheet()),dict(name='Scarf',mesh=scarf()),dict(name='Sandwich',mesh=sandwich()),dict(name='Map',mesh=chart())]

write(OUT+'/ranger_bits.glb',nodes,'=tex/')
