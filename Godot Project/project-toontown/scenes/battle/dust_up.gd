extends RefCounted

## The Clean Sweep's moves. The server runs the rules on the fight itself, the way under_pressure.gd
## does, so everyone sees the same numbers.
##
## Dust Up: every Cog that is beaten leaves a pile of dust on the floor. While he is the only Cog
## there he makes one himself at the end of every round. There are never more than four.
##
## Swept Together: with three piles he sweeps them into a new gray Cog on his turn. It has half the
## health of an ordinary one, leaves no dust, and doesn't count for gag experience or ToonTasks.
##
## Clean Sweep: when four Cogs are standing there already, he sweeps all of it at the Toons.
##
## Sound blows every pile away, and two or more of them make him sneeze, so he misses his turn.
## Every Squirt gag that lands washes one pile away.
##
## Spring Cleaning: at half health he opens the vacuum and two more piles fall out. From then on
## two piles are enough for him.
##
## The fight keeps "dust" (how many piles there are) and "sweeping" (a new Cog is on its way). His
## own row keeps "spring" (true from half health on), and for this round only "sneezes" and "swept".
## A beat with "dust" says how many piles there are after it.

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const MOST := 4
const NEEDS := 3
const NEEDS_SPRING := 2
## How many piles are still there when he comes in.
const AT_FIRST := 2
const SPRING_PILES := 2
## This many in his mustache make him sneeze.
const TICKLES := 2
const _SOUND := 3
const _MAX_COGS := 4
## What a broom full of dust does.
const SWEEP := 25
## The names that come up at the top of the screen, like those of his other attacks.
const DUST_NAME := "Dust Up!"
const SWEPT_NAME := "Swept Together!"
const CLEAN_NAME := "Clean Sweep!"
const SPRING_NAME := "Spring Cleaning!"
const ACHOO_NAME := "Achoo!"
const DUST_SECONDS := 2.8
const SWEPT_SECONDS := 4.4
const CLEAN_SECONDS := 5.2
const SPRING_SECONDS := 6.4
const ACHOO_SECONDS := 5.0
const DUSTS_AT := 1.1
const SWEEPS_AT := 1.9
const CLEANS_AT := 2.1
const SPRINGS_AT := 3.1
const SNEEZES_AT := 2.0
## How long a new Cog takes to get up out of the heap.
const RISE_SECONDS := 4.2
const KINDS: Array[String] = ["dust_up", "swept_up", "clean_sweep", "spring_clean", "achoo"]
const DUST := Color(0.62, 0.55, 0.49)
const ALARM := Color(0.94, 0.35, 0.16)
const FRESH := Color(0.35, 0.7, 0.95)


static func is_sweep(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.SWEEP


static func sweeper(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_sweep(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


## One of the Cogs he made out of dust.
static func is_dusty(cog: Dictionary) -> bool:
	return String(cog.get("outfit", "")) == _OUTFITS.DUSTY


static func piles(fight: Dictionary) -> int:
	return int(fight.get("dust", 0))


static func needs(boss: Dictionary) -> int:
	return NEEDS_SPRING if bool(boss.get("spring", false)) else NEEDS


## Whether this is his room, also before he is in it.
static func on(fight: Dictionary) -> bool:
	if fight.has("dust") or not sweeper(fight).is_empty():
		return true
	return (fight.get("reserves", []) as Array).any(func(cog: Dictionary) -> bool: return is_sweep(cog))


# The gags

## One gag has done all it does. beats.back() is the last thing the Toons see of it.
static func gag(fight: Dictionary, track: int, beats: Array) -> void:
	var before := piles(fight)
	if before <= 0 or beats.is_empty() or not track in [_SOUND, ToonLoadout.SQUIRT]:
		return
	var beat: Dictionary = beats.back()
	if track == ToonLoadout.SQUIRT:
		fight["dust"] = before - 1
		beat["dust"] = before - 1
		beat["dust_gone"] = "washed"
		return
	fight["dust"] = 0
	beat["dust"] = 0
	beat["dust_gone"] = "blown"
	var boss := sweeper(fight)
	if before >= TICKLES and not boss.is_empty():
		boss["sneezes"] = true


## Whether a gag on these Cogs earns any experience.
static func earns(hit: Array) -> bool:
	return hit.is_empty() or hit.any(func(cog: Dictionary) -> bool: return not is_dusty(cog))


# His turn

static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


static func _up(rows: Array) -> int:
	var up := 0
	for row: Dictionary in rows:
		if int(row.get("hp", 0)) > 0 and not bool(row.get("running", false)):
			up += 1
	return up


static func sneezes(cog: Dictionary) -> bool:
	return is_sweep(cog) and bool(cog.get("sneezes", false))


static func achoo(boss: Dictionary) -> Dictionary:
	var beat := _beat(boss, "achoo", ACHOO_NAME, "%s sneezed! He misses his turn." % _name(boss), "sneezes")
	beat["banner"] = "Dust in his mustache! He misses his turn!"
	return beat


## Whether he uses his broom this round, and not one of his own attacks.
static func sweeps(fight: Dictionary, cog: Dictionary) -> bool:
	return is_sweep(cog) and piles(fight) >= needs(cog)


## Whether there is a place in the line for one more.
static func has_room(fight: Dictionary) -> bool:
	return _up(fight.get("cogs", [])) < _MAX_COGS and (fight.get("reserves", []) as Array).any(func(cog: Dictionary) -> bool: return waits(cog))


static func sweep_up(fight: Dictionary, boss: Dictionary) -> Dictionary:
	boss["swept"] = true
	fight["dust"] = 0
	fight["sweeping"] = 1
	var beat := _beat(boss, "swept_up", SWEPT_NAME, "%s swept the dust into a heap. Something in it moved!" % _name(boss), "sweeps")
	beat["dust"] = 0
	return beat


static func sweep_damage(fight: Dictionary) -> int:
	return _SCALE.hit(sweeper(fight), SWEEP)


## The sweep itself. street_fights.gd adds the Toons it hits.
static func sweep_out(fight: Dictionary, boss: Dictionary) -> Dictionary:
	boss["swept"] = true
	fight["dust"] = 0
	var beat := _beat(boss, "clean_sweep", CLEAN_NAME, "", "cleans")
	beat["dust"] = 0
	return beat


static func end_round(fight: Dictionary, beats: Array) -> void:
	if not on(fight):
		return
	var boss := sweeper(fight)
	var busy := bool(boss.get("sneezes", false)) or bool(boss.get("swept", false))
	boss.erase("sneezes")
	boss.erase("swept")
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) <= 0 and not is_sweep(cog) and not is_dusty(cog):
			fight["dust"] = mini(piles(fight) + 1, MOST)
	if boss.is_empty() or _up(fight.get("toons", [])) == 0 or _held(boss):
		return
	if not bool(boss.get("spring", false)) and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)):
		boss["spring"] = true
		fight["dust"] = mini(piles(fight) + SPRING_PILES, MOST)
		var spring := _beat(boss, "spring_clean", SPRING_NAME, "%s opened up his vacuum!" % _name(boss), "springs")
		spring["banner"] = "Now %d piles are enough for a new Cog!" % NEEDS_SPRING
		spring["dust"] = piles(fight)
		beats.append(spring)
		return
	if busy or _up(fight.get("cogs", [])) > 1 or piles(fight) >= MOST:
		return
	fight["dust"] = piles(fight) + 1
	var more := _beat(boss, "dust_up", DUST_NAME, "%s shook out his dustpan." % _name(boss), "dusts")
	more["dust"] = piles(fight)
	if piles(fight) >= needs(boss):
		more["banner"] = "That's enough dust for a new Cog!"
	beats.append(more)


static func _name(boss: Dictionary) -> String:
	return String(boss.get("name", "The Clean Sweep"))


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


# The Cogs he sweeps together

## They wait in the heap. The rest of them never come once he is beaten.
static func waits(cog: Dictionary) -> bool:
	return bool(cog.get("in_dust", false))


## Only the next one in line, and only after he has swept.
static func comes(fight: Dictionary) -> bool:
	if int(fight.get("sweeping", 0)) <= 0 or sweeper(fight).is_empty():
		return false
	fight.erase("sweeping")
	return true


static func send_home(fight: Dictionary) -> void:
	var reserves: Array = fight.get("reserves", [])
	if not reserves.any(func(cog: Dictionary) -> bool: return waits(cog)) or not sweeper(fight).is_empty():
		return
	if reserves.any(func(cog: Dictionary) -> bool: return is_sweep(cog)):
		return
	reserves.assign(reserves.filter(func(cog: Dictionary) -> bool: return not waits(cog)))


## He comes in, and has had somebody go over the floor first.
static func arrives(fight: Dictionary, joining: Array) -> void:
	if joining.any(func(cog: Dictionary) -> bool: return is_sweep(cog)):
		fight["dust"] = mini(piles(fight), AT_FIRST)


## Turns an ordinary row into one of them.
static func make_dusty(row: Dictionary) -> void:
	row["in_dust"] = true
	row["outfit"] = _OUTFITS.DUSTY
	row["name"] = "Dusty " + String(row["name"])
	row["titled"] = false
	row["more_hp"] = -floori(Cog.hp_for_level(int(row["level"])) / 2.0)


# The words

static func notice(fight: Dictionary) -> String:
	var boss := sweeper(fight)
	if boss.is_empty():
		return ""
	var dust := piles(fight)
	if dust >= needs(boss):
		if _up(fight.get("cogs", [])) >= _MAX_COGS:
			return "Use Sound now, or he sweeps all that dust at everyone for %d!" % sweep_damage(fight)
		return "Use Sound or Squirt now, or he sweeps the dust into a new Cog!"
	if dust >= TICKLES:
		return "Dust: %d of %d piles. Blow it in his face with Sound!" % [dust, needs(boss)]
	if dust == 1:
		return "Dust: 1 of %d piles. Squirt washes it away!" % needs(boss)
	return "The floor is clean. Every beaten Cog leaves a pile of dust!"


static func notice_look(fight: Dictionary) -> Dictionary:
	return {"kind": "swept_up" if piles(fight) >= needs(sweeper(fight)) else "dust_up"}


## What he says as a round starts.
static func line(fight: Dictionary, cog: Dictionary) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	var round_number := int(fight.get("round", 1))
	var ready := sweeps(fight, cog)
	if not ready and round_number % 2 == 0:
		return ""
	var lines: Array = _SCENES.of(cog)["ready" if ready else "waits"]
	return String(lines[(round_number + int(cog.get("id", 0))) % lines.size()])
