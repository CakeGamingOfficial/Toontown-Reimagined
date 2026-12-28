from pieces import *
bad=0
for n in PIECE:
    try: m=model(n); t=sum(len(g[3])//3 for g in m.parts.values()); print(n,t,end='  ')
    except Exception as e: bad+=1; print('\nBAD',n,repr(e))
print('\n',len(PIECE),'pieces, bad',bad)
