extends RefCounted
## The numbers for every Cog building and Field Office: floors, Cog levels, what more
## departments change, Field Office stars and Sprockets. The server and the players' games
## both read them here.

const MAX_DEPTS := 5
## How often a district's buildings have 1 to 5 floors, out of a hundred.
const FLOOR_SHARE: Array[int] = [14, 18, 25, 23, 20]
## The final floor's boss, by the building's difficulty (the takeover Cog's level minus one).
const _BOSS: Array[int] = [4, 5, 6, 7, 8, 9, 11, 13, 15]
const BOSS_TOP := 15
const FINAL_TOP := 14
const LOWER_TOP := 12

## Everything below is by the number of departments, starting with one.
const _MORE_COGS: Array[float] = [1.0, 1.15, 1.3, 1.45, 1.6]
const _LOWER_UP: Array[int] = [0, 0, 1, 1, 2]
const _FINAL_UP: Array[int] = [0, 1, 1, 2, 3]
const _AT_START: Array[int] = [1, 2, 3, 4, 4]
const _MORE_EXP: Array[float] = [1.0, 1.1, 1.2, 1.3, 1.4]
const _LEAST_FLOORS: Array[int] = [1, 1, 1, 2, 2]

const MAX_STARS := 5
## Shops with something of the street's standing where a Field Office's elevator would go.
const _NO_OFFICE := {"polar_place": [26], "tenor_terrace": [71], "walrus_way": [7], "pitchfork_place": [35], "barnyard_boulevard": [26], "pancake_pass": [1]}
## The rooms every Field Office minigame can have.
const LAYOUTS := 5
## The Field Office penthouse, by stars. The number of Cogs comes from the street building
## row in pool_row, and their levels from here.
const _STAR_COGS: Array[Vector2i] = [Vector2i(1, 3), Vector2i(3, 5), Vector2i(5, 7), Vector2i(8, 10), Vector2i(10, 13)]
const _STAR_BOSS: Array[int] = [4, 6, 8, 12, 15]
const _SMALL_HEAL: Array[int] = [1, 4, 8, 12, 16]
const _BIG_HEAL: Array[int] = [25, 53, 81, 109, 137]
const _MISSED: Array[int] = [0, 13, 25, 38, 50]
const _SOS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(2, 3)]
const _SPROCKETS: Array[int] = [2, 4, 7, 11, 16]
## The Cog on each department's Field Office, who leads its penthouse. "m" is Cashbot and
## "c" is Bossbot.
const MASCOTS := {"s": "ms", "m": "mb", "l": "le", "c": "tbc", "p": "tk"}
## The stars a playground's Field Offices can have.
const _HOOD_STARS := {
	2000: Vector2i(1, 2),
	1000: Vector2i(1, 3), 5000: Vector2i(1, 3),
	4000: Vector2i(2, 4),
	19000: Vector2i(3, 5), 3000: Vector2i(3, 5), 9000: Vector2i(3, 5), 7000: Vector2i(3, 5),
}

## The shared buildings each district always has. Every playground has one of each size in
## HOOD_SIZES, and each group of playgrounds has the sizes in its row.
const HOOD_SIZES: Array[int] = [2, 3]
const AREAS: Array[Dictionary] = [
	{"hoods": [2000, 1000, 5000], "sizes": [4, 5]},
	{"hoods": [4000, 19000], "sizes": [4]},
	{"hoods": [3000, 9000, 7000], "sizes": [4, 5]},
]


## False for the few shops that can only become ordinary Cog buildings.
static func office_fits(slug: String, block: int) -> bool:
	return not block in _NO_OFFICE.get(slug, [])


## How many departments a building has, from its row's "mix" ("" for just one).
static func departments(mix: String) -> int:
	return clampi(mix.length(), 1, MAX_DEPTS)


static func boss_level(difficulty: int, depts: int = 1) -> int:
	return mini(_BOSS[clampi(difficulty, 0, _BOSS.size() - 1)] + _FINAL_UP[_dept(depts)], BOSS_TOP)


## A Cog's level on a floor, from the level the building's own row rolled.
static func floor_level(rolled: int, depts: int, final_floor: bool) -> int:
	if final_floor:
		return mini(rolled + _FINAL_UP[_dept(depts)], FINAL_TOP)
	return mini(rolled + _LOWER_UP[_dept(depts)], LOWER_TOP)


static func more_cogs(depts: int) -> float:
	return _MORE_COGS[_dept(depts)]


static func least_at_start(depts: int) -> int:
	return _AT_START[_dept(depts)]


static func exp_scale(depts: int) -> float:
	return _MORE_EXP[_dept(depts)]


static func least_floors(depts: int) -> int:
	return _LEAST_FLOORS[_dept(depts)]


## The street building row whose number of Cogs a Field Office uses.
static func pool_row(stars: int) -> int:
	return _star(stars) * 2


static func star_cogs(stars: int) -> Vector2i:
	return _STAR_COGS[_star(stars)]


static func star_boss(stars: int) -> int:
	return _STAR_BOSS[_star(stars)]


## 0 for one star up to 1 for five. The maze's Cogs, Jokes and hits grow with it.
static func star_part(stars: int) -> float:
	return float(_star(stars)) / float(MAX_STARS - 1)


## How many Toons rode up to a Field Office. It is settled as the elevator leaves, so the minigame
## stays the same when somebody drops out. Everyone's game and the server's have to agree on it.
static func maze_team(run: Dictionary) -> int:
	return clampi(int(run.get("maze_team", (run.get("toons", []) as Array).size())), 1, 4)


## The Sellbot minigame should last about as long for any team. One or two Toons need one balloon
## for each Big Cog, and a Toon alone meets fewer small ones.
static func maze_big_hits(team: int) -> int:
	return 1 if team <= 2 else 2


static func maze_cogs(team: int) -> Array[int]:
	if team <= 1:
		return [4, 3, 4]
	return [4, 8, 10]


static func small_heal(stars: int) -> int:
	return _SMALL_HEAL[_star(stars)]


static func big_heal(stars: int) -> int:
	return _BIG_HEAL[_star(stars)]


static func missed_exit(stars: int) -> int:
	return _MISSED[_star(stars)]


## The fewest and most stars its SOS card can have.
static func sos_stars(stars: int) -> Vector2i:
	return _SOS[_star(stars)]


static func sprockets(stars: int) -> int:
	return _SPROCKETS[_star(stars)]


static func hood_of(zone: int) -> int:
	return zone - posmod(zone, 1000)


static func hood_stars(zone: int) -> Vector2i:
	return _HOOD_STARS.get(hood_of(zone), Vector2i(1, 2))


## The stars for an office taken by a Cog of this level, in this playground.
static func roll_stars(cog_level: int, zone: int) -> int:
	var span := hood_stars(zone)
	return randi_range(span.x, clampi(most_stars(cog_level), span.x, span.y))


static func most_stars(cog_level: int) -> int:
	if cog_level >= 9:
		return 5
	if cog_level >= 7:
		return 4
	if cog_level >= 5:
		return 3
	return 2


## What one of an office's stars is made of: 0 bronze for its first and second star, 1 silver
## for its third and fourth, 2 gold for its fifth.
static func star_metal(which: int) -> int:
	return clampi(which - 1, 0, MAX_STARS - 1) / 2


static func star_words(stars: int) -> String:
	return "%d-Star" % clampi(stars, 1, MAX_STARS)


static func depts_words(depts: int) -> String:
	return "1 department" if depts <= 1 else "%d departments" % mini(depts, MAX_DEPTS)


static func _dept(depts: int) -> int:
	return clampi(depts, 1, MAX_DEPTS) - 1


static func _star(stars: int) -> int:
	return clampi(stars, 1, MAX_STARS) - 1
