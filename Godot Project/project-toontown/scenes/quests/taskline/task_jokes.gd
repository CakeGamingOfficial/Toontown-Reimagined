extends RefCounted

## The jokes, riddles and secrets that taskline ToonTasks use.

## A joke, the right punchline, and two that belong to some other joke.
const JOKES: Array[Array] = [
	["Why did the Toon throw a clock out the window?", "To see time fly!", "It was too tired to stand up.", "Because it had a flat tire."],
	["What do you call a bear with no teeth?", "A gummy bear!", "A bear with a sore throat.", "Late for dinner."],
	["Why can't a bicycle stand up by itself?", "It's two-tired!", "It lost its keys.", "It is afraid of heights."],
	["What kind of shoes do frogs wear?", "Open-toad!", "Whatever is on sale.", "Flippers from last summer."],
	["Why did the cookie go to the doctor?", "It felt crummy!", "It wanted some milk.", "It had to catch a bus."],
	["What do you get when you cross a snowman with a dog?", "Frostbite!", "A very wet carpet.", "A long winter."],
	["Why did the banana go to the party?", "It had a lot of a-peel!", "It was already dressed in yellow.", "It heard there was cake."],
	["What did one wall say to the other wall?", "I'll meet you at the corner!", "You look a little plastered.", "Stop leaning on me."],
	["Why do Cogs never tell jokes?", "They can't find the punch clock's punchline!", "They are saving them for Monday.", "They ran out of paper."],
	["What has four wheels and flies?", "A garbage truck!", "A bird on roller skates.", "A kart in a hurry."],
	["Why did the pie go to the dentist?", "It needed a filling!", "It was afraid of forks.", "The oven was closed."],
	["What do you call a sleeping bull?", "A bulldozer!", "A cow on vacation.", "Very hard to wake."],
	["Why was the math book so sad?", "It had too many problems!", "Nobody read the ending.", "It was missing a page."],
	["What do you call cheese that isn't yours?", "Nacho cheese!", "A big mouse trap.", "Lunch for somebody else."],
	["Why did the tomato turn red?", "It saw the salad dressing!", "It ran all the way home.", "It wanted to be an apple."],
	["What goes up but never comes down?", "Your age!", "An elevator with no buttons.", "A very lazy balloon."],
]

## The hint is short enough for the poster. The riddle is what the riddler says.
const _RIDDLES: Dictionary = {
	"f": ["He says yes to every boss", "He runs the errands and carries the coffee, and he is at the very bottom of the Bossbot ladder. Who is he?"],
	"p": ["Sharp point, no eraser", "He is always to the point, he never makes a mark of his own, and he works in a Bossbot's top pocket. Who is he?"],
	"ym": ["He has never said no", "Ask him anything and the answer is always the same, and it is never no. Which Bossbot is he?"],
	"bf": ["He swims below everyone", "A fish at the very bottom of the pond would feel at home with this Lawbot. Who is he?"],
	"b": ["He always wants a pint", "He is pale, he is thirsty, and he will drain you dry with legal bills. Which Lawbot is he?"],
	"dt": ["He says it all twice, twice", "He says everything two times, two times, and means it neither time. Which Lawbot is he?"],
	"sc": ["Count your coins again", "You gave him a dollar and he gave you back a nickel. The smallest Cashbot of all. Who is he?"],
	"pp": ["He hugs every single cent", "He holds the smallest coin so tightly that it cries. Which Cashbot is he?"],
	"tw": ["His fists never open", "His tie is tight, his suit is tight, and his wallet is tighter still. Which Cashbot is he?"],
	"bc": ["He counts what you cook", "Pinto, kidney or jelly, he has a number for every last one. Which Cashbot is he?"],
	"mm": ["He watches you tie your shoes", "Nothing is too small for him to fuss about, and he is rather small himself. Which Bossbot is he?"],
	"ac": ["He runs after sirens", "You hear the siren first and see him second, always a few steps behind it. Which Lawbot is he?"],
	"cc": ["Brrr! Who is on the phone?", "He rings at dinner time, and you should pick up with mittens on. Which Sellbot is he?"],
	"tm": ["He sells from far away", "You will see his headset before you see his face, and he has a special offer just for you. Which Sellbot is he?"],
	"ds": ["He makes everything smaller", "He starts with your office, then your desk, then your lunch hour. Which Bossbot is he?"],
	"hh": ["He collects what hats sit on", "He is after the very best people, but only from the neck up. Which Bossbot is he?"],
	"sd": ["He never studied medicine", "Tell him the bad news, and he turns it around and around until it is good. Which Lawbot is he?"],
	"bs": ["Never turn away from him", "He smiles at your face, and it is the other side of you that has to worry. Which Lawbot is he?"],
	"nc": ["Sums are his favorite snack", "Seven, eight, nine, he chews them all, and he never leaves a remainder. Which Cashbot is he?"],
	"mb": ["He is stuffed with cash", "He jingles when he walks, he is tied at the top, and he does not fit through the door. Which Cashbot is he?"],
	"ms": ["The ground knows he is coming", "He is never still, and neither is the floor. Which Sellbot is he?"],
	"tf": ["He can see you leaving", "He smiles when he says hello, and he frowns when he says hello, and he does both at once. Which Sellbot is he?"],
}

## What a Cog lets slip while a Toon listens in. Each one is said in three parts.
const SECRETS: Array[Array] = [
	["The boss wants every joke in town.", "No jokes, no laughing. No laughing, no Toons.", "And nobody suspects a thing!"],
	["Did you get the blueprint memo?", "It is torn into pieces, so nobody can read all of it.", "Keep your piece in your briefcase."],
	["Somebody is collecting punchlines on Silly Street.", "I only carry the bag. I never look inside.", "It giggles. I do not like it."],
	["I heard a Toon laugh today.", "I filled out a form about it.", "Management was very worried."],
	["The thief brings us one punchline a day.", "A whole joke would be too risky.", "It might make one of us smile."],
	["Meeting at noon. Bring your own chair.", "We are going to discuss the next meeting.", "The jokes go to headquarters after that."],
]

## What the Cogs of a certain playground know that the others do not.
const _LOCAL: Dictionary = {
	1000: [
		["The crates go out at night.", "Nobody checks a crate that giggles.", "Next stop, somewhere with flowers."],
		["Who packed this crate?", "It says \"Fragile: Punchlines\" on the side.", "That was supposed to be a secret!"],
		["The Smuggler wants more boxes.", "He never says where the warehouse is.", "I only know it used to be a shop."],
		["I do not like it by the water.", "One splash and I squeak for a week.", "Oil is so expensive these days."],
		["The second piece of the blueprint is here.", "The Smuggler keeps it in his coat.", "I was not supposed to say that out loud."],
	],
	5000: [
		["Oak Street is nearly ours.", "One shop at a time, and nobody asks who is buying.", "The Groundbreaker signs all the papers."],
		["Flowers make me sneeze oil.", "The smoke will take care of them.", "Then we can finally have a parking lot."],
		["Have you seen the new ones?", "They are not new. They are older than all of us.", "I was told not to ask how old."],
		["Somebody left an oil can in the tulips.", "It was me. I was thirsty.", "Please do not tell the Factory."],
		["The road to our front gate is too narrow.", "The boss wants it wider. Much wider.", "The shops are in the way."],
	],
	4000: [
		["Is this thing on?", "Testing. One, two. Ha, ha, ha.", "The boss says my laugh needs work."],
		["We need forty more giggles by Friday.", "I only have a snort and half a chuckle.", "Alto Avenue never tells us what they are for."],
		["Why did the chicken cross the road?", "I have been told that this is funny.", "Research and Development is looking into it."],
		["He never misses a beat.", "Tick, tock, tick, tock, all day long.", "You can hear it all the way down Alto Avenue."],
		["The new ones do not fall for the pie anymore.", "They watch the tapes all night.", "It is a school. Do not tell anybody it is a school."],
		["I have a ticket for the show on Tenor Terrace.", "I am going to sit very still and not clap.", "The Critic says that is good manners."],
		["He gave the sunset two stars.", "He said that the ending was predictable.", "Nobody argues with the red pen."],
		["Tell him the same joke twice and he just nods.", "He knows how it ends.", "A new one always gets him, though."],
	],
	9000: [
		["Is it recording?", "Say something funny in your sleep.", "No, not you. The Toon."],
		["I put a bug under every bed on this street.", "One of them bit me.", "I am filing a report."],
		["The books have to balance by morning.", "He has not slept since the first quarter.", "Nobody has seen him blink."],
		["Did you hear the train last night?", "There was no train. That was the money.", "Forget that I said anything."],
		["The bill came to four hundred red pens.", "Who needs four hundred red pens?", "Somebody who hates everything."],
		["Keep humming.", "If we stop, the Toons fall asleep.", "Then who will tell the jokes?"],
	],
	3000: [
		["That Toon laughed.", "Write it down. The time, the place, and how loud.", "The orders go out at noon."],
		["I am not cold.", "I am never cold. I have no feelings about it at all.", "Is that a blanket?"],
		["Who owns the joke about the chicken?", "The Director does. The road, too.", "Nobody has asked about the egg."],
		["He signs the orders himself.", "His pen froze, so now he uses an icicle.", "Do not shake his hand."],
		["He takes a very deep breath first.", "That is when I go and stand somewhere else.", "I have lost two hats."],
		["There is a tree growing in somebody's office.", "It came with the bark blueprint.", "I was told that it is not a tree. It is a filing system."],
	],
	7000: [
		["Do not scratch.", "It is the straw. It gets into everything.", "He says that we have to look natural."],
		["Who is in charge of the scarecrow?", "Nobody is in charge of the scarecrow.", "The scarecrow is in charge of us."],
		["He knew that you were going to ask that.", "Ask what?", "He wrote down the answer on Tuesday."],
		["Three hundred punchlines came through last night.", "One of them made the lights flicker.", "I think that it was the one about the cow."],
		["All of the wires go to the machine.", "What does it do with the jokes?", "It learns them. It has not laughed yet."],
		["I planted a lightbulb.", "Did it come up?", "No. But the potatoes can see me now."],
	],
	14000: [
		["Things keep coming over the wall.", "This one had a handle, and then it had a bang.", "The note said \"Sorry\". It had a heart on it."],
		["The machine knows every joke but one.", "Which one?", "If we knew that, it would know it too."],
		["The Director is never late.", "Has he ever smiled?", "There was a test once. It was inconclusive."],
	],
	19000: [
		["Do not talk near the acorns.", "Why not? We are the ones who are listening.", "Then who is listening to us?"],
		["The Branch Manager wants it done by noon.", "What does he want done?", "He said that somebody else would know."],
		["That tree is sold. That one is sold, too.", "What about the squirrel?", "The squirrel is asking for too much."],
		["All of the wires go to the farm.", "I thought that a farm had cows.", "It does. The cows are not in charge."],
		["The seventh piece of the blueprint is up in the tree.", "It is in a briefcase, in a desk, in an office.", "I have only ever seen the bottom of the ladder."],
		["I raked leaves for a whole day.", "Then the wind blew.", "I have asked for a meeting with the wind."],
	],
	10000: [
		["The new course goes right through the woods.", "Every hole used to be a tree.", "That is why it is so quiet."],
		["Somebody keeps hitting golf balls over our wall.", "There are notes on them.", "She has a very good swing."],
		["He never does anything himself.", "Who told you that?", "Somebody else told me for him."],
	],
	13000: [
		["Somebody named Justin Case keeps writing to us.", "He is worried. He is right to be.", "We have a drawer for his letters. It is full."],
		["Every punchline needs three copies.", "One for us, one for the file, and one for the Director.", "I have never seen the third one come back."],
		["Case dismissed.", "What was the case?", "I do not know. I just like to say it."],
	],
	12000: [
		["One Mint, two Mints, three Mints.", "And one more that we do not talk about.", "It is not on any of our maps."],
		["This train leaves full and comes back empty.", "I asked where it all goes.", "Now I work outside."],
		["Every slip gets the same two letters.", "N, and then A.", "It stands for \"Not Available\". I think."],
	],
	11000: [
		["We are out of room.", "Four Factories, and not one parking space.", "That is why we need Oak Street."],
		["The plans were in the office yesterday.", "Now somebody has torn them up.", "Nobody tell the Night Guard."],
		["Another truck of oil cans came in.", "They are for the old ones. The Protobots.", "They leak a little."],
	],
}


static func secret(place: int) -> Array:
	var own: Array = _LOCAL.get(place - posmod(place, 1000), SECRETS)
	return own[randi() % own.size()]


const GUARD_LINES: Array[String] = ["Move along. This is company property.", "Finders keepers. It is in the contract.", "You are not on my list.", "I was told to stand here, so I stand here."]
const NAMED_LINES: Array[String] = ["You will never catch me!", "I was never here.", "Who told you my name?", "You have the wrong Cog."]
const HOLD_LINES: Array[String] = ["This building is under new management.", "Please have your keys ready.", "We are here about the shop."]
const LOST_LINES: Array[String] = ["I am so lost! Could you walk me to the playground?", "These streets all look the same. Can I walk with you?", "Oh, a friendly face! Which way is the playground?"]
const HOME_LINES: Array[String] = ["The playground! Thank you so much!", "I know the way from here. You are the best!", "Home at last! Thanks for walking with me."]
const AMBUSH_LINES: Array[String] = ["Where do you think you are going?", "That delivery is canceled!", "Not so fast, Toon."]


static func riddle(code: String) -> Dictionary:
	var row: Array = _RIDDLES.get(code, ["Nobody knows", "Even I do not know the answer to this one."])
	return {"hint": String(row[0]), "riddle": String(row[1])}


static func has_riddle(code: String) -> bool:
	return _RIDDLES.has(code)


static func any(lines: Array[String]) -> String:
	return lines[randi() % lines.size()]
