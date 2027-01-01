extends RefCounted

## The district's record of every guild: who is in it, what rank they have, the ToonTask it
## shares, and prizes that have not been collected. Every rule is checked here, because a
## changed game could ask for anything. Messages travel through toon_social.gd with the kind
## "guild" and a "do". The game's own side is guild_book.gd.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _TASKS := preload("res://scenes/guilds/guild_tasks.gd")
const _BOOSTS := preload("res://scenes/guilds/guild_boosts.gd")
const _LEVELS := preload("res://scenes/guilds/guild_levels.gd")
const _PATH := "user://guilds.json"
const MOST := 50
## How many ToonTasks a guild can work on at once.
const SLOTS := 4
const MEMBER := 0
const OFFICER := 1
const LEADER := 2
const SHORTEST := 3
const LONGEST := 24
## A leader who has been away this long is replaced when somebody else comes on.
const _AWAY := 30 * 24 * 60 * 60
const _INVITE_LIFE := 120
## The most one message may add to a task. One battle never gives more.
const _MOST_GAIN := 20
## The most a Toon can give at once, and the most the guild bank holds.
const MOST_GIVEN := 1000
const _BANK_MOST := 1000000
## What new ToonTasks to choose from cost the guild bank, until a guild level makes it less.
const REROLL := 100
const _SAVE_EVERY := 3.0
const _TELL_EVERY := 1.0
## How often the time that boosters have left is taken down, and how often that is saved.
const _SPEND_EVERY := 1.0
const _SPENT_SAVE := 30.0

static var _here: WeakRef

var _social: ToonSocial
var _root: Dictionary = {}
var _loaded := false
## Which guild each Toon is in, worked out from the file.
var _home: Dictionary[int, String] = {}
var _asked: Dictionary[int, Dictionary] = {}
## How far each Toon is in the ToonTasks, as their own game says when it joins.
var _bands: Dictionary[int, int] = {}
var _moved: Dictionary[String, bool] = {}
var _unsaved := false
var _save_in := 0.0
var _tell_in := 0.0
var _spent := 0.0
var _spent_save_in := _SPENT_SAVE


func _init(social: ToonSocial) -> void:
	_social = social
	_here = weakref(self)


## Whether this Toon has a booster on. The district's battles ask this.
static func boosted(av: int, kind: String) -> bool:
	var hall: Object = _here.get_ref() if _here != null else null
	return hall != null and bool(hall.call("_boosted", av, kind))


func _boosted(av: int, kind: String) -> bool:
	_open()
	var id: String = _home.get(av, "")
	return id != "" and _left(id, av).has(kind)


## The seconds each booster has left for this member. Everyone has their own, and it only goes
## down while they are here.
func _left(id: String, av: int) -> Dictionary:
	var left := {}
	var kept: Dictionary = (_members(id)[str(av)] as Dictionary).get("boosts", {})
	for kind: String in kept:
		if float(kept[kind]) > 0.0:
			left[kind] = ceili(float(kept[kind]))
	return left


## Takes this much time off the boosters of every Toon who is here.
func _spend(time: float) -> void:
	var here: Dictionary[int, bool] = {}
	for channel: String in ToonNet.channels("toon:"):
		here[int(ToonNet.latest(channel).get("av", 0))] = true
	for av: int in here:
		var id: String = _home.get(av, "")
		if id == "":
			continue
		var kept: Dictionary = (_members(id)[str(av)] as Dictionary).get("boosts", {})
		for kind: String in kept.keys():
			kept[kind] = float(kept[kind]) - time
			if float(kept[kind]) <= 0.0:
				kept.erase(kind)
				_keep()
			elif _spent_save_in <= 0.0:
				_keep()
	if _spent_save_in <= 0.0:
		_spent_save_in = _SPENT_SAVE


func tick(delta: float) -> void:
	_tell_in -= delta
	if _tell_in <= 0.0 and not _moved.is_empty():
		_tell_in = _TELL_EVERY
		for id: String in _moved:
			_tell_tasks(id)
		_moved.clear()
	_spent += delta
	_spent_save_in -= delta
	if _loaded and _spent >= _SPEND_EVERY:
		_spend(_spent)
		_spent = 0.0
	_save_in -= delta
	if _unsaved and _save_in <= 0.0:
		_save_in = _SAVE_EVERY
		_unsaved = false
		_SAFE.write_soon(_PATH, JSON.stringify(_root))


func handle(msg: Dictionary, peer: int) -> void:
	_open()
	var state := ToonNet.latest("toon:%d" % peer)
	var av := int(state.get("av", 0))
	# The Toon is still on the way in. Their game asks again.
	if av <= 0:
		return
	var what := String(msg.get("do", ""))
	if what == "make":
		_make(av, peer, String(msg.get("name", "")))
		return
	if what == "answer":
		_answer(av, peer, int(msg.get("context", 0)), String(msg.get("said", "no")))
		return
	if what == "collect":
		_collect(av, peer)
		return
	var id: String = _home.get(av, "")
	if what == "get":
		_bands[av] = clampi(int(msg.get("band", 0)), 0, 5)
		_look(id, av, state)
		_send_state(av)
		return
	if what == "give":
		_give(id, av, peer, int(msg.get("beans", 0)))
		return
	if id == "":
		_send_state(av)
		return
	var rank := _rank(id, av)
	var other := int(msg.get("av", 0))
	match what:
		"invite":
			if rank >= OFFICER:
				_invite(id, av, peer, other)
		"leave":
			_leave(id, av)
		"kick":
			if _home.get(other, "") == id and rank >= OFFICER and _rank(id, other) < rank:
				var called := _called(id, other)
				_drop(id, other)
				_note_to(other, "You are no longer in %s." % _name(id))
				_send_state(other)
				_note(peer, "%s is no longer in the guild." % called)
				_send_all(id)
		"rank":
			if rank == LEADER and other != av and _home.get(other, "") == id:
				_give_rank(id, av, other, int(msg.get("rank", MEMBER)))
		"disband":
			if rank == LEADER:
				_disband(id, av)
		"task":
			if rank >= OFFICER:
				_start(id, String(msg.get("task", "")))
		"drop_task":
			var old := _task(id, int(msg.get("run", 0)))
			if rank >= OFFICER and not old.is_empty():
				# It goes back with the choices, so giving up is not a free reroll.
				_tasks(id).erase(old)
				(_guild(id)["offers"] as Array).append(String(old["id"]))
				_keep()
				_send_all(id)
		"reroll":
			if rank >= OFFICER:
				_reroll(id, peer)
		"boost":
			if rank >= OFFICER:
				_boost(id, peer, String(msg.get("booster", "")), int(msg.get("length", -1)))
			else:
				_note(peer, "Only the leader and officers can buy boosters.")
		"message":
			var said := int(msg.get("message", 0))
			if rank >= OFFICER and said >= 0 and said < _LEVELS.MESSAGES.size() and bool(_LEVELS.perk(_level(id), "message", false)):
				_guild(id)["message"] = said
				_keep()
				_send_all(id)
		"ink":
			var ink := int(msg.get("ink", 0))
			if rank >= OFFICER and _LEVELS.ink_open(ink, _level(id)):
				_guild(id)["ink"] = ink
				_keep()
				_send_all(id)
		"gain":
			_gain(id, av, int(msg.get("run", 0)), int(msg.get("many", 0)))
		"say":
			_say(id, av, peer, msg)


func _open() -> void:
	if _loaded:
		return
	_loaded = true
	var parsed: Variant = JSON.parse_string(_SAFE.read(_PATH)) if _SAFE.has(_PATH) else null
	_root = parsed if parsed is Dictionary else {}
	for key: String in ["guilds", "prizes"]:
		if not (_root.get(key) is Dictionary):
			_root[key] = {}
	for id: String in _root["guilds"]:
		for av: String in _members(id):
			_home[av.to_int()] = id
		# A task that has been taken out of the game since.
		_guild(id)["tasks"] = _tasks(id).filter(_real)
		_share_old(id)
		# A guild from before levels keeps what it has done.
		if not _guild(id).has("points"):
			_guild(id)["points"] = int(_guild(id).get("done", 0)) * _LEVELS.OLD_TASK
			_keep()


## Boosters used to run out at one moment for the whole guild. Whatever is left of those now
## goes to each member.
func _share_old(id: String) -> void:
	var ends: Variant = _guild(id).get("boosts")
	if not (ends is Dictionary):
		return
	_guild(id).erase("boosts")
	for kind: String in ends:
		_add_time(id, kind, int(ends[kind]) - _now())
	_keep()


## More time on a booster for everyone in the guild, on top of what they have left.
func _add_time(id: String, kind: String, time: int) -> void:
	if time <= 0:
		return
	for key: String in _members(id):
		var row: Dictionary = _members(id)[key]
		if not (row.get("boosts") is Dictionary):
			row["boosts"] = {}
		row["boosts"][kind] = float((row["boosts"] as Dictionary).get(kind, 0.0)) + time


static func _real(task: Dictionary) -> bool:
	return not _TASKS.row(String(task.get("id", ""))).is_empty()


func _keep() -> void:
	_unsaved = true


func _number() -> int:
	var next := int(_root.get("next", 1))
	_root["next"] = next + 1
	return next


func _guild(id: String) -> Dictionary:
	return (_root["guilds"] as Dictionary)[id]


func _members(id: String) -> Dictionary:
	return _guild(id)["members"]


func _tasks(id: String) -> Array:
	return _guild(id).get("tasks", [])


## The task with this number, or nothing when it is over.
func _task(id: String, run: int) -> Dictionary:
	for task: Dictionary in _tasks(id):
		if int(task["run"]) == run:
			return task
	return {}


func _level(id: String) -> int:
	return _LEVELS.level(int(_guild(id).get("points", 0)))


## Starts the weekly goal over on a Monday.
func _turn_week(id: String) -> void:
	var week := _LEVELS.week(_now())
	if int(_guild(id).get("week", -1)) != week:
		_guild(id)["week"] = week
		_guild(id)["week_done"] = 0
		_keep()


func _name(id: String) -> String:
	return String(_guild(id)["name"])


func _rank(id: String, av: int) -> int:
	return int((_members(id)[str(av)] as Dictionary).get("rank", MEMBER))


func _called(id: String, av: int) -> String:
	return String((_members(id)[str(av)] as Dictionary).get("name", "Toon"))


func _now() -> int:
	return int(Time.get_unix_time_from_system())


## Letters, numbers and the marks a Toon's name may have, with no spaces to spare.
static func tidy(raw: String) -> String:
	var kept := ""
	for letter: String in raw:
		if (letter >= "A" and letter <= "Z") or (letter >= "a" and letter <= "z") or (letter >= "0" and letter <= "9") or letter in [" ", "'", "-", "."]:
			kept += letter
	return " ".join(kept.split(" ", false)).left(LONGEST).strip_edges()


func _make(av: int, peer: int, raw: String) -> void:
	if _home.has(av):
		_send_state(av)
		return
	var called := tidy(raw)
	if called.length() < SHORTEST:
		_note(peer, "A guild name needs at least %d letters." % SHORTEST)
		return
	for id: String in _root["guilds"]:
		if _name(id).to_lower() == called.to_lower():
			_note(peer, "There is already a guild called %s. Try another name!" % _name(id))
			return
	var fresh := str(_number())
	(_root["guilds"] as Dictionary)[fresh] = {"name": called, "made": _now(), "done": 0, "points": 0, "bank": 0, "coins": 0, "members": {}, "tasks": [], "offers": []}
	_add(fresh, av, LEADER)
	_offer(fresh, "")
	_social._tell(peer, {"kind": "guild", "do": "made"})
	_note(peer, "Welcome to %s! Invite some Toons to join you." % called)
	_send_state(av)


func _add(id: String, av: int, rank: int) -> void:
	_members(id)[str(av)] = {"name": "Toon", "rank": rank, "joined": _now(), "seen": _now()}
	_home[av] = id
	_look(id, av, ToonSocial.lookup(av))
	_keep()


## Keeps how a member looks, for when they are away. A leader who never comes back is replaced.
func _look(id: String, av: int, state: Dictionary) -> void:
	if id == "" or state.is_empty():
		return
	var row: Dictionary = _members(id)[str(av)]
	row["name"] = String(state.get("name", row["name"]))
	for part: Array in [["style", "style"], ["worn", "accessories"]]:
		var got: Variant = state.get(part[1], {})
		row[part[0]] = got.duplicate(true) if got is Dictionary else {}
	row["seen"] = _now()
	row["place"] = _TASKS.place(int(state.get("max_hp", 15)), _bands.get(av, 0))
	for key: String in _members(id):
		var them: Dictionary = _members(id)[key]
		if int(them["rank"]) == LEADER and _now() - int(them["seen"]) > _AWAY and not ToonSocial.online(key.to_int()):
			them["rank"] = OFFICER
			_crown(id, key.to_int())
			break
	_keep()


## The next leader is an officer if there is one, and whoever has been there longest.
func _crown(id: String, but_not := 0) -> void:
	var best := ""
	for key: String in _members(id):
		if key.to_int() == but_not:
			continue
		var row: Dictionary = _members(id)[key]
		if best == "":
			best = key
			continue
		var top: Dictionary = _members(id)[best]
		if int(row["rank"]) > int(top["rank"]) or (int(row["rank"]) == int(top["rank"]) and int(row["joined"]) < int(top["joined"])):
			best = key
	if best == "":
		return
	(_members(id)[best] as Dictionary)["rank"] = LEADER
	_note_to(best.to_int(), "You are now the leader of %s!" % _name(id))


func _invite(id: String, av: int, peer: int, other: int) -> void:
	var dest := _social._peer_of(other)
	var called := _social._name_of(other)
	if other == av or other <= 0:
		return
	if dest <= 0:
		_note(peer, "%s went away." % called)
	elif _home.get(other, "") == id:
		_note(peer, "%s is already in your guild." % called)
	elif _home.has(other):
		_note(peer, "%s is already in another guild." % called)
	elif _members(id).size() >= MOST:
		_note(peer, "Your guild is full. A guild can have %d Toons." % MOST)
	else:
		var context := _social._take_context()
		_asked[context] = {"id": id, "to": other, "from": av, "until": _now() + _INVITE_LIFE}
		_note(peer, "Asking %s to join %s." % [called, _name(id)])
		_social._tell(dest, {"kind": "guild", "do": "invited", "from_av": av, "from_name": _called(id, av), "name": _name(id), "context": context})


func _answer(av: int, peer: int, context: int, said: String) -> void:
	var ask: Dictionary = _asked.get(context, {})
	if ask.is_empty() or int(ask["to"]) != av:
		return
	_asked.erase(context)
	var id := String(ask["id"])
	var asker := int(ask["from"])
	var called := _social._name_of(av)
	if said != "yes":
		_note_to(asker, ("%s is busy right now; try again later." if said == "busy" else "%s said no, thank you.") % called)
		return
	if not (_root["guilds"] as Dictionary).has(id) or int(ask["until"]) < _now():
		_note(peer, "That invitation is too old. Ask for a new one!")
	elif _home.has(av):
		_send_state(av)
	elif _members(id).size() >= MOST:
		_note(peer, "Sorry, %s is full." % _name(id))
	else:
		_add(id, av, MEMBER)
		_note(peer, "Welcome to %s!" % _name(id))
		_note_to(asker, "%s joined the guild!" % called)
		_send_all(id)


func _drop(id: String, av: int) -> void:
	_members(id).erase(str(av))
	_home.erase(av)
	_keep()


func _leave(id: String, av: int) -> void:
	var led := _rank(id, av) == LEADER
	_drop(id, av)
	if _members(id).is_empty():
		(_root["guilds"] as Dictionary).erase(id)
		_moved.erase(id)
	else:
		if led:
			_crown(id)
		_send_all(id)
	_send_state(av)


func _disband(id: String, av: int) -> void:
	var called := _name(id)
	var gone: Array[int] = []
	for key: String in _members(id):
		gone.append(key.to_int())
	for them: int in gone:
		_drop(id, them)
	(_root["guilds"] as Dictionary).erase(id)
	_moved.erase(id)
	for them: int in gone:
		if them != av:
			_note_to(them, "%s has been closed by its leader." % called)
		_send_state(them)


func _give_rank(id: String, av: int, other: int, rank: int) -> void:
	var to := clampi(rank, MEMBER, LEADER)
	if to == _rank(id, other):
		return
	(_members(id)[str(other)] as Dictionary)["rank"] = to
	if to == LEADER:
		(_members(id)[str(av)] as Dictionary)["rank"] = OFFICER
	_note_to(other, "You are now %s of %s." % [["a member", "an officer", "the leader"][to], _name(id)])
	_keep()
	_send_all(id)


## New ToonTasks to choose from, for how far along everyone is right now.
func _offer(id: String, last: String) -> void:
	var without: Array[String] = [last]
	for task: Dictionary in _tasks(id):
		without.append(String(task["id"]))
	var places: Array[float] = []
	for key: String in _members(id):
		places.append(float((_members(id)[key] as Dictionary).get("place", 0.0)))
	_guild(id)["level"] = _TASKS.level(places)
	_guild(id)["offers"] = _TASKS.offers(int(_guild(id)["level"]), without)
	_keep()


func _reroll(id: String, peer: int) -> void:
	if _tasks(id).size() >= SLOTS:
		return
	var bank := int(_guild(id).get("bank", 0))
	var price := int(_LEVELS.perk(_level(id), "reroll", REROLL))
	if bank < price:
		_note(peer, "The guild bank needs %d jellybeans for that." % price)
		return
	_guild(id)["bank"] = bank - price
	_offer(id, "")
	_send_all(id)


func _boost(id: String, peer: int, kind: String, length: int) -> void:
	if _BOOSTS.title(kind) == "" or length < 0 or length >= _BOOSTS.LENGTHS.size():
		return
	var pick: Dictionary = _BOOSTS.LENGTHS[length]
	var coins := int(_guild(id).get("coins", 0))
	var price := _LEVELS.cost(int(pick["coins"]), _level(id))
	if coins < price:
		_note(peer, "Your guild needs %d guild coins for that. Finish guild ToonTasks to earn more!" % price)
		return
	_guild(id)["coins"] = coins - price
	_add_time(id, kind, int(pick["minutes"]) * 60)
	_keep()
	_send_all(id)
	for key: String in _members(id):
		_social._tell(_social._peer_of(key.to_int()), {"kind": "guild", "do": "boosted", "booster": kind, "length": length})


func _start(id: String, task: String) -> void:
	if _tasks(id).size() >= SLOTS or not (_guild(id)["offers"] as Array).has(task):
		return
	var level := int(_guild(id)["level"])
	var many := _TASKS.goal(task, level, _members(id).size())
	(_guild(id)["offers"] as Array).erase(task)
	_tasks(id).append({"id": task, "level": level, "run": _number(), "have": 0, "goal": many, "shares": {}})
	_keep()
	_send_all(id)
	for key: String in _members(id):
		_social._tell(_social._peer_of(key.to_int()), {"kind": "guild", "do": "started", "task": task, "level": level, "goal": many})


func _gain(id: String, av: int, run: int, many: int) -> void:
	var task := _task(id, run)
	if task.is_empty() or many <= 0:
		return
	var left := int(task["goal"]) - int(task["have"])
	var step := mini(mini(many, _MOST_GAIN), left)
	task["have"] = int(task["have"]) + step
	var shares: Dictionary = task["shares"]
	shares[str(av)] = int(shares.get(str(av), 0)) + step
	_keep()
	_moved[id] = true
	if step >= left:
		_finish(id, task)


## The jellybeans go into the guild bank, and the guild earns its coins.
func _finish(id: String, task: Dictionary) -> void:
	var done := String(task["id"])
	var level := int(task["level"])
	var before := _level(id)
	var earned := _TASKS.coins(done, level)
	var beans := _LEVELS.beans(_TASKS.beans(done, level), before)
	_guild(id)["bank"] = mini(int(_guild(id).get("bank", 0)) + beans, _BANK_MOST)
	_guild(id)["coins"] = int(_guild(id).get("coins", 0)) + earned
	_guild(id)["points"] = int(_guild(id).get("points", 0)) + earned
	# Everyone who is still here gets a hundred stars between them, by how much they did.
	var shares: Dictionary = task["shares"]
	for key: String in shares:
		if _members(id).has(key):
			var row: Dictionary = _members(id)[key]
			row["helped"] = int(row.get("helped", 0)) + roundi(100.0 * int(shares[key]) / maxi(int(task["goal"]), 1))
	_turn_week(id)
	_guild(id)["week_done"] = int(_guild(id)["week_done"]) + 1
	var news: Array[Dictionary] = [{"kind": "guild", "do": "finished", "task": done, "beans": beans, "coins": earned}]
	for step: Dictionary in _LEVELS.WEEK:
		if int(step["tasks"]) == int(_guild(id)["week_done"]):
			_pay(id, "week", int(step["beans"]))
			_guild(id)["coins"] = int(_guild(id)["coins"]) + int(step["coins"])
			news.append({"kind": "guild", "do": "week", "tasks": int(step["tasks"])})
	for reached: int in range(before + 1, _level(id) + 1):
		_pay(id, "level", _LEVELS.LEVEL_BEANS * reached)
		news.append({"kind": "guild", "do": "leveled", "level": reached})
	_tasks(id).erase(task)
	_guild(id)["done"] = int(_guild(id).get("done", 0)) + 1
	_offer(id, done)
	_moved.erase(id)
	_send_all(id)
	for key: String in _members(id):
		for line: Dictionary in news:
			_social._tell(_social._peer_of(key.to_int()), line)


## Something for everyone in the guild to collect.
func _pay(id: String, what: String, beans: int) -> void:
	var prizes: Dictionary = _root["prizes"]
	for key: String in _members(id):
		var pile: Array = prizes.get(key, [])
		pile.append({"task": what, "beans": beans})
		prizes[key] = pile


func _collect(av: int, peer: int) -> void:
	var pile: Array = (_root["prizes"] as Dictionary).get(str(av), [])
	if pile.is_empty():
		_send_state(av)
		return
	var beans := 0
	for prize: Dictionary in pile:
		beans += int(prize["beans"])
	(_root["prizes"] as Dictionary).erase(str(av))
	_keep()
	_social._tell(peer, {"kind": "guild", "do": "paid", "beans": beans})
	_send_state(av)


## Their game has taken the jellybeans already, so anything that can't be kept goes back.
func _give(id: String, av: int, peer: int, beans: int) -> void:
	if beans <= 0:
		return
	var room := 0 if id == "" else mini(MOST_GIVEN, _BANK_MOST - int(_guild(id).get("bank", 0)))
	var kept := mini(beans, room)
	if kept > 0:
		_guild(id)["bank"] = int(_guild(id).get("bank", 0)) + kept
		_keep()
		_send_all(id)
	_social._tell(peer, {"kind": "guild", "do": "gave", "kept": kept, "back": beans - kept})


func _say(id: String, av: int, peer: int, msg: Dictionary) -> void:
	var text := String(msg.get("text", "")).strip_edges().left(200)
	if text == "":
		return
	for key: String in _members(id):
		var dest := _social._peer_of(key.to_int())
		if dest > 0 and dest != peer:
			_social._tell(dest, {"kind": "guild", "do": "say", "from_av": av, "from_name": _called(id, av), "text": text, "speedchat": bool(msg.get("speedchat", false))})


func _note(peer: int, text: String) -> void:
	_social._tell(peer, {"kind": "guild", "do": "note", "text": text})


func _note_to(av: int, text: String) -> void:
	_note(_social._peer_of(av), text)


func _send_all(id: String) -> void:
	for key: String in _members(id):
		_send_state(key.to_int())


func _send_state(av: int) -> void:
	var peer := _social._peer_of(av)
	if peer <= 0:
		return
	var id: String = _home.get(av, "")
	var guild := {}
	if id != "":
		_turn_week(id)
		guild = _guild(id).duplicate(true)
		guild["days"] = _LEVELS.days_left(_now())
		guild["id"] = id
		guild["left"] = _left(id, av)
	_social._tell(peer, {"kind": "guild", "do": "state", "guild": guild, "prizes": (_root["prizes"] as Dictionary).get(str(av), []), "av": av})


## Only the tasks, since they change far more often than who is in the guild.
func _tell_tasks(id: String) -> void:
	for key: String in _members(id):
		_social._tell(_social._peer_of(key.to_int()), {"kind": "guild", "do": "tasks", "tasks": _tasks(id)})
