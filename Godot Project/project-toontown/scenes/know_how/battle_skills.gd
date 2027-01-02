extends RefCounted

## What the Know-How skills do in a battle, on the district that runs it. Every Toon's own game
## says which skills they have when it saves the Toon. They are read again at the start of each
## round, and sit on the Toon's row of the fight as "know". Counts Twice and Good Friends are not
## here, since only the player's own game knows about ToonTasks and SOS cards.

## The skills the district has to know about.
const TOLD: Array[String] = ["shake", "landing", "laugh", "waste", "company", "cheer", "rally"]
## What a Toon picks to call a Rally. It is not a gag, so they still get to use one.
const RALLY := -9
const RALLY_HIT := 10
const SHAKE_LAFF := 5
const CHEER_LAFF := 2
## The least Laff a Toon needs before the hit that Last Laugh stops.
const LAUGH_FROM := 15
const COMPANY_MORE := 0.1
## The highest level of gag that Waste Not brings back, counted from 0.
const _WASTE_TOP := 3


## Only the ones it knows, in case a game says something odd.
static func told(raw: Variant) -> Array:
	return (raw as Array).filter(func(id: Variant) -> bool: return id is String and TOLD.has(id)) if raw is Array else []


static func can(toon: Dictionary, id: String) -> bool:
	return (toon.get("know", []) as Array).has(id)


static func begin_round(fight: Dictionary) -> void:
	fight.erase("rally")
	var up: Array = (fight.get("toons", []) as Array).filter(_stands)
	for toon: Dictionary in fight.get("toons", []):
		var known := ToonNet.stored_skills(int(toon.get("id", 0)))
		if known.is_empty():
			toon.erase("know")
		else:
			toon["know"] = known
		if up.size() > 1:
			toon["company"] = true


static func _stands(toon: Dictionary) -> bool:
	return int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false))


## Once a battle for each Toon, and one in a round.
static func rally(fight: Dictionary, toon: Dictionary) -> bool:
	if fight.has("rally") or bool(toon.get("rallied", false)) or not can(toon, "rally"):
		return false
	toon["rallied"] = true
	fight["rally"] = int(toon.get("id", 0))
	return true


static func more_hit(fight: Dictionary) -> int:
	return RALLY_HIT if fight.has("rally") else 0


## The hit that would make a Toon sad leaves them with 1 Laff, and nothing else hurts them in
## that round. Gives back how much of the hit is left.
static func last_laugh(fight: Dictionary, toon: Dictionary, damage: int, row: Dictionary) -> int:
	var turn := int(fight.get("seq", 0))
	var hp := int(toon.get("hp", 0))
	if toon.has("laughed"):
		if int(toon["laughed"]) != turn or damage < hp:
			return damage
		row["laughed"] = true
		return 0
	if hp < LAUGH_FROM or damage < hp or not can(toon, "laugh"):
		return damage
	toon["laughed"] = turn
	row["laughed"] = true
	ToonNet.spend_skill(int(toon.get("id", 0)), "laugh")
	return hp - 1


## When a Toon defeats a Cog, everyone standing gets some Laff, on the beat where it goes down.
## Anyone whose gag of that track hit the same Cog helped to defeat it.
static func cheer_up(fight: Dictionary, beats: Array) -> void:
	var fans: Array = (fight.get("toons", []) as Array).filter(func(toon: Dictionary) -> bool: return can(toon, "cheer")).map(func(toon: Dictionary) -> int: return int(toon.get("id", 0)))
	if fans.is_empty():
		return
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) > 0 or int(cog.get("was", 0)) <= 0:
			continue
		var its: Array = beats.filter(func(beat: Dictionary) -> bool: return String(beat.get("kind", "")) in ["gag", "fire"] and int(beat.get("cog", 0)) == int(cog["id"]) and bool(beat.get("hit", false)))
		var downs: Array = its.filter(func(beat: Dictionary) -> bool: return int(beat.get("cog_hp", 1)) <= 0 and not bool(beat.get("revived", false)))
		if downs.is_empty():
			continue
		var down: Dictionary = downs[0]
		if not its.any(func(beat: Dictionary) -> bool: return int(beat.get("track", -1)) == int(down.get("track", -1)) and not beat.has("npc") and int(beat.get("toon", 0)) in fans):
			continue
		var gains := {}
		for toon: Dictionary in fight.get("toons", []):
			var gain := mini(CHEER_LAFF, int(toon.get("max_hp", 1)) - int(toon.get("hp", 0)))
			if _stands(toon) and gain > 0:
				toon["hp"] = int(toon["hp"]) + gain
				gains[str(int(toon.get("id", 0)))] = gain
		if not gains.is_empty():
			down["cheer"] = gains


static func note_gag(toon: Dictionary, track: int, level: int) -> void:
	if level < 0 or level > _WASTE_TOP or track > 6 or not can(toon, "waste"):
		return
	var used: Array = toon.get("used", [])
	used.append([track, level])
	toon["used"] = used.slice(-12)


## The battle is won. What each Toon gets back is in "won", and their own game adds the gag.
static func win(fight: Dictionary) -> void:
	var rows := {}
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) <= 0:
			continue
		var won := {}
		var gain := mini(SHAKE_LAFF, int(toon.get("max_hp", 1)) - int(toon["hp"]))
		if can(toon, "shake") and gain > 0:
			toon["hp"] = int(toon["hp"]) + gain
			won["laff"] = gain
		var used: Array = toon.get("used", [])
		if can(toon, "waste") and not used.is_empty():
			won["gag"] = used.pick_random()
			ToonNet.persist_gifts(ToonNet.avatar_of(int(toon["id"])), [[won["gag"][0], won["gag"][1], 1]])
		if not won.is_empty():
			rows[str(int(toon["id"]))] = won
	fight["won"] = rows


## How many of a gag Soft Landing keeps. The Level 7 gag is always lost.
static func landed(count: int, level: int) -> int:
	return ceili(count * 0.5) if level < ToonLoadout.LEVEL_COUNT - 1 else 0
