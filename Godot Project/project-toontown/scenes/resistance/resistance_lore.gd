extends RefCounted

## What the Toon Resistance says when a toon walks up. The leaders say hello and
## explain their outpost. One Ranger at each tells stories about the Resistance,
## and the other talks about that Cog HQ. A third one sells things for Sprockets, and
## what they say is in SHOP_TALK. Every talk is a list of pages, and each
## visit gives the next talk, then starts over so nobody misses one.
##
## Nothing here gives away who the Cogs answer to. That is for the HQ tasklines.

const TALKS: Dictionary = {
	"Lord Lowden Clear": [
		["AHEM! Is this thing on?", "Lord Lowden Clear, of the Toon Resistance! I am never quiet, and I am always clear.", "We have an outpost at every Cog Headquarters now. Look for the pie on the gold star."],
		["Five outposts, five leaders, fifteen Rangers, and one very large megaphone.", "The megaphone is mine.", "If a Cog HQ ever gets too much for you, find our outpost and catch your breath."],
		["People ask me, \"Lord Lowden, must you shout?\"", "I tell them, \"PARDON?\"", "Say hello to Noah, Loosie, Justin, Birdie and Tess for me. They can probably hear me from here."],
	],
	"Noah Sale": [
		["Noah Sale, Toon Resistance. I used to sell doormats door to door.", "I got walked all over.", "Now nobody can sell me anything. Go on, try it. No sale!"],
		["See that factory? Sellbot suit parts come out of there, and you can win them.", "Put on enough of them and the Sellbots will think you are one of the team.", "Just don't let them put you on commission."],
		["This van and I crashed into this pit together.", "A Name Dropper offered me a tow truck. Two easy payments!", "No sale. We live here now."],
	],
	"Rusty Hinges": [
		["I'm Rusty Hinges. I creak a bit in the mornings.", "Want to know how the Resistance started? With one pie.", "A Cold Caller knocked on a Toon's door at dinner time. Dessert was already in their hand."],
		["The first Rangers met in a broom closet. There were nine of us in there.", "It was a sweeping success."],
		["Our badge is a cream pie on a gold star.", "The star is for courage. The pie is in case courage doesn't work."],
		["The uniform is green so we can hide in the grass.", "Then we got posted to a junkyard. Nobody has brought it up with Lord Lowden."],
	],
	"Sue Pervise": [
		["Sue Pervise. I keep an eye on things. Both eyes, actually.", "The big doors behind you lead to the Sellbot boss. You need a full Sellbot suit to get in there."],
		["The Sellbots walk the same loop around this pit all day long.", "They never look down. Nobody ever made a sale by looking down."],
		["I have been counting Sellbots since breakfast.", "Two hundred and twelve. Or it might be the same one walking past two hundred and twelve times."],
		["Bring friends into the Factory. The Foreman never counts how many Toons clock in.", "He does count how many clock out, and he hates that part."],
	],
	"Loosie Change": [
		["Shh! I'm Loosie Change, and I'm hiding.", "*jingle*", "I'm not very good at it."],
		["I find coins all over this yard, and I give away every one.", "It drives the Cashbots up the wall. They think money is for keeping!"],
		["The trains here go to the Mints. That's where you can win Cashbot suit parts.", "Take a friend, take plenty of gags, and please don't lick the bullion. It isn't chocolate. I checked."],
	],
	"Penny Wise": [
		["Penny Wise. I look after the Resistance's piggy bank. It's the one on the roof.", "We put it up there so the Cashbots would have to ask for a ladder.", "They are too cheap to buy one."],
		["This boxcar was lost for years. The Cashbots wrote it off their books.", "So as far as they know, we are standing in nothing at all."],
		["Lord Lowden once sent us a secret message. He shouted it.", "The whole yard heard it. Luckily it was only a birthday song."],
		["Rangers have three rules. Never leave a friend behind, never waste a pie...", "...and I am always forgetting the third one. I think it was about writing things down."],
	],
	"Bill Fold": [
		["Bill Fold. I keep things flat and tidy.", "Every train in this yard is full of money, and not one Cashbot has ever bought a snack with it."],
		["Watch your toes on the tracks. The trains don't stop for anybody.", "I asked one to. It went right through my lunch."],
		["The Cashbots have a boss in the big vault. You need a full Cashbot suit before the door opens for you.", "I hear he keeps a safe on hand. Several, in fact. He throws them."],
		["I once saw a Short Change drop a nickel.", "It took four Cogs and a crane to pick it up. They sent him a bill for the crane."],
	],
	"Justin Case": [
		["Justin Case. I packed for everything.", "Umbrella. Second umbrella. Umbrella for the umbrellas.", "You never know!"],
		["You want Lawbot suit parts? They keep those in the District Attorney's Offices.", "Bring a spare gag. Then bring a spare for the spare."],
		["What if it rains? What if it snows? What if it rains snow?", "I have a suitcase for that. It's somewhere in the middle of the pile.", "Please don't touch the pile."],
	],
	"Paige Turner": [
		["Paige Turner! I'm writing the history of the Toon Resistance.", "Chapter one is about a pie. So are chapters two to eleven."],
		["The Rangers once held a secret meeting in the Toontown library.", "It was the quietest meeting we ever had. Lord Lowden waited outside. We still heard him."],
		["Did you know that every outpost was built from something the Cogs threw away?", "They throw away the best things. They have no imagination at all."],
		["I asked Justin for one pencil for my book.", "He gave me a suitcase of pencils, and a suitcase of erasers. Just in case."],
	],
	"Al E. Bye": [
		["Al E. Bye. I wasn't here, I didn't see you, and I was at home all evening.", "Sorry. That's a habit you pick up around Lawbots."],
		["The Lawbots go by the book. They wrote the book, too. It's very dull.", "There's no pie in it anywhere."],
		["Do you see that courthouse? A full Lawbot suit gets you in to see the Chief Justice.", "He has never once let anybody off. Not even off early for lunch."],
		["This is a good spot, back here behind the steps.", "The Lawbots never come looking. There isn't a form for it."],
	],
	"Birdie Fore": [
		["Birdie Fore, undercover caddy. Nice to meet you. FORE!", "Oh, sorry. That's just my name. You can get up now."],
		["I have been playing on this course for weeks to keep my cover.", "My best score is a hundred and six. That was on the first hole."],
		["Bossbot suit parts are out on the golf courses. Take one of the karts.", "Watch out for the greens. And the sand. And the golf balls. FORE! Sorry."],
	],
	"Chip Shott": [
		["Chip Shott. When Birdie yells, you duck.", "She's a duck, so that's easy for her. It took me a while."],
		["The golf ball on top is our lookout. We painted it so well that a Bossbot tried to hit it.", "He is still looking for his club."],
		["Every Ranger gets one nickname. Mine was \"Hey You\" for the first month.", "Then I got a name tag. It says \"Hey You\"."],
		["The best Ranger I ever knew stopped nine Cogs with one banana peel.", "It was a very big peel, and they were walking in a line."],
	],
	"Sandy Trapp": [
		["Sandy Trapp. I dug this bunker myself. It took me all winter.", "I'm still finding sand in my ears."],
		["The Bossbots think they are in charge of everybody.", "Ask one who does all the work. He will have to get back to you."],
		["The big clubhouse is where the C.E.O. has his dinner. You need a full Bossbot suit to be let in.", "Don't expect to be fed. You'll be the waiter."],
		["The sign says to keep off the sand. Bossbots follow every sign they see.", "It's the best lock we have."],
	],
	"Doug Tunnels": [
		["Shh! Close the door. Well, it closes itself. Shh anyway!", "Doug Tunnels, Toon Resistance. The Cogs think this is a broom closet.", "No Cog has ever looked inside. That would mean sweeping."],
		["Out there is Pipeline Pass. The Cogs are digging from Toontown down to somewhere very big.", "I asked one where it goes. It said I would have to fill in a form.", "I ate the form."],
		["The big doors at the far end go to Red Tape Row. They open for anybody.", "It's getting out again that takes three signatures."],
		["Catch your breath in here, and grab some treats. Mina has gags if you're low.", "The Cogs out there are big ones. Bring a friend, or bring a very long ladder."],
	],
	"Doug Through the Door": [
		["Still here! We're all right. Cole has thirty-six sandwiches left.", "He had thirty-seven this morning. He says he doesn't know what happened."],
		["Shh! A Cog is coming!", "No, that was Wanda. She walked into the mop again."],
		["Cole packed forty sandwiches and no flashlight. He says you can't eat a flashlight.", "We have sat on nine sandwiches so far."],
		["A Cog came by for a broom this morning. He rattled the locks, and he sighed, and he went away.", "We all held our breath. Mina held a pie."],
		["Wanda found a second door! It was very exciting.", "It was the first door. She had turned around."],
		["Tell Lord Lowden that we're fine. But don't bring him here.", "We'd like to stay hidden."],
	],
	"Doug After One Key": [
		["One down, two to go! Cole wanted to celebrate, so we had sandwiches.", "We were going to have sandwiches anyway."],
		["It's so much quieter without the whistling.", "Now we can hear Cole chewing."],
		["The dustpan key has a dustpan on it. Mina has swept the whole closet. Twice.", "There's nowhere to put the dust. It's in the corner. We've named it."],
		["A Cog came by with a bandage on his foot. He looked up at the door for a long time.", "He's walking on the other side of the road now."],
		["Two locks! That's hardly any locks. That's what I tell Wanda.", "Mop Key next, then the Broom Key. We're asking around. Quietly. Through a door."],
	],
	"Doug After Two Keys": [
		["Two down, one to go! If anybody asks, there are no brooms in here.", "There are eleven. And Wanda is not sitting on any of them."],
		["A Cog came by and asked the door if it had seen number 41.", "Wanda said no. OUT LOUD. He said \"thank you\" and left."],
		["Cole dropped a crumb on the floor. We all waited.", "Nothing happened. Nobody came! It was beautiful."],
		["Mina has the Mop Key's mop, Cole has the dustpan, and Wanda has... nothing. She has nothing. Next question.", "It's the cleanest closet in Cog Nation."],
		["One lock! You could nearly knock it off with a sandwich.", "Cole says no. Cole says that every single time."],
	],
	"Wanda Off": [
		["Wanda Off. I'm the guide! I have never been lost.", "I've been early to a lot of places nobody was going to."],
		["I knew this was a closet. I said so as soon as we had been in it for a day."],
		["My map works fine. It's the tunnel that's upside down."],
	],
	"Cole Mines": [
		["Cole Mines. I packed the sandwiches. Would you like one? They're mostly cheese.", "The others are mostly dark."],
		["I forgot the flashlight. Everybody brings that up.", "Nobody brings up how good the sandwiches were."],
	],
	"Rhea Lentless": [
		["Get in, quick! Rhea Lentless, Toon Resistance. The Cogs think this is a supply closet.", "You need a form to open it. They ran out of forms. The forms are in here."],
		["That's Red Tape Row. Every rule the Cogs have ever made is in those drawers.", "I've read the first nine thousand. They're all about the other rules."],
		["Don't bother taking a number. I took one on the day I got here.", "They're on number three."],
		["The city of Cog Nation is behind the gates at the end. The Cogs say it's in a meeting.", "We don't know how to get in yet. We're working on it."],
		["The Strongholds here are worse than the ones on Pipeline Pass. Everybody inside got promoted.", "Bring three friends. Bring all of your gags. Bring a pen."],
	],
	"Miss Placed": [
		["You found us! Miss Placed, Toon Resistance. I run the Lost and Found.", "The Cogs never come in here. They would have to admit that they lost something.", "Everything on these shelves is theirs. The bear is theirs too. Nobody will say whose."],
		["Grab some treats, and take a nap if you need one. Finn has gags, and the desk has ToonTasks.", "There's a board by the door if you want company out there. You will."],
		["Now that you've been here, you can teleport back. Look for the suitcase on your map.", "If the city ever gets the better of you, this is where you'll wake up."],
		["One of our leaders comes by every day. They take turns.", "They used to come all at once. We ran out of chairs, so now we have hats."],
		["A Big Cheese once stood outside that door for an hour. His umbrella is right over your head.", "He looked at the sign. He looked at the sky. Then he went to buy a new one."],
	],
	"Tess Tube": [
		["Oh, hello! Tess Tube, inventor. Everything I make works!", "It just never does the thing I made it for.", "That toaster makes excellent weather."],
		["This crate was marked \"Defective\", so nobody ever opened it.", "I put a workshop inside. Then I put too much workshop inside."],
		["The labs here are full of Protobot suit parts. They test everything twice.", "I only test once. I run away faster that way."],
	],
	"Mal Function": [
		["Mal Function. I hold things while Tess turns them on.", "This used to be a different color, and so did I."],
		["Protobots are what you get when Cogs try to have new ideas.", "They made a whole department for it. They still had to copy somebody."],
		["The boxing glove on the roof was meant to be a doorbell.", "It does tell us when somebody is at the door."],
		["Don't stand near the labs when the lights flicker. That's a test.", "If the lights go off, that's a failed test. If they turn green, start running."],
	],
	"Polly Graff": [
		["Polly Graff. I can always tell when somebody is fibbing.", "Go on, tell me your name. Hm. That one was true."],
		["I tested every Ranger who ever joined. I ask them one question.", "\"Do you like pie?\" Nobody has ever failed it."],
		["Lord Lowden told me he can whisper.", "The needle went right off the page."],
		["The outposts send each other letters by pie. You bake the note inside.", "It's slow, and it's messy, and it's the best mail I have ever had."],
	],
}
## New talks, for a Toon who has done that many steps of the HQ's taskline. The newest comes
## first, and a Toon who has not come that far never hears it.
const _NEWS_AFTER: Array[int] = [3, 5, 7]
const _NEWS: Dictionary = {
	"Rusty Hinges": ["sell.hq", [
		["Noah showed me the gear that you brought back. I tried it on my hinges.", "Too big. I don't squeak any less, but now I squeak louder."],
		["Forty Protobots! The Resistance was started by nine Toons in a closet.", "Nine against forty. Those are good odds, if you bring enough pie."],
		["You beat the V.P., and Noah smiled! I have it on the calendar!", "In all my years, I've only seen him smile once. That was today."],
	]],
	"Sue Pervise": ["sell.hq", [
		["I've been watching the Gear Factory. Big boxes go out of the back at night.", "Whatever is in them, the Sellbots aren't trying to sell it. That worries me."],
		["Now that we know they're building Protobots, I know what the trucks are for.", "They go to a lab. I waved at one. It waved back. I didn't like that."],
		["It's gone quiet since you beat the V.P. The Sellbots walk the loop the other way around now.", "They think it will help."],
	]],
	"Penny Wise": ["cash.hq", [
		["I counted the money going into the Mints, and the money coming out.", "They don't match! Somebody is spending it, and it isn't a Cashbot."],
		["So all that money pays for Research. We only ever researched one thing.", "It was which pie flies the farthest. It was cream."],
		["Loosie ran around the whole yard, jingling, while you beat the C.F.O.!", "Rangers have three rules, and I remember the third one now. Never tell Loosie to be quiet."],
	]],
	"Bill Fold": ["cash.hq", [
		["The Dollar Mint is missing a page from its books. I looked under everything.", "I found a sandwich. It wasn't the page."],
		["The invoices say \"listening machines\". They bought hundreds of them.", "If you want to know what a Toon thinks is funny, you could just ask!"],
		["The C.F.O. has stopped throwing safes. He says they cost too much to pick up.", "He should have thought of that before he threw forty."],
	]],
	"Paige Turner": ["law.hq", [
		["My book has a new chapter. It's about the B Office, and the rubber chicken who had to go to court.", "The chicken won."],
		["One joke that they haven't got! I looked through the whole library for it.", "I laughed so much that they asked me to leave."],
		["The last chapter of my book was going to be about a pie.", "Now it's about a Toon who tore up every contract. There's still a pie in it."],
	]],
	"Al E. Bye": ["law.hq", [
		["The Lawbots have locked up jokes for years. I once told one, and I got two weekends.", "It was a good joke. It was worth it."],
		["A blank line on a contract makes a Lawbot very nervous.", "I drew a smiley face on one once. They sent for an ambulance."],
		["You tore up the contracts! So I can say it out loud. I WAS here! I DID see you!", "Oh, that feels wonderful."],
	]],
	"Chip Shott": ["boss.hq", [
		["The Bossbots asked for permission to mow the lawn. We heard them do it.", "They needed three signatures, and the grass still grew."],
		["They pay rent! I told the lookout, and he laughed so hard that he fell off the golf ball.", "He's all right. He landed in the sand."],
		["Birdie got a hole in one, and I was the only one who saw where the ball went in.", "It was my lunchbox. Don't tell her."],
	]],
	"Sandy Trapp": ["boss.hq", [
		["Every time a Bossbot mails a scorecard, he looks up at the hills first.", "I think he's checking that somebody is watching."],
		["If the Bossbots pay rent, then they aren't in charge at all.", "I told one that. He called a meeting about it. They're still in there."],
		["Birdie planted an acorn on the ninth hole. I water it every day.", "The Bossbots think it's a flag. It's the best-kept secret in the bunker."],
	]],
	"Mal Function": ["proto.hq", [
		["Tess gave me the crumpled sketches to file. I filed them under \"Uh-oh\".", "There wasn't any room left in \"Oh no\"."],
		["The machine is stuck on one joke. I tried telling it one of mine.", "It went quiet for an hour. Then it asked for the manager."],
		["The gadget is a loudspeaker! I held it the whole time, and I never knew.", "I did wonder why it kept saying hello."],
	]],
	"Polly Graff": ["proto.hq", [
		["I tested one of the Protobots. I asked if it knew a good joke.", "It said yes, and the needle didn't move. It really thinks so."],
		["The machine has every joke in Toontown, and not one of them makes it laugh.", "You can't laugh on your own. Well, I can. But I practiced."],
		["Lord Lowden whispered \"thank you\". I had my needle ready.", "It went off the page, out of the window and into the lake. But it was true!"],
	]],
}
## What the five Rangers with a Sprocket stall say. first_visit is read in order, once for each Toon.
## The others are taken in turn: greeting as the shop opens, browsing, bought and short while it is
## open, goodbye as it closes, and idle to somebody who is only standing around.
const SHOP_TALK: Dictionary = {
	"Marge Inn": {
		"first_visit": [
			"You're new! I'm Marge Inn, and this is my shop. It used to be the back half of a used car.",
			"I don't take jellybeans. I take Sprockets, the shiny brass wheels that keep a Field Office running.",
			"Beat a Field Office and every Toon who wins gets some. The more stars it has, the more you get.",
			"Then bring them to me. They buy things you won't find in any catalog!",
		],
		"greeting": [
			"Welcome, welcome! Marge Inn. No pushy sales here. The Cogs do enough of that.",
			"Come on in! Well, come on up to the trunk. It's a very roomy trunk.",
			"Hello, honey! Everything here was a Cog's, and now it's a bargain.",
			"Step right up! Low prices, high hair. That's the Marge Inn promise.",
		],
		"browsing": [
			"Take your time. The clock in this car hasn't worked in years.",
			"Go ahead, kick the tires. There are only two, so take turns.",
			"Looking is free. I checked with the boss. I'm the boss.",
			"That sales trophy is for Seller of the Month. I'd like to thank the Cog who dropped it.",
		],
		"bought": [
			"Sold! Oh, I do love saying that when a Cog can't.",
			"Good eye! It drives like a dream. It doesn't drive at all, but I had a nice dream about it.",
			"All yours, honey! No fees, no forms, and no phone calls at dinner.",
		],
		"short": [
			"You're a few Sprockets shy, honey. A Field Office will fix that.",
			"Not quite enough. I'd haggle, but there's no margin left. I'm the only Marge Inn here.",
			"Short on Sprockets? Save your spot, save a shopkeeper, and come right back.",
		],
		"goodbye": [
			"Bye now, honey! Drive safely. Or walk safely. I only have half a car.",
			"Come back soon! And if a Sellbot calls, you're not home.",
			"Toodle-oo! Mind the bumper on your way out.",
		],
		"idle": [
			"I keep my spare change in my hair. I also keep a sandwich in there. Somewhere.",
			"A Glad Hander wanted to buy my car. I told him the front half was extra.",
			"Noah still says \"No sale!\" every time I say good morning.",
			"This car had one careful owner. Then it had a Mover & Shaker.",
		],
	},
	"Robin Banks": {
		"first_visit": [
			"A new face! I'm Robin Banks. I have never robbed one. People always ask.",
			"This shop runs on Sprockets. They're brass wheels, and they come out of Field Offices.",
			"Win at a Field Office and you all get your full share. Nobody has to split it, and more stars pay more.",
			"The Cashbots think everything should be locked up. I think it should be in your house!",
		],
		"greeting": [
			"Robin Banks. That's my name, not my job!",
			"Psst! Over here! It's all right, the safe is ours. We found it on its back.",
			"Hello! Don't mind the mask. It brings out my eyes.",
			"You've come to the right safe! Mind the bird. The bird is management.",
		],
		"browsing": [
			"Look all you like. I'll be as quiet as a cat. I've had practice.",
			"The Cashbots locked all this up for years. I say it's nicer out here with you.",
			"The piggy bank is on your side. It only ever eats coins.",
			"Take a peek! Nobody has to crack anything. The door is already open.",
		],
		"bought": [
			"It's a steal! No, wait, you paid. It's a purchase!",
			"Paid in full! That's how you do it. The bird is very proud of you.",
			"Safe and sound, and all yours. It isn't in the safe anymore, but it still sounds good.",
		],
		"short": [
			"Your pockets are a little light. Mine too. Try a Field Office.",
			"Not enough Sprockets yet. No, you can't borrow the bird.",
			"Almost! Beat another Field Office, and this will be right here. It's in a safe place.",
		],
		"goodbye": [
			"Off you go! Walk casually. Look casual. Perfect.",
			"See you next time! If anybody asks, I was right here all day. I really was.",
			"Bye! The bird says bye too. It's mostly chirping.",
		],
		"idle": [
			"I tried hiding behind a coin once. It was a big coin. They still saw the bird.",
			"It took me nine hours to open this safe. Then I found the handle.",
			"They're called sneakers, so I thought they would help. They squeak.",
			"Loosie jingles, and I tiptoe. Together we make about the right amount of noise.",
		],
	},
	"Barry Stir": {
		"first_visit": [
			"Let the record show that we have a new customer! I'm Barry Stir.",
			"Exhibit A: a Sprocket. It's a brass wheel from inside a Field Office, and it's the only thing I accept.",
			"Exhibit B: you! Beat a Field Office and every Toon who wins gets Sprockets. More stars, more Sprockets.",
			"Bring them here and trade them in. I rest my case. I also rest my feet. It's a long day in a witness stand.",
		],
		"greeting": [
			"All rise for the customer! Barry Stir, at your service.",
			"Order, order! No, really. What would you like to order?",
			"Welcome to the stand! Do you promise to browse, the whole browse, and nothing but the browse?",
			"Hello! You look like somebody with excellent judgment.",
		],
		"browsing": [
			"Take all the time you need. Lawbots take years.",
			"Please inspect the evidence. It's all for sale.",
			"I could make a case for that one. I could make a case for all of them.",
			"No pressure. The jury is still out. They went to get pie.",
		],
		"bought": [
			"I find that purchase... delightful! Case closed!",
			"Sold! *bonk* I love this gavel.",
			"The verdict is in, and you have wonderful taste.",
		],
		"short": [
			"I must object! You don't have enough Sprockets. A Field Office can settle that.",
			"Not enough Sprockets, I'm afraid. We'll take a short recess while you win some more.",
			"The scale says you're a little light. Try again after your next Field Office.",
		],
		"goodbye": [
			"Court is adjourned! Mind the step.",
			"You are free to go! You always were. I just like saying it.",
			"Goodbye! And remember, you have the right to remain silly.",
		],
		"idle": [
			"People ask if this is a wig. It's wool, and it's mine. I have the paperwork.",
			"I wore oven mitts to court once. It was a hot topic.",
			"I like to stir the pot. That's the family motto, and also how you make soup.",
			"A Legal Eagle told me to speak only when spoken to. So I baa'd.",
		],
	},
	"Ty Kuhn": {
		"first_visit": [
			"You haven't met me? I'm Ty Kuhn! I run the biggest shop in this cup.",
			"My business runs on Sprockets, the brass wheels inside every Field Office. No Sprockets, no office!",
			"So go and beat one. Every Toon who wins gets paid in full, and more stars means more Sprockets.",
			"Then spend them right here. That's called economics. I looked it up on the way to work.",
		],
		"greeting": [
			"Ty Kuhn, big business! Well, it's a small business. In a big cup.",
			"Welcome to my empire! It goes from here to about there.",
			"Ah, a customer! My people will talk to your people. My people is me.",
			"Come in, come in! This is the finest cup I've ever worked in. It's also the only one.",
		],
		"browsing": [
			"Only the finest! I found it all myself.",
			"Take a good look. I built this shop from the ground up. Then I fell in the cup.",
			"The cheese wheel is very popular. Please don't roll it. The last Toon rolled it.",
			"I'd show you to my office, but you're standing in it.",
		],
		"bought": [
			"A pleasure doing business! I've always wanted to say that and mean it.",
			"Splendid! At this rate I can buy a second chair.",
			"Hole in one! That's the most I know about golf.",
		],
		"short": [
			"You need a few more Sprockets. Even I started small. I'm still small.",
			"Not quite enough! I'd give you a loan, but that's a Cashbot thing.",
			"Come back with more Sprockets. The Field Offices are full of them, and the Cogs never share.",
		],
		"goodbye": [
			"Good day to you! I have a meeting. It's with lunch.",
			"Farewell! Tell your friends. Tell your friends to tell their friends.",
			"Off so soon? I'll put you down as a very important customer. That's all of them.",
		],
		"idle": [
			"I bought the crown so people would ask about it. Go on. Ask.",
			"They call these shoes loafers. They're the only loafers in this company.",
			"A Big Cheese offered me a corner office. I'm in a round cup. What would I do with a corner?",
			"I'm at the top of the ladder! It's a short ladder. I use it for the awning.",
		],
	},
	"Patton Pending": {
		"first_visit": [
			"A new recruit! I'm Patton Pending. I have a hundred inventions, and they're all almost official.",
			"Every one of them needs Sprockets. They're the brass wheels that make a Field Office go around.",
			"Beat a Field Office and every Toon who wins gets Sprockets. The more stars it has, the more there are.",
			"Bring me the wheels, and I'll swap you for something clever. That's the whole plan. It fits on a napkin!",
		],
		"greeting": [
			"Attention, inventors! Patton Pending, reporting for doodling!",
			"At ease! Come and see what's on the drawing board. Some of it is still only a drawing.",
			"Hello! You're just in time. I'm always just in time. I invented a clock that waits for me.",
			"Welcome to the tent! Careful, that corner isn't finished.",
		],
		"browsing": [
			"Everything here has been tested. Some of it passed.",
			"The button is labeled \"Wrong\", so you know what you're getting.",
			"Look closely! These glasses let me see plans in 3-D. I see you in 3-D too. Very well made!",
			"If anything floats away, that's the gravity coil. Just wait underneath.",
		],
		"bought": [
			"Mission accomplished! It's yours, and most of it is attached.",
			"An excellent choice! I'll mark that down as a successful experiment.",
			"Hooray! That's one less thing for me to trip over.",
		],
		"short": [
			"Back to the drawing board! You need a few more Sprockets.",
			"Not enough Sprockets. I tried to invent more, but I only got a very round waffle.",
			"Here's the plan. Step one, beat a Field Office. Step two, come back. I drew arrows.",
		],
		"goodbye": [
			"Dismissed! With honors! And with snacks, if you see any.",
			"Goodbye! If you hear a bang, that was on purpose.",
			"Until next time! I'll have it finished by then. I say that every time.",
		],
		"idle": [
			"People say I look like a general. In general, I look like a duck.",
			"I once drew a door on this tent. I've walked into it twice.",
			"Measure twice, cut once. Or cut twice and call it two inventions.",
			"Tess builds things that work the wrong way. I build things that might. We share a fire bucket.",
		],
	},
}
## How many new talks each of them had the last time.
static var _knew: Dictionary = {}
## Which talk each of them gives next. It lasts until the game is closed.
static var _next: Dictionary = {}


static func next_talk(who: String) -> PackedStringArray:
	var talks: Array = _news(who) + (TALKS.get(who, []) as Array)
	if talks.is_empty():
		return PackedStringArray()
	var at := int(_next.get(who, 0)) % talks.size()
	_next[who] = at + 1
	return PackedStringArray(talks[at] as Array)


## One line from a Ranger with a stall. The first is picked at random, and then they take turns, so
## nobody hears the same one twice in a row.
static func shop_line(who: String, kind: String) -> String:
	var lines: Array = (SHOP_TALK.get(who, {}) as Dictionary).get(kind, [])
	if lines.is_empty():
		return ""
	var turn := who + "." + kind
	var at := int(_next.get(turn, randi() % lines.size())) % lines.size()
	_next[turn] = at + 1
	return String(lines[at])


## All the pages for a Toon this Ranger hasn't met.
static func first_visit(who: String) -> PackedStringArray:
	return PackedStringArray((SHOP_TALK.get(who, {}) as Dictionary).get("first_visit", []) as Array)


static func _news(who: String) -> Array:
	var tasks := ToonTasks.live()
	if tasks == null or not _NEWS.has(who):
		return []
	var step := tasks.lane_step(String(_NEWS[who][0]))
	var heard: Array = []
	for index: int in _NEWS_AFTER.size():
		if step >= _NEWS_AFTER[index]:
			heard.push_front(_NEWS[who][1][index])
	if heard.size() != int(_knew.get(who, 0)):
		_knew[who] = heard.size()
		_next[who] = 0
	return heard
