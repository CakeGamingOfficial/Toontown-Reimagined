"""The Nine-to-Five's track: where it runs, how it leans and how fast the trains go. city.py builds it and city_train.gd runs on it.
Every way between two stations is its own ride. To change one, edit WAYS: [how far along 0..1, higher than the station] and [how far along, further out].
python city_track.py prints how long and how wild each way is."""
import math
RT,RAIL,FLAT,STEP,TICK=980.0,22.0,3.7,4.0,.05          # the radius and the height at the stations, half a station in degrees, and how fine the tables are
STOPS=[(108,'GRAND STAIRS'),(152,'LOST & FOUND'),(200,'HARD SELL HEIGHTS'),(242,'PENNY PINCHER PLACE'),(298,'OBJECTION JUNCTION'),(340,'CORNER OFFICE COMMONS'),(388,'BETA BLOCK'),(424,'COMING SOON')]
WAYS=[                                                   # by the station it leaves
 ([(0,0),(.34,138),(.42,140),(.62,14),(.79,62),(1,0)],[(0,0),(.45,40),(.75,-60),(1,0)]),                                 # the first big drop
 ([(0,0),(.25,80),(.5,98),(.72,20),(.86,48),(1,0)],[(0,0),(.5,530),(1,0)]),                                               # out to the molten falls
 ([(0,0),(.2,66),(.45,-3),(.58,-3),(.8,46),(1,0)],[(0,0),(.5,-440),(1,0)]),                                               # a dive over the moat
 ([(0,0),(.3,122),(.47,150),(.55,150),(.74,8),(.87,50),(1,0)],[(0,0),(.25,-110),(.42,0),(.58,0),(.77,120),(1,0)]),        # through the great head and down
 ([(0,0),(.2,34),(.5,64),(.7,112),(.88,8),(1,0)],[(0,0),(.5,520),(1,0)]),                                                 # the other falls
 ([(0,0),(.36,190),(.52,200),(.74,4),(.88,32),(1,0)],[(0,0),(.5,-395),(1,0)]),                                            # up past the Chairman's elbow
 ([(0,0),(.25,78),(.42,6),(.58,56),(.73,6),(.87,28),(1,0)],[(0,0),(.5,60),(1,0)]),                                        # hills that lift you off your seat
 ([(0,0),(.3,112),(.42,58),(.5,60),(.68,14),(.84,44),(1,0)],[(0,0),(.5,-90),(1,0)])]                                      # a double drop over the red carpet
GRAV,PICK,BRAKE,LIFT,CRUISE,TOP=62.0,28.0,42.0,44.0,80.0,178.0
def curve(P,x):
    """a smooth line through points that never overshoots them"""
    n=len(P); h=[P[i+1][0]-P[i][0] for i in range(n-1)]; d=[(P[i+1][1]-P[i][1])/h[i] for i in range(n-1)]; m=[0.0]*n
    for i in range(1,n-1):
        if d[i-1]*d[i]>0: w,v=2*h[i]+h[i-1],h[i]+2*h[i-1]; m[i]=(w+v)/(w/d[i-1]+v/d[i])
    x=min(max(x,0.0),1.0); i=next((i for i in range(n-1) if x<=P[i+1][0]),n-2); t=(x-P[i][0])/h[i]; u=1-t
    return (1+2*t)*u*u*P[i][1]+t*u*u*h[i]*m[i]+t*t*(3-2*t)*P[i+1][1]-t*t*u*h[i]*m[i+1]
def smooth(L,k,times=2):
    n=len(L)
    for _ in range(times):
        s=sum(L[j%n] for j in range(-k,k+1)); o=[]
        for i in range(n): o.append(s/(2*k+1)); s+=L[(i+k+1)%n]-L[(i-k)%n]
        L=o
    return L
def lay():
    N=14400; hi=[]; ou=[]
    for n in range(N):
        a=108+n*360.0/N; i=max(i for i in range(8) if STOPS[i][0]<=a); b,c=STOPS[i][0],(STOPS+[(468,'')])[i+1][0]; f=(a-b-FLAT-1.2)/(c-b-2*FLAT-2.4); hi.append(curve(WAYS[i][0],f)); ou.append(curve(WAYS[i][1],f))
    hi,ou=smooth(hi,16),smooth(ou,20); p=[]
    for n in range(N): a=math.radians(108+n*360.0/N); r=RT+ou[n]; p.append((r*math.cos(a),RAIL+hi[n],r*math.sin(a)))
    D=[0.0]
    for n in range(N): D.append(D[-1]+math.dist(p[n],p[(n+1)%N]) if hasattr(math,'dist') else D[-1]+math.sqrt(sum((u-v)**2 for u,v in zip(p[n],p[(n+1)%N]))))
    total=D[-1]; M=int(round(total/STEP)); step=total/M; at=[D[int(round((s-108)*N/360.0))] for s,_ in STOPS]+[total]; Q=[]; j=0
    for m in range(M):
        d=m*step
        while D[j+1]<d: j+=1
        t=(d-D[j])/(D[j+1]-D[j]); Q.append(tuple(u+(v-u)*t for u,v in zip(p[j],p[(j+1)%N])))
    T_=[]
    for m in range(M): a,b=Q[m-1],Q[(m+1)%M]; v=[q-w for q,w in zip(b,a)]; l=math.sqrt(sum(q*q for q in v)); T_.append([q/l for q in v])
    speed=[30.0]*M; legs=[]; g=lambda d:T_[int(d/step)%M][1]
    for i in range(8):
        d,end,v,t=at[i],at[i+1],0.0,0.0; row=[0.0]; dt=.005; n=0
        while end-d>.02 and n<20000:
            up=g(d); acc=-GRAV*up-.0011*v*v*(v>CRUISE)
            if v<CRUISE and up<.25: acc+=PICK*(1-.6*v/CRUISE)
            v+=acc*dt; v=min(max(v,min(LIFT,PICK*n*dt+.4)),TOP); v=min(v,math.sqrt(2*BRAKE*(end-d))+.15); d+=v*dt; n+=1; speed[int(d/step)%M]=v
            if n%10==0: row.append(min(d,end)-at[i])
        row.append(end-at[i]); legs.append([round(u,2) for u in row])
    speed=smooth(speed,6); bank=[]
    for m in range(M):
        a,b=T_[m-3],T_[(m+3)%M]; turn=a[0]*b[2]-a[2]*b[0]; k=turn/(6*step); bank.append(max(-48.0,min(48.0,math.degrees(math.atan(speed[m]**2*k/GRAV*.8)))))
    bank=smooth(bank,6,3); near=lambda d:min(min(abs(d-q),total-abs(d-q)) for q in at); bank=[b*min(1,max(0,(near(m*step)-66)/60)) for m,b in enumerate(bank)]
    return dict(path=Q,way=T_,bank=bank,at=at[:8],legs=legs,step=step,total=total,speed=speed)
TRACK=lay()
if __name__=='__main__':
    X=TRACK
    for i in range(8):
        a,b=X['at'][i],(X['at']+[X['total']])[i+1]; k=range(int(a/X['step']),int(b/X['step'])-1); print('%-22s %5d long %5.1f s  top speed %3d  steepest %3d down %3d up  lean %3d..%3d  high %3d..%3d'%(STOPS[i][1],b-a,(len(X['legs'][i])-1)*TICK,max(X['speed'][j] for j in k),-math.degrees(math.asin(min(X['way'][j][1] for j in k))),math.degrees(math.asin(max(X['way'][j][1] for j in k))),min(X['bank'][j] for j in k),max(X['bank'][j] for j in k),min(X['path'][j][1] for j in k),max(X['path'][j][1] for j in k)))
    print('once round %d long, %.0f s and the stops'%(X['total'],sum(len(l)-1 for l in X['legs'])*TICK),'points',len(X['path']))
