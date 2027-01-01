# Puts the casino prizes in the game's lists. Clarabelle never sells them, so they are in no week. Run from the project folder;
# running it again replaces what it added before. scenes/slots/slot_prizes.gd says how the slot machine gives them.
# The gloves are pair 71 in the glove book. Accessories are 2001-2099, because the Badge Shop has 1001 and up, clothes 30301-30399 and furniture 11000-11019.
import io,json,os
C='res://assets/toons/accessories/custom/'; B='assets/toons/accessories/catalog.json'; J='assets/catalog/issue.json'; H='assets/estate/furniture/house_catalog.json'; G='assets/toons/gloves/gloves.json'; T='res://assets/toons/clothes/custom/'
def read(p): raw=io.open(p,encoding='utf8',newline='').read(); return raw,json.loads(raw)
def write(p,raw,data,**k):
    out=json.dumps(data,ensure_ascii=False,**k); out=out.replace('\n','\r\n') if '\r\n' in raw else out
    with io.open(p+'.new~','w',encoding='utf8',newline='') as f: f.write(out+raw[len(raw.rstrip()):])
    os.replace(p+'.new~',p)
def worn(slot,slug,name,fit,code): return {'slot':slot,'model':C+slug+'.glb','texture':'','index':fit,'hide_ears':False,'hide_lashes':False,'name':name,'code':code,'tex':0,'color':0}
new={2001:worn('hat','high_roller_hat','High Roller Hat',5,'cah1'),2002:worn('hat','dealer_visor',"Dealer's Visor",5,'cah2'),2003:worn('hat','slot_machine_hat','Slot Machine Hat',5,'cah3'),
    2011:worn('glasses','dice_glasses','Dice Glasses',1,'cag1'),2012:worn('glasses','lucky_shades','Lucky Seven Shades',1,'cag2'),2021:worn('backpack','poker_chip','Poker Chip Pack',5,'cab1'),2022:worn('backpack','card_fan','Card Fan Pack',5,'cab2'),
    2031:{'slot':'shoes','mesh':'boots_short','texture':C+'high_roller_hi_tops.png','long_texture':'','index':2,'name':'High Roller Hi Tops','code':'cas1','tex':0,'color':0},
    2051:{'slot':'teleport','look':'roulette','index':51,'name':'Roulette Wheel Hole','code':'cat1','tex':0,'color':0},
    2061:{'slot':'nametag','look':'highroller','index':61,'name':'High Roller Name Tag','code':'can1','tex':0,'color':0}}
raw,book=read(B); book['items']={k:v for k,v in book['items'].items() if not 2000<int(k)<2100}; codes={v.get('code') for v in book['items'].values()}; names={v.get('name') for v in book['items'].values()}
assert not [v for v in new.values() if v['code'] in codes or v['name'] in names]; book['items'].update({str(k):v for k,v in new.items()})
write(B,raw,book,separators=(',',':') if '": ' not in raw[:300] else (', ',': '))
def cloth(at,slug,name,piece): R=T+slug; return {"kind":"clothing","id":at,"name":name,"price":0,"gender":"","piece":"shirt" if piece=='shirt' else "bottom","tex":at,"color":27,"map":R+'_'+piece+'.png',"sleeve":R+'_sleeve.png' if piece=='shirt' else "","skirt":piece=='skirt',"color_index":0,"prize":-1}
A=[cloth(30301+i,s,n+' Shirt','shirt') for i,(s,n) in enumerate((('lucky_sevens','Lucky Sevens'),('royal_flush','Royal Flush'),('high_dice','Rolling Dice'),('poker_chips','Poker Chip'),('roulette','Roulette'),('jackpot','Jackpot')))]+[cloth(30311+i,'gambler',"Gambler's "+p.title(),p) for i,p in enumerate(('shirt','shorts','skirt'))]
raw,shop=read(J); shop['clothes']=[r for r in shop['clothes'] if not 30300<r['id']<30400]+A; write(J,raw,shop,indent=1)
raw,pairs=read(G); nl='\r\n' if '\r\n' in raw else '\n'; pairs=[p for p in pairs if p['from']!='casino']; assert [p['id'] for p in pairs]==list(range(1,71))
pairs.append({'id':71,'design':'gold_sparkle','name':'Gold Sparkle','set':'toon','main':0,'trim':0,'effect':'none','from':'casino','price':0,'fixed':True,'picture':'res://assets/toons/accessories/gloves/gold_sparkle.png'})
with io.open(G,'w',encoding='utf8',newline='') as f: f.write('['+nl+(','+nl).join('\t'+json.dumps(p,ensure_ascii=False) for p in pairs)+nl+']'+raw[len(raw.rstrip()):])
raw,house=read(H); f=house['furniture']
for k,m,flags in((11000,'slot_machine',0),(11001,'slot_machine_gold',0),(11010,'casino_neon',8),(11011,'card_table',32),(11012,'dice_seat',0),(11013,'bean_fountain',0)): f[str(k)]={'model':m+'.glb','scale':1.0,'flags':flags}
write(H,raw,house,indent=1); print(len(new),'accessories',len(A),'clothes')
