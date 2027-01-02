extends RefCounted

## How strong a taskline mini-boss is when somebody fights him for a Bounty. Without one he is
## always the boss of the story, and nothing in here does anything.
##
## The group's step is the average of everyone in the lift, and at most two above the lowest.
## The boss and his Cogs go up as many levels as that step is ahead of the playground he
## belongs to. What he does and what it takes to stop it goes up with him: his own row has
## "need_up" for the damage the Toons have to do, and "hit_up" for the damage he does.

const _PLACES := preload("res://scenes/buildings/boss_places.gd")
## Steps are the ones of ToonTasks.step(): 0 is Toontown Central, 7 is Funny Farm and 8 is after
## the story.
const LAST_STEP := 8
const MOST_AHEAD := 2
## How strong a boss would be on each step. Only the difference between two steps counts.
const _STRENGTH: Array[int] = [5, 6, 7, 8, 10, 11, 12, 13, 15]
const TOP_LEVEL := 15
## His health for one to four Toons, as a share of what it is for one.
const _HEALTH: Array[float] = [1.0, 1.6, 2.2, 2.8]
## How many levels lower the other Cogs are for a small group.
const _EASIER: Array[int] = [2, 1, 0, 0]
## The Critic sends so many Cogs that three or four Toons get his one level lower too.
const _CRITIC_EASIER: Array[int] = [2, 1, 1, 1]
## The step of the playground each boss belongs to. The way up to The Wet Blanket opens after Funny
## Farm.
const HOME: Dictionary = {
	_PLACES.GROUNDBREAKER: 2, _PLACES.METRONOME: 3, _PLACES.CRITIC: 3, _PLACES.AUDITOR: 4,
	_PLACES.LAWBOT: 5, _PLACES.MANAGER: 6, _PLACES.MASTERMIND: 7,
	_PLACES.BLANKET: 7, _PLACES.PRESSURE: 8, _PLACES.SWEEP: 8, _PLACES.LOCKOUT: 8,
}


## toons are the rows of a visit. A Toon whose game said nothing counts as being on his own step.
static func group_step(place: String, toons: Array) -> int:
	if toons.is_empty():
		return int(HOME.get(place, 0))
	var total := 0
	var lowest := LAST_STEP
	for toon: Dictionary in toons:
		var step := clampi(int(toon.get("step", HOME.get(place, 0))), 0, LAST_STEP)
		total += step
		lowest = mini(lowest, step)
	return mini(roundi(float(total) / float(toons.size())), lowest + MOST_AHEAD)


static func has_bounty(toons: Array) -> bool:
	return toons.any(func(toon: Dictionary) -> bool: return bool(toon.get("bounty", false)))


static func level_for(place: String, toons: Array) -> int:
	var story := int(((_PLACES.of(place) as Dictionary)["boss"] as Dictionary)["level"])
	var ahead := _STRENGTH[group_step(place, toons)] - _STRENGTH[int(HOME[place])]
	return clampi(story + ahead, story, TOP_LEVEL)


## Everything about the fight these Toons get, or nothing at all when it is the one of the story.
static func of(place: String, toons: Array) -> Dictionary:
	if not HOME.has(place) or not has_bounty(toons):
		return {}
	var boss: Dictionary = _PLACES.of(place)["boss"]
	var more: Vector2i = boss.get("more_hp", Vector2i.ZERO)
	var party := clampi(toons.size(), 1, _HEALTH.size())
	var story := int(boss["level"])
	var level := level_for(place, toons)
	var easier := _CRITIC_EASIER if place == _PLACES.CRITIC else _EASIER
	# The Critic goes easy on a Toon who is alone. That is not what a group's share is taken from.
	var extra := more.x if party == 1 else maxi(more.x, 0)
	var health := roundi(float(Cog.hp_for_level(level) + extra) * _HEALTH[party - 1])
	var usual := Cog.hp_for_level(story) + more.x + more.y * (party - 1)
	return {
		"level": level,
		"more_hp": health - Cog.hp_for_level(level),
		"crew_up": level - story - easier[party - 1],
		"need_up": float(health) / float(maxi(usual, 1)),
		# The square root is about how fast the other attacks grow with a Cog's level.
		"hit_up": sqrt(float(Cog.hp_for_level(level)) / float(Cog.hp_for_level(story))),
	}


## Puts it on the boss's own row.
static func put_on(row: Dictionary, scale: Dictionary) -> void:
	for key: String in ["more_hp", "need_up", "hit_up", "crew_up"]:
		if scale.has(key):
			row[key] = scale[key]


## The damage one of his own moves does.
static func hit(boss: Dictionary, damage: int) -> int:
	return maxi(roundi(float(damage) * float(boss["hit_up"])), 1) if boss.has("hit_up") else damage


## The damage it takes to stop one.
static func need(boss: Dictionary, damage: int) -> int:
	return maxi(roundi(float(damage) * float(boss["need_up"])), 1) if boss.has("need_up") else damage


## The level the Toons in the waiting room will fight at, or 0 while it still depends on who of
## them gets into the lift.
static func sure_level(place: String, toons: Array) -> int:
	var found := 0
	for pick: int in range(1, 1 << toons.size()):
		var riders: Array = []
		for index: int in toons.size():
			if pick & (1 << index):
				riders.append(toons[index])
		if not has_bounty(riders):
			continue
		var level := level_for(place, riders)
		if found != 0 and level != found:
			return 0
		found = level
	return found
