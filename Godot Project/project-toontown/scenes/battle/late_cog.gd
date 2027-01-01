extends RefCounted

## A Cog that walks into a battle where no other Cog is left. The round only starts once it is
## in its place: until then nobody can pick a gag, and the clock stands still.
##
## A Cog row keeps "away", how far it still has to walk, when it came in from the street. Cogs
## from an elevator use the fight's own "march_left".
##
## With another Cog to fight, the Toons can attack before it is here. It then sits that round
## out and keeps walking, marked "late". See DistributedBattleBaseAI's joiningSuits.

## A Cog farther away than this is put in its place at once. See street_fight.gd.
const FARTHEST := 24.0
## BattleBase.suitSpeed, the same as in street_fight.gd.
const SPEED := 4.8


## True while the only Cog in the battle is still on its way.
static func waiting(fight: Dictionary) -> bool:
	if String(fight.get("state", "")) != "input":
		return false
	var only: Dictionary = {}
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) <= 0:
			continue
		if not only.is_empty():
			return false
		only = cog
	if only.is_empty() or bool(only.get("lured", false)):
		return false
	return on_its_way(fight, only)


static func on_its_way(fight: Dictionary, cog: Dictionary) -> bool:
	if float(cog.get("away", 0.0)) > 0.0:
		return true
	return float(fight.get("march_left", 0.0)) > 0.0 and int(cog.get("id", 0)) in (fight.get("joining", []) as Array)


## True when a Cog that is in its place already is left to fight.
static func someone_there(fight: Dictionary) -> bool:
	return (fight.get("cogs", []) as Array).any(func(cog: Dictionary) -> bool:
		return int(cog.get("hp", 0)) > 0 and not on_its_way(fight, cog))


## Nothing can be aimed at a Cog that is still walking up, as long as there is another one.
static func out_of_reach(fight: Dictionary, cog: Dictionary) -> bool:
	return on_its_way(fight, cog) and someone_there(fight)


## Takes the Cogs that are not here yet out of the battle while a round is worked out.
static func set_apart(fight: Dictionary) -> Array:
	var late: Array = []
	var here: Array = []
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) > 0 and on_its_way(fight, cog):
			cog["late"] = true
			late.append(cog)
		else:
			here.append(cog)
	if not late.is_empty():
		fight["cogs"] = here
	return late


## The Cogs from the street walk while the Toons pick their gags, and on through the attacks
## they came too late for. True when one of them has just arrived.
static func walk(fight: Dictionary, step: float) -> bool:
	var arrived := false
	for cog: Dictionary in fight.get("cogs", []):
		if not cog.has("away"):
			continue
		cog["away"] = float(cog["away"]) - step
		if float(cog["away"]) <= 0.0:
			cog.erase("away")
			arrived = true
	return arrived
