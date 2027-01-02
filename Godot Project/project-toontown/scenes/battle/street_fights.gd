extends Node

## DistributedBattleAI for a street. The district server owns the round:
## who joined, which gag each toon picked, and whether it hit. Clients only
## show that. A battle holds four toons and four cogs. The face-off plays
## before choosing. The clock is BBbattleInputTimeout, not a delay before the fight.

const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _HENCHMEN := preload("res://scenes/cogs/henchmen.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const _MINI := preload("res://scenes/battle/mini_boss.gd")
const _LATE := preload("res://scenes/battle/late_cog.gd")
const _JOIN := preload("res://scenes/battle/join_walk.gd")
const _SCENES := preload("res://scenes/battle/boss_scenes.gd")
const _GROUND := preload("res://scenes/battle/groundwork.gd")
const _BEAT := preload("res://scenes/battle/keep_beat.gd")
const _CROWD := preload("res://scenes/battle/tough_crowd.gd")
const _NIGHT := preload("res://scenes/battle/night_audit.gd")
const _SNAP := preload("res://scenes/battle/cold_snap.gd")
const _MANAGE := preload("res://scenes/battle/middle_manager.gd")
const _THINK := preload("res://scenes/battle/think_tank.gd")
const _WET := preload("res://scenes/battle/wet_blanket.gd")
const _HEAT := preload("res://scenes/battle/under_pressure.gd")
const _DUST := preload("res://scenes/battle/dust_up.gd")
const _LOCK := preload("res://scenes/battle/lockdown.gd")
const _SPOT := preload("res://scenes/battle/spotlight.gd")
const _BOSS_PLACES := preload("res://scenes/buildings/boss_places.gd")
const _REWARDS := preload("res://scenes/cog_hq/boss_rewards.gd")
const _KNOW := preload("res://scenes/know_how/battle_skills.gd")
## The cards that are not a gag. NPC_RESTOCK_GAGS, NPC_TOONS_HIT and NPC_COGS_MISS.
const _RESTOCK := 7
const _TOONS_HIT := 8
const _COGS_MISS := 9
const _RESTOCK_WORD: PackedStringArray = ["Heal", "Trap", "Lure", "Sound", "Throw", "Squirt", "Drop"]
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _SUMMARY := preload("res://scenes/battle/run_summary.gd")
const _TELL := preload("res://scenes/battle/phase_tell.gd")
const _ODDS := preload("res://scenes/quests/taskline/street_odds.gd")
const _COG_LEVELS := preload("res://scenes/cogs/cog_levels.gd")
## The top Cog of each department. The boss of a facility never hits softer than this one would.
const _TOP_COGS: Dictionary = {"s": "mh", "m": "rb", "l": "bw", "c": "tbc", "p": "cl"}
const _BUILDING := preload("res://scenes/buildings/building_rules.gd")
const _SOURCES := preload("res://scenes/quests/boost_sources.gd")
## The most Cogs a ToonTask can bring to one battle, and how high their level goes.
const _MOST_SENT := 16
const _TOP_SENT := 12
## A mini-boss in Hard Mode has this much more health, and hits this much harder.
const _HARD_HEALTH := 1.5
const _HARD_HITS := 1.3
## Gags used in that fight teach this much more.
const HARD_CREDIT := 1.5
const INPUT_TIME := 20.0
const REWARD_TIME := 120.0
## BattleBase.FLOOR_REWARD_TIMEOUT. A cleared floor dances, then the elevator.
const FLOOR_REWARD_TIME := 4.0
const FACEOFF_TAUNT_T := 3.5
const SUIT_SPEED := 4.8
## BattleBase.toonSpeed. createAdjustInterval runs the remaining toons at this.
const TOON_SPEED := 8.0
const MAX_TOONS := 4
const MAX_COGS := 4
const NEAR_COG := 15.0
## BattleCalculatorAI. Track experience, earlier hits, and the lure's duration.
const _EXP_BONUS: Array[int] = [0, 10, 20, 30, 40, 50, 60]
const _PREV_BONUS: Array[int] = [0, 20, 40, 60]
## BattleCalculatorAI.DamageBonuses. Two or more hits from one track add 20 percent.
const _COMBO_BONUS: Array[int] = [0, 20, 20, 20]
const _LURE_ROUNDS: Array[int] = [2, 2, 3, 3, 4, 4, 15]
const _MAX_TOON_ACC := 95
## SuitBattleGlobals.SuitAttributes def, indexed by the cog's relative level.
const _SUIT_DEF := {
	"ac": [15, 20, 25, 30, 35],
	"b": [5, 10, 15, 20, 25],
	"bc": [15, 20, 25, 30, 35],
	"bf": [2, 5, 10, 12, 15],
	"bs": [20, 25, 30, 35, 40],
	"bw": [35, 40, 45, 50, 55],
	"cc": [2, 5, 10, 12, 15],
	"cr": [30, 35, 40, 45, 50],
	"ds": [20, 25, 30, 35, 40],
	"dt": [10, 15, 20, 25, 30],
	"f": [2, 5, 10, 12, 15],
	"gh": [15, 20, 25, 30, 35],
	"hh": [25, 30, 35, 40, 45],
	"le": [30, 35, 40, 45, 50],
	"lr": [10, 15, 20, 25, 30],
	"ls": [30, 35, 40, 45, 50],
	"m": [30, 35, 40, 45, 50],
	"mb": [25, 30, 35, 40, 45],
	"mh": [35, 40, 45, 50, 55],
	"mm": [15, 20, 25, 30, 35],
	"ms": [20, 25, 30, 35, 40],
	"nc": [20, 25, 30, 35, 40],
	"nd": [10, 15, 20, 25, 30],
	"p": [5, 10, 15, 20, 25],
	"pp": [5, 10, 15, 20, 25],
	"rb": [35, 40, 45, 50, 55],
	"sc": [2, 5, 10, 12, 15],
	"sd": [25, 30, 35, 40, 45],
	"tbc": [35, 40, 45, 50, 55],
	"tf": [25, 30, 35, 40, 45],
	"tm": [5, 10, 15, 20, 25],
	"tw": [10, 15, 20, 25, 30],
	"ym": [10, 15, 20, 25, 30],
	"rd": [2, 5, 10, 12, 15],
	"td": [5, 10, 15, 20, 25],
	"bt": [15, 20, 25, 30, 35],
	"te": [20, 25, 30, 35, 40],
	"ts": [25, 30, 35, 40, 45],
	"tk": [30, 35, 40, 45, 50],
	"cl": [35, 40, 45, 50, 55],
	"mt": [35, 40, 45, 50, 55],
}
# BattleBase.suitPoints / toonPoints. X is across the line, Y is toward the cogs.
const _SUIT_POINTS: Array = [
	[Vector2(0.0, 5.0)],
	[Vector2(2.0, 5.3), Vector2(-2.0, 5.3)],
	[Vector2(4.0, 5.2), Vector2(0.0, 6.0), Vector2(-4.0, 5.2)],
	[Vector2(6.0, 4.4), Vector2(2.0, 6.3), Vector2(-2.0, 6.3), Vector2(-6.0, 4.4)],
]
const _TOON_POINTS: Array = [
	[Vector2(0.0, -6.0)],
	[Vector2(1.5, -6.5), Vector2(-1.5, -6.5)],
	[Vector2(3.0, -6.75), Vector2(0.0, -7.0), Vector2(-3.0, -6.75)],
	[Vector2(4.5, -7.0), Vector2(1.5, -7.5), Vector2(-1.5, -7.5), Vector2(-4.5, -7.0)],
]
## BattleBase.suitPoints / toonPoints headings, for every battle, on top of the way the battle
## faces. They are mirrored here, because _place puts the first one on the left and the original
## puts it on the right. Everyone turns in toward the middle.
const _SUIT_HEAD: Array = [
	[181.0],
	[190.0, 170.0],
	[190.0, 181.0, 170.0],
	[200.0, 190.0, 170.0, 160.0],
]
const _TOON_HEAD: Array = [
	[0.0],
	[-5.0, 5.0],
	[-5.0, 0.0, 5.0],
	[-10.0, -5.0, 5.0, 10.0],
]

var _fights: Array = []
## Gag experience from the floors already cleared, paid out on the top floor. See _bank_key.
var _floor_bank: Dictionary = {}
## What the Critic's show keeps back from the players, by fight: the Cogs of the six acts, and
## the gags each Toon walked in with.
var _backstage: Dictionary = {}
var _next := 1
## Street name to its map, for streets that are not open on this computer.
var _maps: Dictionary = {}
var _dirty: Dictionary = {}
var _publish_wait := 0.0
var _taunts: Dictionary = {}
var _attack_lines: Dictionary = {}
var _attack_tables: Dictionary = {}


func _ready() -> void:
	_load_taunts()
	var text := FileAccess.get_file_as_string("res://assets/cogs/attack_tables.json")
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_attack_tables = parsed


func _load_taunts() -> void:
	var text := FileAccess.get_file_as_string("res://assets/battle/faceoff_taunts.json")
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_taunts = parsed
	parsed = JSON.parse_string(FileAccess.get_file_as_string("res://assets/battle/attack_lines.json"))
	if parsed is Dictionary:
		_attack_lines = parsed


func _process(delta: float) -> void:
	if not ToonNet.is_authority():
		return
	for fight in _fights:
		_tick(fight as Dictionary, delta)
	var gone: Array = []
	for fight in _fights:
		var row: Dictionary = fight
		if String(row.get("state", "")) == "gone":
			_dirty["%d:%s" % [int(row.get("district", 0)), String(row.get("slug", ""))]] = true
			gone.append(fight)
	for fight in gone:
		_fights.erase(fight)
		_backstage.erase(int((fight as Dictionary)["id"]))
	_publish_wait -= delta
	if _dirty.is_empty() or _publish_wait > 0.0:
		return
	_publish_wait = 0.4
	for key in _dirty.keys():
		_publish_key(String(key))
	_dirty.clear()


## How high a Cog that flies in or away may be to still be met. Toons only reach the last bit of
## this, but what they see is a moment behind.
const _MEET_HIGH := 14.0


func open_fight(district: int, slug: String, cog_id: int, peer: int, toon_name: String, hp: int, max_hp: int) -> void:
	if not ToonNet.is_authority() or cog_id == 0 or peer < 0 or hp <= 0:
		return
	var existing := _fight_with(district, slug, peer, cog_id)
	if not existing.is_empty():
		_sign_up(existing, peer, toon_name, hp, max_hp)
		return
	var cog := _find_cog(district, slug, cog_id)
	if cog.is_empty() or not int(cog.get("phase", -1)) in [0, 1, 2, 3] or float(cog.get("above", 0.0)) > _MEET_HIGH:
		return
	if int(cog["phase"]) != 1:
		get_parent().call("stop_cog", district, slug, cog_id, cog["pos"])
		cog["phase"] = 1
	var fight := {
		"id": _next,
		"district": district,
		"slug": slug,
		"state": "faceoff",
		"left": FACEOFF_TAUNT_T,
		"seq": 1,
		"round": 1,
		"toons": [],
		"cogs": [],
		"choices": [],
		"beats": [],
		"origin": [0.0, 0.0, 0.0],
		"yaw": 180.0,
	}
	var cog_pos := _point(cog.get("pos", []))
	var yaw := _opening_yaw(cog_pos)
	var origin := cog_pos
	var suits := _street_suits(slug)
	var placed := false
	if suits != null:
		var spot: Dictionary = suits.battle_spot(cog_pos)
		if not spot.is_empty():
			origin = spot["at"] as Vector3
			placed = true
			var zone := String(spot.get("zone", ""))
			fight["zone"] = zone
			fight["bonus"] = preload("res://scenes/streets/street_props.gd").bonus_for(slug, zone)
	if not placed:
		var forward := _battle_forward(yaw)
		origin = cog_pos - forward * 5.0
	else:
		var flat := Vector2(cog_pos.x - origin.x, cog_pos.z - origin.z)
		if flat.length() > 0.75:
			yaw = rad_to_deg(atan2(-flat.x, -flat.y))
	# The spot can be up on a hill the Cog was still climbing.
	if not placed or absf(origin.y - cog_pos.y) <= 1.0 or _facility_slug(slug):
		origin.y = cog_pos.y
	if placed and _shares_spot(district, slug, origin, cog, peer, toon_name, hp, max_hp):
		return
	fight["origin"] = [origin.x, origin.y, origin.z]
	fight["yaw"] = yaw
	_next += 1
	_fights.append(fight)
	_add_cog(fight, cog)
	# On a street the others nearby walk in by themselves, see walk_into_battle.
	for extra in _nearby(district, slug, _point(cog.get("pos", [])), cog_id) if _facility_slug(slug) else []:
		if (fight["cogs"] as Array).size() >= MAX_COGS:
			break
		if randi_range(0, 1) == 0 and _flat(_point(extra.get("pos", [])), _point(cog.get("pos", []))) > 8.0:
			continue
		_add_cog(fight, extra)
	_add_toon(fight, peer, toon_name, hp, max_hp)
	_place(fight)
	_begin_faceoff(fight)


## BattleManagerAI.newBattle: a street spot holds one battle. A Cog met there joins it
## when there is room, and so does the Toon. True when the spot was already taken.
func _shares_spot(district: int, slug: String, origin: Vector3, cog: Dictionary, peer: int, toon_name: String, hp: int, max_hp: int) -> bool:
	for item: Variant in _fights:
		var other: Dictionary = item
		var state := String(other.get("state", ""))
		if int(other.get("district", -1)) != district or String(other.get("slug", "")) != slug or state in ["gone", ""]:
			continue
		if int(other.get("building", 0)) != 0 or _flat(_point(other.get("origin", [])), origin) > BATTLE_CELL:
			continue
		# A Toon who can not join is only walking by, and brings nobody into it.
		if state in ["faceoff", "input", "movie"] and _JOIN.is_open(other):
			if (other["cogs"] as Array).size() + (other.get("coming", []) as Array).size() < MAX_COGS and not bool(other.get("closed", false)):
				_queue_up(other, cog)
				_mark(other)
		_sign_up(other, peer, toon_name, hp, max_hp)
		return true
	return false


## DistributedBattleBaseAI.signupToon. A Toon who bumps into a battle is one of its four at
## once, and runs round to a place behind the line. See join_walk.gd.
func _sign_up(fight: Dictionary, peer: int, toon_name: String, hp: int, max_hp: int) -> void:
	if not _JOIN.is_open(fight) or ToonNet.stored_laff(peer).x == 0 or not _of_this_boss(fight, peer):
		return
	for other: Dictionary in _fights:
		if String(other.get("state", "")) != "gone" and (not _toon(other, peer).is_empty() or not _JOIN.row_of(other, peer).is_empty()):
			return
	var origin := _point(fight.get("origin", []))
	var start := origin
	var card := ToonNet.latest("toon:%d" % peer)
	if card.has("x"):
		start = Vector3(float(card["x"]), float(card["y"]), float(card["z"]))
	var forward := _battle_forward(float(fight.get("yaw", 180.0)))
	if start.distance_to(origin) > 30.0 or not card.has("x"):
		# Nobody has heard where this Toon is yet.
		start = origin - forward * 10.0
	if not fight.has("joiners"):
		fight["joiners"] = []
	var joiners: Array = fight["joiners"]
	var place := 0
	while joiners.any(func(row: Dictionary) -> bool: return int(row["place"]) == place):
		place += 1
	var plan := _JOIN.plan(origin, forward, Vector3.UP.cross(forward).normalized(), start, place)
	joiners.append({
		"id": peer, "name": toon_name, "hp": hp, "max_hp": max_hp, "place": place, "at": ToonNet.now(),
		"from": [start.x, start.y, start.z], "path": plan["path"], "h": float(fight.get("yaw", 180.0)) + float(plan["h"]),
		"walk": float(plan["walk"]), "walked": 0.0,
	})
	_mark(fight)


## BossCog.hasLocalToon. A boss's battles only take the Toons who came to fight that boss.
func _of_this_boss(fight: Dictionary, peer: int) -> bool:
	var slug := String(fight.get("slug", ""))
	if not slug.begins_with("boss_"):
		return true
	var trips := get_node_or_null("../FacilityTrips")
	return slug.contains(":") and trips != null and String(trips.call("_standing", peer)).get_slice(":", 1) == slug.get_slice(":", 1)


## __joinToon and __makeAvPending: the Toons on their way round the battle. While gags are
## picked, whoever has arrived is brought into the line right away.
func _age_joiners(fight: Dictionary, delta: float) -> void:
	var joiners: Array = fight.get("joiners", [])
	if joiners.is_empty():
		return
	if ToonNet.networked():
		var gone := joiners.filter(func(row: Dictionary) -> bool: return int(row["id"]) != multiplayer.get_unique_id() and not int(row["id"]) in multiplayer.get_peers())
		for row: Dictionary in gone:
			joiners.erase(row)
			_mark(fight)
	for row: Dictionary in joiners:
		if float(row["walked"]) < float(row["walk"]):
			row["walked"] = float(row["walked"]) + delta
			if float(row["walked"]) >= float(row["walk"]):
				_mark(fight)
	if String(fight.get("state", "")) == "input" and float(fight.get("adjust", 0.0)) <= 0.0:
		_bring_in(fight)


## makeSuitJoin. A Cog from the street walks round the battle to a place behind the line, and
## queues up there. It is part of nothing until it stands in the line itself.
func _queue_up(fight: Dictionary, cog: Dictionary) -> void:
	if not fight.has("coming"):
		fight["coming"] = []
	var coming: Array = fight["coming"]
	var forward := _battle_forward(float(fight.get("yaw", 180.0)))
	var start := _point(cog.get("pos", []))
	var plan := _JOIN.clear_plan(_point(fight.get("origin", [])), forward, Vector3.UP.cross(forward).normalized(), start, coming)
	cog["place"] = int(plan["place"])
	cog["start"] = [start.x, start.y, start.z]
	cog["path"] = plan["path"]
	cog["walk"] = float(plan["walk"])
	# It stands still until this is over 0.
	cog["walked"] = -float(plan["wait"])
	coming.append(cog)


## makeSuitPending, and then __adjust: while gags are picked, every Cog that waits behind the
## line steps into it. One that comes during the attacks waits there until they are over.
func _age_coming(fight: Dictionary, delta: float) -> void:
	var coming: Array = fight.get("coming", [])
	if coming.is_empty():
		return
	for row: Dictionary in coming:
		row["walked"] = minf(float(row["walked"]) + delta, float(row["walk"]))
	if String(fight.get("state", "")) != "input" or float(fight.get("adjust", 0.0)) > 0.0:
		return
	var ready := coming.filter(func(row: Dictionary) -> bool: return float(row["walked"]) >= float(row["walk"]))
	for row: Dictionary in ready:
		coming.erase(row)
		_step_in(fight, row)
	if not ready.is_empty():
		_mark(fight)


## Where a Cog in the queue is by now.
func _queue_spot(row: Dictionary) -> Array:
	var at := _JOIN.along(_point(row["start"]), row["path"], maxf(float(row["walked"]), 0.0) * _JOIN.COG_SPEED)[0]
	return [at.x, at.y, at.z]


## __adjustDone. Everyone moves over for the ones who are waiting. The clock stops for that,
## and starts again for them all when they stand in their places. Gags already picked stay picked.
func _bring_in(fight: Dictionary) -> void:
	var joiners: Array = fight.get("joiners", [])
	var ready := joiners.filter(func(row: Dictionary) -> bool: return float(row["walked"]) >= float(row["walk"]))
	if ready.is_empty():
		return
	for row: Dictionary in ready:
		joiners.erase(row)
		var member := _add_toon(fight, int(row["id"]), String(row["name"]), int(row["hp"]), int(row["max_hp"]), (row["path"] as Array).back())
		if not member.is_empty():
			member["new"] = true
	_lineup(fight)
	_mark(fight)


## A Toon who walks up to a battle in a facility. Its Cogs may not be on the floor's own list,
## like a second group or one that was just beaten. True when there is such a battle.
func join_fight(district: int, slug: String, cog_id: int, peer: int, toon_name: String, hp: int, max_hp: int) -> bool:
	if not ToonNet.is_authority() or cog_id == 0 or peer < 0 or hp <= 0:
		return false
	var fight := _fight_with(district, slug, peer, cog_id)
	if fight.is_empty():
		return false
	_sign_up(fight, peer, toon_name, hp, max_hp)
	return true


## The next battle is a mini-boss's in Hard Mode. building_runs.gd says so just before it opens one.
var tough_next := false


## A cog-building floor. The cogs are not on the street; the run already picked them.
## extra goes on the fight as it is: "departments" in the building, and a Field Office's "office_stars".
func open_roster(district: int, slug: String, cogs: Array, reserves: Array, riders: Array, origin: Vector3, yaw: float, building: int, out: Variant = null, final_floor: bool = false, floor_index: int = 0, boss_round: int = 0, spawn: Variant = null, boss_line: String = "", extra: Dictionary = {}) -> int:
	if not ToonNet.is_authority() or cogs.is_empty() or riders.is_empty():
		return 0
	var exit_at: Array = [origin.x, origin.y, origin.z]
	if out is Array:
		exit_at = out
	var fight := {
		"id": _next,
		"district": district,
		"slug": slug,
		"building": building,
		"final_floor": final_floor,
		"state": "faceoff",
		"left": FACEOFF_TAUNT_T,
		"seq": 1,
		"round": 1,
		"toons": [],
		"cogs": [],
		"reserves": reserves,
		"joining": [],
		"choices": [],
		"beats": [],
		"origin": [origin.x, origin.y, origin.z],
		"out": exit_at,
		"yaw": yaw,
		"floor": floor_index,
	}
	for key: String in ["departments", "office_stars"]:
		if extra.has(key):
			fight[key] = int(extra[key])
	if tough_next:
		fight["tough"] = true
		tough_next = false
	if boss_line != "":
		fight["boss_line"] = boss_line
	if boss_round > 0:
		# ToontownBattleGlobals.getBossBattleCreditMultiplier.
		fight["boss_round"] = boss_round
	if slug.begins_with("boss_crd") or slug.begins_with("boss_cfo") or slug.begins_with("boss_cj"):
		# The C.R.D.'s Cogs walk out of the glass tubes, as the Lab Warden's do.
		fight["wave"] = true
	if spawn is Vector3:
		fight["spawn"] = [spawn.x, spawn.y, spawn.z]
	if reserves.any(func(cog: Variant) -> bool: return cog is Dictionary and (cog as Dictionary).has("wave")):
		fight["in_turn"] = true
	_next += 1
	_fights.append(fight)
	if reserves.any(func(cog: Variant) -> bool: return cog is Dictionary and (cog as Dictionary).has("seat")):
		_set_backstage(fight)
	var bank_key := _bank_key(fight)
	if building != 0 and floor_index <= 0:
		_floor_bank.erase(bank_key)
	if building != 0 and _floor_bank.has(bank_key):
		fight["carried"] = (_floor_bank[bank_key] as Dictionary).duplicate(true)
	for cog in cogs:
		if cog is Dictionary:
			_add_cog(fight, cog)
	var seat_at := 0
	for rider in riders:
		if not (rider is Dictionary):
			continue
		var toon: Dictionary = rider
		var peer := int(toon.get("id", -1))
		_add_toon(fight, peer, String(toon.get("name", "Toon")), int(toon.get("hp", 1)), int(toon.get("max_hp", 1)))
		var member := _toon(fight, peer)
		if not member.is_empty():
			member["seat"] = int(toon.get("seat", seat_at))
		seat_at += 1
	if _backstage.has(int(fight["id"])):
		_CROWD.open(fight)
	_start_facts(fight)
	_place(fight)
	_begin_faceoff(fight)
	return int(fight.get("id", 0))


## A factory battle cell. The cogs are already chosen; they are not street suits.
func open_group(district: int, slug: String, cogs: Array, peer: int, toon_name: String, hp: int, max_hp: int, origin: Vector3, yaw: float, mint_id: int = 0, facility: Dictionary = {}, waiting: Array = []) -> void:
	if not ToonNet.is_authority() or cogs.is_empty() or peer < 0 or hp <= 0:
		return
	var lead := 0
	if cogs[0] is Dictionary:
		lead = int((cogs[0] as Dictionary).get("id", 0))
	var existing := _fight_with(district, slug, peer, lead)
	if not existing.is_empty():
		_sign_up(existing, peer, toon_name, hp, max_hp)
		return
	var fight := {
		"id": _next,
		"district": district,
		"slug": slug,
		"state": "faceoff",
		"left": FACEOFF_TAUNT_T,
		"seq": 1,
		"round": 1,
		"toons": [],
		"cogs": [],
		"choices": [],
		"beats": [],
		"origin": [origin.x, origin.y, origin.z],
		"yaw": yaw,
	}
	if mint_id != 0:
		fight["mint"] = mint_id
	if _factory_slug(slug):
		# How hard this Factory is. The gag credit goes up with it.
		var board := get_node_or_null("../FactoryBoard")
		fight["factory_kind"] = int(board.call("kind_at", slug)) if board != null else 0
	if not facility.is_empty():
		fight["facility"] = facility
	if not waiting.is_empty():
		# The Test Chamber's second set of helpers.
		fight["reserves"] = waiting
		fight["wave"] = true
	_next += 1
	_fights.append(fight)
	# LevelSuitPlannerAI.requestBattle: the Cog that was met starts the battle, and the others of
	# its group walk round to queue up behind it while it talks.
	var queues := _facility_slug(slug) and waiting.is_empty()
	var behind: Array[Dictionary] = []
	var starts: Array[Vector3] = []
	for cog in cogs:
		if cog is Dictionary:
			if queues and not (fight["cogs"] as Array).is_empty():
				behind.append(cog)
				starts.append(_point(cog.get("pos", [])))
			else:
				_add_cog(fight, cog)
	if not behind.is_empty():
		var forward := _battle_forward(yaw)
		for index: int in _JOIN.clear_order(origin, forward, Vector3.UP.cross(forward).normalized(), starts):
			_queue_up(fight, behind[index])
	_add_toon(fight, peer, toon_name, hp, max_hp)
	_start_facts(fight)
	_place(fight)
	_begin_faceoff(fight)


## What a Bounty may ask about a fight with a mini-boss, kept here so every Toon in it is told
## the same: the rounds so far, whether a Toon went sad, the gag tracks that were used, the SOS
## cards and Unites, and the track that beat the boss. That is -1 when it was not a Toon's gag.
## "toons" is the most Toons there were at one time. No other fight has these.
func _start_facts(fight: Dictionary) -> void:
	if fight.has("boss_round") or String(fight["slug"]).begins_with("boss_"):
		return
	if ((fight["cogs"] as Array) + (fight.get("reserves", []) as Array) + (fight.get("coming", []) as Array)).any(_is_mini_boss):
		fight["facts"] = {"rounds": 0, "sad": false, "tracks": [], "sos": 0, "unites": 0, "finish": -1, "toons": (fight["toons"] as Array).size()}


static func _is_mini_boss(cog: Dictionary) -> bool:
	return bool(cog.get("boss", false)) and String(cog.get("outfit", "")) != ""


func facts_of(fight_id: int) -> Dictionary:
	return _by_id(fight_id).get("facts", {})


## Somebody spoke a Unite phrase. It counts for the battle they are in, until it is won.
func note_unite(peer: int) -> void:
	for fight: Dictionary in _fights:
		if fight.has("facts") and not String(fight["state"]) in ["reward", "gone"] and not _toon(fight, peer).is_empty():
			fight["facts"]["unites"] = int(fight["facts"]["unites"]) + 1
			_mark(fight)
			return


## Ends a fight early, the way a finished one ends. Boss rounds call this
## when a skip moves past a cog battle, so the toons are let go instead of
## staying held in a battle nothing runs anymore.
## A ToonTask sent these Cogs: a guard, a thief with a name, an ambush at a shop door, or
## waves of them. They are not on the street before the battle, so the street planner never
## hears of them. Each one says which wave it is in, and the first wave starts the battle.
func open_task(district: int, slug: String, peer: int, sent: Dictionary) -> void:
	if not ToonNet.is_authority() or not StreetSuits.STREETS.has(slug) or not sent.get("cogs") is Array:
		return
	var origin := _point(sent.get("origin", []))
	if not origin.is_finite():
		return
	var toon_name := String(sent.get("name", "Toon"))
	var hp := int(sent.get("hp", 0))
	var max_hp := int(sent.get("max", hp))
	for item: Variant in _fights:
		var other: Dictionary = item
		if int(other["district"]) != district or String(other["slug"]) != slug or String(other["state"]) == "gone":
			continue
		if not _toon(other, peer).is_empty() or not _JOIN.row_of(other, peer).is_empty():
			return
		# There is only room for one battle here, so this Toon helps with that one first.
		if _flat(_point(other.get("origin", [])), origin) < BATTLE_CELL:
			if hp > 0 and String(other["state"]) != "reward":
				open_group(district, slug, [{"id": _first_id(other)}], peer, toon_name, hp, max_hp, origin, 0.0)
			return
	var first: Array = []
	var later: Array = []
	for item: Variant in (sent["cogs"] as Array).slice(0, _MOST_SENT):
		if not (item is Dictionary):
			continue
		var cog := _task_cog(item)
		if cog.is_empty():
			continue
		if int(cog["wave"]) <= 0 and first.size() < MAX_COGS:
			first.append(cog)
		else:
			cog["wave"] = maxi(int(cog["wave"]), 1)
			later.append(cog)
	if first.is_empty():
		return
	var before := _fights.size()
	open_group(district, slug, first, peer, toon_name, hp, max_hp, origin, float(sent.get("yaw", 180.0)))
	if _fights.size() == before:
		return
	var fight: Dictionary = _fights.back()
	fight["task"] = {"key": String(sent.get("key", "")).left(24), "spot": int(sent.get("spot", 0))}
	if bool(sent.get("ambush", false)):
		fight["closed"] = true
	if not later.is_empty():
		fight["waves"] = true
		fight["reserves"] = later
	_mark(fight)


## Some ToonTasks want a battle against two Cogs. When nobody else walked in, one more comes.
## mixed asks for one from another department, for a battle against two of them, and want says
## which department has to be one of the two.
func send_second(peer: int, fight_id: int, mixed := false, want := "") -> void:
	var fight := _by_id(fight_id)
	if not ToonNet.is_authority() or fight.is_empty() or _toon(fight, peer).is_empty() or fight.has("waves") or fight.has("task") or bool(fight.get("closed", false)):
		return
	if not StreetSuits.STREETS.has(String(fight["slug"])) or int(fight.get("building", 0)) != 0 or String(fight["state"]) != "input":
		return
	var cogs: Array = fight["cogs"]
	if cogs.is_empty() or (cogs.size() != 1 and not mixed):
		return
	var here: Dictionary = cogs[0]
	var code := String(here["code"])
	if mixed:
		var there := ""
		for item: Variant in cogs:
			if not there.contains(String((item as Dictionary)["dept"])):
				there += String((item as Dictionary)["dept"])
		if there.length() > 1 and (want == "" or there.contains(want)):
			return
		if want != "" and not there.contains(want):
			code = String(_ODDS.cog_at(want, clampi(int(here["level"]) - 1, 1, 6)).get("code", ""))
		else:
			code = _other_code(String(fight["slug"]), String(here["dept"]), int(here["level"]))
	var cog := _task_cog({"code": code, "level": int(here["level"]), "at": fight["origin"]})
	if cog.is_empty():
		return
	fight["waves"] = true
	fight["reserves"] = [cog]


## A Cog of the same level from the next most common department on this street.
func _other_code(slug: String, dept: String, level: int) -> String:
	var zone := int(StreetSuits.ZONE_SLUG.find_key(slug))
	var best := ""
	for other: String in ["c", "l", "m", "s"]:
		if other != dept and (best == "" or _ODDS.share(zone, other) > _ODDS.share(zone, best)):
			best = other
	return String(_ODDS.cog_at(best, clampi(level - 1, 1, 6)).get("code", ""))


func _first_id(fight: Dictionary) -> int:
	var cogs: Array = fight.get("cogs", [])
	return 0 if cogs.is_empty() else int((cogs[0] as Dictionary).get("id", 0))


## The game asks for a Cog by its code. Everything else about it comes from the catalog.
func _task_cog(asked: Dictionary) -> Dictionary:
	for item: Variant in CogCatalog.data().get("cogs", []):
		var row: Dictionary = item
		if String(row["code"]) != String(asked.get("code", "")):
			continue
		var called := String(asked.get("called", "")).strip_edges().left(32)
		return {
			"id": ToonNet.next_id(), "code": row["code"], "dept": row["dept"], "body": row["body"], "height": row["height"],
			"name": called if called != "" else String(row["name"]), "level": clampi(int(asked.get("level", 1)), 1, _TOP_SENT),
			"pos": _array_point(asked.get("at", [])), "wave": int(asked.get("wave", 0)), "made": true,
		}
	return {}


func end_fight(fight_id: int) -> void:
	var fight := _by_id(fight_id)
	if fight.is_empty() or String(fight.get("state", "")) == "gone":
		return
	_close_fight(fight)


func state_of(fight_id: int) -> String:
	var fight := _by_id(fight_id)
	if fight.is_empty():
		return "gone"
	return String(fight.get("state", "gone"))


## SetHP. The round keeps its own laff, and that copy is what the meter shows.
func set_laff(peer: int, hp: int, max_hp: int) -> void:
	if not ToonNet.is_authority() or peer < 0:
		return
	var maximum := maxi(max_hp, 1)
	var current := clampi(hp, 0, maximum)
	for item in _fights:
		var fight: Dictionary = item
		if String(fight.get("state", "")) == "gone":
			continue
		var toon := _toon(fight, peer)
		if toon.is_empty():
			continue
		toon["hp"] = current
		toon["max_hp"] = maximum
		toon["was"] = current
		# The attacks being shown were worked out with the old Laff.
		for beat: Dictionary in fight.get("beats", []):
			if beat.has("toon_hp") and int(beat.get("toon_id", 0)) == peer:
				beat["toon_hp"] = current
		_persist_one(toon)
		_mark(fight)


## A Toon in a battle was helped by something outside it. The round being shown is already
## worked out, so the Laff goes on top of what is left at its end. True when they are in one.
func gain_laff(peer: int, amount: int, max_hp: int) -> bool:
	var found := false
	for fight: Dictionary in _fights:
		if String(fight.get("state", "")) == "gone":
			continue
		var toon := _toon(fight, peer)
		if toon.is_empty():
			continue
		found = true
		var maximum := maxi(max_hp, int(toon.get("max_hp", 1)))
		toon["max_hp"] = maximum
		# Whoever this round sends home is still going.
		if int(toon.get("hp", 0)) > 0:
			toon["hp"] = clampi(int(toon["hp"]) + amount, 0, maximum)
			toon["was"] = clampi(int(toon.get("was", toon["hp"])) + amount, 0, maximum)
			for beat: Dictionary in fight.get("beats", []):
				if beat.has("toon_hp") and int(beat.get("toon_id", 0)) == peer and int(beat["toon_hp"]) > 0:
					beat["toon_hp"] = clampi(int(beat["toon_hp"]) + amount, 0, maximum)
		_persist_one(toon)
		_mark(fight)
	return found


func toon_hp(fight_id: int, peer: int) -> int:
	var fight := _by_id(fight_id)
	for item in fight.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("id", 0)) == peer:
			return int((item as Dictionary).get("hp", 0))
	return -1


func _cog_v2(cog: Dictionary) -> bool:
	return bool(cog.get("had_revives", false)) or int(cog.get("revives", 0)) > 0


func _pays_promotion(slug: String) -> bool:
	if _facility_slug(slug):
		return false
	if slug.begins_with("boss_"):
		return false
	return true


func _publish_merits(fight: Dictionary) -> void:
	var pile: Array = []
	var found: Variant = fight.get("merits", [])
	if found is Array:
		pile = (found as Array).duplicate()
	fight["merit_pay"] = pile
	fight["merits"] = []


## A Cog HQ building pays from "spoils", by its own rules, when the card comes up.
func _facility_slug(slug: String) -> bool:
	return _factory_slug(slug) or _TRIPS.is_slug(slug)


func _factory_slug(slug: String) -> bool:
	return slug == "sellbot_factory" or slug.begins_with("sellbot_factory:")


## DistributedBattleBaseAI.isRunable. Street WaitForInput is the only runable state.
func can_run(fight: Dictionary) -> bool:
	if fight.is_empty() or int(fight.get("building", 0)) != 0:
		return false
	if String(fight.get("state", "")) != "input":
		return false
	var slug := String(fight.get("slug", ""))
	if _facility_slug(slug):
		return false
	if slug.begins_with("boss_"):
		return false
	return true


## How many other Toons are in the line. The ones still on their way there, and the ones only
## walking by, can not be healed.
static func others(fight: Dictionary, peer: int) -> int:
	var count := 0
	for body: Dictionary in fight.get("toons", []):
		if int(body.get("id", 0)) != peer and _in_line(body):
			count += 1
	return count


## BattleBase.activeToons.
static func _in_line(body: Dictionary) -> bool:
	return int(body.get("hp", 0)) > 0 and not bool(body.get("running", false)) and not bool(body.get("new", false))


func choose(fight_id: int, peer: int, track: int, level: int, target: int, the_exp: int, locked := true) -> void:
	if not ToonNet.is_authority():
		return
	var fight := _by_id(fight_id)
	if fight.is_empty() or String(fight.get("state", "")) != "input":
		return
	var toon := _toon(fight, peer)
	if toon.is_empty() or int(toon.get("hp", 0)) <= 0 or bool(toon.get("running", false)):
		return
	# toonRequestRun. The toon leaves during input. It is not a gag for this round.
	if track == -2:
		if not can_run(fight):
			return
		_begin_run(fight, peer)
		return
	if track == _KNOW.RALLY:
		if _KNOW.rally(fight, toon):
			_mark(fight)
		return
	if _LATE.waiting(fight):
		_mark_redo(fight, peer)
		_mark(fight)
		return
	var existing := _choice_for(fight, peer)
	if existing >= 0:
		var prior: Dictionary = (fight["choices"] as Array)[existing]
		if bool(prior.get("locked", false)):
			return
		(fight["choices"] as Array).remove_at(existing)
	if track >= 0 and (track == _MINI.denied(fight) or _LOCK.locked(fight, track)):
		_mark_redo(fight, peer)
		_mark(fight)
		return
	# TownBattle.checkHealTrapLure. There is nobody to use a Toon-Up on.
	if track == ToonLoadout.TOON_UP and others(fight, peer) == 0:
		_mark_redo(fight, peer)
		_mark(fight)
		return
	var marked := _toon(fight, target)
	if target >= 0 and not marked.is_empty() and (bool(marked.get("running", false)) or bool(marked.get("new", false))):
		_mark_redo(fight, peer)
		_mark(fight)
		return
	# npcAttacks. One SOS Toon can not answer two calls in the same round.
	if track == -4 and locked and _sos_taken(fight, peer, level):
		_mark_redo(fight, peer)
		_mark(fight)
		return
	var known := ToonNet.stored_exp(peer, track)
	if known >= 0:
		the_exp = known
	var pick := {
		"id": peer,
		"track": track,
		"level": level,
		"target": target,
		"exp": clampi(the_exp, 0, 10500),
		"organic": track >= 0 and track <= 6 and level >= 0 and ToonNet.stored_organic(peer, track) >= level,
		"locked": locked,
	}
	if track == _LAB.TRACK:
		if level < 0 or level >= _LAB.COUNT:
			pick["track"] = -1
			pick["level"] = -1
	elif track == ToonLoadout.CALL_FRIEND:
		if level <= 0:
			pick["track"] = -1
			pick["level"] = -1
	elif track == -4 or track == -5 or track == -6:
		if track == -5:
			pick["level"] = -1
		elif track == -4:
			if _REWARDS.sos_by_id(level).is_empty():
				pick["track"] = -1
				pick["level"] = -1
		elif level < 0 or level > 90:
			pick["track"] = -1
			pick["level"] = -1
	elif track < -2 or track > 6 or level < -1 or level > 6 or (track == -2 and int(fight.get("building", 0)) != 0):
		pick["track"] = -1
		pick["level"] = -1
	(fight["choices"] as Array).append(pick)
	_clear_redo(fight, peer)
	_mark(fight)


func _sos_taken(fight: Dictionary, peer: int, npc_id: int) -> bool:
	for other: Dictionary in fight.get("choices", []):
		if int(other.get("id", -1)) != peer and int(other.get("track", -1)) == -4 and int(other.get("level", 0)) == npc_id and bool(other.get("locked", false)):
			return true
	return false


## __makeToonRun. The hole plays now. The toon stays on the field for TOON_RUN_T, then leaves.
func _begin_run(fight: Dictionary, peer: int) -> void:
	var toon := _toon(fight, peer)
	if toon.is_empty() or bool(toon.get("running", false)):
		return
	_clear_aimed(fight, peer)
	var existing := _choice_for(fight, peer)
	if existing >= 0:
		(fight["choices"] as Array).remove_at(existing)
	toon["running"] = true
	toon["run_left"] = 3.3
	_clear_redo(fight, peer)
	# enterAdjusting. The lineup walks. The choice clock stays down until it arrives.
	_lineup(fight)
	_mark(fight)


## Attacks aimed at the runner are cleared. A group Toon-Up is cleared when two or fewer toons are still in.
func _clear_aimed(fight: Dictionary, runner: int) -> void:
	var active := 0
	for item in fight.get("toons", []):
		var body: Dictionary = item
		if int(body.get("hp", 0)) > 0 and not bool(body.get("running", false)):
			active += 1
	var kept: Array = []
	for item in fight.get("choices", []):
		if not (item is Dictionary):
			continue
		var choice: Dictionary = item
		var who := int(choice.get("id", -1))
		if who == runner:
			continue
		var track := int(choice.get("track", -1))
		var level := int(choice.get("level", -1))
		var aimed := int(choice.get("target", -1)) == runner
		var group_heal := track == ToonLoadout.TOON_UP and ToonLoadout.affects_group(track, level) and active <= 2
		if aimed or group_heal:
			_mark_redo(fight, who)
			continue
		kept.append(choice)
	fight["choices"] = kept


func _mark_redo(fight: Dictionary, peer: int) -> void:
	var redo: Array = fight.get("redo", [])
	if not redo.has(peer):
		redo.append(peer)
	fight["redo"] = redo
	fight["redo_token"] = int(fight.get("redo_token", 0)) + 1


func _clear_redo(fight: Dictionary, peer: int) -> void:
	var redo: Array = fight.get("redo", [])
	if redo.has(peer):
		redo.erase(peer)
	fight["redo"] = redo


func _age_runs(fight: Dictionary, delta: float) -> void:
	var roster: Array = fight.get("toons", [])
	var kept: Array = []
	var left := false
	for item in roster:
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		if not bool(toon.get("running", false)):
			kept.append(toon)
			continue
		var remain := float(toon.get("run_left", 0.0)) - delta
		if remain > 0.0:
			toon["run_left"] = remain
			kept.append(toon)
			continue
		left = true
	if not left:
		return
	fight["toons"] = kept
	var living := 0
	for item in kept:
		if int((item as Dictionary).get("hp", 0)) > 0:
			living += 1
	# __serverRunDone. The last toon ran home, so the battle resumes with no reward.
	# One who is still joining carries on alone.
	if living == 0 and int(fight.get("building", 0)) == 0 and (fight.get("joiners", []) as Array).is_empty():
		fight["state"] = "gone"
		_cogs_dance(fight)
		_mark(fight)
		return
	_place(fight)
	_mark(fight)


func _has_standing(fight: Dictionary) -> bool:
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		if int(toon.get("hp", 0)) > 0 and not bool(toon.get("running", false)):
			return true
	return false


func _lineup(fight: Dictionary) -> void:
	var along := 1.0
	var total := float(fight.get("adjust_for", 0.0))
	if total > 0.05:
		along = clampf(1.0 - float(fight.get("adjust", 0.0)) / total, 0.0, 1.0)
	var starts: Dictionary = {}
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var body: Dictionary = item
		var slot := _point(body.get("slot", []))
		var origin := slot
		if body.has("from"):
			var start := _point(body.get("from"))
			origin = start.move_toward(slot, along * total * SUIT_SPEED)
		starts[int(body.get("id", 0))] = origin
	_place(fight)
	var longest := 0.0
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var body: Dictionary = item
		var who := int(body.get("id", 0))
		if bool(body.get("running", false)):
			body.erase("from")
			continue
		var origin: Vector3 = starts.get(who, _point(body.get("slot", [])))
		var dest := _point(body.get("slot", []))
		var dist := Vector2(dest.x - origin.x, dest.z - origin.z).length()
		if dist < 0.05:
			body.erase("from")
			continue
		body["from"] = [origin.x, origin.y, origin.z]
		# createAdjustInterval: they walk into the line, and only run on the way to it.
		longest = maxf(longest, dist / SUIT_SPEED)
	fight["adjust"] = longest
	fight["adjust_for"] = longest
	fight["adjust_id"] = int(fight.get("adjust_id", 0)) + 1
	# A toon who was already on their mark still gets a fresh clock, the way exitAdjusting calls startTimer.
	if longest <= 0.0:
		for item: Dictionary in fight.get("toons", []):
			item.erase("new")
		if String(fight.get("state", "")) == "input":
			fight["left"] = INPUT_TIME


func _finish_adjust(fight: Dictionary) -> void:
	fight["adjust"] = 0.0
	for item in fight.get("toons", []):
		if item is Dictionary:
			(item as Dictionary).erase("from")
			(item as Dictionary).erase("new")
	if String(fight.get("state", "")) == "input":
		fight["left"] = INPUT_TIME
	_mark(fight)


func _stepping_in(fight: Dictionary) -> bool:
	return (fight["cogs"] as Array).any(func(cog: Dictionary) -> bool: return cog.has("queued") and cog.has("away"))


func _any_running(fight: Dictionary) -> bool:
	for item in fight.get("toons", []):
		if item is Dictionary and bool((item as Dictionary).get("running", false)):
			return true
	return false


func _tick(fight: Dictionary, delta: float) -> void:
	var state := String(fight.get("state", ""))
	if state == "gone" or state == "":
		return
	_age_runs(fight, delta)
	if String(fight.get("state", "")) == "gone":
		return
	_age_joiners(fight, delta)
	_age_coming(fight, delta)
	# exitAdjusting restarts the choice clock once the lineup has arrived.
	# __serverRunDone waits out the hole before the next movie can start.
	if float(fight.get("adjust", 0.0)) > 0.0:
		fight["adjust"] = maxf(float(fight.get("adjust", 0.0)) - delta, 0.0)
		if float(fight.get("adjust", 0.0)) <= 0.0:
			_finish_adjust(fight)
	else:
		fight["left"] = maxf(float(fight.get("left", 0.0)) - delta, 0.0)
	# With nobody else to fight, the round starts when the Cog gets here.
	var late := _LATE.waiting(fight)
	if state == "input":
		if _LATE.walk(fight, _LATE.SPEED * delta):
			_mark(fight)
		# enterAdjusting stops the clock and exitAdjusting starts it again, for a Cog as well.
		if late or _stepping_in(fight):
			fight["left"] = INPUT_TIME
	elif state == "movie":
		_LATE.walk(fight, _LATE.SPEED * delta)
	if state == "faceoff" or state == "input" or state == "reserves":
		fight["pulse"] = float(fight.get("pulse", 0.0)) + delta
		if float(fight["pulse"]) >= 0.5:
			fight["pulse"] = 0.0
			_mark(fight)
	# Out of the elevator, the Cogs walk up while the toons choose their gags.
	if float(fight.get("march_left", 0.0)) > 0.0:
		fight["march_left"] = maxf(float(fight["march_left"]) - delta, 0.0)
		if float(fight["march_left"]) <= 0.0:
			fight["joining"] = []
			_mark(fight)
	if state == "faceoff":
		_drop_missing(fight)
		if float(fight["left"]) <= 0.0:
			_begin_input(fight)
		return
	if state == "input":
		_drop_missing(fight)
		if (fight["toons"] as Array).is_empty() and not (fight.get("joiners", []) as Array).is_empty():
			# WaitForJoin. The last one is on the way, and nobody else is here to pick a gag.
			fight["left"] = INPUT_TIME
			return
		if (fight["toons"] as Array).is_empty():
			fight["state"] = "gone"
			_cogs_dance(fight)
			_mark(fight)
			return
		# Everyone still here is in the hole. Wait out TOON_RUN_T, then end the fight.
		if not _has_standing(fight):
			return
		if float(fight.get("adjust", 0.0)) > 0.0 or _any_running(fight):
			return
		if late:
			return
		if float(fight["left"]) <= 0.0 or _all_chosen(fight):
			# __requestMovie waits for a Cog that is just stepping into the line.
			if _stepping_in(fight):
				return
			# Nobody waits for the Cogs still walking up while there is another one to fight.
			if not _LATE.someone_there(fight) and (fight["cogs"] as Array).any(func(cog: Dictionary) -> bool: return _LATE.on_its_way(fight, cog)):
				return
			_resolve(fight)
		return
	if state == "movie" and float(fight["left"]) <= 0.0:
		_finish_movie(fight)
		return
	var held := float(fight.get("reserve_hold", 0.0))
	if state == "reserves" and held > 0.0 and float(fight["left"]) > 0.0 and float(fight["left"]) <= float(fight.get("reserve_span", 0.0)) - held:
		fight["march_left"] = float(fight["left"])
		fight["march_span"] = float(fight["left"])
		_begin_input(fight)
		return
	if state == "reserves" and float(fight["left"]) <= 0.0:
		fight["joining"] = []
		_begin_input(fight)
		return
	if state == "reward":
		_drop_missing(fight)
		if float(fight["left"]) <= 0.0 or _reward_complete(fight):
			fight["state"] = "gone"
			_mark(fight)


func reward_done(fight_id: int, peer: int) -> void:
	if not ToonNet.is_authority():
		return
	var fight := _by_id(fight_id)
	if fight.is_empty() or String(fight.get("state", "")) != "reward":
		return
	var done: Array = fight.get("finished", [])
	if not done.has(peer):
		done.append(peer)
	fight["finished"] = done
	if _reward_complete(fight):
		fight["state"] = "gone"
	_mark(fight)


func _reward_complete(fight: Dictionary) -> bool:
	var done: Array = fight.get("finished", [])
	for item in fight.get("toons", []):
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		if int(toon.get("hp", 0)) <= 0:
			continue
		if not done.has(int(toon.get("id", 0))):
			return false
	return true


func _reward_rows(fight: Dictionary, roster: Array) -> Array:
	var rows: Array = []
	# BattleExperienceAI.assignRewards(activeToons). Nobody who went sad or left is paid.
	for item in roster:
		if not (item is Dictionary):
			continue
		var toon: Dictionary = item
		var peer := int(toon.get("id", 0))
		var row := _reward_row(fight, peer, String(toon.get("name", "Toon")), toon)
		var sprockets := _sprockets(fight)
		if sprockets > 0 and int(toon.get("hp", 0)) > 0:
			row["sprockets"] = sprockets
		rows.append(row)
	return rows


## What each Toon still standing gets for a beaten Field Office. Nothing adds to it.
func _sprockets(fight: Dictionary) -> int:
	var stars := int(fight.get("office_stars", 0))
	if stars <= 0 or int(fight.get("building", 0)) == 0 or not bool(fight.get("final_floor", false)):
		return 0
	return _BUILDING.sprockets(stars)


func _reward_row(fight: Dictionary, peer: int, toon_name: String, toon: Dictionary) -> Dictionary:
	var earned := _earned_for(fight, peer)
	# What the gags were worth, before a full track turns any away. ToonTasks count this.
	var worth := earned.duplicate()
	var before: Array = []
	var total: Array = []
	for track in ToonLoadout.TRACK_COUNT:
		var known := ToonNet.stored_exp(peer, track)
		var start := 0 if known < 0 else known
		var gained := int(earned[track]) if track < earned.size() else 0
		# The ledger is the whole run. Only the points that fit under max skill
		# are stored. Nothing is cut back to the gag this reward unlocked.
		var summed := mini(start + gained, ToonLoadout.max_skill())
		before.append(start)
		total.append(summed)
		earned[track] = summed - start
	var av := int(toon.get("av", 0))
	if av <= 0:
		av = ToonNet.avatar_of(peer)
	ToonNet.persist_exp(av, total)
	return {"id": peer, "name": toon_name, "before": before, "earned": earned, "worth": worth}


## BattleCalculatorAI.toonLeftBattle. A Toon who goes sad loses what they earned here, and
## on the floors below when this is a Cog building.
func _forfeit(fight: Dictionary, toon: Dictionary) -> void:
	var peer := int(toon.get("id", 0))
	if int(fight.get("building", 0)) != 0:
		_pour_toon(fight, peer)
	(fight.get("skill", {}) as Dictionary).erase(str(peer))


func _earned_for(fight: Dictionary, peer: int) -> Array:
	var book: Dictionary = fight.get("skill", {})
	var row: Variant = book.get(str(peer), [0, 0, 0, 0, 0, 0, 0])
	var earned: Array = []
	var source: Array = row if row is Array else []
	var av := ToonNet.avatar_of(peer)
	var times := 2.0 if preload("res://scenes/guilds/guild_hall.gd").boosted(av, "gags") else 1.0
	# The Toon's own boost can be for one track only.
	var own := preload("res://scenes/quests/toon_boosts.gd").told_gags(av)
	var toon := _toon(fight, peer)
	# Good Company adds to a boost, and does not multiply it.
	var more := _KNOW.COMPANY_MORE if bool(toon.get("company", false)) and _KNOW.can(toon, "company") else 0.0
	for track in ToonLoadout.TRACK_COUNT:
		earned.append(int(round(float(source[track]) * times * (own[track] + more))) if track < source.size() else 0)
	return earned


func _credit_mult(fight: Dictionary) -> float:
	return _SOURCES.product(_SOURCES.fight_parts(fight))


func _grant(fight: Dictionary, peer: int, track: int, level: int, locked := false) -> void:
	if peer == 0 or track < 0 or track >= ToonLoadout.TRACK_COUNT or level < 0:
		return
	# A trap's credit was decided when it was placed. Later rounds keep that.
	if not locked and not ToonLoadout.earns_experience(level, int(fight.get("credit_level", 0))):
		return
	var book: Dictionary = fight.get("skill", {})
	var key := str(peer)
	var row: Array = book.get(key, [0, 0, 0, 0, 0, 0, 0])
	while row.size() < ToonLoadout.TRACK_COUNT:
		row.append(0)
	var gained := float(level + 1) * _credit_mult(fight)
	# ToontownBattleGlobals.ExperienceCap used to stop a track at 200, and
	# later private servers at 300, for the whole building or facility. Points
	# past a gag unlocked in this run stay in the ledger too.
	row[track] = float(row[track]) + gained
	book[key] = row
	fight["skill"] = book


func _begin_faceoff(fight: Dictionary) -> void:
	if (fight["toons"] as Array).is_empty() or (fight["cogs"] as Array).is_empty():
		fight["state"] = "gone"
		_mark(fight)
		return
	var slug := String(fight.get("slug", ""))
	if slug.begins_with("boss_ceo"):
		# moveSuitsToInitialPos and toonsToBattlePosition. Both sides start on
		# their marks. Walking in from the kitchen door took half a minute.
		for item in fight.get("cogs", []):
			if item is Dictionary:
				(item as Dictionary)["from"] = (item as Dictionary).get("slot", [])
	if slug.begins_with("boss_vp") or slug.begins_with("boss_cfo") or slug.begins_with("boss_cj"):
		# DistributedBattleFinalAI.startBattle: the first ones join like all the others.
		_queue_behind(fight, (fight["cogs"] as Array).map(func(row: Dictionary) -> int: return int(row["id"])))
	var walk := _face_walk(fight)
	if slug.begins_with("boss_vp") or slug.begins_with("boss_crd"):
		var last_delay := 0.0
		for item in fight.get("cogs", []):
			if item is Dictionary:
				last_delay = maxf(last_delay, float((item as Dictionary).get("spawn_delay", 0.0)))
		# showSuitsJoining: one second between each suit, then scaleInterval(1.5).
		walk += last_delay + (1.5 if slug.begins_with("boss_vp") else 0.0)
	var lead: Dictionary = (fight["cogs"] as Array)[0]
	if slug.begins_with("boss_crd"):
		# The first to set off stands in front, where the camera can see it.
		for cog: Dictionary in fight["cogs"]:
			if is_zero_approx(float(cog.get("spawn_delay", 0.0))):
				lead = cog
	if int(fight.get("building", 0)) != 0:
		lead = _floor_leader(fight)
	fight["state"] = "faceoff"
	var taunt_for := FACEOFF_TAUNT_T
	if slug.begins_with("boss_ceo"):
		# doInitialSuitsJoining is only a short wait, with no taunt.
		taunt_for = 0.0
	fight["taunt_for"] = taunt_for
	fight["walk"] = walk
	fight["left"] = taunt_for + walk
	fight["taunt"] = String(fight.get("boss_line", _taunt_line(lead, int(fight.get("building", 0)) != 0)))
	var shout := _SCENES.call_line(fight)
	if shout != "":
		fight["taunt"] = shout
	var star := _SCENES.opening(fight)
	if not star.is_empty():
		# He is already in the room, so his scene comes before anyone moves.
		lead = star
		fight["taunt"] = ""
		fight["taunt_for"] = float(_SCENES.of(star)["entrance"])
		fight["left"] = float(fight["taunt_for"]) + walk
	fight["taunt_cog"] = int(lead.get("id", 0))
	fight["cam_side"] = 5.0 if randi() % 2 == 0 else -5.0
	fight["cam_high"] = randi() % 3
	fight["seq"] = int(fight.get("seq", 0)) + 1
	_mark(fight)


func _face_walk(fight: Dictionary) -> float:
	var longest := 0.1
	for item in fight.get("cogs", []):
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		var dist := _flat(_point(cog.get("from", [])), _point(cog.get("queue", cog.get("slot", []))))
		longest = maxf(longest, _BOSS_PLACES.leave_seconds(_point((cog["perch"] as Array).slice(0, 3)), _point(cog.get("slot", []))) if cog.has("perch") else dist / SUIT_SPEED)
	# DistributedBattleBldgAI waits out the run from elevatorPos (0, -30, 0).
	if int(fight.get("building", 0)) != 0:
		longest = maxf(longest, 30.0 / TOON_SPEED)
	# A Cog already on its mark left no time for the toons to reach theirs.
	return maxf(longest, 1.2)


## getAttackTaunt. What the Cog says while it attacks. The name of the attack is
## shown in red at the top instead.
func _attack_line(title: String) -> String:
	var lines: Array = _attack_lines.get(title, [])
	return title if lines.is_empty() else String(lines.pick_random())


## DistributedBattleBldg.__faceOff. The boss of the top floor is the second Cog in line, and it
## speaks for them all. On the other floors it is the highest kind of Cog there.
func _floor_leader(fight: Dictionary) -> Dictionary:
	var cogs: Array = fight["cogs"]
	if fight.has("boss_line"):
		return cogs[mini(1, cogs.size() - 1)]
	var lead: Dictionary = cogs[0]
	for cog: Dictionary in cogs:
		if int(cog.get("type", 1)) > int(lead.get("type", 1)):
			lead = cog
	return lead


## A building numbers its Cogs the same way every time, so there the line is picked at random.
func _taunt_line(cog: Dictionary, any: bool = false) -> String:
	var code := String(cog.get("code", ""))
	var lines: Array = _taunts.get(code, _taunts.get("_", ["Boo!"]))
	if lines.is_empty():
		return "Boo!"
	return String(lines.pick_random() if any else lines[absi(int(cog.get("id", 0))) % lines.size()])


func _begin_input(fight: Dictionary) -> void:
	_bring_in(fight)
	if _JOIN.members(fight) == 0 or (fight["cogs"] as Array).is_empty():
		fight["state"] = "gone"
		_mark(fight)
		return
	fight["state"] = "input"
	for row: Dictionary in fight["cogs"]:
		if row.has("queue"):
			row["away"] = _flat(_point(row["queue"]), _point(row["slot"]))
			row["queued"] = true
			row.erase("queue")
	fight["left"] = INPUT_TIME
	fight["choices"] = []
	fight["redo"] = []
	fight["beats"] = []
	_KNOW.begin_round(fight)
	_MINI.begin_round(fight)
	if _CROWD.on(fight):
		# He has left his desk by now, and stands in the line.
		_CROWD.critic(fight).erase("perch")
		_CROWD.begin_round(fight, _bags(fight))
		_note_bags(fight)
	fight["seq"] = int(fight.get("seq", 0)) + 1
	_mark(fight)


func _resolve(fight: Dictionary) -> void:
	var roster: Array = fight["toons"]
	for member_index in roster.size():
		var member: Dictionary = roster[member_index]
		if bool(member.get("running", false)):
			continue
		if _choice_for(fight, int(member.get("id", -1))) < 0:
			(fight["choices"] as Array).append({
				"id": int(member.get("id", 0)),
				"track": -1,
				"level": -1,
				"target": -1,
				"exp": 0,
			})
		member["was"] = int(member.get("hp", 0))
	var suits: Array = fight["cogs"]
	for body_index in suits.size():
		var body: Dictionary = suits[body_index]
		body["was"] = int(body.get("hp", 0))
		body["coins_was"] = int(body.get("coins", 0))
		body["dug_was"] = int(body.get("dug", 0))
		body["ball_was"] = bool(body.get("ball", false))
		body["double_was"] = bool(body.get("double", false))
		body["dark_was"] = int(body.get("dark", 0))
		body["ice_was"] = _SNAP.state(body)
		body["memo_was"] = bool(body.get("memo", false))
		body["tube_was"] = int(body.get("in_tube", 0))
		body["damp_was"] = (body.get("damp", []) as Array).duplicate()
		body["crop_was"] = int(body.get("crop", 0))
		body["mulligan_was"] = bool(body.get("mulligan", false))
		body["upgrade_was"] = int(body.get("upgrade", 0))
		body["overtime_was"] = bool(body.get("overtime", false))
		body["lives_was"] = int(body.get("revives", 0))
		_SPOT.begin_round(body)
		body.erase("killed_track")
	if fight.has("facts"):
		fight["facts"]["rounds"] = int(fight["facts"]["rounds"]) + 1
	# creditLevel is fixed before any gag resolves, so a cog defeated earlier
	# in this round still counts toward the cap.
	fight["credit_level"] = ToonLoadout.credit_level(_CROWD.counted(suits))
	var beats: Array = []
	var runners: Array = []
	var picks: Array = fight["choices"]
	for pick_index in picks.size():
		var choice: Dictionary = picks[pick_index]
		if int(choice.get("track", -1)) != -2:
			continue
		var runner := _toon(fight, int(choice.get("id", 0)))
		if runner.is_empty():
			continue
		beats.append({
			"text": "%s ran away." % String(runner.get("name", "A toon")),
			"kind": "run",
			"toon": int(runner.get("id", 0)),
			"id": int(runner.get("id", 0)),
		})
		runners.append(runner)
	for leaving in runners:
		roster.erase(leaving)
	_place(fight)
	# Whoever has not got here yet does nothing this round, and nothing happens to them.
	var late := _LATE.set_apart(fight)
	suits = fight["cogs"]
	fight["hits"] = []
	fight["combo"] = []
	# Toons Hit and Cogs Miss last for this round only. BattleCalculatorAI clears them after the suits swing.
	fight.erase("sos_hit")
	fight.erase("sos_miss")
	fight.erase("overclock")
	fight.erase("pet_help")
	# A friend who makes the Cogs miss is there before even the quickest Cog.
	for special: Dictionary in picks:
		if _sos_track(special) == _COGS_MISS:
			_apply_reward(fight, special, beats)
	var first: Array[Dictionary] = []
	for fighter: Dictionary in suits:
		if _SPOT.goes_first(fighter):
			first.append(fighter)
			_suit_attack(fight, fighter, beats)
	var order: Array[int] = [0, 1, 2, 3, 4, 5, 6]
	for attack_index in picks.size():
		var special: Dictionary = picks[attack_index]
		var special_track := int(special.get("track", -1))
		if special_track == -5 or _sos_track(special) in [_RESTOCK, _TOONS_HIT]:
			_apply_reward(fight, special, beats)
		elif special_track == -6:
			_apply_pet(fight, special, beats)
		elif special_track == _LAB.TRACK:
			_apply_prototype(fight, special, beats)
		elif special_track == ToonLoadout.CALL_FRIEND:
			_apply_call(fight, special, beats)
	for track in order:
		# BattleCalculatorAI.__initRound. An SOS Toon's gag waits for its own track. It is the first
		# one there, but a trap is set after everyone else's.
		var opening := beats.size()
		if track != 1:
			_sos_turn(fight, track, beats)
		for attack_index in picks.size():
			var attack: Dictionary = picks[attack_index]
			if int(attack.get("track", -1)) != track:
				continue
			var attacker := _toon(fight, int(attack.get("id", 0)))
			if attacker.is_empty() or int(attacker.get("hp", 0)) <= 0:
				continue
			var said := beats.size()
			_apply_gag(fight, attacker, attack, beats)
			# A gag nobody was left for was never used.
			if fight.has("facts") and beats.size() > said and not (fight["facts"]["tracks"] as Array).has(track):
				(fight["facts"]["tracks"] as Array).append(track)
		if track == 1:
			# MovieTrap. Two trap gags in one round collide and neither one stays.
			_settle_traps(fight, beats)
			_sos_turn(fight, track, beats)
		elif track == 2:
			_spring_last(beats, opening)
	_apply_combos(fight, beats)
	_tell_phases(suits, beats)
	_KNOW.cheer_up(fight, beats)
	_burst_fuses(fight, suits, beats)
	for fighter_index in suits.size():
		var fighter: Dictionary = suits[fighter_index]
		if int(fighter.get("hp", 0)) <= 0 or first.any(func(quick: Dictionary) -> bool: return is_same(quick, fighter)):
			continue
		# A cog that is still lured skips its attack. Sound, throw, and squirt
		# already cleared the lure when they connected, so those cogs swing.
		if bool(fighter.get("lured", false)) or _CROWD.judging(fighter) or _THINK.in_tube(fighter):
			continue
		if int(fighter.get("frozen", 0)) > 0:
			fighter["frozen"] = int(fighter["frozen"]) - 1
			continue
		if _GROUND.sits_out(fighter):
			if _GROUND.ball_swings(fighter):
				_wreck(fight, fighter, beats)
			continue
		if _BEAT.plays(fighter):
			_loud_note(fight, fighter, beats)
			continue
		if _NIGHT.collects(fighter) and not _NIGHT.debtor(fight).is_empty():
			_collect(fight, fighter, beats)
			continue
		if _SNAP.blows(fighter):
			_blizzard(fight, fighter, beats)
			continue
		if _MANAGE.fells(fighter):
			_fell_tree(fight, fighter, beats)
			continue
		if _WET.pours(fighter):
			_cold_shower(fight, fighter, beats)
			continue
		if _HEAT.cracked(fighter):
			beats.append(_HEAT.crack_up(fighter))
			continue
		if _HEAT.blows(fight, fighter):
			_let_off_steam(fight, fighter, beats)
			continue
		if _LOCK.searches(fighter):
			beats.append(_LOCK.lost_keys(fighter))
			continue
		if _DUST.sneezes(fighter):
			beats.append(_DUST.achoo(fighter))
			continue
		if _DUST.sweeps(fight, fighter):
			if _DUST.has_room(fight):
				beats.append(_DUST.sweep_up(fight, fighter))
			else:
				_clean_sweep(fight, fighter, beats)
			continue
		if _THINK.storms(fighter):
			_brainstorm(fight, fighter, beats)
			continue
		if _CROWD.rules(fighter):
			_final_verdict(fight, fighter, beats)
			continue
		var panned := _CROWD.panned(fight, fighter)
		if not panned.is_empty():
			beats.append(_CROWD.write_review(fight, fighter, panned))
			continue
		if _CROWD.watches(fight, fighter):
			continue
		_suit_attack(fight, fighter, beats)
	_MINI.end_round(fight, beats, _bags(fight))
	_SPOT.end_round(fight)
	_age_lures(fight)
	(fight["cogs"] as Array).append_array(late)
	fight.erase("hits")
	fight["beats"] = beats
	fight["state"] = "movie"
	fight["left"] = maxf(_time_beats(beats), 1.2)
	_persist_gags(fight)
	_persist_laff(fight)
	fight["seq"] = int(fight.get("seq", 0)) + 1
	_mark(fight)


## A Prototype from the C.R.D. When someone else got to that Cog first, the ray
## takes the next one it works on, so the item is not wasted.
func _apply_prototype(fight: Dictionary, choice: Dictionary, beats: Array) -> void:
	var toon := _toon(fight, int(choice.get("id", 0)))
	if toon.is_empty() or int(toon.get("hp", 0)) <= 0:
		return
	var which := int(choice.get("level", 0))
	var suit: Dictionary = {}
	var works := true
	if _LAB.needs_cog(which):
		for item: Dictionary in fight.get("cogs", []):
			if _LAB.works_on(which, item) and (suit.is_empty() or int(item.get("id", -1)) == int(choice.get("target", -1))):
				suit = item
		works = not suit.is_empty()
	var who := String(toon.get("name", "A toon"))
	var beat := _beat("%s used the %s." % [who, _LAB.NAMES[which]], _LAB.TRACK, which, toon, suit, works, 0)
	beat["kind"] = "prototype"
	# Its health has not changed, and an earlier hit may still be on its way.
	beat["cog_hp"] = -1
	if not works:
		beat["banner"] = "It had nothing left to work on!"
	elif which == _LAB.SHRINK:
		suit["shrunk"] = true
		beat["banner"] = "Half damage from now on!"
	elif which == _LAB.FREEZE:
		suit["frozen"] = _LAB.FROZEN_TURNS
		_MINI.waste_order(suit)
		beat["overtime"] = false
		beat["upgrade"] = 0
		beat["banner"] = "It misses two turns!"
	else:
		fight["overclock"] = true
		beat["banner"] = "Gags do 25% more damage!"
		beat["roster"] = _living_ids(fight.get("toons", []), -1)
	beats.append(beat)


## What a gag does while the group is overclocked.
func _overclocked(fight: Dictionary, amount: int) -> int:
	return ceili(float(amount) * _LAB.BOOST) if bool(fight.get("overclock", false)) else amount


## MovieSOS. The Toon shouts for a friend, whose game asks if they want to come.
func _apply_call(fight: Dictionary, choice: Dictionary, beats: Array) -> void:
	var toon := _toon(fight, int(choice.get("id", 0)))
	if toon.is_empty() or int(toon.get("hp", 0)) <= 0:
		return
	var av := int(choice.get("level", 0))
	var called := String(ToonSocial.lookup(av).get("name", ""))
	var beat := _beat("%s called %s for help!" % [String(toon.get("name", "A toon")), called if called != "" else "a friend"], ToonLoadout.CALL_FRIEND, -1, toon, {}, true, 0)
	beat["kind"] = "call"
	beat["friend"] = av
	beat["friend_name"] = called
	beats.append(beat)


func _apply_pet(fight: Dictionary, choice: Dictionary, beats: Array) -> void:
	var toon := _toon(fight, int(choice.get("id", 0)))
	if toon.is_empty() or int(toon.get("hp", 0)) <= 0:
		return
	var who := String(toon.get("name", "A toon"))
	var trick := int(choice.get("level", 0))
	var names: PackedStringArray = ["Jump", "Beg", "Play Dead", "Rollover", "Backflip", "Dance", "Speak"]
	var facts := _pet_facts(int(choice.get("id", 0)))
	var heal := 0
	if not facts.is_empty():
		heal = _KENNEL.roll_trick(trick, facts["skill"], bool(facts["happy"]), _tricks_done(toon)[clampi(trick, 0, 6)])
	if heal <= 0:
		var balked := _beat("%s's Doodle balked." % who, -6, trick, toon, {}, false, 0)
		balked["kind"] = "pet"
		beats.append(balked)
		return
	# A doodle's trick heals every toon in the battle, not only its owner.
	var word := names[clampi(trick, 0, names.size() - 1)]
	var done := _tricks_done(toon)
	done[clampi(trick, 0, 6)] += 1
	toon["tricks_done"] = done
	var neediest := _neediest(fight) if trick == _KENNEL.ROLLOVER else -1
	var banner := _trick_helps(fight, toon, trick)
	for item in fight.get("toons", []):
		var patient: Dictionary = item
		var before := int(patient.get("hp", 0))
		if before <= 0 or bool(patient.get("running", false)):
			continue
		var worth := heal
		if int(patient.get("id", 0)) == neediest:
			worth += ceili(float(heal) * (0.25 if _against_boss(fight) else 0.5))
		patient["hp"] = mini(before + worth, int(patient.get("max_hp", before)))
		var gained := int(patient.get("hp", 0)) - before
		var line := _beat("%s's Doodle did %s and healed %d laff." % [who, word, gained], -6, trick, toon, {}, true, gained)
		line["kind"] = "pet"
		line["banner"] = banner
		line["toon_hp"] = int(patient.get("hp", 0))
		line["toon_id"] = int(patient.get("id", 0))
		line["cheered"] = _CROWD.cheer(fight, int(patient.get("id", 0)))
		beats.append(line)


func _tricks_done(toon: Dictionary) -> Array:
	var done: Array = toon.get("tricks_done", [])
	return done.duplicate() if done.size() == 7 else [0, 0, 0, 0, 0, 0, 0]


func _against_boss(fight: Dictionary) -> bool:
	if String(fight.get("slug", "")).begins_with("boss_"):
		return true
	return (fight.get("cogs", []) as Array).any(func(cog: Dictionary) -> bool: return bool(cog.get("boss", false)))


## The standing Toon with the smallest share of their Laff left, or -1 when nobody is hurt.
func _neediest(fight: Dictionary) -> int:
	var found := -1
	var least := 1.0
	for toon: Dictionary in fight.get("toons", []):
		var hp := int(toon.get("hp", 0))
		var share := float(hp) / float(maxi(int(toon.get("max_hp", 1)), 1))
		if hp > 0 and not bool(toon.get("running", false)) and share < least:
			least = share
			found = int(toon.get("id", 0))
	return found


## What a trick does besides the Laff. See doodle_kennel.EFFECTS. Gives back what to say.
func _trick_helps(fight: Dictionary, toon: Dictionary, trick: int) -> String:
	var help: Dictionary = fight.get("pet_help", {})
	var boss := _against_boss(fight)
	match trick:
		_KENNEL.BEG:
			help["toon_up"] = 1.05 if boss else 1.1
			fight["pet_help"] = help
			return "Toon-Ups heal a little more!"
		_KENNEL.DANCE:
			help["hit"] = 5 if boss else 10
			fight["pet_help"] = help
			return "Gags hit more often!"
		_KENNEL.SPEAK:
			help["dodge"] = 8 if boss else 15
			fight["pet_help"] = help
			return "Cogs hit less often!"
		_KENNEL.PLAY_DEAD:
			if others(fight, int(toon.get("id", 0))) == 0 or help.has("decoy"):
				return ""
			if not boss or randf() < 0.5:
				help["decoy"] = int(toon.get("id", 0))
			fight["pet_help"] = help
			return "Over here, Cogs!"
		_KENNEL.ROLLOVER:
			return "Extra Laff for whoever needs it most!" if _neediest(fight) >= 0 else ""
		_KENNEL.BACKFLIP:
			# The Critic's crowd throws gags back already.
			if help.has("fetched") or _CROWD.on(fight):
				return ""
			help["fetched"] = true
			fight["pet_help"] = help
			return "Small gags are back in your bag!" if _fetch_gags(fight, int(toon.get("id", 0)) if boss else -1) else ""
	return ""


## One of the small gags that each Toon has used in this battle. Against a boss only the
## doodle's own Toon gets one.
func _fetch_gags(fight: Dictionary, only: int) -> bool:
	var rows := {}
	for toon: Dictionary in fight["toons"]:
		var used: Array = toon.get("small_used", [])
		if int(toon.get("hp", 0)) <= 0 or used.is_empty() or (only >= 0 and int(toon.get("id", 0)) != only):
			continue
		var gag: Array = used.pop_at(randi() % used.size())
		rows[str(int(toon.get("id", 0)))] = [[gag[0], gag[1], 1]]
	if not rows.is_empty():
		_give_back(fight, rows, "doodle")
	return not rows.is_empty()


## The doodle is saved on its owner's computer. Their game sends how well it
## knows each trick and whether it is happy along with where they are standing.
func _pet_facts(peer: int) -> Dictionary:
	if peer == ToonNet.peer_id():
		return _KENNEL.battle_facts() if _KENNEL.has_pet() else {}
	var state := ToonNet.latest("toon:%d" % peer)
	var dna: Variant = state.get("pet_dna", [])
	if not (dna is Array) or (dna as Array).size() < 9:
		return {}
	var skill: Variant = state.get("pet_skill", [])
	return {"skill": skill if skill is Array else [], "happy": bool(state.get("pet_happy", true))}


## What kind of card a Toon has called with, or -1. 0 to 6 are the gag tracks.
func _sos_track(choice: Dictionary) -> int:
	return int(_REWARDS.sos_by_id(int(choice.get("level", 0))).get("track", -1)) if int(choice.get("track", -1)) == -4 else -1


## MovieLure. One lure brings every Cog along, and then the traps go off together. With a trap between
## two Cogs, the same lure would play again for the second one.
func _spring_last(beats: Array, from: int) -> void:
	var lures := beats.slice(from)
	var springs := lures.filter(func(beat: Dictionary) -> bool: return beat.get("attack", "") == "spring")
	lures = lures.filter(func(beat: Dictionary) -> bool: return beat.get("attack", "") != "spring")
	# The same kind side by side. See GagMovie.split_parties.
	springs.sort_custom(func(one: Dictionary, two: Dictionary) -> bool: return int(one["toon"]) * 10 + int(one["level"]) < int(two["toon"]) * 10 + int(two["level"]))
	beats.resize(from)
	beats.append_array(lures)
	beats.append_array(springs)


func _sos_turn(fight: Dictionary, track: int, beats: Array) -> void:
	for choice: Dictionary in fight["choices"]:
		if _sos_track(choice) == track:
			_apply_reward(fight, choice, beats)


func _apply_reward(fight: Dictionary, choice: Dictionary, beats: Array) -> void:
	var toon := _toon(fight, int(choice.get("id", 0)))
	if toon.is_empty() or int(toon.get("hp", 0)) <= 0:
		return
	var who := String(toon.get("name", "A toon"))
	if int(choice.get("track", -1)) == -5:
		var target := int(choice.get("target", -1))
		var suits: Array = fight.get("cogs", [])
		for item in suits:
			if not (item is Dictionary):
				continue
			var suit: Dictionary = item
			if int(suit.get("hp", 0)) <= 0:
				continue
			if target >= 0 and int(suit.get("id", -1)) != target:
				continue
			if _CROWD.judging(suit):
				continue
			var removed := int(suit.get("hp", 0))
			suit["hp"] = 0
			suit["fired"] = true
			var fired := _beat("%s fired a pink slip. The %s is defeated." % [who, String(suit.get("name", "cog"))], -5, -1, toon, suit, true, removed)
			fired["kind"] = "fire"
			beats.append(fired)
			return
		return
	var npc_id := int(choice.get("level", 0))
	var card := _REWARDS.sos_by_id(npc_id)
	if card.is_empty():
		return
	if fight.has("facts"):
		fight["facts"]["sos"] = int(fight["facts"]["sos"]) + 1
	var gag_track := int(card.get("track", -1))
	var gag_level := int(card.get("level", 0))
	var npc_hp := int(card.get("hp", 0))
	var npc_name := String(card.get("name", "SOS Toon"))
	if gag_track >= 7:
		_apply_sos_special(fight, toon, who, npc_id, npc_name, gag_track, gag_level, beats)
		return
	_apply_sos_gag(fight, toon, choice, who, npc_id, npc_name, gag_track, gag_level, npc_hp, beats)


## MovieNPCSOS. Restock, Toons Hit, and Cogs Miss are not gags. The card's hp is unused here.
func _apply_sos_special(fight: Dictionary, toon: Dictionary, who: String, npc_id: int, npc_name: String, gag_track: int, gag_level: int, beats: Array) -> void:
	var roster: Array = []
	var aim := "toon"
	var banner := ""
	var line := ""
	if gag_track == 7:
		var word := "All"
		if gag_level >= 0 and gag_level < _RESTOCK_WORD.size():
			word = _RESTOCK_WORD[gag_level]
		roster = _living_ids(fight.get("toons", []), -1)
		banner = "Restocking %s gags!" % word
		line = "%s called %s. %s" % [who, npc_name, banner]
	elif gag_track == 8:
		fight["sos_hit"] = true
		roster = _living_ids(fight.get("toons", []), int(toon.get("id", 0)))
		banner = "Toons Always Hit!"
		line = "%s called %s. %s" % [who, npc_name, banner]
	else:
		fight["sos_miss"] = true
		roster = _living_ids(fight.get("cogs", []), -1)
		aim = "cog"
		banner = "Cogs Always Miss!"
		line = "%s called %s. %s" % [who, npc_name, banner]
	var beat := _beat(line, gag_track, gag_level, toon, {}, true, 0)
	beat["kind"] = "sos"
	beat["npc"] = npc_id
	beat["caller"] = who
	beat["banner"] = banner
	beat["roster"] = roster
	beat["count"] = roster.size()
	beat["aim"] = aim
	beat["sos_track"] = gag_level
	beats.append(beat)


## A damaging or healing SOS uses the card's hp, not the caller's gag damage.
## NPC heals include the caller and are split across the group. The NPC always hits,
## except a drop on a lured cog.
func _apply_sos_gag(fight: Dictionary, toon: Dictionary, choice: Dictionary, who: String, npc_id: int, npc_name: String, gag_track: int, gag_level: int, npc_hp: int, beats: Array) -> void:
	var names := ToonLoadout.new()
	var gag := names.gag_name(gag_track, gag_level)
	var before := beats.size()
	if gag_track == ToonLoadout.TOON_UP:
		_sos_heal(toon, fight, who, npc_name, gag, gag_level, npc_hp, beats)
	else:
		_sos_attack(fight, toon, choice, who, npc_name, gag, gag_track, gag_level, npc_hp, beats)
	for index in range(before, beats.size()):
		var row: Dictionary = beats[index]
		if int(row.get("track", -1)) != gag_track:
			continue
		row["npc"] = npc_id
		row["caller"] = who
		beats[index] = row


func _sos_heal(toon: Dictionary, fight: Dictionary, who: String, npc_name: String, gag: String, gag_level: int, npc_hp: int, beats: Array) -> void:
	var patients: Array = []
	for item in fight.get("toons", []):
		if item is Dictionary and int((item as Dictionary).get("hp", 0)) > 0 and not bool((item as Dictionary).get("running", false)):
			patients.append(item)
	if patients.is_empty():
		return
	var share := int(float(npc_hp) / float(patients.size()))
	for item in patients:
		var patient: Dictionary = item
		var was := int(patient.get("hp", 0))
		patient["hp"] = mini(was + share, int(patient.get("max_hp", was)))
		var gained := int(patient.get("hp", 0)) - was
		var healed := _beat("%s called %s, who used %s and healed %d laff." % [who, npc_name, gag, gained], 0, gag_level, toon, {}, true, gained, "")
		healed["toon_hp"] = int(patient.get("hp", 0))
		healed["toon_id"] = int(patient.get("id", 0))
		healed["cheered"] = _CROWD.cheer(fight, int(patient.get("id", 0)))
		beats.append(healed)


func _sos_attack(fight: Dictionary, toon: Dictionary, choice: Dictionary, who: String, npc_name: String, gag: String, gag_track: int, gag_level: int, npc_hp: int, beats: Array) -> void:
	# attackAffectsGroup. Whatever gag an SOS Toon brings, it goes to every Cog.
	var living: Array = []
	for item in fight.get("cogs", []):
		if not (item is Dictionary):
			continue
		var body: Dictionary = item
		# A cog defeated earlier in this track is still hit. A different track is not.
		if int(body.get("hp", 0)) <= 0 and int(body.get("killed_track", -2)) != gag_track:
			continue
		if gag_track in [1, 2] and _CROWD.judging(body):
			continue
		living.append(body)
	if living.is_empty():
		return
	var rolled: Dictionary = _toon_hit(fight, {"track": gag_track, "level": gag_level, "target": -1, "exp": int(choice.get("exp", 0)), "id": int(toon.get("id", 0))}, living, true)
	var hit := bool(rolled.get("hit", true))
	var acc := int(rolled.get("acc", 95))
	# It counts for the next gag, but no other gag shares its aim.
	_note_hit(fight, gag_track, gag_level, -4, true, hit)
	for item in living:
		var suit: Dictionary = item
		var cog_name := String(suit.get("name", "cog"))
		var lured := bool(suit.get("lured", false))
		if gag_track == 1:
			var trapped := suit.get("trap", {}) is Dictionary and not (suit.get("trap", {}) as Dictionary).is_empty()
			if lured or trapped:
				var refused := _beat("%s called %s, but the %s could not be trapped." % [who, npc_name, cog_name], gag_track, gag_level, toon, suit, false, 0)
				# This one goes up in dust. The rest are set.
				refused["vanish"] = true
				beats.append(refused)
				continue
			suit["trap"] = {"damage": npc_hp, "gag": gag, "by": npc_name, "owner": int(toon.get("id", 0)), "level": gag_level, "credit": false, "fresh": true, "card": true}
			beats.append(_beat("%s called %s, who set a %s on the %s." % [who, npc_name, gag, cog_name], gag_track, gag_level, toon, suit, true, 0))
			continue
		if gag_track == 2:
			if not _THINK.in_tube(suit):
				var lure_at := beats.size()
				_lure(fight, toon, suit, gag, hit, acc, beats, gag_track, gag_level)
				beats[lure_at]["text"] = "%s called %s, who used %s and lured the %s." % [who, npc_name, gag, cog_name]
			continue
		if not hit:
			beats.append(_beat("%s called %s, but the %s missed the %s." % [who, npc_name, gag, cog_name], gag_track, gag_level, toon, suit, false, 0))
			continue
		if gag_track == 6 and lured:
			beats.append(_beat("%s called %s, but the %s missed the lured %s." % [who, npc_name, gag, cog_name], gag_track, gag_level, toon, suit, false, 0))
			continue
		var full_hp := npc_hp
		npc_hp = _GROUND.cut(suit, npc_hp, gag_track)
		var dug_in := npc_hp < full_hp
		var struck := _SNAP.strike(suit, gag_track)
		npc_hp = _SNAP.cut(struck, npc_hp)
		var passed := _MANAGE.strike(fight, suit, gag_track)
		npc_hp = _MANAGE.cut(passed, npc_hp)
		var knew := _THINK.strike(suit, gag_track, int(toon.get("id", 0)))
		npc_hp = _THINK.cut(knew, npc_hp)
		var soggy := _WET.strike(fight, suit, gag_track)
		npc_hp = _WET.cut(soggy, npc_hp)
		var shock := _HEAT.strike(fight, suit, gag_track)
		npc_hp = _HEAT.cut(shock, npc_hp)
		var beamed := _SPOT.strike(suit, gag_track)
		npc_hp = _SPOT.cut(beamed, npc_hp)
		var popped := _THINK.in_tube(suit)
		if popped:
			npc_hp = maxi(npc_hp, int(suit.get("hp", 0)))
		_hurt_cog(suit, npc_hp, gag_track, true)
		var soaked_through := _GROUND.wash(suit, gag_track)
		if gag_track == 3 or gag_track == ToonLoadout.THROW or gag_track == ToonLoadout.SQUIRT:
			_clear_lure(suit)
		var revived := _revive_suit(suit)
		var line := "%s called %s, who used %s on the %s for %d damage." % [who, npc_name, gag, cog_name, npc_hp]
		if not revived and int(suit.get("hp", 0)) <= 0:
			line += " The %s is defeated." % cog_name
		var beat := _beat(line, gag_track, gag_level, toon, suit, true, npc_hp)
		_note_ground(beat, soaked_through, dug_in)
		_SNAP.mark(beat, suit, struck)
		_MANAGE.mark(fight, beat, suit, passed)
		_THINK.mark(beat, knew)
		_WET.mark(beat, soggy)
		_HEAT.mark(beat, suit, shock)
		_SPOT.mark(beat, beamed)
		if popped:
			beat["popped"] = true
		npc_hp = full_hp
		if revived:
			_note_rise(beat, suit)
		beats.append(beat)
	if hit:
		_DUST.gag(fight, gag_track, beats)
		_LOCK.gag(fight, gag_track, living.any(_LOCK.is_lockout), beats)


func _living_ids(rows: Array, skip: int) -> Array:
	var ids: Array = []
	for item in rows:
		if not (item is Dictionary):
			continue
		var body: Dictionary = item
		if int(body.get("hp", 0)) <= 0:
			continue
		var id := int(body.get("id", 0))
		if id == skip:
			continue
		ids.append(id)
	return ids


func _kills_instantly(toon: Dictionary) -> bool:
	var peer := int(toon.get("id", -1))
	if bool(ToonNet.latest("toon:%d" % peer).get("instant_kill", false)):
		return true
	return peer == ToonNet.peer_id() and MagicWords.instant_kill()


func _apply_gag(fight: Dictionary, toon: Dictionary, choice: Dictionary, beats: Array) -> void:
	var track := int(choice.get("track", -1))
	var level := int(choice.get("level", 0))
	var names := ToonLoadout.new()
	var gag := names.gag_name(track, level)
	var who := String(toon.get("name", "A toon"))
	if track == ToonLoadout.TOON_UP:
		_heal(fight, toon, choice, gag, who, beats)
		return
	var targets := _cog_targets(fight, choice)
	var living: Array = []
	for cog in targets:
		var body: Dictionary = cog
		# BattleCalculatorAI keeps a same-track gag when an earlier one already
		# defeated the cog. The next track finds no target and does not swing.
		# Nobody can trap or lure the Critic while he sits at his desk.
		if track in [1, 2] and (_CROWD.judging(body) or _THINK.in_tube(body)):
			continue
		if int(body.get("hp", 0)) > 0 or int(body.get("killed_track", -2)) == track:
			living.append(body)
	if living.is_empty():
		return
	var damage := _overclocked(fight, ToonLoadout.gag_damage(track, level, int(choice.get("exp", 0)), _buffed(fight, choice)))
	damage = _CROWD.power(fight, int(toon.get("id", 0)), track, damage)
	if _kills_instantly(toon):
		damage = 9999
	var group := ToonLoadout.affects_group(track, level)
	var target_id := int(choice.get("target", -1))
	# Trap does not roll. Every other gag rolls once for the whole attack.
	var hit := true
	var acc := 0
	if track != 1:
		# He is hard to hit, but he doesn't make the others harder to hit.
		var aimed := _CROWD.counted(living)
		var rolled: Dictionary = _toon_hit(fight, choice, living if aimed.is_empty() else aimed)
		hit = bool(rolled["hit"])
		acc = int(rolled["acc"])
	_note_hit(fight, track, level, target_id, group, hit)
	var harm := 0
	var landed := false
	for cog in living:
		var suit: Dictionary = cog
		var cog_name := String(suit.get("name", "cog"))
		if track == 1:
			suit["trap"] = {"damage": _BEAT.cut(suit, damage, track, int(toon.get("id", 0))), "gag": gag, "by": who, "owner": int(toon.get("id", 0)), "level": level, "credit": ToonLoadout.earns_experience(level, int(fight.get("credit_level", 0))), "fresh": true}
			beats.append(_beat("%s set a %s on the %s." % [who, gag, cog_name], track, level, toon, suit, true, 0))
			_note_paid(beats.back(), suit, toon)
			landed = true
			continue
		if track == 2:
			if _lure(fight, toon, suit, gag, hit, acc, beats, track, level):
				landed = true
			continue
		if not hit:
			beats.append(_beat("%s's %s missed the %s." % [who, gag, cog_name], track, level, toon, suit, false, 0))
			continue
		# Drop on a lured cog does nothing. Sound, throw, and squirt wake it up.
		var dealt := damage
		if track == 6 and bool(suit.get("lured", false)):
			beats.append(_beat("%s's %s missed the %s." % [who, gag, cog_name], track, level, toon, suit, false, 0))
			continue
		var woke := bool(suit.get("lured", false)) and (track == 3 or track == ToonLoadout.THROW or track == ToonLoadout.SQUIRT)
		# Throw and squirt add half the hit again when the cog is lured.
		dealt += knockback_bonus(track, damage, woke)
		var full_hit := dealt
		var toon_id := int(toon.get("id", 0))
		var old_joke := _BEAT.is_old(suit, track, toon_id)
		dealt = _BEAT.cut(suit, _GROUND.cut(suit, dealt, track), track, toon_id)
		var counted := _BEAT.cut(suit, _GROUND.cut(suit, damage, track), track, toon_id)
		var dug_in := dealt < full_hit
		var struck := _SNAP.strike(suit, track)
		dealt = _SNAP.cut(struck, dealt)
		counted = _SNAP.cut(struck, counted)
		var passed := _MANAGE.strike(fight, suit, track)
		dealt = _MANAGE.cut(passed, dealt)
		counted = _MANAGE.cut(passed, counted)
		var knew := _THINK.strike(suit, track, toon_id)
		dealt = _THINK.cut(knew, dealt)
		counted = _THINK.cut(knew, counted)
		var soggy := _WET.strike(fight, suit, track)
		dealt = _WET.cut(soggy, dealt)
		counted = _WET.cut(soggy, counted)
		var shock := _HEAT.strike(fight, suit, track)
		dealt = _HEAT.cut(shock, dealt)
		counted = _HEAT.cut(shock, counted)
		var beamed := _SPOT.strike(suit, track)
		dealt = _SPOT.cut(beamed, dealt)
		counted = _SPOT.cut(beamed, counted)
		# The Cog in a tube goes with the glass.
		var popped := _THINK.in_tube(suit)
		if popped:
			dealt = maxi(dealt, int(suit.get("hp", 0)))
		var before_hp := int(suit.get("hp", 0))
		_hurt_cog(suit, dealt, track)
		var washed := _GROUND.wash(suit, track)
		var removed := maxi(before_hp - int(suit.get("hp", 0)), 0) + int(suit.get("soaked", 0))
		if woke:
			_clear_lure(suit)
		var revived := _revive_suit(suit)
		if int(suit.get("lives", 0)) > 0:
			removed = int(suit["carried"])
		harm += removed
		var line := "%s used a %s on the %s for %d damage." % [who, gag, cog_name, dealt]
		if not revived and int(suit.get("hp", 0)) <= 0:
			line += " The %s is defeated." % cog_name
		var beat := _beat(line, track, level, toon, suit, true, dealt)
		_note_ground(beat, washed, dug_in)
		_SNAP.mark(beat, suit, struck)
		_MANAGE.mark(fight, beat, suit, passed)
		_THINK.mark(beat, knew)
		_WET.mark(beat, soggy)
		_HEAT.mark(beat, suit, shock)
		_SPOT.mark(beat, beamed)
		if popped:
			beat["popped"] = true
		_note_paid(beat, suit, toon)
		if old_joke:
			beat["old_joke"] = true
		if woke:
			beat["lured"] = true
		if revived:
			_note_rise(beat, suit)
		_tag_surge(fight, beat, track)
		beats.append(beat)
		if not _CROWD.judging(suit):
			_note_combo(fight, track, int(toon.get("id", 0)), int(suit.get("id", 0)), counted, beats.size() - 1)
		landed = true
	_SUMMARY.note(fight, int(toon.get("id", 0)), who, harm, 0, 1)
	if landed:
		_DUST.gag(fight, track, beats)
		_LOCK.gag(fight, track, living.any(func(cog: Dictionary) -> bool: return _LOCK.is_lockout(cog) and not (track == 6 and bool(cog.get("lured", false)))), beats)
	if landed and track != 1 and _DUST.earns(living):
		_grant(fight, int(toon.get("id", 0)), track, level)


## A gag on the Groundbreaker, for what the Toons see when it lands.
func _note_ground(beat: Dictionary, washed: bool, halved: bool) -> void:
	if washed:
		beat["banner"] = "Washed out! He misses his turn!"
	if halved:
		beat["halved"] = true


## A gag on the Night Auditor pays off the bill he gave this Toon.
func _note_paid(beat: Dictionary, suit: Dictionary, toon: Dictionary) -> void:
	if _NIGHT.pay(suit, int(toon.get("id", 0))):
		beat["paid"] = true
		beat["banner"] = "%s paid the bill!" % toon.get("name", "A Toon")


## Two or more trap gags in the same round throw, then both props are removed.
func _settle_traps(fight: Dictionary, beats: Array) -> void:
	var users: Dictionary = {}
	var rows: Array = []
	for item in beats:
		if not (item is Dictionary):
			continue
		var beat: Dictionary = item
		if int(beat.get("track", -1)) != 1 or String(beat.get("attack", "")) == "spring":
			continue
		if not bool(beat.get("hit", false)):
			continue
		users[int(beat.get("toon", 0))] = true
		rows.append(beat)
	if users.size() < 2:
		return
	var names := ToonLoadout.new()
	for item in rows:
		var beat: Dictionary = item
		beat["vanish"] = true
		var toon := _toon(fight, int(beat.get("toon", 0)))
		var who := String(toon.get("name", "A toon"))
		var gag := names.gag_name(1, int(beat.get("level", 0)))
		beat["text"] = "%s's %s disappeared." % [who, gag]
		var cog_id := int(beat.get("cog", 0))
		for body in fight.get("cogs", []):
			if not (body is Dictionary):
				continue
			var suit: Dictionary = body
			if int(suit.get("id", 0)) != cog_id:
				continue
			var laid: Variant = suit.get("trap", {})
			if laid is Dictionary and bool((laid as Dictionary).get("fresh", false)):
				suit["trap"] = {}
			break


func _lure(fight: Dictionary, toon: Dictionary, suit: Dictionary, gag: String, hit: bool, acc: int, beats: Array, track: int, level: int) -> bool:
	var who := String(toon.get("name", "A toon"))
	var cog_name := String(suit.get("name", "cog"))
	if not hit:
		beats.append(_beat("%s's %s missed the %s." % [who, gag, cog_name], track, level, toon, suit, false, 0))
		return false
	var already := bool(suit.get("lured", false))
	_apply_lure_time(suit, level, acc)
	beats.append(_beat("%s's %s lured the %s." % [who, gag, cog_name], track, level, toon, suit, true, 0))
	_note_paid(beats.back(), suit, toon)
	_SNAP.mark(beats.back(), suit, _SNAP.strike(suit, track))
	_MANAGE.mark(fight, beats.back(), suit, _MANAGE.BARE)
	if already:
		return true
	var trap: Variant = suit.get("trap", {})
	if not (trap is Dictionary) or (trap as Dictionary).is_empty():
		return true
	var laid: Dictionary = trap
	var damage := int(laid.get("damage", 0))
	suit["trap"] = {}
	var struck := _SNAP.strike(suit, 1)
	damage = _SNAP.cut(struck, damage)
	var passed := _MANAGE.strike(fight, suit, 1)
	damage = _MANAGE.cut(passed, damage)
	var knew := _THINK.strike(suit, 1, int(laid.get("owner", 0)))
	damage = _THINK.cut(knew, damage)
	var soggy := _WET.strike(fight, suit, 1)
	damage = _WET.cut(soggy, damage)
	var beamed := _SPOT.strike(suit, 1)
	damage = _SPOT.cut(beamed, damage)
	var before_hp := int(suit.get("hp", 0))
	_hurt_cog(suit, damage, 1, bool(laid.get("card", false)))
	var removed := maxi(before_hp - int(suit.get("hp", 0)), 0) + int(suit.get("soaked", 0))
	var revived := _revive_suit(suit)
	if int(suit.get("lives", 0)) > 0:
		removed = int(suit["carried"])
	_SUMMARY.note(fight, int(laid.get("owner", 0)), String(laid.get("by", "")), removed, 0, 0)
	var line := "The %s hit the %s for %d damage." % [String(laid.get("gag", "trap")), cog_name, damage]
	if not revived and int(suit.get("hp", 0)) <= 0:
		line += " The %s is defeated." % cog_name
	var beat := _beat(line, 1, int(laid.get("level", 0)), toon, suit, true, damage)
	beat["attack"] = "spring"
	_SNAP.mark(beat, suit, struck)
	_MANAGE.mark(fight, beat, suit, passed)
	_THINK.mark(beat, knew)
	_WET.mark(beat, soggy)
	_SPOT.mark(beat, beamed)
	if revived:
		_note_rise(beat, suit)
	beats.append(beat)
	if bool(laid.get("credit", false)):
		_grant(fight, int(laid.get("owner", 0)), 1, int(laid.get("level", 0)), true)
	return true


func _heal(fight: Dictionary, toon: Dictionary, choice: Dictionary, gag: String, who: String, beats: Array) -> void:
	var track := int(choice.get("track", 0))
	var level := int(choice.get("level", 0))
	# __createToonTargetList. Nobody can use a Toon-Up on themselves, and one for the whole
	# group goes to everyone else.
	var group := ToonLoadout.affects_group(track, level)
	var patients: Array = []
	for body: Dictionary in fight["toons"]:
		if is_same(body, toon) or int(body.get("hp", 0)) <= 0 or bool(body.get("running", false)):
			continue
		if group or int(body.get("id", 0)) == int(choice.get("target", -1)):
			patients.append(body)
	if patients.is_empty():
		return
	var worth := float(_overclocked(fight, ToonLoadout.gag_damage(track, level, int(choice.get("exp", 0)), _buffed(fight, choice))))
	var rolled: Dictionary = _toon_hit(fight, choice, [])
	var hit: bool = bool(rolled["hit"])
	_note_hit(fight, track, level, int(choice.get("target", -1)), group, hit)
	# __calcToonAtkHp. A miss still does a fifth of its work, and the Toons share it evenly.
	worth *= float((fight.get("pet_help", {}) as Dictionary).get("toon_up", 1.0))
	var amount := int(worth * (1.0 if hit else 0.2) / patients.size())
	var healed_sum := 0
	var landed := false
	for item in patients:
		var patient: Dictionary = item
		var before := int(patient.get("hp", 0))
		if not hit:
			patient["hp"] = mini(before + amount, int(patient.get("max_hp", before)))
			var little := int(patient["hp"]) - before
			healed_sum += maxi(little, 0)
			var missed := _beat("%s's %s missed." % [who, gag], track, level, toon, {}, false, little, "")
			missed["toon_hp"] = int(patient["hp"])
			missed["toon_id"] = int(patient.get("id", 0))
			beats.append(missed)
			continue
		patient["hp"] = mini(before + amount, int(patient.get("max_hp", before)))
		var gained := int(patient.get("hp", 0)) - before
		healed_sum += maxi(gained, 0)
		var healed := _beat("%s used a %s and healed %d laff." % [who, gag, gained], track, level, toon, {}, true, gained, "")
		healed["toon_hp"] = int(patient.get("hp", 0))
		healed["toon_id"] = int(patient.get("id", 0))
		healed["cheered"] = _CROWD.cheer(fight, int(patient.get("id", 0)))
		_tag_surge(fight, healed, track)
		beats.append(healed)
		landed = true
	_SUMMARY.note(fight, int(toon.get("id", 0)), who, 0, healed_sum, 1)
	if landed:
		_grant(fight, int(toon.get("id", 0)), track, level)


## Organic and the street prop each add getDamageBonus. They do not stack.
func _buffed(fight: Dictionary, choice: Dictionary) -> bool:
	var track := int(choice.get("track", -1))
	return bool(choice.get("organic", false)) or int(fight.get("bonus", -1)) == track


## InteractivePropTrackBonusTerms. The number turns blue for a damaging bonus.
func _tag_surge(fight: Dictionary, beat: Dictionary, track: int) -> void:
	if int(fight.get("bonus", -1)) != track:
		return
	var word := ""
	if track == 0:
		word = "Super Toon-Up!"
	elif track == 4:
		word = "Super Throw!"
	elif track == 5:
		word = "Super Squirt!"
	if word != "":
		beat["surge"] = word


## BattleCalculatorAI.__calcToonAtkHit. One roll covers every target of the gag.
## The returned acc is the uncapped prop + experience + defense, which lure
## uses as its wake-up chance.
func _toon_hit(fight: Dictionary, choice: Dictionary, living: Array, npc := false) -> Dictionary:
	if bool(fight.get("sos_hit", false)):
		return {"hit": true, "acc": 100}
	var track := int(choice.get("track", -1))
	var level := int(choice.get("level", 0))
	var target := int(choice.get("target", -1))
	var group := ToonLoadout.affects_group(track, level)
	var defense := 0
	var num_lured := 0
	for item in living:
		var suit: Dictionary = item
		defense = mini(defense, -_suit_def(suit))
		if bool(suit.get("lured", false)):
			num_lured += 1
	var prop := ToonLoadout.gag_accuracy(track, level)
	if track == 2 and _buffed(fight, choice):
		prop = ToonLoadout.lure_organic_accuracy(level)
	var attack_acc := prop + _shared_exp(fight, choice, track) + defense
	var noted := _hit_list(fight)
	if not noted.is_empty() and track != ToonLoadout.TOON_UP:
		var prev: Dictionary = noted[noted.size() - 1]
		if int(prev.get("track", -2)) == track and _copies_previous(track, target, group, prev):
			return {"hit": bool(prev.get("hit", false)), "acc": attack_acc}
	var count := living.size()
	var all_lured := count > 0 and num_lured == count
	if track != 2 and track != ToonLoadout.TOON_UP:
		if track != 6 and all_lured:
			return {"hit": true, "acc": attack_acc}
		if track == 6 and all_lured:
			return {"hit": false, "acc": attack_acc}
	var acc := attack_acc + _prev_bonus(noted, track, target, group)
	if track != 2 and track != ToonLoadout.TOON_UP and track != 6 and count > 0 and not all_lured:
		acc += int(100.0 * float(num_lured) / float(count))
	if acc > 0:
		acc += int((fight.get("pet_help", {}) as Dictionary).get("hit", 0)) + _KNOW.more_hit(fight)
	if acc > _MAX_TOON_ACC:
		acc = _MAX_TOON_ACC
	# An SOS Toon rolls 0, so the gag hits whenever accuracy is above zero.
	var landed := acc > 0 if npc else randi_range(0, 99) < acc
	return {"hit": landed, "acc": attack_acc}


func _copies_previous(track: int, target: int, group: bool, prev: Dictionary) -> bool:
	if int(prev.get("target", -2)) == target:
		return true
	# A group lure copies the lure just before it. A single lure copies when
	# that cog was already lured by the previous group lure.
	if track != 2:
		return false
	if group:
		return true
	return bool(prev.get("group", false)) and bool(prev.get("hit", false))


func _shared_exp(fight: Dictionary, choice: Dictionary, track: int) -> int:
	var best := _exp_bonus(int(choice.get("exp", 0)), track)
	var target := int(choice.get("target", -1))
	var mine := int(choice.get("id", 0))
	for item in fight.get("choices", []):
		if not (item is Dictionary):
			continue
		var other: Dictionary = item
		if int(other.get("id", 0)) == mine or int(other.get("track", -1)) != track:
			continue
		if int(other.get("target", -2)) != target:
			continue
		best = maxi(best, _exp_bonus(int(other.get("exp", 0)), track))
	return best


static func knockback_bonus(track: int, damage: int, lured: bool) -> int:
	if damage <= 0 or not lured:
		return 0
	if track != ToonLoadout.THROW and track != ToonLoadout.SQUIRT:
		return 0
	return int(float(damage) * 0.5)


## The chance a gag hits one cog, or a whole group, before the round rolls.
static func hit_chance(track: int, level: int, organic: bool, the_exp: int, defense: int, lured_count: int, target_count: int) -> int:
	if track == 1:
		return 100
	var count := maxi(target_count, 1)
	var lured := clampi(lured_count, 0, count)
	var all_lured := lured == count
	if track == 6 and all_lured:
		return 0
	if track != 2 and track != ToonLoadout.TOON_UP and track != 6 and all_lured:
		return 100
	var prop := ToonLoadout.gag_accuracy(track, level)
	if track == 2 and organic:
		prop = ToonLoadout.lure_organic_accuracy(level)
	var acc := prop + exp_accuracy(the_exp, track) - maxi(defense, 0)
	if track != 2 and track != ToonLoadout.TOON_UP and track != 6 and not all_lured and lured > 0:
		acc += int(100.0 * float(lured) / float(count))
	return clampi(acc, 0, _MAX_TOON_ACC)


static func exp_accuracy(the_exp: int, track: int) -> int:
	var skill := 0
	for index in 7:
		if the_exp >= ToonLoadout.skill_at(track, index):
			skill = index
	var bonus := _EXP_BONUS[clampi(skill, 0, _EXP_BONUS.size() - 1)]
	if track == ToonLoadout.TOON_UP:
		bonus = int(bonus / 2)
	return bonus


static func suit_defense(code: String, actual: int) -> int:
	var row: Variant = _SUIT_DEF.get(code, [])
	if not (row is Array) or (row as Array).is_empty():
		return 0
	var values: Array = row
	var rel := clampi(actual - _cog_base(code) - 1, 0, 4)
	return int(values[clampi(rel, 0, values.size() - 1)])


static var _cog_bases: Dictionary = {}


static func _cog_base(code: String) -> int:
	if _cog_bases.is_empty() and FileAccess.file_exists("res://assets/cogs/attack_tables.json"):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cogs/attack_tables.json"))
		if parsed is Dictionary:
			for key in (parsed as Dictionary).keys():
				var body: Variant = (parsed as Dictionary)[key]
				if body is Dictionary:
					_cog_bases[String(key)] = int((body as Dictionary).get("base", 0))
	return int(_cog_bases.get(code, 0))


static func combo_extra(hits: int, base_total: int) -> int:
	if hits < 2 or base_total <= 0:
		return 0
	return int(ceil(float(base_total) * 20.0 / 100.0))


func _exp_bonus(the_exp: int, track: int) -> int:
	var level := 0
	for index in 7:
		if the_exp >= ToonLoadout.skill_at(track, index):
			level = index
	var bonus := _EXP_BONUS[clampi(level, 0, _EXP_BONUS.size() - 1)]
	if track == ToonLoadout.TOON_UP:
		bonus = int(bonus / 2)
	return bonus


func _suit_def(suit: Dictionary) -> int:
	var row: Variant = _SUIT_DEF.get(String(suit.get("code", "")), [])
	if not (row is Array) or (row as Array).is_empty():
		return 0
	var values: Array = row
	var index := _rel_level(suit)
	return int(values[clampi(index, 0, values.size() - 1)])


func _prev_bonus(noted: Array, track: int, target: int, group: bool) -> int:
	var count := 0
	for item in noted:
		if not (item is Dictionary):
			continue
		var prev: Dictionary = item
		if not bool(prev.get("hit", false)) or int(prev.get("track", -1)) == track:
			continue
		var prev_group := bool(prev.get("group", false))
		if group or prev_group or int(prev.get("target", -2)) == target:
			count += 1
	return _PREV_BONUS[mini(count, _PREV_BONUS.size() - 1)]


func _hit_list(fight: Dictionary) -> Array:
	var raw: Variant = fight.get("hits", [])
	if raw is Array:
		return raw
	return []


func _note_hit(fight: Dictionary, track: int, level: int, target: int, group: bool, hit: bool) -> void:
	var noted := _hit_list(fight)
	noted.append({
		"track": track,
		"level": level,
		"target": target,
		"group": group,
		"hit": hit,
	})
	fight["hits"] = noted


func _apply_lure_time(suit: Dictionary, level: int, acc: int) -> void:
	var rounds := _LURE_ROUNDS[clampi(level, 0, _LURE_ROUNDS.size() - 1)]
	var wake := 100 - acc * 2
	if bool(suit.get("lured", false)):
		suit["lure_max"] = int(suit.get("lure_max", rounds)) + rounds
		suit["lure_wake"] = mini(int(suit.get("lure_wake", wake)), wake)
		return
	_MINI.waste_order(suit)
	suit["lured"] = true
	suit["lure_round"] = -1
	suit["lure_max"] = rounds
	suit["lure_wake"] = wake


func _clear_lure(suit: Dictionary) -> void:
	suit["lured"] = false
	suit.erase("lure_round")
	suit.erase("lure_max")
	suit.erase("lure_wake")


## The round the lure lands does not wake the cog. Later rounds can, and the
## chance is 100 minus twice the lure's accuracy.
func _age_lures(fight: Dictionary) -> void:
	for item in fight.get("cogs", []):
		if not (item is Dictionary):
			continue
		var suit: Dictionary = item
		if int(suit.get("hp", 0)) <= 0 or not bool(suit.get("lured", false)):
			continue
		var the_round := int(suit.get("lure_round", -1)) + 1
		suit["lure_round"] = the_round
		if the_round >= int(suit.get("lure_max", 1)):
			_clear_lure(suit)
		elif the_round > 0 and randi_range(0, 99) < int(suit.get("lure_wake", 0)):
			_clear_lure(suit)


## SuitBattleGlobals.getSuitAttack. The printed level is getActualLevel, so the
## table index is that level minus the cog's base level, minus one.
func _attack_row(code: String) -> Dictionary:
	CogRules.note_shared(ToonNet.latest("dev:rules"))
	var edited := CogRules.attack_for(code)
	if not edited.is_empty():
		return edited
	var shipped: Variant = _attack_tables.get(code, {})
	if shipped is Dictionary:
		return shipped
	return {}


## A v3.0 on its last life fights with lasers, whatever Cog it used to be.
func _attacks_of(suit: Dictionary) -> Dictionary:
	if _on_lasers(suit):
		return ProtoMoves.LASER
	return _attack_row(String(suit.get("code", "")))


func _on_lasers(suit: Dictionary) -> bool:
	return bool(suit.get("laser", false)) and int(suit.get("version", 0)) >= 3


## Which of its five levels a Cog is on, for how often it hits and dodges. Those stop changing
## at the fifth.
func _rel_level(suit: Dictionary) -> int:
	var table := _attacks_of(suit)
	var base := int(table.get("base", 0))
	return clampi(int(suit.get("level", 1)) - base - 1, 0, 4)


func _table_at(row: Array, index: int) -> int:
	if row.is_empty():
		return 0
	return int(row[clampi(index, 0, row.size() - 1)])


## Damage keeps growing after the Cog's fifth level, and shrinks below its first one.
func _attack_damage(suit: Dictionary, attack: Dictionary) -> int:
	var past := int(suit.get("level", 1)) - int(_attacks_of(suit).get("base", 0)) - 1
	var hit := _COG_LEVELS.hit(attack.get("hp", []), past, not _on_lasers(suit))
	var share := _boss_share(suit)
	return hit if share <= 1.0 else maxi(roundi(hit * share), 1)


## How much harder the boss of a facility hits than its own Cog would, so that it is never
## softer than the top Cog of its department at the same level.
func _boss_share(suit: Dictionary) -> float:
	if not _MINI.is_facility_boss(suit) or _on_lasers(suit):
		return 1.0
	var level := int(suit.get("level", 1))
	var own := _usual_hit(String(suit.get("code", "")), level)
	var top := _usual_hit(String(_TOP_COGS.get(String(suit.get("dept", "")), "")), level)
	return maxf(top / own, 1.0) if own > 0.0 else 1.0


## The average hit of a Cog's attacks at this level, by how often it uses each one.
func _usual_hit(code: String, level: int) -> float:
	var table := _attack_row(code)
	var past := level - int(table.get("base", 0)) - 1
	var sum := 0.0
	var all := 0.0
	for attack: Dictionary in table.get("attacks", []):
		var often := float(_table_at(attack.get("freq", []), clampi(past, 0, 4)))
		sum += often * _COG_LEVELS.hit(attack.get("hp", []), past)
		all += often
	return sum / all if all > 0.0 else 0.0


## pickSuitAttack rolls 0-99 against the frequency column for this level.
func _pick_attack(suit: Dictionary) -> Dictionary:
	var table := _attacks_of(suit)
	var attacks: Array = table.get("attacks", [])
	if attacks.is_empty():
		return {}
	var rel := _rel_level(suit)
	var roll := randi_range(0, 99)
	var count := 0
	var chosen: Dictionary = attacks[attacks.size() - 1]
	for item in attacks:
		if not (item is Dictionary):
			continue
		var attack: Dictionary = item
		count += _table_at(attack.get("freq", []), rel)
		if roll < count:
			chosen = attack
			break
	return chosen


func _suit_attack(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var living: Array = []
	for item in fight["toons"]:
		var candidate: Dictionary = item
		if int(candidate.get("hp", 0)) > 0 and not bool(candidate.get("running", false)):
			living.append(candidate)
	if living.is_empty():
		return
	var attack := _pick_attack(suit)
	var rel := _rel_level(suit)
	var damage := _attack_damage(suit, attack)
	var accuracy := _table_at(attack.get("acc", []), rel)
	if attack.is_empty():
		damage = (int(suit.get("level", 1)) + 1) * 2
		accuracy = 75
	accuracy -= int((fight.get("pet_help", {}) as Dictionary).get("dodge", 0))
	damage = _weighed(suit, damage)
	var overtime := _MINI.on_overtime(fight, suit)
	if overtime:
		damage = ceili(float(damage) * _MINI.OVERTIME)
	var cog_name := String(suit.get("name", "cog"))
	var title := String(attack.get("name", "Glower Power!"))
	var anim := String(attack.get("anim", "glower"))
	var targets: Array = living
	if not bool(attack.get("group", false)):
		targets = [living[randi() % living.size()]]
		var help: Dictionary = fight.get("pet_help", {})
		if help.has("decoy"):
			# One Cog falls for the doodle that played dead.
			for candidate: Dictionary in living:
				if int(candidate.get("id", 0)) == int(help["decoy"]):
					targets = [candidate]
			help.erase("decoy")
	var victims: Array = []
	var any_hit := false
	var any_died := false
	var taken := 0
	for item in targets:
		var victim: Dictionary = item
		var landed := randi_range(0, 99) < accuracy
		if bool(fight.get("sos_miss", false)):
			landed = false
		var row := {
			"id": int(victim.get("id", 0)),
			"name": String(victim.get("name", "a toon")),
			"hit": landed,
			"damage": 0,
			"hp": int(victim.get("hp", 0)),
			"died": false,
		}
		if landed:
			any_hit = true
			var laff := int(victim.get("hp", 0))
			_hurt_toon(fight, victim, damage, row)
			taken += laff - int(victim.get("hp", 0))
			any_died = any_died or bool(row["died"])
		victims.append(row)
	var first: Dictionary = victims[0]
	var line := "The %s used %s" % [cog_name, title]
	if victims.size() == 1 and bool(first.get("hit", false)):
		line = "The %s used %s on %s for %d damage." % [cog_name, title, String(first.get("name", "a toon")), int(first.get("damage", 0))]
		if bool(first.get("died", false)):
			line += " %s is sad." % String(first.get("name", "A toon"))
	elif victims.size() == 1:
		line = "%s dodged the %s." % [String(first.get("name", "A toon")), cog_name]
	var beat := {
		"text": _one_the(line),
		"kind": "cog",
		"hit": any_hit,
		"damage": damage,
		"cog": int(suit.get("id", 0)),
		"toon": int(first.get("id", 0)),
		"anim": anim,
		"attack": title,
		"said": _SCENES.attack_line(suit) if not _SCENES.of(suit).is_empty() else _attack_line(title),
		"died": any_died,
		"victims": victims,
	}
	if overtime:
		# The clock goes when the attack lands.
		beat["overtime"] = false
		beat["alarm"] = true
		beat["banner"] = "50% more damage!"
	else:
		_SPOT.attacked(suit, beat, taken)
	beats.append(beat)


## What a Cog's hit really does: half when it is shrunk, and more from a Hard Mode mini-boss
## or a Redline that has warmed up.
func _weighed(suit: Dictionary, damage: int) -> int:
	var most := float(damage) * (_HARD_HITS if bool(suit.get("harder", false)) else 1.0)
	return ceili(most * (0.5 if bool(suit.get("shrunk", false)) else 1.0) * _SPOT.heat(suit) - 0.001)


## Every Short Fuse that was beaten this round goes off, unless Squirt put it out.
func _burst_fuses(fight: Dictionary, suits: Array, beats: Array) -> void:
	for suit: Dictionary in suits:
		if not _SPOT.is_lit(suit):
			continue
		suit["spent"] = true
		if _SPOT.put_out(suit):
			for index in range(beats.size() - 1, -1, -1):
				var last: Dictionary = beats[index]
				if int(last.get("cog", 0)) == int(suit.get("id", 0)) and int(last.get("track", -1)) == ToonLoadout.SQUIRT:
					last["banner"] = "You put the fuse out!"
					last["beamed"] = _SPOT.KINDS[_SPOT.SHORT_FUSE]
					last["doused"] = true
					break
			continue
		var rows: Array = []
		var most := 0
		for member: Dictionary in fight["toons"]:
			var laff := int(member.get("hp", 0))
			if laff <= 0 or bool(member.get("running", false)):
				continue
			var damage := _SPOT.burst_damage(suit, laff)
			most = maxi(most, damage)
			var row := {"id": int(member.get("id", 0)), "name": String(member.get("name", "a toon")), "hit": true, "damage": 0, "hp": laff, "died": false}
			_hurt_toon(fight, member, damage, row)
			rows.append(row)
		if rows.is_empty():
			continue
		beats.append({
			"kind": "burst", "attack": "Short Fuse", "cog": int(suit.get("id", 0)), "toon": int((rows[0] as Dictionary)["id"]),
			"text": "The Short Fuse burst, and every Toon lost up to %d Laff!" % most, "banner": "Look out! Squirt puts its fuse out.",
			"beamed": _SPOT.KINDS[_SPOT.SHORT_FUSE],
			"hit": true, "damage": most, "died": false, "victims": rows,
			"at": suit.get("slot", [0.0, 0.0, 0.0]),
		})


## Takes the damage off a Toon and writes down how it went.
func _hurt_toon(fight: Dictionary, victim: Dictionary, damage: int, row: Dictionary) -> void:
	if int(fight.get("building", 0)) != 0 or _facility_slug(String(fight.get("slug", ""))) or String(fight.get("slug", "")).begins_with("boss_"):
		damage = _KNOW.last_laugh(fight, victim, damage, row)
	victim["hp"] = maxi(int(victim.get("hp", 0)) - damage, 0)
	row["damage"] = damage
	row["hp"] = int(victim.get("hp", 0))
	row["died"] = int(victim.get("hp", 0)) <= 0
	if bool(row["died"]):
		if fight.has("facts"):
			fight["facts"]["sad"] = true
		_forfeit(fight, victim)
		ToonNet.persist_zero_gags(_avatar(victim))


## The Groundbreaker's wrecking ball. It hits every Toon, or him when he was washed out.
func _wreck(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var who := String(suit.get("name", "The Groundbreaker"))
	var beat := {"kind": "wreck", "attack": _GROUND.BALL_NAME, "cog": int(suit.get("id", 0)), "toon": 0, "hit": true, "died": false}
	if bool(suit.get("washed", false)):
		var self_hit := _GROUND.ball_self(suit)
		_hurt_cog(suit, self_hit)
		beat["damage"] = self_hit
		beat["cog_hp"] = int(suit.get("hp", 0))
		_note_farewell(beat, suit)
		beat["text"] = "The wrecking ball hit %s for %d damage!" % [who.replace("The ", "the "), self_hit]
		beat["banner"] = "It hit him instead!"
		beat["said"] = _SCENES.any_line(suit, "ouch")
		beats.append(beat)
		return
	var victims: Array = []
	for member: Dictionary in fight["toons"]:
		if int(member.get("hp", 0)) > 0 and not bool(member.get("running", false)):
			victims.append(member)
	if victims.is_empty():
		return
	var damage := _GROUND.ball_damage(suit, victims.size())
	damage = _weighed(suit, damage)
	_hit_everyone(fight, victims, damage, beat)
	var lands := bool(beat["hit"])
	beat["text"] = "The wrecking ball hit every Toon for %d damage!" % damage if lands else "The wrecking ball missed the Toons."
	beat["banner"] = "The wrecking ball!" if lands else "It missed!"
	beat["said"] = _SCENES.any_line(suit, "swings")
	beats.append(beat)


## The Metronome's loud note. It hits every Toon, unless they threw him off the beat.
func _loud_note(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var beat := _BEAT.play(suit)
	if String(beat["kind"]) != "loud":
		beats.append(beat)
		return
	var victims: Array = (fight["toons"] as Array).filter(func(member: Dictionary) -> bool: return int(member.get("hp", 0)) > 0 and not bool(member.get("running", false)))
	if victims.is_empty():
		return
	var damage := _BEAT.note_damage(suit, victims.size())
	damage = _weighed(suit, damage)
	_hit_everyone(fight, victims, damage, beat)
	var lands := bool(beat["hit"])
	beat["text"] = "The loud note hit every Toon for %d damage!" % damage if lands else "The loud note missed the Toons."
	beat["banner"] = "Everyone's ears are ringing!" if lands else "It missed!"
	beats.append(beat)


## The Critic's Final Verdict. It hits every Toon, unless they had it thrown out.
func _final_verdict(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var beat := _CROWD.rule(suit)
	if String(beat["kind"]) != "verdict":
		beats.append(beat)
		return
	var victims: Array = (fight["toons"] as Array).filter(func(member: Dictionary) -> bool: return int(member.get("hp", 0)) > 0 and not bool(member.get("running", false)))
	if victims.is_empty():
		return
	var damage := _CROWD.verdict_damage(suit, victims.size())
	damage = _weighed(suit, damage)
	_hit_everyone(fight, victims, damage, beat)
	var lands := bool(beat["hit"])
	beat["text"] = "The Final Verdict hit every Toon for %d damage!" % damage if lands else "The Final Verdict missed the Toons."
	beat["banner"] = "He panned the whole show!" if lands else "It missed!"
	beats.append(beat)


## The Night Auditor collects from the Toon who did not pay.
func _collect(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var toon := _NIGHT.debtor(fight)
	var beat := _NIGHT.collect(suit)
	var damage := _NIGHT.bill(suit)
	damage = _weighed(suit, damage)
	_hit_everyone(fight, [toon], damage, beat)
	var who := String(toon.get("name", "A Toon"))
	var lands := bool(beat["hit"])
	beat["text"] = "%s didn't pay, and the bill hit for %d damage!" % [who, damage] if lands else "The bill missed %s." % who
	beat["banner"] = "%s didn't pay in time!" % who if lands else "It missed!"
	beats.append(beat)


## The Abominable Lawbot lets his breath out. It hits every Toon.
func _blizzard(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var victims: Array = (fight["toons"] as Array).filter(func(member: Dictionary) -> bool: return int(member.get("hp", 0)) > 0 and not bool(member.get("running", false)))
	if victims.is_empty():
		return
	var damage := _SNAP.blizzard_damage(fight)
	damage = _weighed(suit, damage)
	var beat := _SNAP.blow(suit)
	_hit_everyone(fight, victims, damage, beat)
	var lands := bool(beat["hit"])
	beat["text"] = "The blizzard hit every Toon for %d damage!" % damage if lands else "The blizzard missed the Toons."
	beat["banner"] = "Everybody is frozen stiff!" if lands else "It missed!"
	beats.append(beat)


## The tree comes down on every Toon, unless they have hit the Branch Manager hard enough.
func _fell_tree(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var victims: Array = (fight["toons"] as Array).filter(func(member: Dictionary) -> bool: return int(member.get("hp", 0)) > 0 and not bool(member.get("running", false)))
	if victims.is_empty():
		return
	if _MANAGE.drops_it(fight, suit):
		beats.append(_MANAGE.drop(suit))
		return
	var damage := _MANAGE.tree_damage(fight)
	damage = _weighed(suit, damage)
	var beat := _MANAGE.fell(suit)
	_hit_everyone(fight, victims, damage, beat)
	var lands := bool(beat["hit"])
	beat["text"] = "The tree hit every Toon for %d damage!" % damage if lands else "The tree fell next to the Toons."
	beat["banner"] = "It landed on everybody!" if lands else "It missed!"
	beats.append(beat)


## Lightning hits every Toon who did what the Mastermind thought. When nobody did, he blows a fuse.
func _brainstorm(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var victims := _THINK.predictable(fight, suit)
	if victims.is_empty():
		if (fight["toons"] as Array).any(func(member: Dictionary) -> bool: return int(member.get("hp", 0)) > 0):
			beats.append(_THINK.blow_fuse(fight, suit))
		return
	var damage := _THINK.lightning_damage(fight)
	damage = _weighed(suit, damage)
	var beat := _THINK.lightning(suit)
	_hit_everyone(fight, victims, damage, beat)
	var names: PackedStringArray = []
	for victim: Dictionary in victims:
		names.append(String(victim.get("name", "a Toon")))
	var lands := bool(beat["hit"])
	beat["text"] = "The lightning hit %s for %d damage!" % [", ".join(names), damage] if lands else "The lightning missed!"
	beat["banner"] = ("He knew what %s would do!" % " and ".join(names) if names.size() < 3 else "He knew what you would do!") if lands else "It missed!"
	beats.append(beat)


## The Wet Blanket's bath comes down on every Toon, or over him when a Sound or Drop gag has hit him.
func _cold_shower(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var victims: Array = (fight["toons"] as Array).filter(func(member: Dictionary) -> bool: return int(member.get("hp", 0)) > 0 and not bool(member.get("running", false)))
	if victims.is_empty():
		return
	if _WET.bonked(suit):
		beats.append(_WET.tip(fight, suit))
		return
	var damage := _WET.bath_damage(fight)
	damage = _weighed(suit, damage)
	var beat := _WET.pour(suit)
	_hit_everyone(fight, victims, damage, beat)
	var lands := bool(beat["hit"])
	beat["text"] = "The cold bath hit every Toon for %d damage!" % damage if lands else "The bath came down next to the Toons."
	beat["banner"] = "Everybody is soaked!" if lands else "It missed!"
	beats.append(beat)


## The Clean Sweep has dust, and no room for another Cog.
func _clean_sweep(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var victims: Array = (fight["toons"] as Array).filter(func(member: Dictionary) -> bool: return int(member.get("hp", 0)) > 0 and not bool(member.get("running", false)))
	if victims.is_empty():
		return
	var damage := _weighed(suit, _DUST.sweep_damage(fight))
	var beat := _DUST.sweep_out(fight, suit)
	_hit_everyone(fight, victims, damage, beat)
	var lands := bool(beat["hit"])
	beat["text"] = "The dust hit every Toon for %d damage!" % damage if lands else "The dust went past the Toons."
	beat["banner"] = "He swept all of it at the Toons!" if lands else "It missed!"
	beats.append(beat)


## The Pressure Point's gauge is full, and all of it comes out at once.
func _let_off_steam(fight: Dictionary, suit: Dictionary, beats: Array) -> void:
	var victims: Array = (fight["toons"] as Array).filter(func(member: Dictionary) -> bool: return int(member.get("hp", 0)) > 0 and not bool(member.get("running", false)))
	if victims.is_empty():
		return
	var damage := _weighed(suit, _HEAT.steam_damage(fight))
	var beat := _HEAT.let_off(suit)
	_hit_everyone(fight, victims, damage, beat)
	var lands := bool(beat["hit"])
	beat["text"] = "The steam hit every Toon for %d damage!" % damage if lands else "The steam went over the Toons."
	beat["banner"] = "He let off all of his steam!" if lands else "It missed!"
	beats.append(beat)


## One hit of the same size on every one of these Toons.
func _hit_everyone(fight: Dictionary, victims: Array, damage: int, beat: Dictionary) -> void:
	var lands := not bool(fight.get("sos_miss", false))
	var rows: Array = []
	for victim: Dictionary in victims:
		var row := {"id": int(victim.get("id", 0)), "name": String(victim.get("name", "a toon")), "hit": lands, "damage": 0, "hp": int(victim.get("hp", 0)), "died": false}
		if lands:
			_hurt_toon(fight, victim, damage, row)
			if bool(row["died"]):
				beat["died"] = true
		rows.append(row)
	beat["hit"] = lands
	beat["damage"] = damage if lands else 0
	beat["victims"] = rows
	beat["toon"] = int((rows[0] as Dictionary)["id"])


func _finish_movie(fight: Dictionary) -> void:
	var cogs: Array = fight["cogs"]
	var total_hp := 0
	var total_max := 0
	for item in cogs:
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		cog.erase("late")
		total_max += int(cog.get("max_hp", cog.get("hp", 0)))
		if int(cog.get("hp", 0)) > 0:
			total_hp += int(cog.get("hp", 0))
	# DistributedSuitInteriorAI.__handleRoundDone counts every Cog that has fought here, beaten
	# ones too. It divides whole numbers, so any damage at all makes this 100 percent.
	fight["hurt"] = 100.0 if total_hp < total_max + int(fight.get("fallen_max", 0)) else 0.0
	var kept: Array = []
	var traffic := get_parent()
	var factory := _factory_slug(String(fight.get("slug", "")))
	var mint := _TRIPS.kind_of(String(fight.get("slug", ""))) == "mint"
	var boss_down := bool(fight.get("boss_down", false))
	for item in cogs:
		var cog: Dictionary = item
		if int(cog.get("hp", 0)) <= 0:
			fight["fallen_max"] = int(fight.get("fallen_max", 0)) + int(cog.get("max_hp", 0))
			if fight.has("facts") and _is_mini_boss(cog):
				fight["facts"]["finish"] = -1 if bool(cog.get("by_card", false)) else int(cog.get("killed_track", -1))
			if _facility_slug(String(fight.get("slug", ""))):
				if bool(cog.get("boss", false)):
					boss_down = true
				var spoils: Array = fight.get("spoils", [])
				spoils.append({
					"henchman": bool(cog.get("henchman", false)),
					"dept": String(cog.get("dept", "")),
					"level": int(cog.get("level", 1)),
					"v2": _cog_v2(cog),
					"virtual": bool(cog.get("virtual", false)),
				})
				fight["spoils"] = spoils
			if int(fight.get("building", 0)) == 0 and not _facility_slug(String(fight.get("slug", ""))) and not fight.has("boss_round") and not String(fight.get("slug", "")) in _HENCHMEN.HOME_STREETS:
				_HOLIDAYS.note_cog(int(fight.get("district", 0)), String(cog.get("code", "")), bool(cog.get("skeleton", false)) and not _cog_v2(cog), int(cog.get("level", 1)), bool(cog.get("henchman", false)))
			if _pays_promotion(String(fight.get("slug", ""))):
				var pile: Array = fight.get("merits", [])
				pile.append({
					"henchman": bool(cog.get("henchman", false)),
					"dept": String(cog.get("dept", "")),
					"level": int(cog.get("level", 1)),
					"v2": _cog_v2(cog),
					"virtual": bool(cog.get("virtual", false)),
				})
				fight["merits"] = pile
			if traffic != null and traffic.has_method("dismiss_cog"):
				traffic.call("dismiss_cog", int(fight.get("district", 0)), String(fight.get("slug", "")), int(cog.get("id", 0)))
			continue
		kept.append(cog)
		if traffic != null and traffic.has_method("park_cog"):
			traffic.call("park_cog", int(fight.get("district", 0)), String(fight.get("slug", "")), int(cog.get("id", 0)), cog.get("slot", []))
	fight["cogs"] = kept
	# The queue behind the line steps in when the gags come up. With nobody else left, all of it
	# is brought in right now, and the round waits until they are here.
	if kept.is_empty():
		for late: Dictionary in fight.get("coming", []):
			_step_in(fight, late)
		fight.erase("coming")
	fight["boss_down"] = boss_down
	var toons: Array = []
	for member in fight["toons"]:
		var toon: Dictionary = member
		if int(toon.get("hp", 0)) <= 0:
			toon["hp"] = 0
			ToonNet.persist_zero_gags(_avatar(toon), true)
		else:
			toons.append(toon)
		_persist_one(toon)
	fight["toons"] = toons
	# localMovieDone only gives up when nobody is left at all, not even a Toon who is still joining.
	var carry_on := toons.is_empty() and not (fight.get("joiners", []) as Array).is_empty() \
			and not (kept.is_empty() and (fight.get("reserves", []) as Array).is_empty())
	if factory and boss_down and kept.is_empty() and not toons.is_empty():
		fight["factory_won"] = true
	if mint and boss_down and kept.is_empty() and not toons.is_empty():
		fight["mint_won"] = true
	if boss_down and kept.is_empty() and (fight.get("reserves", []) as Array).is_empty() and not toons.is_empty() and _TRIPS.kind_of(String(fight.get("slug", ""))) == "blueprint":
		fight["hall_won"] = true
	if boss_down and kept.is_empty() and not toons.is_empty() and _TRIPS.kind_of(String(fight.get("slug", ""))) == "office":
		fight["office_won"] = true
	if _CROWD.on(fight) and not toons.is_empty():
		_next_act(fight, kept)
	_place(fight)
	var building := int(fight.get("building", 0))
	if toons.is_empty() and not carry_on:
		fight["merits"] = []
		if building != 0:
			_floor_bank.erase(_bank_key(fight))
			_close_fight(fight)
			return
		if not kept.is_empty():
			# DistributedSuitAI.resume. Nobody won, so there is no reward.
			_close_fight(fight)
			_cogs_dance(fight)
			return
		_open_reward(fight, toons)
		return
	if _join_reserves(fight, kept):
		return
	if kept.is_empty():
		if building != 0 and not bool(fight.get("final_floor", false)):
			_stash_floor(fight)
			_open_floor_clear(fight)
			return
		if building != 0:
			_pour_bank(fight)
		_open_reward(fight, toons)
		return
	fight["round"] = int(fight.get("round", 1)) + 1
	_begin_input(fight)


func _open_reward(fight: Dictionary, toons: Array) -> void:
	_KNOW.win(fight)
	_persist_laff(fight)
	fight["floor_clear"] = false
	# removeInactiveLocalToon. Who was not in the line yet is let go, and is not paid.
	fight.erase("joiners")
	_publish_merits(fight)
	fight["reward_rows"] = _reward_rows(fight, toons)
	fight["state"] = "reward"
	# Street, Cog HQ, and cog building battles all show the gag experience card,
	# so they wait for every toon to finish it (or REWARD_TIME). A boss floor
	# only dances here. DistributedBattleFinal's card waits for the boss reward.
	var boss_floor := _boss_card_waits(String(fight.get("slug", "")))
	fight["left"] = FLOOR_REWARD_TIME if boss_floor else REWARD_TIME
	fight["finished"] = []
	fight["beats"] = []
	fight["seq"] = int(fight.get("seq", 0)) + 1
	_mark(fight)


## DistributedBattleBldg.enterReward. The experience card waits for the top floor.
func _open_floor_clear(fight: Dictionary) -> void:
	_KNOW.win(fight)
	_persist_laff(fight)
	fight["floor_clear"] = true
	_publish_merits(fight)
	fight["reward_rows"] = []
	fight["state"] = "reward"
	fight["left"] = FLOOR_REWARD_TIME
	fight["finished"] = []
	fight["beats"] = []
	fight["seq"] = int(fight.get("seq", 0)) + 1
	_mark(fight)


func _close_fight(fight: Dictionary) -> void:
	fight["state"] = "gone"
	fight.erase("joiners")
	fight["beats"] = []
	fight["seq"] = int(fight.get("seq", 0)) + 1
	_mark(fight)


## DistributedSuitAI.resume: a cog left standing when the toons flee or go sad
## does its victory dance, then flies away.
func _cogs_dance(fight: Dictionary) -> void:
	if int(fight.get("building", 0)) != 0:
		return
	var traffic := get_parent()
	if traffic == null or not traffic.has_method("dance_cog"):
		return
	for item in fight.get("cogs", []):
		var cog: Dictionary = item
		if int(cog.get("hp", 0)) > 0:
			traffic.call("dance_cog", int(fight.get("district", 0)), String(fight.get("slug", "")), int(cog.get("id", 0)), cog.get("slot", []))
	for cog: Dictionary in fight.get("coming", []):
		traffic.call("dance_cog", int(fight.get("district", 0)), String(fight.get("slug", "")), int(cog.get("id", 0)), _queue_spot(cog))
	fight.erase("coming")


## Two streets can both have a building with this number, and so can two districts.
func _bank_key(fight: Dictionary) -> String:
	return "%d:%s:%d" % [int(fight.get("district", 0)), String(fight.get("slug", "")), int(fight.get("building", 0))]


func _stash_floor(fight: Dictionary) -> void:
	if int(fight.get("building", 0)) == 0:
		return
	var bank_key := _bank_key(fight)
	var bank: Dictionary = _floor_bank.get(bank_key, {})
	var skill: Dictionary = fight.get("skill", {})
	for key in skill.keys():
		bank[str(key)] = _sum_tracks(bank.get(str(key), []), skill[key])
	_floor_bank[bank_key] = bank


func _pour_bank(fight: Dictionary) -> void:
	var bank_key := _bank_key(fight)
	if not _floor_bank.has(bank_key):
		return
	var bank: Dictionary = _floor_bank[bank_key]
	_floor_bank.erase(bank_key)
	var skill: Dictionary = fight.get("skill", {})
	for key in bank.keys():
		skill[str(key)] = _sum_tracks(skill.get(str(key), []), bank[key])
	fight["skill"] = skill


func _pour_toon(fight: Dictionary, peer: int) -> void:
	var bank_key := _bank_key(fight)
	if not _floor_bank.has(bank_key):
		return
	var bank: Dictionary = _floor_bank[bank_key]
	var key := str(peer)
	if not bank.has(key):
		return
	var skill: Dictionary = fight.get("skill", {})
	skill[key] = _sum_tracks(skill.get(key, []), bank[key])
	fight["skill"] = skill
	bank.erase(key)
	_floor_bank[bank_key] = bank


func _sum_tracks(have: Variant, extra: Variant) -> Array:
	var left: Array = have if have is Array else []
	var right: Array = extra if extra is Array else []
	var sum: Array = []
	for track in ToonLoadout.TRACK_COUNT:
		var a := float(left[track]) if track < left.size() else 0.0
		var b := float(right[track]) if track < right.size() else 0.0
		sum.append(a + b)
	return sum


## DistributedSuitInteriorAI.__handleRoundDone. The reserves come as soon as the Cogs here have
## been hurt at all, as many as fit in a line of 4. See "hurt" in _finish_movie.
func _join_reserves(fight: Dictionary, kept: Array) -> bool:
	_NIGHT.send_home(fight)
	_SNAP.send_home(fight)
	_MANAGE.send_home(fight)
	_THINK.send_home(fight)
	_WET.send_home(fight)
	_HEAT.send_home(fight)
	_DUST.send_home(fight)
	fight.erase("growing")
	var reserves: Array = fight.get("reserves", [])
	var show := _CROWD.on(fight)
	if not show and (reserves.is_empty() or kept.size() >= MAX_COGS):
		return false
	var wave := bool(fight.get("wave", false))
	if wave and int(fight.get("boss_round", 0)) == 0 and kept.size() > 1:
		return false
	var hurt := float(fight.get("hurt", 0.0))
	var joining: Array = []
	# Task Cogs come one wave at a time, each when the last one has been beaten.
	# in_turn is a mini-boss's room, where they come out of the elevator the usual way.
	var waves := fight.has("waves") or fight.has("in_turn")
	var next_wave := 99
	if waves:
		for item: Variant in reserves:
			if not _NIGHT.waits_for_dark(item as Dictionary) and not _SNAP.waits(item as Dictionary) and not _MANAGE.waits(item as Dictionary) and not _THINK.waits(item as Dictionary) and not _WET.waits(item as Dictionary) and not _HEAT.waits(item as Dictionary) and not _DUST.waits(item as Dictionary):
				next_wave = mini(next_wave, int((item as Dictionary)["wave"]))
	var stay: Array = []
	for item in reserves:
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		var comes := float(cog.get("join", 100)) <= hurt
		if waves:
			comes = int(cog["wave"]) == next_wave and (next_wave == 0 or kept.is_empty())
			if _NIGHT.waits_for_dark(cog):
				comes = _NIGHT.dark_comes(fight)
			if _SNAP.waits(cog):
				comes = _SNAP.comes(fight)
			if _MANAGE.waits(cog):
				comes = _MANAGE.comes(fight)
			if _THINK.waits(cog):
				comes = _THINK.comes(fight, cog)
			if _WET.waits(cog):
				comes = _WET.comes(fight)
			if _HEAT.waits(cog):
				comes = _HEAT.comes(fight)
			if _DUST.waits(cog):
				comes = _DUST.comes(fight)
		if comes and kept.size() + joining.size() < MAX_COGS:
			joining.append(cog)
		else:
			stay.append(cog)
	# The two sides of a boss battle share this list, so it is changed in place.
	if show:
		joining = _CROWD.next_cogs(fight, kept, (_backstage[int(fight["id"])] as Dictionary)["acts"], reserves)
	else:
		reserves.assign(stay)
	var descends := show and bool(fight.get("comes_down", false))
	fight.erase("comes_down")
	if joining.is_empty() and not descends:
		return false
	var indoors := int(fight.get("building", 0)) != 0
	if indoors:
		# The suits already on the floor keep their marks until the elevator opens.
		for item in fight.get("cogs", []):
			if not (item is Dictionary):
				continue
			var standing: Dictionary = item
			standing["from"] = standing.get("slot", standing.get("from", []))
			if standing.has("h"):
				standing["from_h"] = float(standing["h"])
	var ids: Array = []
	for cog in joining:
		_add_cog(fight, cog)
		ids.append(int((cog as Dictionary).get("id", 0)))
	if descends:
		ids.push_front(int(_CROWD.critic(fight).get("id", 0)))
	if show and _CROWD.stage(fight) == _CROWD.FINALE and not joining.is_empty():
		_throw_back(fight)
	fight["joining"] = ids
	_DUST.arrives(fight, joining)
	_place(fight)
	if not joining.is_empty() and joining.all(func(cog: Dictionary) -> bool: return cog.has("in_tube") or _DUST.waits(cog)):
		# These come up out of the ground, each in its own place in the line.
		fight["growing"] = true
		for cog: Dictionary in fight.get("cogs", []):
			if int(cog.get("id", 0)) in ids:
				cog["from"] = cog["slot"]
	fight["state"] = "reserves"
	# SuitTimings.fromSky, then one second between each suit. Waiter and diner
	# reserves fly in. A building floor opens the far elevator, holds them
	# inside, then walks them out to the line.
	var span := 3.0
	var hold := 0.0
	var slug := String(fight.get("slug", ""))
	if bool(fight.get("flying", false)):
		# They get up out of their seats and fly over, one second apart.
		var star := _SCENES.arriving(fight)
		hold = 0.0 if star.is_empty() else float(_SCENES.of(star)["entrance"])
		fight["flight_at"] = hold
		span = hold + StreetCog.ACROSS + float(maxi(ids.size() - 1, 0)) * StreetCog.ACROSS_GAP
		# The Toons don't get to pick a gag before everyone has landed.
		hold = 0.0
	elif indoors:
		# openTime plus SUIT_HOLD_ELEVATOR_TIME. The doors then wait
		# SUIT_LEAVE_ELEVATOR_TIME and take closeTime to shut.
		hold = 3.0
		var star := _SCENES.arriving(fight)
		if bool(fight.get("growing", false)):
			hold = 0.0
		if not star.is_empty():
			# A mini-boss has a scene of its own before it walks out.
			hold = float(_SCENES.of(star)["entrance"])
		var walk := 0.1
		var starts := _queue_route(fight, ids)
		for item in fight.get("cogs", []):
			if not (item is Dictionary):
				continue
			var row: Dictionary = item
			if row.has("route"):
				walk = maxf(walk, float(row["route_long"]) / SUIT_SPEED)
				continue
			row["starts"] = starts
			walk = maxf(walk, starts + _flat(_point(row.get("from", [])), _point(row.get("slot", []))) / SUIT_SPEED)
		span = hold + maxf(walk, 4.0)
		if bool(fight.get("growing", false)):
			span = _DUST.RISE_SECONDS if joining.any(func(cog: Dictionary) -> bool: return _DUST.waits(cog)) else _THINK.GROW_SECONDS
	elif wave:
		_queue_behind(fight, ids)
		# They walk out of the tubes one second apart.
		for item in fight.get("cogs", []):
			var row: Dictionary = item
			var place := ids.find(int(row.get("id", 0)))
			if place >= 0:
				span = maxf(span, float(row.get("spawn_delay", float(place) + 1.0)) + _flat(_point(row.get("from", [])), _point(row.get("queue", row.get("slot", [])))) / SUIT_SPEED)
	elif slug.begins_with("boss_ceo") or waves:
		_queue_behind(fight, ids)
		span = 6.5 + float(maxi(ids.size() - 1, 0))
	elif slug.begins_with("boss_vp"):
		_queue_behind(fight, ids)
		# showSuitsJoining staggers each suit one second apart, then they scale up.
		span = 1.5 + float(maxi(ids.size(), 1)) + 2.0
	fight["reserve_hold"] = hold
	fight["left"] = span
	fight["reserve_span"] = span
	fight["beats"] = []
	fight["choices"] = []
	fight["seq"] = int(fight.get("seq", 0)) + 1
	_mark(fight)
	return true


## suitPendingPoints for the Cogs a boss sends. They come to a place behind the line first, and
## step into it when the gags come up.
func _queue_behind(fight: Dictionary, ids: Array) -> void:
	var slug := String(fight.get("slug", ""))
	if not (slug.begins_with("boss_vp") or slug.begins_with("boss_cfo") or slug.begins_with("boss_cj") or slug.begins_with("boss_ceo")):
		return
	for row: Dictionary in _queue_order(fight, ids):
		row["queue"] = (_queue_plan(fight, row)["path"] as Array).back()


## The same for the ones out of an elevator: the way they walk, past that place and into the
## line. Returns when the first one is there, which is when the others start to move over.
func _queue_route(fight: Dictionary, ids: Array) -> float:
	for row: Dictionary in fight.get("cogs", []):
		row.erase("route")
		row.erase("starts")
	if bool(fight.get("growing", false)):
		return 0.0
	var first := INF
	for row: Dictionary in _queue_order(fight, ids):
		if row.has("in_tube") or row.has("seat") or row.has("perch"):
			continue
		var plan := _queue_plan(fight, row)
		row["route"] = plan["path"]
		first = minf(first, float(plan["walk"]))
		row["route_long"] = float(plan["walk"]) * _JOIN.COG_SPEED + _flat(_point((plan["path"] as Array).back()), _point(row["slot"]))
	return 0.0 if first == INF else first


## Which of them waits where: in the order they will stand in, so that nobody walks through
## anybody.
func _queue_order(fight: Dictionary, ids: Array) -> Array:
	var right := Vector3.UP.cross(_battle_forward(float(fight.get("yaw", 180.0)))).normalized()
	var rows: Array = (fight["cogs"] as Array).filter(func(row: Dictionary) -> bool: return int(row.get("id", 0)) in ids)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _point(a["slot"]).dot(right) < _point(b["slot"]).dot(right))
	for index in rows.size():
		rows[index]["place"] = index
	return rows


func _queue_plan(fight: Dictionary, row: Dictionary) -> Dictionary:
	var forward := _battle_forward(float(fight.get("yaw", 180.0)))
	return _JOIN.cog_plan(_point(fight.get("origin", [])), forward, Vector3.UP.cross(forward).normalized(), _point(row.get("from", row["slot"])), int(row["place"]))


## Lengths match GagMovie. One track overlaps, so the round waits for the
## longest clip plus its start delay, not the sum of every toon.
func _time_beats(beats: Array) -> float:
	var total := 0.0
	var index := 0
	while index < beats.size():
		var lead: Dictionary = beats[index]
		var span := 1
		var killed := _gag_killed(lead)
		var follow := index + 1
		while follow < beats.size():
			var nxt: Dictionary = beats[follow]
			if not _same_gag(lead, nxt) and not GagMovie.same_chorus(lead, nxt):
				break
			if _gag_killed(nxt):
				killed = true
			span += 1
			follow += 1
		var slice: Array = []
		for step in span:
			slice.append(beats[index + step])
		var dur := 0.0
		if GagMovie.split_parties(slice).size() > 1:
			dur = GagMovie.chorus_seconds(slice) + _sos_extra(slice)
			if killed:
				dur += GagMovie.lose_seconds(slice)
		else:
			dur = _beat_dur(lead, slice)
			# The lead survived and another cog in the group did not. One death
			# track covers the group, so the extra time is added once.
			if killed and not _gag_killed(lead):
				dur += GagMovie.lose_seconds(slice)
		if GagMovie.draws_laser(slice):
			dur += GagMovie.LASER_SECONDS
		# The dust cloud plays after the throw. The movie stays up until it finishes.
		if _vanished_trap(slice):
			dur += GagMovie.DUST_SECONDS
		lead["dur"] = dur
		for step in range(1, span):
			(beats[index + step] as Dictionary)["dur"] = 0.0
		total += dur
		index += span
	return total


func _group_gag(beat: Dictionary) -> bool:
	if String(beat.get("kind", "")) != "gag":
		return false
	return ToonLoadout.affects_group(int(beat.get("track", -1)), int(beat.get("level", -1)))


func _same_gag(lead: Dictionary, other: Variant) -> bool:
	if other is Dictionary and String(lead.get("kind", "")) == "pet" and String((other as Dictionary).get("kind", "")) == "pet":
		return int(lead.get("toon", -1)) == int((other as Dictionary).get("toon", -2))
	if not (other is Dictionary) or not _group_gag(lead):
		return false
	var nxt: Dictionary = other
	return String(nxt.get("kind", "")) == "gag" and int(nxt.get("track", -2)) == int(lead.get("track", -1)) and int(nxt.get("level", -2)) == int(lead.get("level", -1)) and int(nxt.get("toon", -2)) == int(lead.get("toon", -1))


func _gag_killed(beat: Variant) -> bool:
	if not (beat is Dictionary):
		return false
	var row: Dictionary = beat
	return String(row.get("kind", "")) in ["gag", "wreck"] and int(row.get("cog_hp", 1)) <= 0


func _vanished_trap(slice: Array) -> bool:
	for item in slice:
		if not (item is Dictionary):
			continue
		var beat: Dictionary = item
		if int(beat.get("track", -1)) == 1 and bool(beat.get("vanish", false)):
			return true
	return false


func _beat_dur(beat: Dictionary, slice: Array) -> float:
	# Toon.getDiedInterval starts at the hit. The movie stays up through the shrink.
	# A defeated cog then plays Suit.getLoseActor for SUIT_LOSE_DURATION.
	if String(beat.get("kind", "")) == "sos":
		return GagMovie.sos_seconds(int(beat.get("track", 7)), int(beat.get("count", 0)))
	if String(beat.get("kind", "")) == "pet":
		return GagMovie.pet_seconds(int(beat.get("level", 0)), bool(beat.get("hit", false)))
	var length := GagMovie.seconds(String(beat.get("kind", "")), int(beat.get("track", -1)), int(beat.get("level", 0)), bool(beat.get("died", false)), String(beat.get("attack", "")))
	if String(beat.get("kind", "")) == "gag":
		length = GagMovie.party_seconds(slice)
	if _gag_killed(beat):
		length += GagMovie.lose_seconds(slice)
	if int(beat.get("npc", 0)) != 0:
		length += GagMovie.SOS_IN + GagMovie.SOS_OUT
	return length


## One NPC teleports in, plays, then teleports out. A chorus of several SOS Toons
## does that one after another, so each one adds both ends.
func _sos_extra(slice: Array) -> float:
	var seen := {}
	var count := 0
	for item in slice:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		if int(row.get("npc", 0)) == 0:
			continue
		var who := int(row.get("toon", 0))
		if seen.has(who):
			continue
		seen[who] = true
		count += 1
	if count == 0:
		return 0.0
	return float(count) * (GagMovie.SOS_IN + GagMovie.SOS_OUT)


## The Mastermind has a "The" of its own.
func _one_the(line: String) -> String:
	return line.replace("The The ", "The ").replace("the The ", "The ")


func _beat(text: String, track: int, level: int, toon: Dictionary, cog: Dictionary, hit: bool, damage: int, react: String = "auto") -> Dictionary:
	var clip := react
	if clip == "auto":
		clip = _react_for(track, hit)
	var beat := {
		"text": _one_the(text),
		"kind": "gag",
		"track": track,
		"level": level,
		"hit": hit,
		"damage": damage,
		"toon": int(toon.get("id", 0)),
		"cog": int(cog.get("id", 0)),
		"cog_hp": int(cog.get("hp", -1)),
		"react": clip,
	}
	_note_farewell(beat, cog)
	if _CROWD.judging(cog) and hit and damage > 0:
		# It lands, and he doesn't feel a thing.
		beat["damage"] = 0
		beat["shrugged"] = damage
		beat["text"] = "%s He shrugged it off." % String(beat["text"])
	if cog.has("coins"):
		beat["coins"] = int(cog["coins"])
		beat["soaked"] = int(cog.get("soaked", 0)) if hit and damage > 0 else 0
	if int(cog.get("dug_was", 0)) > 0:
		beat["dug"] = int(cog.get("dug", 0))
	if bool(cog.get("overtime_was", false)):
		beat["overtime"] = bool(cog.get("overtime", false))
	if int(cog.get("upgrade_was", 0)) > 0:
		beat["upgrade"] = int(cog.get("upgrade", 0))
	return beat


## A beaten mini-boss has a longer last act, and the round has to wait for it.
func _note_farewell(beat: Dictionary, cog: Dictionary) -> void:
	if int(beat["cog_hp"]) <= 0 and not _SCENES.of(cog).is_empty():
		beat["farewell"] = String(cog.get("outfit", ""))


func _react_for(track: int, hit: bool) -> String:
	if not hit:
		return "sidestep-left"
	if track == 1:
		return "rake-react"
	if track == 2:
		return "hypnotized"
	if track == 3:
		return "flatten"
	if track == 5:
		return "squirt-small"
	if track == 6:
		return "drop-react"
	return "pie-small"


func _cog_targets(fight: Dictionary, choice: Dictionary) -> Array:
	var track := int(choice.get("track", -1))
	var level := int(choice.get("level", 0))
	var living: Array = []
	for item in fight["cogs"]:
		var cog: Dictionary = item
		if int(cog.get("hp", 0)) > 0 or int(cog.get("killed_track", -2)) == track:
			living.append(cog)
	if ToonLoadout.affects_group(track, level):
		return living
	var want := int(choice.get("target", -1))
	for cog in living:
		if int((cog as Dictionary).get("id", 0)) == want:
			return [cog]
	if living.is_empty():
		return []
	return [living[0]]


func _note_combo(fight: Dictionary, track: int, toon_id: int, cog_id: int, damage: int, beat_index: int) -> void:
	if damage <= 0 or track == ToonLoadout.TOON_UP or track == 1 or track == 2:
		return
	var rows: Array = fight.get("combo", [])
	rows.append({
		"track": track,
		"toon": toon_id,
		"cog": cog_id,
		"damage": damage,
		"beat": beat_index,
	})
	fight["combo"] = rows


## BattleCalculatorAI.__processBonuses. The last gag of a track pays
## ceil(20% of every hit that track landed on that Cog).
func _apply_combos(fight: Dictionary, beats: Array) -> void:
	var rows: Array = fight.get("combo", [])
	fight.erase("combo")
	var piles := {}
	for item in rows:
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var key := "%d:%d" % [int(row.get("cog", 0)), int(row.get("track", -1))]
		if not piles.has(key):
			piles[key] = []
		(piles[key] as Array).append(row)
	for key in piles.keys():
		var hits: Array = piles[key]
		if hits.size() < 2:
			continue
		var total := 0
		for hit in hits:
			total += int((hit as Dictionary).get("damage", 0))
		var rate := _COMBO_BONUS[mini(hits.size() - 1, _COMBO_BONUS.size() - 1)]
		var bonus := int(ceil(float(total) * float(rate) / 100.0))
		if bonus <= 0:
			continue
		var last: Dictionary = hits[hits.size() - 1]
		var beat_index := int(last.get("beat", -1))
		if beat_index < 0 or beat_index >= beats.size():
			continue
		var suit := _cog_named(fight, int(last.get("cog", 0)))
		if suit.is_empty():
			continue
		var beat: Dictionary = beats[beat_index]
		_hurt_cog(suit, bonus, int(beat.get("track", -1)))
		var revived := _revive_suit(suit)
		beat["combo"] = bonus
		if suit.has("coins"):
			beat["coins"] = int(suit["coins"])
		if revived:
			_note_rise(beat, suit)
		elif bool(beat.get("revived", false)) and int(suit.get("hp", 0)) > 0:
			# That gag already knocked it into its next life, and the bonus came off that one.
			beat["risen_hp"] = int(suit["hp"])
		else:
			beat["cog_hp"] = int(suit.get("hp", 0))
			beat.erase("revived")
			beat.erase("lasered")
		beats[beat_index] = beat


func _cog_named(fight: Dictionary, cog_id: int) -> Dictionary:
	for item in fight.get("cogs", []):
		if item is Dictionary and int((item as Dictionary).get("id", -1)) == cog_id:
			return item
	return {}


## by_card is for an SOS Toon's gag.
func _hurt_cog(suit: Dictionary, damage: int, track := -1, by_card := false) -> void:
	if _CROWD.judging(suit):
		return
	var before := int(suit.get("hp", 0))
	var dealt := maxi(_MINI.soak(suit, damage), 0)
	suit["hp"] = maxi(before - dealt, 0)
	# What is left over goes on into the next life of a v2.0 or v3.0. See _revive_suit.
	suit["spill"] = maxi(dealt - before, 0) if before > 0 else 0
	if before > 0 and int(suit.get("hp", 0)) <= 0 and track >= 0:
		suit["killed_track"] = track
		if by_card:
			suit["by_card"] = true


## A hit that is bigger than what a v2.0 or v3.0 has left carries over into its next life, and
## then into the one after that. True when it gets back up with something left. One that runs
## out of lives on the same hit is down for good, and falls apart just once.
func _revive_suit(suit: Dictionary) -> bool:
	var spill := int(suit.get("spill", 0))
	var track := int(suit.get("killed_track", -1))
	var by_card := bool(suit.get("by_card", false))
	suit.erase("spill")
	suit["lives"] = 0
	suit["carried"] = 0
	while int(suit.get("hp", 1)) <= 0 and _stand_up(suit):
		var more := mini(spill, int(suit["hp"]))
		spill -= more
		suit["hp"] = int(suit["hp"]) - more
		suit["lives"] = int(suit["lives"]) + 1
		suit["carried"] = int(suit["carried"]) + more
	if int(suit["lives"]) == 0:
		return false
	if int(suit["hp"]) > 0:
		return true
	if track >= 0:
		suit["killed_track"] = track
	if by_card:
		suit["by_card"] = true
	return false


## Which hit went right through a phase this turn, or through all that were left. See phase_tell.gd.
func _tell_phases(suits: Array, beats: Array) -> void:
	for suit: Dictionary in suits:
		var was := int(suit.get("lives_was", 0))
		if was < 1 or bool(suit.get("fired", false)):
			continue
		var down := int(suit.get("hp", 0)) <= 0
		if not down and was - int(suit.get("revives", 0)) < 2:
			continue
		for index in range(beats.size() - 1, -1, -1):
			var beat: Dictionary = beats[index]
			if String(beat.get("kind", "")) != "gag" or int(beat.get("cog", 0)) != int(suit.get("id", 0)) or not bool(beat.get("hit", false)):
				continue
			if int(beat.get("cog_hp", 1)) <= 0 and bool(beat.get("revived", false)) != down:
				beat["tell"] = _TELL.KNOCKOUT if down else _TELL.SKIP
				break


## For the movie: how many lives that gag went through, and what is left of the one it is on.
func _note_rise(beat: Dictionary, suit: Dictionary) -> void:
	beat["cog_hp"] = 0
	beat["revived"] = true
	beat["lasered"] = bool(suit.get("laser", false))
	beat["lives"] = int(beat.get("lives", 0)) + int(suit["lives"])
	beat["risen_hp"] = int(suit["hp"])


## useSkeleRevive. The killing hit plays the lose, then the suit stands back
## up as a Skelecog with full health. A cog that is already a Skelecog stays down,
## unless it is a v3.0, which comes back once more as a laser Skelecog.
func _stand_up(suit: Dictionary) -> bool:
	var again := bool(suit.get("skeleton", false))
	if int(suit.get("hp", 1)) > 0 or (again and int(suit.get("version", 0)) < 3):
		return false
	if int(suit.get("revives", 0)) < 1:
		return false
	if again:
		suit["laser"] = true
		suit["life_hp"] = int(suit.get("max_hp", 1))
		suit["max_hp"] = _laser_hp(int(suit.get("max_hp", 1)))
	suit["revives"] = int(suit.get("revives", 0)) - 1
	suit["had_revives"] = true
	suit["hp"] = int(suit.get("max_hp", 1))
	suit.erase("killed_track")
	suit.erase("by_card")
	suit["skeleton"] = true
	# The boss of a building is still the boss.
	if not bool(suit.get("titled", false)) and not _MINI.is_president(suit):
		suit["name"] = "Laser Skelecog" if again else "Skelecog"
	return true


## The last life of a v3.0 has half the health. It hits harder instead.
static func _laser_hp(full: int) -> int:
	return ceili(full * 0.5)


## slot is where one who joined later has been standing, and then the line does not move yet.
func _add_toon(fight: Dictionary, peer: int, toon_name: String, hp: int, max_hp: int, slot: Array = []) -> Dictionary:
	if not _toon(fight, peer).is_empty():
		return {}
	if (fight["toons"] as Array).size() >= MAX_TOONS:
		return {}
	var saved := ToonNet.stored_laff(peer)
	if saved.x >= 0:
		hp = saved.x
		max_hp = saved.y
	var maximum := maxi(max_hp, 1)
	var member := {
		"id": peer,
		"av": ToonNet.avatar_of(peer),
		"name": toon_name if toon_name != "" else "Toon",
		"hp": clampi(hp, 1, maximum),
		"max_hp": maximum,
		"slot": [0.0, 0.0, 0.0] if slot.is_empty() else slot,
	}
	(fight["toons"] as Array).append(member)
	if fight.has("facts"):
		fight["facts"]["toons"] = maxi(int(fight["facts"]["toons"]), (fight["toons"] as Array).size())
	if slot.is_empty():
		_place(fight)
	_mark(fight)
	return member


## What each standing Toon still has, less what it used this round.
func _bags(fight: Dictionary) -> Array:
	var bags: Array = []
	for toon: Dictionary in fight.get("toons", []):
		if int(toon.get("hp", 0)) <= 0:
			continue
		var bag := ToonNet.stored_counts(_avatar(toon))
		for choice: Dictionary in fight.get("choices", []):
			var track := int(choice.get("track", -1))
			var level := int(choice.get("level", -1))
			if int(choice.get("id", 0)) == int(toon.get("id", 0)) and track >= 0 and track < bag.size() and level >= 0 and level < (bag[track] as Array).size():
				bag[track][level] = int(bag[track][level]) - 1
		bags.append(bag)
	return bags


## Keeps the Cogs of the six acts to itself. Only the nine in the seats are on the list
## that every player can see.
func _set_backstage(fight: Dictionary) -> void:
	var everyone: Array = fight["reserves"]
	_backstage[int(fight["id"])] = {
		"acts": everyone.filter(func(cog: Dictionary) -> bool: return not cog.has("seat")),
		"bags": {},
	}
	fight["reserves"] = everyone.filter(func(cog: Dictionary) -> bool: return cog.has("seat"))
	fight.erase("in_turn")


## What each Toon carries as the show starts. Later rounds don't change it.
func _note_bags(fight: Dictionary) -> void:
	var bags: Dictionary = (_backstage.get(int(fight["id"]), {}) as Dictionary).get("bags", {})
	for toon: Dictionary in fight["toons"]:
		var peer := int(toon.get("id", 0))
		if not bags.has(peer):
			bags[peer] = ToonNet.stored_counts(_avatar(toon)).duplicate(true)


## The gags a Toon has used up since the show started, as [track, level, how many]. The best
## gag of a track never comes back.
func _used_up(fight: Dictionary, toon: Dictionary) -> Array:
	var bags: Dictionary = (_backstage.get(int(fight["id"]), {}) as Dictionary).get("bags", {})
	var had: Array = bags.get(int(toon.get("id", 0)), [])
	var has := ToonNet.stored_counts(_avatar(toon))
	var used: Array = []
	for track: int in mini(had.size(), has.size()):
		for level: int in mini((had[track] as Array).size(), 6):
			var gone := int(had[track][level]) - int(has[track][level])
			if gone > 0:
				used.append([track, level, gone])
	return used


## Every player's own game puts these in its pouch, once for each new number in "n".
func _give_back(fight: Dictionary, rows: Dictionary, why: String) -> void:
	for toon: Dictionary in fight["toons"]:
		ToonNet.persist_gifts(_avatar(toon), rows.get(str(int(toon.get("id", 0))), []))
	fight["gifts"] = {"n": int((fight.get("gifts", {}) as Dictionary).get("n", 0)) + 1, "why": why, "rows": rows}


## The crowd throws back one gag that each Toon has used. In the finale they also cheer up a Toon
## who is alone.
func _throw_back(fight: Dictionary) -> void:
	var rows := {}
	if _CROWD.stage(fight) == _CROWD.FINALE and _CROWD.standing(fight) == 1:
		for toon: Dictionary in fight["toons"]:
			if int(toon.get("hp", 0)) > 0:
				var most := int(toon.get("max_hp", 1))
				toon["hp"] = mini(int(toon["hp"]) + ceili(float(most) * _CROWD.ENCORE), most)
				_persist_one(toon)
	for toon: Dictionary in fight["toons"]:
		var used := _used_up(fight, toon)
		if not used.is_empty():
			var gag: Array = used.pick_random()
			rows[str(int(toon.get("id", 0)))] = [[gag[0], gag[1], 1]]
	if not rows.is_empty():
		_give_back(fight, rows, "crowd")


## The end of an act of the Critic's show, and of its first half.
func _next_act(fight: Dictionary, kept: Array) -> void:
	var acting := _CROWD.stage(fight) == _CROWD.ACTS
	if _CROWD.advance(fight, kept) != _CROWD.FINALE:
		if acting:
			_throw_back(fight)
		return
	fight["comes_down"] = true
	var rows := {}
	var rest := _CROWD.rest(int(_CROWD.show_of(fight)["stars"]), _CROWD.standing(fight))
	for toon: Dictionary in fight["toons"]:
		rows[str(int(toon.get("id", 0)))] = _used_up(fight, toon)
		var most := int(toon.get("max_hp", 1))
		toon["hp"] = clampi(int(toon.get("hp", 1)) + ceili(float(most) * rest), 1, most)
		_persist_one(toon)
	_give_back(fight, rows, "refill")


## The stars of the Critic's show, for the jellybeans at the end.
func stars_of(fight_id: int) -> int:
	return int(_CROWD.show_of(_by_id(fight_id)).get("stars", 0))


func _persist_gags(fight: Dictionary) -> void:
	var picks: Array = fight.get("choices", [])
	for index in picks.size():
		var choice: Dictionary = picks[index]
		var track := int(choice.get("track", -1))
		if track < 0:
			continue
		var who := _toon(fight, int(choice.get("id", 0)))
		if who.is_empty():
			continue
		ToonNet.persist_gag(_avatar(who), track, int(choice.get("level", 0)))
		_KNOW.note_gag(who, track, int(choice.get("level", 0)))
		if track <= 6 and int(choice.get("level", 0)) in [0, 1, 2]:
			# A doodle's backflip can bring one of these back.
			var small: Array = who.get("small_used", [])
			small.append([track, int(choice["level"])])
			who["small_used"] = small.slice(-8)


func _persist_laff(fight: Dictionary) -> void:
	var roster: Array = fight.get("toons", [])
	for index in roster.size():
		var member: Dictionary = roster[index]
		_persist_one(member)


func _persist_one(toon: Dictionary) -> void:
	ToonNet.persist_laff(_avatar(toon), int(toon.get("hp", 1)), int(toon.get("max_hp", 1)))


func _avatar(toon: Dictionary) -> int:
	var av_id := int(toon.get("av", 0))
	if av_id <= 0:
		av_id = ToonNet.avatar_of(int(toon.get("id", 0)))
		toon["av"] = av_id
	return av_id


## Every Cog in every battle comes in here, so this is where the most a battle can hold is kept.
## One too many waits with the reinforcements, and comes as soon as there is room.
func _add_cog(fight: Dictionary, cog: Dictionary) -> void:
	if (fight["cogs"] as Array).size() >= MAX_COGS:
		if not fight.has("reserves"):
			fight["reserves"] = []
		cog["join"] = 0
		if not cog.has("wave"):
			cog["wave"] = 0
		(fight["reserves"] as Array).push_front(cog)
		return
	var level := int(cog.get("level", 1))
	var hp := Cog.hp_for_level(level) + int(cog.get("more_hp", 0))
	if bool(cog.get("harder", false)):
		hp = roundi(float(hp) * _HARD_HEALTH)
	if bool(cog.get("henchman", false)):
		hp = _HENCHMEN.health(hp)
	var laser := bool(cog.get("laser", false)) and int(cog.get("version", 0)) >= 3
	if laser:
		hp = _laser_hp(hp)
	var row := {
		"id": int(cog.get("id", 0)),
		"code": String(cog.get("code", "")),
		"name": String(cog.get("name", "Cog")),
		"level": level,
		"type": int(cog.get("type", 1)),
		"hp": hp,
		"max_hp": hp,
		"lured": false,
		"trap": {},
		"dept": String(cog.get("dept", "c")),
		"skeleton": bool(cog.get("skeleton", false)),
		"boss": bool(cog.get("boss", false)),
		"made": bool(cog.get("made", false)),
		"harder": bool(cog.get("harder", false)),
		"henchman": bool(cog.get("henchman", false)),
		"outfit": String(cog.get("outfit", "")),
		"revives": int(cog.get("revives", 0)),
		"version": int(cog.get("version", 0)),
		"titled": bool(cog.get("titled", cog.has("size"))),
		"laser": laser,
		# For ToonTasks. A v3.0 only turns to light at the end, so it is not one of these.
		"light": bool(cog.get("laser", false)) and int(cog.get("version", 0)) < 3,
		"serves": bool(cog.get("waiter", false)) or bool(cog.get("serves", false)),
		"virtual": bool(cog.get("virtual", false)),
		"beam": _SPOT.of(cog),
		"body": String(cog.get("body", "c")),
		"height": float(cog.get("height", 4.0)),
		"scale": float(cog.get("scale", 1.0)),
		"from": cog.get("pos", [0.0, 0.0, 0.0]),
		"slot": cog.get("pos", [0.0, 0.0, 0.0]),
	}
	if cog.has("from_h"):
		row["from_h"] = float(cog["from_h"])
	if _THINK.is_mastermind(row) or cog.has("keeps_size"):
		# He is bigger than his farmhands.
		for key: String in ["size", "head_tall"]:
			if cog.has(key):
				row[key] = float(cog[key])
	for key: String in ["perch", "immune", "seat", "in_tube", "in_dust", "batch", "need_up", "hit_up", "crew_up"]:
		if cog.has(key):
			row[key] = cog[key]
	if bool(cog.get("stunned", false)):
		# It misses the first round, and is itself again for the second.
		row["lured"] = true
		row["lure_round"] = 0
		row["lure_max"] = 1
		row["lure_wake"] = 0
	(fight["cogs"] as Array).append(row)
	fight["ever"] = int(fight.get("ever", 0)) + 1


func _place(fight: Dictionary) -> void:
	var origin := _point(fight.get("origin", []))
	var yaw := float(fight.get("yaw", 180.0))
	var forward := _battle_forward(yaw)
	var right := Vector3.UP.cross(forward)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()
	var cogs: Array = fight.get("cogs", [])
	if _CROWD.on(fight):
		# He keeps his end of the line, nearest to his desk.
		var star := _CROWD.critic(fight)
		if not star.is_empty():
			cogs.erase(star)
			cogs.append(star)
	var toons: Array = fight.get("toons", [])
	var standing := 0
	for index in toons.size():
		var member: Dictionary = toons[index]
		if bool(member.get("running", false)):
			continue
		standing += 1
	var suit_row: Array = _SUIT_POINTS[clampi(cogs.size(), 1, 4) - 1]
	var toon_row: Array = _TOON_POINTS[clampi(maxi(standing, 1), 1, 4) - 1]
	var suit_head: Array = _SUIT_HEAD[clampi(cogs.size(), 1, 4) - 1]
	var toon_head: Array = _TOON_HEAD[clampi(maxi(standing, 1), 1, 4) - 1]
	var wide := _boss_row(fight, suit_row)
	for index in cogs.size():
		var cog: Dictionary = cogs[index]
		var spot: Vector2 = suit_row[mini(index, suit_row.size() - 1)] as Vector2
		if index < wide.size():
			spot.x = wide[index]
		cog["slot"] = _battle_slot(origin, right, forward, spot)
		cog["h"] = yaw + float(suit_head[mini(index, suit_head.size() - 1)])
	var placed := 0
	for index in toons.size():
		var toon: Dictionary = toons[index]
		if bool(toon.get("running", false)):
			continue
		var spot: Vector2 = toon_row[mini(placed, toon_row.size() - 1)] as Vector2
		toon["slot"] = _battle_slot(origin, right, forward, spot)
		toon["h"] = yaw + float(toon_head[mini(placed, toon_head.size() - 1)])
		placed += 1
	_stamp_vp_spawns(fight)


## A boss sends the biggest Cogs, and four units apart they stand inside each other. In a
## boss room there is space, so each one gets as much as its shoulders need.
func _boss_row(fight: Dictionary, row: Array) -> Array[float]:
	var spots: Array[float] = []
	var cogs: Array = fight.get("cogs", [])
	if not String(fight.get("slug", "")).begins_with("boss_") and not _CROWD.on(fight) and not cogs.any(func(cog: Dictionary) -> bool: return float(cog.get("size", 1.0)) > 1.1) or cogs.size() < 2 or cogs.size() > row.size():
		return spots
	var at := 0.0
	for index in cogs.size():
		if index > 0:
			var usual := ((row[index - 1] as Vector2) - (row[index] as Vector2)).x
			at -= maxf(usual, (_shoulders(cogs[index - 1]) + _shoulders(cogs[index])) * 0.5 + 0.4)
		spots.append(at)
	for index in spots.size():
		spots[index] -= at * 0.5
	return spots


func _shoulders(cog: Dictionary) -> float:
	return float(cog.get("height", 4.0)) * (0.75 if String(cog.get("body", "c")) == "c" else 0.5)


func _stamp_vp_spawns(fight: Dictionary) -> void:
	var slug := String(fight.get("slug", ""))
	if not slug.begins_with("boss_vp") and not fight.has("spawn"):
		return
	var spawn := _vp_spawn_point(fight)
	if spawn == Vector3.ZERO:
		return
	var origin := _point(fight.get("origin", []))
	var look := origin - spawn
	look.y = 0.0
	var face_h := 180.0
	if look.length_squared() > 0.04:
		face_h = rad_to_deg(atan2(-look.x, -look.z))
	var cogs: Array = fight.get("cogs", [])
	# They used to share one spot and walk out of each other. Now each has a
	# lane, in the order they stand in, so no two paths meet. The V.P.'s start
	# small, so they can be closer together and still come from inside him.
	var across := look.normalized().cross(Vector3.UP)
	var room := 0.65 if slug.begins_with("boss_vp") else 1.0
	if slug.begins_with("boss_vp"):
		# Two battles share him, so each one's Cogs leave from the near side.
		spawn += look.normalized() * 2.0
	for index in cogs.size():
		if not (cogs[index] is Dictionary):
			continue
		var cog: Dictionary = cogs[index]
		var lane := (_point(cog.get("slot", [])) - origin).dot(across) * room
		var spot := spawn + across * lane
		cog["from"] = [spot.x, spawn.y, spot.z]
		cog["from_h"] = face_h
		if slug.begins_with("boss_vp"):
			cog["spawn_delay"] = float(index)
	if slug.begins_with("boss_crd"):
		_line_up_crd(fight, spawn, look)


## The C.R.D.'s Cogs wait two by two in front of the tube. The one with the
## farthest to go leaves first, so nobody walks through anybody.
func _line_up_crd(fight: Dictionary, spawn: Vector3, look: Vector3) -> void:
	var joining: Array = fight.get("joining", [])
	var coming: Array = (fight["cogs"] as Array).filter(func(cog: Dictionary) -> bool:
		return joining.is_empty() or joining.has(int(cog.get("id", 0))))
	coming.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _flat(spawn, _point(a["slot"])) > _flat(spawn, _point(b["slot"])))
	var ahead := look.normalized()
	var across := ahead.cross(Vector3.UP)
	if across.z > 0.0:
		across = -across
	for rank: int in coming.size():
		var side := 2.0 if rank % 2 == 0 else -2.0
		var spot := spawn + across * side - ahead * 4.5 * float(rank / 2)
		coming[rank]["from"] = [spot.x, spot.y, spot.z]
		coming[rank]["spawn_delay"] = 0.5 * float(rank)


func _vp_spawn_point(fight: Dictionary) -> Vector3:
	# The server has no boss room to look in, so the opener sends the spot.
	if fight.has("spawn"):
		return _point(fight["spawn"])
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null and tree.current_scene != null:
		var vp := tree.current_scene.find_child("VP", true, false) as Node3D
		if vp != null:
			# showSuitsJoining parks every suit on the boss at (0, 0, 0).
			return vp.global_position
	var the_round := int(fight.get("boss_round", 1))
	var depth := -35.0 if the_round == 1 else 60.0
	var height := 0.0 if the_round == 1 else 18.0
	return _panda_to_world(Vector3(0.0, depth, height))


func _panda_to_world(panda: Vector3) -> Vector3:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return panda
	var host := tree.current_scene
	if host == null:
		return panda
	var geom := host.get_node_or_null("Geometry") as Node3D
	if geom == null:
		return panda
	for room_name in ["SellbotVp", "CashbotCfo", "LawbotCj", "BossbotCeo"]:
		var turned := geom.get_node_or_null(room_name) as Node3D
		if turned != null:
			return turned.to_global(panda)
	return geom.to_global(panda)


func _battle_slot(origin: Vector3, right: Vector3, forward: Vector3, spot: Vector2) -> Array:
	var placed := origin + right * spot.x + forward * spot.y
	placed.y = origin.y
	return [placed.x, placed.y, placed.z]


func _opening_yaw(cog_pos: Vector3) -> float:
	var scene := get_tree().current_scene
	if scene == null:
		return 180.0
	var body := scene.find_child("Player", true, false) as Node3D
	if body == null:
		return 180.0
	var flat := Vector2(cog_pos.x - body.global_position.x, cog_pos.z - body.global_position.z)
	if flat.length_squared() < 0.04:
		return 180.0
	return rad_to_deg(atan2(-flat.x, -flat.y))


func _street_suits(slug: String) -> StreetSuits:
	var scene := get_tree().current_scene
	var node: Node = scene.find_child("StreetSuits", true, false) if scene != null else null
	if node is StreetSuits and (node as StreetSuits).street_slug == slug:
		return node as StreetSuits
	# Nobody runs the server from this street, so its map is read from the street's own file.
	if not _maps.has(slug):
		_maps[slug] = StreetSuits.map_of(slug)
	return _maps[slug]


func _battle_forward(heading: float) -> Vector3:
	var upright := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	upright = upright.rotated(Vector3.UP, deg_to_rad(heading))
	return upright * Vector3(0, 1, 0)


func _all_chosen(fight: Dictionary) -> bool:
	var pending := false
	var running := false
	for item in fight.get("toons", []):
		var toon: Dictionary = item
		if int(toon.get("hp", 0)) <= 0:
			continue
		if bool(toon.get("running", false)):
			running = true
			continue
		pending = true
		var held := _choice_for(fight, int(toon.get("id", -1)))
		if held < 0:
			return false
		var held_pick: Dictionary = (fight["choices"] as Array)[held]
		if not bool(held_pick.get("locked", false)):
			return false
	if pending:
		return true
	return not running


func _choice_for(fight: Dictionary, peer: int) -> int:
	var choices: Array = fight.get("choices", [])
	for index in choices.size():
		var choice: Dictionary = choices[index]
		if int(choice.get("id", -1)) == peer:
			return index
	return -1


func _drop_missing(fight: Dictionary) -> void:
	if not ToonNet.networked():
		return
	var here: Array = [1]
	if multiplayer.multiplayer_peer != null:
		for peer in multiplayer.get_peers():
			here.append(int(peer))
		here.append(multiplayer.get_unique_id())
	var kept: Array = []
	var changed := false
	for item in fight.get("toons", []):
		var toon: Dictionary = item
		if here.has(int(toon.get("id", 0))):
			kept.append(toon)
		else:
			changed = true
	if changed:
		fight["toons"] = kept
		_place(fight)
		_mark(fight)


func declare_victory(peer: int) -> String:
	if not ToonNet.is_authority():
		return "The district has to end this battle."
	var fight := {}
	for item in _fights:
		var row: Dictionary = item
		if String(row.get("state", "")) == "gone":
			continue
		if not _toon(row, peer).is_empty():
			fight = row
			break
	if fight.is_empty():
		return "You are not in a battle."
	if String(fight.get("state", "")) == "reward":
		return "The victory is already playing."
	for cog in fight.get("cogs", []):
		if cog is Dictionary:
			(cog as Dictionary)["hp"] = 0
	_finish_movie(fight)
	return "The cogs are defeated."


func _fight_with(district: int, slug: String, peer: int, cog_id: int) -> Dictionary:
	for item in _fights:
		var fight: Dictionary = item
		if int(fight.get("district", -1)) != district or String(fight.get("slug", "")) != slug:
			continue
		if String(fight.get("state", "")) == "gone":
			continue
		if not _toon(fight, peer).is_empty() or not _JOIN.row_of(fight, peer).is_empty():
			return fight
		for cog in (fight.get("cogs", []) as Array) + (fight.get("coming", []) as Array):
			if int((cog as Dictionary).get("id", 0)) == cog_id:
				return fight
	return {}


func _by_id(fight_id: int) -> Dictionary:
	for item in _fights:
		var fight: Dictionary = item
		if int(fight.get("id", 0)) == fight_id:
			return fight
	return {}


func _toon(fight: Dictionary, peer: int) -> Dictionary:
	for item in fight.get("toons", []):
		var toon: Dictionary = item
		if int(toon.get("id", -1)) == peer:
			return toon
	return {}


## Whether a Toon is in any battle, or running to its place in one.
func toon_fights(peer: int) -> bool:
	return _fights.any(func(fight: Dictionary) -> bool:
		return String(fight.get("state", "")) != "gone" and (not _toon(fight, peer).is_empty() or not _JOIN.row_of(fight, peer).is_empty()))


func _find_cog(district: int, slug: String, cog_id: int) -> Dictionary:
	for row in _rows(district, slug):
		var info := _cog_info(row)
		if int(info.get("id", 0)) == cog_id:
			return info
	return {}


func _nearby(district: int, slug: String, origin: Vector3, skip: int) -> Array:
	var found: Array = []
	for row in _rows(district, slug):
		var info := _cog_info(row)
		if int(info.get("id", 0)) == 0 or int(info.get("id", 0)) == skip:
			continue
		if int(info.get("phase", -1)) != 1:
			continue
		if _cog_busy(int(info.get("id", 0))):
			continue
		if _flat(_point(info.get("pos", [])), origin) > NEAR_COG:
			continue
		found.append(info)
	return found


func cog_paused(cog_id: int) -> bool:
	return _cog_busy(cog_id)


## DistributedSuitPlannerAI.checkForBattle: a walking Cog that reaches a
## battle joins it if there is room and its roll is good, and otherwise flies away.
## Returns "" when no battle is in the way, "joined", or "leave".
const BATTLE_CELL := 12.0
## SUIT_HOOD_INFO_JCHANCE, in percent. The place in the list is the number of Toons, less every
## Cog the battle has had so far, plus 2. More Toons bring more Cogs.
const JOIN_CHANCE: Array[int] = [1, 5, 10, 40, 60, 80]


## DistributedSuitPlannerAI.__suitCanJoinBattle.
func _lets_in(fight: Dictionary) -> bool:
	var coming := (fight.get("coming", []) as Array).size()
	if (fight.get("cogs", []) as Array).size() + coming >= MAX_COGS or bool(fight.get("closed", false)):
		return false
	var at := _JOIN.members(fight) - int(fight.get("ever", 0)) - coming + 2
	if at < 0:
		return false
	return at >= JOIN_CHANCE.size() or randi_range(0, 99) < JOIN_CHANCE[at]


## A Cog from the queue takes its place in the line, and walks there while the Toons pick.
func _step_in(fight: Dictionary, cog: Dictionary) -> void:
	cog["pos"] = _queue_spot(cog)
	_add_cog(fight, cog)
	_place(fight)
	var row: Dictionary = (fight["cogs"] as Array).back()
	var walk := _flat(_point(row.get("from", [])), _point(row.get("slot", [])))
	if walk < _LATE.FARTHEST:
		row["away"] = walk
		row["queued"] = true


func walk_into_battle(district: int, slug: String, cog_id: int, at: Vector3) -> String:
	if not ToonNet.is_authority() or cog_id == 0 or _cog_busy(cog_id):
		return ""
	for item in _fights:
		var fight: Dictionary = item
		if int(fight.get("district", -1)) != district or String(fight.get("slug", "")) != slug:
			continue
		var state := String(fight.get("state", ""))
		if state == "gone" or state == "":
			continue
		if _flat(_point(fight.get("origin", [])), at) > BATTLE_CELL:
			continue
		# An ambush is only for the Cogs who planned it.
		if state in ["faceoff", "input", "movie"] and _lets_in(fight):
			var cog := _find_cog(district, slug, cog_id)
			if not cog.is_empty() and int(cog.get("phase", -1)) == 1:
				_queue_up(fight, cog)
				_mark(fight)
				return "joined"
		return "leave"
	return ""


func _cog_busy(cog_id: int) -> bool:
	for item in _fights:
		var fight: Dictionary = item
		if String(fight.get("state", "")) == "gone":
			continue
		for cog in fight.get("cogs", []):
			if int((cog as Dictionary).get("id", 0)) == cog_id:
				return true
		for cog: Dictionary in fight.get("coming", []):
			if int(cog.get("id", 0)) == cog_id:
				return true
	return false


func _rows(district: int, slug: String) -> Array:
	var traffic := get_parent()
	if traffic != null and traffic.has_method("cog_rows"):
		return traffic.call("cog_rows", district, slug)
	return []


func _cog_info(row: Variant) -> Dictionary:
	if not (row is Dictionary):
		return {}
	var source: Dictionary = row
	var cog: Variant = source.get("cog", {})
	if not (cog is Dictionary):
		return {}
	var body: Dictionary = cog
	# A battle is on the ground, also for a Cog in the air.
	var at := _point(source.get("position", []))
	var above := 0.0
	if int(source.get("phase", -1)) in [0, 2] and not bool(source.get("from_building", false)) and source.has("ground"):
		var ground := _point(source["ground"])
		above = at.y - ground.y
		at.y = ground.y
	return {
		"id": int(source.get("do_id", 0)),
		"code": String(body.get("code", "")),
		"name": String(body.get("name", "Cog")),
		"level": int(body.get("level", 1)),
		"dept": String(body.get("dept", "c")),
		"skeleton": bool(body.get("skeleton", false)),
		"revives": int(body.get("revives", 0)),
		"version": int(body.get("version", 0)),
		"laser": bool(body.get("laser", false)),
		"beam": int(body.get("beam", 0)),
		"waiter": bool(body.get("waiter", false)),
		"henchman": bool(body.get("henchman", false)),
		"body": String(body.get("body", "c")),
		"height": float(body.get("height", 4.0)),
		"phase": int(source.get("phase", -1)),
		"pos": [at.x, at.y, at.z],
		"above": above,
	}


func _array_point(value: Variant) -> Array:
	var point := _point(value)
	return [point.x, point.y, point.z]


func _point(value: Variant) -> Vector3:
	if value is Vector3:
		return value
	if value is Array:
		var row: Array = value
		if row.size() >= 3:
			return Vector3(float(row[0]), float(row[1]), float(row[2]))
	return Vector3.ZERO


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _mark(fight: Dictionary) -> void:
	_dirty["%d:%s" % [int(fight.get("district", 0)), String(fight.get("slug", ""))]] = true
	_publish_wait = 0.0


func _publish_key(key: String) -> void:
	var rows: Array = []
	var parts := key.split(":", false, 1)
	if parts.size() < 2:
		return
	var district := int(parts[0])
	var slug := parts[1]
	for item in _fights:
		var fight: Dictionary = item
		if int(fight.get("district", -1)) == district and String(fight.get("slug", "")) == slug and String(fight.get("state", "")) != "gone":
			rows.append(fight)
	ToonNet.publish("fights:" + key, {"rows": rows})


func slug_active(district: int, slug: String) -> bool:
	for item in _fights:
		if not (item is Dictionary):
			continue
		var fight: Dictionary = item
		if int(fight.get("district", -1)) != district or String(fight.get("slug", "")) != slug:
			continue
		if String(fight.get("state", "")) != "gone":
			return true
	return false


func _boss_card_waits(slug: String) -> bool:
	return slug.begins_with("boss_vp") or slug.begins_with("boss_cj") or slug.begins_with("boss_ceo") or slug.begins_with("boss_crd")


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for map: Variant in _maps.values():
			if is_instance_valid(map):
				(map as Node).free()
