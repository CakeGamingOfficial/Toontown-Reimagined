extends RefCounted

## The Mastermind's three moves. The server runs the rules on the fight's own Cog rows, the way
## middle_manager.gd does, so everyone sees the same numbers.
##
## Called It: he thinks he knows what the Toons will do. Every other round he calls the gag track
## that one Toon uses the most, or two Toons when there are three or four. That track does half
## damage to him from that Toon, and any other attack from the same Toon does a quarter more. He
## starts to count before he comes in, while the Toons fight his farmhands.
##
## Harvest Time: at half health he grows more Cogs in glass tubes, twice. They can't attack until
## they are ripe two rounds later. Any gag that hits pops the tube, and the Cog inside with it.
##
## Brainstorm: at a quarter of his health he plugs himself in. Every second round he calls all of
## the Toons at once, and lightning hits everyone who does what he called, or nothing at all. When
## nobody does, he blows a fuse: he gets hurt and misses his turn.
##
## His row keeps "called" (who he called for this round, [{toon, name, track}]), "gap" (rounds until
## the next call), "crop" (0 to 2, how many crops he has planted), "rest" (rounds since the last
## crop was gone), "storm" (true from a quarter of his health on) and "count" (2 or 1, and 1 is the
## round of the lightning). A Cog in a tube has "crop" (which of the two it belongs to) and
## "in_tube" (the rounds until it is ripe). fight["tally"] is how often each Toon used each track.

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const HALF := 0.5
const MORE := 1.25
const GAP := 2
const CROPS := 2
const RIPE_IN := 2
const EVERY := 2
## What the lightning does, and more for each Toon in the fight.
const LIGHTNING := 18
const EACH_TOON := 2
## What the fuse does to him, and more for each friend.
const FUSE := 40
const FUSE_EACH := 15
## Trap, Sound, Throw, Squirt and Drop. Nobody gets hurt by the other two.
const ATTACKING: Array[int] = [1, 3, 4, 5, 6]
const TRACK_WORDS: PackedStringArray = ["Toon-Up", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]
## The names that come up at the top of the screen, like those of his other attacks.
const CALL_NAME := "Called It!"
const HARVEST_NAME := "Harvest Time!"
const AGAIN_NAME := "Second Helping!"
const RIPE_NAME := "Fresh Thinking!"
const PLUG_NAME := "Brainstorm!"
const ALL_NAME := "I Read Your Minds!"
const STORM_NAME := "I Knew It!"
const FUSE_NAME := "Short Circuit!"
const CALL_SECONDS := 4.0
const HARVEST_SECONDS := 4.6
const RIPE_SECONDS := 3.4
const PLUG_SECONDS := 6.0
const ALL_SECONDS := 4.6
const STORM_SECONDS := 5.6
const FUSE_SECONDS := 6.2
## How long everyone watches the tubes come up.
const GROW_SECONDS := 4.2
const CALLED_AT := 1.7
const PULLED_AT := 1.7
const RIPE_AT := 0.9
const PLUGGED_AT := 3.1
const CLOUDS_AT := 1.6
const STRUCK_AT := 2.4
const BLOWS_AT := 2.7
const KINDS: Array[String] = ["called", "harvest", "ripe", "plug_in", "mind_read", "lightning", "short_out"]
const PINK := Color(0.96, 0.45, 0.62)
const GLASS := Color(0.2, 0.82, 0.78)
const STORM := Color(0.42, 0.36, 0.86)
const CORN := Color(0.98, 0.76, 0.14)
const EASY := Color(0.35, 0.75, 0.3)
## What strike() says about a gag that lands on him.
const BARE := 0
const KNEW := 1
const DIDNT := 2


static func is_mastermind(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.MASTERMIND


static func mastermind(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_mastermind(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


## Whether this is his cellar, also before he has come in.
static func here(fight: Dictionary) -> bool:
	return (fight.get("cogs", []) as Array).any(is_mastermind) or (fight.get("reserves", []) as Array).any(is_mastermind)


static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


static func _up(fight: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			found.append(toon)
	return found


# What he knows about a Toon

## The track he called for this Toon, or -1.
static func called(boss: Dictionary, toon_id: int) -> int:
	for row: Dictionary in boss.get("called", []):
		if int(row["toon"]) == toon_id:
			return int(row["track"])
	return -1


## A gag of this Toon lands on this Cog.
static func strike(cog: Dictionary, track: int, toon_id: int) -> int:
	if not is_mastermind(cog) or not track in ATTACKING:
		return BARE
	var knew := called(cog, toon_id)
	if knew < 0:
		return BARE
	return KNEW if knew == track else DIDNT


static func cut(struck: int, damage: int) -> int:
	if damage <= 0 or struck == BARE:
		return damage
	return maxi(ceili(float(damage) * (HALF if struck == KNEW else MORE)), 1)


static func mark(beat: Dictionary, struck: int) -> void:
	if struck == KNEW:
		beat["knew"] = true
	elif struck == DIDNT:
		beat["surprised"] = true


static func _count_gags(fight: Dictionary) -> void:
	var tally: Dictionary = fight.get("tally", {})
	for pick: Dictionary in fight.get("choices", []):
		var track := int(pick.get("track", -1))
		if not track in ATTACKING:
			continue
		var key := str(int(pick.get("id", 0)))
		var row: Array = tally.get(key, [0, 0, 0, 0, 0, 0, 0])
		row[track] = float(row[track]) + 1.0
		tally[key] = row
	fight["tally"] = tally


## The track this Toon uses the most of those they still have gags for. bag is what they carry.
static func _guess(fight: Dictionary, toon_id: int, bag: Array) -> int:
	var row: Array = (fight.get("tally", {}) as Dictionary).get(str(toon_id), [0, 0, 0, 0, 0, 0, 0])
	var best := -1
	var most := -1.0
	var used := -1
	for track: int in ATTACKING:
		var held := 0
		if track < bag.size():
			for count: Variant in bag[track]:
				held += int(count)
		if float(row[track]) > (float(row[used]) if used >= 0 else 0.0):
			used = track
		if held <= 0:
			continue
		# Between two that they use as much, it is the one they carry the most of.
		var how := float(row[track]) + minf(held, 99.0) * 0.001
		if how > most:
			most = how
			best = track
	# With nothing left to throw, it is what they always do.
	return best if best >= 0 else used


## all is for the storm. bags are in the order of the Toons who are still standing.
static func _call(fight: Dictionary, boss: Dictionary, bags: Array, all: bool) -> void:
	var found: Array[Dictionary] = []
	var index := 0
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) <= 0:
			continue
		var bag: Array = bags[index] if index < bags.size() else []
		index += 1
		if bool(toon.get("running", false)):
			continue
		var id := int(toon.get("id", 0))
		var track := _guess(fight, id, bag)
		if track >= 0:
			found.append({"toon": id, "name": String(toon.get("name", "A Toon")), "track": track})
	if not all:
		var many := 2 if found.size() >= 3 else 1
		var last := int(boss.get("last", 0))
		found.shuffle()
		found.sort_custom(func(one: Dictionary, two: Dictionary) -> bool: return int(one["toon"]) != last and int(two["toon"]) == last)
		found = found.slice(0, many)
	for row: Dictionary in found:
		boss["last"] = int(row["toon"])
		# He goes on to something else, so it is not the same track all the time.
		var counts: Array = (fight["tally"] as Dictionary).get(str(int(row["toon"])), [])
		if not counts.is_empty():
			counts[int(row["track"])] = float(counts[int(row["track"])]) * 0.5
	boss["called"] = found


# The end of a round

static func end_round(fight: Dictionary, beats: Array, bags: Array) -> void:
	if not here(fight):
		return
	_count_gags(fight)
	var boss := mastermind(fight)
	if boss.is_empty():
		_unplug(fight, beats)
		return
	boss["called"] = []
	if _up(fight).is_empty():
		return
	_ripen(fight, boss, beats)
	boss["gap"] = maxi(int(boss.get("gap", 0)) - 1, 0)
	var held := _held(boss)
	if int(boss.get("crop", 0)) == 0:
		if not held and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)):
			_plant(fight, boss, beats)
			return
	elif not bool(boss.get("storm", false)):
		if not held and int(boss["hp"]) * 4 <= int(boss.get("max_hp", 1)):
			boss["storm"] = true
			boss["count"] = EVERY
			var plug := _beat(boss, "plug_in", PLUG_NAME, "%s plugged himself in!" % _name(boss), "plugs")
			plug["then"] = _SCENES.any_line(boss, "plugged")
			plug["banner"] = "He'll read everybody's mind!"
			beats.append(plug)
			return
	if bool(boss.get("storm", false)):
		if int(boss.get("count", EVERY)) <= 1:
			boss["count"] = EVERY
		# He can't think while he is lured.
		elif not held:
			_read_minds(fight, boss, beats, bags)
			return
	if int(boss.get("crop", 0)) == 1 and not held and _tubes_gone(fight):
		boss["rest"] = int(boss.get("rest", 0)) + 1
		if int(boss["rest"]) >= 2:
			_plant(fight, boss, beats)
			return
	if not held and int(boss["gap"]) == 0 and not bool(boss.get("storm", false)):
		_call(fight, boss, bags, false)
		if (boss["called"] as Array).is_empty():
			return
		boss["gap"] = GAP
		var beat := _beat(boss, "called", CALL_NAME, "", "calls")
		beat["called"] = (boss["called"] as Array).duplicate(true)
		beat["toon"] = int(boss["called"][0]["toon"])
		var told: PackedStringArray = []
		for row: Dictionary in boss["called"]:
			told.append("%s will use %s" % [row["name"], TRACK_WORDS[int(row["track"])]])
		beat["text"] = "%s says that %s!" % [_name(boss), " and ".join(told)]
		beat["banner"] = "%s!" % " and ".join(told)
		beats.append(beat)


static func _read_minds(fight: Dictionary, boss: Dictionary, beats: Array, bags: Array) -> void:
	_call(fight, boss, bags, true)
	if (boss["called"] as Array).is_empty():
		return
	boss["count"] = 1
	var beat := _beat(boss, "mind_read", ALL_NAME, "%s is reading everybody's mind!" % _name(boss), "reads")
	beat["called"] = (boss["called"] as Array).duplicate(true)
	beat["banner"] = "Don't do what he thinks you'll do!"
	beats.append(beat)


static func _name(boss: Dictionary) -> String:
	return String(boss.get("name", "The Mastermind"))


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


# The tubes

static func in_tube(cog: Dictionary) -> bool:
	return int(cog.get("in_tube", 0)) > 0 and int(cog.get("hp", 0)) > 0


static func _tubes_gone(fight: Dictionary) -> bool:
	return not (fight.get("cogs", []) as Array).any(func(cog: Dictionary) -> bool: return cog.has("batch") and int(cog.get("hp", 0)) > 0)


static func _plant(fight: Dictionary, boss: Dictionary, beats: Array) -> void:
	var crop := int(boss.get("crop", 0)) + 1
	if crop > CROPS or not (fight.get("reserves", []) as Array).any(func(cog: Dictionary) -> bool: return int(cog.get("batch", 0)) == crop):
		boss["crop"] = maxi(int(boss.get("crop", 0)), 1)
		boss["rest"] = -99
		return
	boss["crop"] = crop
	boss["rest"] = 0
	boss["gap"] = GAP
	var beat := _beat(boss, "harvest", HARVEST_NAME if crop == 1 else AGAIN_NAME, "%s is growing fresh Cogs!" % _name(boss), "harvests")
	beat["banner"] = "Pop the tubes before they are ripe!"
	beats.append(beat)


## The Cogs that wait for this crop. They stay home for good when he is beaten before that.
static func waits(cog: Dictionary) -> bool:
	return cog.has("batch")


static func comes(fight: Dictionary, cog: Dictionary) -> bool:
	return int(cog.get("batch", 9)) <= int(mastermind(fight).get("crop", 0))


static func send_home(fight: Dictionary) -> void:
	var reserves: Array = fight.get("reserves", [])
	if not reserves.any(func(cog: Dictionary) -> bool: return waits(cog)) or not mastermind(fight).is_empty():
		return
	if reserves.any(func(cog: Dictionary) -> bool: return is_mastermind(cog)):
		return
	reserves.assign(reserves.filter(func(cog: Dictionary) -> bool: return not waits(cog)))


static func _ripen(fight: Dictionary, boss: Dictionary, beats: Array) -> void:
	var ripe: Array[int] = []
	for cog: Dictionary in fight.get("cogs", []):
		if not in_tube(cog):
			continue
		cog["in_tube"] = int(cog["in_tube"]) - 1
		if int(cog["in_tube"]) <= 0:
			cog.erase("in_tube")
			ripe.append(int(cog.get("id", 0)))
	if ripe.is_empty():
		return
	var beat := _beat(boss, "ripe", RIPE_NAME, "The Cogs in the tubes are ripe!" if ripe.size() > 1 else "The Cog in the tube is ripe!", "ripens")
	beat["ripe"] = ripe
	beat["banner"] = "They can attack now!" if ripe.size() > 1 else "It can attack now!"
	beats.append(beat)


## Without him nothing keeps them fresh, so the tubes go back into the ground with what is in them.
static func _unplug(fight: Dictionary, beats: Array) -> void:
	var gone: Array[int] = []
	for cog: Dictionary in fight.get("cogs", []):
		if in_tube(cog):
			cog["hp"] = 0
			cog["unplugged"] = true
			gone.append(int(cog.get("id", 0)))
	if gone.is_empty():
		return
	for beat: Dictionary in beats:
		for cog: Dictionary in fight.get("cogs", []):
			if is_mastermind(cog) and int(beat.get("cog", 0)) == int(cog.get("id", 0)) and int(beat.get("cog_hp", 1)) <= 0:
				beat["unplug"] = gone
				return


# The storm

## Whether the lightning comes this round, so he does not use his own attack.
static func storms(cog: Dictionary) -> bool:
	return is_mastermind(cog) and bool(cog.get("storm", false)) and int(cog.get("count", 0)) == 1


static func lightning_damage(fight: Dictionary) -> int:
	return _SCALE.hit(mastermind(fight), LIGHTNING + EACH_TOON * clampi(_up(fight).size(), 1, 4))


## The Toons who did what he said they would, and those who did nothing.
static func predictable(fight: Dictionary, boss: Dictionary) -> Array:
	var picked: Dictionary = {}
	for pick: Dictionary in fight.get("choices", []):
		picked[int(pick.get("id", 0))] = int(pick.get("track", -1))
	var hit: Array = []
	for toon: Dictionary in _up(fight):
		var id := int(toon.get("id", 0))
		var track := int(picked.get(id, -1))
		# Under -1 is everything that is not a gag, like an SOS card.
		if track == -1 or (called(boss, id) >= 0 and track == called(boss, id)):
			hit.append(toon)
	return hit


## The lightning itself. street_fights.gd adds the Toons it hits.
static func lightning(boss: Dictionary) -> Dictionary:
	return _beat(boss, "lightning", STORM_NAME, "", "strikes")


static func blow_fuse(fight: Dictionary, boss: Dictionary) -> Dictionary:
	var before := int(boss["hp"])
	boss["hp"] = maxi(before - _SCALE.need(boss, FUSE + FUSE_EACH * (clampi(_up(fight).size(), 1, 4) - 1)), 1)
	var beat := _beat(boss, "short_out", FUSE_NAME, "Nobody did what he thought! %s blew a fuse!" % _name(boss), "fuses")
	beat["fuse"] = before - int(boss["hp"])
	beat["fuse_hp"] = int(boss["hp"])
	beat["then"] = _SCENES.any_line(boss, "puzzled")
	beat["banner"] = "You surprised him! He misses his turn!"
	return beat


# The words

## me is the Toon who reads it.
static func notice(fight: Dictionary, me: int) -> String:
	var boss := mastermind(fight)
	if boss.is_empty():
		return ""
	if storms(boss):
		if _held(boss):
			return "He can't think while he is lured!"
		var mine := called(boss, me)
		return "Don't use %s, and don't pass!" % TRACK_WORDS[mine] if mine >= 0 else "Don't pass, or you get zapped!"
	var tubes := 0
	var soon := 9
	for cog: Dictionary in fight.get("cogs", []):
		if in_tube(cog):
			tubes += 1
			soon = mini(soon, int(cog["in_tube"]))
	if tubes > 0:
		return "Hit the tube%s! Ripe %s!" % ["s" if tubes > 1 else "", "after this round" if soon == 1 else "in %d rounds" % soon]
	var knew := called(boss, me)
	if knew >= 0:
		return "He called your %s! Surprise him!" % TRACK_WORDS[knew]
	for row: Dictionary in boss.get("called", []):
		return "He called %s's %s!" % [row["name"], TRACK_WORDS[int(row["track"])]]
	return ""


static func notice_look(fight: Dictionary) -> Dictionary:
	if storms(mastermind(fight)):
		return {"kind": "brainstorm"}
	return {"kind": "harvest" if (fight.get("cogs", []) as Array).any(in_tube) else "called"}


## What he says as a round starts.
static func line(fight: Dictionary, cog: Dictionary) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	var what := "ready" if storms(cog) else ("waits" if (fight.get("cogs", []) as Array).any(in_tube) else "")
	if what == "":
		return ""
	var lines: Array = _SCENES.of(cog)[what]
	return String(lines[(int(fight.get("round", 1)) + int(cog.get("id", 0))) % lines.size()])
