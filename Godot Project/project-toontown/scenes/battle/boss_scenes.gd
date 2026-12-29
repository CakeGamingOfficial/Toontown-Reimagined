extends RefCounted

## The cutscenes and the lines of the taskline's mini-bosses, by outfit. The server only
## holds the fight still for long enough. Every game plays the scene by itself, off the
## fight's own clock, so a group sees it together.
##
##   call      what the first of the crew says when the Toons come in
##   entrance  how long the boss's scene lasts before it walks to the line
##   lines     [when it starts, when it ends, what it says, how it moves]
##   shots     [when it starts, where the camera is, what it looks at, how wide]. The
##             places are from the middle of the room: X across, Y up, Z toward the way in.
##             "boss" as what it looks at follows the boss's face
##   attacks   what it says while it attacks
##   last      what it says when it is beaten
##   digs, muddy, ball_in, swings   what the Groundbreaker says about his moves. See groundwork.gd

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
		"last": "But... my six lanes...",
		"digs": ["Time to dig in!", "You can't hit what you can't reach!", "I feel right at home down here."],
		"muddy": ["Mud! In my good suit!", "Who turned on the sprinklers?", "I'm all washed up!"],
		"ball_in": ["That does it! Bring in the wrecking ball!"],
		"ouch": ["Not me! THEM!", "Wrong way! Wrong way!", "Who is driving that thing?"],
		"swings": ["Let it swing!", "Heads up, Toons!", "This block is coming down!"],
	},
}
const SPEAK := "speak"


static func of(cog: Dictionary) -> Dictionary:
	return SCENES.get(String(cog.get("outfit", "")), {}) if bool(cog.get("boss", false)) else {}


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


static func last_line(cog: Dictionary) -> String:
	return String(of(cog).get("last", ""))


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


## [camera, what it looks at, how wide]. room is the middle of the floor.
static func shot_at(cog: Dictionary, elapsed: float, room: Vector3, face: Vector3) -> Array:
	var scene := of(cog)
	var shot: Array = scene["shots"][0]
	for item: Array in scene["shots"]:
		if elapsed >= float(item[0]):
			shot = item
	var from: Vector3 = room + (shot[1] as Vector3)
	var look: Vector3 = face if shot[2] is String else room + (shot[2] as Vector3)
	# The ground shakes while the lift comes down.
	var shake := clampf((float(scene.get("rumble", 0.0)) - elapsed) * 1.5, 0.0, 1.0) * 0.16
	from += Vector3(sin(elapsed * 47.0), sin(elapsed * 61.0), 0.0) * shake
	return [from, look, float(shot[3])]
