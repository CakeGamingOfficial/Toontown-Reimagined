# Puts our own gloves in the game's list and Clarabelle's catalog. Run from the project folder; running it again replaces
# what it added before. Gloves are 501-520.
import io,json
D='res://assets/toons/accessories/gloves/'; B='assets/toons/accessories/catalog.json'; J='assets/catalog/issue.json'; PRICE=600
GLOVES=[('ladybug','Ladybug Gloves'),('bumblebee','Bumblebee Gloves'),('watermelon','Watermelon Gloves'),('rainbow','Rainbow Gloves'),('bones','Funny Bone Gloves'),('daisy','Daisy Gloves'),('zebra','Zany Zebra Gloves'),('tiger','Tiger Gloves'),('cow','Moo Moo Gloves'),('piano','Piano Gloves'),('thunder','Thunderbolt Gloves'),('flames','Hot Stuff Gloves'),('night','Starry Night Gloves'),('strawberry','Strawberry Gloves'),('swirly','Swirly Gloves'),('pizza','Pizza Gloves'),('dino','Dino Gloves'),('froggy','Froggy Gloves'),('splat','Paint Splat Gloves'),('sock','Sock Puppet Gloves')]
def read(p): raw=io.open(p,encoding='utf8',newline='').read(); return raw,json.loads(raw)
def write(p,raw,data,**k):
    out=json.dumps(data,ensure_ascii=False,**k); out=out.replace('\n','\r\n') if '\r\n' in raw else out
    io.open(p,'w',encoding='utf8',newline='').write(out+raw[len(raw.rstrip()):])
new={}; rows=[]
for i,(slug,name) in enumerate(GLOVES):
    code='mow%d'%(i+1); new[str(501+i)]={'slot':'gloves','texture':D+slug+'.png','index':i+1,'name':name,'code':code,'tex':0,'color':0}
    rows.append({'kind':'accessory','id':501+i,'name':code,'price':PRICE,'gender':'','slot':'gloves'})
raw,book=read(B); book['items']={k:v for k,v in book['items'].items() if v['slot']!='gloves'}
codes={v.get('code') for v in book['items'].values()}; names={v.get('name') for v in book['items'].values()}
assert not [k for k,v in new.items() if v['code'] in codes or v['name'] in names or k in book['items']]; book['items'].update(new)
write(B,raw,book,separators=(',',':') if '": ' not in raw[:300] else (', ',': '))
raw,shop=read(J)
for i,w in enumerate(shop['weeks']): w[:]=[r for r in w if r.get('slot')!='gloves']+[rows[i*2%20],rows[(i*2+1)%20]]      # all 20 come round within ten weeks
write(J,raw,shop,indent=1); print(len(new),'gloves')
