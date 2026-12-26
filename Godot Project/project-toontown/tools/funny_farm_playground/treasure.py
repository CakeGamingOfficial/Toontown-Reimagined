"""The treasure Toons pick up in Funny Farm: an ear of corn."""
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(HERE,'..','pitchfork_place'))
from props import *
m=Mesh()
with m.at(T(0,.15,0)@RZ(-12)): corn(m,X(),3.0)
print(write(os.path.join(sys.argv[1],'corn_treasure.glb'),[dict(name='corn',mesh=m)],'../pitchfork/tex/'))
