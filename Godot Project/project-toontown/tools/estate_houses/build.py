"""python tools/estate_houses/build.py assets/estate/houses"""
import sys
from houses import *
import houses
OUT=sys.argv[1]; nodes=[]
for n,f in HOUSE.items():
    houses.LIT.parts={}; houses.LIT.stack=[]; m=Mesh(); f(m); lit=Mesh(); lit.parts=houses.LIT.parts; a,b,c=doorparts(n)
    assert not m.stack,n
    nodes+=[dict(name=n,mesh=m),dict(name=n+'_lit',mesh=lit),dict(name=n+'_door',mesh=a),dict(name=n+'_left',mesh=b),dict(name=n+'_right',mesh=c)]
    P=[p for g in m.parts.values() for p in g[0]]; print(n,sum(len(g[3])//3 for g in m.parts.values()),[(round(min(p[k] for p in P),1),round(max(p[k] for p in P),1)) for k in range(3)])
nodes+=[dict(name='hole_right',mesh=hole(1)),dict(name='hole_left',mesh=hole(-1))]
print('triangles',write(os.path.join(OUT,'estate_houses.glb'),nodes,'../../neighborhoods/funny_farm/pitchfork/tex/'))
json.dump({k:[[('post','box').index(s[0])]+s[1:] for s in v] for k,v in HSOLID.items()},open(os.path.join(OUT,'estate_houses.json'),'w'),separators=(',',':'))
