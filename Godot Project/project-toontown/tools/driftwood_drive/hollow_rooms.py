"""What tools/pitchfork_place/rooms.py needs to know to make Driftwood Drive's 24 rooms.
python ../pitchfork_place/rooms.py <farm_shops folder> <shops.json> <farm_shops.json> <driftwood_street.json> <this folder>"""
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import drift_shops as W
from drift_names import SHOPS as LIST
from kit import *
STREET,FIRST,POOL=1400,1900,(1100,1200,1300)
NAMES={k[0]:(k[3],k[4],k[5]) for k in LIST}; ITEM={k[0]:k[6] for k in LIST}
SWAP=dict(bark='boards',planks='boards',shingle='boards',stones='stones',leaves='burlap',cap='burlap',path='stones',grass='burlap')
split=lambda key:(key,0)
C=W.CREAM
def look(key,shape,i):
    pic=dict(helmet='tiles',chest='boards',fish='stripes',tower='boards',bottle='stripes',stern='boards')[shape]
    wall=[(196,228,240),(250,226,190),(190,226,214),(246,208,190),(214,220,246),(240,226,196),(176,214,236),(250,222,206)][i%8]
    wain=[W.hexc('2f6f9f'),W.hexc('8a5a34'),W.hexc('2f8a83'),W.hexc('b5503a'),W.hexc('4a5f9a')][i%5]
    return (pic,[wall],wain,[C,W.GOLD,C][i%3],ITEM[key])
LOOK={k[0]:look(k[0],k[1],i) for i,k in enumerate(LIST)}
def goods(g,m,p,r,i):
    # the shop's own thing is made of a lot of pieces, so only every sixth one is that
    if i%6==0: return W.goods(g,m,p,r,i)
    if g in('mask','duck') and i%2:
        with m.at(W.T(*p)): return m.ball((0,.42*r,0),.42*r,lambda a,b:[W.RED,W.WHITE,W.SKY,W.GOLD][b//2%4],8,6)
    W.goods('loaf' if g=='bone' else g,m,p,r,i*3+1+(i%2 if g not in('mask','duck') else 0))
def big(m,kind,v,q):
    m.cyl((0,0,0),(0,.9,0),2.1,W.DRIFT[1],n=16,capcol=W.TAN); m.ring((0,.3,0),2.12,.16,W.ROPE,18,5)
    with m.at(W.T(0,.9,0)@W.S(1.35)): W.thing(m,ITEM[kind])
def pitchfork(m,X,h):
    """a life ring in place of a pitchfork on the wall"""
    with m.at(X@W.T(.5,1.4,0)): m.ring((0,0,.1),1.1,.34,lambda a,b:W.RED if a%5<2 else W.WHITE,20,6,'z')
