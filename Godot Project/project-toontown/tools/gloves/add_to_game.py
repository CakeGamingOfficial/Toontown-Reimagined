# Puts our own gloves in the game's list of gloves and Clarabelle's weekly catalog. Run from the project folder; running it
# again replaces what it added before. They are pairs 51 and up in assets/toons/gloves/gloves.json, after the 50 that can be recolored.
import io,json
D='res://assets/toons/accessories/gloves/'; J='assets/catalog/issue.json'; PRICE=600
GLOVES=[('ladybug','Ladybug Gloves'),('bumblebee','Bumblebee Gloves'),('watermelon','Watermelon Gloves'),('rainbow','Rainbow Gloves'),('bones','Funny Bone Gloves'),('daisy','Daisy Gloves'),('zebra','Zany Zebra Gloves'),('tiger','Tiger Gloves'),('cow','Moo Moo Gloves'),('piano','Piano Gloves'),('thunder','Thunderbolt Gloves'),('flames','Hot Stuff Gloves'),('night','Starry Night Gloves'),('strawberry','Strawberry Gloves'),('swirly','Swirly Gloves'),('pizza','Pizza Gloves'),('dino','Dino Gloves'),('froggy','Froggy Gloves'),('splat','Paint Splat Gloves'),('sock','Sock Puppet Gloves')]
def read(p): raw=io.open(p,encoding='utf8',newline='').read(); return raw,json.loads(raw)
def write(p,raw,data,**k):
    out=json.dumps(data,ensure_ascii=False,**k); out=out.replace('\n','\r\n') if '\r\n' in raw else out
    io.open(p,'w',encoding='utf8',newline='').write(out+raw[len(raw.rstrip()):])
LIST='assets/toons/gloves/gloves.json'; raw=io.open(LIST,encoding='utf8',newline='').read(); nl='\r\n' if '\r\n' in raw else '\n'
old=json.loads(raw); pairs=[p for p in old if p['id']<51]; later=[p for p in old if p['id']>70]; assert [p['id'] for p in pairs]==list(range(1,51)); rows=[]
for i,(slug,name) in enumerate(GLOVES):
    name=name.removesuffix(' Gloves')      # the game says "Gloves" by itself
    pairs.append({'id':51+i,'design':slug,'name':name,'set':'toon','main':0,'trim':0,'effect':'none','from':'weekly','price':PRICE,'fixed':True,'picture':D+slug+'.png'})
    rows.append({'kind':'gloves','id':51+i,'name':name,'design':slug,'price':PRICE,'gender':''})
pairs+=later      # the casino's pair stays at the end
assert len({p['design'] for p in pairs})==len({p['name'] for p in pairs})==len(pairs)
io.open(LIST,'w',encoding='utf8',newline='').write('['+nl+(','+nl).join('\t'+json.dumps(p,ensure_ascii=False) for p in pairs)+nl+']'+raw[len(raw.rstrip()):])
raw,shop=read(J); count=len(rows)
for i,w in enumerate(shop['weeks']): w[:]=[r for r in w if r.get('kind')!='gloves']+[rows[i*2%count],rows[(i*2+1)%count]]      # all of them come round in turn
write(J,raw,shop,indent=1); print(count,'gloves')
