import json,math
from collections import deque
p=json.load(open('out/pitchfork_street.json')); B=[(s[0],s[2],s[3]/2+.8,s[5]/2+.8) for s in p['solid']]
for r in p['place']:
    t=math.radians(r['yaw']); f=(math.sin(t),math.cos(t)); q=abs(f[0])>.5; w,d=r['w']/2,r['d']/2; B.append((r['p'][0]-f[0]*d,r['p'][2]-f[1]*d,(d if q else w)+.8,(w if q else d)+.8))
ROAD=[(-74,82,-11,11),(82,158,-38,38),(109,131,38,281),(-70,131,259,281),(-150,-70,230,310),(-121,-99,310,511),(-121,120,489,511),(120,200,460,540),(200,214,489,511)]
legal=lambda x,z:any(a-13<x<b+13 and c-13<z<d+13 for a,b,c,d in ROAD) or math.hypot(x-10,z-199)<44 or (abs(x-10)<19 and 240<z<250) or (abs(x-10)<20.5 and 290<z<301) or(-95<x<-70 and abs(z)<10) or(208<x<235 and abs(z-500)<10)
S=1.0; seen={(0,0)}; Q=deque(seen); bad=[]
while Q:
    a=Q.popleft()
    for d in((1,0),(-1,0),(0,1),(0,-1)):
        b=(a[0]+d[0],a[1]+d[1])
        if b in seen: continue
        seen.add(b); x,z=b[0]*S,b[1]*S
        if any(abs(x-c[0])<c[2] and abs(z-c[1])<c[3] for c in B): continue
        if not legal(x,z): bad.append(b); continue
        Q.append(b)
print(len(seen),'leaks at',sorted(bad)[:30])
