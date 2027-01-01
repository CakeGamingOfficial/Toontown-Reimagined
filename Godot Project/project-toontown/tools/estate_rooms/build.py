"""python tools/estate_rooms/build.py assets/estate/rooms"""
import sys
from rooms import *
OUT=sys.argv[1]; nodes=[]
for n,t in LOOK.items():
    row=[('trim',trim(t)),('over',overhead(t)),('stairs',stairs(t)),('up',upstairs(t)),('upover',up_over(t)),('bed',bed(t)),('closet',closet(t)),('fireplace',fireplace(t)),('fire',fire(t)),('chair',chair(t)),('rug',rug(t))]
    nodes+=[dict(name=n+'_'+k,mesh=m) for k,m in row]; print(n,{k:sum(len(g[3])//3 for g in m.parts.values()) for k,m in row})
print('triangles',write(os.path.join(OUT,'estate_rooms.glb'),nodes,'../../neighborhoods/funny_farm/pitchfork/tex/'))
