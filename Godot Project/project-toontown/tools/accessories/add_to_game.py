# Puts our own accessories in the game's list and Clarabelle's catalog. Run from the project folder; running it again replaces
# what it added before. Ours are the 90s of each kind: 191-199 hats, 291-299 glasses, 391-399 backpacks, 491-499 shoes. The second twenty are 701-720.
import io,json,os
D='res://assets/toons/accessories/custom/'; B='assets/toons/accessories/catalog.json'; J='assets/catalog/issue.json'
# model, name, the original accessory number whose fit it borrows
HATS=[('cream_pie','Cream Pie Hat',5),('rubber_duck','Rubber Duck Hat',5),('pancakes','Pancake Stack Hat',5),('watermelon','Watermelon Helmet',43),('traffic_cone','Traffic Cone Hat',5),('toadstool','Toadstool Hat',5),('birthday_cake','Birthday Cake Hat',5),('daisy_crown','Daisy Crown',14)]
GLASSES=[('hypno_glasses','Swirly Glasses',1),('sunflower_shades','Sunflower Shades',1),('fried_egg_glasses','Sunny Side Up Glasses',1),('boing_glasses','Boing-Boing Glasses',1)]
PACKS=[('wind_up_key','Wind-Up Key',5),('turtle_shell','Turtle Shell',5),('guitar','Guitar',5),('balloon_bunch','Balloon Bunch',5),('seltzer_pack','Seltzer Tanks',5)]
SHOES=[('bowling_shoes','Bowling Shoes','shoes'),('ladybug_boots','Ladybug Boots','boots_long'),('rainbow_high_tops','Rainbow Hi Tops','boots_short')]
MORE=[('hat',800,[('octopus','Octopus Hat',5),('dropped_cone','Dropped Ice Cream Hat',5),('popcorn','Popcorn Hat',5),('burger','Burger Hat',5),('birds_nest',"Bird's Nest Hat",5),('cactus_pot','Cactus Pot Hat',5),('teapot','Teapot Hat',5),('gumball_machine','Gumball Machine Hat',5)]),
    ('glasses',500,[('donut_glasses','Donut Glasses',1),('pizza_glasses','Pizza Glasses',1),('butterfly_glasses','Butterfly Glasses',1),('wiper_glasses','Rainy Day Glasses',1)]),
    ('backpack',1200,[('snail_shell','Snail Shell',5),('cuckoo_clock','Cuckoo Clock',5),('crayon_box','Crayon Box',5),('big_fan','Big Fan',5),('strawberry_pack','Strawberry Pack',5)]),
    ('shoes',800,[('checkered_slip_ons','Checkered Slip-Ons','shoes'),('bumblebee_boots','Bumblebee Boots','boots_long'),('galaxy_high_tops','Galaxy Hi Tops','boots_short')])]
def read(p): raw=io.open(p,encoding='utf8',newline='').read(); return raw,json.loads(raw)
def write(p,raw,data,**k):
    out=json.dumps(data,**k); out=out.replace('\n','\r\n') if '\r\n' in raw else out
    # A virus scanner can hold a file for a moment, so it is written beside it and swapped in.
    with io.open(p+'.new~','w',encoding='utf8',newline='') as f: f.write(out+raw[len(raw.rstrip()):])
    os.replace(p+'.new~',p)
new={}; rows=[]
had={'hat':HATS,'glasses':GLASSES,'backpack':PACKS,'shoes':SHOES}; groups=[('hat',191,800,HATS,0),('glasses',291,500,GLASSES,0),('backpack',391,1200,PACKS,0),('shoes',491,800,SHOES,0)]; at=701
for slot,price,things in MORE: groups.append((slot,at,price,things,len(had[slot]))); at+=len(things)
for slot,first,price,things,past in groups:
    for i,(slug,name,fit) in enumerate(things):
        n=past+i; code='%sow%d'%(slot[0],n+1); r={'slot':slot}
        if slot=='shoes': r.update(mesh=fit,texture=D+slug+'.png',long_texture=D+slug+'_long.png' if fit=='boots_long' else '',index={'shoes':1,'boots_short':2,'boots_long':3}[fit])
        else: r.update(model=D+slug+'.glb',texture='',index=fit,hide_ears=False,hide_lashes=False)
        r.update(name=name,code=code,tex=90+n,color=0); new[str(first+i)]=r; rows.append({'kind':'accessory','id':first+i,'name':code,'price':price,'gender':'','slot':slot})
raw,book=read(B); ours=lambda n:(100<int(n)<500 and 90<int(n)%100<100) or 700<int(n)<721
book['items']={k:v for k,v in book['items'].items() if not ours(k)}; codes={v.get('code') for v in book['items'].values()}; names={v.get('name') for v in book['items'].values()}
assert not [v for v in new.values() if v['code'] in codes or v['name'] in names]; book['items'].update(new)
one=raw.lstrip()[1]!='\n' and raw.lstrip()[1]!='\r'; write(B,raw,book,ensure_ascii=False,**({'separators':(',',':') if '": ' not in raw[:300] else (', ',': ')} if one else {'indent':len(raw.splitlines()[1])-len(raw.splitlines()[1].lstrip()) or '\t'}))
raw,shop=read(J)
for i,w in enumerate(shop['weeks']): w[:]=[r for r in w if not (r.get('kind')=='accessory' and ours(r['id']))]+[rows[(i+10*k)%40] for k in range(4)]      # all 40 come round within ten weeks
write(J,raw,shop,ensure_ascii=False,indent=1); print(len(new),'accessories')
