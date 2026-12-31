extends RefCounted

## Follows one battle for the ToonTasks: which gags landed and what they did, how many turns
## it took, and whether this Toon got hit. The battle tells it about every beat of the movie
## as it is shown, and it answers with events for task_parts.gd.

const _LURE := 2

var _fight := 0
var _me := 0
var _round := 0
var _beats: Array = []
var _shown: Array[bool] = []
## The Cogs of this battle, by id, as they were when the round began.
var _cogs: Dictionary = {}
## Each Cog's gags so far, as track numbers.
var _taken: Dictionary = {}
## The gag tracks this Toon has thrown in this battle.
var _used: Array[int] = []
var _last_used := -1
var _lost := 0
var _hit := false
var _sad := false
var _most := 0
var _depts: Array[String] = []
## Tells one battle from the next, for a task that wants something once in each.
var _token := ""
var _party := 1
## Next to a hydrant, a mailbox or a trash can, which is what makes a gag track stronger.
var _beside := false
## Who has thrown and who has landed something this round.
var _threw: Dictionary = {}
var _landed: Dictionary = {}


## A new round's movie. Any beats of the last one that never played still count.
func begin_round(fight: Dictionary, me: int) -> Array[Dictionary]:
	var left := end_round()
	var id := int(fight.get("id", 0))
	if id != _fight:
		_start_over()
		_fight = id
		_token = str(randi())
	_me = me
	_round = int(fight.get("round", 1))
	_beats = (fight.get("beats", []) as Array).duplicate()
	_shown.clear()
	_shown.resize(_beats.size())
	_shown.fill(false)
	var standing := 0
	for item: Variant in fight.get("cogs", []):
		if not (item is Dictionary):
			continue
		var cog: Dictionary = item
		_cogs[int(cog.get("id", 0))] = cog
		standing += 1
	for cog: Dictionary in _cogs.values():
		if not _depts.has(String(cog.get("dept", ""))):
			_depts.append(String(cog.get("dept", "")))
	_most = maxi(maxi(_most, standing), _cogs.size())
	_party = maxi((fight.get("toons", []) as Array).size(), 1)
	_beside = int(fight.get("bonus", -1)) >= 0
	return left


## One beat, as it lands on the screen.
func see(beat: Dictionary) -> Array[Dictionary]:
	for index in _beats.size():
		if is_same(_beats[index], beat):
			if _shown[index]:
				return []
			_shown[index] = true
			return _read(beat)
	return []


func end_round() -> Array[Dictionary]:
	var told: Array[Dictionary] = []
	for index in _beats.size():
		if not _shown[index]:
			_shown[index] = true
			told.append_array(_read(_beats[index]))
	_beats = []
	_shown.clear()
	# A gag with several Cogs in front of it only missed when it missed all of them.
	for toon: int in _threw:
		if toon == _me and not _landed.has(toon):
			told.append({"kind": "miss", "breaks": "miss"})
	if not _threw.has(_me):
		_last_used = -1
	_threw.clear()
	_landed.clear()
	return told


## The battle is won. A Toon who went sad did not win it.
func win(place: int) -> Array[Dictionary]:
	var told := end_round()
	if _fight != 0 and _round > 0 and not _sad:
		told.append({
			"kind": "win", "place": place, "round": _round, "used": _used.duplicate(), "lost": _lost,
			"cogs": _most, "depts": _depts.size(), "from": _depts.duplicate(), "party": _party,
			"beside": _beside,
		})
	_start_over()
	return told


func went_sad() -> Array[Dictionary]:
	if _sad:
		return []
	_sad = true
	return [{"kind": "sad", "breaks": "sad"}]


## What a Cog task may want to know about the Cog that was just beaten.
func how(beat: Dictionary) -> Dictionary:
	return {
		"clean": not _hit, "round": _round, "party": _party, "used": _used.duplicate(),
		"track": int(beat.get("track", -1)) if String(beat.get("kind", "")) == "gag" else -1,
	}


func _start_over() -> void:
	_fight = 0
	_round = 0
	_cogs.clear()
	_taken.clear()
	_used.clear()
	_last_used = -1
	_lost = 0
	_hit = false
	_sad = false
	_most = 0
	_beside = false
	_depts.clear()


func _read(beat: Dictionary) -> Array[Dictionary]:
	match String(beat.get("kind", "")):
		"cog", "wreck", "loud":
			return _read_attack(beat)
		"gag":
			return _read_gag(beat)
	return []


func _read_attack(beat: Dictionary) -> Array[Dictionary]:
	for item: Variant in beat.get("victims", []):
		var row: Dictionary = item
		if int(row.get("id", 0)) != _me or not bool(row.get("hit", false)):
			continue
		_lost += int(row.get("damage", 0))
		_hit = true
		return [{"kind": "hurt", "breaks": "hurt"}]
	return []


func _read_gag(beat: Dictionary) -> Array[Dictionary]:
	var told: Array[Dictionary] = []
	var toon := int(beat.get("toon", 0))
	var track := int(beat.get("track", -1))
	var hit := bool(beat.get("hit", false))
	# A trap going off is the end of an older gag, and an SOS Toon throws their own.
	var thrown := String(beat.get("attack", "")) != "spring" and not beat.has("caller")
	var mine := toon == _me and thrown
	var first := thrown and not _landed.has(toon)
	if thrown:
		if mine and not _threw.has(toon):
			told.append({"kind": "use", "track": track, "mine": true})
			if not _used.has(track):
				_used.append(track)
			if track == _last_used and hit:
				told.append({"kind": "combo", "track": track, "mine": true, "fight": _token})
			_last_used = track
		_threw[toon] = true
		if hit:
			_landed[toon] = true
			if mine and first:
				told.append({"kind": "aim", "track": track, "mine": true})
	if not hit:
		return told
	var cog_id := int(beat.get("cog", 0))
	if track == 0 and cog_id == 0:
		if mine and int(beat.get("toon_id", _me)) != _me:
			told.append({"kind": "heal", "amount": int(beat.get("damage", 0))})
		return told
	var damage := int(beat.get("damage", 0))
	# Setting a trap does nothing to the Cog yet.
	if damage <= 0 and track != _LURE:
		return told
	var cog: Dictionary = _cogs.get(cog_id, {})
	var before: Array = _taken.get(cog_id, [])
	told.append({
		"kind": "hit", "track": track, "damage": damage, "mine": mine, "first": first or not thrown,
		"before": before.duplicate(), "code": String(cog.get("code", "")), "dept": String(cog.get("dept", "")),
		"level": int(cog.get("level", -1)), "skeleton": bool(cog.get("skeleton", false)), "revives": int(cog.get("revives", 0)),
	})
	before.append(track)
	_taken[cog_id] = before
	var combo := int(beat.get("combo", 0))
	if damage + combo > 0:
		told.append({"kind": "damage", "track": track, "damage": damage + combo, "mine": mine})
	if combo > 0:
		told.append({"kind": "combo", "track": track, "mine": false, "fight": _token})
	return told
