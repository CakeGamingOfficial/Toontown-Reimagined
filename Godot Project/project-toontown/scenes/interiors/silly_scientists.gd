extends RefCounted

## Doctor Dimm, Doctor Surlee and Professor Prepostera: how they look, and what they say in
## Toon Hall while the Silly Meter is stuck. The ToonTasks are in taskline/silly_meter.json.

const _NPC_LOOKS := preload("res://scenes/toons/npc_looks.gd")
const _CLOTHES := "res://assets/toons/clothes/"
const IDS: Array[int] = [2018, 2019, 2020]
const LANE := "silly.meter"
## head, torso, legs, gender, arm, glove, leg, head, then the shirt and the shorts.
const _LOOKS: Dictionary = {
	2018: ["Doctor Dimm", "fll", "ss", "s", "m", 15, 0, 15, 15, "B", "C"],
	2019: ["Doctor Surlee", "pls", "ls", "l", "m", 9, 0, 9, 9, "A", "B"],
	2020: ["Professor Prepostera", "hss", "ms", "m", "m", 20, 0, 20, 20, "C", "A"],
}
## What the Professor calls out, from the first task he counts for up to the next row.
const _CALLS: Dictionary = {
	0: ["Ladies and gentlemen, the Silly Meter is STUCK!", "We have tried everything. We even hit it with a fish.", "Is there a silly Toon in the house?"],
	1: ["It moved! Did you see that? It MOVED!", "Only one notch. But it was a very good notch.", "Keep it silly, everybody!"],
	4: ["Watch your step! There is a puddle down here.", "It was not me. I already asked.", "The meter goes up, and the water comes down. Hmm!"],
	7: ["It is raining INDOORS! Step right up!", "Free showers! Bring your own soap!", "Whoever is doing this, we WILL find you! And then we will dry you!"],
	10: ["Something is living in our attic!", "It drips! It sighs! It does not clap!", "Nobody go up there alone. Or do, and tell us about it."],
	12: ["The attic door is OPEN!", "The ladder is right over there, behind the meter!", "I would go up myself, but I have a drum lesson."],
	13: ["The Silly Meter has hit the TOP!", "And the attic is as dry as a cracker!", "Take a bow, Toon! Lower! Now fall over!"],
}
## When somebody says hello and has no ToonTask about it: before this one is started, during it, and after.
const _HELLO: Dictionary = {
	2018: ["Hello! Flippy is looking for silly Toons. Are you silly? You look a little silly.", "Hello! I am writing down that you said hello. How is Flippy?", "Hello! It says you are one hundred percent silly. The needle fell off!"],
	2019: ["Shh. I am listening to the meter. It isn't saying anything.", "Shh. I am listening to the meter. It said \"glug\".", "Shh. I am listening to the meter. It is telling a joke, and it's a good one."],
	2020: ["Step right up! No, not that far up!", "And here is our STAR! Everybody clap! Louder!", "And here is the Toon who dried the attic! What a finish!"],
}


static func style(npc_id: int) -> ToonStyle:
	var row: Array = _LOOKS[npc_id]
	var made := ToonStyle.new()
	made.first_name = String(row[0])
	made.head = String(row[1])
	made.torso = String(row[2])
	made.legs = String(row[3])
	made.gender = String(row[4])
	made.arm_color = int(row[5])
	made.glove_color = int(row[6])
	made.leg_color = int(row[7])
	made.head_color = int(row[8])
	made.top_color = 27
	made.bot_color = 27
	made.top_map = "%stt_t_chr_shirt_scientist%s.png" % [_CLOTHES, row[9]]
	made.sleeve_map = _CLOTHES + "tt_t_chr_shirtSleeve_scientist.png"
	made.bottom_map = "%stt_t_chr_shorts_scientist%s.png" % [_CLOTHES, row[10]]
	_NPC_LOOKS.dress(made, str(npc_id))
	return made


## How many notches up this Toon has brought the meter, or -1 when it isn't stuck for them.
static func notches() -> int:
	var tasks := ToonTasks.live()
	return tasks.side_step(LANE) if tasks != null else -1


## Out looking for the last pipe, so not in Toon Hall.
static func away(npc_id: int) -> bool:
	var tasks := ToonTasks.live()
	if tasks == null:
		return false
	for job in tasks.open_parts(["escort"]):
		if int((job["part"] as Dictionary).get("who", 0)) == npc_id:
			return true
	return false


static func calls(notch: int) -> PackedStringArray:
	var said: Array = _CALLS[0]
	for from: int in _CALLS:
		if notch >= from:
			said = _CALLS[from]
	return PackedStringArray(said)


static func hello(npc_id: int) -> String:
	var notch := notches()
	if notch < 0:
		return ""
	return String(_HELLO[npc_id][0 if notch == 0 else 1 if notch < 13 else 2])
