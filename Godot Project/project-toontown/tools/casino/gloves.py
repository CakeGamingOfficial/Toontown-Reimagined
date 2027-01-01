# The gold sparkly gloves that the slot machine gives.  python tools/casino/gloves.py FOLDER   (from the project folder)
import sys,os; sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','gloves')); from gloves import *
def sparkle(x,y,r,a=0): return [(x+(r if i%2==0 else r*.24)*math.sin(math.pi*i/4+a)*.78,y-(r if i%2==0 else r*.24)*math.cos(math.pi*i/4+a)) for i in range(8)]
def gold():
    A=(250,196,58); g=Glove(A,9); g.gloss=.75; R=random.Random(5)
    for i in range(520): x,y=R.uniform(36,256),R.uniform(0,512); g.put(oval(x,y,1.5,1.9,0,8),R.choice(((255,244,176),(255,226,120),(214,140,24),(255,255,235))),o=0,soft=0,drop=0)
    for x,y,r in((84,404,13),(150,388,17),(204,452,12),(112,470,15),(168,488,9),(228,404,9),(92,118,14),(150,206,17),(206,132,12),(128,66,9),(232,196,9)): g.put(sparkle(x,y,r),(255,255,244),o=1,soft=.2,drop=.5)
    g.cuff((38,35,47)); g.ring(30,5,(226,44,58),o=0); return g
gold().save(os.path.join(sys.argv[1],'gold_sparkle.png'))
