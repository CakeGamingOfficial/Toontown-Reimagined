extends RefCounted

## The Pressure Point's moves. The server runs the rules on the fight's own Cog rows, the way
## wet_blanket.gd does, so everyone sees the same numbers.
##
## Under Pressure: the gauge on his front goes from 0 to 10 and starts at 2. It goes up by 2 at the
## end of every round. In the round it would reach 10 he lets off all of his steam, which hits
## every Toon, and then it is at 0. A Squirt gag that hits him takes 2 off it, and at most 4 in a
## round. While he is lured or frozen it stays where it is.
##
## Cold Shower: cold water on hot iron. A Squirt gag that hits him while the gauge is at 8 or more
## cracks him. It does extra damage, he misses his turn, and the gauge falls to 2.
##
## Burst Pipe: at half health a pipe breaks. From then on the gauge goes up by 4 a round, or by 3
## for a Toon who is alone, and two more Cogs come.
##
## His own row keeps "steam" (the gauge), "burst" (true from half health on), and for this round
## only "cooled" (what Squirt has taken off it), "chilled" (he is cracked) and "blew" (he let it
## off). A beat with "steam" says where the gauge is after it.

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const FULL := 10
const START := 2
const HOT := 8
const STEP := 2
const STEP_BURST := 4
const STEP_BURST_ALONE := 3
const COOLS := 2
const COOLS_MOST := 4
## What the steam does, and more for each Toon in it.
const STEAM := 24
const STEAM_EACH := 2
## What cold water does to hot iron, on top of the gag, for one Toon and for each friend.
const SHOCK := 35
const SHOCK_EACH := 20
## The names that come up at the top of the screen, like those of his other attacks.
const HEAT_NAME := "Under Pressure!"
const BLOW_NAME := "Letting Off Steam!"
const CRACK_NAME := "Cold Shower!"
const BURST_NAME := "Burst Pipe!"
const HEAT_SECONDS := 3.0
const BLOW_SECONDS := 5.4
const CRACK_SECONDS := 4.4
const BURST_SECONDS := 5.6
const HEATS_AT := 0.9
const BLOWS_AT := 2.0
const CRACKS_AT := 0.9
const BURSTS_AT := 2.3
const KINDS: Array[String] = ["heat_up", "let_off", "crack_up", "pipe_burst"]
const HEAT := Color(0.94, 0.35, 0.16)
const WARM := Color(0.93, 0.66, 0.16)
const MILD := Color(0.35, 0.68, 0.32)
const COLD := Color(0.35, 0.7, 0.95)


static func is_boiler(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.PRESSURE


static func boiler(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_boiler(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


static func gauge(boss: Dictionary) -> int:
	return int(boss.get("steam", START))


static func color_of(steam: int) -> Color:
	return HEAT if steam >= HOT else (WARM if steam >= 4 else MILD)


# The gags

## A gag lands on this Cog. It has to be asked before the damage is taken off. Gives back the
## damage that cold water adds to it, and -1 when it only let off some steam.
static func strike(fight: Dictionary, cog: Dictionary, track: int) -> int:
	if track != ToonLoadout.SQUIRT or not is_boiler(cog) or int(cog.get("hp", 0)) <= 0:
		return 0
	if gauge(cog) >= HOT and not bool(cog.get("chilled", false)):
		cog["chilled"] = true
		cog["steam"] = START
		return _SCALE.need(cog, SHOCK + SHOCK_EACH * (clampi(_standing(fight), 1, 4) - 1))
	var off := mini(COOLS, mini(COOLS_MOST - int(cog.get("cooled", 0)), gauge(cog)))
	if off <= 0 or bool(cog.get("chilled", false)):
		return 0
	cog["cooled"] = int(cog.get("cooled", 0)) + off
	cog["steam"] = gauge(cog) - off
	return -1


static func cut(shock: int, damage: int) -> int:
	return damage + maxi(shock, 0) if damage > 0 else damage


static func mark(beat: Dictionary, cog: Dictionary, shock: int) -> void:
	if shock == 0:
		return
	beat["steam"] = gauge(cog)
	beat["chilled" if shock > 0 else "cooled_off"] = true


# His turn

static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


static func _standing(fight: Dictionary) -> int:
	var up := 0
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			up += 1
	return up


static func step(fight: Dictionary, boss: Dictionary) -> int:
	if not bool(boss.get("burst", false)):
		return STEP
	return STEP_BURST_ALONE if _standing(fight) <= 1 else STEP_BURST


## Cold water cracked him, so all he does this round is stand there and rattle.
static func cracked(cog: Dictionary) -> bool:
	return is_boiler(cog) and bool(cog.get("chilled", false))


## Whether the steam comes out this round, so he does not use his own attack.
static func blows(fight: Dictionary, cog: Dictionary) -> bool:
	return is_boiler(cog) and not cracked(cog) and gauge(cog) + step(fight, cog) >= FULL


static func steam_damage(fight: Dictionary) -> int:
	return _SCALE.hit(boiler(fight), STEAM + STEAM_EACH * clampi(_standing(fight), 1, 4))


## The steam itself. street_fights.gd adds the Toons it hits.
static func let_off(boss: Dictionary) -> Dictionary:
	boss["steam"] = 0
	boss["blew"] = true
	return _beat(boss, "let_off", BLOW_NAME, "", "blows")


static func crack_up(boss: Dictionary) -> Dictionary:
	var beat := _beat(boss, "crack_up", CRACK_NAME, "%s cracked! He misses his turn." % _name(boss), "cracks")
	beat["banner"] = "Cold water on hot iron! He misses his turn!"
	return beat


static func end_round(fight: Dictionary, beats: Array) -> void:
	var boss := boiler(fight)
	if boss.is_empty():
		return
	var still := bool(boss.get("chilled", false)) or bool(boss.get("blew", false))
	for key: String in ["cooled", "chilled", "blew"]:
		boss.erase(key)
	if _standing(fight) == 0 or _held(boss):
		return
	if not bool(boss.get("burst", false)) and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)):
		boss["burst"] = true
		boss["steam"] = clampi(gauge(boss) + STEP, 4, HOT - 1)
		var pipe := _beat(boss, "pipe_burst", BURST_NAME, "%s burst a pipe!" % _name(boss), "bursts")
		pipe["banner"] = "Now his pressure goes up by %d a round!" % step(fight, boss)
		beats.append(pipe)
		return
	if still:
		return
	var before := gauge(boss)
	# The round he would reach the end of the gauge is the one he lets it off in, so it stops short.
	boss["steam"] = mini(before + step(fight, boss), FULL - 1)
	if gauge(boss) >= HOT and before < HOT:
		var hot := _beat(boss, "heat_up", HEAT_NAME, "%s is red hot!" % _name(boss), "heats")
		hot["banner"] = "He's red hot! Cool him down with Squirt!"
		beats.append(hot)


static func _name(boss: Dictionary) -> String:
	return String(boss.get("name", "The Pressure Point"))


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said), "steam": gauge(boss),
	}


## The helpers who wait for the burst pipe. They come once there is room, and stay home for good
## when he is beaten before that.
static func waits(cog: Dictionary) -> bool:
	return bool(cog.get("in_steam", false))


static func comes(fight: Dictionary) -> bool:
	return bool(boiler(fight).get("burst", false))


static func send_home(fight: Dictionary) -> void:
	var reserves: Array = fight.get("reserves", [])
	if not reserves.any(func(cog: Dictionary) -> bool: return waits(cog)) or not boiler(fight).is_empty():
		return
	if reserves.any(func(cog: Dictionary) -> bool: return is_boiler(cog)):
		return
	reserves.assign(reserves.filter(func(cog: Dictionary) -> bool: return not waits(cog)))


# The words

static func notice(fight: Dictionary) -> String:
	var boss := boiler(fight)
	if boss.is_empty():
		return ""
	var steam := gauge(boss)
	if _held(boss):
		return "%s! His pressure stays at %d!" % ["Lured" if bool(boss.get("lured", false)) else "Frozen", steam]
	if steam >= HOT:
		return "RED HOT! Squirt him now, or steam hits everyone for %d!" % steam_damage(fight)
	if blows(fight, boss):
		return "Squirt him or lure him, or steam hits everyone for %d!" % steam_damage(fight)
	return "Pressure: %d of %d. Squirt cools him down!" % [steam, FULL]


static func notice_look(fight: Dictionary) -> Dictionary:
	return {"kind": "let_off" if gauge(boiler(fight)) >= HOT else "heat_up"}


## What he says as a round starts.
static func line(fight: Dictionary, cog: Dictionary) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	var round_number := int(fight.get("round", 1))
	var hot := blows(fight, cog)
	if not hot and round_number % 2 == 0:
		return ""
	var lines: Array = _SCENES.of(cog)["ready" if hot else "waits"]
	return String(lines[(round_number + int(cog.get("id", 0))) % lines.size()])
