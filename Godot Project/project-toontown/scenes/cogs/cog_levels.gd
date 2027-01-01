extends RefCounted
## How high each Cog can go, which Cogs turn up at a level, and how hard they hit there.
## Tiers 1 to 4 reach level 10 and tiers 5 to 8 reach level 20. The Toons' own Cog suits
## don't use any of this.

const LOW_TOP := 10
const HIGH_TOP := 20
const LOW_TIERS := 4
const TIERS := 8
## A Cog's usual levels are its tier and the four above it.
const USUAL := 4
## How often a Cog above its usual levels turns up where usual ones could.
const STRETCH := 0.2


static func top_level(type: int) -> int:
	return LOW_TOP if type <= LOW_TIERS else HIGH_TOP


static func fit(type: int, level: int) -> int:
	return clampi(level, type, top_level(type))


## The chance of each tier at this level, as {tier: chance}. The chances add up to 1.
static func odds(level: int, max_type: int = TIERS) -> Dictionary:
	var usual: Array[int] = []
	var stretched: Array[int] = []
	for type in range(1, clampi(max_type, 1, TIERS) + 1):
		if level < type:
			continue
		if level <= type + USUAL:
			usual.append(type)
		elif level <= top_level(type):
			stretched.append(type)
	var out := {}
	if usual.is_empty() and stretched.is_empty():
		out[clampi(max_type, 1, TIERS)] = 1.0
		return out
	var above := STRETCH
	if stretched.is_empty():
		above = 0.0
	elif usual.is_empty():
		above = 1.0
	for type in usual:
		out[type] = (1.0 - above) / float(usual.size())
	for type in stretched:
		out[type] = above / float(stretched.size())
	return out


static func pick_type(level: int, max_type: int = TIERS) -> int:
	var chances := odds(level, max_type)
	var roll := randf()
	var last := 1
	for type: int in chances:
		last = type
		roll -= float(chances[type])
		if roll < 0.0:
			break
	return last


## The tiers that may be the boss of a facility: everyone whose own limit reaches the level.
static func lead_types(level: int) -> Array[int]:
	var out: Array[int] = []
	for type in range(1, TIERS + 1):
		if type <= level and top_level(type) >= level:
			out.append(type)
	return out


static func pick_lead(level: int) -> int:
	return lead_types(level).pick_random()


## An attack's damage. The table has the Cog's first five levels, and offset 0 is the first.
## Outside them the attack changes by its own average step, and never gets weaker by growing.
static func hit(row: Array, offset: int, shrink: bool = true) -> int:
	if row.is_empty():
		return 0
	var last := row.size() - 1
	if offset >= 0 and offset <= last:
		return int(row[offset])
	var step := 0.0
	if last > 0:
		step = maxf(float(row[last]) - float(row[0]), 0.0) / float(last)
	if offset > last:
		return maxi(1, roundi(float(row[last]) + step * float(offset - last)))
	if not shrink:
		return int(row[0])
	return maxi(1, roundi(float(row[0]) + step * float(offset)))
