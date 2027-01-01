extends RefCounted

## What this game knows about its own Toon's guild. The district keeps the real one, in
## guild_hall.gd, and sends a new copy whenever something changes.

const _HALL := preload("res://scenes/guilds/guild_hall.gd")
const _TASKS := preload("res://scenes/guilds/guild_tasks.gd")
const _LEVELS := preload("res://scenes/guilds/guild_levels.gd")
const _SPECIAL := preload("res://scenes/quests/special_tasks.gd")
const _BOOSTS := preload("res://scenes/guilds/guild_boosts.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
## What it costs to start a guild.
const PRICE := 500
const RANKS: PackedStringArray = ["Member", "Officer", "Leader"]
## How long to wait for an answer before asking again.
const _PATIENCE := 4000
const _TRIES := 3

static var _guild := {}
static var _prizes: Array = []
## The Toon and connection this belongs to. Another Toon starts with nothing.
static var _for := ""
static var _answered := false
static var _tries := 0
static var _asked_at := 0
static var _reminded := false


## The guild, or nothing when this Toon has none.
static func mine() -> Dictionary:
	return _guild if _for == _who() else {}


static func called() -> String:
	return String(mine().get("name", ""))


static func members() -> Dictionary:
	return mine().get("members", {})


static func has(av: int) -> bool:
	return members().has(str(av))


static func rank_of(av: int) -> int:
	return int((members().get(str(av), {}) as Dictionary).get("rank", 0))


static func my_rank() -> int:
	return rank_of(ToonRoster.avatar_id())


static func tasks() -> Array:
	return mine().get("tasks", [])


static func beans_waiting() -> int:
	if _for != _who():
		return 0
	var sum := 0
	for prize: Dictionary in _prizes:
		sum += int(prize.get("beans", 0))
	# A boost pays more when they are collected.
	return _BEANS.boosted(sum)


static func level() -> int:
	return _LEVELS.level(int(mine().get("points", 0)))


## What a guild ToonTask puts in the guild bank, with what the guild's level adds.
static func task_beans(id: String, at: int) -> int:
	return _LEVELS.beans(_TASKS.beans(id, at), level())


static func reroll_cost() -> int:
	return int(_LEVELS.perk(level(), "reroll", _HALL.REROLL))


static func booster_cost(length: int) -> int:
	return _LEVELS.cost(int(_BOOSTS.LENGTHS[length]["coins"]), level())


static func message() -> String:
	if mine().is_empty() or not bool(_LEVELS.perk(level(), "message", false)):
		return ""
	return _LEVELS.MESSAGES[clampi(int(mine().get("message", 0)), 0, _LEVELS.MESSAGES.size() - 1)]


## The color of the guild's name under this Toon.
static func ink() -> int:
	var chosen := int(mine().get("ink", 0))
	return chosen if _LEVELS.ink_open(chosen, level()) else 0


static func bank() -> int:
	return int(mine().get("bank", 0))


## Everything this Toon has: in the jar, at home and in the vault.
static func my_beans() -> int:
	return _BEANS.pouch() + _BEANS.bank() + _BEANS.vault()


## The jellybeans leave first, so nobody can give the same ones twice.
static func give(beans: int) -> void:
	if beans > 0 and beans <= _HALL.MOST_GIVEN and has(ToonRoster.avatar_id()) and _BEANS.take_beans(beans):
		send("give", {"beans": beans})


static func known() -> bool:
	return _answered and _for == _who()


## The district has not said anything, so it is one from before guilds.
static func silent() -> bool:
	return not known() and _tries >= _TRIES


static func _who() -> String:
	return "%d:%d" % [ToonRoster.avatar_id(), ToonNet.peer_id()] if ToonNet.networked() else ""


## Asks the district until it answers. The friends list calls this twice a second.
static func look() -> void:
	var who := _who()
	if who != _for:
		_for = who
		_guild = {}
		_BOOSTS.set_left({})
		_prizes = []
		_answered = false
		_reminded = false
		_tries = 0
		_asked_at = -_PATIENCE * 10
	if who == "" or _answered or ToonRoster.avatar_id() <= 0:
		return
	var wait := _PATIENCE if _tries < _TRIES else _PATIENCE * 8
	if Time.get_ticks_msec() - _asked_at < wait or ToonSocial.lookup(ToonRoster.avatar_id()).is_empty():
		return
	_asked_at = Time.get_ticks_msec()
	_tries += 1
	var tasks: Object = load("res://scenes/quests/toon_tasks.gd").for_selected()
	send("get", {"band": _SPECIAL.band(int(tasks.get("reward_tier")))})


static func send(what: String, more: Dictionary = {}) -> void:
	var social := ToonSocial.live()
	if social == null or not ToonNet.networked():
		return
	var msg := {"kind": "guild", "do": what}
	msg.merge(more)
	social._send(msg)


## Things this Toon did. toon_tasks.gd passes on everything its own ToonTasks are told.
static func saw(events: Array[Dictionary]) -> void:
	for shared: Dictionary in tasks():
		var many := _TASKS.worth(String(shared.get("id", "")), int(shared.get("level", 1)), events)
		if many > 0:
			send("gain", {"run": int(shared["run"]), "many": many})


## A message from the district. The answer is what to put on the screen, if anything.
static func receive(msg: Dictionary) -> String:
	match String(msg.get("do", "")):
		"state":
			if int(msg.get("av", 0)) != ToonRoster.avatar_id():
				return ""
			_for = _who()
			_answered = true
			var before := _prizes.size()
			_guild = msg.get("guild", {})
			_BOOSTS.set_left(_guild.get("left", {}))
			_prizes = msg.get("prizes", [])
			if _prizes.size() > before or (not _reminded and not _prizes.is_empty()):
				_reminded = true
				return "Your guild has a prize for you! Open your Friends list and press Guild to collect %d jellybeans." % beans_waiting()
			_reminded = true
		"tasks":
			if not mine().is_empty():
				_guild["tasks"] = msg.get("tasks", [])
		"started":
			return "New guild ToonTask: %s!" % _TASKS.words(String(msg.get("task", "")), int(msg.get("level", 1)), int(msg.get("goal", 0)))
		"finished":
			return "Your guild finished %s! %d jellybeans went into the guild bank, and your guild earned %d coins." % [String(_TASKS.row(String(msg.get("task", ""))).get("title", "a ToonTask")).trim_suffix("!"), int(msg.get("beans", 0)), int(msg.get("coins", 0))]
		"boosted":
			var length := clampi(int(msg.get("length", 0)), 0, _BOOSTS.LENGTHS.size() - 1)
			return "Your guild has %s for %s!" % [_BOOSTS.title(String(msg.get("booster", ""))), _BOOSTS.LENGTHS[length]["words"]]
		"leveled":
			return "Your guild is now level %d! %d jellybeans went into the guild bank. Open your Friends list and press Guild to see what is new." % [int(msg.get("level", 1)), int(msg.get("beans", 0))]
		"week":
			return "Weekly goal reached: %d guild ToonTasks! %d jellybeans went into the guild bank." % [int(msg.get("tasks", 0)), int(msg.get("beans", 0))]
		"made":
			_BEANS.take_beans(PRICE)
		"gave":
			var back := int(msg.get("back", 0))
			if back > 0:
				_BEANS.add_beans(back)
			if int(msg.get("kept", 0)) <= 0:
				return "The guild bank could not take your jellybeans, so you have them back."
			return "Thank you! You gave %d jellybeans to your guild." % int(msg["kept"])
		"paid":
			var beans := _BEANS.earn(int(msg.get("beans", 0)))
			return "You collected %d jellybeans from your guild!" % beans
	return ""
