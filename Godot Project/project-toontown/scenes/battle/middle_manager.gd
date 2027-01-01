extends RefCounted

## The Branch Manager's two moves. The server runs the rules on the fight's own Cog rows, the
## way cold_snap.gd does, so everyone sees the same numbers.
##
## The note: every other round he sticks a yellow note on one of his helpers. While that helper
## stands, half of the damage meant for him goes to the helper, who is left with 1 health at the
## least. Beating the helper or luring it takes the note off. When nobody stands beside him, he
## takes a quarter more damage.
##
## The tree: at half health he calls one more helper. From then on every third round a tree falls
## on every Toon, and he sends his golden saw to it the round before. Enough damage to him in the
## round it falls makes the saw drop, and then he doesn't attack at all. While he is lured or
## frozen the saw waits for him.
##
## A helper with the note has "memo" (true). His own row keeps "gap" (rounds until the next
## note), "cutting" (true from half health on), "count" (rounds until the tree falls, and 1 is
## this round) and "cuts" (how many trees there have been, which picks the side they stand on).

const _OUTFITS := preload("res://scenes/cogs/cog_outfits.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _SCALE := preload("res://scenes/buildings/boss_scale.gd")
const PASSED_ON := 0.5
const MORE := 1.25
const GAP := 2
const EVERY := 3
const FIRST := 2
## What it takes to make the saw drop, for one Toon and for each friend.
const NEED := 30
const NEED_EACH := 25
## What the tree does, and more for each Toon under it.
const TREE := 16
const EACH_TOON := 2
## The names that come up at the top of the screen, like those of his other attacks.
const NOTE_NAME := "You Do It!"
const CUTS_NAME := "Budget Cuts!"
const SAW_NAME := "Making Some Cuts..."
const TIMBER_NAME := "Timber!"
const DROP_NAME := "Trial Cut!"
const NOTE_SECONDS := 4.0
const CUTS_SECONDS := 4.4
const SAW_SECONDS := 4.4
const TIMBER_SECONDS := 5.6
const DROP_SECONDS := 5.0
const STUCK_AT := 1.9
const CALLED_AT := 1.8
const SAWS_AT := 2.0
const FALLS_AT := 1.5
const LANDS_AT := 2.7
const DROPS_AT := 1.3
const KINDS: Array[String] = ["memo", "cuts", "saw", "timber", "trial_cut"]
const NOTE := Color(0.98, 0.8, 0.16)
const SAW := Color(0.86, 0.45, 0.12)
const EASY := Color(0.35, 0.75, 0.3)
## What strike() says about a gag that lands on him.
const BARE := 0
const SHARED := 1
const ALONE := 2


static func is_manager(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) == _OUTFITS.MANAGER


static func manager(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if is_manager(cog) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


# The note

## The helper who has the note now.
static func holder(fight: Dictionary) -> Dictionary:
	for cog: Dictionary in fight.get("cogs", []):
		if bool(cog.get("memo", false)) and int(cog.get("hp", 0)) > 0:
			return cog
	return {}


static func beside(fight: Dictionary) -> int:
	var others := 0
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) > 0 and not is_manager(cog):
			others += 1
	return others


## A gag lands on this Cog. It has to be asked before the damage is taken off.
static func strike(fight: Dictionary, cog: Dictionary, track: int) -> int:
	if not is_manager(cog) or track < 1:
		return BARE
	if not holder(fight).is_empty():
		return SHARED
	return ALONE if beside(fight) == 0 else BARE


static func cut(struck: int, damage: int) -> int:
	if damage <= 0 or struck == BARE:
		return damage
	return maxi(ceili(float(damage) * (PASSED_ON if struck == SHARED else MORE)), 1)


## Writes on a gag's beat what became of the note, and gives the helper its half of the damage.
static func mark(fight: Dictionary, beat: Dictionary, cog: Dictionary, struck: int) -> void:
	if bool(cog.get("memo", false)) and (int(cog.get("hp", 0)) <= 0 or bool(cog.get("lured", false))):
		cog.erase("memo")
		beat["memo_off"] = int(cog.get("id", 0))
		beat["banner"] = "The note came off!"
	if struck == ALONE:
		beat["no_help"] = true
	elif struck == SHARED:
		var helper := holder(fight)
		var damage := int(beat.get("damage", 0))
		if helper.is_empty() or damage <= 0:
			return
		var before := int(helper["hp"])
		helper["hp"] = maxi(before - damage, 1)
		beat["passed_on"] = true
		beat["share"] = {"cog": int(helper.get("id", 0)), "hp": int(helper["hp"]), "damage": before - int(helper["hp"])}


# His turn

static func _held(boss: Dictionary) -> bool:
	return bool(boss.get("lured", false)) or int(boss.get("frozen", 0)) > 0


## Whether the tree comes down this round, so he does not use his own attack.
static func fells(cog: Dictionary) -> bool:
	return is_manager(cog) and bool(cog.get("cutting", false)) and int(cog.get("count", 0)) == 1


static func _standing(fight: Dictionary) -> int:
	var up := 0
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			up += 1
	return up


static func need(fight: Dictionary) -> int:
	return _SCALE.need(manager(fight), NEED + NEED_EACH * (clampi(_standing(fight), 1, 4) - 1))


static func tree_damage(fight: Dictionary) -> int:
	return _SCALE.hit(manager(fight), TREE + EACH_TOON * clampi(_standing(fight), 1, 4))


## "was" is the health he started this round with.
static func drops_it(fight: Dictionary, boss: Dictionary) -> bool:
	return int(boss.get("was", boss["hp"])) - int(boss["hp"]) >= need(fight)


static func end_round(fight: Dictionary, beats: Array) -> void:
	var boss := manager(fight)
	if boss.is_empty():
		for cog: Dictionary in fight.get("cogs", []):
			cog.erase("memo")
		return
	if _standing(fight) == 0:
		return
	boss["gap"] = maxi(int(boss.get("gap", 0)) - 1, 0)
	var held := _held(boss)
	if not bool(boss.get("cutting", false)):
		if not held and int(boss["hp"]) * 2 <= int(boss.get("max_hp", 1)):
			boss["cutting"] = true
			boss["count"] = FIRST + 1
			boss["cuts"] = 0
			var cuts := _beat(boss, "cuts", CUTS_NAME, "%s is making budget cuts!" % _name(boss), "cuts")
			cuts["banner"] = "Now he can cut down trees!"
			beats.append(cuts)
			return
	else:
		var count := int(boss.get("count", EVERY))
		# The saw waits while he can't give it any orders.
		if held and count <= 2:
			return
		count = EVERY if count <= 1 else count - 1
		boss["count"] = count
		if count == 1:
			boss["cuts"] = int(boss.get("cuts", 0)) + 1
			var saw := _beat(boss, "saw", SAW_NAME, "%s sent his saw to a tree!" % _name(boss), "saws")
			saw["cuts"] = int(boss["cuts"])
			saw["banner"] = "The tree falls next round!"
			beats.append(saw)
			return
	if not held and int(boss["gap"]) == 0:
		_pass_on(fight, boss, beats)


static func _pass_on(fight: Dictionary, boss: Dictionary, beats: Array) -> void:
	if not holder(fight).is_empty():
		return
	var open: Array[Dictionary] = []
	for cog: Dictionary in fight.get("cogs", []):
		if int(cog.get("hp", 0)) > 0 and not is_manager(cog) and not bool(cog.get("lured", false)):
			open.append(cog)
	if open.is_empty():
		return
	var picked: Dictionary = open.pick_random()
	picked["memo"] = true
	boss["gap"] = GAP
	var beat := _beat(boss, "memo", NOTE_NAME, "%s left it all to the %s!" % [_name(boss), picked.get("name", "Cog")], "notes")
	beat["on"] = int(picked.get("id", 0))
	beat["banner"] = "That Cog takes half of his damage!"
	beats.append(beat)


static func _name(boss: Dictionary) -> String:
	return String(boss.get("name", "The Branch Manager"))


static func _beat(boss: Dictionary, kind: String, move: String, text: String, said: String) -> Dictionary:
	return {
		"text": text, "attack": move, "kind": kind, "cog": int(boss.get("id", 0)), "toon": 0,
		"hit": true, "damage": 0, "said": _SCENES.any_line(boss, said),
	}


## The tree itself. street_fights.gd adds the Toons it hits.
static func fell(boss: Dictionary) -> Dictionary:
	var beat := _beat(boss, "timber", TIMBER_NAME, "", "timbers")
	beat["cuts"] = int(boss.get("cuts", 1))
	return beat


static func drop(boss: Dictionary) -> Dictionary:
	var beat := _beat(boss, "trial_cut", DROP_NAME, "%s lost his saw, and the tree stays up!" % _name(boss), "drops")
	beat["cuts"] = int(boss.get("cuts", 1))
	beat["banner"] = "The saw fell! He misses his turn!"
	return beat


## The helper who waits for the budget cuts. It comes once there is room, and stays home for good
## when he is beaten before that.
static func waits(cog: Dictionary) -> bool:
	return bool(cog.get("in_timber", false))


static func comes(fight: Dictionary) -> bool:
	return bool(manager(fight).get("cutting", false))


static func send_home(fight: Dictionary) -> void:
	var reserves: Array = fight.get("reserves", [])
	if not reserves.any(func(cog: Dictionary) -> bool: return waits(cog)) or not manager(fight).is_empty():
		return
	if reserves.any(func(cog: Dictionary) -> bool: return is_manager(cog)):
		return
	reserves.assign(reserves.filter(func(cog: Dictionary) -> bool: return not waits(cog)))


# The words

static func notice(fight: Dictionary) -> String:
	var boss := manager(fight)
	if boss.is_empty():
		return ""
	if fells(boss):
		if _held(boss):
			return "Lured! The saw is waiting for him!"
		return "Do %d damage to him, or the tree hits everyone for %d!" % [need(fight), tree_damage(fight)]
	var helper := holder(fight)
	if not helper.is_empty():
		return "Beat or lure the %s to take the note off!" % helper.get("name", "Cog")
	return "Nobody can help him! He takes extra damage!" if beside(fight) == 0 else ""


static func notice_look(fight: Dictionary) -> Dictionary:
	if fells(manager(fight)):
		return {"kind": "timber"}
	return {"kind": "memo" if not holder(fight).is_empty() else "no_help"}


## What he says as a round starts.
static func line(fight: Dictionary, cog: Dictionary) -> String:
	if int(cog.get("hp", 0)) <= 0 or _held(cog):
		return ""
	var what := "ready" if fells(cog) else ("alone" if beside(fight) == 0 else "")
	if what == "":
		return ""
	var lines: Array = _SCENES.of(cog)[what]
	return String(lines[(int(fight.get("round", 1)) + int(cog.get("id", 0))) % lines.size()])
