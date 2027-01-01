# Puts our own teleports in the game's list and Clarabelle's catalog. Run from the project folder; running it again replaces
# what it added before. The portable holes are 601-620, and the 15 with an act of their own are 621-635.
# The ten rarest are 636-645: one of them every third week, so a given one comes round about twice in the whole run of 78 weeks.
import io,json,os
B='assets/toons/accessories/catalog.json'; J='assets/catalog/issue.json'
HOLES=[('flowers','Flower Patch Hole'),('lily','Lily Pond Hole'),('pie','Cream Pie Hole'),('donut','Donut Hole'),('space','Outer Space Hole'),('candy','Candy Cane Hole'),('snow','Snowbank Hole'),('lava','Volcano Hole'),('sea','Seaside Hole'),('rainbow','Rainbow Hole'),('record','Record Player Hole'),('pumpkin',"Jack-o'-Lantern Hole"),('gears','Clockwork Hole'),('burrow','Bunny Burrow Hole'),('mouth','Big Mouth Hole'),('bath','Bubble Bath Hole'),('treasure','Treasure Hole'),('storm','Stormcloud Hole'),('paint','Paint Splat Hole'),('party','Party Hole')]
ACTS=[('drain','Down the Drain'),('cannon','Human Cannonball'),('saucer','Beam Me Up'),('anvil','Flat as a Pancake'),('balloon','Full of Hot Air'),('hat','Now You See Me'),('gift','Special Delivery'),('twister','Twist and Shout'),('banana','Banana Split'),('bubble','Bubble Trouble'),('fish','Fish Food'),('tv','Channel Surfing'),('hook','Hook, Line and Sinker'),('snowball','Snowball Express'),('trapdoor',"Don't Look Down")]
RARE=[('paper','Paper Airplane'),('rocket','Blast Off'),('frog','Frog in the Throat'),('pan','Flip Out'),('pencil','Back to the Drawing Board'),('copies','Four of a Kind'),('hand','Helping Hand'),('disco','Disco Fever'),('pinball','Full Tilt'),('slingshot','Long Shot')]
def read(p): raw=io.open(p,encoding='utf8',newline='').read(); return raw,json.loads(raw)
def write(p,raw,data,**k):
    out=json.dumps(data,ensure_ascii=False,**k); out=out.replace('\n','\r\n') if '\r\n' in raw else out
    # A virus scanner can hold a file for a moment, so it is written beside it and swapped in.
    with io.open(p+'.new~','w',encoding='utf8',newline='') as f: f.write(out+raw[len(raw.rstrip()):])
    os.replace(p+'.new~',p)
new={}; holes=[]; acts=[]; rare=[]
for i,(look,name) in enumerate(HOLES+ACTS+RARE):
    code='mot%d'%(i+1); act=i>=20; new[str(601+i)]=dict({'slot':'teleport','look':look,'index':i+1,'name':name,'code':code,'tex':0,'color':0},**({'act':True} if act else {}))
    (rare if i>=35 else acts if act else holes).append({'kind':'accessory','id':601+i,'name':code,'price':3500 if i>=35 else 1500 if act else 800,'gender':'','slot':'teleport'})
raw,book=read(B); book['items']={k:v for k,v in book['items'].items() if v['slot']!='teleport' or int(k)>1000}
codes={v.get('code') for v in book['items'].values()}; names={v.get('name') for v in book['items'].values()}
assert not [k for k,v in new.items() if v['code'] in codes or v['name'] in names or k in book['items']]; book['items'].update(new)
write(B,raw,book,separators=(',',':') if '": ' not in raw[:300] else (', ',': '))
raw,shop=read(J)
for i,w in enumerate(shop['weeks']): w[:]=[r for r in w if r.get('slot')!='teleport']+[holes[i*2%20],holes[(i*2+1)%20],acts[i*2%15],acts[(i*2+1)%15]]+([rare[i//3%10]] if i%3==1 else [])      # all but the rare ones come round within ten weeks
write(J,raw,shop,indent=1); print(len(new),'teleport')
