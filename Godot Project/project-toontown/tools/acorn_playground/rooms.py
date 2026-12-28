"""The four shop rooms of Acorn Acres: the Daisy Gardens rooms in autumn leaves and oak.
python tools/acorn_playground/rooms.py"""
import sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.dirname(HERE))
import build_interiors as b
b.LOOK["dg"]=dict(wall=("planks",(.96,.80,.54)),low=("leaves",(.93,.55,.22)),trim=(.60,.36,.20),accent=(.98,.76,.24),floor=("planks",(.80,.56,.36)),
                  top=("leaves",(.98,.72,.28)),wood=(.66,.42,.25),soft=(.86,.32,.20),rise=6.0,scope=(1.0,.82,.52))
room,props=b.hq("dg")
for name,model in (("hq_aa",room),("hq_aa_props",props),("gag_aa",b.gag("dg")),("wear_aa",b.wear("dg")),("pet_aa",b.pet("dg"))):
    print(name,model.save(os.path.join(b.OUT,name+".glb")))
