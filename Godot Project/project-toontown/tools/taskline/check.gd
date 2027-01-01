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
## hq N      N Toons do all five Cog HQs, and only what should count does
## silly N   N Toons do the whole Silly Meter side taskline with Flippy
## tally     tall Cog buildings count before Lil Oldman asks for them, and Acorn Acres opens
## dream N   the same, for Toons who were already in The Brrrgh, which came first in the old taskline

## What a Toon has when a playground is finished: the next tier, Laff, gags and jar.
const _ENDS: Dictionary = {2000: [4, 25, 25, 300], 1000: [7, 34, 30, 350], 5000: [8, 40, 35, 400], 4000: [11, 49, 45, 500], 9000: [14, 67, 60, 650], 3000: [18, 86, 80, 800], 19000: [50, 91, 100, 900], 7000: [51, 97, 120, 1000]}
const _BEGINS: Dictionary = {1000: "dd.start", 5000: "dg.start", 4000: "mm.start", 9000: "dl.start", 3000: "br.start", 19000: "aa.start", 7000: "ff.start"}
const _SLOTS: Dictionary = {5000: 5, 4000: 6, 9000: 7, 3000: 8, 19000: 9, 7000: 9}

var _bad := 0
## Tasks looked at, or Toons who got to the end. None at all means the check itself broke.
var _went := 0
var _hard := false
var _line: GDScript
var _parts: GDScript
var _odds: GDScript


func _initialize() -> void:
	# The game's own scripts need its autoloads, and those are there one frame later.
	await process_frame
	_line = load("res://scenes/quests/taskline/line_tasks.gd")
	_parts = load("res://scenes/quests/taskline/task_parts.gd")
	_odds = load("res://scenes/quests/taskline/street_odds.gd")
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
		"hq":
			for index in many:
				_play_hq(index)
		"silly":
			for index in many:
				_play_silly(index)
		_:
			_list()
	if _went < (1 if not what in ["play", "old", "dock", "garden", "melody", "dream", "brrrgh", "acorn", "hq", "silly"] else many):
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
		# Not every player can do these, however hard they try.
		if part.has("clean") or String(part.get("breaks", "")) in ["miss", "hurt"]:
			_fail("task %d needs a perfect battle" % number)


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
			if tasks.line_hood() != hood or not tasks.offers().all(func(card: Dictionary) -> bool: return String(card.get("lane", "")).ends_with(".hq") or String(card.get("lane", "")) == String(_BEGINS[hood])):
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
	if tasks.active_ids().has(145) or tasks.offers().is_empty():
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


## Does everything HQ offers until HQ has nothing left. The Laff at the end.
func _play(tasks: ToonTasks, laff: int, hood: int) -> int:
	var given: Dictionary = {}
	for turn in 400:
		if tasks.reward_tier >= int(_ENDS[hood][0]):
			break
		var offers: Array[Dictionary] = tasks.offers()
		if not offers.is_empty():
			var again: Array[Dictionary] = tasks.offers()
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
	while quest_id != 0 and guard < 6:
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
			_do_parts(tasks, quest_id, info)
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


func _do_parts(tasks: ToonTasks, quest_id: int, info: Dictionary) -> void:
	for turn in 400:
		var entry: Dictionary = tasks._entry(quest_id)
		if tasks._kind_done(entry, info):
			tasks.flush()
			return
		for index in (info["parts"] as Array).size():
			if _parts.is_open(info, entry["more"], index):
				_do_part(tasks, info["parts"][index], turn)
				break
	_fail("task %d cannot be finished: %s" % [quest_id, info["caption"]])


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
			var depts := String(part.get("dept", ""))
			if not bool(part.get("together", false)):
				depts = depts.left(1)
			for letter in "smlcp":
				if depts.length() < int(part.get("mixed", 0)) and not depts.contains(letter):
					depts += letter
			tasks.note_building(depts, int(part.get("floors", 1)), place)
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
			tasks.note_events([{"kind": kind, "place": place, "mine": true, "damage": 6, "amount": 6, "track": 4, "fight": str(turn)}])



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
			if tasks._entry(quest_id).is_empty():
				_fail("task %d could not be given" % quest_id)
			elif info.has("parts"):
				_do_parts(tasks, quest_id, info)
				if not tasks._kind_done(_again(tasks)._entry(quest_id), info):
					_fail("task %d is not done after a save" % quest_id)


## A trip through a Cog facility: what counts there, and everything that looks like it and does not.
func _do_inside(tasks: ToonTasks, part: Dictionary, turn: int) -> void:
	var kind := String(part["kind"])
	var place := int(part["zone"])
	var letter: String = {10: "c", 11: "s", 12: "m", 13: "l", 14: "p"}[floori(place / 1000.0)]
	var had := _count_in(tasks, part)
	if kind in ["cog", "recover"]:
		for toons: int in ([1, 2, 3, 4] if part.has("tough") and had == 0 else [1]):
			var level: int = _parts.tough(part, toons) if part.has("tough") else 3
			if part.has("tough"):
				tasks.note_cog_defeat("tm", place, letter, level - 1, false, 0, false, [], {"party": toons})
				if _count_in(tasks, part) != had:
					_fail("a level %d Cog is tough for %d Toons in %d" % [level - 1, toons, place])
			tasks.note_cog_defeat("tm", place + (100 if place % 1000 != 800 else -100), letter, 12, false, 0, false, [], {"party": toons})
			if _count_in(tasks, part) != had:
				_fail("a Cog from another facility counts for %d" % place)
			tasks.note_cog_defeat("tm", place, letter, level, false, 0, false, [], {"party": toons})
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
		tasks.note_events([{"kind": "find", "place": place, "key": part["key"]}])
		return
	if bool(part.get("upright", false)):
		tasks.note_events([{"kind": "sad", "breaks": "sad"}])
		tasks.note_events([{"kind": kind, "place": place}])
		if _count_in(tasks, part) != had:
			_fail("%d counts for a Toon who went sad" % place)
	_parts.fell = false
	match kind:
		"factory":
			tasks.note_factory(place + (100 if place < 11800 else -100))
			tasks.note_factory(place)
		"mint":
			tasks.note_mint(place + (100 if place < 12800 else -100))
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
	var record: Dictionary = page.call("_read_disk")
	(record["merits"] as Array)[dept] = 1000000
	page.call("_write_disk", record)


const _HQ_LAFF: Dictionary = {"sell": 3, "cash": 5, "law": 6, "boss": 3, "proto": 4}


## All five Cog HQs in a row, by a Toon who is still on the old tasks or on the new ones.
func _play_hq(index: int) -> void:
	_went += 1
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
		if not file.has("opens") or bool(file.get("side", false)):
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
		if tasks.for_npc(npc).has("stop"):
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
		var offers: Array[Dictionary] = tasks.offers()
		if offers.is_empty() or tasks.reward_tier >= 7:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var left: Array[Dictionary] = tasks.offers()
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
		var offers: Array[Dictionary] = tasks.offers()
		if offers.is_empty() or tasks.reward_tier >= 8:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var left: Array[Dictionary] = tasks.offers()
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
		var offers: Array[Dictionary] = tasks.offers()
		if offers.is_empty() or tasks.reward_tier >= 11:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var left: Array[Dictionary] = tasks.offers()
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
		var offers: Array[Dictionary] = tasks.offers()
		if offers.is_empty() or tasks.reward_tier >= 14:
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	var left: Array[Dictionary] = tasks.offers()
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
			var old: Array[Dictionary] = tasks.offers()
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
		var offers: Array[Dictionary] = tasks.offers()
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
		var offers: Array[Dictionary] = tasks.offers()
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
	if ToonTasks.for_slot(0).offers().is_empty():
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
	_same("shared with Sellbots", _run({"parts": [tower.merged({"mixed": 2, "dept": "s"})]}, towers), [0, 0, 1, 2, 3])
	_same("Sellbots and Cashbots together", _run({"parts": [tower.merged({"dept": "sm", "together": true})]}, towers), [0, 0, 1, 2, 3])
	_same("four departments", _run({"parts": [tower.merged({"mixed": 4})]}, towers), [0, 0, 0, 1, 2])
	_same("a tall shared one", _run({"parts": [tower.merged({"mixed": 2, "floors": 4})]}, towers), [0, 0, 0, 0, 0])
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
	for card in tasks.offers():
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
		var offers: Array[Dictionary] = tasks.offers()
		if offers.is_empty():
			break
		var card: Dictionary = offers[randi() % offers.size()]
		tasks.assign(int(card["id"]), 0, int(card.get("pay", 0)))
		laff += _finish(tasks, int(card["id"]))
	# Some of them still have an old task in the book.
	if index % 3 == 0:
		var left: Array[Dictionary] = tasks.offers()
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
