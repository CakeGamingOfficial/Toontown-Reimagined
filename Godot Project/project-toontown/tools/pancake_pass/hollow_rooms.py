"""What tools/pitchfork_place/rooms.py needs to know to make Pancake Pass's 24 rooms.
python ../pitchfork_place/rooms.py <farm_shops folder> <shops.json> <farm_shops.json> <pancake_street.json> <this folder>"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import pancake_shops as W
from pancake_names import SHOPS as LIST
from kit import *
STREET,FIRST,POOL=19300,19800,(7100,7200,7300)
NAMES={k[0]:(k[3],k[4],k[5]) for k in LIST}; ITEM={k[0]:k[6] for k in LIST}
SWAP=dict(bark='boards',planks='boards',shingle='boards',stones='stones',leaves='burlap',cap='burlap',path='stones',grass='burlap',canvas='burlap',waffle='gingham',cake='burlap')
split=lambda key:(key,0)
C=W.CREAM
def look(key,shape,i):
    pic=dict(stack='gingham',syrup='boards',toaster='tiles',waffle='comb',egg='daisies',bowl='stripes')[shape]
    wall=[(255,232,170),(250,214,196),(206,230,236),(236,206,160),(222,236,190),(250,206,218),(240,226,200),(216,212,244)][i%8]
    wain=[W.hexc(c) for c in('a8622a','b5342b','3f7fa0','8a4f2a','5f8a4a')][i%5]
    return (pic,[wall],wain,[C,W.GOLD,C][i%3],ITEM[key])
LOOK={k[0]:look(k[0],k[1],i) for i,k in enumerate(LIST)}
def goods(g,m,p,r,i):
    # the shop's own thing is made of a lot of pieces, so only every sixth one is that
    W.goods(g,m,p,r,i if i%6==0 else i*3+1+i%2)
def big(m,kind,v,q):
    m.cyl((0,0,0),(0,.9,0),2.1,W.BARK,n=16,capcol=W.TAN)
    with m.at(W.T(0,.9,0)@W.S(1.35)): W.thing(m,ITEM[kind])
def pitchfork(m,X,h):
    """a waffle in place of a pitchfork on the wall"""
    with m.at(X@W.T(.3,.6,0)): W.thing(m,'waffle')
