# Puts our own name tag designs, the name fonts and our own SpeedChat phrases in the game's list and Clarabelle's catalog.
# Run from the project folder; running it again replaces what it added before. Designs are 801-820, the original catalog's
# fonts 900-914, our own fonts 921-930, and the phrases 8001 and up. Each week has two designs, two fonts and three phrases.
import io,json,os
B='assets/toons/accessories/catalog.json'; J='assets/catalog/issue.json'; F='res://assets/gui/catalog/fonts/'; T='res://assets/toons/fonts/'
TAGS=[('bubblegum','Bubblegum'),('rainbow','Rainbow'),('starry','Starry Night'),('wooden','Wooden Sign'),('cloud','Cloud Nine'),('candy','Candy Cane'),('ribbon','Prize Ribbon'),('ticket','Golden Ticket'),('frosty','Snowflake'),('flame','Hot Stuff'),('leafy','Turning a New Leaf'),('honey','Honeycomb'),('seaside','Something Fishy'),('kapow','Kapow'),('racer','Checkered Flag'),('royal','Royal'),('pie','Cherry Pie'),('gears','Clockwork'),('hearts','Sweetheart'),('tuneful','Tuneful')]
RARE={'rainbow','starry','kapow','royal'}
OLD={1:('Shivering','Aftershock'),2:('Wonky','JiggeryPokery'),3:('Fancy','Ironwork'),4:('Silly','HastyPudding'),5:('Zany','Comedy'),6:('Practical','Humanist'),7:('Nautical','Portago'),8:('Whimsical','Musicals'),9:('Spooky','AnimGothic'),10:('Action','Danger'),11:('Poetic','Alie'),12:('Boardwalk','OysterBar'),13:('Western','RedDogSaloon'),14:('Storybook','Scurlock')}
NEW=[('Groovy',F+'Righteous.ttf',{}),('Goofy',F+'Slackey-Regular.ttf',{'down':0.08}),('Headline',F+'BowlbyOneSC-Regular.ttf',{}),('Paintbrush',F+'LakkiReddy.ttf',{'down':0.2}),('Chunky',T+'LilitaOne-Regular.ttf',{}),
('Speedy',T+'ImpressBT.ttf',{'slant':0.28}),('Laid-Back',T+'ImpressBT.ttf',{'slant':-0.24}),('Heavyweight',T+'ImpressBT.ttf',{'bold':1.0}),('Spaced Out',T+'ImpressBT.ttf',{'space':4}),('Flat as a Pancake',T+'ImpressBT.ttf',{'wide':1.35,'high':0.8})]
SAY="""Who ordered the cream pie?
I'm all ears. Literally!
That Cog needs a time-out.
Last one to the trolley is a rotten egg!
I slipped on my own banana peel.
Do I have pie on my face?
Seltzer first, questions later.
I run on jellybeans.
Anvil a great time!
Let's turn that frown upside down!
Somebody call a plumber!
My Doodle ate my homework.
Is it lunchtime yet?
Oops! Wrong gag.
Business is closed!
You quack me up!
That was un-bear-able!
Moo-ve it along!
I'm not lost. I'm exploring!
Five more minutes...
This calls for a dance break!
Stand back. I'm a professional Toon.
I've got a flower with your name on it.
Did somebody say cake?
Winner buys the ice cream!
One for the history books!
Keep calm and squirt on.
I came, I saw, I slipped.
Hop to it!
Happy pie day!
Gears everywhere! What a mess!
You had me at pie.
Let's go fishing!
I think I left the oven on.
Team Toon for the win!
My ears are burning!
That tickled my funny bone.
I'm on a roll! A cinnamon roll.
Laugh first, think later.
Sorry, my piano slipped.
Who let the Cogs out?
See you at the next party!
I need a bigger gag pouch.
Nobody panic! I have a whistle.
That's the way the cookie crumbles.
Three cheers for us!
And that is how you throw a pie!
You're one in a jellybillion!""".split('\n')
def read(p): raw=io.open(p,encoding='utf8',newline='').read(); return raw,json.loads(raw)
def write(p,raw,data,**k):
    out=json.dumps(data,ensure_ascii=False,**k); out=out.replace('\n','\r\n') if '\r\n' in raw else out
    with io.open(p+'.new~','w',encoding='utf8',newline='') as f: f.write(out+raw[len(raw.rstrip()):])
    os.replace(p+'.new~',p)
new={}; tags=[]; old=[]; ours=[]
def add(number,slot,name,code,price,**k):
    new[str(number)]=dict({'slot':slot,'look':'','index':number%100,'name':name,'code':code,'tex':0,'color':0},**k)
    return {'kind':'accessory','id':number,'name':code,'price':price,'gender':'','slot':slot}
for i,(look,name) in enumerate(TAGS): tags.append(add(801+i,'nametag',name+' Name Tag','mon%d'%(i+1),1500 if look in RARE else 600,look=look))
for n in sorted(OLD): old.append(add(900+n,'font',OLD[n][0]+' Name Font','mof%d'%n,500,font=F+OLD[n][1]+'.ttf'))
for i,(name,font,k) in enumerate(NEW): ours.append(add(921+i,'font',name+' Name Font','mof%d'%(21+i),500,font=font,own=True,**k))
says=[{'kind':'phrase','id':8001+i,'name':s,'price':100,'gender':''} for i,s in enumerate(SAY)]
raw,book=read(B); book['items']={k:v for k,v in book['items'].items() if v['slot'] not in('nametag','font') or int(k)>1000}
codes={v.get('code') for v in book['items'].values()}; names={v.get('name') for v in book['items'].values()}
assert not [k for k,v in new.items() if v['code'] in codes or v['name'] in names or k in book['items']]; book['items'].update(new)
write(B,raw,book,separators=(',',':') if '": ' not in raw[:300] else (', ',': '))
raw,shop=read(J); theirs={r['name'] for w in shop['weeks'] for r in w if r['kind']=='phrase' and r['id']<8001}
assert not theirs&set(SAY) and len(set(SAY))==len(SAY)
def keep(r): return r['kind']!='nametag' and r.get('slot') not in('nametag','font') and not(r['kind']=='phrase' and r['id']>8000)
def some(rows,week,many): return [rows[(week*many+i)%len(rows)] for i in range(many)]
for i,w in enumerate(shop['weeks']): w[:]=[r for r in w if keep(r)]+some(tags,i,2)+some(old,i,1)+some(ours,i,1)+some(says,i,3)
write(J,raw,shop,indent=1); print(len(new),'name tags and fonts,',len(says),'phrases')
