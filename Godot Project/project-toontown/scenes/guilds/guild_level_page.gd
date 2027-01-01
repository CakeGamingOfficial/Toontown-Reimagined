extends Control

## The Level tab of the Guild page: the guild's level, its weekly goal, its message, the color
## of its name, everything the levels give, and who has helped the most. Sizes are in the steps
## of the friends list.

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _ART := _LOOK.ART
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _BOOK := preload("res://scenes/guilds/guild_book.gd")
const _HALL := preload("res://scenes/guilds/guild_hall.gd")
const _LEVELS := preload("res://scenes/guilds/guild_levels.gd")
const _WEEK := 70.0
const _WORDS := 172.0
const _NAME := 232.0
const _LIST := 294.0
const _STEP := 21.0
const _HELPERS := 5

var _k := 1.0
var _wide := 254.0
var _turns: Array[Button] = []
var _inks: Array[Button] = []
var _seen := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func _ready() -> void:
	for way: int in [-1, 1]:
		_turns.append(_button("<" if way < 0 else ">", _LOOK.ORANGE, _turn_message.bind(way)))
	for ink: int in _LEVELS.INKS.size():
		_inks.append(_button("", _LEVELS.INKS[ink], _BOOK.send.bind("ink", {"ink": ink})))


func _button(said: String, tint: Color, action: Callable) -> Button:
	var made := _BUTTON.make(self, "", said, tint, action)
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	return made


func _turn_message(way: int) -> void:
	_BOOK.send("message", {"message": posmod(int(_BOOK.mine().get("message", 0)) + way, _LEVELS.MESSAGES.size())})


## Whoever has done the most for the guild's ToonTasks.
static func helpers() -> Array:
	var rows: Array = _BOOK.members().values().filter(func(row: Dictionary) -> bool: return int(row.get("helped", 0)) > 0)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["helped"]) > int(b["helped"]))
	return rows.slice(0, _HELPERS)


func refresh() -> void:
	var guild := _BOOK.mine()
	var now := str([guild.get("points"), guild.get("week"), guild.get("week_done"), guild.get("message"), guild.get("ink"), _BOOK.my_rank(), helpers(), guild.get("days")])
	if now == _seen:
		return
	_seen = now
	var officer := _BOOK.my_rank() >= _HALL.OFFICER
	for turn: Button in _turns:
		turn.visible = officer and bool(_LEVELS.perk(_BOOK.level(), "message", false))
	for ink: int in _inks.size():
		var chosen := ink == int(guild.get("ink", 0))
		_inks[ink].visible = officer and bool(_LEVELS.perk(_BOOK.level(), "inks", false))
		_inks[ink].call("change", "yes" if chosen else "", "", _LEVELS.INKS[ink], not _LEVELS.ink_open(ink, _BOOK.level()))
		_inks[ink].tooltip_text = "" if _LEVELS.ink_open(ink, _BOOK.level()) else "Your guild gets gold at level %d" % _LEVELS.POINTS.size()
	seat(_wide, _k)
	queue_redraw()


func seat(wide: float, k: float) -> void:
	_k = k
	_wide = wide
	var tall := _LIST + 26.0 + _LEVELS.PERKS.size() * _STEP + 34.0 + maxi(helpers().size(), 1) * _STEP + 8.0
	custom_minimum_size = Vector2(wide, tall) * k
	for index: int in _turns.size():
		_turns[index].call("seat", 5.0 + index * (wide - 38.0), _WORDS + 24.0, 28.0, 26.0, k)
	var each := (wide - 14.0) / _inks.size()
	for ink: int in _inks.size():
		_inks[ink].call("seat", 7.0 + ink * each, _NAME + 25.0, each - 3.0, 26.0, k)


func _card(top: float, tall: float, tint: Color, title: String) -> void:
	_ART.card(self, Rect2(Vector2(1.0, top) * _k, Vector2(_wide - 2.0, tall) * _k), 9.0 * _k, tint, 1.6 * _k)
	_ART.write(self, title, Vector2(_wide * 0.5, top + 12.5) * _k, int(14.0 * _k), (_wide - 20.0) * _k, Color.WHITE, _LOOK.INK, maxi(int(4.0 * _k), 3))


func _say(words: String, x: float, y: float, px: float, room: float, side := 0.5, ink := _LOOK.INK) -> void:
	_ART.write(self, words, Vector2(x, y) * _k, int(px * _k), room * _k, ink, Color.TRANSPARENT, 0, side)


func _draw() -> void:
	var guild := _BOOK.mine()
	if guild.is_empty():
		return
	var middle := _wide * 0.5
	var at := _BOOK.level()
	var points := int(guild.get("points", 0))
	# The level.
	_card(1.0, 64.0, _LOOK.PURPLE, "Guild Level")
	_ART.medal(self, Vector2(30.0, 34.0) * _k, 22.0 * _k, _LOOK.PURPLE, null, 0.05)
	_ART.write(self, str(at), Vector2(30.0, 33.0) * _k, int(23.0 * _k), 34.0 * _k, Color.WHITE, _LOOK.INK, maxi(int(6.0 * _k), 3))
	var tube := Rect2(Vector2(64.0, 27.0) * _k, Vector2(_wide - 78.0, 13.0) * _k)
	if at >= _LEVELS.POINTS.size():
		_ART.bar(self, tube, 1.0, 0.0, _ART.GOLD)
		_say("The highest level there is!", (64.0 + _wide - 14.0) * 0.5, 53.0, 12.5, _wide - 80.0)
	else:
		var from := _LEVELS.POINTS[at - 1]
		var to := _LEVELS.POINTS[at]
		_ART.bar(self, tube, float(points - from) / (to - from), 0.0, _LOOK.GREEN)
		_say("%d points to level %d" % [to - points, at + 1], (64.0 + _wide - 14.0) * 0.5, 53.0, 12.5, _wide - 80.0)
	# The week.
	var days := int(guild.get("days", 7))
	_card(_WEEK, 97.0, _LOOK.TEAL, "Weekly Goal")
	var most := int(_LEVELS.WEEK[-1]["tasks"])
	var done := int(guild.get("week_done", 0))
	_say("Guild ToonTasks finished: %d" % done, middle, _WEEK + 31.0, 13.0, _wide - 20.0)
	var line := Rect2(Vector2(14.0, _WEEK + 45.0) * _k, Vector2(_wide - 44.0, 11.0) * _k)
	_ART.bar(self, line, float(done) / most, 0.0, _LOOK.TEAL)
	for step: Dictionary in _LEVELS.WEEK:
		var x := 14.0 + (_wide - 44.0) * int(step["tasks"]) / most
		var won := done >= int(step["tasks"])
		_ART.medal(self, Vector2(x, _WEEK + 50.0) * _k, 11.0 * _k, _LOOK.GREEN if won else _LOOK.GREY, null, 0.0)
		if won:
			_LOOK.icon(self, "yes", Vector2(x, _WEEK + 50.0) * _k, 6.0 * _k)
		else:
			_ART.write(self, str(int(step["tasks"])), Vector2(x, _WEEK + 50.0) * _k, int(12.0 * _k), 18.0 * _k, Color.WHITE, _LOOK.INK, maxi(int(3.0 * _k), 2))
		_say("%d beans" % int(step["beans"]), minf(x, _wide - 32.0), _WEEK + 69.0, 11.5, 60.0)
	_say("Beans go to the guild bank. New goal in %d day%s." % [days, "" if days == 1 else "s"], middle, _WEEK + 85.0, 11.5, _wide - 16.0)
	# The message and the name.
	var talks := bool(_LEVELS.perk(at, "message", false))
	_card(_WORDS, 55.0, _LOOK.ORANGE, "Guild Message")
	_say(_BOOK.message() if talks else "Your guild can have one at level 2", middle, _WORDS + 37.0, 14.0, _wide - 78.0 if talks else _wide - 20.0)
	_card(_NAME, 57.0, _LOOK.BLUE, "Name Color")
	if not bool(_LEVELS.perk(at, "inks", false)):
		_say("Your guild can pick one at level 4", middle, _NAME + 38.0, 14.0, _wide - 20.0)
	elif _BOOK.my_rank() < _HALL.OFFICER:
		_say(String(guild["name"]), middle, _NAME + 38.0, 17.0, _wide - 20.0, 0.5, _LEVELS.ink(int(guild.get("ink", 0))))
	# What the levels give.
	var top := _LIST
	_card(top, 26.0 + _LEVELS.PERKS.size() * _STEP, _LOOK.GREEN, "What Levels Give")
	for index: int in _LEVELS.PERKS.size():
		var row := _LEVELS.PERKS[index]
		var y := top + 33.0 + index * _STEP
		var have := at >= int(row["level"])
		_ART.medal(self, Vector2(18.0, y) * _k, 8.5 * _k, _LOOK.GREEN if have else _LOOK.GREY, null, 0.0)
		if have:
			_LOOK.icon(self, "yes", Vector2(18.0, y) * _k, 5.0 * _k)
		else:
			_ART.write(self, str(int(row["level"])), Vector2(18.0, y) * _k, int(9.5 * _k), 14.0 * _k, Color.WHITE)
		_say(String(row["words"]), 32.0, y, 12.5, _wide - 42.0, 0.0, _LOOK.INK if have else Color(_LOOK.INK, 0.6))
	# The helpers.
	top += 26.0 + _LEVELS.PERKS.size() * _STEP + 6.0
	var best := helpers()
	_card(top, 28.0 + maxi(best.size(), 1) * _STEP, _LOOK.PINK, "Top Helpers")
	if best.is_empty():
		_say("Finish a guild ToonTask to be the first!", middle, top + 34.0, 12.5, _wide - 20.0)
	for index: int in best.size():
		var y := top + 34.0 + index * _STEP
		_say("%d. %s" % [index + 1, best[index]["name"]], 12.0, y, 13.0, _wide - 80.0, 0.0)
		_say("%d stars" % int(best[index]["helped"]), _wide - 12.0, y, 12.5, 62.0, 1.0)
