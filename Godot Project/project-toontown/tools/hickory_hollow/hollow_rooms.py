"""What tools/pitchfork_place/rooms.py needs to know to make Hickory Hollow's 24 rooms.
python ../pitchfork_place/rooms.py <farm_shops folder> <shops.json> <farm_shops.json> <hickory_street.json> <this folder>"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import hollow_shops as W
from hollow_names import SHOPS as LIST
from kit import *
STREET,FIRST,POOL=19100,19600,(7100,7200,7300)
NAMES={k[0]:(k[3],k[4],k[5]) for k in LIST}; ITEM={k[0]:k[6] for k in LIST}
SWAP=dict(bark='boards',planks='boards',shingle='boards',stones='stones',leaves='burlap',cap='burlap',path='stones',grass='burlap')
split=lambda key:(key,0)
C=W.CREAM; B=W.mul(W.BARK,1.15)
def look(key,shape,i):
    pic=dict(shroom='daisies',tree='boards',cabin='boards',acorn='stripes',stump='burlap',bird='gingham')[shape]
    wall=[(250,222,196),(206,226,190),(240,206,160),(250,228,164),(226,200,170),(200,226,236),(214,214,244),(246,208,190)][i%8]
    wain=[W.hexc('8a4f2a'),W.hexc('5f7f3a'),W.hexc('a8562e'),W.hexc('7a4a6b'),W.hexc('3f7a7a')][i%5]
    return (pic,[wall],wain,[C,W.GOLD,C][i%3],ITEM[key])
LOOK={k[0]:look(k[0],k[1],i) for i,k in enumerate(LIST)}
PLAIN=dict(owl='book',owltie='bow',tooth='bucket',bone='loaf',walnut='face',squirrel='face',glasses='book',laugh='book',peanut='rake',loaf='loaf')
def goods(g,m,p,r,i):
    # the shop's own thing is made of a lot of pieces, so only every sixth one is that
    W.goods(g if i%6==0 or g not in PLAIN else PLAIN[g],m,p,r,i if i%6==0 or g not in PLAIN else i*3+1)
def big(m,kind,v,q):
    m.cyl((0,0,0),(0,.9,0),2.1,W.BARK,n=16,capcol=W.TAN)
    with m.at(W.T(0,.9,0)@W.S(1.35)): W.thing(m,ITEM[kind])
def pitchfork(m,X,h):
    """a hanging leaf in place of a pitchfork on the wall"""
    with m.at(X@W.T(.5,1.4,0)): W.leaf(m,W.RX(90),2.0,W.FALL[int(h*10)%5])
