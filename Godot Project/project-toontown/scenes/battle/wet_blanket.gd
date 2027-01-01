extends RefCounted

## The Wet Blanket's moves. The server runs the rules on the fight's own Cog rows, the way
## middle_manager.gd does, so everyone sees the same numbers.
##
## Damp Squib: every other round he soaks a gag track, the one the Toons just used the most. A
## soaked track does half damage to every Cog until he soaks another one.
##
## Rain Check: when nobody hits a Cog with Throw or Squirt for a whole round, a little cloud
## rains on him and he gets some health back. He can't while he is lured or frozen.
##
## The leak: at half health he calls one more helper and the roof springs a leak. From then on he
## soaks two tracks at once, and every third round a whole bath of cold water comes down on
## every Toon. It fills up the round before. Hit him with Sound or Drop in the round it comes
## down, and it tips over him instead. While he is lured or frozen it waits.
##
## His own row keeps "damp" (the soaked tracks), "gap" (rounds until he soaks the next one),
## "leaking" (true from half health on), "count" (rounds until the bath comes down, and 1 is this
## round), and for this round only "splat" (Throw or Squirt landed) and "bonked" (Sound or Drop
## landed on him).

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const SOUND := 3
const DROP := 6
## Toon-Up doesn't hurt and Lure doesn't either, so there is no use in soaking those.
const SOAKS: Array[int] = [1, 3, 4, 5, 6]
const HALF := 0.5
const GAP := 2
const EVERY := 3
const FIRST := 2
## What the rain gives back, for one Toon and for each friend.
const SIP := 14
const SIP_EACH := 10
## What the bath does, and more for each Toon under it. Over him it does a lot more.
const BATH := 17
const EACH_TOON := 2
const BACKFIRE := 45
const BACKFIRE_EACH := 25
## The names that come up at the top of the screen, like those of his other attacks.
const SOAK_NAME := "Damp Squib!"
const RAIN_NAME := "Rain Check!"
const LEAK_NAME := "Springing a Leak!"
const FILL_NAME := "Running a Bath..."
const POUR_NAME := "Cold Shower!"
const TIP_NAME := "All Washed Up!"
const SOAK_SECONDS := 4.0
const RAIN_SECONDS := 3.6
const LEAK_SECONDS := 4.6
const FILL_SECONDS := 4.0
const POUR_SECONDS := 5.6
const TIP_SECONDS := 5.2
const SOAKED_AT := 1.9
const SIPS_AT := 1.7
const LEAKS_AT := 2.2
const FILLS_AT := 1.4
const POURS_AT := 1.9
const TIPS_AT := 1.8
const KINDS: Array[String] = ["soak", "rain_check", "leak", "run_bath", "cold_shower", "washed_up"]
const WATER := Color(0.2, 0.52, 0.86)
const STORM := Color(0.27, 0.36, 0.58)
const DRY := Color(0.98, 0.62, 0.12)


static func is_blanket(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.BLANKET


static func blanket(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_blanket(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


# The soaked tracks

static func damp(fight: Dictionary) -> Array:
	return blanket(fight).get("damp", [])


## A gag lands on this Cog. It has to be asked before the damage is taken off. Gives back
## whether the gag was a wet one.
static func strike(fight: Dictionary, cog: Dictionary, track: int) -> bool:
	var boss := blanket(fight)
	if boss.is_empty() or track < 1:
		return false
	if track == ToonLoadout.THROW or track == ToonLoadout.SQUIRT:
		boss["splat"] = true
	if cog == boss and (track == SOUND or track == DROP):
		boss["bonked"] = true
	return (boss.get("damp", []) as Array).has(track)


static func cut(soggy: bool, damage: int) -> int:
	return maxi(ceili(float(damage) * HALF), 1) if soggy and damage > 0 else damage


static func mark(beat: Dictionary, soggy: bool) -> void:
	if soggy:
		beat["soggy"] = true


# His turn

static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


## Whether the bath comes down this round, so he does not use his own attack.
static func pours(cog: Dictionary) -> bool:
	return is_blanket(cog) and bool(cog.get("leaking", false)) and int(cog.get("count", 0)) == 1


static func _standing(fight: Dictionary) -> int:
	var up := 0
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			up += 1
	return up


static func sip(fight: Dictionary) -> int:
	return _SCALE.need(blanket(fight), SIP + SIP_EACH * (clampi(_standing(fight), 1, 4) - 1))


static func bath_damage(fight: Dictionary) -> int:
	return _SCALE.hit(blanket(fight), BATH + EACH_TOON * clampi(_standing(fight), 1, 4))


static func bonked(boss: Dictionary) -> bool:
	return bool(boss.get("bonked", false))


static func end_round(fight: Dictionary, beats: Array) -> void:
	var boss := blanket(fight)
	if boss.is_empty():
		return
	var dry := not bool(boss.get("splat", false))
	boss.erase("splat")
	boss.erase("bonked")
	if _standing(fight) == 0:
		return
	var held := _held(boss)
	if dry and not held and int(boss["hp"]) < int(boss.get("max_hp", 1)):
		_rain(fight, boss, beats)
	boss["gap"] = maxi(int(boss.get("gap", 0)) - 1, 0)
	if not bool(boss.get("leaking", false)):
		if not held and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)):
			boss["leaking"] = true
			boss["count"] = FIRST + 1
			# The next thing he does is soak two tracks.
			boss["gap"] = 1
			var leak := _beat(boss, "leak", LEAK_NAME, "%s made the roof leak!" % _name(boss), "leaks")
			leak["banner"] = "Now he soaks two gag tracks!"
			beats.append(leak)
			return
	else:
		var count := int(boss.get("count", EVERY))
		# Nobody pulls the rope while he is lured.
		if held and count <= 2:
			return
		count = EVERY if count <= 1 else count - 1
		boss["count"] = count
		if count == 1:
			var fill := _beat(boss, "run_bath", FILL_NAME, "%s is running a cold bath!" % _name(boss), "fills")
			fill["banner"] = "It comes down next round!"
			beats.append(fill)
			return
	if not held and int(boss["gap"]) == 0:
		_soak(boss, beats)


static func _rain(fight: Dictionary, boss: Dictionary, beats: Array) -> void:
	var before := int(boss["hp"])
	boss["hp"] = mini(before + sip(fight), int(boss.get("max_hp", before)))
	var beat := _beat(boss, "rain_check", RAIN_NAME, "%s got %d health back!" % [_name(boss), int(boss["hp"]) - before], "rains")
	beat["sip"] = int(boss["hp"]) - before
	beat["sip_hp"] = int(boss["hp"])
	beat["banner"] = "Nobody used Throw or Squirt!"
	beats.append(beat)


## The tracks the Toons used this round go first, the most used one before the others. beats is
## all of this round.
static func _soak(boss: Dictionary, beats: Array) -> void:
	var used: Dictionary = {}
	for beat: Dictionary in beats:
		var track := int(beat.get("track", -1))
		if track in SOAKS and int(beat.get("toon", 0)) != 0:
			used[track] = int(used.get(track, 0)) + 1
	var was: Array = boss.get("damp", [])
	var order: Array = SOAKS.duplicate()
	order.shuffle()
	order.sort_custom(func(left: int, right: int) -> bool: return int(used.get(left, 0)) > int(used.get(right, 0)))
	# What is wet already gets a chance to dry.
	order = order.filter(func(track: int) -> bool: return not was.has(track))
	var wet: Array = order.slice(0, 2 if bool(boss.get("leaking", false)) else 1)
	# One of those two always stays dry, so somebody can keep the rain away.
	if wet.has(ToonLoadout.THROW) and wet.has(ToonLoadout.SQUIRT):
		wet[1] = order[2]
	boss["damp"] = wet
	boss["gap"] = GAP
	var beat := _beat(boss, "soak", SOAK_NAME, "%s soaked %s!" % [_name(boss), names_of(wet)], "soaks")
	beat["damp"] = wet.duplicate()
	beat["banner"] = "%s: half damage!" % names_of(wet)
	beats.append(beat)


static func names_of(tracks: Array) -> String:
	var named: PackedStringArray = []
	for track: Variant in tracks:
		named.append(ToonLoadout.TRACK_NAMES[int(track)])
	return " and ".join(named)


static func _name(boss: Dictionary) -> String:
	return String(boss.get("name", "The Wet Blanket"))


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


## The bath itself. street_fights.gd adds the Toons it hits.
static func pour(boss: Dictionary) -> Dictionary:
	return _beat(boss, "cold_shower", POUR_NAME, "", "pours")


## It tips over him, and it can't be what beats him.
static func tip(fight: Dictionary, boss: Dictionary) -> Dictionary:
	var before := int(boss["hp"])
	boss["hp"] = maxi(before - _SCALE.need(boss, BACKFIRE + BACKFIRE_EACH * (clampi(_standing(fight), 1, 4) - 1)), 1)
	var beat := _beat(boss, "washed_up", TIP_NAME, "The bath tipped over %s!" % _name(boss), "tipped")
	beat["splash"] = before - int(boss["hp"])
	beat["splash_hp"] = int(boss["hp"])
	beat["banner"] = "It tipped over him! He misses his turn!"
	return beat


## The helper who waits for the leak. It comes once there is room, and stays home for good
## when he is beaten before that.
static func waits(cog: Dictionary) -> bool:
	return bool(cog.get("in_leak", false))


static func comes(fight: Dictionary) -> bool:
	return bool(blanket(fight).get("leaking", false))


static func send_home(fight: Dictionary) -> void:
	var reserves: Array = fight.get("reserves", [])
	if not reserves.any(func(cog: Dictionary) -> bool: return waits(cog)) or not blanket(fight).is_empty():
		return
	if reserves.any(func(cog: Dictionary) -> bool: return is_blanket(cog)):
		return
	reserves.assign(reserves.filter(func(cog: Dictionary) -> bool: return not waits(cog)))


# The words

static func notice(fight: Dictionary) -> String:
	var boss := blanket(fight)
	if boss.is_empty():
		return ""
	if pours(boss):
		if _held(boss):
			return "Lured! The bath is waiting for him!"
		return "Hit him with Sound or Drop, or the bath hits everyone for %d!" % bath_damage(fight)
	if _held(boss):
		return ""
	if int(boss["hp"]) < int(boss.get("max_hp", 1)):
		return "Use Throw or Squirt, or he gets %d health back!" % sip(fight)
	var wet: Array = boss.get("damp", [])
	return "%s: half damage! Use something dry!" % names_of(wet) if not wet.is_empty() else ""


static func notice_look(fight: Dictionary) -> Dictionary:
	var boss := blanket(fight)
	if pours(boss):
		return {"kind": "cold_shower"}
	return {"kind": "rain_check" if int(boss.get("hp", 0)) < int(boss.get("max_hp", 1)) else "soak"}


## What he says as a round starts.
static func line(fight: Dictionary, cog: Dictionary) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	var round_number := int(fight.get("round", 1))
	if not pours(cog) and round_number % 2 == 0:
		return ""
	var lines: Array = _SCENES.of(cog)["ready" if pours(cog) else "waits"]
	return String(lines[(round_number + int(cog.get("id", 0))) % lines.size()])
