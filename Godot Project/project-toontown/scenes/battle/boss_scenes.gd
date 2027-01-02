extends RefCounted

## The cutscenes and the lines of the taskline's mini-bosses, by outfit. The server only
## holds the fight still for long enough. Every game plays the scene by itself, off the
## fight's own clock, so a group sees it together. What a boss says as it is beaten is in
## boss_farewell.gd.
##
##   call      what the first of the crew says when the Toons come in
##   entrance  how long the boss's scene lasts before it walks to the line
##   lines     [when it starts, when it ends, what it says, how it moves]
##   shots     [when it starts, where the camera is, what it looks at, how wide]. The
##             places are from the middle of the room: X across, Y up, Z toward the way in.
##             "boss" as what it looks at follows the boss's face
##   attacks   what it says while it attacks
##   digs, muddy, ball_in, swings   what the Groundbreaker says about his moves. See groundwork.gd
##   second    the same things again for a boss who has a scene in the middle of the fight
##   rates_1 to rates_5, writes, winds, rules, overruled, ready   the same for the Critic. See tough_crowd.gd
##   bills, collects, lights_out, lights_on, last_call, in_dark   the same for the Night Auditor. See night_audit.gd
##   ices, ices_himself, snaps, breathes, ready, blows   the same for the Abominable Lawbot. See cold_snap.gd
##   soaks, rains, leaks, fills, ready, pours, tipped, waits   the same for the Wet Blanket. See wet_blanket.gd
##   heats, blows, cracks, bursts, ready, waits   the same for the Pressure Point. See under_pressure.gd
##   dusts, sweeps, cleans, sneezes, springs, ready, waits   the same for The Clean Sweep. See dust_up.gd
##   bored, speeds, counts, ready, plays, misses   the same for the Metronome. See keep_beat.gd

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const SCENES: Dictionary = {
	_OUTFITS.GROUNDBREAKER: {
		"call": ["Boss! There are Toons in the dig!", "Hey! This is a hard hat area!", "Boss! We've got weeds down here!"],
		"entrance": 12.5,
		"lines": [
			[2.6, 5.2, "Who is stomping around in my dig?", "speak"],
			[5.4, 8.6, "Six lanes, right down Oak Street. And no flowers!", "finger-wag"],
			[8.8, 12.2, "I'm about to break some new ground. Starting with YOU!", "speak"],
		],
		"shots": [
			[0.0, Vector3(5.0, 1.6, -14.0), Vector3(0.0, 6.5, -37.5), 58.0],
			[2.6, Vector3(1.8, 5.4, -22.5), "boss", 42.0],
			[5.4, Vector3(6.0, 7.0, 4.0), Vector3(28.6, 6.6, 8.0), 62.0],
			[7.0, Vector3(13.0, 7.0, -6.0), Vector3(29.0, 2.6, -17.0), 60.0],
			[8.8, Vector3(1.2, 2.6, -24.5), "boss", 46.0],
		],
		"rumble": 2.4,
		"attacks": [
			"This is a hard hat area!", "You're standing on my new road!", "Time to level with you!", "I'm going to flatten you!",
			"Coming through! Wide load!", "You Toons are the pits!", "Pave now, plant never!", "I really dig my job!",
		],
		"digs": ["Time to dig in!", "You can't hit what you can't reach!", "I feel right at home down here."],
		"muddy": ["Mud! In my good suit!", "Who turned on the sprinklers?", "I'm all washed up!"],
		"ball_in": ["That does it! Bring in the wrecking ball!"],
		"ouch": ["Not me! THEM!", "Wrong way! Wrong way!", "Who is driving that thing?"],
		"swings": ["Let it swing!", "Heads up, Toons!", "This block is coming down!"],
	},
	_OUTFITS.METRONOME: {
		"call": ["Boss! There are Toons in the studio!", "Shh! We're recording! Boss, come quick!", "Boss! Somebody is laughing down here!"],
		"entrance": 12.5,
		"lines": [
			[2.6, 5.2, "Who just laughed? You ruined my recording!", "speak"],
			[5.4, 8.6, "I have every laugh in Melodyland, right here on tape!", "finger-wag"],
			[8.8, 12.2, "I never miss a beat. And I never laugh. Now, from the top!", "speak"],
		],
		"shots": [
			[0.0, Vector3(5.0, 1.8, -14.0), Vector3(0.0, 7.0, -37.5), 58.0],
			[2.6, Vector3(1.8, 6.0, -21.5), "boss", 46.0],
			[5.4, Vector3(4.0, 7.5, 5.0), Vector3(28.0, 7.4, 8.0), 60.0],
			[7.0, Vector3(-12.0, 7.5, 12.0), Vector3(-34.0, 7.5, 4.0), 60.0],
			[8.8, Vector3(1.4, 3.2, -23.5), "boss", 50.0],
		],
		"rumble": 2.4,
		"attacks": [
			"You're flat! Let me flatten you!", "Quiet on the set!", "That joke is so last measure!", "Take two! And take THIS!",
			"Time to face the music!", "You Toons are out of tune!", "I'll be brief. Just four counts!", "Don't treble yourself getting up!",
		],
		"bored": ["I've heard that one. Got anything new?", "I never forget a joke.", "Same joke, half the laughs!"],
		"speeds": ["Too slow! Let's take it in double time!"],
		"counts": ["A-one! A-two! A-one, two, three, four!", "And a-five, six, seven, eight!", "Ready? One! Two! Three! Four!"],
		"ready": ["Here comes the big finish!", "Cover your ears!", "This next one is LOUD!"],
		"plays": ["And... NOW!", "All together now!", "Forte! FORTISSIMO!"],
		"misses": ["Wait! Where was I?", "I lost count!", "No! My perfect timing!"],
	},
	_OUTFITS.CRITIC: {
		"entrance": 13.0,
		"lines": [
			[4.6, 6.4, "I've seen enough.", "speak"],
			[6.6, 8.8, "You haven't started? I've still seen enough.", "finger-wag"],
			[9.0, 12.6, "Six acts. I'll be judging. Try not to waste my evening.", "speak"],
		],
		"shots": [
			[0.0, Vector3(-12.0, 11.0, 24.0), Vector3(-4.0, 5.0, -10.0), 70.0, "", Vector3(1.0, -0.4, -1.8)],
			[2.4, Vector3(-4.0, 9.0, 12.0), Vector3(30.0, 7.0, 12.0), 66.0, "", Vector3(1.0, 0.0, -2.6)],
			[4.4, Vector3(8.0, 8.4, -5.4), "boss", 42.0, "", Vector3(1.25, 0.32, -1.3)],
			[9.0, Vector3(3.0, 6.6, -2.0), "boss", 40.0, "", Vector3(0.7, 0.1, -0.6)],
		],
		"second": {
			"entrance": 11.5,
			"lines": [
				[0.6, 2.8, "The audience LIKED it?", "speak"],
				[5.6, 8.8, "Then I'll have to close this show myself!", "finger-wag"],
			],
			"shots": [
				[0.0, Vector3(3.0, 0.4, 10.5), "boss", 46.0, "near"],
				[2.9, Vector3(-8.0, 12.0, -14.0), Vector3(27.0, 8.0, 12.0), 60.0],
				[5.4, Vector3(-3.6, -1.2, 15.0), "boss", 58.0, "near", Vector3(0.3, 0.0, -0.7)],
				[9.0, Vector3(-9.0, -3.0, 15.0), "boss", 60.0, "near"],
			],
		},
		"attacks": [
			"I've seen better acting from a doorknob!", "Boo! That's my professional opinion!", "Thumbs down! WAY down!", "I'm giving you zero stars!",
			"Your exit is this way!", "This act is criminally bad!", "I object to all of it!", "I'd ask for my money back, but I never pay!",
		],
		"rates_1": ["One star. That's for turning up.", "One star. The curtain was nice.", "One star. I only stayed for the snacks."],
		"rates_2": ["Two stars. One for showing up, one for leaving soon.", "Two stars. I've sat through worse. Once.", "Two stars. I nearly looked up from my notes."],
		"rates_3": ["Three stars. How perfectly average.", "Three stars. My pen slipped.", "Three stars. Don't let it go to your heads."],
		"rates_4": ["Four stars? I must be coming down with something.", "Four stars. I did NOT tap my foot.", "Four stars. Nobody hears about this."],
		"rates_5": ["Five stars?! Who counted these?", "Five stars. I have something in my eye.", "Five stars. This never happened."],
		"writes": ["I'm putting this in print!", "Wait until your fans read THIS!", "Extra! Extra! You were awful!"],
		"winds": ["Order! ORDER! I'm ready to rule!", "I have reached my decision!"],
		"ready": ["All rise for the worst review ever written!", "Any last words? No? Good!"],
		"rules": ["The verdict is in, and it's a pan!"],
		"overruled": ["You can't overrule ME!", "Who let you in here with evidence?", "Mistrial! MISTRIAL!"],
	},
	_OUTFITS.AUDITOR: {
		"call": ["Boss! These Toons are supposed to be asleep!", "Boss! Somebody is up past their bedtime!", "We're short-staffed! Boss, come up here!"],
		"entrance": 12.5,
		"lines": [
			[2.6, 5.2, "Who is making noise at this hour? I'm counting!", "speak"],
			[5.4, 8.6, "Every snore. Every yawn. I hear them all, and I charge for them!", "finger-wag"],
			[8.8, 12.2, "And you're wide awake. That will cost you EXTRA!", "speak"],
		],
		"shots": [
			[0.0, Vector3(5.0, 1.8, -14.0), Vector3(0.0, 7.0, -37.5), 58.0],
			[2.6, Vector3(1.8, 6.0, -21.5), "boss", 46.0],
			[5.4, Vector3(-2.0, 7.0, 6.0), Vector3(29.0, 7.5, -11.0), 62.0],
			[8.8, Vector3(1.4, 3.2, -23.5), "boss", 50.0],
		],
		"rumble": 2.4,
		"attacks": [
			"Your account is overdrawn!", "I'm closing your account!", "Let's talk about your balance!", "You can't afford to lose sleep!",
			"There's a fee for that!", "No refunds!", "I never sleep on the job!", "Something here doesn't add up. YOU!",
		],
		"bills": ["Here is your bill. Two rounds to pay!", "That's five cents a sheep, plus tax!", "Sign here for all that sleeping!"],
		"last_call": ["Payment is due TODAY!", "I'm about to come and collect!", "Tick tock! Pay up!"],
		"collects": ["Time's up! I'm here to collect!", "You're past due!", "Now with late fees!"],
		"lights_out": ["Electricity costs money. Lights OUT!"],
		"in_dark": ["I work best in the dark!", "Now you'll never know how we're doing!"],
		"lights_on": ["Hey! Who paid the electric bill?"],
	},
	_OUTFITS.LAWBOT: {
		"call": ["Your Honor! There are Toons in the court!", "All rise! And bring a coat!", "Your Honor! I heard a giggle!"],
		"entrance": 12.5,
		"lines": [
			[2.6, 5.2, "ORDER! There will be ORDER in my court!", "speak"],
			[5.4, 8.6, "Every joke in this town is evidence. I put them all on ice!", "finger-wag"],
			[8.8, 12.2, "The verdict is GUILTY. You can have your trial AFTER!", "speak"],
		],
		"shots": [
			[0.0, Vector3(5.0, 1.8, -14.0), Vector3(0.0, 7.0, -37.5), 58.0],
			[2.6, Vector3(1.8, 6.0, -21.5), "boss", 46.0],
			[5.4, Vector3(4.0, 7.0, 3.0), Vector3(25.0, 6.5, -21.0), 56.0],
			[8.8, Vector3(1.4, 3.2, -23.5), "boss", 50.0],
		],
		"rumble": 2.4,
		"attacks": [
			"Objection!", "Overruled!", "I rest my case. On YOU!", "You're out of order!",
			"Contempt of court!", "Tell it to the jury! They're snowmen!", "That joke was a crime!", "This is a cold case!",
		],
		"ices": ["This Cog is protected by law!", "I'm putting this case on ice!", "Freeze! That's an order!"],
		"ices_himself": ["A judge is always cool!", "Nobody can crack ME!"],
		"snaps": ["That's IT! Court is snowed in!"],
		"breathes": ["Hhhhhhhhhhhhhh...", "Let me catch my breath..."],
		"ready": ["Mmmph! Mmm-mmmph!", "Mmmmmph!"],
		"blows": ["CASE CLOSED!", "HAVE AN ICE DAY!"],
	},
	_OUTFITS.MANAGER: {
		"call": ["Boss! They got past the front desk!", "Boss! We need you to do something!", "Is the boss in? No? He's always in!"],
		"entrance": 12.6,
		"lines": [
			[2.7, 5.6, "Do you have an appointment?", "sit"],
			[6.0, 7.7, "...No?", "sit"],
			[8.0, 10.1, "Then this meeting never happened.", "sit"],
			[10.4, 12.4, "Somebody handle this. Somebody ELSE.", "finger-wag"],
		],
		"shots": [
			[0.0, Vector3(4.0, 2.6, -17.0), Vector3(0.0, 5.0, -37.5), 58.0],
			[2.4, Vector3(-9.4, 8.8, -8.2), Vector3(-26.4, 7.7, -23.0), 48.0, "", Vector3(-0.35, -0.03, -0.3)],
			[8.0, Vector3(-13.6, 8.6, -12.0), Vector3(-26.8, 8.3, -23.4), 48.0],
			[10.2, Vector3(-9.6, 3.0, -9.4), "boss", 46.0],
		],
		"attacks": [
			"Let's circle back to that!", "I'll have my Cogs call your Cogs!", "Per my last memo!", "Put it on my desk!",
			"You're out on a limb!", "This is above my branch!", "Leaf it to me! No, wait. To them!", "I don't do walk-ins!",
		],
		"notes": ["I'll let you handle this one. I believe in you.", "You do it!", "This has YOU written all over it."],
		"cuts": ["We're making some cuts!"],
		"saws": ["I'll let the saw handle this one.", "Saw! My ten o'clock tree!", "That tree is over budget!"],
		"ready": ["Any minute now...", "Tick tock, tree.", "Don't look at me. Look up!"],
		"alone": ["You want ME to do it?", "Myself? With these?", "Is nobody on the clock?"],
		"timbers": ["TIMBER!", "You've been cut!"],
		"drops": ["That was... a trial cut."],
	},
	_OUTFITS.BLANKET: {
		"call": ["Sir? They're... smiling.", "Sir! Somebody giggled down here!", "Sir! There's a joke in the attic!"],
		"entrance": 14.6,
		"lines": [
			[2.4, 5.0, "I heard laughing. I have come to put a stop to it.", "speak"],
			[5.3, 8.1, "I have read the joke. I have filed the joke.", "finger-wag"],
			[8.4, 10.4, "I am not amused.", "glower"],
			[10.9, 14.2, "Your meter is STUCK because I am SITTING on it.", "finger-wag"],
		],
		"shots": [
			[0.0, Vector3(6.0, 1.6, -13.0), Vector3(0.0, 7.0, -37.5), 58.0],
			[2.4, Vector3(-1.8, 6.4, -20.5), "boss", 46.0],
			[5.3, Vector3(3.4, 4.4, -22.0), "boss", 48.0],
			[8.4, Vector3(0.2, 7.4, -24.6), "boss", 40.0, "", Vector3(0.0, 0.0, -0.35)],
			[10.9, Vector3(-12.0, 7.4, -4.0), Vector3(-25.0, 7.0, -17.0), 54.0, "", Vector3(-0.5, 0.1, -0.7)],
			[12.9, Vector3(-1.4, 4.4, -20.0), "boss", 50.0],
		],
		"attacks": [
			"That was not funny.", "Kindly stop enjoying yourself.", "Let me dampen your spirits.", "I don't get it. I don't want to.",
			"Your fun has been towed.", "This party is over. So is the next one.", "Ha. There. Are you happy?", "You're all wet!",
		],
		"soaks": ["That gag is all wet.", "Let me pour cold water on that.", "It was a dry joke. I fixed it."],
		"rains": ["Ahh. Nice and gray.", "I'll take a rain check on the pie.", "Nobody threw anything. Lovely."],
		"leaks": ["Fine. Now EVERYBODY gets wet!"],
		"fills": ["You all need to cool down.", "I'm running you a bath. A COLD one."],
		"ready": ["Hold still. This is for your own good.", "Please line up under the bath."],
		"pours": ["RINSE AND REPEAT!", "BATH TIME IS OVER!"],
		"tipped": ["That was MY good blanket.", "Now I'm wet. WETTER.", "I meant to do that. I did not."],
		"waits": ["Is it over yet?", "Sigh.", "I could be at home. Being gray.", "Please stop bouncing."],
	},
	_OUTFITS.SWEEP: {
		"call": ["Boss! They didn't wipe their feet!", "Boss! Toons! And they're MUDDY!", "Nobody move! You're leaving FOOTPRINTS!"],
		"entrance": 14.6,
		"lines": [
			[7.0, 9.2, "You. Are. STANDING. On my FLOOR.", "glower"],
			[9.4, 11.7, "I own forty-eight brooms. I can find forty-SEVEN.", "finger-wag"],
			[11.9, 14.2, "No matter. I only need ONE for you.", "speak"],
		],
		"shots": [
			[0.0, Vector3(-3.0, 1.5, 3.4), Vector3(1.5, 0.0, -9.0), 58.0, "", Vector3(0.5, 0.2, -1.1)],
			[2.2, Vector3(10.5, 3.4, -10.0), Vector3(-1.0, 4.4, -24.0), 64.0, "", Vector3(-0.5, 0.2, 1.2)],
			[4.5, Vector3(-9.0, 7.5, 7.5), Vector3(0.0, 3.6, -7.0), 62.0, "", Vector3(0.5, -0.2, 0.3)],
			[6.9, Vector3(-8.6, 6.0, 7.2), Vector3(0.0, 6.4, 2.6), 54.0, "", Vector3(0.35, 0.1, -0.2)],
			[9.4, Vector3(3.4, 7.0, 10.6), "boss", 44.0, "", Vector3(-0.3, 0.1, -0.3)],
			[11.9, Vector3(-4.6, 8.4, 9.0), "boss", 42.0, "", Vector3(0.1, 0.0, -0.5)],
		],
		"attacks": [
			"I just mopped there.", "Did you wipe your feet? ALL of them?", "Dust to dust. Toons to dust.", "Where is forty-one?",
			"I'm going to wipe the floor with you!", "You missed a spot. It's YOU.", "Time to take out the trash!", "I run a very tidy business.",
		],
		"dusts": ["Hm. I was saving that.", "A little more, and it's a co-worker.", "Nobody saw that."],
		"sweeps": ["Waste not, want not. Get UP!", "Everybody pull yourself together!", "I make my own help around here!"],
		"cleans": ["Out! Out! OUT!", "And STAY out!", "Coming through! Lift your feet!"],
		"sneezes": ["Who put DUST in here?", "That was my good mustache!", "Nobody say bless you. NOBODY."],
		"springs": ["That's it. SPRING. CLEANING!"],
		"ready": ["Look at all this dust. What a waste.", "Stand still. I'm going to tidy up.", "I love this part."],
		"waits": ["Somebody left a fingerprint. I WILL find out who.", "I alphabetize my buckets.", "Is that a crumb?", "Forty-one? Is that you?"],
	},
	_OUTFITS.LOCKOUT: {
		"call": ["Boss! They're IN! How are they IN?", "Boss! You left the lift unlocked!", "Boss! They didn't even knock!"],
		"entrance": 14.6,
		"lines": [
			[7.0, 9.6, "Who let you in? Nobody. Because nobody gets IN.", "finger-wag"],
			[11.9, 14.3, "...I left the lunch in there.", "pickpocket"],
		],
		"shots": [
			[0.0, Vector3(1.0, 6.4, 0.5), Vector3(-25.0, 9.0, -20.0), 62.0],
			[3.5, Vector3(-9.6, 4.6, -8.2), Vector3(-25.6, 3.4, -20.4), 46.0],
			[5.5, Vector3(-4.0, 5.0, -4.6), Vector3(-19.5, 5.4, -15.6), 58.0],
			[7.0, Vector3(-8.0, 7.6, -5.0), "boss", 52.0, "", Vector3(-0.3, 0.1, -0.3)],
			[9.6, Vector3(0.5, 7.5, -1.5), Vector3(-23.0, 8.0, -18.4), 60.0],
			[11.8, Vector3(-6.4, 7.0, -7.4), "boss", 50.0, "", Vector3(-0.3, 0.1, -0.3)],
		],
		"attacks": [
			"Access denied. Also entry. Also exit.", "I have a key for that. Somewhere.", "You're locked out. I'm locked in. I win.", "Is it this one? No. This one? No.",
			"This one is for the front door. We don't have a front door.", "I changed the locks. Twice. Since breakfast.", "You can look, but you can't open.", "Key question: why are you still here?",
		],
		"locks": ["Click! Nobody gets THAT one.", "I locked it. I have no idea why. CLICK!", "That was open. I can't have that."],
		"fulls": ["Ahh. Three clicks. I feel so much safer.", "Locked, locked and LOCKED!"],
		"loses": ["Where are my KEYS? Not here. Not HERE...", "I had them a second ago! ALL ninety-nine!", "Nobody move. I heard a jingle."],
		"bolts": ["That's it. DEAD. BOLT!"],
		"ready": ["Three locks! Now nobody can do ANYTHING. Including me.", "Don't you touch those.", "Did I lock the stove?"],
		"waits": ["Did I lock the lift?", "Ninety-nine keys. One of them has to fit something.", "I have a spare key. It's locked up.", "Shh. I'm counting clicks."],
	},
	_OUTFITS.PRESSURE: {
		"call": ["Boss! There's a draft! It's wearing shorts!", "Boss! We've got Toons in the pipes!", "Boss! Somebody left the door open!"],
		"entrance": 13.7,
		"lines": [
			[3.4, 5.5, "WHO let the cold air in?", "glower"],
			[6.7, 9.0, "Those doors stay SHUT. That furnace is my OFFICE.", "finger-wag"],
			[9.2, 11.3, "I am a very calm Cog. Ask ANYBODY.", "speak"],
			[11.5, 13.5, "Now look. You've got me up to TWO already!", "finger-wag"],
		],
		"shots": [
			[0.0, Vector3(0.6, 6.0, 2.0), Vector3(-25.0, 7.6, -20.0), 56.0, "", Vector3(-0.9, 0.0, -0.8)],
			[2.4, Vector3(-4.6, 4.2, -5.0), Vector3(-22.0, 6.2, -17.6), 56.0],
			[5.5, Vector3(0.0, 3.6, -3.0), Vector3(-18.5, 6.2, -15.0), 56.0],
			[6.7, Vector3(-9.4, 7.6, -6.4), "boss", 50.0, "", Vector3(-0.3, 0.1, -0.3)],
			[9.2, Vector3(-3.0, 5.0, -9.0), "boss", 54.0],
			[11.5, Vector3(-6.4, 6.0, -7.4), Vector3(-17.5, 6.9, -14.2), 48.0, "", Vector3(-0.5, 0.0, -0.3)],
		],
		"rumble": 2.5,
		"attacks": [
			"You're getting on my last valve.", "I don't lose my temper. I know exactly where it is.", "Let me vent for a minute.", "You're in hot water now!",
			"I work best under pressure!", "If you can't stand the heat, good!", "I'm about to boil over, and I JUST mopped!", "This will only hurt until it stops!",
		],
		"heats": ["Is it hot in here? It's ME. I'm hot.", "I can feel it in my pipes!", "Nobody touch ANYTHING cold!"],
		"blows": ["AND ANOTHER THING!", "I AM CALM! THIS IS ME, CALM!", "THIS IS GOOD FOR ME!"],
		"cracks": ["C-c-c-cold! Who DOES that?", "That was my good side!", "I'm not crying. I'm c-c-condensing."],
		"bursts": ["That's IT! I am officially STEAMED!"],
		"ready": ["I'm going to count to ten. I'm at NINE.", "Stand back. I need to get something off my chest.", "Hear that whistle? That's not lunch!"],
		"waits": ["I'm fine. This is fine.", "Breathe in. Breathe out. Breathe STEAM.", "Who keeps humming?", "My doctor says I should go outside. HA!"],
	},
	_OUTFITS.MASTERMIND: {
		"call": ["Boss! They did something silly!", "Boss! This wasn't in the plan!", "Boss? You said that we would win!"],
		"entrance": 15.4,
		"lines": [
			[4.7, 6.9, "You're four seconds late.", "finger-wag"],
			[7.1, 9.2, "Relax. I planned for five.", "finger-wag"],
			[9.5, 12.0, "I've already fought this battle. In my head.", "speak"],
			[12.2, 13.4, "You lost. Twice.", "finger-wag"],
		],
		"shots": [
			[0.0, Vector3(-7.0, 3.2, -6.0), Vector3(9.6, 7.0, -25.0), 60.0, "", Vector3(1.3, 0.2, -2.2)],
			[1.5, Vector3(7.2, 9.4, -12.4), Vector3(10.2, 9.3, -25.4), 40.0, "", Vector3(0.1, 0.0, -0.5)],
			[3.3, Vector3(-4.5, 2.2, -8.0), Vector3(9.6, 7.6, -26.0), 62.0],
			[7.0, Vector3(3.6, 5.2, -13.0), Vector3(10.4, 8.3, -27.4), 50.0, "", Vector3(0.12, 0.05, -0.2)],
			[12.1, Vector3(7.6, 9.6, -17.6), "boss", 42.0],
			[13.4, Vector3(-9.0, 5.0, 4.0), Vector3(2.0, 7.0, -22.0), 60.0],
		],
		"attacks": [
			"I thought of that first!", "Here's a bright idea!", "I'm ten steps ahead of you!", "It's called THINKING. Try it!",
			"I saw this coming on Tuesday!", "My plan has a plan!", "Think fast! No? I did.", "Mind over splatter!",
		],
		"calls": ["Don't tell me. I already know.", "A pie. How original.", "You're SO easy to read.", "I wrote it down yesterday."],
		"harvests": ["If you want something thought of, grow it yourself!", "Time to plant some ideas!", "They grow up so fast!"],
		"ripens": ["Fresh from the think tank!", "Now that's a ripe idea!"],
		"plugs": ["Enough! I'll use my WHOLE brain!", "Time to put my heads together!"],
		"plugged": ["I can hear you THINKING!", "Ooh! So THAT'S what you had for lunch!"],
		"reads": ["Everybody think of a number. I meant a GAG!", "I know what ALL of you will do!"],
		"strikes": ["I KNEW you'd do that!", "Did you even THINK about it?", "Called it! Called it! Called it!"],
		"puzzled": ["That is NOT what it says here!", "Wait. That isn't on my list!", "But... but the PLAN!"],
		"fuses": ["Does NOT compute!", "Ow. My genius."],
		"ready": ["Go on. Do what you always do.", "Surprise me. You can't."],
		"waits": ["Don't tap on the glass!", "Shh! They're growing!"],
	},
}
const SPEAK := "speak"


static func of(cog: Dictionary) -> Dictionary:
	var scene: Dictionary = SCENES.get(String(cog.get("outfit", "")), {}) if bool(cog.get("boss", false)) else {}
	return scene.merged(scene["second"], true) if bool(cog.get("act_two", false)) and scene.has("second") else scene


## The boss whose scene opens the fight, because he was in the room before the Toons.
static func opening(fight: Dictionary) -> Dictionary:
	for cog: Variant in fight.get("cogs", []):
		if cog is Dictionary and (cog as Dictionary).has("perch") and not of(cog).is_empty():
			return cog
	return {}


## The boss who is coming out of the elevator now, if it has a scene.
static func arriving(fight: Dictionary) -> Dictionary:
	var joining: Array = fight.get("joining", [])
	for cog: Variant in fight.get("cogs", []):
		if cog is Dictionary and int((cog as Dictionary).get("id", 0)) in joining and not of(cog).is_empty():
			return cog
	return {}


## What the crew shouts to its boss, or nothing when there is no boss to come.
static func call_line(fight: Dictionary) -> String:
	for cog: Variant in fight.get("reserves", []):
		if cog is Dictionary and not of(cog).is_empty():
			return String((of(cog)["call"] as Array).pick_random())
	return ""


static func attack_line(cog: Dictionary) -> String:
	var scene := of(cog)
	return String((scene["attacks"] as Array).pick_random()) if not scene.is_empty() else ""


## One of the lines of this name.
static func any_line(cog: Dictionary, what: String) -> String:
	var lines: Array = of(cog).get(what, [])
	return String(lines.pick_random()) if not lines.is_empty() else ""


## The line at this moment, or an empty one between lines.
static func line_at(cog: Dictionary, elapsed: float) -> Array:
	for line: Array in of(cog).get("lines", []):
		if elapsed >= float(line[0]) and elapsed < float(line[1]):
			return line
	return []


## The words for the bottom of the screen while the camera is not on the boss.
static func caption_at(cog: Dictionary, elapsed: float) -> String:
	var line := line_at(cog, elapsed)
	var away := false
	for item: Array in of(cog)["shots"]:
		if elapsed >= float(item[0]):
			away = not item[2] is String
	return "%s\n%s" % [cog.get("name", ""), line[2]] if away and not line.is_empty() else ""


## [camera, what it looks at, how wide]. room is the middle of the floor. A "near" camera
## stands that far from his face, wherever he is. The last one is how far it drifts each second.
static func shot_at(cog: Dictionary, elapsed: float, room: Vector3, face: Vector3) -> Array:
	var scene := of(cog)
	var shot: Array = scene["shots"][0]
	for item: Array in scene["shots"]:
		if elapsed >= float(item[0]):
			shot = item
	var near := shot.size() > 4 and String(shot[4]) == "near"
	var from: Vector3 = (face if near else room) + (shot[1] as Vector3)
	if shot.size() > 5:
		from += (shot[5] as Vector3) * (elapsed - float(shot[0]))
	var look: Vector3 = face if shot[2] is String else room + (shot[2] as Vector3)
	# The ground shakes while the lift comes down.
	var shake := clampf((float(scene.get("rumble", 0.0)) - elapsed) * 1.5, 0.0, 1.0) * 0.16
	from += Vector3(sin(elapsed * 47.0), sin(elapsed * 61.0), 0.0) * shake
	return [from, look, float(shot[3])]
