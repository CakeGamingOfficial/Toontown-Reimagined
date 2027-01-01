extends RefCounted

## A gift for every day a Toon comes to play. They get better through the week, and after the
## seventh it starts over. A day away starts the week over too. Days change at midnight on this
## computer's clock, like the daily ToonTasks. Each Toon has a week of their own.
##
## To change the gifts, edit WEEK. "boost" is minutes of a booster that only runs while playing.

const _TASKS := preload("res://scenes/quests/special_tasks.gd")
const _BOOSTS := preload("res://scenes/guilds/guild_boosts.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const WEEK: Array[Dictionary] = [
	{"beans": 50},
	{"beans": 100},
	{"beans": 150},
	{"boost": 30},
	{"beans": 250},
	{"boost": 60},
	{"beans": 500, "sos": true},
]
const _FILE := "user://daily_gifts.cfg"
const _SAVE_EVERY := 15.0

static var _av := 0
static var _last := 0
static var _count := 0
static var _since_saved := 0.0
## The Toon who was already shown today's gift since the game started.
static var _shown := 0


static func waiting() -> bool:
	_load()
	return _av != 0 and _TASKS.stamp("daily") > _last


## Which gift of the week is next, or was opened today, from 0 to 6.
static func place() -> int:
	_load()
	if not waiting():
		return posmod(_count - 1, WEEK.size())
	return posmod(_count, WEEK.size()) if _TASKS.stamp("daily") == _last + 1 else 0


## True once for each Toon, when there is a gift to show them.
static func should_show() -> bool:
	if not waiting() or _shown == _av:
		return false
	_shown = _av
	return true


## Gives today's gift, and says what else came of it.
static func open() -> String:
	if not waiting():
		return ""
	var which := place()
	_count = which + 1
	_last = _TASKS.stamp("daily")
	var gift := WEEK[which]
	_BEANS.add_beans(int(gift.get("beans", 0)))
	if gift.has("boost"):
		_BOOSTS.add_own(_BOOSTS.BEANS, int(gift["boost"]) * 60)
	_save()
	if gift.has("sos"):
		return String((load("res://scenes/cog_hq/boss_rewards.gd") as GDScript).call("grant_sos"))
	return ""


static func words(which: int) -> String:
	var gift := WEEK[which]
	if gift.has("boost"):
		return "Double Jellybeans for %s" % ("1 hour" if int(gift["boost"]) == 60 else "%d minutes" % int(gift["boost"]))
	return "%d jellybeans%s" % [gift["beans"], " and an SOS card" if gift.has("sos") else ""]


## Runs a booster down while its Toon is playing. toon_social.gd calls this every frame.
static func run(delta: float) -> void:
	_load()
	if _av == 0 or not _BOOSTS.run_own(delta):
		return
	_since_saved += delta
	if _since_saved >= _SAVE_EVERY or _BOOSTS.own().is_empty():
		_save()


static func _load() -> void:
	var av := ToonRoster.avatar_id()
	if av == _av:
		return
	if _av != 0 and not _BOOSTS.own().is_empty():
		_save()
	_av = av
	_last = 0
	_count = 0
	_BOOSTS.set_own({})
	var file := ConfigFile.new()
	if av == 0 or file.load(_FILE) != OK:
		return
	_last = int(file.get_value(str(av), "day", 0))
	_count = int(file.get_value(str(av), "count", 0))
	var left: Variant = file.get_value(str(av), "boosts", {})
	_BOOSTS.set_own(left if left is Dictionary else {})


static func _save() -> void:
	_since_saved = 0.0
	var file := ConfigFile.new()
	file.load(_FILE)
	file.set_value(str(_av), "day", _last)
	file.set_value(str(_av), "count", _count)
	file.set_value(str(_av), "boosts", _BOOSTS.own())
	file.save(_FILE)
