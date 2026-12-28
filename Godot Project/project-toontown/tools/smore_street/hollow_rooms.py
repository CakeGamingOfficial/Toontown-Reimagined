"""What tools/pitchfork_place/rooms.py needs to know to make S'more Street's 24 rooms.
python ../pitchfork_place/rooms.py <farm_shops folder> <shops.json> <farm_shops.json> <smore_street.json> <this folder>"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import smore_shops as W
from smore_names import SHOPS as LIST
from kit import *
STREET,FIRST,POOL=19200,19700,(7100,7200,7300)
NAMES={k[0]:(k[3],k[4],k[5]) for k in LIST}; ITEM={k[0]:k[6] for k in LIST}
SWAP=dict(bark='boards',planks='boards',shingle='boards',stones='stones',leaves='burlap',cap='burlap',path='stones',grass='burlap',canvas='burlap',waffle='gingham',cake='burlap')
split=lambda key:(key,0)
C=W.CREAM
def look(key,shape,i):
    pic=dict(tent='stripes',van='tiles',canoe='boards',pack='burlap',lantern='daisies',mug='gingham')[shape]
    wall=[(236,206,170),(200,226,206),(250,226,164),(206,222,240),(244,204,186),(222,214,240),(214,230,184),(250,214,200)][i%8]
    wain=[W.hexc(c) for c in('8a4f2a','4f7f4a','3f6f9a','a8462e','6b4a3a')][i%5]
    return (pic,[wall],wain,[C,W.GOLD,C][i%3],ITEM[key])
LOOK={k[0]:look(k[0],k[1],i) for i,k in enumerate(LIST)}
def goods(g,m,p,r,i):
    # the shop's own thing is made of a lot of pieces, so only every sixth one is that
    W.goods(g,m,p,r,i if i%6==0 else i*3+1+i%2)
def big(m,kind,v,q):
    m.cyl((0,0,0),(0,.9,0),2.1,W.BARK,n=16,capcol=W.TAN)
    with m.at(W.T(0,.9,0)@W.S(1.35)): W.thing(m,ITEM[kind])
def pitchfork(m,X,h):
    """a paddle in place of a pitchfork on the wall"""
    with m.at(X): W.paddle(m,5.2,[W.RED,W.SKY,W.GOLD][int(h*10)%3])
