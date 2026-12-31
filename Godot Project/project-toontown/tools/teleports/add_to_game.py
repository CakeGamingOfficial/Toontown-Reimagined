# Puts our own teleports in the game's list and Clarabelle's catalog. Run from the project folder; running it again replaces
# what it added before. The portable holes are 601-620, and the five with an act of their own are 621-625.
import io,json
B='assets/toons/accessories/catalog.json'; J='assets/catalog/issue.json'
HOLES=[('flowers','Flower Patch Hole'),('lily','Lily Pond Hole'),('pie','Cream Pie Hole'),('donut','Donut Hole'),('space','Outer Space Hole'),('candy','Candy Cane Hole'),('snow','Snowbank Hole'),('lava','Volcano Hole'),('sea','Seaside Hole'),('rainbow','Rainbow Hole'),('record','Record Player Hole'),('pumpkin',"Jack-o'-Lantern Hole"),('gears','Clockwork Hole'),('burrow','Bunny Burrow Hole'),('mouth','Big Mouth Hole'),('bath','Bubble Bath Hole'),('treasure','Treasure Hole'),('storm','Stormcloud Hole'),('paint','Paint Splat Hole'),('party','Party Hole')]
ACTS=[('drain','Down the Drain'),('cannon','Human Cannonball'),('saucer','Beam Me Up'),('anvil','Flat as a Pancake'),('balloon','Full of Hot Air')]
def read(p): raw=io.open(p,encoding='utf8',newline='').read(); return raw,json.loads(raw)
def write(p,raw,data,**k):
    out=json.dumps(data,ensure_ascii=False,**k); out=out.replace('\n','\r\n') if '\r\n' in raw else out
    io.open(p,'w',encoding='utf8',newline='').write(out+raw[len(raw.rstrip()):])
new={}; holes=[]; acts=[]
for i,(look,name) in enumerate(HOLES+ACTS):
    code='mot%d'%(i+1); act=i>=20; new[str(601+i)]=dict({'slot':'teleport','look':look,'index':i+1,'name':name,'code':code,'tex':0,'color':0},**({'act':True} if act else {}))
    (acts if act else holes).append({'kind':'accessory','id':601+i,'name':code,'price':1500 if act else 800,'gender':'','slot':'teleport'})
raw,book=read(B); book['items']={k:v for k,v in book['items'].items() if v['slot']!='teleport'}
codes={v.get('code') for v in book['items'].values()}; names={v.get('name') for v in book['items'].values()}
assert not [k for k,v in new.items() if v['code'] in codes or v['name'] in names or k in book['items']]; book['items'].update(new)
write(B,raw,book,separators=(',',':') if '": ' not in raw[:300] else (', ',': '))
raw,shop=read(J)
for i,w in enumerate(shop['weeks']): w[:]=[r for r in w if r.get('slot')!='teleport']+[holes[i*2%20],holes[(i*2+1)%20],acts[i%5]]      # all of them come round within ten weeks
write(J,raw,shop,indent=1); print(len(new),'teleport')
