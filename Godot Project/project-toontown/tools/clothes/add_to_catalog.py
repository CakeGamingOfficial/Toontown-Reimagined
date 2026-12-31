# Puts our own shirts, outfits, shorts and skirts in the catalog. Run from the project folder after drawing them;
# running it again replaces what it added before. Ids 30201 to 30299 are ours.
import io,json
D='assets/toons/clothes/custom/'; J='assets/catalog/issue.json'
SHIRTS=[('cream_pie','Cream Pie'),('banana','Banana'),('jellybean','Jellybean Jar'),('daisy','Sunny Daisy'),('rubber_duck','Rubber Duck'),('breakfast','Breakfast'),('watermelon','Watermelon'),('pizza','Pizza'),('rainbow','Rainy Rainbow'),('lightning','Thunderbolt'),('tuxedo','Tuxedo'),('xylophone','Xylophone'),('tropical','Tropical'),('cactus','Cactus'),('cow','Cow Spots'),('bumblebee','Bumblebee'),('popcorn','Popcorn'),('planet','Outer Space'),('goldfish','Goldfish'),('busted_cog','Busted Cog')]
OUTFITS=[('pirate','Buccaneer'),('astronaut','Astronaut'),('chef','Chef'),('superhero','Superhero'),('ringmaster','Ringmaster'),('detective','Detective'),('firefighter','Firefighter'),('wizard','Wizard'),('knight','Knight'),('jester','Jester')]
BOTTOMS=[('denim_patch','Patched Denim'),('polka_dot','Polka Dot'),('picnic','Picnic'),('rainbow_stripe','Rainbow Stripe'),('hot_rod','Hot Rod'),('sunflower','Sunflower'),('city_night','City Night'),('lollipop','Lollipop'),('fish_scale','Fish Scale'),('piano','Piano')]
at=30200
def row(slug,name,piece,price):
    global at; at+=1; R='res://'+D+slug
    return {"kind":"clothing","id":at,"name":name+' '+piece.title(),"price":price,"gender":"","piece":"shirt" if piece=='shirt' else "bottom","tex":at,"color":27,"map":R+'_'+piece+'.png',"sleeve":R+'_sleeve.png' if piece=='shirt' else "","skirt":piece=='skirt',"color_index":0}
A=[row(s,n,'shirt',160) for s,n in SHIRTS]; B=[[row(s,n,'shirt',200),row(s,n,'shorts',160),row(s,n,'skirt',160)] for s,n in OUTFITS]; C=[[row(s,n,'shorts',140),row(s,n,'skirt',140)] for s,n in BOTTOMS]
raw=io.open(J,encoding='utf8',newline='').read(); data=json.loads(raw); ours=lambda r:r.get('kind')=='clothing' and 30200<r['id']<30300
data['clothes']=[r for r in data['clothes'] if not ours(r)]+A+sum(B,[])+sum(C,[])
for i,w in enumerate(data['weeks']): w[:]=[r for r in w if not ours(r)]+[A[i%20],A[(i+10)%20]]+B[i%10]+C[(i+5)%10]      # everything comes round within ten weeks
# Every Toon can buy and wear both shorts and skirts, so none of them are only for boys or girls.
for w in [data['clothes']]+data['weeks']+[m['items'] for m in data['months']]:
    seen=set(); keep=[]
    for r in w:
        if r.get('piece')=='bottom':
            r['gender']=''; look=(r['map'],r['color'],r['skirt'])
            if w is not data['clothes'] and look in seen: continue      # the boys' and the girls' copy of the same shorts
            seen.add(look)
        keep.append(r)
    w[:]=keep
out=json.dumps(data,ensure_ascii=False,indent=1)
if '\r\n' in raw: out=out.replace('\n','\r\n')
io.open(J,'w',encoding='utf8',newline='').write(out+raw[len(raw.rstrip()):]); print(at-30200,'pieces')
