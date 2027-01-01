extends Control

## The card that opens when a boost medal is pointed at: what it all comes to, then every part
## that makes it up, how much each one gives, and how long it lasts.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _SOURCES := preload("res://scenes/quests/boost_sources.gd")
const _BOOSTS := preload("res://scenes/quests/toon_boosts.gd")
const _WIDE := 320.0
const _TOP := 58.0
const _LINE := 38.0
const _FOOT := 22.0
const _SOFT := Color(0.36, 0.34, 0.5)
const _GREEN := Color(0.1, 0.5, 0.2)

var _row: Dictionary
var _k := 1.0
var _feet: PackedStringArray = []


func _init(row: Dictionary, k: float) -> void:
	_row = row
	_k = maxf(k, 0.7)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sums: PackedStringArray = []
	for part: Dictionary in _row["parts"]:
		if bool(part["counts"]):
			sums.append(_SOURCES.number(float(part["times"])))
	if sums.size() > 1:
		_feet.append("Together: %s = %s" % [" x ".join(sums), _SOURCES.times_words(float(_row["times"]))])
	if String(_row["note"]) != "":
		_feet.append(String(_row["note"]))
	custom_minimum_size = Vector2(_WIDE, _TOP + _LINE * (_row["parts"] as Array).size() + (_FOOT * _feet.size() + 6.0 if not _feet.is_empty() else 0.0)) * _k


## The same card in words, for the plain hint.
static func words(row: Dictionary) -> String:
	var said: PackedStringArray = ["%s %s" % [_SOURCES.percent(float(row["times"])), row["title"]]]
	for part: Dictionary in row["parts"]:
		said.append("%s: %s, %s" % [part["from"], _amount(part), lasts(part)])
	return "\n".join(said)


static func lasts(part: Dictionary) -> String:
	if not bool(part["counts"]):
		return String(part["until"]) if String(part["until"]) != "" else "the bigger boost counts instead"
	if float(part["left"]) >= 0.0:
		return "%s of play time left" % _BOOSTS.time_words(float(part["left"]))
	return String(part["until"])


## A doubling is "2x", as the events and the guild call it. A small boost is "+25%".
static func _amount(part: Dictionary) -> String:
	var times := float(part["times"])
	return _SOURCES.times_words(times) if times >= 2.0 else _SOURCES.percent(times)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _k)
	var medals: GDScript = load("res://scenes/quests/boost_medals.gd")
	medals.call("medal", self, Vector2(26.0, 26.0), 22.0, _row["kind"], _row["of"], "", _row["on"])
	_ART.write(self, String(_row["title"]), Vector2(58.0, 16.0), 19, _WIDE - 62.0, _ART.INK, Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, _SOURCES.percent(float(_row["times"])) + (" in all" if (_row["parts"] as Array).size() > 1 else ""), Vector2(58.0, 38.0), 19, _WIDE - 62.0, _GREEN if bool(_row["on"]) else _SOFT, Color.TRANSPARENT, 0, 0.0)
	var y := _TOP
	for part: Dictionary in _row["parts"]:
		var counts := bool(part["counts"])
		_ART.blob(self, Rect2(0.0, y, _WIDE, _LINE - 4.0), 8.0, Color(1.0, 0.93, 0.7) if counts else Color(0.9, 0.9, 0.92), Color(1.0, 0.89, 0.58) if counts else Color(0.86, 0.86, 0.9))
		_ART.write(self, String(part["from"]), Vector2(10.0, y + 10.5), 15, _WIDE - 80.0, _ART.INK if counts else _SOFT, Color.TRANSPARENT, 0, 0.0)
		_ART.write(self, lasts(part), Vector2(10.0, y + 25.5), 12, _WIDE - 80.0, _SOFT, Color.TRANSPARENT, 0, 0.0)
		_ART.write(self, _amount(part), Vector2(_WIDE - 10.0, y + 17.0), 18, 60.0, _GREEN if counts else _SOFT, Color.TRANSPARENT, 0, 1.0)
		y += _LINE
	y += _FOOT * 0.5 + 2.0
	for line: String in _feet:
		_ART.write(self, line, Vector2(_WIDE * 0.5, y), 14, _WIDE - 8.0, _ART.INK)
		y += _FOOT
