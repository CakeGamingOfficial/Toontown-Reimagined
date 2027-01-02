extends SceneTree

## Checks the taskline without playing it. Run it with a copy of the save folder:
##   godot --headless --path . -s res://tools/taskline/check.gd -- list
## list      every task makes sense, and the Cogs it wants walk where it says
## play N    N new Toons do the whole taskline, picking at random, and nobody gets stuck
## play N SEED hard   the same in Hard Mode, and hq and silly take it, too
## old N     N Toons from every point of the old taskline join the new one
## dock N    the same, for Toons who were already at Donald's Dock
## garden N  the same, for Toons who were already in Daisy Gardens
## melody N  the same, for Toons who were already in Minnie's Melodyland
## brrrgh N  the same, for Toons who were already past Dreamland
## acorn N   the same, for Toons who were already past The Brrrgh, all the way through Funny Farm
## places    Field Offices, shared buildings, strong Cogs and bosses count in every sort of task
## hq N      N Toons do all five Cog HQs, and only what should count does
## silly N   N Toons do the whole Silly Meter side taskline with Flippy
## chair N   N Toons look for the missing Rangers, once the tunnel is open for them
## tally     tall Cog buildings count before Lil Oldman asks for them, and Acorn Acres opens
## dream N   the same, for Toons who were already in The Brrrgh, which came first in the old taskline

const _SIDE := preload("res://scenes/quests/side_tasks.gd")

## What a Toon has when a playground is finished: the next tier, Laff, gags and jar.
const _ENDS: Dictionary = {2000: [4, 25, 25, 300], 1000: [7, 34, 30, 350], 5000: [8, 40, 35, 400], 4000: [11, 49, 45, 500], 9000: [14, 67, 60, 650], 3000: [18, 86, 80, 800], 19000: [50, 91, 100, 900], 7000: [51, 97, 120, 1000]}
const _BEGINS: Dictionary = {1000: "dd.start", 5000: "dg.start", 4000: "mm.start", 9000: "dl.start", 3000: "br.start", 19000: "aa.start", 7000: "ff.start"}
const _SLOTS: Dictionary = {5000: 5, 4000: 6, 9000: 7, 3000: 8, 19000: 9, 7000: 9}

## The Cog facility of each HQ that a task with a choice leaves out.
const _EASIEST: Dictionary = {10000: 10500, 11000: 11500, 12000: 12500, 13000: 13300, 14000: 14600}

var _bad := 0
## Which facility the next Toon with a choice goes to.
var _choice := 0
## Tasks looked at, or Toons who got to the end. None at all means the check itself broke.
var _went := 0
var _hard := false
var _line: GDScript
var _parts: GDScript
var _odds: GDScript
var _rules: GDScript


func _initialize() -> void:
	# It starts the first Toon over, so it never runs on the saves somebody plays with.
	if OS.get_user_data_dir().replace("\\", "/").contains("/AppData/Roaming/"):
		print("STOPPED: this resets the first Toon. Set APPDATA to an empty folder and run it again.")
		quit(1)
		return
	# The game's own scripts need its autoloads, and those are there one frame later.
	await process_frame
	_line = load("res://scenes/quests/taskline/line_tasks.gd")
	_parts = load("res://scenes/quests/taskline/task_parts.gd")
	_odds = load("res://scenes/quests/taskline/street_odds.gd")
	_rules = load("res://scenes/buildings/building_rules.gd")
	var args := OS.get_cmdline_user_args()
	var what := args[0] if not args.is_empty() else "list"
	var many := int(args[1]) if args.size() > 1 else 10
	seed(int(args[2]) if args.size() > 2 else 1)
	_hard = args.size() > 3 and args[3] == "hard"
	match what:
		"play":
			for index in many:
				_play_new()
		"each":
			_each(int(args[1]) if args.size() > 1 else 0, int(args[2]) if args.size() > 2 else 1)
		"count":
			_count()
			_battle()
			_off()
			_crews()
		"old":
			for index in many:
				# Each run takes the next stretch of starting points.
				_play_old(index + many * (int(args[2]) - 1 if args.size() > 2 else 0))
		"dock":
			for index in many:
				_play_old_dock(index + many * (int(args[2]) - 1 if args.size() > 2 else 0))
		"garden":
			for index in many:
				_play_old_garden(index + many * (int(args[2]) - 1 if args.size() > 2 else 0))
		"melody":
			for index in many:
				_play_old_melody(index + many * (int(args[2]) - 1 if args.size() > 2 else 0))
		"dream":
			for index in many:
				_play_old_dream(index + many * (int(args[2]) - 1 if args.size() > 2 else 0))
		"brrrgh":
			for index in many:
				_play_old_brrrgh(index + many * (int(args[2]) - 1 if args.size() > 2 else 0))
		"acorn":
			for index in many:
				_play_old_acorn(index + many * (int(args[2]) - 1 if args.size() > 2 else 0))
		"tally":
			_tally()
		"places":
			_places()
		"hq":
			for index in many:
				_play_hq(index)
		"chair":
			for index in many:
				_play_chair(index)
		"silly":
			for index in many:
				_play_silly(index)
		_:
			_list()
	if _went < (1 if not what in ["play", "old", "dock", "garden", "melody", "dream", "brrrgh", "acorn", "hq", "silly", "chair"] else many):
		_fail("only %d of the checks ran" % _went)
	print("%s: %d checked, %d problems" % [what, _went, _bad])
	quit(1 if _bad > 0 else 0)


func _fail(words: String) -> void:
	_bad += 1
	if _bad < 40:
		print("PROBLEM ", words)
	elif _bad == 40:
		print("Too many problems. Stopped.")
		quit(1)


func _list() -> void:
	var ways := 0
	for number: int in _line.numbers():
		var picks: Array = _line.picks(number)
		if picks.is_empty():
			_fail("task %d can never be given" % number)
		var row: Dictionary = _line._tasks[number]["row"]
		for part: Dictionary in [row] + row.get("parts", []):
			if part.has("together"):
				_fail("task %d wants departments together, and a building only goes by how many it has" % number)
		if _line._all_picks(number).size() > 100:
			_fail("task %d has more than 100 ways to turn out" % number)
		for quest_id: int in picks:
			ways += 1
			_look(number, _line.info(quest_id))
			var hard: Dictionary = _line.info(_line.sized(quest_id, true))
			if hard.is_empty() or int(hard["n"]) != number or int(hard["goal"]) < int(_line.info(quest_id)["goal"]):
				_fail("task %d is not right in Hard Mode" % number)
			else:
				_look(number, hard)
	for file: Dictionary in _line.files():
		for lane: Dictionary in file["lanes"]:
			_look_lane(lane)
	print("%d tasks, %d ways they can turn out" % [_line.numbers().size(), ways])


func _look(number: int, info: Dictionary) -> void:
	_went += 1
	if String(info["sort"]) == "":
		_fail("task %d has no sort" % number)
	if ToonTasks.npc_name(int(info["npc"])) == "":
		_fail("task %d goes back to nobody" % number)
	print("%d\t%s | %s | %s | %s" % [number, info["headline"], info["caption"], String(info["where"]).replace("\n", ", "), info["speech"]])
	for part: Dictionary in info.get("parts", []):
		if not String(part["kind"]) in _parts.KINDS:
			_fail("task %d has a part nobody counts, %s" % [number, part["kind"]])
		if String(part["kind"]) == "visit" and ToonTasks.npc_name(int(part.get("npc", 0))) == "":
			_fail("task %d visits nobody" % number)
		if bool(part.get("riddle", false)) and not (load("res://scenes/quests/taskline/task_jokes.gd") as GDScript).call("has_riddle", String(part.get("cog", ""))):
			_fail("task %d has no riddle for %s" % [number, part.get("cog", "")])
		_look_place(number, part)
		# Not every player can do these, however hard they try.
		if part.has("clean") or String(part.get("breaks", "")) in ["miss", "hurt"]:
			_fail("task %d needs a perfect battle" % number)


## A building or Field Office a part asks for has to be one the Cogs can take.
func _look_place(number: int, part: Dictionary) -> void:
	var kind := String(part["kind"])
	if part.has("zones"):
		var places: Dictionary = (load("res://scenes/quests/taskline/task_words.gd") as GDScript).get_script_constant_map()["FACILITIES"]
		var hq: int = _parts.hood_of(int(part["zone"]))
		for place: int in places:
			if _parts.hood_of(place) == hq and (part["zones"] as Array).has(place) == (place == int(_EASIEST[hq])):
				_fail("task %d has the wrong choice of facilities: %s" % [number, part["zones"]])
		for place: int in part["zones"]:
			if not places.has(place) or _parts.hood_of(place) != hq:
				_fail("task %d can be done in %d" % [number, place])
	var dept := String(part.get("dept", ""))
	if part.has("mixed"):
		if kind != "building":
			_fail("task %d counts departments, and that is only for buildings" % number)
		if int(part["mixed"]) < 2 or int(part["mixed"]) > _rules.MAX_DEPTS:
			_fail("task %d wants %d departments" % [number, int(part["mixed"])])
		if dept != "":
			_fail("task %d wants a department and a number of departments" % number)
	if part.has("stars"):
		if kind != "field" and String(part.get("inside", "")) != "field":
			_fail("task %d wants stars, and only Field Offices have them" % number)
		if int(part["stars"]) < 1 or int(part["stars"]) > int(_line.most_stars(int(part["zone"]))):
			_fail("task %d wants a %d-Star Field Office, and there are none" % [number, int(part["stars"])])
	if kind != "field":
		return
	var open: String = (load("res://scenes/streets/street_buildings.gd") as GDScript).get_script_constant_map()["OPEN_FIELD_OFFICES"]
	for letter in dept:
		if open.contains(letter):
			return
	if dept != "":
		_fail("task %d wants a Field Office that is still shut" % number)


func _look_lane(lane: Dictionary) -> void:
	for other: Variant in lane.get("needs", []):
		if _line.lane(String(other)).is_empty():
			_fail("%s waits for %s, which is not there" % [lane["id"], other])
	var used: Dictionary = {}
	for index in (lane["steps"] as Array).size():
		var step: Dictionary = lane["steps"][index]
		var pool: Array = _line.versions(String(lane["id"]), index)
		if step.has("from") and ToonTasks.npc_name(int(step["from"])) == "":
			_fail("%s step %d comes from nobody" % [lane["id"], index + 1])
		if pool.is_empty():
			_fail("%s step %d is empty" % [lane["id"], index + 1])
		var sorts: Dictionary = {}
		for number: int in pool:
			sorts[_line.sort_of(number)] = true
		if bool(step.get("two", false)) and sorts.size() < 3:
			_fail("%s step %d has too few sorts for a choice of two" % [lane["id"], index + 1])
		var key := String(step.get("pool", "%s%d" % [lane["id"], index]))
		used[key] = int(used.get(key, 0)) + 1
		if int(used[key]) > pool.size():
			_fail("%s step %d has to repeat a task" % [lane["id"], index + 1])


func _new_toon() -> ToonTasks:
	if ToonRoster.get_slot(0) == null:
		ToonRoster.set_slot(0, ToonStyle.random_named("m"))
	ToonRoster.select_slot(0)
	ToonTasks.reset_slot(0)
	ToonLoadout.reset_slot(0)
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("reset_slot", 0)
	# Every Toon starts with Throw and Squirt.
	var pockets := ToonLoadout.for_slot(0)
	for track: int in [4, 5]:
		pockets.set_gag(track, 0, 0, true)
	pockets.save()
	var tasks := ToonTasks.for_slot(0)
	# The taskline is on for everybody. The checks start on the old tasks and join from there.
	tasks.line["off"] = true
	if _hard:
		tasks.line["hard"] = true
	tasks.save()
	return tasks


func _play_new() -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 2000
	tasks.visited = [2000] as Array[int]
	tasks._done = [101] as Array[int]
	tasks.save()
	tasks.line_try(true)
	tasks.assign(110)
	tasks.note_trolley(5)
	tasks.turn_in(110)
	var laff := 15
	for hood: int in _ENDS:
		if hood != 2000:
			if tasks.line_hood() != hood or not _story(tasks).all(func(card: Dictionary) -> bool: return String(card.get("lane", "")).ends_with(".hq") or String(card.get("lane", "")) == String(_BEGINS[hood])):
				_fail("the next playground does not begin at its beginning: %s, %s" % [tasks.line_hood(), tasks.line.get("at")])
			tasks.last_hood = hood
			if not tasks.visited.has(hood):
				tasks.visited.append(hood)
			tasks.save()
		laff = _play(tasks, laff, hood)
		tasks = ToonTasks.for_slot(0)
		_look_end(tasks, "new Toon", laff, hood)
		# Finishing a playground never hands out the bigger pouch or jar of a later one.
		var earned := tasks.limits_earned()
		if int(earned["carry"]) > int(_ENDS[hood][2]) or int(earned["beans"]) > int(_ENDS[hood][3]):
			_fail("a new Toon gets too much after %d: %s" % [hood, earned])
		if laff != int(_ENDS[hood][1]):
			_fail("a new Toon ends %d with %d Laff" % [hood, laff])
	# The next playground still runs on the old tasks, and it has to open.
	if tasks.active_ids().has(145) or _story(tasks).is_empty():
		_fail("nothing to do after the new taskline: %s" % [tasks._active])


func _look_end(tasks: ToonTasks, who: String, laff: int, hood: int) -> void:
	_went += 1
	var end: Array = _ENDS[hood]
	if tasks.reward_tier != int(end[0]):
		_fail("%s stops at tier %d with %s" % [who, tasks.reward_tier, tasks.line])
	if laff < int(end[1]):
		_fail("%s ends with %d Laff" % [who, laff])
	var pockets := ToonLoadout.for_slot(0)
	if tasks.quest_carry < int(_SLOTS.get(hood, 4)) or pockets.max_carry < int(end[2]) or not tasks.training_done() or not tasks.has_teleport(hood):
		_fail("%s misses a prize: %d slots, %d gags, trained %s, teleport %s" % [who, tasks.quest_carry, pockets.max_carry, tasks.training_done(), tasks.teleport])
	if int((load("res://scenes/toons/jellybeans.gd") as GDScript).call("read_slot", 0)["limit"]) < int(end[3]):
		_fail("%s has a small jar" % who)


## HQ's offers without the side tasks, which move no storyline along.
func _story(tasks: ToonTasks) -> Array[Dictionary]:
	return tasks.offers().filter(func(card: Dictionary) -> bool: return card.has("n") or not _SIDE.is_side(int(card["id"])))


## Does everything HQ offers until HQ has nothing left. The Laff at the end.
func _play(tasks: ToonTasks, laff: int, hood: int) -> int:
	var given: Dictionary = {}
	for turn in 400:
		if tasks.reward_tier >= int(_ENDS[hood][0]):
			break
		var offers: Array[Dictionary] = _story(tasks)
		if not offers.is_empty():
			var again: Array[Dictionary] = _story(tasks)
			if str(offers) != str(again):
				_fail("asking twice changes the offers")
			var seen: Dictionary = {}
			for card in offers:
				var key := "%s/%s" % [card.get("lane"), card.get("sort")]
				if seen.has(key):
					_fail("two of one sort offered: %s" % key)
				seen[key] = true
				if String((tasks.line.get("last", {}) as Dictionary).get(card.get("lane"), "-")) == String(card.get("sort")) and _choice_left(card):
					_fail("the same sort twice in a row: %s" % key)
			var card: Dictionary = offers[randi() % offers.size()]
			if given.has(int(card["n"])):
				_fail("task %d given twice" % int(card["n"]))
			given[int(card["n"])] = true
			tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
			tasks = _again(tasks)
			if tasks.active_ids().size() < tasks.quest_carry and randf() < 0.6:
				continue
		var ids: Array[int] = []
		for entry in tasks._active:
			ids.append(int(entry["id"]))
		if ids.is_empty():
			_fail("stuck with nothing to do: %s tier %d" % [tasks.line, tasks.reward_tier])
			break
		laff += _finish(tasks, ids[randi() % ids.size()])
		tasks = _again(tasks)
	return laff


func _choice_left(card: Dictionary) -> bool:
	var sorts: Dictionary = {}
	for number: int in _line.versions(String(card["lane"]), int((_line_at(card)))):
		sorts[_line.sort_of(number)] = true
	return sorts.size() > 2


func _line_at(card: Dictionary) -> int:
	for index in (_line.lane(String(card["lane"]))["steps"] as Array).size():
		if (_line.versions(String(card["lane"]), index) as Array).has(int(card["n"])):
			return index
	return 0


## Through the save file and the server's record, the way a trip to another place goes.
func _again(tasks: ToonTasks) -> ToonTasks:
	var fresh := ToonTasks.for_slot(0)
	var record: Dictionary = JSON.parse_string(JSON.stringify(tasks.snapshot()))
	var third := ToonTasks.for_slot(0)
	third.apply_dict(record)
	# Loading a Toon with the whole film gives them the gag, and the new taskline can begin right there.
	if tasks.track_progress == (1 << 15) - 1 and fresh.training_done():
		if _same_form(fresh) != _same_form(third):
			_fail("the save and the server do not agree after the last frame")
		return third
	for other in [fresh, third]:
		if _same_form(other) != _same_form(tasks):
			for key: String in tasks.snapshot():
				if JSON.stringify(JSON.parse_string(JSON.stringify(other.snapshot()[key]))) != JSON.stringify(JSON.parse_string(JSON.stringify(tasks.snapshot()[key]))):
					_fail("%s changed on the way: %s / %s" % [key, other.snapshot()[key], tasks.snapshot()[key]])
	return third


## A save turns 0 into 0.0, and that is the same number.
func _same_form(tasks: ToonTasks) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(tasks.snapshot())))


## Both of the gags on offer have to be new, and the newest one is the one from before.
func _choose(tasks: ToonTasks, quest_id: int) -> void:
	var pair := tasks.choice_tracks(quest_id)
	var owned := tasks._owned_tracks()
	var newest := tasks._newest_track()
	if pair.size() != 2 or pair[0] == pair[1] or owned.has(int(pair[0])) or owned.has(int(pair[1])):
		_fail("offered %s to a Toon with %s" % [pair, owned])
	var card := tasks._card(tasks._entry(quest_id))
	if bool(card.get("by_toon", false)) and (str(card["tracks"]) != str(pair) or tasks._pages(quest_id, "choice").size() < 4):
		_fail("the choice shows the wrong gags: %s %s" % [card["caption"], tasks._pages(quest_id, "choice")])
	tasks.choose_track(quest_id, int(pair[randi() % 2]))
	if owned.has(newest) and tasks._newest_track() != newest:
		_fail("the newest gag changed from %d to %d before the training" % [newest, tasks._newest_track()])


func _finish(tasks: ToonTasks, quest_id: int) -> int:
	var laff := 0
	var guard := 0
	while quest_id != 0 and guard < 16:
		guard += 1
		var info: Dictionary = tasks._info(quest_id)
		if String(info["kind"]) == "track":
			_choose(tasks, quest_id)
			return laff
		if String(info["kind"]) == "gag":
			var pouch := ToonLoadout.for_slot(0)
			pouch.set_gag(int(info["gag_track"]), int(info["gag_level"]), int(info["goal"]), true)
			pouch.save()
		if info.has("parts"):
			quest_id = _do_parts(tasks, quest_id, info)
			info = tasks._info(quest_id)
		else:
			tasks.finish_active(quest_id)
		var npc := int(tasks._dest(tasks._entry(quest_id)))
		if npc == 1000 or (info.has("also_hq") and randf() < 0.5):
			npc = 0
		var ready: Dictionary = tasks.ready_hq() if npc == 0 else tasks.for_npc(npc)
		if ready.is_empty():
			_fail("nobody takes task %d, %s, at %s: %s" % [quest_id, info.get("caption"), npc, tasks._entry(quest_id)])
			return laff
		var card := tasks._card(tasks._entry(quest_id))
		var paid := tasks.reward_due(quest_id)
		tasks.after_pages(quest_id)
		var next := tasks.turn_in(quest_id, npc)
		if tasks._is_active(quest_id):
			_fail("task %d did not finish: %s" % [quest_id, info.get("caption")])
			return laff
		if paid >= 100 and paid <= 109:
			laff += paid - 99
		_give(card, tasks)
		quest_id = next
	return laff


## What playground_toon.gd does with a prize.
func _give(card: Dictionary, tasks: ToonTasks) -> void:
	var pockets := ToonLoadout.for_slot(0)
	if tasks.training_done() and tasks.track_id >= 0:
		pockets.set_gag(tasks.track_id, 0, 0, true)
	pockets.max_carry = maxi(pockets.max_carry, int(card.get("carry", 0)))
	pockets.save()
	var beans: GDScript = load("res://scenes/toons/jellybeans.gd")
	var had: Dictionary = beans.call("read_slot", 0)
	if int(card.get("beans", 0)) > int(had["limit"]):
		beans.call("write_slot", 0, int(had["pouch"]), int(had["bank"]), int(had["vault"]), int(card["beans"]), int(had["vault_tier"]))


## The number of the task it ends on. The next part of some tasks comes by itself.
func _do_parts(tasks: ToonTasks, quest_id: int, info: Dictionary) -> int:
	for turn in 400:
		if info.has("now") and not tasks._is_active(quest_id):
			var ahead: Array = (info["next"] as Array).filter(func(id: int) -> bool: return tasks._is_active(id))
			if ahead.size() != 1:
				_fail("task %d did not go on to its next part: %s" % [quest_id, info["caption"]])
				return quest_id
			quest_id = int(ahead[0])
			info = tasks._info(quest_id)
		var entry: Dictionary = tasks._entry(quest_id)
		if tasks._kind_done(entry, info):
			tasks.flush()
			return quest_id
		for index in (info["parts"] as Array).size():
			if _parts.is_open(info, entry["more"], index):
				_do_part(tasks, info["parts"][index], turn)
				break
	_fail("task %d cannot be finished: %s" % [quest_id, info["caption"]])
	return quest_id


func _do_part(tasks: ToonTasks, part: Dictionary, turn: int) -> void:
	var kind := String(part["kind"])
	var place := int(part["zone"])
	if (load("res://scenes/quests/taskline/task_words.gd") as GDScript).get_script_constant_map()["FACILITIES"].has(place):
		_do_inside(tasks, part, turn)
		return
	if kind in ["suit", "merits"]:
		_dress(String(part["dept"]), kind == "merits")
		return
	if kind in ["cog", "recover", "hit"]:
		var cog := _walk(part, place)
		if cog.is_empty():
			_fail("no such Cog on %d: %s" % [place, part])
			return
		if kind == "hit":
			tasks.note_events([{"kind": "hit", "place": int(cog["zone"]), "track": int((part.get("tracks", [4]) as Array)[0]), "damage": maxi(int(part.get("damage", 5)), 5), "mine": true, "first": true, "before": [int(part.get("then", 4))], "code": cog["code"], "dept": cog["dept"], "level": cog["level"]}])
			return
		tasks.note_cog_defeat(String(cog["code"]), int(cog["zone"]), String(cog["dept"]), int(cog["level"]), false, 0, false, [], {"clean": true, "round": 1, "track": int((part.get("finish", [4]) as Array)[0]), "used": [int(part.get("only", 4))], "party": 1})
		return
	match kind:
		"fish", "catch":
			var fish: Array = part.get("fish", [0, 0])
			tasks.note_fish(place, int(fish[0]), int(fish[1]))
		"boss":
			if not tasks.has_boss(String(part["boss"])):
				_fail("the door of %s stays shut" % part["boss"])
			tasks.note_events([{"kind": "boss", "boss": "somebody else", "place": place}])
			tasks.note_events([{"kind": "boss", "boss": part["boss"], "place": place}])
		"building":
			var depts := String(part.get("dept", "")).left(1)
			for letter in "smlcp":
				if depts.length() < int(part.get("mixed", 0)) and not depts.contains(letter):
					depts += letter
			tasks.note_building(depts, int(part.get("floors", 1)), place)
		"field":
			var dept := String(part.get("dept", "")).left(1)
			tasks.note_field(place, [], dept if dept != "" else "s", maxi(int(part.get("stars", 1)), 1))
		"gags":
			var asked := tasks.for_npc(int(part["npc"]))
			if not asked.has("bring") or int(asked["bring"]["many"]) != int(part["bring"]):
				_fail("%s does not ask for gags" % ToonTasks.npc_name(int(part["npc"])))
			tasks.note_gags(int(part["npc"]))
		"visit", "quiz":
			_deliver(tasks, part)
		"wanted", "guard", "hold":
			if String(part.get("key", "")) == "":
				_fail("nobody can tell whose Cogs these are: %s" % part)
			for index in (part.get("goal", 1) as int):
				tasks.note_events([{"kind": "task_win", "key": part["key"], "spot": str(index), "place": place}])
				# The same guard again is worth nothing.
				tasks.note_events([{"kind": "task_win", "key": part["key"], "spot": str(index), "place": place}])
		"escort":
			for index in int(part.get("stops", 0)):
				tasks.note_events([{"kind": "task_win", "key": part["key"], "spot": str(index), "place": place}])
			for job in tasks.open_parts(["escort"]):
				if job["part"] == part:
					for index in int(part.get("stops", 0)):
						if not _parts.beaten(job["more"], int(job["index"]), index):
							_fail("a beaten Cog stops the lost Toon again")
			tasks.note_events([{"kind": "escort", "place": place - posmod(place, 1000)}])
		"follow", "listen":
			var cog := _walk(part, place)
			if cog.is_empty() and part.has("comes") and part.has("level"):
				# It is sent just for this, so it can be higher than the street's own Cogs.
				var sent := RandomNumberGenerator.new()
				cog = (_odds.cog_at("c", _odds.type_for(int(part["level"]), sent)) as Dictionary).duplicate()
				cog["level"] = int(part["level"])
			if cog.is_empty():
				_fail("no such Cog to follow on %d: %s" % [place, part])
				return
			for _second in (int(part["goal"]) if kind == "follow" else 1):
				if part.has("comes"):
					# Some other Cog of the same sort is not the one who came.
					tasks.note_events([{"kind": kind, "place": place, "code": cog["code"], "dept": cog["dept"], "level": cog["level"]}])
					for job in tasks.open_parts([kind]):
						if job["part"] == part and int(job["left"]) != int(part["goal"]) - _second:
							_fail("any Cog will do for %s" % part)
				tasks.note_events([{"kind": kind, "place": place, "code": cog["code"], "dept": cog["dept"], "level": cog["level"], "key": part["key"]}])
		"joke":
			for index in int(part["goal"]):
				tasks.note_events([{"kind": "joke", "door": "%d:%d" % [place + 100, index], "place": place + 100}])
				tasks.note_events([{"kind": "joke", "door": "%d:%d" % [place + 100, index], "place": place + 100}])
		"treat":
			tasks.note_events([{"kind": "treat", "place": place}])
		"trolley", "beans":
			tasks.note_trolley(7)
		"phone":
			tasks.note_phone()
		"win":
			tasks.note_events([{"kind": "win", "place": place, "round": 1, "used": part.get("uses", [int(part.get("only", 4))] if not part.has("variety") else range(4, 4 + int(part["variety"]))), "lost": 0, "cogs": 2, "depts": 2, "from": ["s", "p"], "party": 1, "beside": part.has("beside")}])
		"use":
			# Practice with an old gag is worth nothing.
			var newest := maxi(tasks._newest_track(), 0)
			tasks.note_events([{"kind": "use", "place": place, "track": 4 if newest != 4 else 5, "mine": true}, {"kind": "use", "place": place, "track": newest, "mine": true}])
		_:
			tasks.note_events([{"kind": kind, "place": place, "mine": true, "damage": 12, "amount": 12, "track": 4, "fight": str(turn)}])



## Every way every task can turn out, given to a Toon and finished. Splits into parts.
func _each(part: int, parts: int) -> void:
	var turn := 0
	for number: int in _line.numbers():
		for quest_id: int in _line.picks(number):
			turn += 1
			if turn % parts != part:
				continue
			var tasks := _new_toon()
			var hood := int(_line.info(quest_id)["hood"])
			tasks.in_playground = true
			tasks.last_hood = hood
			tasks.visited = [2000] as Array[int]
			if hood != 2000:
				tasks.visited.append(hood)
			tasks._done = [101, 110] as Array[int]
			tasks.quest_carry = int(_SLOTS.get(hood, 4 if _ENDS.has(hood) else 9)) if hood != 2000 else 2
			# The old tasks before this tier opened every slot.
			if hood == 3000:
				tasks.quest_carry = 9
			if _ENDS.has(hood):
				tasks.reward_tier = int(_ENDS[hood][0]) - (1 if hood == 5000 else 3)
			else:
				tasks.reward_tier = int(_line.lane(String(_line.info(quest_id)["lane"]))["file"]["opens"]["tier"])
				_undress()
			tasks.save()
			tasks.line_try(true)
			tasks.assign(quest_id)
			var info: Dictionary = tasks._info(quest_id)
			_went += 1
			_choice = _went
			if tasks._entry(quest_id).is_empty():
				_fail("task %d could not be given" % quest_id)
			elif info.has("parts"):
				quest_id = _do_parts(tasks, quest_id, info)
				info = tasks._info(quest_id)
				if not tasks._kind_done(_again(tasks)._entry(quest_id), info):
					_fail("task %d is not done after a save" % quest_id)


## A trip through a Cog facility: what counts there, and everything that looks like it and does not.
func _do_inside(tasks: ToonTasks, part: Dictionary, turn: int) -> void:
	var kind := String(part["kind"])
	var place := int(part["zone"])
	# The next one over does not count. With a choice, the easiest one and the yard do not.
	var wrong: Array[int] = [place + (100 if place % 1000 != 800 else -100)]
	if part.has("zones"):
		place = int((part["zones"] as Array)[_choice % (part["zones"] as Array).size()])
		wrong = [int(_EASIEST[_parts.hood_of(place)]), _parts.hood_of(place)]
	var letter: String = {10: "c", 11: "s", 12: "m", 13: "l", 14: "p"}[floori(place / 1000.0)]
	var had := _count_in(tasks, part)
	if kind in ["cog", "recover"]:
		for toons: int in ([1, 2, 3, 4] if part.has("tough") and had == 0 else [1]):
			var level: int = _parts.tough(part, toons) if part.has("tough") else 3
			if part.has("tough"):
				tasks.note_cog_defeat("tm", place, letter, level - 1, false, 0, false, [], {"party": toons})
				if _count_in(tasks, part) != had:
					_fail("a level %d Cog is tough for %d Toons in %d" % [level - 1, toons, place])
			for other in wrong:
				tasks.note_cog_defeat("tm", other, letter, 12, false, 0, false, [], {"party": toons})
			if _count_in(tasks, part) != had:
				_fail("a Cog from another facility counts for %d" % place)
			tasks.note_cog_defeat("tm", place, letter, level, false, 0, false, [], {"party": toons})
			# The last one can bring the next part by itself, and then this one is gone.
			if _count_in(tasks, part) < 0 and had + 1 >= int(part["goal"]):
				return
			if part.has("tough") and _count_in(tasks, part) != had + 1:
				_fail("a level %d Cog is not tough for %d Toons in %d" % [level, toons, place])
			had = _count_in(tasks, part)
			if had >= int(part["goal"]) or had == 0:
				return
		return
	if kind == "win":
		tasks.note_events([{"kind": "win", "place": place, "round": 5 if part.has("rounds") else 1, "used": [4], "lost": 0}])
		if part.has("rounds") and _count_in(tasks, part) != had:
			_fail("a slow battle counts in %d" % place)
		if part.has("breaks") and turn == 1:
			tasks.note_events([{"kind": "sad", "breaks": "sad"}])
			if _count_in(tasks, part) != 0:
				_fail("going sad does not break a run in %d" % place)
		if part.has("rounds"):
			tasks.note_events([{"kind": "win", "place": place, "round": 4, "used": [4], "lost": 0}])
		return
	if kind == "find":
		tasks.note_events([{"kind": "find", "place": place, "key": "0:0"}])
		if _count_in(tasks, part) != had:
			_fail("anything at all can be found in %d" % place)
		for other in wrong:
			tasks.note_events([{"kind": "find", "place": other, "key": part["key"]}])
			if _count_in(tasks, part) != had:
				_fail("something from %d is found in %d" % [place, other])
		tasks.note_events([{"kind": "find", "place": place, "key": part["key"]}])
		return
	if bool(part.get("upright", false)):
		tasks.note_events([{"kind": "sad", "breaks": "sad"}])
		tasks.note_events([{"kind": kind, "place": place}])
		if _count_in(tasks, part) != had:
			_fail("%d counts for a Toon who went sad" % place)
	_parts.fell = false
	for other in wrong:
		_clear(tasks, kind, other)
		if _count_in(tasks, part) != had:
			_fail("finishing %d counts for %d" % [other, place])
	_clear(tasks, kind, place)


func _clear(tasks: ToonTasks, kind: String, place: int) -> void:
	match kind:
		"factory":
			tasks.note_factory(place)
		"mint":
			tasks.note_mint(place)
		"office":
			tasks.note_office(place)
		"course":
			tasks.note_course(place)
		"hall":
			tasks.note_hall(place)


func _count_in(tasks: ToonTasks, part: Dictionary) -> int:
	for entry in tasks._active:
		var info: Dictionary = tasks._info(int(entry["id"]))
		for index: int in (info.get("parts", []) as Array).size():
			if String(info["parts"][index].get("key", "")) == String(part["key"]):
				return _parts.count_of(entry["more"], index)
	return -1


const _SUIT_DEPTS := "clmsp"


func _undress() -> void:
	var page: GDScript = load("res://scenes/shticker/disguise_page.gd")
	page.call("_write_disk", {"parts": [0, 0, 0, 0, 0], "merits": [0, 0, 0, 0, 0], "types": [0, 0, 0, 0, 0], "levels": [0, 0, 0, 0, 0]})


## Each of the four places once gives the whole suit, and one place on its own does not.
func _dress(letter: String, paid: bool) -> void:
	var page: GDScript = load("res://scenes/shticker/disguise_page.gd")
	var dept := _SUIT_DEPTS.find(letter)
	if not paid:
		var hood: int = [10000, 13000, 12000, 11000, 14000][dept]
		for zone: int in page.get("PARTS_PAID"):
			if zone - zone % 1000 == hood:
				if page.call("suit_complete", dept):
					_fail("the %s suit is finished before the last place" % letter)
				page.call("grant_parts", zone)
		if not page.call("suit_complete", dept):
			_fail("four places do not make the %s suit" % letter)
		return
	# Checked by itself, this one still needs the suit from the part before it.
	if not page.call("suit_complete", dept):
		_dress(letter, false)
	var record: Dictionary = page.call("_read_disk")
	(record["merits"] as Array)[dept] = 1000000
	page.call("_write_disk", record)


const _HQ_LAFF: Dictionary = {"sell": 3, "cash": 5, "law": 6, "boss": 3, "proto": 4}


## All five Cog HQs in a row, by a Toon who is still on the old tasks or on the new ones.
func _play_hq(index: int) -> void:
	_went += 1
	_choice = index
	var tasks := _new_toon()
	_undress()
	tasks.in_playground = true
	tasks.last_hood = 5000
	tasks.visited = [2000, 1000, 5000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 400, 401] as Array[int]
	# Half of them have found the things in the playgrounds that the leaders talk about.
	var knows := index % 2 == 1
	if knows:
		for number: int in [2421, 2491, 4421, 4500, 5481, 5500, 3520, 6251, 6291, 7231, 7261]:
			tasks._done.append(int(_line.picks(number)[0]))
	tasks.quest_carry = 9
	tasks.save()
	tasks.line_try(true)
	var loadout := ToonLoadout.for_slot(0)
	var beans: GDScript = load("res://scenes/toons/jellybeans.gd")
	beans.call("write_slot", 0, 0, 0, 0, 1000, 0)
	for file: Dictionary in _line.files():
		if not file.has("opens") or bool(file.get("side", false)) or bool(file["opens"].get("nation", false)):
			continue
		var home: Dictionary = file["lanes"][0]
		var lane_id := String(home["id"])
		var short := lane_id.get_slice(".", 0)
		tasks.reward_tier = int(file["opens"]["tier"]) - 1
		tasks.save()
		tasks = ToonTasks.for_slot(0)
		if not _hq_cards(tasks, 0, lane_id).is_empty() or tasks.leader_note(90000).is_empty():
			_fail("%s is open too early, or Lord Lowden Clear does not say why it is not" % short)
		tasks.reward_tier = int(file["opens"]["tier"])
		tasks.save()
		tasks = ToonTasks.for_slot(0)
		var laff := 0
		for step: int in (home["steps"] as Array).size():
			var from: int = 0 if step == 0 and index % 4 < 2 else (90000 if step == 0 else int(home["from"]))
			if step > 0 and not _hq_cards(tasks, 0, lane_id).is_empty():
				_fail("a Toon HQ officer hands out %s step %d" % [short, step + 1])
			if bool((home["steps"][step] as Dictionary).get("story", false)):
				if not _hq_cards(tasks, from, lane_id).is_empty() or tasks.leader_note(from).is_empty():
					_fail("the C.R.D. can be asked for before the last piece")
				tasks.line["party"] = true
				tasks.save()
			var cards := _hq_cards(tasks, from, lane_id)
			if cards.size() != 1:
				_fail("%s step %d has %d tasks at %d, line %s" % [short, step + 1, cards.size(), from, tasks.line.get("at")])
				return
			var card: Dictionary = cards[0]
			var pay := int(card.get("pay", 0))
			if pay != tasks._line_pay(int(home["steps"][step]["pay"])) and pay != int(home["steps"][step]["pay"]):
				_fail("%s step %d pays %d" % [short, step + 1, pay])
			if index < 2:
				print("%s %d: %s | %s | %s" % [short, step + 1, card["caption"], String(card["where"]).replace("\n", ", "), tasks._poster_reward(int(card["id"]), pay)])
			tasks.assign(int(card["id"]), from, pay)
			tasks = _again(tasks)
			var spoken := tasks.after_pages(int(card["id"]))
			for page in spoken:
				if page == "" or page.contains("%") or page.contains("{"):
					_fail("%s step %d says %s" % [short, step + 1, page])
			laff += _finish(tasks, int(card["id"]))
			tasks = _again(tasks)
		if laff != int(_HQ_LAFF[short]):
			_fail("%s gives %d Laff" % [short, laff])
		if tasks.titles().size() != _HQ_LAFF.keys().find(short) + 1 or tasks.title_text() != String(ToonTasks.TITLES[tasks.titles()[-1]]):
			_fail("%s gives no title: %s" % [short, tasks.line.get("titles")])
		if not tasks.lane_done(short + ".field"):
			_fail("the place kept for the %s Field Office is in the way" % short)
	var closet: GDScript = load("res://scenes/catalog/catalog_closet.gd")
	# A shirt, shorts and a skirt. Every Toon can wear all of them.
	if (closet.call("prize_clothes", 5101) as Array).size() != 3:
		_fail("the Factory Outfit has %d pieces" % (closet.call("prize_clothes", 5101) as Array).size())
	for reward_id: int in ToonTasks.OUTFITS:
		# The lab coats come from Flippy, not from the leaders.
		if reward_id == 5106:
			continue
		for item: Dictionary in closet.call("prize_clothes", reward_id):
			if not (closet.call("wearable_ids", "clothes") as Array).has(int(item["id"])):
				_fail("%s is not in the wardrobe" % item["name"])
	var worn := tasks.title_text()
	for turn in 6:
		tasks.turn_title(1)
	if tasks.title_text() != worn:
		_fail("going through the titles does not come back round")


## Nothing of it is there before the party and the last laugh. Then it goes from Toon HQ to Lord
## Lowden Clear, down the tunnel, and on to Doug Tunnels behind his door.
func _play_chair(index: int) -> void:
	_went += 1
	const LANE := "chair.closet"
	const DOUG := 90006
	var tasks := _new_toon()
	_undress()
	tasks.in_playground = true
	tasks.last_hood = 2000
	tasks.visited = [2000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 400, 401] as Array[int]
	tasks.quest_carry = 9
	tasks.reward_tier = 7
	if _hard:
		tasks.start_hard()
	tasks.save()
	tasks.line_try(true)
	# The Cog HQs are behind them, as they are for everybody who has had the last laugh.
	if not tasks.line.has("at"):
		tasks.line["at"] = {}
	for file: Dictionary in _line.files():
		if file.has("opens") and not bool(file["opens"].get("nation", false)):
			for lane: Dictionary in file["lanes"]:
				(tasks.line["at"] as Dictionary)[String(lane["id"])] = (lane["steps"] as Array).size()
	tasks.save()
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("write_slot", 0, 0, 0, 0, 1000, 0)
	var rows := tasks.line_progress().size()
	for npc: int in [0, 90000, DOUG]:
		if not _hq_cards(tasks, npc, LANE).is_empty():
			_fail("%d talks about the Rangers before the tunnel is open" % npc)
	tasks.note_ending()
	if tasks.nation_open() or not _hq_cards(tasks, 0, LANE).is_empty():
		_fail("the party alone opens the tunnel")
	tasks.note_laugh()
	tasks = _again(tasks)
	if tasks.line_progress().size() != rows + 1:
		_fail("the ToonTasks page does not show Cog Nation once it is open")
	if tasks.closet_locks() != 3:
		_fail("the Broom Closet has %d locks" % tasks.closet_locks())
	if not _hq_cards(tasks, DOUG, LANE).is_empty():
		_fail("Doug Tunnels hands out the first task himself")
	# Half of them go to Lord Lowden Clear without asking Toon HQ.
	var first := _hq_cards(tasks, 0 if index % 2 == 0 else 90000, LANE)
	if first.size() != 1:
		_fail("the first task is offered %d times" % first.size())
		return
	tasks.assign(int(first[0]["id"]), 0 if index % 2 == 0 else 90000, int(first[0]["pay"]))
	if index % 2 == 0:
		var card := tasks.for_npc(90000)
		if not bool(card.get("ready", false)) or tasks.turn_in(int(card["id"]), 90000) == 0:
			_fail("Lord Lowden Clear has nothing more to say")
	var said: Array[String] = []
	# What happens, in order, and what has to come after it.
	for turn: Array in [["sheet", "reach"], ["reach", "find"], ["scarf", "find"], ["scarf", "find"], ["map", "find"], ["sandwich", "cog"]]:
		tasks = _again(tasks)
		match String(turn[0]):
			"sheet":
				_clue(tasks, 6000, "")
			"reach":
				tasks.note_events([{"kind": "reach", "place": 20300}] as Array[Dictionary])
				if tasks.open_parts(["reach"]).is_empty():
					_fail("the room under the cabin counts as Pipeline Pass")
				tasks.note_events([{"kind": "reach", "place": 20100}] as Array[Dictionary])
			_:
				_clue(tasks, 20100, String(turn[0]))
		said.append(String(turn[0]))
		if tasks.open_parts([turn[1]]).is_empty():
			_fail("after %s there is no %s" % [", ".join(said), turn[1]])
			return
	tasks = _again(tasks)
	var wanted := 13 if _hard else 10
	for beaten in wanted:
		if bool(tasks.for_npc(DOUG).get("ready", false)):
			_fail("Doug Tunnels is there after %d Cogs" % beaten)
		tasks.note_events([{"kind": "cog", "code": "mb", "dept": "m", "level": 10, "place": 20100}] as Array[Dictionary])
	if tasks.news.size() != 1:
		_fail("the last Cog says %d things" % tasks.news.size())
	for step in 3:
		tasks = _again(tasks)
		if tasks.has_boss("pressure_point") or tasks.closet_keys() != 0:
			_fail("the boiler room is open at step %d" % (step + 1))
		if step >= 1:
			var next := _hq_cards(tasks, DOUG, LANE)
			if next.size() != 1 or not _hq_cards(tasks, 0, LANE).is_empty():
				_fail("Doug Tunnels has %d tasks" % next.size())
				return
			tasks.assign(int(next[0]["id"]), DOUG, int(next[0]["pay"]))
			if step == 2:
				if not tasks.has_boss("pressure_point") or bool(tasks.for_npc(DOUG).get("ready", false)):
					_fail("the task for the Pressure Point does not open his door")
				tasks.note_mini_boss("wet_blanket", 2000)
				if bool(tasks.for_npc(DOUG).get("ready", false)):
					_fail("any boss will do for the Dustpan Key")
				tasks.note_mini_boss("pressure_point", 20100)
				tasks = _again(tasks)
			for job in tasks.open_parts(["listen"]):
				tasks.note_events([{"kind": "listen", "code": "mb", "dept": "m", "level": 10, "place": 20100}] as Array[Dictionary])
				if tasks.open_parts(["listen"]).is_empty():
					_fail("any Cog will do to listen to")
				tasks.note_events([{"kind": "listen", "key": job["part"]["key"], "code": "mb", "dept": "m", "level": 10, "place": 20100}] as Array[Dictionary])
		var card := tasks.for_npc(DOUG)
		if not bool(card.get("ready", false)):
			_fail("Doug Tunnels does not take back step %d" % (step + 1))
			return
		var pay := tasks.reward_due(int(card["id"]))
		if index == 0:
			print("chair %d: %s | %s | %s" % [step + 1, card["caption"], String(card["where"]).replace("\n", ", "), tasks._poster_reward(int(card["id"]), pay)])
		if pay <= 0:
			_fail("step %d pays nothing" % (step + 1))
		tasks.turn_in(int(card["id"]), DOUG)
	tasks = _again(tasks)
	if tasks.lane_done(LANE) or tasks.closet_locks() != 2 or tasks.closet_keys() != 1:
		_fail("the Dustpan Key does not take one lock off the door")
	for step: int in [9, 10]:
		tasks = _again(tasks)
		var next := _hq_cards(tasks, DOUG, LANE)
		if next.size() != 1:
			_fail("Doug Tunnels has %d tasks at step %d" % [next.size(), step])
			return
		tasks.assign(int(next[0]["id"]), DOUG, int(next[0]["pay"]))
		if tasks.has_boss("clean_sweep") != (step == 10):
			_fail("the door of the Clean Sweep is wrong at step %d" % step)
		if bool(tasks.for_npc(DOUG).get("ready", false)):
			_fail("step %d is done before it starts" % step)
		if step == 9:
			for _beaten in 400:
				if bool(tasks.for_npc(DOUG).get("ready", false)):
					break
				tasks.note_cog_defeat("mb", 20100, "m", 10, false, 0, false, [], {})
		else:
			tasks.note_mini_boss("pressure_point", 20100)
			if bool(tasks.for_npc(DOUG).get("ready", false)):
				_fail("any boss will do for the Mop Key")
			tasks.note_mini_boss("clean_sweep", 20100)
		tasks = _again(tasks)
		var card := tasks.for_npc(DOUG)
		if not bool(card.get("ready", false)):
			_fail("Doug Tunnels does not take back step %d" % step)
			return
		var pay := tasks.reward_due(int(card["id"]))
		if index == 0:
			print("chair %d: %s | %s | %s" % [step, card["caption"], String(card["where"]).replace("\n", ", "), tasks._poster_reward(int(card["id"]), pay)])
		tasks.turn_in(int(card["id"]), DOUG)
	tasks = _again(tasks)
	if tasks.lane_done(LANE) or tasks.closet_locks() != 1 or tasks.closet_keys() != 2:
		_fail("the Mop Key does not take two locks off the door")
	for step: int in [11, 12, 13, 14]:
		tasks = _again(tasks)
		var next := _hq_cards(tasks, DOUG, LANE)
		if next.size() != 1:
			_fail("Doug Tunnels has %d tasks at step %d" % [next.size(), step])
			return
		tasks.assign(int(next[0]["id"]), DOUG, int(next[0]["pay"]))
		if tasks.has_boss("lockout") != (step == 12):
			_fail("the door of The Lockout is wrong at step %d" % step)
		if tasks.closet_shut() != (step < 14):
			_fail("the Broom Closet is wrong at step %d" % step)
		var back := 90000 if step == 14 else DOUG
		if step < 14 and bool(tasks.for_npc(back).get("ready", false)):
			_fail("step %d is done before it starts" % step)
		match step:
			11:
				tasks.note_building("m", 4, 20100, [100])
				tasks.note_events([{"kind": "fort", "place": 20200}] as Array[Dictionary])
				if bool(tasks.for_npc(back).get("ready", false)):
					_fail("a building or a Stronghold on Red Tape Row will do for the code")
				tasks.note_events([{"kind": "fort", "place": 20100}] as Array[Dictionary])
			12:
				tasks.note_mini_boss("clean_sweep", 20100)
				if bool(tasks.for_npc(back).get("ready", false)):
					_fail("any boss will do for the Broom Key")
				tasks.note_mini_boss("lockout", 20100)
			13:
				if tasks.closet_locks() != 0:
					_fail("there is a lock left when the closet can be opened")
				tasks.open_closet()
		tasks = _again(tasks)
		var card := tasks.for_npc(back)
		if not bool(card.get("ready", false)):
			_fail("%d does not take back step %d" % [back, step])
			return
		var pay := tasks.reward_due(int(card["id"]))
		if index == 0:
			print("chair %d: %s | %s | %s" % [step, card["caption"], String(card["where"]).replace("\n", ", "), tasks._poster_reward(int(card["id"]), pay)])
		tasks.turn_in(int(card["id"]), back)
	tasks = _again(tasks)
	if not tasks.lane_done(LANE) or tasks.closet_shut() or tasks.closet_keys() != 3:
		_fail("it does not end with the Rangers out")
	if not tasks.titles().has(5008):
		_fail("nobody is an Honorary Ranger")
	var closet: GDScript = load("res://scenes/catalog/catalog_closet.gd")
	if (closet.call("prize_clothes", 5107) as Array).size() != 3:
		_fail("the Ranger uniform is not three pieces")


func _clue(tasks: ToonTasks, place: int, spot: String) -> void:
	for job in tasks.open_parts(["find"]):
		tasks.note_events([{"kind": "find", "key": job["part"]["key"], "place": place, "spot": spot}] as Array[Dictionary])


## Flippy gives all of it and takes all of it back, and each chapter waits for its playground.
func _play_silly(index: int) -> void:
	_went += 1
	var tasks := _new_toon()
	_undress()
	tasks.in_playground = true
	tasks.last_hood = 2000
	tasks.visited = [2000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 400, 401] as Array[int]
	tasks.quest_carry = 9
	tasks.save()
	tasks.line_try(true)
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("write_slot", 0, 0, 0, 0, 1000, 0)
	var home: Dictionary = _line.lane("silly.meter")
	for step: int in (home["steps"] as Array).size():
		var needs := maxi(int((home["steps"][step] as Dictionary).get("tier", 0)), int(home["file"]["opens"]["tier"]))
		if tasks.reward_tier < needs:
			tasks.reward_tier = needs - 1
			tasks.save()
			tasks = ToonTasks.for_slot(0)
			if not _hq_cards(tasks, 2001, "silly.meter").is_empty():
				_fail("silly step %d is open before tier %d" % [step + 1, needs])
			if step > 0 and tasks.chapter_note(2001).is_empty():
				_fail("Flippy does not say why silly step %d is not open" % (step + 1))
			tasks.reward_tier = needs
			tasks.save()
			tasks = ToonTasks.for_slot(0)
		for other: int in [0, 90000]:
			if not _hq_cards(tasks, other, "silly.meter").is_empty():
				_fail("somebody else hands out silly step %d" % (step + 1))
		var cards := _hq_cards(tasks, 2001, "silly.meter")
		if cards.size() != 1 or tasks.lane_step("silly.meter") != step:
			_fail("silly step %d has %d tasks, and the meter is at %d" % [step + 1, cards.size(), tasks.lane_step("silly.meter")])
			return
		var card: Dictionary = cards[0]
		var pay := int(card.get("pay", 0))
		if index == 0:
			print("silly %d: %s | %s | %s" % [step + 1, card["caption"], String(card["where"]).replace("\n", ", "), tasks._poster_reward(int(card["id"]), pay)])
		tasks.assign(int(card["id"]), 2001, pay)
		tasks = _again(tasks)
		if tasks.has_boss("wet_blanket") != (step == 12):
			_fail("the ladder is there at silly step %d" % (step + 1))
		_finish(tasks, int(card["id"]))
		tasks = _again(tasks)
	if not tasks.lane_done("silly.meter") or not _hq_cards(tasks, 2001, "silly.meter").is_empty():
		_fail("the Silly Meter is never finished")
	var closet: GDScript = load("res://scenes/catalog/catalog_closet.gd")
	for item: Dictionary in closet.call("prize_clothes", 5106):
		if not (closet.call("wearable_ids", "clothes") as Array).has(int(item["id"])):
			_fail("%s is not in the wardrobe" % item["name"])
	tasks.note_silly()
	if not _again(tasks).silly_day():
		_fail("there is no silly day after it")


func _hq_cards(tasks: ToonTasks, npc_id: int, lane_id: String) -> Array[Dictionary]:
	return tasks.offers_for(npc_id).filter(func(card: Dictionary) -> bool: return String(card.get("lane", "")) == lane_id)


## A visit, with everything that can go wrong with what is being carried.
func _deliver(tasks: ToonTasks, part: Dictionary) -> void:
	var npc := int(part["npc"])
	var who := ToonTasks.npc_name(npc)
	if part.has("hot") or part.has("fragile"):
		tasks.watch_carried(false)
		for job in tasks.open_parts(["visit"]):
			if job["part"] == part and part.has("hot"):
				(job["more"]["carry"] as Dictionary)[str(job["index"])] = int(Time.get_unix_time_from_system()) - int(part["hot"]) - 5
		var gone := tasks.watch_carried(part.has("fragile"))
		if gone.is_empty():
			_fail("nothing spoils on the way to %s" % who)
		# They may still have something to say about another task.
		if tasks.for_npc(npc).get("stop", []) == part.get("say", ["Thanks for stopping by!"]):
			_fail("%s takes something spoiled" % who)
		var giver := int(part.get("giver", 0))
		if not tasks.needs_new(giver):
			_fail("%s has no new one" % ToonTasks.npc_name(giver))
		for entry in tasks._active:
			for job in tasks.open_parts(["visit"]):
				if int(job["id"]) == int(entry["id"]) and job["part"] == part:
					var the_card := tasks._card(entry)
					if not bool(the_card.get("free_trip", false)):
						_fail("no free ride back to %s" % ToonTasks.npc_name(giver))
		if tasks.renew_carried(giver).is_empty() or tasks.needs_new(giver):
			_fail("%s did not give a new one" % ToonTasks.npc_name(giver))
	if bool(part.get("ambush", false)):
		tasks.note_events([{"kind": "task_win", "key": part["key"], "spot": "0", "place": 2000}])
		for job in tasks.open_parts(["visit"]):
			if job["part"] == part and not _parts.beaten(job["more"], int(job["index"])):
				_fail("the ambush at %s comes twice" % who)
	var card := tasks.for_npc(npc)
	if not card.has("stop"):
		_fail("%s does not know why you came" % who)
	if String(part["kind"]) == "quiz":
		if not card.has("quiz"):
			_fail("%s does not ask for the punchline" % who)
		tasks.note_quiz(npc)
	else:
		tasks.note_visit(npc)


## A Toon who finished Toontown Central the old way, did some of the old Dock and joins.
func _play_old_dock(index: int) -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 1000
	tasks.visited = [2000, 1000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 164, 165, 166, 167, 168, 169, 170, 171, 172, 400] as Array[int]
	tasks.reward_tier = 4
	tasks.track_id = 0
	tasks.track_progress = 65535
	tasks.quest_carry = 4
	tasks.teleport = [2000] as Array[int]
	tasks.save()
	var pockets := ToonLoadout.for_slot(0)
	pockets.max_carry = 25
	pockets.save()
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("write_slot", 0, 0, 0, 0, 300, 0)
	var laff := 25
	var steps := index % 40
	for turn in steps:
		var offers: Array[Dictionary] = _story(tasks)
		if offers.is_empty() or tasks.reward_tier >= 7:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var left: Array[Dictionary] = _story(tasks)
	if index % 3 == 0 and not left.is_empty():
		tasks.assign(int(left[0]["id"]), 0, int(left[0].get("pay", 0)))
	var before := tasks.snapshot()
	var had := laff
	tasks.line_try(true)
	tasks = _again(tasks)
	for key: String in ["teleport", "track_id", "track_progress", "quest_carry"]:
		if str(tasks.snapshot()[key]) != str(before[key]):
			_fail("joining changed %s" % key)
	var said := "old Dock Toon after %d tasks, %d Laff, tier %d, trained %s, credit %s, at %s" % [steps, had, int(before["reward_tier"]), tasks.track_progress, tasks.line.get("laff"), tasks.line.get("at", {})]
	print(said)
	laff = _play(tasks, laff, 1000)
	_look_end(ToonTasks.for_slot(0), said, laff, 1000)
	if laff < 34 or laff > 36:
		_fail("%s: ends with %d Laff, not 34" % [said, laff])


## A Toon who finished the Dock the old way, did some of the old Daisy Gardens and joins.
func _play_old_garden(index: int) -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 5000
	tasks.visited = [2000, 1000, 5000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 164, 165, 166, 167, 168, 169, 170, 171, 172, 400, 401] as Array[int]
	tasks.reward_tier = 7
	tasks.track_id = 2
	tasks.track_progress = 65535
	tasks.quest_carry = 4
	tasks.teleport = [2000, 1000] as Array[int]
	tasks.save()
	var pockets := ToonLoadout.for_slot(0)
	pockets.max_carry = 30
	pockets.save()
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("write_slot", 0, 0, 0, 0, 350, 0)
	var laff := 34
	var steps := index % 12
	for turn in steps:
		var offers: Array[Dictionary] = _story(tasks)
		if offers.is_empty() or tasks.reward_tier >= 8:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var left: Array[Dictionary] = _story(tasks)
	if index % 3 == 0 and not left.is_empty():
		tasks.assign(int(left[0]["id"]), 0, int(left[0].get("pay", 0)))
	var before := tasks.snapshot()
	var had := laff
	tasks.line_try(true)
	tasks = _again(tasks)
	for key: String in ["teleport", "track_id", "track_progress", "quest_carry"]:
		if str(tasks.snapshot()[key]) != str(before[key]):
			_fail("joining changed %s" % key)
	var said := "old Gardens Toon after %d tasks, %d Laff, tier %d, credit %s, at %s" % [steps, had, int(before["reward_tier"]), tasks.line.get("laff"), tasks.line.get("at", {})]
	print(said)
	laff = _play(tasks, laff, 5000)
	_look_end(ToonTasks.for_slot(0), said, laff, 5000)
	print("  ends with %d Laff" % laff)


func _play_old_melody(index: int) -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 4000
	tasks.visited = [2000, 1000, 5000, 4000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 164, 165, 166, 167, 168, 169, 170, 171, 172, 400, 401] as Array[int]
	tasks.reward_tier = 8
	tasks.track_id = 2 if index % 2 == 0 else 6
	tasks.track_progress = 65535
	# The old tasks opened the sixth slot at the end of Daisy Gardens.
	tasks.quest_carry = 6
	tasks.teleport = [2000, 1000, 5000] as Array[int]
	tasks.save()
	var pockets := ToonLoadout.for_slot(0)
	pockets.max_carry = 35
	for track: int in [0 if index % 4 < 2 else 3, tasks.track_id]:
		pockets.set_gag(track, 0, 0, true)
	pockets.save()
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("write_slot", 0, 0, 0, 0, 400, 0)
	var laff := 40
	var steps := index % 24
	for turn in steps:
		var offers: Array[Dictionary] = _story(tasks)
		if offers.is_empty() or tasks.reward_tier >= 11:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var left: Array[Dictionary] = _story(tasks)
	if index % 3 == 0 and not left.is_empty():
		tasks.assign(int(left[0]["id"]), 0, int(left[0].get("pay", 0)))
	var before := tasks.snapshot()
	var had := laff
	tasks.line_try(true)
	tasks = _again(tasks)
	for key: String in ["teleport", "track_id", "track_progress", "quest_carry"]:
		if str(tasks.snapshot()[key]) != str(before[key]):
			_fail("joining changed %s" % key)
	var said := "old Melodyland Toon after %d tasks, %d Laff, tier %d, credit %s, at %s" % [steps, had, int(before["reward_tier"]), tasks.line.get("laff"), tasks.line.get("at", {})]
	print(said)
	if int(before["reward_tier"]) >= 11:
		_went += 1
		return
	laff = _play(tasks, laff, 4000)
	_look_end(ToonTasks.for_slot(0), said, laff, 4000)
	print("  ends with %d Laff" % laff)


func _play_old_dream(index: int) -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 9000
	tasks.visited = [2000, 1000, 5000, 4000, 9000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 164, 165, 166, 167, 168, 169, 170, 171, 172, 400, 401, 4002] as Array[int]
	tasks.reward_tier = 11
	tasks.track_id = 2 if index % 2 == 0 else 6
	tasks.track_progress = 65535
	# The old tasks opened the sixth slot at the end of Daisy Gardens.
	tasks.quest_carry = 6
	tasks.teleport = [2000, 1000, 5000, 4000] as Array[int]
	tasks.save()
	var pockets := ToonLoadout.for_slot(0)
	pockets.max_carry = 45
	for track: int in [0 if index % 4 < 2 else 3, tasks.track_id, 1]:
		pockets.set_gag(track, 0, 0, true)
	pockets.save()
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("write_slot", 0, 0, 0, 0, 500, 0)
	var laff := 49
	var steps := index % 26
	for turn in steps:
		var offers: Array[Dictionary] = _story(tasks)
		if offers.is_empty() or tasks.reward_tier >= 14:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var left: Array[Dictionary] = _story(tasks)
	if index % 3 == 0 and not left.is_empty():
		tasks.assign(int(left[0]["id"]), 0, int(left[0].get("pay", 0)))
	var before := tasks.snapshot()
	var had := laff
	tasks.line_try(true)
	tasks = _again(tasks)
	for key: String in ["teleport", "track_id", "quest_carry"]:
		if str(tasks.snapshot()[key]) != str(before[key]):
			_fail("joining changed %s" % key)
	var said := "old Dreamland Toon after %d tasks, %d Laff, tier %d, credit %s, at %s" % [steps, had, int(before["reward_tier"]), tasks.line.get("laff"), tasks.line.get("at", {})]
	print(said)
	if int(before["reward_tier"]) >= 14:
		_went += 1
		return
	# A Toon who is training a gag finishes that first, and then Dreamland begins.
	for turn in 80:
		if tasks.line_hood() == 9000 or tasks.reward_tier >= 14:
			break
		var ids: Array[int] = []
		for entry in tasks._active:
			ids.append(int(entry["id"]))
		if ids.is_empty():
			var old: Array[Dictionary] = _story(tasks)
			if old.is_empty():
				_fail("%s: no more training" % said)
				break
			tasks.assign(int(old[0]["id"]), 0, int(old[0].get("pay", 0)))
			ids = [int(old[0]["id"])] as Array[int]
		laff += _finish(tasks, ids[0])
		tasks = _again(tasks)
	if tasks.line_hood() != 9000:
		_fail("%s: never gets to Dreamland, tier %d" % [said, tasks.reward_tier])
		return
	print("  begins Dreamland at tier %d with %d Laff, credit %s" % [tasks.reward_tier, laff, tasks.line.get("laff")])
	laff = _play(tasks, laff, 9000)
	_look_end(ToonTasks.for_slot(0), said, laff, 9000)
	print("  ends with %d Laff" % laff)


func _play_old_brrrgh(index: int) -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 9000
	tasks.visited = [2000, 1000, 5000, 4000, 3000, 9000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 164, 165, 166, 167, 168, 169, 170, 171, 172, 400, 401, 4002, 5001 + index % 8] as Array[int]
	tasks.reward_tier = 14
	tasks.track_id = 1
	tasks.track_progress = 65535
	tasks.quest_carry = 9
	tasks.teleport = [2000, 1000, 5000, 4000, 3000] as Array[int]
	tasks.save()
	var pockets := ToonLoadout.for_slot(0)
	pockets.max_carry = 60
	# One Toon in eight still has the mix-up that left them a gag track short.
	for track: int in [0, 1, 2] if index % 8 == 7 else [0, 1, 2, 3]:
		pockets.set_gag(track, 0, 0, true)
	pockets.save()
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("write_slot", 0, 0, 0, 0, 650, 0)
	var laff := 67
	var steps := index % 26
	for turn in steps:
		var offers: Array[Dictionary] = _story(tasks)
		if offers.is_empty() or tasks.reward_tier >= 18:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var before := tasks.snapshot()
	tasks.line_try(true)
	tasks = _again(tasks)
	for key: String in ["teleport", "track_id", "quest_carry"]:
		if str(tasks.snapshot()[key]) != str(before[key]):
			_fail("joining changed %s" % key)
	var said := "old Toon after Dreamland, %d tasks, %d Laff, tier %d, credit %s, at %s" % [steps, laff, int(before["reward_tier"]), tasks.line.get("laff"), tasks.line.get("at", {})]
	print(said)
	if int(before["reward_tier"]) >= 18:
		_went += 1
		return
	if (tasks.makeup_choice() != 0) != (index % 8 == 7):
		_fail("%s: the wrong Toons are offered a gag to make up for, %s with %s" % [said, tasks.makeup_choice(), tasks._owned_tracks()])
	if tasks.line_hood() != 3000:
		_fail("%s: is not in The Brrrgh" % said)
		return
	laff = _play(tasks, laff, 3000)
	_look_end(ToonTasks.for_slot(0), said, laff, 3000)
	print("  ends with %d Laff" % laff)


func _play_old_acorn(index: int) -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 3000
	tasks.visited = [2000, 1000, 5000, 4000, 3000, 9000] as Array[int]
	if index % 2 == 0:
		tasks.visited.append(19000)
	if index % 3 == 0:
		tasks.visited.append(7000)
	tasks._done = [101, 110, 145, 150, 175, 164, 165, 166, 167, 168, 169, 170, 171, 172, 400, 401, 4002, 5001 + index % 8] as Array[int]
	tasks.reward_tier = 18
	tasks.track_id = 1
	tasks.track_progress = 65535
	tasks.quest_carry = 9
	tasks.teleport = [2000, 1000, 5000, 4000, 3000, 9000] as Array[int]
	tasks.save()
	var pockets := ToonLoadout.for_slot(0)
	pockets.max_carry = 120
	# One Toon in eight still has the mix-up that left them a gag track short.
	for track: int in [0, 1, 2] if index % 8 == 7 else [0, 1, 2, 3]:
		pockets.set_gag(track, 0, 0, true)
	pockets.save()
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("write_slot", 0, 0, 0, 0, 1000, 0)
	var laff := 103
	var steps := index % 40
	for turn in steps:
		var offers: Array[Dictionary] = _story(tasks)
		if offers.is_empty() or tasks.reward_tier >= 50:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var before := tasks.snapshot()
	tasks.line_try(true)
	tasks = _again(tasks)
	for key: String in ["track_id", "quest_carry"]:
		if str(tasks.snapshot()[key]) != str(before[key]):
			_fail("joining changed %s" % key)
	var said := "old Toon after The Brrrgh, %d tasks, %d Laff, tier %d, credit %s, at %s" % [steps, laff, int(before["reward_tier"]), tasks.line.get("laff"), tasks.line.get("at", {})]
	print(said)
	if tasks.has_teleport(19000) != (index % 2 == 0):
		_fail("%s: the way to Acorn Acres changed" % said)
	for key: String in ["carry", "beans"]:
		if int(tasks.limits_earned()[key]) < {"carry": 120, "beans": 1000}[key]:
			_fail("%s: a bigger %s was lost" % [said, key])
	if (tasks.makeup_choice() != 0) != (index % 8 == 7):
		_fail("%s: the wrong Toons are offered a gag to make up for, %s with %s" % [said, tasks.makeup_choice(), tasks._owned_tracks()])
	if tasks.line_hood() != 19000:
		_fail("%s: is not in Acorn Acres" % said)
		return
	laff = _play(tasks, laff, 19000)
	_look_end(ToonTasks.for_slot(0), said, laff, 19000)
	tasks = ToonTasks.for_slot(0)
	if not tasks.has_teleport(7000):
		_fail("%s: has no ride to Funny Farm" % said)
	tasks.note_hood(7000)
	tasks = _again(tasks)
	if tasks.has_teleport(7000) != (index % 3 == 0):
		_fail("%s: the way to Funny Farm changed" % said)
	if tasks.line_hood() != 7000:
		_fail("%s: is not in Funny Farm" % said)
	laff = _play(tasks, laff, 7000)
	_look_end(ToonTasks.for_slot(0), said, laff, 7000)
	if laff != 103:
		_fail("%s: was paid for the same Laff twice, %d" % [said, laff])
	if _story(ToonTasks.for_slot(0)).is_empty():
		_fail("%s: has nothing left to do" % said)
	print("  ends with %d Laff" % laff)


## A Cog that really can walk there, picked the way the street picks one.
func _walk(part: Dictionary, place: int) -> Dictionary:
	var zones: Array = [place]
	if place in [10000, 11000, 12000, 13000]:
		var yard: Dictionary = _odds.cog_at({10000: "c", 11000: "s", 12000: "m", 13000: "l"}[place], randi_range(1, 6)).duplicate()
		yard["level"] = randi_range(4, 6)
		yard["zone"] = place
		return yard if _parts.cog_ok(part, yard) else {}
	if posmod(place, 1000) == 0:
		zones = _odds.streets(place if place != 0 else 1000)
	for turn in 600:
		var zone: int = zones[randi() % zones.size()]
		var levels: Array = _odds.levels(zone)
		var level: int = levels[randi() % levels.size()]
		var dept: String = ["c", "l", "m", "s", "p"][randi() % 5]
		if _odds.share(zone, dept) <= 0.0:
			continue
		var cog: Dictionary = _odds.cog_at(dept, randi_range(mini(maxi(level - 4, 1), 6), mini(level, 6))).duplicate()
		cog["level"] = level
		cog["zone"] = zone
		if _parts.cog_ok(part, cog):
			return cog
	return {}


func _same(what: String, got: Variant, want: Variant) -> void:
	_went += 1
	if str(got) != str(want):
		_fail("%s: got %s, wanted %s" % [what, got, want])


## Feeds events to a made-up task. The count after each one.
func _run(info: Dictionary, events: Array, how: Dictionary = {}) -> Array[int]:
	var more: Dictionary = _parts.fresh(info)
	var counts: Array[int] = []
	for index in events.size():
		var event: Dictionary = events[index]
		var now := how.duplicate()
		if event.has("now"):
			now["now"] = event["now"]
		_parts.apply(info, more, event, now)
		counts.append(_parts.progress(info, more))
	return counts


func _count() -> void:
	var sell := {"kind": "cog", "dept": "s", "code": "cc", "level": 1, "place": 2110}
	var cash := {"kind": "cog", "dept": "m", "code": "sc", "level": 3, "place": 2210}
	var one := {"kind": "cog", "goal": 1, "zone": 0}
	var is_sell := one.merged({"dept": "s"})
	var is_cash := one.merged({"dept": "m"})
	_same("all", _run({"mode": "all", "parts": [is_sell, is_cash]}, [cash, cash, sell]), [1, 1, 2])
	_same("steps", _run({"mode": "steps", "parts": [is_sell, is_cash]}, [cash, sell, cash]), [0, 1, 2])
	_same("either", _run({"mode": "either", "parts": [is_sell.merged({"goal": 3}, true), is_cash]}, [sell, sell, cash]), [0, 0, 1])
	_same("cover", _run({"mode": "cover", "parts": [one.merged({"goal": 3}, true), is_cash]}, [sell, sell, sell, cash]), [1, 2, 2, 3])
	var pair := {"mode": "either", "parts": [is_sell.merged({"goal": 3}, true), is_cash.merged({"group": 1}), one.merged({"group": 1, "level": 1, "dept": "s"})]}
	_same("two that go together", _run(pair, [cash, cash]), [0, 0])
	_same("both of them", _run(pair, [cash, sell]), [0, 1])
	_same("the other choice", _run(pair, [sell, sell, sell]), [0, 0, 1])
	_same("one gag track", _run({"parts": [{"kind": "win", "single": true}]}, [{"kind": "win", "used": [4, 5]}, {"kind": "win", "used": [4]}]), [0, 1])
	_same("with a Protobot", _run({"parts": [{"kind": "win", "depts": 2, "with": "p"}]}, [{"kind": "win", "depts": 2, "from": ["s", "m"]}, {"kind": "win", "depts": 1, "from": ["p"]}, {"kind": "win", "depts": 2, "from": ["p", "m"]}]), [0, 0, 1])
	_same("tall buildings", _run({"parts": [{"kind": "building", "floors": 2}]}, [{"kind": "building", "floors": 1}, {"kind": "building", "floors": 2}]), [0, 1])
	var towers: Array = []
	for depts: String in ["s", "lm", "ms", "clms", "pclms"]:
		towers.append({"kind": "building", "dept": depts, "floors": 3})
	var tower := {"kind": "building", "goal": 9}
	_same("any building", _run({"parts": [tower]}, towers), [1, 2, 3, 4, 5])
	_same("multi-department buildings", _run({"parts": [tower.merged({"mixed": 2})]}, towers), [0, 1, 2, 3, 4])
	_same("Sellbot buildings, shared or not", _run({"parts": [tower.merged({"dept": "s"})]}, towers), [1, 1, 2, 3, 4])
	_same("a department never matters with mixed", _run({"parts": [tower.merged({"mixed": 2, "dept": "s"})]}, towers), [0, 1, 2, 3, 4])
	_same("three departments", _run({"parts": [tower.merged({"mixed": 3})]}, towers), [0, 0, 0, 1, 2])
	_same("five departments", _run({"parts": [tower.merged({"mixed": 5})]}, towers), [0, 0, 0, 0, 1])
	_same("four departments", _run({"parts": [tower.merged({"mixed": 4})]}, towers), [0, 0, 0, 1, 2])
	_same("a tall shared one", _run({"parts": [tower.merged({"mixed": 2, "floors": 4})]}, towers), [0, 0, 0, 0, 0])
	var offices: Array = []
	for office: Array in [["s", 1, 2100], ["m", 3, 5300], ["s", 3, 5300], ["l", 5, 9200]]:
		offices.append({"kind": "field", "dept": office[0], "stars": office[1], "place": office[2]})
	var field := {"kind": "field", "goal": 9}
	_same("any Field Office", _run({"parts": [field]}, offices), [1, 2, 3, 4])
	_same("Sellbot Field Offices", _run({"parts": [field.merged({"dept": "s"})]}, offices), [1, 1, 2, 2])
	_same("Cashbot or Lawbot ones", _run({"parts": [field.merged({"dept": "ml"})]}, offices), [0, 1, 1, 2])
	_same("3 stars or more", _run({"parts": [field.merged({"stars": 3})]}, offices), [0, 1, 2, 3])
	_same("5 stars", _run({"parts": [field.merged({"stars": 5})]}, offices), [0, 0, 0, 1])
	_same("Sellbot ones with 3 stars", _run({"parts": [field.merged({"dept": "s", "stars": 3})]}, offices), [0, 0, 1, 1])
	_same("Field Offices in Daisy Gardens", _run({"parts": [field.merged({"zone": 5000})]}, offices), [0, 1, 2, 2])
	_same("a Field Office is no building", _run({"parts": [tower]}, offices), [0, 0, 0, 0])
	_same("a building is no Field Office", _run({"parts": [field]}, towers), [0, 0, 0, 0, 0])
	var kinds: Array = []
	for how: Dictionary in [{}, {"skeleton": true}, {"revives": 1}, {"revives": 1, "version": 3}, {"skeleton": true, "light": true}, {"serves": true}, {"invasion": true}]:
		kinds.append({"kind": "cog", "code": "tk", "dept": "p", "level": 12, "place": 14300}.merged(how))
	for want: Array in [["cog", [1, 2, 3, 4, 5, 6, 7]], ["revive", [0, 0, 1, 2, 2, 2, 2]], ["v3", [0, 0, 0, 1, 1, 1, 1]], ["laser", [0, 0, 0, 0, 1, 1, 1]], ["waiter", [0, 0, 0, 0, 0, 1, 1]]]:
		_same("a task for %s" % want[0], _run({"parts": [{"kind": want[0], "goal": 9}]}, kinds), want[1])
	_same("during an invasion", _run({"parts": [{"kind": "cog", "goal": 9, "invasion": true}]}, kinds), [0, 0, 0, 0, 0, 0, 1])
	var places: Array = []
	for inside: Array in [[], ["building"], ["building", "mixed"], ["field"], ["mint", "facility"], ["hall", "facility"]]:
		places.append({"kind": "cog", "code": "tk", "dept": "p", "level": 12, "place": 14300, "skeleton": true, "inside": inside})
	for want: Array in [["building", [0, 1, 2, 2, 2, 2]], ["mixed", [0, 0, 1, 1, 1, 1]], ["field", [0, 0, 0, 1, 1, 1]], ["facility", [0, 0, 0, 0, 1, 2]], ["mint", [0, 0, 0, 0, 1, 1]], ["hall", [0, 0, 0, 0, 0, 1]]]:
		_same("Cogs beaten in a %s" % want[0], _run({"parts": [{"kind": "cog", "goal": 9, "inside": want[0]}]}, places), want[1])
	var starry: Array = []
	for stars: int in [1, 3, 5]:
		starry.append({"kind": "cog", "code": "cc", "dept": "s", "level": 5, "place": 2100, "inside": ["field"], "office_stars": stars})
	_same("Cogs beaten in a 3-Star Field Office", _run({"parts": [{"kind": "cog", "goal": 9, "inside": "field", "stars": 3}]}, starry), [0, 1, 2])
	_same("Skelecogs in a mint", _run({"parts": [{"kind": "skelecog", "goal": 9, "inside": "mint"}]}, places), [0, 0, 0, 0, 1, 1])
	for play: String in _parts.PLAYS:
		_same("playing: %s" % play, _run({"parts": [{"kind": play, "goal": 9}]}, [{"kind": play}, {"kind": "geyser" if play != "geyser" else "trick"}, {"kind": play}]), [1, 1, 2])
	_same("a v3.0 Lawbot", _run({"parts": [{"kind": "v3", "goal": 9, "dept": "l"}]}, kinds), [0, 0, 0, 0, 0, 0, 0])
	var halls: Array = [{"kind": "hall", "place": 14200}, {"kind": "hall", "place": 14600}, {"kind": "crd", "place": 14000}, {"kind": "office", "place": 13300}]
	_same("Protobot buildings", _run({"parts": [{"kind": "hall", "goal": 9, "zone": 14000}]}, halls), [1, 2, 2, 2])
	_same("the Concept Lab", _run({"parts": [{"kind": "hall", "goal": 9, "zone": 14600}]}, halls), [0, 1, 1, 1])
	_same("the C.R.D.", _run({"parts": [{"kind": "crd", "goal": 9}]}, halls), [0, 0, 1, 1])
	_same("any mini-boss", _run({"parts": [{"kind": "miniboss", "goal": 9}]}, [{"kind": "miniboss", "place": 11500}, {"kind": "megaboss", "place": 11000}]), [1, 1])
	_same("any mega-boss", _run({"parts": [{"kind": "megaboss", "goal": 9}]}, [{"kind": "miniboss", "place": 11500}, {"kind": "megaboss", "place": 11000}]), [0, 1])
	var gained: Array = [{"kind": "exp", "track": 4, "amount": 12, "place": 2100}, {"kind": "exp", "track": 5, "amount": 7, "place": 2100}, {"kind": "exp", "track": 4, "amount": 90, "place": 5100}]
	_same("EXP in any track", _run({"parts": [{"kind": "exp", "goal": 50}]}, gained), [12, 19, 50])
	_same("EXP in Throw", _run({"parts": [{"kind": "exp", "goal": 200, "tracks": [4]}]}, gained), [12, 12, 102])
	_same("EXP in one place", _run({"parts": [{"kind": "exp", "goal": 200, "zone": 2000}]}, gained), [12, 19, 19])
	var used: Array = [{"kind": "use", "track": 4, "place": 2100, "mine": true}, {"kind": "use", "track": 5, "place": 2100, "mine": true}, {"kind": "use", "track": 4, "place": 5100, "mine": true}]
	_same("using any gag", _run({"parts": [{"kind": "use", "goal": 9}]}, used), [1, 2, 3])
	_same("using Throw", _run({"parts": [{"kind": "use", "goal": 9, "tracks": [4]}]}, used), [1, 1, 2])
	_same("shares", _shares(5300), [5.0, 5.0, 5.0, 80.0, 5.0])
	_same("shares on Elm Street", _shares(5100), [10.0, 10.0, 20.0, 20.0, 40.0])
	_same("shares on Silly Street", _odds.share(2100, "p"), 5.0)
	_same("street", _run({"parts": [one.merged({"zone": 2200, "goal": 2}, true)]}, [sell, cash]), [0, 1])
	_same("playground", _run({"parts": [one.merged({"zone": 2000, "goal": 2}, true)]}, [sell, cash]), [1, 2])
	_same("level", _run({"parts": [one.merged({"level": 2})]}, [sell, cash]), [0, 1])
	_same("different", _run({"parts": [one.merged({"different": "dept", "goal": 2}, true)]}, [sell, sell, cash]), [1, 1, 2])
	_same("streak", _run({"parts": [{"kind": "aim", "goal": 3, "breaks": "miss"}]}, [{"kind": "aim"}, {"kind": "aim"}, {"kind": "miss", "breaks": "miss"}, {"kind": "aim"}]), [1, 2, 0, 1])
	_same("time", _run({"within": 600, "parts": [one.merged({"goal": 2}, true)]}, [sell.merged({"now": 1000}), sell.merged({"now": 1700}), sell.merged({"now": 1800})]), [1, 1, 2])
	_same("clean", _run({"parts": [one.merged({"clean": true})]}, [sell.merged({"clean": false}), sell.merged({"clean": true})]), [0, 1])
	_same("instant", _run({"parts": [one.merged({"goal": 9}, true)]}, [sell], {"instant": true}), [9])
	var win := {"kind": "task_win", "key": "9:0", "spot": "0", "place": 2110}
	_same("guards", _run({"parts": [{"kind": "guard", "key": "9:0", "zone": 2100, "goal": 2, "different": "spot"}]}, [win, win, win.merged({"spot": "1", "key": "8:0"}, true), win.merged({"spot": "1"}, true)]), [1, 1, 1, 2])
	_same("wrong street", _run({"parts": [{"kind": "wanted", "key": "9:0", "zone": 2200}]}, [win]), [0])
	_same("ambush is no delivery", _run({"parts": [{"kind": "visit", "npc": 2201, "key": "9:0", "ambush": true}]}, [win, {"kind": "visit", "npc": 2201}]), [0, 1])
	_same("jokes", _run({"parts": [{"kind": "joke", "goal": 3, "different": "door"}]}, [{"kind": "joke", "door": "1:1"}, {"kind": "joke", "door": "1:1"}, {"kind": "joke", "door": "1:2"}]), [1, 1, 2])
	_same("listen", _run({"parts": [{"kind": "listen", "dept": "l"}]}, [{"kind": "listen", "dept": "s"}, {"kind": "listen", "dept": "l"}]), [0, 1])
	# An item with a 10 in 100 chance never takes more than 17 Cogs.
	for turn in 200:
		var found := _run({"parts": [{"kind": "recover", "item": "Hat", "chance": 10, "goal": 1}]}, range(17).map(func(_i: int) -> Dictionary: return sell))
		if found[16] != 1:
			_fail("an item took more than 17 Cogs")
	var half := {"parts": [one.merged({"goal": 4}, true)]}
	var saved: Dictionary = _parts.kept(half, {"counts": [2.0], "since": 5.0})
	_same("kept", saved, {"counts": [2.0], "since": 5})
	_same("bad save", _parts.kept(half, {"counts": "x", "seen": 3}), {"counts": [0]})
	_same("too much", _parts.kept(half, {"counts": [99, 3]}), {"counts": [4.0]})


## What the plan says, and then what really comes out of the way a street picks its Cogs.
func _shares(zone: int) -> Array[float]:
	var found: Array[float] = []
	for dept: String in ["c", "l", "m", "s", "p"]:
		found.append(snappedf(_odds.share(zone, dept), 0.1))
	var suits: GDScript = load("res://scenes/streets/street_suits.gd")
	var slug := String(suits.ZONE_SLUG[zone])
	var got := {"c": 0, "l": 0, "m": 0, "s": 0, "p": 0}
	for turn in 20000:
		got[["c", "l", "m", "s", "p"][suits.pick_dept(suits.SHARES[slug])]] += 1
	for index in 5:
		var real: float = got[["c", "l", "m", "s", "p"][index]] / 200.0
		if absf(real - found[index]) > 1.5:
			_fail("street %d really has %.1f of %s, not %.1f" % [zone, real, ["c", "l", "m", "s", "p"][index], found[index]])
	return found


func _kinds(told: Array) -> String:
	var names: Array[String] = []
	for event: Dictionary in told:
		names.append(String(event["kind"]))
	return ",".join(names)


func _gag(toon: int, track: int, cog: int, damage: int, more: Dictionary = {}) -> Dictionary:
	return {"kind": "gag", "toon": toon, "track": track, "cog": cog, "damage": damage, "hit": damage > 0}.merged(more, true)


## Me is Toon 7, and 8 is a friend.
func _battle() -> void:
	var watch: RefCounted = (load("res://scenes/quests/taskline/battle_watch.gd") as GDScript).new()
	var cogs := [{"id": 1, "code": "cc", "dept": "s", "level": 1}, {"id": 2, "code": "sc", "dept": "m", "level": 2}]
	var first := [_gag(7, 4, 1, 6), _gag(8, 5, 1, 4), _gag(7, 4, 2, 0), {"kind": "cog", "victims": [{"id": 8, "hit": true, "damage": 3}]}]
	watch.begin_round({"id": 50, "round": 1, "beats": first, "cogs": cogs, "toons": [7, 8]}, 7)
	_same("my gag", _kinds(watch.see(first[0])), "use,aim,hit,damage")
	_same("seen twice", _kinds(watch.see(first[0])), "")
	var friend: Array = watch.see(first[1])
	_same("friend's gag", _kinds(friend), "hit,damage")
	_same("friend is not me", friend[0]["mine"], false)
	_same("after a throw", friend[0]["before"], [4])
	_same("rest of the round", _kinds(watch.end_round()), "")
	_same("clean so far", watch.how({"kind": "gag", "track": 4}), {"clean": true, "round": 1, "party": 2, "used": [4], "track": 4})
	var second := [_gag(7, 5, 2, 0), {"kind": "cog", "victims": [{"id": 7, "hit": true, "damage": 5}]}, _gag(9, 4, 2, 9, {"caller": 7})]
	watch.begin_round({"id": 50, "round": 2, "beats": second, "cogs": cogs, "toons": [7, 8]}, 7)
	_same("missed and hurt", _kinds(watch.end_round()), "use,hurt,hit,damage,miss")
	_same("hit now", watch.how({})["clean"], false)
	var won: Array = watch.win(2100)
	_same("won", won[0], {"kind": "win", "place": 2100, "round": 2, "used": [4, 5], "lost": 5, "cogs": 2, "depts": 2, "from": ["s", "m"], "party": 2, "beside": false})
	watch.begin_round({"id": 51, "round": 1, "beats": [], "cogs": cogs, "toons": [7]}, 7)
	_same("sad", _kinds(watch.went_sad()), "sad")
	_same("sad is no win", _kinds(watch.win(2100)), "")


## With the taskline off, a Toon still gets the old tasks and nothing else.
## Every level of Cog with a name, or beside something hidden, really can be sent.
func _crews() -> void:
	var dice := RandomNumberGenerator.new()
	for level in range(1, 13):
		for turn in 200:
			for dept: String in ["c", "l", "m", "s", "p"]:
				if (_odds.cog_at(dept, _odds.type_for(level, dice)) as Dictionary).is_empty():
					_fail("no level %d Cog of department %s can be sent" % [level, dept])
					return
	_went += 1


func _off() -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 2000
	tasks._done = [101] as Array[int]
	tasks.save()
	tasks.assign(110)
	tasks.note_trolley(5)
	_same("old chain", tasks.turn_in(110), 145)
	_same("no taskline", tasks.line.get("at", {}), {})
	tasks._done = [101, 110, 145, 150, 175, 164, 400] as Array[int]
	tasks._active.clear()
	tasks.reward_tier = 2
	tasks.save()
	for card in _story(tasks):
		_same("old offer", _line.is_line(int(card["id"])), false)


## A Toon who did part of the old taskline first, and then the new one takes over.
func _play_old(index: int) -> void:
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 2000
	tasks.visited = [2000] as Array[int]
	tasks._done = [101, 110, 145, 150, 175, 164, 165, 166, 167, 168, 169, 170, 171, 172] as Array[int]
	tasks.reward_tier = 1
	tasks.save()
	tasks.assign(400)
	tasks.choose_track(400, [0, 3][index % 2])
	var laff := 16
	var steps := index % 26
	for turn in steps:
		var offers: Array[Dictionary] = _story(tasks)
		if offers.is_empty():
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	# Some of them still have an old task in the book.
	if index % 3 == 0:
		var left: Array[Dictionary] = _story(tasks)
		if not left.is_empty():
			tasks.assign(int(left[0]["id"]), 0, int(left[0].get("pay", 0)))
	var before := tasks.snapshot()
	var had := laff
	var history := tasks.reward_history.duplicate()
	# Half of them are only loaded, the way a player from before the taskline comes back.
	if index % 2 == 0:
		tasks.line_try(true)
	else:
		tasks.line.erase("off")
		tasks.save()
		tasks = ToonTasks.for_slot(0)
	tasks = _again(tasks)
	for key: String in ["teleport", "track_id", "track_progress", "quest_carry"]:
		if str(tasks.snapshot()[key]) != str(before[key]):
			_fail("joining changed %s" % key)
	var said := "old Toon after %d tasks, %d Laff, tier %d, had %s, credit %s, at %s" % [steps, had, int(before["reward_tier"]), history, tasks.line.get("laff"), tasks.line.get("at", {})]
	laff = _play(tasks, laff, 2000)
	_look_end(ToonTasks.for_slot(0), said, laff, 2000)
	# The old prizes were cut into ones, twos and threes, so one can be left over.
	if laff < 25 or laff > 26:
		_fail("%s: ends with %d Laff, not 25" % [said, laff])


## The other ways a task counts: the old and simple tasks, the special ones and the guild's.
func _places() -> void:
	var tasks := _new_toon()
	ToonTasks._load_pool()
	var bosses := {"kind": "miniboss"}
	var big := {"kind": "megaboss"}
	var wants: Dictionary = {
		"field": {"kind": "field"}, "field s": {"kind": "field", "dept": "s"}, "field 3": {"kind": "field", "stars": 3}, "field s3": {"kind": "field", "dept": "s", "stars": 3},
		"field dg": {"kind": "field", "hood": 5000}, "building": {"kind": "building", "track": "any"}, "building s": {"kind": "building", "track": "s"},
		"mix 2": {"kind": "building", "mixed": 2}, "mix 3": {"kind": "building", "mixed": 3}, "mix 4": {"kind": "building", "mixed": 4}, "mix 5": {"kind": "building", "mixed": 5},
		"mix 2 and s": {"kind": "building", "mixed": 2, "track": "s"}, "mini": bosses, "mega": big,
	}
	for level: int in [10, 12, 13, 15, 18, 20]:
		wants["level %d" % level] = {"kind": "cog", "level": level}
		wants["skelecog %d" % level] = {"kind": "skelecog", "level": level}
	wants["sellbot 12"] = {"kind": "cog", "level": 12, "dept": "s"}
	# Each one twice: as a simple task, and as a task with a part.
	var ids: Dictionary = {}
	var next := 890000
	for name_of: String in wants:
		var info: Dictionary = {"goal": 99, "caption": name_of, "where": "Anywhere", "headline": "WANTED", "hood": 0, "zone": 0}
		info.merge(wants[name_of], true)
		ToonTasks._dev_quests[next] = info
		var part: Dictionary = _parts.simple_part(info)
		if part.is_empty():
			part = (wants[name_of] as Dictionary).merged({"goal": 99, "zone": 0})
		var parted := {"parts": [part], "mode": "all", "goal": 99, "caption": name_of, "title": name_of, "kind": part["kind"], "where": "Anywhere", "headline": "WANTED"}
		ToonTasks._dev_quests[next + 1] = parted
		ids[name_of] = [next, next + 1]
		tasks._active.append({"id": next, "progress": 0})
		tasks._active.append({"id": next + 1, "progress": 0, "more": _parts.fresh(parted)})
		next += 2
	var had: Dictionary = {}
	var told := func(what: String, want: Dictionary) -> void:
		for name_of: String in ids:
			for index in 2:
				var now := int(tasks._entry(ids[name_of][index])["progress"])
				_same("%s, for %s (%s)" % [what, name_of, ["simple", "parts"][index]], now - int(had.get([name_of, index], 0)), int(want.get(name_of, 0)))
				had[[name_of, index]] = now
	tasks.note_field(2100, [], "s", 1)
	told.call("a Sellbot 1-Star Field Office", {"field": 1, "field s": 1})
	tasks.note_field(5300, [], "m", 4)
	told.call("a Cashbot 4-Star Field Office", {"field": 1, "field 3": 1, "field dg": 1})
	tasks.note_field(5100, [], "s", 3)
	told.call("a Sellbot 3-Star Field Office", {"field": 1, "field s": 1, "field 3": 1, "field s3": 1, "field dg": 1})
	tasks.take_quest_gains()
	tasks.note_field(9200, [], "l", 5)
	told.call("a Lawbot 5-Star Field Office", {"field": 1, "field 3": 1})
	var gains := tasks.take_quest_gains()
	_same("lines on the reward screen", gains.size(), 4)
	_same("the first line", gains[0]["title"] if not gains.is_empty() else "", "field")
	tasks.note_building("s", 1, 2100)
	told.call("a Sellbot Building", {"building": 1, "building s": 1})
	tasks.note_building("lm", 1, 2100)
	told.call("two departments", {"building": 1, "mix 2": 1, "mix 2 and s": 1})
	tasks.note_building("lms", 2, 2100)
	told.call("three departments", {"building": 1, "building s": 1, "mix 2": 1, "mix 3": 1, "mix 2 and s": 1})
	tasks.note_building("pclm", 2, 2100)
	told.call("four departments", {"building": 1, "mix 2": 1, "mix 3": 1, "mix 4": 1, "mix 2 and s": 1})
	tasks.note_building("pclms", 2, 2100)
	told.call("five departments", {"building": 1, "building s": 1, "mix 2": 1, "mix 3": 1, "mix 4": 1, "mix 5": 1, "mix 2 and s": 1})
	for level: int in [9, 10, 12, 13, 15, 18, 20]:
		for bones: bool in [false, true]:
			tasks.note_cog_defeat("mh", 9200, "s", level, bones)
			var want := {"sellbot 12": 1 if level >= 12 else 0}
			for least: int in [10, 12, 13, 15, 18, 20]:
				want["level %d" % least] = 1 if level >= least else 0
				want["skelecog %d" % least] = 1 if bones and level >= least else 0
			told.call("a Level %d %s" % [level, "Skelecog" if bones else "Cog"], want)
	tasks.note_vp()
	told.call("the V.P.", {"mega": 1, "level 10": 1, "level 12": 1, "sellbot 12": 1})
	tasks.note_crd()
	told.call("the C.R.D.", {"mega": 1, "level 10": 1, "level 12": 1})
	tasks.note_mini_boss("foreman", 11500)
	told.call("the Factory Foreman", {"mini": 1})
	tasks.note_cog_defeat("crd", 14500, "p", 20)
	told.call("a big boss told as a Cog", {})
	_words_and_pay()
	_specials_and_guild()


func _words_and_pay() -> void:
	var words: GDScript = load("res://scenes/quests/taskline/task_words.gd")
	for row: Array in [
		["Defeat a Field Office", {"kind": "field"}], ["Defeat 3 Field Offices", {"kind": "field", "goal": 3}],
		["Defeat a Sellbot Field Office", {"kind": "field", "dept": "s"}], ["Defeat 2 Field Offices with 3+ Stars", {"kind": "field", "goal": 2, "stars": 3}],
		["Defeat 2 Lawbot or Cashbot Field Offices with 5 Stars", {"kind": "field", "goal": 2, "dept": "lm", "stars": 5}],
		["Defeat a Field Office", {"kind": "field", "stars": 1}],
		["Defeat 3 Cog Buildings with 2+ Departments", {"kind": "building", "goal": 3, "mixed": 2}], ["Defeat a Cog Building with 3+ Departments", {"kind": "building", "mixed": 3}],
		["Defeat 2 Cog Buildings with 4+ Departments", {"kind": "building", "goal": 2, "mixed": 4, "dept": "s"}], ["Defeat a Cog Building with 5 Departments", {"kind": "building", "mixed": 5}],
		["Defeat a Cog Building with 2+ Departments and Three or More Stories", {"kind": "building", "mixed": 2, "floors": 3}],
		["Take Back a Sellbot Building", {"kind": "building", "dept": "s"}], ["Take Back 2 Cog Buildings", {"kind": "building", "goal": 2}],
		["Defeat 5 Level 13+ Cogs", {"kind": "cog", "goal": 5, "level": 13}], ["Defeat a Level 20 Cog", {"kind": "cog", "level": 20}],
		["Defeat 4 Cogs in Field Offices with 3+ Stars", {"kind": "cog", "goal": 4, "inside": "field", "stars": 3}],
	]:
		var part: Dictionary = {"goal": 1, "zone": 0}.merged(row[1], true)
		var made := {"parts": [part], "mode": "all"}
		words.fill(made, {}, {"zones": []})
		_same("the words", made["title"], row[0])
	var spoken := {"parts": [{"kind": "field", "goal": 2, "zone": 0, "stars": 3}], "mode": "all"}
	words.fill(spoken, {}, {"zones": []})
	_same("what a Toon says", spoken["speech"], "I need to defeat 2 Field Offices with 3+ stars.")
	var bonus: GDScript = load("res://scenes/quests/task_bonus.gd")
	for key: String in ["mixed", "stars"]:
		var kind := "building" if key == "mixed" else "field"
		var last := Vector2.ZERO
		for many: int in [1, 2, 3, 4, 5]:
			var pay := Vector2(bonus.beans({"kind": kind, "goal": 1, key: many}), words.worth({"mode": "all", "parts": [{"kind": kind, "goal": 1, key: many}]}))
			print("  pay for %s %d: %d jellybeans, worth %.1f Cogs" % [key, many, pay.x, pay.y])
			_same("%s %d pays more" % [key, many], pay.x > last.x and pay.y > last.y, true)
			last = pay
	_same("Acorn Acres pays more than The Brrrgh", bonus.beans({"kind": "cog", "goal": 20, "hood": 19000}) > bonus.beans({"kind": "cog", "goal": 20, "hood": 3000}), true)
	_same("Funny Farm pays the most", bonus.beans({"kind": "cog", "goal": 20, "zone": 7100}) > bonus.beans({"kind": "cog", "goal": 20, "hood": 19000}), true)
	var reel: GDScript = load("res://scenes/quests/task_reel.gd")
	_same("pictures for a Lawbot Field Office", (reel.wanted({"kind": "field", "dept": "l"}) as Array).size(), 2)
	_same("pictures for any Field Office", (reel.wanted({"kind": "field"}) as Array).size(), 0)
	_same("pictures for two departments", (reel.wanted({"kind": "field", "dept": "lm"}) as Array).size(), 3)
	var facts: GDScript = load("res://scenes/friends/friend_facts.gd")
	for row: Array in [["Defeat a Field Office", "WANTED", "Defeat a Field Office", ""], ["Take Back 2 Sellbot Buildings", "WANTED", "Take Back 2 Sellbot Buildings", ""],
			["Defeat 4 Bossbots", "WANTED", "4 Bossbots", ""], ["Defeat 2 Field Offices", "Weekly Task", "2 Field Offices", "weekly"], ["Defeat a Flunky", "WANTED", "A Flunky", ""]]:
		_same("a friend's card", facts._task({"headline": row[1], "caption": row[2], "kind": "field" if row[3] != "" else "", "where": ""}, row[3])["words"], row[0])


## Rows that no live task uses yet, read the same way as the real ones.
func _specials_and_guild() -> void:
	var special: GDScript = load("res://scenes/quests/special_tasks.gd")
	for level in 9:
		print("  step %d can reach Level %d, or %d with 120 Laff, and %d stars" % [level, special.reachable_level(level), special.reachable_level(level, 120), special.reachable_stars(level)])
	_same("nobody new reaches Level 13", range(4).all(func(step: int) -> bool: return special.reachable_level(step, 137) < 13), true)
	_same("the last steps reach Level 13", special.reachable_level(4) >= 13 and special.reachable_level(8) >= 13, true)
	for step: int in range(5, 9):
		_same("too little Laff for the Cog HQs' bosses on step %d" % step, special.reachable_level(step, 99), special.reachable_level(step))
		_same("the strongest Cogs by Laff on step %d" % step, [100, 105, 130].map(func(laff: int) -> int: return special.reachable_level(step, laff)), [15, 18, 20])
	var goals := [2, 2, 2, 2, 2, 2, 2, 2, 2]
	for row: Array in [
		[{"kind": "field", "words": "%d Field Offices", "goal": goals}, "2 Field Offices", {"kind": "field", "goal": 2}],
		[{"kind": "field", "dept": "s", "stars": [1, 2, 3, 4, 5, 5, 5, 5, 5], "words": "%d Sellbot Field Offices with %d+ Stars", "goal": goals}, "2 Sellbot Field Offices with 5 Stars", {"dept": "s", "stars": 5}],
		[{"kind": "building", "mixed": 3, "words": "%d Cog Buildings with %d+ Departments", "goal": goals}, "2 Cog Buildings with 3+ Departments", {"mixed": 3, "track": "any", "floors": 1}],
		[{"kind": "building", "mixed": 4, "one": "A Cog Building with %d+ Departments", "words": "%d", "goal": [1, 1, 1, 1, 1, 1, 1, 1, 1]}, "A Cog Building with 4+ Departments", {"mixed": 4}],
		[{"kind": "building", "dept": "l", "floors": 3, "words": "%d Lawbot Buildings", "goal": goals}, "2 Lawbot Buildings", {"track": "l", "floors": 3}],
		[{"kind": "cog", "level": [10, 12, 13, 15, 18, 20, 20, 20, 20], "words": "%d Level %d+ Cogs", "goal": goals}, "2 Level 20 Cogs", {"level": 20}],
	]:
		var made: Dictionary = special.make(row[0], "weekly", 5)
		_same("the words of a special task", made["caption"], row[1])
		for key: String in row[2]:
			_same("%s of %s" % [key, row[1]], made.get(key), row[2][key])
	_same("a special Lawbot Building counts", _parts.building_ok(_parts.simple_part(special.make({"kind": "building", "dept": "l", "words": "%d", "goal": goals}, "daily", 0)), "s"), false)
	_same("too hard for a new Toon", [0, 1].map(func(step: int) -> int: return special.first_fit([{"level": 13}, {"level": [6, 13]}, {}], 0, step, {})), [1, 2])
	_special_rows(special)
	_special_days(special)
	_special_pay(special)
	_special_counts()
	_special_saves(special)
	_special_clock(special)
	_special_junk(special)
	_bounties(special)
	var guild: GDScript = load("res://scenes/guilds/guild_tasks.gd")
	var events: Array[Dictionary] = [{"kind": "cog", "level": 12, "code": "mh", "dept": "s", "place": 9200}, {"kind": "building", "dept": "lms", "floors": 3, "place": 2100}, {"kind": "field", "dept": "s", "stars": 3, "place": 2100}]
	_same("a guild counts a strong Cog", guild.worth("tall", 6, events), 1)
	_same("a guild counts a shared building", guild.worth("building", 3, events), 1)
	_same("a guild task about Field Offices would count", _parts.steps({"kind": "field", "stars": 3}, events[2]), 1)
	_same("a guild's words", guild.words("tall", 6, 20), "Defeat 20 Level 8+ Cogs")


const _PAY: Dictionary = {
	"fun": [20, 25, 30, 30, 35, 40, 45, 50, 60],
	"daily": [50, 70, 85, 105, 120, 140, 155, 175, 200],
	"weekly": [250, 340, 425, 515, 600, 700, 800, 900, 1000],
	"b_day": [100, 135, 170, 205, 240, 275, 315, 350, 400],
	"b_week": [400, 540, 675, 815, 950, 1100, 1250, 1400, 1600],
	"b_mega": [0, 0, 0, 0, 1200, 1385, 1565, 1750, 2000],
}
## A Toon who has everything, and one who has nothing yet.
const _ABLE: Dictionary = {"laff": 137, "tracks": [0, 1, 2, 3, 4, 5, 6], "kart": true, "golf": true, "doodle": true, "garden": true, "mini": true, "mega": true}
const _BARE: Dictionary = {"laff": 15, "tracks": [4, 5]}
const _HOODS: Array[int] = [2000, 1000, 5000, 4000, 9000, 3000, 19000, 7000]


## Every task on every step of the way: its words, its numbers, and that it can be done.
func _special_rows(special: GDScript) -> void:
	var tasks := _new_toon()
	for slot: String in special.SLOTS:
		var rows: Array = special._ROWS[slot]
		var captions: Dictionary = {}
		for index: int in rows.size():
			var row: Dictionary = rows[index]
			_same("nine goals for %s %d" % [slot, index], (row["goal"] as Array).size(), 9)
			_same("nothing left out of %s" % [row], row["kind"] in ["invasion", "newbie", "deliver", "party", "boat", "mazeflower", "geyser"] or row.has("invasion"), false)
			_same("only a week is long enough for %s" % [row["words"]], slot != "weekly" and row["kind"] in ["factory", "mint", "office", "course", "hall", "megaboss"], false)
			var before := 0
			for step in 9:
				var quest_id: int = special.id_of(slot, index, step)
				var info: Dictionary = special.info(quest_id)
				_same("the slot of %d" % quest_id, [special.slot_of(quest_id), special.step_of(quest_id), info.is_empty()], [slot, step, false])
				_same("the pay of %d" % quest_id, info["prize"], _PAY[slot][step])
				_same("numbers in %s" % info["caption"], String(info["caption"]).contains("%") or String(info["speech"]).contains("%"), false)
				_same("%s never gets smaller" % info["caption"], int(info["goal"]) >= mini(before, 1) and int(info["goal"]) > 0, true)
				before = int(info["goal"])
				if not special.fits(row, step, _ABLE):
					continue
				if row.has("level") and special.reachable_level(step, 137) < int(info["level"]):
					_fail("%s is too hard on step %d" % [info["caption"], step])
				_same("%s are open" % info["caption"], info["kind"] != "field" or not info.has("dept") or special._office_open(String(info["dept"])), true)
				_findable(info, row, step)
				_counts_once(tasks, quest_id, info)
			var caption := String(special.info(special.id_of(slot, index, 8))["caption"])
			_same("%s is only there once in %s" % [caption, slot], captions.has(caption), false)
			captions[caption] = true
	tasks._active.clear()


## A Cog that only walks one street in a hundred is not something for today.
func _findable(info: Dictionary, row: Dictionary, step: int) -> void:
	if info["kind"] != "cog" or info.has("inside") or int(info.get("level", 0)) >= 10:
		return
	var best := 0.0
	for hood: int in _HOODS.slice(0, mini(step, 7) + 1):
		best = maxf(best, _odds.best_odds(hood, {"kind": "cog", "cog": info.get("cog", ""), "dept": info.get("dept", ""), "level": int(info.get("level", 0))}))
	_went += 1
	if best < 10.0:
		_fail("%s on step %d: only %d in 100 Cogs at best" % [info["caption"], step, roundi(best)])


## The real thing happens, and the task goes up.
func _counts_once(tasks: ToonTasks, quest_id: int, info: Dictionary) -> void:
	tasks._active.clear()
	tasks._active.append({"id": quest_id, "progress": 0})
	var kind := String(info["kind"])
	var dept := String(info.get("dept", "s"))
	var zone := 2100
	match kind:
		"cog", "revive", "v3":
			var how := {"inside": [String(info.get("inside", ""))], "version": 3 if kind == "v3" else 1, "office_stars": 1}
			tasks._count_cog(String(info.get("cog", "mh")), zone, dept, maxi(int(info.get("level", 1)), 1), false, 1 if kind == "revive" else 0, [], how)
		"building":
			tasks.note_building("smlcp".left(int(info["mixed"])) if info.has("mixed") else dept, 3, zone)
		"field":
			tasks.note_field(zone, [], dept, maxi(int(info.get("stars", 1)), 1))
		"miniboss":
			tasks.note_mini_boss("foreman", 11500)
		"megaboss":
			tasks.note_vp()
		"trolley":
			tasks.note_trolley(5)
		"exp":
			tasks.note_exp([9, 9, 9, 9, 9, 9, 9], zone)
		"use":
			tasks.note_events([{"kind": "use", "track": int(info["gag_track"]), "level": 0, "place": zone}] as Array[Dictionary])
		_:
			if ["joke", "treat"].has(kind):
				tasks.note_events([{"kind": kind, "place": zone}] as Array[Dictionary])
			else:
				tasks._note_kind(kind, zone)
	_same("%s counts" % info["caption"], int(tasks._entry(quest_id)["progress"]) > 0, true)


## The same task for everyone on the same day, never one a Toon can't do, and never the same
## one two days running.
func _special_days(special: GDScript) -> void:
	for slot: String in ["daily", "weekly"]:
		var size: int = (special._ROWS[slot] as Array).size()
		for step in 9:
			for can: Dictionary in [_ABLE, _BARE]:
				var last := -1
				var seen: Dictionary = {}
				for which in size * 2:
					var quest_id: int = special.pick(slot, which, step, can)
					if quest_id == last:
						_fail("%s twice running on step %d: %s" % [slot, step, special.info(quest_id)["caption"]])
					last = quest_id
					seen[quest_id] = true
					if not special.fits(special._row(quest_id), step, can):
						_fail("%s doesn't fit step %d" % [special.info(quest_id)["caption"], step])
				_same("enough different %s tasks on step %d" % [slot, step], seen.size() >= 10, true)
		_same("everybody gets the same %s one" % slot, special.row_of(special.pick(slot, 0, 0, _BARE)), special.row_of(special.pick(slot, 0, 8, _ABLE)))
	for step in 9:
		for can: Dictionary in [_ABLE, _BARE]:
			for slot: String in special.SLOTS:
				var ids: Array[int] = special.choices(slot, step, can, 2, 1, [100])
				var rows: Dictionary = {}
				for quest_id: int in ids:
					rows[special.row_of(quest_id)] = true
				_same("three different choices for %s on step %d" % [slot, step], [ids.size(), rows.size(), rows.has(100)], [3, 3, false])
				_same("two about Cogs and one that isn't", ids.filter(func(quest_id: int) -> bool: return special.about_cogs(quest_id)).size(), 2)


## A Toon on a step of the way, out of the Toontorial.
func _toon_at(step: int) -> ToonTasks:
	ToonRoster.select_slot(0)
	if ToonRoster.selected_style() == null:
		ToonRoster.set_slot(0, ToonStyle.new())
	(load("res://scenes/quests/toon_boosts.gd") as GDScript).call("clear")
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 2000
	tasks.visited = [2000] as Array[int]
	tasks._done = [101, 110] as Array[int]
	tasks.reward_tier = [0, 4, 7, 8, 11, 14, 18, 50, 51][step]
	tasks.quest_carry = 4
	tasks.save()
	tasks.line_try(true)
	# The first steps of the taskline have nothing to do with this.
	return ToonTasks.for_slot(0)


func _beans() -> int:
	var beans: GDScript = load("res://scenes/toons/jellybeans.gd")
	return int(beans.pouch()) + int(beans.bank())


## Empties the pockets, so there is always room for the pay.
func _no_beans() -> void:
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("reset_slot", 0)
	(load("res://scenes/toons/jellybeans.gd") as GDScript).call("take_beans", _beans())


## Resets, offers and turning in, on a Toon with a real save.
func _special_pay(special: GDScript) -> void:
	var before: Array = []
	for tier: int in [0, 1, 4, 7, 8, 11, 14, 18, 49, 50, 51]:
		var toon := _toon_at(0)
		toon.reward_tier = tier
		before.append(toon.step())
	_same("the steps of the way", before, [0, 0, 1, 2, 3, 4, 5, 6, 6, 7, 8])
	for step in 9:
		var tasks := _toon_at(step)
		_same("tier to step", tasks.step(), step)
		for slot: String in ["daily", "weekly"]:
			_same("one reset to begin with", tasks.resets_left(slot), 1)
			var was := int((tasks._specials[slot] as Dictionary)["id"])
			var ids := tasks.reset_choices(slot)
			_same("three choices", ids.size(), 3)
			_same("the task itself isn't one of them", ids.has(was), false)
			_same("they stay the same", tasks.reset_choices(slot), ids)
			_same("a task that isn't on offer", tasks.use_reset(slot, was), false)
			tasks = _again(tasks)
			_same("and the same after a break", tasks.reset_choices(slot), ids)
			_same("a reset", tasks.use_reset(slot, ids[1]), true)
			_same("the new task", [int((tasks._specials[slot] as Dictionary)["id"]), int((tasks._specials[slot] as Dictionary)["progress"]), tasks.resets_left(slot)], [ids[1], 0, 0])
			_same("no resets left", [tasks.reset_choices(slot), tasks.use_reset(slot, ids[0])], [[], false])
			tasks.give_resets(slot, 9)
			_same("three at most", tasks.resets_left(slot), 3)
			(tasks._specials[slot] as Dictionary)["progress"] = 999
			_same("a finished task can't be reset", tasks.reset_choices(slot), [])
			_same("nor thrown away by the clock", _next(tasks, slot), int((tasks._specials[slot] as Dictionary)["id"]))
			_pays_once(tasks, slot, step)
		# Just for Fun.
		_same("no task by itself", tasks._specials.has("fun"), false)
		var offers := tasks.fun_offers()
		_same("three to choose from", offers.size(), 3)
		var kinds: Dictionary = {}
		for offer: Dictionary in offers:
			kinds[String((offer["extra"] as Dictionary).get("kind", ""))] = true
			_same("words for the prize", tasks.extra_words(offer["extra"]).begins_with("Reward: ") and not tasks.extra_words(offer["extra"]).contains("%d"), true)
		_same("three different prizes %s" % [kinds.keys()], kinds.size(), 3)
		tasks = _again(tasks)
		_same("the same ones after a break", str(tasks.fun_offers()), str(offers))
		_same("one that isn't there", tasks.take_fun(1), false)
		_same("taken", tasks.take_fun(int(offers[0]["id"])), true)
		_same("only one at a time", [tasks.fun_offers(), tasks.take_fun(int(offers[1]["id"]))], [[], false])
		tasks = _again(tasks)
		_same("the prize stays with it", JSON.stringify((tasks._specials["fun"] as Dictionary)["extra"], "", true), JSON.stringify(offers[0]["extra"], "", true))
		_same("given up", [tasks.drop_fun(), tasks.drop_fun()], [true, false])
		_same("no better prizes for that", str(tasks.fun_offers()), str(offers))
		for offer: Dictionary in offers:
			if tasks._specials.has("fun"):
				tasks.drop_fun()
			(tasks._specials["offers"] as Dictionary)["fun"] = {"stamp": step, "rows": offers.duplicate(true)}
			tasks.take_fun(int(offer["id"]))
			(tasks._specials["fun"] as Dictionary)["progress"] = 999
			_pays_once(tasks, "fun", step, offer["extra"])
			_same("the slot is free", tasks._specials.has("fun"), false)
		_same("new ones", str(tasks.fun_offers()) == str(offers), false)


## The Daily and Weekly ToonTasks that were handed in are counted, once each. Just for Fun isn't.
func _special_counts() -> void:
	var list: GDScript = load("res://scenes/achievements/achievements.gd")
	var tasks := _toon_at(2)
	var count := func() -> Array[int]:
		var known: Dictionary = list.call("facts", tasks, ToonLoadout.for_slot(0))
		return [int(known.get("did:task_daily", 0)), int(known.get("did:task_weekly", 0)), int(known["doer"])] as Array[int]
	var before: Array[int] = count.call()
	# This is what puts today's tasks there.
	_same("nothing to hand in yet", tasks.ready_specials().size(), 0)
	tasks.take_fun(int(tasks.fun_offers()[0]["id"]))
	for slot: String in ["daily", "weekly", "fun"]:
		var quest_id := int((tasks._specials[slot] as Dictionary)["id"])
		tasks.turn_in_special(quest_id)
		(tasks._specials[slot] as Dictionary)["progress"] = 999
		tasks.turn_in_special(quest_id)
		tasks.turn_in_special(quest_id)
	var after: Array[int] = count.call()
	_same("one more Daily and one more Weekly", [after[0] - before[0], after[1] - before[1]], [1, 1])
	_same("both fill the same bar", after[2], mini(after[0], 50) + mini(after[1], 10))
	list.set("_loaded", false)
	var safe: GDScript = load("res://scenes/net/safe_file.gd")
	safe.call("finish")
	safe.set("_closing", false)
	_same("the count is saved", count.call(), after)
	# Sixty Dailies are not fifty Dailies and ten Weeklies.
	for index in 60:
		list.call("note", "task_daily")
	_same("more Dailies don't make up for Weeklies", int((count.call() as Array[int])[2]), 50 + mini(after[1], 10))


## A new day or week for one slot, as the clock would do it. The task that is there then.
func _next(tasks: ToonTasks, slot: String) -> int:
	var entry: Dictionary = tasks._specials[slot]
	entry["stamp"] = int(entry["stamp"]) - 1
	tasks._freshen()
	return int((tasks._specials[slot] as Dictionary)["id"])


func _pays_once(tasks: ToonTasks, slot: String, step: int, extra: Dictionary = {}) -> void:
	_no_beans()
	# A boost from the task before would pay more.
	(load("res://scenes/quests/toon_boosts.gd") as GDScript).call("clear")
	var quest_id := int((tasks._specials[slot] as Dictionary)["id"])
	_same("ready", tasks.ready_specials().any(func(card: Dictionary) -> bool: return int(card["id"]) == quest_id and bool(card["ready"])), true)
	_same("a shopkeeper doesn't take it", tasks.turn_in(quest_id, 2001) + tasks.turn_in(quest_id), 0)
	var tickets := tasks.clothing_tickets
	var got := tasks.turn_in_special(quest_id)
	_same("the pay for %s on step %d" % [slot, step], [got["beans"], got["slot"], _beans()], [_PAY[slot][step], slot, _PAY[slot][step]])
	_same("the words for the prize", got["extra"], tasks.extra_words(extra).trim_prefix("Reward: "))
	match String(extra.get("kind", "")):
		"clothing":
			_same("a clothing ticket", tasks.clothing_tickets, tickets + 1)
		"effect":
			_same("an effect", int(tasks.effect.get("id", 0)), int(extra["id"]))
		"boost":
			_same("a boost", (load("res://scenes/quests/toon_boosts.gd") as GDScript).call("rows").size(), 1)
	_same("paid once", [tasks.turn_in_special(quest_id)["beans"], _beans()], [0, _PAY[slot][step]])
	tasks = _again(tasks)
	_same("and once after a break", [tasks.turn_in_special(quest_id)["beans"], _beans()], [0, _PAY[slot][step]])


## Every list a journal goes through, and saves from before all this.
func _special_saves(special: GDScript) -> void:
	var tasks := _toon_at(4)
	tasks.badges = 7
	tasks.clothing_tickets = 2
	tasks.track_id = 1
	tasks.track_progress = 5
	tasks.give_effect(2, 60)
	tasks.take_fun(int(tasks.fun_offers()[0]["id"]))
	tasks.reset_choices("daily")
	tasks.pick_bounty("b_week", "critic", "finish", 4)
	var bank: Dictionary = (load("res://scenes/net/toon_bank.gd") as GDScript).call("capture")
	for key: String in ["specials", "badges", "effect", "clothing_tickets", "track_id", "track_progress"]:
		_same("%s goes to the server" % key, JSON.stringify(bank.get(key), "", true), JSON.stringify(tasks.snapshot().get(key), "", true))
	# A half finished film would bring back the old training task.
	tasks.track_id = -1
	tasks.track_progress = 0
	tasks.save()
	_same("the journal comes back", _same_form(_again(tasks)), _same_form(tasks))
	# A server that has never heard of these leaves them alone.
	var old := tasks.snapshot()
	for key: String in ["badges", "effect", "clothing_tickets"]:
		old.erase(key)
	var other := ToonTasks.for_slot(0)
	other.apply_dict(JSON.parse_string(JSON.stringify(old)))
	_same("an old server empties nothing", [other.badges, other.effect_now(), other.clothing_tickets], [7, 2, 2])
	# Badges.
	_same("too many badges", [tasks.take_badges(8), tasks.badges], [false, 7])
	tasks.add_badges(3)
	_same("badges", [tasks.take_badges(10), tasks.badges, ToonTasks.for_slot(0).badges], [true, 0, 0])
	# A task from before there were nine steps still counts and still pays.
	for slot: String in special.SLOTS:
		for index: int in (special._OLD[slot] as Array).size():
			for step in 6:
				var quest_id: int = int(special._FIRST[slot]) + index * 10 + step
				var info: Dictionary = special.info(quest_id)
				_same("an old task", [info.is_empty(), int(info.get("prize", 0))], [false, special._OLD_PRIZE[slot][step]])
			_same("no seventh step", special.info(int(special._FIRST[slot]) + index * 10 + 6).is_empty(), true)
	tasks = _toon_at(2)
	var now: int = special.stamp("daily")
	tasks.apply_dict({"specials": {
		"daily": {"id": 910002.0, "progress": 3.0, "stamp": float(now), "done": false},
		"weekly": {"id": 5.0, "progress": 3.0, "stamp": 1.0, "done": false},
		"fun": {"id": float(int(special._FIRST["fun"]) + 2), "progress": 999.0, "stamp": 4.0, "done": false},
		"resets": {"daily": {"have": 99.0, "stamp": float(now)}, "nobody": 4}, "offers": {"daily": {"stamp": 1.0, "rows": [5, {"id": 1.0}]}, "b_day": 4}, "bounty": {"b_day": {"boss": "nobody", "paid": 5.0}}, "junk": [1],
	}})
	var kept := tasks.specials_saved()
	_same("junk is left out", [kept.has("junk"), kept.has("weekly"), kept["resets"]["daily"]["have"], (kept["resets"] as Dictionary).has("nobody"), kept["offers"], kept["bounty"]["b_day"]["boss"]], [false, false, 3, false, {}, ""])
	if special._FIRST["daily"] == 910000:
		_same("the old Daily Task goes on", [int((tasks._specials["daily"] as Dictionary)["id"]), int((tasks._specials["daily"] as Dictionary)["progress"])], [910002, 3])
	_no_beans()
	var fun := tasks.turn_in_special(int(special._FIRST["fun"]) + 2)
	_same("an old Just for Fun task pays its beans", [fun["beans"], fun["extra"]], [int(special._OLD_PRIZE["fun"][2]), ""])
	# A save with no special tasks at all.
	tasks.apply_dict({"specials": {}})
	_same("a save without any", [tasks.special_cards().size(), tasks.resets_left("daily"), tasks.resets_left("weekly")], [2, 1, 1])
	# Days nobody played.
	(tasks._specials["resets"]["daily"] as Dictionary)["stamp"] = now - 2
	_same("two days later", tasks.resets_left("daily"), 3)
	(tasks._specials["resets"]["daily"] as Dictionary)["stamp"] = now + 5
	(tasks._specials["resets"]["daily"] as Dictionary)["have"] = 0
	_same("the clock turned back gives nothing", tasks.resets_left("daily"), 0)
	tasks.give_resets("daily", 1)
	tasks._specials["resets"]["daily"] = {"have": 0, "stamp": now}
	var today := int((tasks._specials["daily"] as Dictionary)["id"])
	tasks.new_day()
	_same("~newday", [int((tasks._specials["daily"] as Dictionary)["id"]) != today, tasks.resets_left("daily")], [true, 1])


## A clock that is put back pays nothing twice and takes nothing away, and one that was badly
## wrong doesn't stop the days and weeks for good.
func _special_clock(special: GDScript) -> void:
	var book: GDScript = load("res://scenes/quests/bounties.gd")
	for slot: String in ["daily", "weekly"]:
		var now: int = special.stamp(slot)
		# Going back one day or week leaves a stamp that is one ahead.
		var tasks := _toon_at(5)
		tasks._freshen()
		var entry: Dictionary = tasks._specials[slot]
		var quest_id := int(entry["id"])
		entry["progress"] = 1
		entry["stamp"] = now + 1
		tasks.save()
		tasks = _again(tasks)
		tasks._freshen()
		entry = tasks._specials[slot]
		_same("a task that was begun stays when the clock goes back", [int(entry["id"]), int(entry["progress"]), int(entry["stamp"])], [quest_id, 1, now + 1])
		entry["progress"] = 999
		_no_beans()
		tasks.turn_in_special(quest_id)
		var beans := _beans()
		for back in 3:
			tasks._specials[slot]["stamp"] = now + 1
			tasks = _again(tasks)
			_same("nothing new to turn in", tasks.ready_specials(), [])
			_same("a paid task stays paid when the clock goes back", [bool(tasks._specials[slot]["done"]), int(tasks.turn_in_special(quest_id)["beans"]), _beans()], [true, 0, beans])
		# Once the clock has caught up and gone past it, there is a new one.
		tasks._specials[slot]["stamp"] = now - 1
		tasks._freshen()
		_same("and the next one comes", [bool(tasks._specials[slot]["done"]), int(tasks._specials[slot]["stamp"])], [false, now])
		# A year ahead.
		tasks._specials[slot]["done"] = true
		tasks._specials[slot]["stamp"] = now + 365
		tasks._specials["resets"][slot] = {"have": 0, "stamp": now + 365}
		_same("a badly wrong clock gives no resets", tasks.resets_left(slot), 0)
		_same("and nothing new", [bool(tasks._specials[slot]["done"]), int(tasks._specials[slot]["stamp"]), int(tasks._specials["resets"][slot]["stamp"])], [true, now, now])
		tasks._specials[slot]["stamp"] = now - 1
		tasks._specials["resets"][slot]["stamp"] = now - 1
		_same("but the day after does", [tasks.resets_left(slot), bool(tasks._specials[slot]["done"])], [1, false])
	for slot: String in book.SLOTS:
		var now: int = book.stamp(slot)
		var boss := "vp" if slot == book.MEGA else "critic"
		var rule: String = book.NOSAD if slot == book.WEEK else ""
		var tasks := _toon_at(5)
		tasks._freshen()
		tasks.pick_bounty(slot, boss, rule)
		for ahead: int in [1, 365]:
			tasks._specials["bounty"][slot]["stamp"] = now + ahead
			tasks._freshen()
			_same("a Bounty stays when the clock goes back", [tasks.has_bounty(boss), int(tasks._bounty_row(slot)["stamp"]), tasks.bounty_card(slot)["late"]], [true, now + 1 if ahead == 1 else now, false])
		tasks.win_bounty(slot)
		_same("paid once", int(tasks.turn_in_bounty(slot)["badges"]), book.badges(slot))
		for ahead: int in [1, 365]:
			tasks._specials["bounty"][slot]["stamp"] = now + ahead
			_same("a paid Bounty stays paid", [tasks.bounty_card(slot)["state"], tasks.bounty_choices(slot), int(tasks.turn_in_bounty(slot)["badges"])], ["done", [], 0])
		tasks._specials["bounty"][slot]["stamp"] = now - 1
		tasks._freshen()
		_same("and is over the day after", tasks._bounty_row(slot)["boss"], "")
	# Won without its challenge, and brought back in a later week.
	var late := _toon_at(5)
	late._freshen()
	late.pick_bounty(book.WEEK, "critic", book.NOSAD)
	late.win_bounty(book.WEEK, false)
	_same("this week's is not late", [late.bounty_card(book.WEEK)["state"], late.bounty_card(book.WEEK)["late"]], ["ready", false])
	late._specials["bounty"][book.WEEK]["stamp"] = int(book.stamp(book.WEEK)) - 1
	_same("last week's is", [late.bounty_card(book.WEEK)["state"], late.bounty_card(book.WEEK)["late"]], ["ready", true])
	_same("and pays only its part", late.turn_in_bounty(book.WEEK)["rest"], false)


## A damaged save. Whatever makes no sense is left out, and everything else still loads. An
## error in the middle would leave out all that comes after it.
func _special_junk(special: GDScript) -> void:
	var book: GDScript = load("res://scenes/quests/bounties.gd")
	var now: int = special.stamp("daily")
	var tasks := _toon_at(5)
	tasks._freshen()
	var good := tasks.snapshot()
	var daily := int((tasks._specials["daily"] as Dictionary)["id"])
	var weekly := int((tasks._specials["weekly"] as Dictionary)["id"])
	var fun := int(tasks.fun_offers()[0]["id"])
	for junk: Variant in [null, [], {}, "x", [1, 2], {"a": 1}, INF, NAN, 1e300]:
		var mark := "junk %s" % [junk]
		var record := good.duplicate(true)
		record["specials"] = {
			"daily": {"id": daily, "progress": junk, "stamp": now, "done": junk},
			"weekly": {"id": junk, "progress": 1, "stamp": junk, "done": false},
			"fun": {"id": fun, "progress": 2, "stamp": junk, "done": junk, "extra": {"kind": "boost", "boost": {"kind": junk, "of": junk, "left": junk}}},
			"resets": {"daily": {"have": junk, "stamp": junk}, "weekly": {"have": 2, "stamp": special.stamp("weekly")}},
			"ahead": {"daily": junk, "weekly": 2},
			"offers": {
				"daily": {"stamp": junk, "rows": [{"id": junk}, junk, {"id": daily, "extra": junk}]},
				"weekly": junk,
				"fun": {"stamp": 5, "rows": [{"id": fun, "extra": {"kind": junk}}, {"id": fun, "extra": {"kind": "effect", "id": junk, "minutes": junk}}, {"id": fun, "extra": {"kind": "racing", "amount": junk}}]},
				"b_week": {"stamp": junk, "rows": [{"boss": junk}, {"boss": "critic", "rule": junk, "track": junk, "step": junk}, {"boss": "critic", "rule": "zzz"}, {"boss": "critic", "rule": book.FINISH, "track": 2}, {"boss": "critic", "rule": book.FINISH, "track": 4.0}]},
			},
			"bounty": {
				"b_day": {"boss": "critic", "step": junk, "stamp": junk, "rule": "", "track": junk, "limit": junk, "won": junk, "met": junk, "paid": junk, "last": junk},
				"b_week": {"boss": junk, "last": junk},
				"b_mega": {"boss": "vp", "step": 5, "stamp": book.stamp("b_mega"), "rule": "", "track": -1, "limit": 0, "won": true, "met": true, "paid": 0, "last": "cj"},
			},
		}
		record["effect"] = {"id": 3, "hood": junk, "until": junk}
		tasks.apply_dict(record)
		var kept := tasks.specials_saved()
		_same(mark + " in the Daily Task", [kept["daily"]["id"], kept["daily"]["progress"], kept["daily"]["done"]], [daily, 0, false])
		_same(mark + " in the Weekly Task", kept.has("weekly") and int(kept["weekly"]["id"]) != weekly, false)
		_same(mark + " in the Just for Fun task", [kept["fun"]["id"], kept["fun"]["progress"], kept["fun"].has("extra")], [fun, 2, false])
		_same(mark + " in the resets", [kept["resets"]["weekly"]["have"], kept["ahead"]["weekly"]], [2, 2])
		_same(mark + " in the offers", [(kept["offers"]["fun"]["rows"] as Array).size(), kept["offers"]["fun"]["rows"][1]["extra"], kept["offers"].has("weekly")], [3, {}, false])
		var rules: Array = (kept["offers"]["b_week"]["rows"] as Array).map(func(row: Dictionary) -> Array: return [row["rule"], row["track"]])
		_same(mark + " in a Bounty on offer", rules.back(), [book.FINISH, 4])
		_same(mark + " and no made-up challenge", rules.any(func(one: Array) -> bool: return String(one[0]) == "zzz" or int(one[1]) == 2), false)
		_same(mark + " in a Bounty", [kept["bounty"]["b_week"]["boss"], kept["bounty"]["b_mega"]["boss"], kept["bounty"]["b_mega"]["won"]], ["", "vp", true])
	for row: Array in [["zzz", -1], [book.FINISH, -1], [book.FINISH, 1], [5, -1]]:
		tasks.apply_dict({"specials": {"daily": {"id": daily, "progress": -5, "stamp": now, "done": false}, "bounty": {"b_week": {"boss": "critic", "step": 5, "stamp": book.stamp("b_week"), "rule": row[0], "track": row[1], "last": "auditor"}}}})
		_same("a challenge nobody can do", [tasks._bounty_row("b_week")["boss"], tasks._bounty_row("b_week")["last"]], ["", "auditor"])
		_same("less than nothing", tasks._specials["daily"]["progress"], 0)
	for row: Array in [[book.NOSAD, -1], [book.ROUNDS, -1], [book.TRACKS, -1], [book.NOHELP, -1], [book.FINISH, 3], ["", -1]]:
		tasks.apply_dict({"specials": {"bounty": {"b_week": {"boss": "critic", "step": 5, "stamp": book.stamp("b_week"), "rule": row[0], "track": row[1]}}}})
		_same("a real challenge is kept", [tasks._bounty_row("b_week")["rule"], tasks._bounty_row("b_week")["track"]], row)


func _bounties(special: GDScript) -> void:
	var book: GDScript = load("res://scenes/quests/bounties.gd")
	# Every boss in the gallery has a Bounty, and every storyline that opens one is real.
	var minis: Array = []
	var megas: Array = []
	for row: Dictionary in CogGallery._BOSSES:
		(minis if row.has("outfit") else megas).append(String(row["id"]).trim_prefix("boss_"))
	minis.sort()
	megas.sort()
	var ours: Array = (book.MINI as Dictionary).keys()
	ours.sort()
	_same("every mini-boss has a Bounty", ours, minis)
	ours = (book.MEGAS as Dictionary).keys()
	ours.sort()
	_same("every mega-boss has a Bounty", ours, megas)
	var lanes: Dictionary = {}
	for file: Dictionary in _line.files():
		for lane: Dictionary in file["lanes"]:
			lanes[String(lane["id"])] = true
	for boss: String in book.MINI:
		_same("the storyline of %s" % boss, not (book.MINI[boss] as Dictionary).has("lane") or lanes.has(String(book.MINI[boss]["lane"])), true)
		_same("words for %s" % boss, [String(book.name_of(boss)) != "", String(book.words(boss)).begins_with("Defeat "), ResourceLoader.exists(book.picture_of(boss))], [true, true, true])
		for limit: Variant in book.LIMITS.get(boss, []):
			_same("a round limit for %s" % boss, int(limit) > 0, true)
	for boss: String in book.MEGAS:
		_same("a picture of the %s" % boss, ResourceLoader.exists(book.picture_of(boss)), true)
	for boss: String in book.LIMITS:
		_same("four round limits for %s" % boss, [(book.MINI as Dictionary).has(boss), (book.LIMITS[boss] as Array).size()], [true, 4])
	# The pay, on every step.
	for step in 9:
		_same("Daily Bounty pay", book.owed("b_day", step, 0, true), {"beans": _PAY["b_day"][step], "badges": 1})
		var week := int(_PAY["b_week"][step])
		var part: Dictionary = book.owed("b_week", step, 0, false)
		_same("60 percent and a badge", part, {"beans": roundi(week * 0.6), "badges": 1})
		_same("the other 40 percent and 2 badges", book.owed("b_week", step, 60, true), {"beans": week - int(part["beans"]), "badges": 2})
		_same("all of it at once", book.owed("b_week", step, 0, true), {"beans": week, "badges": 3})
		_same("never twice", [book.owed("b_week", step, 60, false)["beans"], book.owed("b_week", step, 100, true)["beans"]], [0, 0])
		if step >= 4:
			_same("Mega-Boss Bounty pay", book.owed("b_mega", step, 0, true), {"beans": _PAY["b_mega"][step], "badges": 5})
	# The challenges.
	for row: Array in [
		["nosad", -1, {"sad": false}, true], ["nosad", -1, {"sad": true}, false], ["nohelp", -1, {"sos": 0, "unites": 0}, true], ["nohelp", -1, {"sos": 1}, false],
		["nohelp", -1, {"unites": 2}, false], ["tracks", -1, {"tracks": [3, 4, 5, 6]}, true], ["tracks", -1, {"tracks": [3, 4, 5, 4]}, false],
		["finish", 4, {"finish": 4}, true], ["finish", 4, {"finish": -1}, false], ["finish", -1, {"finish": -1}, false], ["nosad", -1, {}, false], ["", -1, {}, true],
	]:
		_same("the challenge %s with %s" % [row[0], row[2]], book.rule_met(row[0], row[1], "critic", row[2]), row[3])
	for boss: String in book.LIMITS:
		for toons in 4:
			var most := int(book.LIMITS[boss][toons])
			_same("rounds for %s" % boss, [book.rule_met("rounds", -1, boss, {"rounds": most, "toons": toons + 1}), book.rule_met("rounds", -1, boss, {"rounds": most + 1, "toons": toons + 1})], [true, false])
	_same("Throw and Squirt alone can't do four tracks", book.rules_for("critic", [4, 5]).any(func(row: Array) -> bool: return row[0] == "tracks"), false)
	# A Toon who has met nobody, and then somebody.
	var tasks := _toon_at(5)
	_forget_bosses()
	tasks._bosses_for("b_day", true)
	for slot: String in book.SLOTS:
		var card := tasks.bounty_card(slot)
		_same("nothing to pick for %s" % slot, [card["state"], card["words"] != "", tasks.bounty_choices(slot), tasks.take_bounty(slot, 0)], ["locked", true, [], false])
	_meet_boss("supervisor")
	_same("too little Laff for the Mints", tasks.bounty_choices("b_day"), [])
	var pockets := ToonLoadout.for_slot(0)
	pockets.max_hp = 137
	pockets.save()
	_meet_boss("mastermind")
	tasks.look_again()
	var one := tasks.bounty_choices("b_day")
	_same("the Supervisor only, for The Mastermind's storyline isn't done", one.map(func(row: Dictionary) -> String: return row["boss"]), ["supervisor"])
	for boss: String in ["foreman", "clerk", "president"]:
		_meet_boss(boss)
	tasks.clear_bounty("b_day")
	(tasks._specials["offers"] as Dictionary).erase("b_day")
	var last := ""
	for turn in 40:
		var rows := tasks.bounty_choices("b_day")
		_same("three bosses, never the last one", [rows.size(), rows.any(func(row: Dictionary) -> bool: return row["boss"] == last), str(tasks.bounty_choices("b_day")) == str(rows)], [3, false, true])
		tasks.take_bounty("b_day", turn % 3)
		last = String(rows[turn % 3]["boss"])
		_same("one at a time", [tasks.bounty_choices("b_day"), tasks.take_bounty("b_day", 0), tasks.has_bounty(last)], [[], false, true])
		tasks.new_day()
		_same("an unfinished one is gone the next day", tasks.bounty_card("b_day")["state"], "empty")
	# The Daily Bounty, from beginning to end.
	tasks.bounty_choices("b_day")
	tasks.take_bounty("b_day", 0)
	var boss := String(tasks.bounty_card("b_day")["boss"])
	_same("going", tasks.bounty_card("b_day")["state"], "going")
	tasks.note_bounty("vp", {})
	_same("the wrong boss", tasks.bounty_card("b_day")["state"], "going")
	tasks.note_bounty(boss, {"sad": true})
	tasks = _again(tasks)
	_same("beaten", [tasks.bounty_card("b_day")["state"], tasks.ready_bounties().size(), tasks.has_bounty(boss)], ["ready", 1, false])
	tasks.new_day()
	_same("it waits", tasks.bounty_card("b_day")["state"], "ready")
	_bounty_pay(tasks, "b_day", _PAY["b_day"][5], 1, false)
	_same("and then there is a new one", tasks.bounty_card("b_day")["state"], "empty")
	# The Weekly Bounty without its challenge first.
	var total := int(_PAY["b_week"][5])
	tasks.pick_bounty("b_week", "clerk", "nosad")
	tasks.note_bounty("clerk", {"sad": true})
	_bounty_pay(tasks, "b_week", roundi(total * 0.6), 1, true)
	tasks = _again(tasks)
	_same("the rest is still there", [tasks.bounty_card("b_week")["state"], tasks.bounty_card("b_week")["prize"], tasks.bounty_card("b_week")["badges"], tasks.has_bounty("clerk")], ["rest", total - roundi(total * 0.6), 2, true])
	tasks.note_bounty("clerk", {"sad": true})
	_same("again without it", tasks.bounty_card("b_week")["state"], "rest")
	_bounty_pay(tasks, "b_week", 0, 0, false)
	tasks.note_bounty("clerk", {"sad": false})
	_bounty_pay(tasks, "b_week", total - roundi(total * 0.6), 2, false)
	tasks.note_bounty("clerk", {"sad": false})
	_bounty_pay(tasks, "b_week", 0, 0, false)
	_same("done for this week", [tasks.bounty_card("b_week")["state"], tasks.bounty_choices("b_week")], ["done", []])
	tasks.new_week()
	_same("a new week", [tasks.bounty_card("b_week")["state"], tasks.bounty_choices("b_week").size()], ["empty", 3])
	for row: Dictionary in tasks.bounty_choices("b_week"):
		_same("a challenge in words", String(book.rule_words(row["rule"], row["track"], row["boss"])) != "" and String(book.rule_sentence(row["rule"], row["track"], row["boss"])) != "", true)
	tasks.pick_bounty("b_week", "clerk", "nosad")
	tasks.note_bounty("clerk", {"sad": false})
	_bounty_pay(tasks, "b_week", total, 3, false)
	# A mega-boss, the way the fight tells it.
	tasks.pick_bounty("b_mega", "vp")
	tasks.note_vp()
	_bounty_pay(tasks, "b_mega", _PAY["b_mega"][5], 5, false)
	_same("what the arrow follows", [tasks.tracked() == 0 or tasks.tracked() >= 910000, special.is_special(940000), book.slot_of(940002)], [true, false, "b_mega"])
	_forget_bosses()


## The Cog Gallery's own save, which knows who this Toon has beaten.
func _forget_bosses() -> void:
	CogGallery._keep(0, {})


func _meet_boss(boss: String) -> void:
	var counts := CogGallery._counts(0)
	counts["boss_" + boss] = 1
	CogGallery._keep(0, counts)


func _bounty_pay(tasks: ToonTasks, slot: String, beans: int, badges: int, rest: bool) -> void:
	_no_beans()
	var had := tasks.badges
	_same("%s pays" % slot, tasks.turn_in_bounty(slot), {"beans": beans, "badges": badges, "rest": rest})
	_same("%s pays once" % slot, [int(tasks.turn_in_bounty(slot)["beans"]), _beans(), tasks.badges], [0, beans, had + badges])


func _tally() -> void:
	_went += 1
	var tasks := _new_toon()
	tasks.in_playground = true
	tasks.last_hood = 3000
	tasks.visited = [2000, 3000] as Array[int]
	tasks._done = [101, 110] as Array[int]
	tasks.reward_tier = 14
	tasks.quest_carry = 9
	tasks.save()
	tasks.note_building("s", 5, 2100)
	_same("a building before the taskline", int(tasks.line.get("tall", 0)), 0)
	tasks.line_try(true)
	for turn in 7:
		tasks.note_building("lm", 4 + turn % 2, 2100)
	tasks.note_building("l", 3, 3100)
	tasks = _again(tasks)
	_same("seven tall ones and a short one", int(tasks.line.get("tall", 0)), 7)
	var quest_id: int = _line.pick(5501)
	tasks.assign(quest_id)
	_same("they count already", int(tasks._entry(quest_id)["progress"]), 7)
	_same("Acorn Acres is shut", tasks.has_teleport(19000), false)
	for turn in 13:
		_same("not done yet", tasks._kind_done(tasks._entry(quest_id), tasks._info(quest_id)), false)
		tasks.note_building("s", 4, 1100)
	tasks = _again(tasks)
	_same("twenty", int(tasks._entry(quest_id)["progress"]), 20)
	tasks.turn_in(quest_id, 3112)
	_same("Acorn Acres is open", tasks.has_teleport(19000), true)
	_same("the last place is still The Brrrgh", tasks.playground_hood(), 3000)
	tasks.note_hood(19000)
	tasks = _again(tasks)
	_same("that was the one free trip", tasks.has_teleport(19000), false)
	tasks.grant_teleport(19000)
	_same("the Branch Manager's task opens it for good", tasks.has_teleport(19000), true)
