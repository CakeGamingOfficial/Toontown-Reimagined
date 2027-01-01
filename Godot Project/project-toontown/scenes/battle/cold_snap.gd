extends RefCounted

## The Abominable Lawbot's two moves. The server runs the rules on the fight's own Cog rows, the
## way night_audit.gd does, so everyone sees the same numbers.
##
## The ice: every other round he covers one of his Cogs in ice, or himself. A Cog in ice takes
## half damage. The second different gag track to land on it cracks the ice, and that hit does
## all of its damage. Lure counts, and so does a trap when the Cog walks into it.
##
## The blizzard: at half health he calls one more of his bailiffs. From then on every third
## round is a blizzard that hits every Toon, and he takes a deep breath the round before. It is
## weaker when fewer Cogs stand beside him. While he is lured or frozen he can't cover anyone
## in ice, and he holds his breath until he wakes up.
##
## A Cog in ice has "iced" (true) and "chips" (the tracks that have landed). His own row keeps
## "gap" (rounds until he makes more ice), "snapped" (true from half health on) and "count"
## (rounds until the blizzard, and 1 is this round).

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const HALF := 0.5
const TRACKS := 2
const GAP := 2
## With nobody else to cover he gets a little longer in between.
const GAP_ALONE := 3
const EVERY := 3
const FIRST := 2
## What a blizzard does: this much, more for each Toon in it, and more for each Cog beside him.
const BLOWS := 6
const EACH_TOON := 2
const EACH_COG := 6
## The names that come up at the top of the screen, like those of his other attacks.
const ICE_NAME := "Freeze Order!"
const SNAP_NAME := "Cold Snap!"
const BREATH_NAME := "Deep Breath..."
const BLIZZARD_NAME := "Blizzard!"
const ICE_SECONDS := 4.0
const SNAP_SECONDS := 4.6
const BREATH_SECONDS := 3.8
const BLIZZARD_SECONDS := 5.2
const ICED_AT := 1.9
const SNAPPED_AT := 2.2
const BREATH_AT := 1.0
const HIT_AT := 2.4
const KINDS: Array[String] = ["ice_over", "cold_snap", "breath", "blizzard"]
const ICE := Color(0.2, 0.62, 0.9)
const STORM := Color(0.28, 0.36, 0.72)
## What strike() says about a gag that lands.
const BARE := 0
const HELD := 1
const CRACKED := 2


static func is_judge(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.LAWBOT


static func judge(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_judge(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


# The ice

## 0 with no ice, 1 for a whole block and 2 for one with a crack in it.
static func state(cog: Dictionary) -> int:
	if not bool(cog.get("iced", false)):
		return 0
	return 2 if not (cog.get("chips", []) as Array).is_empty() else 1


## A gag of this track lands on a Cog. It has to be asked before the damage is taken off.
static func strike(cog: Dictionary, track: int) -> int:
	if not bool(cog.get("iced", false)) or track < 1:
		return BARE
	var chips: Array = (cog.get("chips", []) as Array).duplicate()
	if not chips.has(track):
		chips.append(track)
	cog["chips"] = chips
	if chips.size() < TRACKS:
		return HELD
	melt(cog)
	return CRACKED


static func cut(struck: int, damage: int) -> int:
	return maxi(ceili(float(damage) * HALF), 1) if struck == HELD and damage > 0 else damage


static func melt(cog: Dictionary) -> void:
	cog.erase("iced")
	cog.erase("chips")


## Writes on a gag's beat what became of the ice. A Cog that is beaten leaves it behind.
static func mark(beat: Dictionary, cog: Dictionary, struck: int) -> void:
	if int(cog.get("hp", 0)) <= 0 and bool(cog.get("iced", false)):
		melt(cog)
		beat["ice"] = 0
	if struck == BARE:
		return
	beat["ice"] = state(cog)
	if struck == CRACKED:
		beat["cracked"] = true
		beat["banner"] = "The ice cracked!"
	else:
		beat["on_ice"] = true


# His turn

static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


## Whether this is the round of the blizzard, so he does not use his own attack.
static func blows(cog: Dictionary) -> bool:
	return is_judge(cog) and bool(cog.get("snapped", false)) and int(cog.get("count", 0)) == 1


static func _standing(fight: Dictionary) -> int:
	var up := 0
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			up += 1
	return up


static func beside(fight: Dictionary) -> int:
	var others := 0
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) > 0 and not is_judge(cog):
			others += 1
	return others


static func blizzard_damage(fight: Dictionary) -> int:
	return _SCALE.hit(judge(fight), BLOWS + EACH_TOON * clampi(_standing(fight), 1, 4) + EACH_COG * beside(fight))


static func end_round(fight: Dictionary, beats: Array) -> void:
	var boss := judge(fight)
	if boss.is_empty():
		# His ice does not last without him.
		for cog: Dictionary in fight.get("cogs", []):
			if bool(cog.get("iced", false)):
				melt(cog)
		return
	if _standing(fight) == 0:
		return
	boss["gap"] = maxi(int(boss.get("gap", 0)) - 1, 0)
	var held := _held(boss)
	if not bool(boss.get("snapped", false)):
		if not held and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)):
			boss["snapped"] = true
			boss["count"] = FIRST + 1
			var snap := _beat(boss, "cold_snap", SNAP_NAME, "%s called in a cold snap!" % _name(boss), "snaps")
			snap["banner"] = "Now he can make a blizzard!"
			beats.append(snap)
			return
	else:
		var count := int(boss.get("count", EVERY))
		# He can't let his breath out, or take one, while he is lured.
		if held and count <= 2:
			return
		count = EVERY if count <= 1 else count - 1
		boss["count"] = count
		if count == 1:
			var breath := _beat(boss, "breath", BREATH_NAME, "%s took a deep breath!" % _name(boss), "breathes")
			breath["banner"] = "A blizzard is coming next round!"
			beats.append(breath)
			return
	if not held and int(boss["gap"]) == 0:
		_cover(fight, boss, beats)


## Mostly his bailiffs, and himself one time in three.
static func _cover(fight: Dictionary, boss: Dictionary, beats: Array) -> void:
	var open: Array[Dictionary] = []
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) > 0 and not bool(cog.get("iced", false)) and not is_judge(cog):
			open.append(cog)
	var himself := not bool(boss.get("iced", false))
	if open.is_empty() and not himself:
		return
	var picked := boss
	if not open.is_empty() and not (himself and randi() % 3 == 0):
		picked = open.pick_random()
	picked["iced"] = true
	picked["chips"] = []
	boss["gap"] = GAP if beside(fight) > 0 else GAP_ALONE
	var mine := picked == boss
	var whom := "himself" if mine else "the %s" % picked.get("name", "Cog")
	var beat := _beat(boss, "ice_over", ICE_NAME, "%s covered %s in ice!" % [_name(boss), whom], "ices_himself" if mine else "ices")
	beat["on"] = int(picked.get("id", 0))
	beat["banner"] = "Half damage until the ice cracks!"
	beats.append(beat)


static func _name(boss: Dictionary) -> String:
	return String(boss.get("name", "The Abominable Lawbot"))


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


## The blizzard itself. street_fights.gd adds the Toons it hits.
static func blow(boss: Dictionary) -> Dictionary:
	return _beat(boss, "blizzard", BLIZZARD_NAME, "", "blows")


## The bailiff who waits for the cold snap. It comes once there is room, and stays home for good
## when he is beaten before that.
static func waits(cog: Dictionary) -> bool:
	return bool(cog.get("in_snap", false))


static func comes(fight: Dictionary) -> bool:
	return bool(judge(fight).get("snapped", false))


static func send_home(fight: Dictionary) -> void:
	var reserves: Array = fight.get("reserves", [])
	if not reserves.any(func(cog: Dictionary) -> bool: return waits(cog)) or not judge(fight).is_empty():
		return
	if reserves.any(func(cog: Dictionary) -> bool: return is_judge(cog)):
		return
	reserves.assign(reserves.filter(func(cog: Dictionary) -> bool: return not waits(cog)))


# The words

static func notice(fight: Dictionary) -> String:
	var boss := judge(fight)
	if blows(boss):
		if _held(boss):
			return "Lured! He has to hold his breath!"
		var others := beside(fight)
		if others == 0:
			return "Lure him, or it hits everyone for %d!" % blizzard_damage(fight)
		return "It will do %d damage! Beat the Cogs beside him!" % blizzard_damage(fight)
	var cracked := ""
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) <= 0 or not bool(cog.get("iced", false)):
			continue
		var chips: Array = cog.get("chips", [])
		if chips.is_empty():
			return "Two different gag tracks crack the ice!"
		cracked = "Anything but %s cracks that ice!" % ToonLoadout.TRACK_NAMES[int(chips[0])]
	return cracked


static func notice_look(fight: Dictionary) -> Dictionary:
	return {"kind": "blizzard" if blows(judge(fight)) else "iced"}


## What he says as a round starts.
static func line(cog: Dictionary, round_number: int) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog) or not blows(cog):
		return ""
	var lines: Array = _SCENES.of(cog)["ready"]
	return String(lines[(round_number + int(cog.get("id", 0))) % lines.size()])
