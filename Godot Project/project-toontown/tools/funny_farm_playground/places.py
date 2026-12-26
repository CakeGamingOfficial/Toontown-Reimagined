"""Oswald's walk around the playground, and the rows other scripts keep by hand."""
import sys,os,json,io
P=sys.argv[1]; sys.argv=['x',os.devnull]; HERE=os.path.dirname(os.path.abspath(__file__)); src=open(os.path.join(HERE,'build.py'),encoding='utf-8').read(); g={'__file__':os.path.join(HERE,'build.py')}
exec(compile(src[:src.index('plan=dict(')],'build.py','exec'),g); H,curve,LINES=g['H'],g['curve'],g['LINES']
west,east=LINES[2][0],LINES[3][0]
walk=[[(-14,96)]+west[5:-4]+[(-86,13)],[(-86,13),(-74,8),(-63,6)],[(-63,6),(-62,-14),(-62,-29),(-62,-40),(-61,-52),(-46,-59),(-30,-62)],[(-30,-62),(-15,-54),(0,-51),(15,-54),(30,-62)],[(30,-62),(46,-59),(61,-52),(62,-40),(62,-29),(62,-14),(63,6)],[(63,6),(74,8),(81,13)],[(81,13)]+east[::-1][4:-5]+[(14,96)],[(14,96),(0,94),(-14,96)]]
pt=lambda p:[round(p[0],1),round(H(*p),1),round(p[1],1)]; N='abcdefgh'
f=P+'/assets/chars/classic_routes.json'; t=io.open(f,encoding='utf-8',newline='').read(); rows=json.loads(t)
for r in rows:
    if r.get('id')!='oswald': continue
    r['nodes']={N[i]:pt(w[0]) for i,w in enumerate(walk)}; r['links']={N[i]:[N[(i+1)%8]] for i in range(8)}; r['vias']={N[i]+'>'+N[(i+1)%8]:[pt(p) for p in w[1:-1]] for i,w in enumerate(walk)}
    for w in walk:
        for p in w:
            if g['road'](*p)>-1: print('Oswald leaves the path at',p)
sep=(', ',': ') if '", "' in t or '": ' in t else (',',':'); lines=t.count('\n')
out=json.dumps(rows,separators=sep) if lines<3 else None
if out is None:
    a=t.index('"oswald"'); s=t.rindex('{',0,a); e=json.JSONDecoder().raw_decode(t[s:])[1]+s; ind=json.dumps([r for r in rows if r.get('id')=='oswald'][0],separators=sep); out=t[:s]+ind+t[e:]
io.open(f,'w',encoding='utf-8',newline='').write(out+('\n' if lines and not out.endswith('\n') else ''))
print('drops',[[x,-z,round(H(x,z),2)] for x,z in((0,112),(-30,99),(-97,50),(-95,8),(-62,-10),(-30,-60),(30,-60),(62,-10),(95,8),(84,40),(20,60),(-20,60),(0,36))])
pts=[(20,40),(-20,66),(50,20),(34,82),(70,40),(100,40),(-108,60),(-50,100),(-46,14),(-75,-14),(76,-10),(-36,-52),(36,-52),(-16,-78),(16,-78),(-80,-70),(80,-70),(104,-30),(-104,20),(20,108)]
for p in pts:
    if g['inside'](*p)<3 or g['shore'](*p)>-1: print('bad treasure',p)
print('treasure',[[x,-z,round(H(x,z)+.05,2)] for x,z in pts])
